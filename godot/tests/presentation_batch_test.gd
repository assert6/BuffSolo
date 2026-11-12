extends SceneTree
## Catch-up ticks keep simulation exact, but present only the latest state.

class CountedApp extends TrainingApp:
	var snapshots: int = 0
	var event_flushes: int = 0
	func _update_battle() -> void:
		snapshots += 1
		super._update_battle()
	func _present_events() -> void:
		event_flushes += 1
		super._present_events()

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ", message)

func _run() -> void:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
	var settings := app.prototype_settings
	var lane := app.lane_definition
	app.set_script(CountedApp)
	app.prototype_settings = settings
	app.lane_definition = lane
	app.visual_style = "fresh_adventure"
	app.get_node("World/Hero").style_id = "fresh_adventure"
	root.add_child(app)
	app.set_process(false)
	app.set_physics_process(false)
	app.reset_training()
	app.set_window_active(true)
	var reference := PveBattle.new(app.floor_number, app.profession_id, app.selected_loadout)
	reference.walk_bounds = app.battle.walk_bounds
	app.snapshots = 0
	app.event_flushes = 0
	for index: int in range(8):
		app._physics_process(1.0 / 60.0)
		reference.step(1.0 / 60.0, app.movement.position, app.movement.facing, false, false)
	check(app.battle.snapshot() == reference.snapshot(), "eight catch-up ticks preserve the exact authoritative battle snapshot")
	check(app.snapshots == 0 and app.event_flushes == 0, "catch-up ticks do not repeatedly build presentation snapshots or flush events")
	app.flush_battle_presentation()
	check(app.snapshots == 1 and app.event_flushes == 1, "one presentation flush covers all eight physics ticks")
	check(is_equal_approx(app.battle.elapsed, 8.0 / 60.0), "presentation batching does not reduce simulation time")
	app.flush_battle_presentation()
	check(app.snapshots == 1 and app.event_flushes == 1, "no new state means no duplicate presentation or event playback")

	app.battle.auto_attack_enabled = false
	var target: Dictionary = app.battle._spawn("melee", 1, app.battle.hero_position + Vector2(1.6, 0), 10000.0, 0.0, 0.32, 0.9)
	target.cooldown = 100.0
	app._update_battle()
	app._cast_skill("damage", Vector2.ZERO)
	app._physics_process(0.17)
	check(float(target.hp) < 10000.0, "accepted skill damage resolves before presentation flush")
	check(not app.battle.events.is_empty(), "events remain queued across physics ticks until presentation")
	app.flush_battle_presentation()
	check(app.battle.events.is_empty() and app.battle_view.vfx.active_count() > 0, "queued effects are delivered to the synchronized scene")
	var effects: int = app.battle_view.vfx.active_count()
	var hp: float = target.hp
	app.flush_battle_presentation()
	check(app.battle_view.vfx.active_count() == effects and float(target.hp) == hp, "repeat flush cannot duplicate effects or damage")

	var button: BattleSkillButton = app.hud._skill_buttons.damage
	button.cooldown = 0.0
	button.refresh()
	var theme_changes: Array[int] = [0]
	button._title_label.theme_changed.connect(func() -> void: theme_changes[0] += 1)
	button._name_label.theme_changed.connect(func() -> void: theme_changes[0] += 1)
	for index: int in range(100):
		button.refresh()
	check(theme_changes[0] == 0, "unchanged skill UI refreshes do not invalidate label themes")
	button.cooldown = 2.2
	button.refresh()
	check(button._cooldown_label.text == "3" and button._cooldown_material.get_shader_parameter("cooling_down"), "changed cooldown still updates text and shader")
	button.cooldown = 0.0
	button.refresh()
	check(button._cooldown_label.text == "" and not button._cooldown_material.get_shader_parameter("cooling_down"), "cooldown expiry still restores ready state")
	var old_plate: Vector2 = button._name_plate.position
	button.size += Vector2(20, 20)
	button.refresh()
	check(button._name_plate.position != old_plate, "resizing invalidates cached skill layout")

	app._physics_process(1.0 / 60.0)
	var old_structure: Node = app._structure_nodes[0]
	app.reset_training()
	app.flush_battle_presentation()
	check(app.battle.elapsed == 0.0 and app.battle_view.vfx.active_count() == 0, "reset discards pending state and effects from the old battle")
	check(app._structure_nodes.size() == 3 and not app._structure_nodes.has(old_structure), "map rebuild refreshes the cached building references")
	app.battle.award_xp(20)
	app._physics_process(1.0 / 60.0)
	check(paused and app.hud._battle_modal_kind == "cards", "level-up pauses simulation immediately without waiting for a render")
	app.reset_training()
	app.battle.elapsed = 299.99
	app._physics_process(1.0 / 60.0)
	check(paused and app.hud._battle_modal_kind == "result", "battle result pauses simulation immediately")
	app.queue_free()
	await process_frame
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.7).timeout
	print("Presentation batching: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
