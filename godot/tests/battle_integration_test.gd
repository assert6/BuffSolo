extends SceneTree

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
	else:
		print("PASS ", message)

func _run() -> void:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.set_window_active(true)
	check(app.lane_definition.pve and app.lane_definition.friendly_tower_positions.is_empty(), "live entrance uses PvE map")
	check(app.map_view.find_children("EnemyCore*", "", true, false).is_empty(), "no misleading enemy core objective")
	app._cast_skill("mobility", Vector2.ZERO)
	check(app.movement.position.is_equal_approx(app.battle.hero_position) and app.movement.position.x > -2, "dash applies movement in the same input frame")
	app.battle.award_xp(50)
	app.battle.step(1.0 / 60, app.movement.position, Vector2.RIGHT, false, false)
	app._update_battle()
	check(paused and app.hud._battle_modal_kind == "cards", "earned upgrade pauses actual scene and opens choices")
	var clock_before: float = app.battle.elapsed
	app._physics_process(1.0)
	check(app.battle.elapsed == clock_before, "scene pause freezes simulation")
	app._choose_card(app.battle.draft_options[0].id)
	app._physics_process(1.0 / 60)
	check(paused and not app.battle.draft_options.is_empty(), "multiple levels select sequentially")
	app.set_window_active(false)
	app._choose_card(app.battle.draft_options[0].id)
	check(paused and app.battle.draft_options.is_empty(), "finishing cards cannot clear focus pause")
	app.set_window_active(true)
	check(not paused and not app.hud.is_modal_open(), "focus resume restores battle")
	app.battle._damage_hero(100000)
	app.battle.step(5.0, app.movement.position, Vector2.RIGHT, false, false)
	var motion: Dictionary = app.battle.take_motion_request()
	check(motion.get("respawn", false) and app.battle.hero_hp == app.battle.max_hp and app.battle.level == 3, "respawn retains earned growth and requests spawn relocation")
	app.battle.elapsed = 299.99
	app._physics_process(1.0 / 60)
	check(paused and app.hud._battle_modal_kind == "result", "timeout opens actionable result")
	app.reset_training()
	check(not paused and app.battle.level == 1 and app.battle.modifiers.counts.is_empty() and app.battle.elapsed == 0, "retry resets complete battle and modal state")
	app.queue_free()
	await process_frame
	check(not paused, "leaving battle releases pause")
	print("Battle integration failures: ", failures)
	quit(1 if failures else 0)
