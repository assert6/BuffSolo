class_name KayKitFoliage
extends Node3D
## Decorative CC0 grass in bounded MultiMesh batches; no gameplay collision or hiding rules.

const DIRECTORY: String = "res://assets/styles/fresh_adventure/kaykit_forest/"
const VARIANTS: Array[String] = ["Grass_1_B_Color1", "Grass_1_C_Color1", "Grass_2_B_Color1", "Grass_2_C_Color1", "Bush_1_E_Color1", "Bush_3_A_Color1"]
const PATCH_SIZE: float = 16.0
var phase: float = 0.0
var plant_count: int = 0
var _material: ShaderMaterial
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _groups: Dictionary = {}

func build(definition: LaneDefinition) -> void:
	_rng.seed = 817231
	_material = ShaderMaterial.new()
	_material.shader = preload("res://assets/styles/fresh_adventure/kaykit_foliage.gdshader")
	_material.set_shader_parameter("atlas", load(DIRECTORY + "forest_texture.png"))
	for side: float in [-1.0, 1.0]:
		# Loose patches: dense at roots, shorter near the road, with breathing room between them.
		for i: int in range(49):
			var x: float = -39.0 + i * 1.6 + _rng.randf_range(-0.5, 0.5)
			for band: int in range(3):
				if _rng.randf() < 0.13:
					continue
				var center: Vector2 = Vector2(x, side * (6.2 + band * 2.3 + _rng.randf_range(-0.35, 0.35)))
				for blade: int in range(_rng.randi_range(4, 8)):
					var point: Vector2 = center + Vector2(_rng.randf_range(-0.85, 0.85), _rng.randf_range(-0.65, 0.65))
					if not _allowed(point, definition, false):
						continue
					var variant: int = _rng.randi_range(0, 3)
					var size: float = _rng.randf_range(0.78, 1.25)
					var height: float = size * (0.62 if variant >= 2 else 0.88)
					_add(variant, point, Vector3(size, height, size), side)
		# Compact bushes sit further back, away from the playable edge and bridge approaches.
		for i: int in range(23):
			var point: Vector2 = Vector2(-38.0 + i * 3.4 + _rng.randf_range(-0.8, 0.8), side * _rng.randf_range(7.3, 11.3))
			if _allowed(point, definition, true):
				var size: float = _rng.randf_range(0.65, 1.0)
				_add(_rng.randi_range(4, 5), point, Vector3(size, size, size), side)
	_emit_batches()
	_groups.clear()

func _allowed(point: Vector2, definition: LaneDefinition, bush: bool) -> bool:
	if absf(point.x - definition.river_x) < (4.2 if bush else 3.7):
		return false
	if absf(point.y) < (7.0 if bush else 5.9):
		return false
	for x: float in [-26.0, -16.0, 16.0, 26.0]:
		if point.distance_to(Vector2(x, signf(point.y) * 5.9)) < 0.65:
			return false
	return true

func _add(variant: int, point: Vector2, dimensions: Vector3, side: float) -> void:
	var chunk: int = floori((point.x + 48.0) / PATCH_SIZE)
	var key: Vector3i = Vector3i(variant, chunk, int(side))
	if not _groups.has(key):
		_groups[key] = []
	var transform_value: Transform3D = Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)).scaled(dimensions), Vector3(point.x, -0.005, point.y))
	_groups[key].append(transform_value)
	plant_count += 1

func _emit_batches() -> void:
	var meshes: Array[Mesh] = []
	for variant: String in VARIANTS:
		var scene: Node3D = (load(DIRECTORY + variant + ".gltf") as PackedScene).instantiate() as Node3D
		var part: MeshInstance3D = scene as MeshInstance3D
		if part == null:
			part = scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		meshes.append(part.mesh)
		scene.free()
	for key: Vector3i in _groups:
		var transforms: Array = _groups[key]
		var multi: MultiMesh = MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.use_colors = true
		multi.mesh = meshes[key.x]
		multi.instance_count = transforms.size()
		for i: int in range(transforms.size()):
			multi.set_instance_transform(i, transforms[i])
			var value: float = _rng.randf_range(0.82, 1.0)
			multi.set_instance_color(i, Color(value, value, value * 0.96))
		var batch: MultiMeshInstance3D = MultiMeshInstance3D.new()
		batch.name = "Plants_%d_%d_%d" % [key.x, key.y, key.z]
		batch.multimesh = multi
		batch.material_override = _material
		batch.extra_cull_margin = 0.15
		# Dense little grass shadows are costly and noisy; authored shading gives the volume.
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(batch)

func _process(delta: float) -> void:
	phase += delta
	if _material != null:
		_material.set_shader_parameter("phase", phase)
