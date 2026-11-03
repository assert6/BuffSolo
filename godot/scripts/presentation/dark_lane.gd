extends Node3D
## 独立 GLB 模块组成的暗黑地图；重复部件按材质实例化。

const ASSETS: String = "res://assets/styles/dark_epic/"
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()

func build(definition: LaneDefinition) -> void:
	_rng.seed = 271828
	_lighting()
	_batch("background_ground", [Transform3D.IDENTITY])
	var tiles: Array[Transform3D] = []
	var edges: Array[Transform3D] = []
	for column: int in range(-17, 18):
		var x: float = float(column) * 2.0
		if absf(x - definition.river_x) < 2.8:
			continue
		for row: int in range(-2, 3):
			tiles.append(Transform3D(Basis(Vector3.UP, PI if (column + row) % 2 == 0 else 0.0), Vector3(x, 0.035, float(row) * 1.96)))
		for side: float in [-1.0, 1.0]:
			edges.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.0, side * 5.05)))
	_batch("ground_tile", tiles)
	_batch("ground_edge", edges)
	_batch("bridge", [Transform3D(Basis.IDENTITY, Vector3(definition.river_x, 0, 0))])
	_water(definition.river_x)
	for variant: int in range(2):
		var trees: Array[Transform3D] = []
		var rocks: Array[Transform3D] = []
		for side: float in [-1.0, 1.0]:
			for i: int in range(14):
				var x: float = -34.0 + float(i) * 5.0 + float(variant) * 2.2
				if absf(x - definition.river_x) < 3.9:
					continue
				var size: float = _rng.randf_range(0.8, 1.35)
				trees.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3.ONE * size), Vector3(x, 0, side * _rng.randf_range(8.3, 11.0))))
				rocks.append(Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(Vector3(_rng.randf_range(0.9, 1.9), _rng.randf_range(0.8, 1.4), 1.2)), Vector3(x, 0, side * _rng.randf_range(6.3, 7.6))))
		_batch("tree_%02d" % (variant + 1), trees)
		_batch("rock_%02d" % (variant + 1), rocks)
	for enemy: bool in [false, true]:
		var towers: Array[Transform3D] = []
		var positions: Array[Vector2] = definition.tower_positions if enemy else definition.friendly_tower_positions
		for point: Vector2 in positions:
			towers.append(Transform3D(Basis.IDENTITY, Vector3(point.x, 0, point.y)))
		_batch("tower", towers, enemy)
		var core: Vector2 = definition.enemy_core_position if enemy else definition.core_position
		_batch("core", [Transform3D(Basis.IDENTITY, Vector3(core.x, 0, core.y))], enemy)
	var banners: Array[Transform3D] = []
	for x: float in [-26.0, -16.0, 16.0, 26.0]:
		for z: float in [-5.9, 5.9]:
			banners.append(Transform3D(Basis.IDENTITY, Vector3(x, 0, z)))
	_batch("banner", banners)

func _batch(asset_name: String, transforms: Array, enemy: bool = false) -> void:
	var scene: Node3D = (load(ASSETS + asset_name + ".glb") as PackedScene).instantiate() as Node3D
	var parts: Array[MeshInstance3D] = []
	_collect(scene, parts)
	for part: MeshInstance3D in parts:
		var local: Transform3D = part.transform
		var ancestor: Node = part.get_parent()
		while ancestor is Node3D:
			local = (ancestor as Node3D).transform * local
			ancestor = ancestor.get_parent()
		var mesh: ArrayMesh = ArrayMesh.new()
		for surface: int in range(part.mesh.get_surface_count()):
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part.mesh.surface_get_arrays(surface))
			var material: StandardMaterial3D = part.get_active_material(surface).duplicate() as StandardMaterial3D
			if enemy and material.emission_enabled:
				material.albedo_color = Color("e6a177")
				material.emission = Color("e6a177")
			mesh.surface_set_material(surface, material)
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			multi.set_instance_transform(i, transforms[i] * local)
		var view: MultiMeshInstance3D = MultiMeshInstance3D.new()
		view.multimesh = multi
		add_child(view)
	scene.free()

func _collect(node: Node, parts: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		parts.append(node as MeshInstance3D)
	for child: Node in node.get_children():
		_collect(child, parts)

func _lighting() -> void:
	var world: WorldEnvironment = WorldEnvironment.new()
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("151f29")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("abbccc")
	environment.ambient_light_energy = 0.38
	world.environment = environment
	add_child(world)
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -32, 0)
	sun.light_color = Color("d8e4f0")
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 65
	add_child(sun)

func _water(river_x: float) -> void:
	var water: MeshInstance3D = MeshInstance3D.new()
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(5.5, 69)
	water.mesh = plane
	water.position = Vector3(river_x, -0.02, 0)
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = load("res://assets/styles/dark_epic/river.gdshader") as Shader
	water.material_override = material
	add_child(water)
	for x: float in [-2.7, 2.7]:
		for z: float in [-5.3, 5.3]:
			var light: OmniLight3D = OmniLight3D.new()
			light.position = Vector3(river_x + x, 1.55, z)
			light.light_color = Color("ffc37f")
			light.light_energy = 1.5
			light.omni_range = 3.0
			light.shadow_enabled = false
			add_child(light)
