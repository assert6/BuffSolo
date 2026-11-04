extends SceneTree
## 原生场景死亡动作逐帧截图；不推进战斗模拟。

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	root.size = Vector2i(960, 540)
	for style: String in ["dark_epic", "fresh_adventure"]:
		var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
		root.add_child(app)
		app.set_process(false)
		app.set_physics_process(false)
		app.set_window_active(true)
		app.set_visual_style(style)
		app.hud.hide()
		app.hero.set_process(false)
		app.battle_view.set_process(false)
		app.battle_view.vfx.set_process(false)
		app.hero.position = Vector3(7, 0.24, -1.5)
		app.movement.position = Vector2(7, -1.5)
		app.movement.previous_position = app.movement.position
		app.battle.hero_position = app.movement.position
		app.hero.facing_direction = Vector2.RIGHT
		app.hero._process(0.05)
		app.camera.global_position = Vector3(16, 10, 10)
		app.camera.look_at(Vector3(8.5, 0.7, 0))
		app.camera.size = 12
		var tower: FactionStructure
		for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
			structure.set_process(false)
			if not structure.core and is_equal_approx(structure.position.x, 10.0):
				tower = structure
		var target: Dictionary = app.battle._spawn("melee", 1, Vector2(7, 2), 100.0, 0.0, 0.32, 0.9)
		app._update_battle()
		await process_frame
		app.battle._damage_hero(100000.0)
		app.battle._damage_unit(target, 100000.0, false)
		for unit: Dictionary in app.battle.units:
			if unit.kind == "tower" and is_equal_approx(unit.position.x, 10.0):
				app.battle._damage_unit(unit, 100000.0, false)
		app._update_battle()
		for frame: int in range(55):
			await process_frame
			RenderingServer.force_draw(false)
			root.get_texture().get_image().save_png("/tmp/buffsolo-death-%s-%03d.png" % [style, frame])
			app.hero.advance_death(0.04)
			tower.advance_collapse(0.04)
			app.battle_view.advance_deaths(0.04)
		app.queue_free()
		await process_frame
	quit()
