extends SceneTree
## Real accepted attacks/casts at reproducible visual instants; never writes progress.

var app: TrainingApp
var output: String = "/tmp/buffsolo-combat-vfx"
var failures: int = 0
var demo: bool = false


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="):
			output = argument.trim_prefix("--output=")
		elif argument == "--demo":
			demo = true
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	root.title = "不服Solo · 战斗动作与特效检查"
	app = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	await create_timer(0.5).timeout
	app.set_window_active(true)
	app.set_visual_style("fresh_adventure")
	_freeze_presentation()

	var target: Dictionary = _prepare()
	app._attack_held = true
	if not _advance_until_damage(target):
		_fail("真实普攻没有命中目标")
	app._attack_held = false
	_advance_visuals(0.10)
	await _capture("attack.png")

	_prepare()
	app._cast_skill("damage", Vector2.ZERO)
	_advance_battle(0.17)
	_advance_visuals(0.22)
	await _capture("whirlwind.png")
	root.size = Vector2i(1024, 576)
	await _capture("whirlwind-compact.png")
	root.size = Vector2i(1280, 720)

	_prepare()
	app._cast_skill("buff", Vector2.ZERO)
	_advance_visuals(0.22)
	await _capture("rage.png")

	_prepare()
	app._cast_skill("mobility", Vector2.ZERO)
	_sync_pose()
	_advance_visuals(0.18)
	await _capture("flying-kick.png")

	target = _prepare()
	target.position = app.battle.hero_position + Vector2(0.8, 0.0)
	target.attack = 90.0
	target.cooldown = 0.0
	var initial_hp: float = app.battle.hero_hp
	for i: int in range(40):
		_advance_battle(1.0 / 60.0)
		if app.battle.hero_hp < initial_hp:
			break
	if app.battle.hero_hp >= initial_hp:
		_fail("敌方近战没有造成真实受击")
	_advance_visuals(0.045)
	await _capture("hit.png")
	app.set_visual_style("dark_epic")
	target = _prepare()
	app._attack_held = true
	if not _advance_until_damage(target):
		_fail("暗黑模型场景真实普攻没有命中目标")
	app._attack_held = false
	_advance_visuals(0.10)
	await _capture("attack-dark.png")
	_prepare()
	app._cast_skill("damage", Vector2.ZERO)
	_advance_battle(0.17)
	_advance_visuals(0.22)
	await _capture("whirlwind-dark.png")
	if demo:
		await _capture_demo()

	app.queue_free()
	await process_frame
	print("Combat visual smoke failures: ", failures)
	quit(1 if failures else 0)


func _prepare() -> Dictionary:
	app.set_window_active(true)
	app.reset_training()
	_freeze_presentation()
	app._attack_held = false
	app.movement.position = Vector2(-5.0, 0.0)
	app.movement.previous_position = app.movement.position
	app.movement.facing = Vector2.RIGHT
	app.battle.hero_position = app.movement.position
	app.battle.hero_facing = Vector2.RIGHT
	var target: Dictionary = app.battle._spawn("melee", 1, Vector2(-3.4, 0.0), 10000.0, 0.0, 0.32, 0.9)
	target.cooldown = 100.0
	app._update_battle()
	_sync_pose()
	app.camera_rig.position = app._camera_target()
	app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.global_position + Vector3.UP * 2.2)
	return target


func _freeze_presentation() -> void:
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)


func _advance_battle(seconds: float) -> void:
	var remaining: float = seconds
	while remaining > 0.00001:
		var delta: float = minf(remaining, 1.0 / 60.0)
		app._physics_process(delta)
		_sync_pose()
		_advance_visuals(delta)
		remaining -= delta


func _advance_until_damage(target: Dictionary) -> bool:
	var hp: float = float(target.hp)
	for i: int in range(40):
		_advance_battle(1.0 / 60.0)
		if float(target.hp) < hp:
			return true
	return false


func _advance_visuals(seconds: float) -> void:
	app.hero._process(seconds)
	app.battle_view._process(seconds)
	app.battle_view.vfx.advance(seconds)


func _sync_pose() -> void:
	var point: Vector2 = app.movement.position
	app.hero.position = Vector3(point.x, 0.0, point.y)
	app.hero.facing_direction = app.battle.hero_facing
	app._update_visual_surface()
	app.hud.hero_health_bar.follow_world_point(app.camera, app.hero.global_position + Vector3.UP * 2.2)


func _capture(filename: String) -> void:
	for i: int in range(3):
		await process_frame
	RenderingServer.force_draw(false)
	var error: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	if error != OK:
		_fail("无法保存截图：" + filename)
	else:
		print("Combat screenshot: ", output.path_join(filename))


func _fail(message: String) -> void:
	failures += 1
	push_error(message)


func _capture_demo() -> void:
	# Every frame comes from the renderer after actual accepted battle input.
	# No progress is saved; the tough target prevents upgrades interrupting the demo.
	var frame_output: String = output.path_join("frames")
	DirAccess.make_dir_recursive_absolute(frame_output)
	app.set_visual_style("fresh_adventure")
	root.size = Vector2i(960, 540)
	_prepare()
	app._attack_held = true
	for frame: int in range(80):
		if frame == 10:
			app._attack_held = false
		elif frame == 14:
			app._cast_skill("buff", Vector2.ZERO)
		elif frame == 26:
			app._cast_skill("damage", Vector2.ZERO)
		elif frame == 45:
			app._cast_skill("mobility", Vector2.ZERO)
		elif frame == 62:
			app._attack_held = true
		_advance_battle(1.0 / 18.0)
		await process_frame
		RenderingServer.force_draw(false)
		var path: String = frame_output.path_join("frame-%03d.png" % frame)
		if root.get_texture().get_image().save_png(path) != OK:
			_fail("无法保存演示帧：" + path)
			return
	print("Combat demo frames: ", frame_output, " (80 frames at 18 FPS)")
