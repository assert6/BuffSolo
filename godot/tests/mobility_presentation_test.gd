extends SceneTree
## Fresh-style input and presentation boundaries for the four movement skills.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1280, 720)
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
		app.profession_id = profession
		app.visual_style = "fresh_adventure"
		root.add_child(app)
		await process_frame
		app.set_physics_process(false)
		app.set_process(false)
		app.set_window_active(true)
		app.hero.set_process(false)
		app.battle_view.set_process(false)
		app.battle_view.vfx.set_process(false)
		await _flash(app, profession)
		await _return_step(app, profession)
		await _leap(app, profession)
		await _veil(app, profession)
		app.queue_free()
		await process_frame
	_check(not paused, "Mobility presentation leaves no pause lock")
	print("Mobility presentation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _configure(app: TrainingApp, id: String) -> void:
	app.selected_loadout = BattleCatalog.sanitize_loadout({"mobility": id})
	app.reset_training()
	app.battle.units = app.battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind in ["tower", "core"])
	app.movement.position = Vector2(-6, -1)
	app.movement.facing = Vector2.RIGHT
	app.battle.hero_position = app.movement.position
	app.battle.hero_facing = Vector2.RIGHT
	app.hero.position = Vector3(-6, 0, -1)
	app._update_visual_surface()
	app.camera_rig.position = app._camera_target()
	app._update_battle()

func _tap(button: BattleSkillButton) -> void:
	var point: Vector2 = button.get_global_rect().get_center()
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func _advance(app: TrainingApp, seconds: float) -> void:
	var left: float = seconds
	while left > 0.00001:
		var delta: float = minf(0.05, left)
		app._physics_process(delta)
		app._process(delta)
		app.hero._process(delta)
		app.battle_view.vfx.advance(delta)
		left -= delta

func _flash(app: TrainingApp, profession: String) -> void:
	_configure(app, "flash")
	var start: Vector2 = app.battle.hero_position
	await _tap(app.hud._skill_buttons.mobility)
	_check(start.distance_to(app.battle.hero_position) > 3.9 and app.hud._skill_buttons.mobility.icon_id == "flash", profession + ": actual flash button moves the hero and uses its icon")
	_check(app.battle_view.vfx.active_count() > 0 and not app.hero._motion_ghosts.is_empty(), profession + ": blink creates a short flash and actual-model afterimage")
	var position: Vector2 = app.battle.hero_position
	await _tap(app.hud._skill_buttons.mobility)
	_check(app.battle.hero_position == position, profession + ": normal cooldown still blocks a second flash")
	_advance(app, 1.0)
	_check(app.hero._motion_ghosts.is_empty() and app.battle_view.vfx.active_count() == 0, profession + ": flash afterimages and light expire")

func _return_step(app: TrainingApp, profession: String) -> void:
	_configure(app, "shadow_step")
	var origin: Vector2 = app.battle.hero_position
	var button: BattleSkillButton = app.hud._skill_buttons.mobility
	await _tap(button)
	_check(button.cooldown > 0.0 and button.secondary_available and button._title_label.text == "返回" and button._cooldown_label.text.is_empty(), profession + ": return window takes priority over the real cooldown display")
	_check(button._hotkey_label.visible and button._hotkey_label.text.ends_with("秒"), profession + ": removing numeric hotkeys keeps the return-window countdown visible")
	_check(is_instance_valid(app.hero._return_ghost) and is_instance_valid(app.battle_view.vfx._return_marker), profession + ": live return point has a model afterimage and ground marker")
	var marker_point: Vector3 = app.battle_view.vfx._return_marker.position
	_check(Vector2(marker_point.x, marker_point.z).distance_to(origin) < 0.01, profession + ": return marker matches the actual stored return location")
	app.hud.toggle_pause()
	var remaining: float = button.secondary_remaining
	var marker_phase: float = app.battle_view.vfx._return_phase
	_advance(app, 0.5)
	_check(button.secondary_remaining == remaining and app.battle_view.vfx._return_phase == marker_phase, profession + ": pause freezes return availability and marker animation")
	app.hud.toggle_pause()
	_advance(app, 0.35)
	var cooldown: float = app.battle.cooldowns.mobility
	await _tap(button)
	_check(app.battle.hero_position.distance_to(origin) < 0.01 and is_equal_approx(app.battle.cooldowns.mobility, cooldown), profession + ": real second click works during cooldown and does not restart it")
	_check(not button.secondary_available and not button._cooldown_label.text.is_empty() and not is_instance_valid(app.hero._return_ghost) and not is_instance_valid(app.battle_view.vfx._return_marker), profession + ": return consumes its prompt, afterimage and marker")
	_configure(app, "shadow_step")
	await _tap(button)
	_advance(app, 2.1)
	_check(not button.secondary_available and button._title_label.text.is_empty() and not button._cooldown_label.text.is_empty() and not is_instance_valid(app.hero._return_ghost), profession + ": expired return window restores normal cooldown display")
	_configure(app, "shadow_step")
	await _tap(button)
	app.battle._damage_hero(1000000.0)
	app._update_battle()
	app._present_events()
	_check(not button.secondary_available and not is_instance_valid(app.hero._return_ghost) and not is_instance_valid(app.battle_view.vfx._return_marker), profession + ": death removes the return affordance and remaining ghost")
	app.reset_training()
	_check(app.hero._motion_ghosts.is_empty() and app.battle_view.vfx.active_count() == 0, profession + ": retry clears all movement remnants")

