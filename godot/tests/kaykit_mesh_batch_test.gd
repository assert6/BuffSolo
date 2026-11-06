extends SceneTree
## Exercise the import hook against an independent copy of the untouched GLB.
## Triangle signatures tolerate import quantization and vertex/index reordering.
const MERGER = preload("res://tools/import/kaykit_mesh_merger.gd")
const MODELS: Array[Dictionary] = [
	{"name": "Skeleton Minion", "path": "res://assets/characters/kaykit_skeletons/Skeleton_Minion.glb", "surfaces": 2},
	{"name": "Skeleton Rogue", "path": "res://assets/characters/kaykit_skeletons/Skeleton_Rogue.glb", "surfaces": 2},
	{"name": "Skeleton Warrior", "path": "res://assets/characters/kaykit_skeletons/Skeleton_Warrior.glb", "surfaces": 2},
	{"name": "Player Knight", "path": "res://assets/characters/kaykit/Knight.glb", "surfaces": 1},
	{"name": "Player Rogue", "path": "res://assets/characters/kaykit_adventurers/Rogue.glb", "surfaces": 1},
	{"name": "Player Mage", "path": "res://assets/characters/kaykit_adventurers/Mage.glb", "surfaces": 1},
	{"name": "Player Ranger", "path": "res://assets/characters/kaykit_adventurers/Ranger.glb", "surfaces": 1},
]
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _run() -> void:
	for model: Dictionary in MODELS:
		var kind: String = model.name
		var path: String = model.path
		var expected_surfaces: int = model.surfaces
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		_check(document.append_from_file(path, state) == OK, kind + " source GLB loads")
		var original: Node3D = document.generate_scene(state)
		var combined: Node3D = original.duplicate() as Node3D
		MERGER.merge_scene(combined)
		root.add_child(original)
		root.add_child(combined)
		_check_geometry(kind, original, combined, expected_surfaces)
		_check_animation(kind, original, combined)
		# Check the actual asset import also ran the hook (not just this unit call).
		var imported: Node3D = (load(path) as PackedScene).instantiate()
		var skinned: Array[MeshInstance3D] = _skinned(imported)
		_check(skinned.size() == 1 and skinned[0].mesh.get_surface_count() == expected_surfaces, kind + " production imported asset is batched")
		if skinned.size() == 1:
			_check(skinned[0].get_meta("kaykit_merged_parts", 0) == _skinned(original).size(), kind + " production import merges every body part")
		_check(_triangle_count(imported) == _triangle_count(original), kind + " imported asset retains full-resolution triangle count")
		original.free()
		combined.free()
		imported.free()
	print("KayKit mesh batching: %d failures" % failures)
	quit(1 if failures else 0)

func _skinned(scene: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
		if part.skin != null:
			result.append(part as MeshInstance3D)
	return result

func _triangle_count(scene: Node) -> int:
	var count: int = 0
	for part: Node in scene.find_children("*", "MeshInstance3D", true, false):
		for surface: int in range(part.mesh.get_surface_count()):
			count += part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX].size() / 3
	return count

func _check_geometry(kind: String, original: Node3D, combined: Node3D, expected_surfaces: int) -> void:
	var inputs: Array[MeshInstance3D] = _skinned(original)
	var outputs: Array[MeshInstance3D] = _skinned(combined)
	_check(outputs.size() == 1, kind + " has one batched skinned mesh")
	if outputs.size() != 1:
		return
	var output: MeshInstance3D = outputs[0]
	_check(output.get_meta("kaykit_merged_parts", 0) == inputs.size(), kind + " retains every body part")
	_check(output.mesh.get_surface_count() == expected_surfaces, kind + " distinct body materials retained")
	_check(_triangle_count(original) == _triangle_count(combined), kind + " no full-resolution triangles removed")
	_check(output.skin == inputs[0].skin, kind + " same skin/inverse bind transforms")
	var input_static: Dictionary = {}
	var output_static: Dictionary = {}
	for part: Node in original.find_children("*", "MeshInstance3D", true, false):
		if part.skin == null:
			input_static[str(part.name)] = part
	for part: Node in combined.find_children("*", "MeshInstance3D", true, false):
		if part.skin == null:
			output_static[str(part.name)] = part
	_check(input_static.keys() == output_static.keys(), kind + " rigid hood/cape/helmet remain")
	for key: String in input_static:
		_check(input_static[key].transform.is_equal_approx(output_static[key].transform), kind + " rigid transform: " + key)
		_check(input_static[key].mesh == output_static[key].mesh, kind + " rigid geometry: " + key)
		_check(input_static[key].get_parent().name == output_static[key].get_parent().name, kind + " rigid bone: " + key)
	var expected: Dictionary = _triangle_signatures(inputs)
	var actual: Dictionary = _triangle_signatures(outputs)
	_check(expected == actual, kind + " all triangles, UVs, material and skin weights retained")
	_check(_same_normals(inputs, outputs), kind + " normals retained within mesh encoding precision")
	var generated: ImporterMesh = ImporterMesh.from_mesh(output.mesh)
	for surface: int in range(output.mesh.get_surface_count()):
		var arrays: Array = output.mesh.surface_get_arrays(surface)
		var vertex_count: int = arrays[Mesh.ARRAY_VERTEX].size()
		_check(generated.get_surface_lod_count(surface) > 0, kind + " regenerated LOD levels")
		for lod: int in range(generated.get_surface_lod_count(surface)):
			var indices: PackedInt32Array = generated.get_surface_lod_indices(surface, lod)
			_check(indices.size() % 3 == 0 and indices.size() <= arrays[Mesh.ARRAY_INDEX].size(), kind + " LOD triangle count")
			var valid: bool = true
			for index: int in indices:
				if index < 0 or index >= vertex_count:
					valid = false
					break
			_check(valid, kind + " LOD indices address the combined mesh")
	var input_surfaces: int = 0
	for part: MeshInstance3D in inputs:
		input_surfaces += part.mesh.get_surface_count()
	print("CHECKED %s: %d skinned nodes -> 1, %d -> %d material surfaces; geometry/skin and LOD checked" % [kind, inputs.size(), input_surfaces, output.mesh.get_surface_count()])

