@tool
extends RefCounted
## Merge the modular KayKit bodies at import time. Keep all geometry, skinning,
## materials, animation paths and rigid bone attachments; runtime has no bake cost.

static func merge_scene(scene: Node) -> Node:
	for node: Node in scene.find_children("*", "Skeleton3D", true, false):
		_merge_skeleton(scene, node as Skeleton3D)
	return scene

static func _merge_skeleton(scene: Node, skeleton: Skeleton3D) -> void:
	var parts: Array[MeshInstance3D] = []
	for child: Node in skeleton.get_children():
		if child is MeshInstance3D and _compatible(child as MeshInstance3D):
			parts.append(child as MeshInstance3D)
	if parts.size() < 2:
		return
	var first: MeshInstance3D = parts[0]
	# These models have one shared skin and identical local transforms. If an
	# upstream asset changes, retain its independent part instead of rebinding it.
	var matching: Array[MeshInstance3D] = []
	for part: MeshInstance3D in parts:
		if part.skin == first.skin and part.transform.is_equal_approx(first.transform) and part.cast_shadow == first.cast_shadow and part.layers == first.layers:
			matching.append(part)
	if matching.size() < 2:
		return
	# KayKit animates the skeleton only. Keep modular nodes if a future source
	# animation starts targeting their transforms or visibility directly.
	for node: Node in scene.find_children("*", "AnimationPlayer", true, false):
		var player: AnimationPlayer = node as AnimationPlayer
		var animation_root: Node = player.get_node(player.root_node)
		for clip: StringName in player.get_animation_list():
			var animation: Animation = player.get_animation(clip)
			for track: int in range(animation.get_track_count()):
				var target_path: NodePath = NodePath(animation.track_get_path(track).get_concatenated_names())
				var target: Node = animation_root.get_node_or_null(target_path)
				if target is MeshInstance3D and matching.has(target):
					return

	var groups: Array[Dictionary] = []
	for part: MeshInstance3D in matching:
		for surface: int in range(part.mesh.get_surface_count()):
			var material: Material = part.get_active_material(surface)
			var flags: int = part.mesh.surface_get_format(surface) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
			var arrays: Array = part.mesh.surface_get_arrays(surface)
			var group_index: int = -1
			for index: int in range(groups.size()):
				if groups[index].material == material and groups[index].flags == flags and _same_layout(groups[index].arrays, arrays):
					group_index = index
					break
			if group_index < 0:
				groups.append({"material":material, "flags":flags, "arrays":arrays.duplicate(true)})
			else:
				_append_arrays(groups[group_index].arrays, arrays)

	var merged: ImporterMesh = ImporterMesh.new()
	for group: Dictionary in groups:
		merged.add_surface(Mesh.PRIMITIVE_TRIANGLES, group.arrays, [], {}, group.material, "KayKitBody", int(group.flags))
	# Rebuild LODs for the combined surface instead of losing imported LODs.
	# Bind-rest transforms keep the error metric in the original model's space.
	var bone_transforms: Array[Transform3D] = []
	for bind: int in range(first.skin.get_bind_count()):
		var bone: int = skeleton.find_bone(first.skin.get_bind_name(bind))
		if bone < 0:
			bone = first.skin.get_bind_bone(bind)
		bone_transforms.append(skeleton.get_bone_global_rest(bone) * first.skin.get_bind_pose(bind) if bone >= 0 else Transform3D.IDENTITY)
	merged.generate_lods(60.0, 0.0, bone_transforms)
	var combined: ArrayMesh = merged.get_mesh()
	combined.resource_name = "KayKitCombinedBody"
	first.mesh = combined
	first.material_override = null
	for surface: int in range(first.get_surface_override_material_count()):
		first.set_surface_override_material(surface, null)
	first.set_meta("kaykit_merged_parts", matching.size())
	for index: int in range(1, matching.size()):
		var part: MeshInstance3D = matching[index]
		skeleton.remove_child(part)
		part.free()

static func _compatible(part: MeshInstance3D) -> bool:
	if part.skin == null or part.mesh == null or part.mesh.get_blend_shape_count() != 0 or part.get_child_count() != 0:
		return false
	if part.skeleton != NodePath("..") or part.material_overlay != null or not part.visible:
		return false
	for surface: int in range(part.mesh.get_surface_count()):
		if part.mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES:
			return false
		var arrays: Array = part.mesh.surface_get_arrays(surface)
		if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_INDEX] == null:
			return false
		for custom: int in range(Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM3 + 1):
			if arrays[custom] != null:
				return false
	return true

static func _same_layout(left: Array, right: Array) -> bool:
	for index: int in range(Mesh.ARRAY_MAX):
		if typeof(left[index]) != typeof(right[index]):
			return false
	return true

static func _append_arrays(target: Array, source: Array) -> void:
	var offset: int = target[Mesh.ARRAY_VERTEX].size()
	for index: int in range(Mesh.ARRAY_MAX):
		if source[index] == null:
			continue
		if index == Mesh.ARRAY_INDEX:
			var indices: PackedInt32Array = source[index].duplicate()
			for vertex: int in range(indices.size()):
				indices[vertex] += offset
			target[index].append_array(indices)
		else:
			target[index].append_array(source[index])
