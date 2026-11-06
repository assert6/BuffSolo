class_name LaneMap
extends Node3D
## 森林中路表现层；共享清新材质，不包含攻击、塔保护或敌人 AI。

var definition: LaneDefinition
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _river_material: ShaderMaterial
var _river_phase: float = 0.0


func build(map_definition: LaneDefinition, style_id: String = "fresh_adventure", material_test: bool = true) -> void:
	_river_material = null
	_river_phase = 0.0
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	definition = map_definition
	if style_id == "dark_epic" and style_id in BuildConfig.VISUAL_STYLES:
		var dark: Node3D = load("res://scripts/presentation/dark_lane.gd").new()
		add_child(dark)
		dark.build(definition, material_test)
		for sun: DirectionalLight3D in dark.find_children("*", "DirectionalLight3D", true, false):
			if sun.shadow_enabled:
				ShadowQuality.apply(sun)
		return
	_rng.seed = 271828
	_build_light()
	_build_ground()
	_build_forest()
	var foliage: KayKitFoliage = KayKitFoliage.new()
	foliage.name = "KayKitFoliage"
	add_child(foliage)
	foliage.build(definition)
	_build_bridge()
	_build_structure(definition.core_position, true, true)
	if not definition.pve:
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
	environment.ambient_light_color = Color("d6e2e4")
	environment.ambient_light_energy = 0.50
	world_environment.environment = environment
	add_child(world_environment)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.name = "FreshSun"
	# With the default 45-degree azimuth / 40-degree elevation camera, +25 yaw places the sun at screen upper-right
	# and throws the ground shadow mostly left, matching the battle concept art.
	light.rotation_degrees = Vector3(-55.0, 25.0, 0.0)
	light.light_color = Color("fff2ce")
	light.light_energy = 0.92
	light.shadow_opacity = 0.90
	ShadowQuality.apply(light)
	add_child(light)
	# A soft sky fill opens camera-facing facets without adding another shadow map.
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.name = "FreshSkyFill"
	fill.rotation_degrees = Vector3(-35.0, -95.0, 0.0)
	fill.light_color = Color("cce7e4")
	fill.light_energy = 0.10
	fill.shadow_enabled = false
	add_child(fill)


func _build_ground() -> void:
	# 背景地形延伸出可玩区，近景斜俯视时不露出悬空棋盘边缘。
	_add_box(Vector3(120.0, 0.65, 70.0), Vector3(0.0, -0.51, 0.0), Color("273d3b"))
	var grass: MeshInstance3D = _add_box(Vector3(118.0, 0.22, 68.0), Vector3(0.0, -0.12, 0.0), Color.WHITE)
	grass.name = "FreshGrassGround"
	grass.material_override = FreshTerrain.GRASS
	WalkSurface.add_box(self, grass.position, Vector3(118.0, 0.22, 68.0))
	for limits: Vector2 in [Vector2(definition.walk_bounds.position.x - 3.0, definition.river_x - 2.8), Vector2(definition.river_x + 2.8, definition.walk_bounds.end.x + 3.0)]:
		var road: MeshInstance3D = MeshInstance3D.new()
		road.name = "FreshStonePath%d" % (0 if limits.x < definition.river_x else 1)
		road.mesh = ContinuousRoad.mesh(limits.x, limits.y, 0.0)
		road.material_override = FreshTerrain.ROAD
		add_child(road)
		WalkSurface.attach_mesh(road)


func _build_bridge() -> void:
	var water: MeshInstance3D = MeshInstance3D.new()
	water.name = "FreshRiver"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(5.4, 67.5)
	water.mesh = plane
	# Match the old water's top surface; no collider or walk-surface attachment.
	water.position = Vector3(definition.river_x, 0.0875, 0.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_river_material = ShaderMaterial.new()
	_river_material.shader = preload("res://assets/styles/fresh_adventure/river.gdshader")
	water.material_override = _river_material
	add_child(water)
	for i: int in range(12):
		var x: float = definition.river_x - 2.5 + float(i) * 0.45
		var board: MeshInstance3D = _add_mesh(FreshTerrain.slab(Vector3(0.4, 0.19, 9.6), 0.035), Vector3(x, 0.11, 0.0), Color.WHITE)
		board.name = "FreshBridgeBoard%d" % i
		board.material_override = FreshTerrain.WOOD
	# 木板在同一高度，用一个面表示可站立的桥面，避免射线落入板缝。
	WalkSurface.add_box(self, Vector3(definition.river_x, 0.11, 0.0), Vector3(5.4, 0.19, 9.6))
	for z: float in [-5.5, 5.5]:
		_add_box(Vector3(5.7, 0.18, 0.2), Vector3(definition.river_x, 0.92, z), Color("695c4b"))
		for offset: float in [-2.7, 0.0, 2.7]:
			var x: float = definition.river_x + offset
			_add_box(Vector3(0.24, 1.15, 0.24), Vector3(x, 0.52, z), Color("6a6050"))
			_add_box(Vector3(0.34, 0.12, 0.34), Vector3(x, 1.12, z), Color("c8b891"))


func _process(delta: float) -> void:
	if _river_material == null or get_tree().paused:
		return
	# An explicit phase freezes with modals, focus loss and the scene tree.
	_river_phase += delta
	_river_material.set_shader_parameter("phase", _river_phase)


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
			trunk_colors.append(Color("8b6840"))
			for layer: int in range(2):
				crowns.append(_transform(Vector3(x, 2.0 + float(layer) * 0.95, z), Vector3.ONE * scale_factor * (1.0 - float(layer) * 0.18)))
				crown_colors.append(Color("4f8061").lightened(_rng.randf_range(0.0, 0.14)))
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
	var structure: FactionStructure = FactionStructure.new()
	structure.name = ("Friendly" if friendly else "Enemy") + ("Core" if core else "Tower")
	structure.friendly = friendly
	structure.core = core
	structure.position = Vector3(point.x, 0, point.y)
	add_child(structure)


func _build_banners() -> void:
	for x: float in [-26.0, -16.0, 16.0, 26.0]:
		for z: float in [-5.9, 5.9]:
			var color: Color = FactionColors.color_for(x < 0.0)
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
