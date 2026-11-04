extends SceneTree
## 验证真实贴图确实绑定到指定槽，且 A/B 切换不影响玩法或模型。

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  ", message)
	else:
		failures += 1
		push_error(message)

func _surfaces(app: TrainingApp) -> Dictionary:
	var result: Dictionary = {}
	for node: Node in app.map_view.get_child(0).get_children():
		if not node is MultiMeshInstance3D:
			continue
		var multi: MultiMesh = node.multimesh
		for surface: int in range(multi.mesh.get_surface_count()):
			var material: StandardMaterial3D = multi.mesh.surface_get_material(surface) as StandardMaterial3D
			result[material.resource_name] = material
	return result

func _geometry(app: TrainingApp) -> Array:
	var result: Array = []
	for node: Node in app.map_view.get_child(0).get_children():
		if node is MultiMeshInstance3D:
			result.append(node.multimesh.buffer)
			for surface: int in range(node.multimesh.mesh.get_surface_count()):
				result.append(node.multimesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
		elif node is MeshInstance3D and node.name.begins_with("ContinuousRoad"):
			result.append(node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	return result

func _road(app: TrainingApp) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for node: Node in app.map_view.get_child(0).get_children():
		if node is MeshInstance3D and node.name.begins_with("ContinuousRoad"):
			result.append(node as MeshInstance3D)
	return result

func _run() -> void:
	var app: TrainingApp = (load("res://scenes/app/app.tscn") as PackedScene).instantiate() as TrainingApp
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.movement.position = Vector2(-6, 1)
	app.movement.previous_position = app.movement.position
	app.battle.hero_hp = 500.0
	app._update_battle()
	var geometry: Array = _geometry(app)
	var surfaces: Dictionary = _surfaces(app)
	for slot: String in ["bridge/wood"]:
		var material: StandardMaterial3D = surfaces.get("material_test/" + slot)
		_check(material != null, "指定槽绑定测试材质：" + slot)
		if material != null:
			_check(material.albedo_texture != null and material.normal_enabled and material.normal_texture != null, "颜色与 OpenGL 法线已加载：" + slot)
			_check(material.ao_texture == material.roughness_texture and material.roughness_texture == material.metallic_texture and material.ao_texture_channel == 0 and material.roughness_texture_channel == 1 and material.metallic_texture_channel == 2, "ARM 使用正确通道：" + slot)
	_check(surfaces.has("iron") and surfaces.has("fire") and surfaces.has("wood"), "桥金属、灯光与树木原材质保留")
	var roads: Array[MeshInstance3D] = _road(app)
	_check(roads.size() == 2, "河道两侧各一段连续石路")
	if roads.size() == 2:
		var road_material: ShaderMaterial = roads[0].material_override as ShaderMaterial
		_check(road_material != null and road_material.get_shader_parameter("stone_texture") != null, "连续道路加载测试石材贴图")
		_check(roads[0].mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() > 400, "道路边缘由连续网格形成")
		var level: bool = true
		for road: MeshInstance3D in roads:
			for vertex: Vector3 in road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if not is_equal_approx(vertex.y, 0.10):
					level = false
					break
		_check(level, "暗黑路面高度恒定")
	var old_map: Node = app.map_view.get_child(0)
	app.set_material_test(not app.material_test_enabled)
	await process_frame
	_check(not is_instance_valid(old_map), "A/B 切换释放旧地图")
	_check(_road(app).size() == 2 and (_road(app)[0].material_override.get_shader_parameter("stone_texture") as Texture2D).resource_path.ends_with("ground_tile_stone_albedo.png"), "原版模式切回原始石材")
	_check(_geometry(app) == geometry, "A/B 使用完全相同的顶点与实例变换")
	_check(app.movement.position == Vector2(-6, 1) and app.battle.hero_hp == 500.0 and app.hud.hero_health_bar.current_health == 500.0, "A/B 保留玩家位置与血量")
	app.set_visual_style("fresh_adventure")
	_check(not app.get_node("HudLayer/TrainingHud/MaterialTestSwitch").visible, "清新风隐藏暗黑材质测试入口")
	app.set_visual_style("dark_epic")
	_check(not app.material_test_enabled and _road(app).size() == 2, "跨风格切换保留材质选择")
	app.set_material_test(not app.material_test_enabled)
	_check(_surfaces(app).has("material_test/bridge/wood"), "可再次启用真实材质")
	app.queue_free()
	await process_frame
	print("材质检查：失败 %d 项" % failures)
	quit(1 if failures else 0)
