class_name LaneMap
extends Node3D
## 森林中路表现层；共享清新材质，不包含攻击、塔保护或敌人 AI。

var definition: LaneDefinition
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func build(map_definition: LaneDefinition, style_id: String = "fresh_adventure", material_test: bool = true) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	definition = map_definition
	if style_id == "dark_epic":
		var dark: Node3D = preload("res://scripts/presentation/dark_lane.gd").new()
		add_child(dark)
		dark.build(definition, material_test)
		return
	_rng.seed = 271828
	_build_light()
	_build_ground()
	_build_forest()
	_build_bridge()
	_build_structure(definition.core_position, true, true)
	_build_structure(definition.enemy_core_position, false, true)
	for point: Vector2 in definition.friendly_tower_positions:
		_build_structure(point, true)
	for point: Vector2 in definition.tower_positions:
		_build_structure(point, false)
	_build_banners()


func _build_light() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("101e25")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c1d8d3")
	environment.ambient_light_energy = 0.45
	world_environment.environment = environment
	add_child(world_environment)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55.0, -28.0, 0.0)
	light.light_color = Color("fff2d8")
	light.light_energy = 0.85
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 65.0
	add_child(light)


func _build_ground() -> void:
	# 背景地形延伸出可玩区，近景斜俯视时不露出悬空棋盘边缘。
	_add_box(Vector3(120.0, 0.65, 70.0), Vector3(0.0, -0.51, 0.0), Color("273d3b"))
	_add_box(Vector3(118.0, 0.22, 68.0), Vector3(0.0, -0.12, 0.0), Color("506956"))
	for limits: Vector2 in [Vector2(-35.0, definition.river_x - 2.8), Vector2(definition.river_x + 2.8, 35.0)]:
		var road: MeshInstance3D = MeshInstance3D.new()
		road.name = "FreshStonePath%d" % (0 if limits.x < definition.river_x else 1)
		road.mesh = ContinuousRoad.mesh(limits.x, limits.y, 0.0)
		road.material_override = FreshTerrain.ROAD
		add_child(road)
	# 路面纹章只提示行进方向，不代表技能或移动目标。
	for x: float in [-17.0, -9.0, 7.0, 17.0, 28.0]:
		for z: float in [-2.0, 2.0]:
			var arrow: MeshInstance3D = _add_box(Vector3(0.65, 0.012, 0.13), Vector3(x, 0.012, z), Color("d0cbbb"))
			arrow.rotation.y = -0.55
			var second: MeshInstance3D = _add_box(Vector3(0.65, 0.012, 0.13), Vector3(x, 0.013, z + 0.3), Color("d0cbbb"))
			second.rotation.y = 0.55


func _build_bridge() -> void:
	_add_box(Vector3(5.4, 0.035, 67.5), Vector3(definition.river_x, 0.07, 0.0), Color("428a92"))
	for i: int in range(12):
		var x: float = definition.river_x - 2.5 + float(i) * 0.45
		var board: MeshInstance3D = _add_mesh(FreshTerrain.slab(Vector3(0.4, 0.19, 9.6), 0.035), Vector3(x, 0.11, 0.0), Color.WHITE)
		board.name = "FreshBridgeBoard%d" % i
		board.material_override = FreshTerrain.WOOD
	for z: float in [-5.5, 5.5]:
		_add_box(Vector3(5.7, 0.18, 0.2), Vector3(definition.river_x, 0.92, z), Color("695c4b"))
		for offset: float in [-2.7, 0.0, 2.7]:
			var x: float = definition.river_x + offset
			_add_box(Vector3(0.24, 1.15, 0.24), Vector3(x, 0.52, z), Color("6a6050"))
			_add_box(Vector3(0.34, 0.12, 0.34), Vector3(x, 1.12, z), Color("c8b891"))


