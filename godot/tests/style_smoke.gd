extends SceneTree
## 风格切换回归：保留玩法状态、替换模型、释放旧节点、保持可行走。

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
	else:
		print("PASS  ", message)

func _run() -> void:
	var app: TrainingApp = (load("res://scenes/app/app.tscn") as PackedScene).instantiate() as TrainingApp
	root.add_child(app)
	await process_frame
	_check(app.visual_style == "dark_epic", "爬层场景默认使用暗黑模型")
	_check(app.hero.find_child("CrimsonKnight", true, false) != null, "暗黑 Crimson 骨骼角色已实例化")
	app.movement.position = Vector2(-7, 1)
	app.movement.previous_position = app.movement.position
	app.movement.tick = 123
	app.battle.hero_hp = 500.0
	app._update_battle()
	var initial_radius: float = app.runtime_settings.player_radius
	for index: int in range(4):
		var old_view: Node = app.map_view.get_child(0)
		app.set_visual_style("fresh_adventure" if app.visual_style == "dark_epic" else "dark_epic")
		await process_frame
		_check(not is_instance_valid(old_view), "切换后旧地图已释放 %d" % index)
		_check(app.movement.position.is_equal_approx(Vector2(-7, 1)), "切换保留位置 %d" % index)
		_check(app.runtime_settings.player_radius == initial_radius and app.battle.hero_hp == 500.0 and app.hud.hero_health_bar.current_health == 500.0, "切换保留碰撞与血量 %d" % index)
		_check(app.map_view.find_children("*", "WorldEnvironment", true, false).size() == 1, "只存在一个环境 %d" % index)
	_check(app.visual_style == "dark_epic", "四次切换后回到暗黑风")
	app.hero.movement_speed = 5
	app.hero._process(0.1)
	var actor: CrimsonCharacter = app.hero.find_child("CrimsonKnight", true, false) as CrimsonCharacter
	_check(actor != null and actor.animation_player.current_animation == "run", "暗黑角色移动播放基础跑步片段")
	app.hud.open_settings()
	app.set_visual_style("fresh_adventure")
	_check(paused and not app.hud.joystick.enabled, "暂停时切换不解除暂停锁")
	app.hud.close_settings()
	app.set_visual_style("unsupported")
	_check(app.visual_style == "fresh_adventure", "不支持的风格不改变场景")
	app.queue_free()
	await process_frame
	print("风格切换检查：失败 %d 项" % failures)
	quit(1 if failures else 0)