func _leap(app: TrainingApp, profession: String) -> void:
	_configure(app, "leap_strike")
	var enemy: Dictionary = app.battle._spawn("melee", 1, Vector2(-3, 0.3), 1000.0, 0.0, 0.32, 100.0)
	enemy.cooldown = 100.0
	app._update_battle()
	await _tap(app.hud._skill_buttons.mobility)
	_advance(app, 0.175)
	_check(app.hero._body.position.y > 0.8 and app.hero.position.x > -4.6 and app.hero.position.x < -4.4 and not app.battle.snapshot().mobility_state.is_empty(), profession + ": leap advances horizontally with its visible airborne arc")
	app.hud.toggle_pause()
	var height: float = app.hero._body.position.y
	var position: Vector2 = app.battle.hero_position
	_advance(app, 0.5)
	_check(app.hero._body.position.y == height and app.battle.hero_position == position, profession + ": pause freezes the flight arc and logical travel")
	app.hud.toggle_pause()
	_advance(app, 0.175)
	var marker: Node3D = app.battle_view.bodies[int(enemy.id)].get_node_or_null("StunMarker")
	_check(is_equal_approx(float(enemy.hp), 1000.0) and marker != null and marker.visible and app.battle_view.vfx.active_count() > 0, profession + ": landing communicates real stun without inventing damage")
	_advance(app, 1.1)
	_check(not marker.visible and is_zero_approx(app.hero._body.position.y), profession + ": stun stars and jump pose end with their state")
	_configure(app, "leap_strike")
	await _tap(app.hud._skill_buttons.mobility)
	_advance(app, 0.12)
	app.battle.apply_hero_stun(0.4)
	app._update_battle()
	app._present_events()
	_check(app.hero._leap_state.is_empty() and is_zero_approx(app.hero._body.position.y), profession + ": interrupted leap returns to the ground without a landing pose")
	app.reset_training()
	_check(app.hero._leap_state.is_empty() and app.battle_view.vfx.active_count() == 0, profession + ": retry clears flight and landing effects")

func _veil(app: TrainingApp, profession: String) -> void:
	for reason: String in ["expiry", "skill", "damage", "death"]:
		_configure(app, "shadow_veil")
		var origin: Vector2 = app.battle.hero_position
		await _tap(app.hud._skill_buttons.mobility)
		var saved: Array[Dictionary] = app.hero._stealth_materials.duplicate()
		_check(app.battle.hero_position.x < origin.x - 3.9 and app.hero._stealthed and not saved.is_empty() and app.hud._mobility_status_label.visible, profession + ": backward veil is visibly translucent and has its status timer (" + reason + ")")
		if reason == "expiry":
			app.hud.toggle_pause()
			_advance(app, 2.0)
			_check(app.hero._stealthed and app.hud._mobility_status_label.visible, profession + ": pause does not use up stealth")
			app.hud.toggle_pause()
			_advance(app, 1.55)
		elif reason == "skill":
			app._cast_skill("buff", Vector2.ZERO)
		else:
			app.battle._damage_hero(1000000.0 if reason == "death" else 10.0)
			app._update_battle()
			app._present_events()
		var restored: bool = true
		for item: Dictionary in saved:
			var actual: Material = item.mesh.material_override if int(item.surface) < 0 else item.mesh.get_surface_override_material(int(item.surface))
			restored = restored and actual == item.original
		_check(not app.hero._stealthed and app.hero._stealth_materials.is_empty() and restored and not app.hud._mobility_status_label.visible, profession + ": " + reason + " restores original model materials and removes stealth timer")
	app.reset_training()
	_check(not app.hero._stealthed and app.hero._stealth_materials.is_empty() and app.hero._motion_ghosts.is_empty(), profession + ": retry restores an opaque model without afterimages")
