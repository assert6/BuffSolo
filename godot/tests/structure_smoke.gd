extends SceneTree
## Crystal motion must stay visual-only, pause with the world, and survive art swaps.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  ", message)
	else:
		failures += 1
		push_error(message)

func _run() -> void:
	var map: LaneMap = LaneMap.new()
	root.add_child(map)
	var definition: LaneDefinition = LaneDefinition.new()
	definition.pve = true
	definition.friendly_tower_positions.clear()
	var blockers: Array[Vector3] = definition.blocker_circles()
	for style: String in ["fresh_adventure", "dark_epic"]:
		map.build(definition, style)
		await process_frame
		var structures: Array[FactionStructure] = []
		for node: Node in map.find_children("*", "Node3D", true, false):
			if node is FactionStructure:
				structures.append(node as FactionStructure)
		_check(structures.size() == 3, style + "：PvE 我方一核心、敌方两座塔")
		var sample: FactionStructure = structures[0]
		var base: Transform3D = sample.transform
		var yaw: float = sample.rotor.rotation.y
		await create_timer(0.15).timeout
		_check(not is_equal_approx(sample.rotor.rotation.y, yaw) and sample.transform == base, style + "：只有顶部晶体旋转，基座不移动")
		paused = true
		var frozen: float = sample.phase
		await create_timer(0.12, true).timeout
		_check(sample.phase == frozen, style + "：暂停冻结旋转和浮动")
		paused = false
		var has_ring: bool = false
		for structure: FactionStructure in structures:
			_check(structure._energy.albedo_color == FactionColors.color_for(structure.friendly) and structure._energy.emission_enabled and structure.get_node("CrystalLight") is OmniLight3D, "阵营自发光和照明：" + structure.name)
			for node: Node in structure.find_children("*", "MeshInstance3D", true, false):
				if (node as MeshInstance3D).mesh is TorusMesh:
					has_ring = true
		_check(not has_ring, style + "：建筑不包含圆圈网格")
		_check(definition.blocker_circles() == blockers, style + "：表现升级不改变逻辑阻挡")
	map.queue_free()
	await process_frame
	print("建筑动效检查：失败 %d 项" % failures)
	quit(1 if failures else 0)
