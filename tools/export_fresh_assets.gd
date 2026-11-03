extends SceneTree
## 将当前程序化美术导出为静态 GLB；不修改运行中的场景与脚本。

var output: String
var failed: bool = false


func _initialize() -> void:
	output = ProjectSettings.globalize_path("res://../source/清新冒险风")
	call_deferred("_run")


func _run() -> void:
	var definition: LaneDefinition = LaneDefinition.new()
	var hero: HeroView = HeroView.new()
	root.add_child(hero)
	hero.set_process(false)
	_export(hero, "角色/warrior.glb")
	hero.free()
	var lane: LaneMap = LaneMap.new()
	lane.build(definition)
	_export(lane, "地图/training_map.glb")
	lane.free()
	var ground: LaneMap = _part(definition, "_build_ground")
	_export_nodes([ground.get_child(0), ground.get_child(1)], "地图/background_ground.glb")
	var tiles: MultiMeshInstance3D = ground.get_child(3) as MultiMeshInstance3D
	_export_instance(tiles, 0, "地图/ground_tile.glb")
	_export_nodes([ground.get_child(4), ground.get_child(5)], "地图/ground_edge.glb", Vector3(0, 0, -5.05))
	ground.free()
	var bridge: LaneMap = _part(definition, "_build_bridge")
	_export_nodes([bridge.get_child(0)], "地图/river.glb")
	bridge.get_child(0).free()
	_export(bridge, "地图/bridge.glb")
	bridge.free()
	for is_core: bool in [false, true]:
		var structure: LaneMap = LaneMap.new()
		structure._build_structure(Vector2.ZERO, true, is_core)
		_export(structure, "建筑/core.glb" if is_core else "建筑/tower.glb")
		structure.free()
	var forest: LaneMap = _part(definition, "_build_forest")
	var trunks: MultiMeshInstance3D = forest.get_child(0) as MultiMeshInstance3D
	var crowns: MultiMeshInstance3D = forest.get_child(1) as MultiMeshInstance3D
	var rocks: MultiMeshInstance3D = forest.get_child(2) as MultiMeshInstance3D
	for index: int in range(2):
		var tree: Node3D = Node3D.new()
		var origin: Vector3 = trunks.multimesh.get_instance_transform(index).origin
		origin.y = 0
		tree.add_child(_instance(trunks, index, origin))
		tree.add_child(_instance(crowns, index * 2, origin))
		tree.add_child(_instance(crowns, index * 2 + 1, origin))
		_export(tree, "装饰/tree_%02d.glb" % (index + 1))
		tree.free()
		_export_instance(rocks, index, "装饰/rock_%02d.glb" % (index + 1))
	forest.free()
	var banners: LaneMap = _part(definition, "_build_banners")
	_export_nodes([banners.get_child(0), banners.get_child(1), banners.get_child(2)], "装饰/banner.glb", Vector3(-26, 0, -5.9))
	banners.free()
	quit(1 if failed else 0)


func _part(definition: LaneDefinition, method: String) -> LaneMap:
	var part: LaneMap = LaneMap.new()
	part.definition = definition
	part._rng.seed = 271828
	part.call(method)
	return part


func _instance(source: MultiMeshInstance3D, index: int, origin: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = source.multimesh.mesh
	node.transform = source.multimesh.get_instance_transform(index)
	node.position -= origin
	var material: StandardMaterial3D = source.material_override.duplicate() as StandardMaterial3D
	material.vertex_color_use_as_albedo = false
	material.albedo_color = source.multimesh.get_instance_color(index)
	node.material_override = material
	return node


func _clone(source: Node) -> Node3D:
	var node: Node3D
	if source is MeshInstance3D:
		var mesh_node: MeshInstance3D = MeshInstance3D.new()
		mesh_node.mesh = source.mesh
		mesh_node.material_override = source.material_override
		node = mesh_node
	else:
		node = Node3D.new()
	if source is Node3D:
		node.transform = source.transform
	if source is MultiMeshInstance3D:
		for index: int in range(source.multimesh.instance_count):
			node.add_child(_instance(source, index))
	for child: Node in source.get_children():
		if child is Node3D and not child is Light3D:
			node.add_child(_clone(child))
	return node


func _export_instance(source: MultiMeshInstance3D, index: int, filename: String) -> void:
	var origin: Vector3 = source.multimesh.get_instance_transform(index).origin
	origin.y = 0
	var node: MeshInstance3D = _instance(source, index, origin)
	_export_nodes([node], filename)
	node.free()


func _export_nodes(nodes: Array, filename: String, origin: Vector3 = Vector3.ZERO) -> void:
	var group: Node3D = Node3D.new()
	for source: Node3D in nodes:
		var child: Node3D = _clone(source)
		child.position -= origin
		group.add_child(child)
	_export(group, filename)
	group.free()


func _export(source: Node3D, filename: String) -> void:
	var scene: Node3D = _clone(source)
	scene.name = filename.get_file().get_basename()
	var document: GLTFDocument = GLTFDocument.new()
	var state: GLTFState = GLTFState.new()
	var result: Error = document.append_from_scene(scene, state)
	var path: String = output.path_join(filename)
	if result == OK:
		result = DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	if result == OK:
		result = document.write_to_filesystem(state, path)
	# 用同一引擎重新读取导出文件，避免仅凭存在就宣布成功。
	if result == OK:
		var imported: GLTFState = GLTFState.new()
		result = document.append_from_file(path, imported)
		if result == OK and imported.get_meshes().is_empty():
			result = ERR_INVALID_DATA
	if result != OK:
		failed = true
		push_error("导出或回读失败：%s (%s)" % [filename, result])
	else:
		print("导出并回读通过：", filename)
	scene.free()