func _build_forest() -> void:
	var trunk_mesh: CylinderMesh = _cylinder(0.18, 0.24, 1.8, 6)
	var crown_mesh: CylinderMesh = _cylinder(0.0, 1.2, 2.5, 7)
	var rock_mesh: ArrayMesh = FreshTerrain.faceted_rock()
	var trunks: Array[Transform3D] = []
	var trunk_colors: Array[Color] = []
	var crowns: Array[Transform3D] = []
	var crown_colors: Array[Color] = []
	var rocks: Array[Transform3D] = []
	var rock_colors: Array[Color] = []
	for side: float in [-1.0, 1.0]:
		for i: int in range(29):
			var x: float = -35.0 + float(i) * 2.5 + _rng.randf_range(-0.5, 0.5)
			if absf(x) < 3.5:
				continue
			var z: float = side * _rng.randf_range(7.6, 9.5)
			var scale_factor: float = _rng.randf_range(0.85, 1.35)
			trunks.append(_transform(Vector3(x, 0.85, z), Vector3.ONE * scale_factor))
			trunk_colors.append(Color("685d45"))
			for layer: int in range(2):
				crowns.append(_transform(Vector3(x, 2.0 + float(layer) * 0.95, z), Vector3.ONE * scale_factor * (1.0 - float(layer) * 0.18)))
				crown_colors.append(Color("3d6257").lightened(_rng.randf_range(0.0, 0.14)))
		for i: int in range(24):
			var x: float = _rng.randf_range(-35.0, 35.0)
			if absf(x) < 3.8:
				continue
			var z: float = side * _rng.randf_range(6.1, 7.4)
			rocks.append(_transform(Vector3(x, 0.25, z), Vector3(_rng.randf_range(0.7, 1.6), _rng.randf_range(0.55, 1.1), 0.85), _rng.randf_range(0.0, TAU)))
			rock_colors.append(Color("728478").darkened(_rng.randf_range(0.0, 0.16)))
	_add_multimesh(trunk_mesh, trunks, trunk_colors)
	_add_multimesh(crown_mesh, crowns, crown_colors)
	_add_multimesh(rock_mesh, rocks, rock_colors, FreshTerrain.ROCK, "FreshForestRocks")
	# Both banks, outside the bridge clearance; decorative only, no collision changes.
	var bank_transforms: Array[Transform3D] = []
	var bank_colors: Array[Color] = []
	for side: float in [-1.0, 1.0]:
		for i: int in range(-17, 18):
			var z: float = i * 1.75
			if absf(z) < 6.0:
				continue
			bank_transforms.append(_transform(Vector3(definition.river_x + side * _rng.randf_range(2.75, 3.2), 0.18, z), Vector3(_rng.randf_range(0.65, 1.15), _rng.randf_range(0.6, 1.0), 1.2), _rng.randf_range(-0.4, 0.4)))
			bank_colors.append(Color.WHITE)
	_add_multimesh(rock_mesh, bank_transforms, bank_colors, FreshTerrain.ROCK, "FreshRiverBank")


func _build_structure(point: Vector2, friendly: bool, core: bool = false) -> void:
	var center: Vector3 = Vector3(point.x, 0.16, point.y)
	var accent: Color = Color("75e5d2") if friendly else Color("e9a178")
	var radius: float = 1.5 if core else 1.15
	_add_mesh(_cylinder(radius, radius * 1.1, 0.28, 8), center, Color("7d897e"))
	_add_mesh(_cylinder(radius * 0.85, radius, 0.25, 8), center + Vector3.UP * 0.25, Color("b8bdab"))
	_add_mesh(_cylinder(0.45, 0.72, 1.9, 8), center + Vector3.UP * 1.25, Color("909f94"))
	_add_mesh(_cylinder(0.8, 0.63, 0.23, 8), center + Vector3.UP * 2.24, Color("bdc7b5"))
	var crystal: MeshInstance3D = _add_box(Vector3(0.6, 1.12, 0.6), center + Vector3.UP * 2.9, accent)
	crystal.rotation.y = PI / 4.0
	crystal.rotation.z = 0.13
	for angle: float in [0.0, PI / 2.0, PI, PI * 1.5]:
		_add_box(Vector3(0.26, 0.58, 0.26), center + Vector3(cos(angle) * 0.66, 2.45, sin(angle) * 0.66), Color("667f78"))
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = radius + 0.12
	ring.outer_radius = radius + 0.17
	ring.rings = 32
	ring.ring_segments = 5
	_add_mesh(ring, center + Vector3.UP * 0.05, accent)


func _build_banners() -> void:
	for x: float in [-26.0, -16.0, 16.0, 26.0]:
		for z: float in [-5.9, 5.9]:
			var color: Color = Color("5dbaaf") if x < 0.0 else Color("cf8b64")
			_add_box(Vector3(0.13, 2.9, 0.13), Vector3(x, 1.35, z), Color("c4b795"))
			_add_box(Vector3(0.85, 1.05, 0.05), Vector3(x + 0.36, 2.05, z), color)
			_add_box(Vector3(0.12, 0.6, 0.065), Vector3(x + 0.36, 2.05, z - 0.04), Color("e7d6aa"))


func _add_box(size: Vector3, point: Vector3, color: Color) -> MeshInstance3D:
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	return _add_mesh(box, point, color)


func _add_mesh(mesh: Mesh, point: Vector3, color: Color) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = point
	instance.material_override = _material(color)
	add_child(instance)
	return instance


func _add_multimesh(mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color], surface: Material = null, node_name: String = "") -> void:
	var multi: MultiMesh = MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = mesh
	multi.instance_count = transforms.size()
	for i: int in range(transforms.size()):
		multi.set_instance_transform(i, transforms[i])
		multi.set_instance_color(i, colors[i])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.multimesh = multi
	var material: StandardMaterial3D = _material(Color.WHITE)
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true
	instance.material_override = material
	if surface != null:
		instance.material_override = surface
	if not node_name.is_empty():
		instance.name = node_name
	add_child(instance)


func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


func _cylinder(top: float, bottom: float, height: float, segments: int) -> CylinderMesh:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = segments
	return mesh


func _transform(point: Vector3, scale_value: Vector3 = Vector3.ONE, angle: float = 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, angle).scaled(scale_value), point)