func _triangle_signatures(parts: Array[MeshInstance3D]) -> Dictionary:
	var result: Dictionary = {}
	for part: MeshInstance3D in parts:
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var material_id: int = part.mesh.surface_get_material(surface).get_instance_id()
			var vertex_keys: Array[String] = []
			for vertex: int in range(arrays[Mesh.ARRAY_VERTEX].size()):
				var influences: String = ""
				for influence: int in range(4):
					var index: int = vertex * 4 + influence
					influences += "%d:%.4f," % [arrays[Mesh.ARRAY_BONES][index], arrays[Mesh.ARRAY_WEIGHTS][index]]
				vertex_keys.append("%s/%s/%s" % [(arrays[Mesh.ARRAY_VERTEX][vertex] as Vector3).snapped(Vector3.ONE * 0.001), (arrays[Mesh.ARRAY_TEX_UV][vertex] as Vector2).snapped(Vector2.ONE * 0.001), influences])
			var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for triangle: int in range(0, indices.size(), 3):
				var vertices: Array[String] = [vertex_keys[indices[triangle]], vertex_keys[indices[triangle + 1]], vertex_keys[indices[triangle + 2]]]
				# Cyclic rotation is equivalent; swapping vertices changes winding.
				var rotations: Array[String] = ["%s|%s|%s" % [vertices[0], vertices[1], vertices[2]], "%s|%s|%s" % [vertices[1], vertices[2], vertices[0]], "%s|%s|%s" % [vertices[2], vertices[0], vertices[1]]]
				rotations.sort()
				var key: String = "%d/%s" % [material_id, rotations[0]]
				result[key] = int(result.get(key, 0)) + 1
	return result

func _same_normals(inputs: Array[MeshInstance3D], outputs: Array[MeshInstance3D]) -> bool:
	# Re-encoding octahedral normals introduces tiny floating-point differences.
	# Compare values by tolerance, not rounded strings near a rounding boundary.
	var reference: Dictionary = {}
	for part: MeshInstance3D in inputs:
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			for vertex: int in range(arrays[Mesh.ARRAY_VERTEX].size()):
				var position: Vector3 = arrays[Mesh.ARRAY_VERTEX][vertex]
				if not reference.has(position):
					reference[position] = []
				reference[position].append(arrays[Mesh.ARRAY_NORMAL][vertex])
	for part: MeshInstance3D in outputs:
		for surface: int in range(part.mesh.get_surface_count()):
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			for vertex: int in range(arrays[Mesh.ARRAY_VERTEX].size()):
				var position: Vector3 = arrays[Mesh.ARRAY_VERTEX][vertex]
				var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][vertex]
				var match_index: int = -1
				for index: int in range(reference.get(position, []).size()):
					if normal.distance_to(reference[position][index]) < 0.0002:
						match_index = index
						break
				if match_index < 0:
					return false
				reference[position].remove_at(match_index)
	for normals: Array in reference.values():
		if not normals.is_empty():
			return false
	return true

func _check_animation(kind: String, original: Node3D, combined: Node3D) -> void:
	var source: AnimationPlayer = original.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var target: AnimationPlayer = combined.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var source_skeleton: Skeleton3D = original.find_child("Skeleton3D", true, false) as Skeleton3D
	var target_skeleton: Skeleton3D = combined.find_child("Skeleton3D", true, false) as Skeleton3D
	_check(source.get_animation_list() == target.get_animation_list(), kind + " all authored clips retained")
	_check(source_skeleton.get_bone_count() == target_skeleton.get_bone_count(), kind + " skeleton unchanged")
	for clip: StringName in target.get_animation_list():
		var animation: Animation = target.get_animation(clip)
		var base: Node = target.get_node(target.root_node)
		for track: int in range(animation.get_track_count()):
			var path: NodePath = NodePath(animation.track_get_path(track).get_concatenated_names())
			_check(base.get_node_or_null(path) != null, kind + " animation track still resolves: " + str(path))
	# The player rigs author five locomotion/interaction clips; enemy rigs also
	# include combat clips. Sample every authored clip instead of assuming names.
	for clip: StringName in source.get_animation_list():
		for fraction: float in [0.0, 0.3, 0.75]:
			source.play(clip, 0.0)
			target.play(clip, 0.0)
			var time: float = source.get_animation(clip).length * fraction
			source.seek(time, true)
			target.seek(time, true)
			for bone: int in range(source_skeleton.get_bone_count()):
				_check(source_skeleton.get_bone_global_pose(bone).is_equal_approx(target_skeleton.get_bone_global_pose(bone)), kind + " sampled animation pose: " + str(clip))
