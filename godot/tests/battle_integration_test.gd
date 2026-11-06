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
	app.visual_style = "fresh_adventure"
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
	# Real tower kills award XP and open drafts; the Boss must survive that pause
	# and remain discoverable when the hero has already advanced to the inner tower.
	app.movement.position = Vector2(18, 0)
	app.battle.hero_position = app.movement.position
	app.camera_rig.position = app._camera_target()
	for unit: Dictionary in app.battle.units:
		if unit.kind == "tower":
			app.battle._damage_unit(unit, 100000.0, true, 0)
	for i: int in range(70):
		while not app.battle.draft_options.is_empty():
			app.battle.choose_card(app.battle.draft_options[0].id)
		app.battle.step(1.0 / 60, app.movement.position, Vector2.RIGHT, false, false)
		app.battle.take_motion_request()
	app._update_battle()
	check(app.battle.boss_state == "active" and app.battle.elapsed < 2.0, "actual tower kills summon Boss after drafts without waiting 60 seconds")
	var boss: Dictionary = {}
	for unit: Dictionary in app.battle.units:
		if unit.kind == "boss":
			boss = unit
	check(not boss.is_empty() and app.battle_view.bodies.has(boss.id), "spawned Boss has a presentation body")
	check(float(boss.position.x) > 20.0, "Boss appears beyond the inner tower after breaking the defense")
	app.movement.position = Vector2(-5, 0)
	app.camera_rig.position = app._camera_target()
	app.hud.update_boss_locator(app.camera, app.movement.position)
	check(app.hud._boss_locator.visible and "距离" in app.hud._boss_locator.text, "Boss outside the camera still has direction and distance guidance")
	app.movement.position = boss.position
	app.camera_rig.position = app._camera_target()
	app.hud.update_boss_locator(app.camera, app.movement.position)
	check(not app.hud._boss_locator.visible, "guidance hides when Boss enters view")
	app.battle._damage_unit(boss, 1e9, true)
	app._update_battle()
	check(not app.hud._boss_locator.visible, "defeated Boss leaves no stale guidance")
	app.reset_training()
	check(not app.hud._boss_locator.visible, "retry clears Boss guidance")
	app.queue_free()
	await process_frame
	check(not paused, "leaving battle releases pause")
	# Let the final scene-exit crossfade and mixer retire playback references.
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.stop_effects()
		audio.set_context("")
		await create_timer(0.7).timeout
	print("Battle integration failures: ", failures)
	quit(1 if failures else 0)
