extends SceneTree
## Presentation cannot deal damage, invent canceled impacts, or survive a reset.

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ", message)


func _run() -> void:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.set_process(false)
	app.set_window_active(true)
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	app.battle.auto_attack_enabled = false
	var target: Dictionary = app.battle._spawn("melee", 1, app.battle.hero_position + Vector2(1.6, 0), 10000.0, 0.0, 0.32, 0.9)
	target.cooldown = 100.0
	var initial_hp: float = float(target.hp)
	app._attack_held = true
	app._physics_process(1.0 / 60.0)
	app.flush_battle_presentation()
	app._attack_held = false
	app.battle.apply_hero_stun(0.1)
	app._physics_process(0.4)
	app.flush_battle_presentation()
	_check(float(target.hp) == initial_hp and app.battle_view.vfx.active_count() == 0 and app.hero._combat_visual.is_empty(), "hard control during windup cancels the actual pose without emitting a strike or damage")
	app.battle_view.clear()
	app._cast_skill("damage", Vector2.ZERO)
	app._physics_process(0.17)
	app.flush_battle_presentation()
	_check(float(target.hp) < initial_hp, "accepted whirlwind applies real combat damage")
	_check(app.battle_view.vfx.active_count() > 0, "accepted whirlwind creates visible effects")
	var hit_hp: float = float(target.hp)
	var hero_hp: float = app.battle.hero_hp
	app.battle_view.vfx.advance(0.15)
	app.hero._process(0.15)
	_check(float(target.hp) == hit_hp and app.battle.hero_hp == hero_hp, "advancing visuals never replays combat damage")
	var count: int = app.battle_view.vfx.active_count()
	app._cast_skill("damage", Vector2.ZERO)
	_check(app.battle_view.vfx.active_count() == count, "cooldown-rejected cast does not spawn another effect")
	app.battle_view.vfx.advance(10.0)
	_check(app.battle_view.vfx.active_count() == 0, "transient effects expire without retaining active objects")

	app._cast_skill("buff", Vector2.ZERO)
	var rage_count: int = app.battle_view.vfx.active_count()
	_check(rage_count > 0, "rage produces a visible effect")
	app.hud.toggle_pause()
	var elapsed: float = app.battle.elapsed
	app._physics_process(1.0)
	_check(app.battle.elapsed == elapsed, "paused scene does not advance effect source state")
	app.hud.toggle_pause()
	app.reset_training()
	_check(app.battle_view.vfx.active_count() == 0, "retry clears rage and transient effects")
	app.battle_view.vfx.sync_hero(Vector2(3, 1), 3.0)
	app.battle_view.vfx.clear()
	_check(app.battle_view.vfx.active_count() == 0, "explicit cleanup removes a sustained hero effect")
	var source: PveBattle = PveBattle.new()
	source.auto_attack_enabled = false
	source.cast("damage", Vector2.RIGHT)
	source.step(0.17, source.hero_position, Vector2.RIGHT, false, false)
	for event: Dictionary in source.consume_events():
		if event.kind != "cast":
			continue
		app.battle_view.handle_event(event)
		var first_count: int = app.battle_view.vfx.active_count()
		app.battle_view.handle_event(event)
		_check(first_count > 0 and app.battle_view.vfx.active_count() == first_count, "routing the same cast event twice does not duplicate its visuals")
	var expanded: PveBattle = PveBattle.new()
	expanded.auto_attack_enabled = false
	expanded.modifiers.counts["area"] = 2
	expanded.modifiers.rebuild(expanded.card_definitions)
	expanded.cast("damage", Vector2.RIGHT)
	expanded.step(0.17, expanded.hero_position, Vector2.RIGHT, false, false)
	var matched_range: bool = false
	for event: Dictionary in expanded.consume_events():
		if event.kind == "cast":
			matched_range = is_equal_approx(float(event.get("radius", 0.0)), float(expanded.effective_skill("damage").radius))
	_check(matched_range, "visual event radius matches the effective twice-expanded whirlwind radius")
	app.battle_view.vfx.clear()
	app.battle_view.vfx.sync_hero(Vector2(3, 1), 5.0)
	_check(app.battle_view.vfx.active_count() > 0, "a live rage status creates its sustained aura")
	app.battle_view.vfx.sync_hero(Vector2(3, 1), 0.0)
	_check(app.battle_view.vfx.active_count() == 0, "expiring rage removes the visible aura")
	app.battle_view.vfx.clear()
	var rng_state: int = app.battle._rng.state
	for i: int in range(100):
		app.battle_view.vfx.play({"kind": "attack", "visual": "sword", "source_id": 0, "position": Vector2.ZERO, "direction": Vector2.RIGHT})
	_check(app.battle_view.vfx.active_count() <= 64, "burst combat keeps at most 64 transient effects")
	app.battle_view.vfx.advance(0.12)
	_check(app.battle._rng.state == rng_state, "visual randomness does not consume the battle random stream")
	app.battle_view.vfx.clear()
	app.battle_view.vfx.advance(1.0)
	_check(app.battle_view.vfx.active_count() == 0, "cleared effects never reappear when advanced")
	await _test_ranged_minions(app.battle_view.vfx)
	app.queue_free()
	await process_frame
	_check(not paused, "leaving the scene clears the pause state")
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.7).timeout
	print("Combat presentation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_ranged_minions(vfx: CombatVfx) -> void:
	for team: int in [0, 1]:
		var battle: PveBattle = PveBattle.new()
		battle.auto_attack_enabled = false
		battle.units.clear()
		battle.hero_position = Vector2(-30, 0)
		var shooter: Dictionary = battle._spawn("ranged", team, Vector2.ZERO, 110.0, 22.0, 0.32, 5.0)
		var target: Dictionary = battle._spawn("melee", 1 - team, Vector2(4, 0), 10000.0, 0.0, 0.32, 0.9)
		target.cooldown = 1000.0
		battle._step_units(0.01)
		var opening: Dictionary = {}
		for event: Dictionary in battle.consume_events():
			if event.kind == "attack_start" and int(event.source_id) == int(shooter.id):
				opening = event
		_check(not opening.is_empty() and is_equal_approx(float(opening.get("duration", 0.0)), 0.25 / 0.7), "Ranged minion travel time is divided by 0.7 for either team")
		vfx.clear()
		vfx.play(opening)
		vfx.advance(0.125)
		_check(vfx._effects.size() == 1 and is_equal_approx(float(vfx._effects[0].node.position.x), 1.4), "At the same time, minion projectile travels seventy percent of its old distance")
		var position: Vector3 = vfx._effects[0].node.position
		paused = true
		vfx.advance(1.0)
		_check(vfx._effects[0].node.position == position, "Paused slow projectiles remain frozen")
		paused = false
		battle._step_units(0.25)
		_check(is_equal_approx(float(target.hp), 10000.0), "Slower projectile does not deal damage at its old arrival time")
		battle._step_units(float(shooter.windup) + 0.00001)
		vfx.advance(0.25 / 0.7 - 0.125 + 0.00001)
		_check(is_equal_approx(float(target.hp), 9978.0) and vfx.active_count() == 0, "Slower projectile arrival and damage stay synchronized")
		_check(is_equal_approx(float(shooter.cooldown), 1.3 - 0.25 / 0.7 - 0.00001), "Projectile speed does not change minion attack interval")
	var model: KayKitBattleUnit = KayKitBattleUnit.new()
	model.kind = "ranged"
	root.add_child(model)
	model.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Sample the authored release pose without an unfinished idle crossfade.
	model.animation_player.play("1H_Ranged_Shoot", 0.0)
	model.animation_player.seek(8.0 / 30.0, true)
	model.animation_player.advance(0.0)
	var skeleton: Skeleton3D = model.character.find_child("Skeleton3D", true, false)
	var weapon: Node3D = skeleton.find_child("Skeleton_Crossbow", true, false)
	for yaw: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
		model.rotation.y = yaw
		await process_frame
		var forward: Vector3 = (model.character.global_basis * Vector3.BACK).normalized()
		_check(weapon.global_basis.z.normalized().dot(forward) > 0.99, "Crossbow muzzle follows the authored shooting direction at every facing")
		_check(weapon.global_basis.y.normalized().dot(Vector3.UP) > 0.99, "Crossbow remains upright at the shooting pose")
	model.queue_free()
	await process_frame
