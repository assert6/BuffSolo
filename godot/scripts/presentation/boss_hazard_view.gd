class_name BossHazardView
extends Node3D
## Snapshot-only bolts and armed traps. Simulation owns every hit and expiry.

var bolts: Dictionary = {}
var traps: Dictionary = {}
var _shaft: BoxMesh
var _tip: CylinderMesh
var _ring: TorusMesh
var _metal: StandardMaterial3D
var _glow: StandardMaterial3D

func _ready() -> void:
	_shaft = BoxMesh.new()
	_shaft.size = Vector3(0.7, 0.055, 0.055)
	_tip = CylinderMesh.new()
	_tip.top_radius = 0.0
	_tip.bottom_radius = 0.12
	_tip.height = 0.3
	_tip.radial_segments = 4
	_ring = TorusMesh.new()
	_ring.inner_radius = 0.94
	_ring.outer_radius = 1.0
	_ring.rings = 24
	_ring.ring_segments = 4
	_metal = _material(Color("7a828b"), false)
	_glow = _material(Color("ff845b"), true)

func sync(state: Dictionary) -> void:
	_sync(state.get("boss_projectiles", []), bolts, false)
	_sync(state.get("boss_traps", []), traps, true)
	visible = not bolts.is_empty() or not traps.is_empty()

func clear() -> void:
	hide()
	for nodes: Dictionary in [bolts, traps]:
		for node: Node3D in nodes.values():
			remove_child(node)
			node.queue_free()
		nodes.clear()

func _sync(states: Array, nodes: Dictionary, trap: bool) -> void:
	var live: Dictionary = {}
	for state: Dictionary in states:
		var id: int = int(state.id)
		live[id] = true
		if not nodes.has(id):
			var node: Node3D = Node3D.new()
			node.name = ("BossTrap" if trap else "BossBolt") + str(id)
			add_child(node)
			nodes[id] = node
			if trap:
				_part(node, _ring, _glow, Vector3.ZERO)
				for index: int in range(4):
					var angle: float = index * TAU / 4.0
					_part(node, _tip, _metal, Vector3(cos(angle) * 0.55, 0.16, sin(angle) * 0.55))
			else:
				_part(node, _shaft, _metal, Vector3(-0.3, 0, 0))
				_part(node, _tip, _glow, Vector3(0.12, 0, 0)).rotation.z = -PI * 0.5
		var point: Vector2 = state.position
		var node: Node3D = nodes[id]
		node.position = Vector3(point.x, 0.29 if trap else 1.2, point.y)
		if trap:
			node.scale = Vector3(float(state.radius), 1.0, float(state.radius))
		else:
			var direction: Vector2 = state.direction
			node.rotation.y = -direction.angle()
	for id: int in nodes.keys():
		if not live.has(id):
			remove_child(nodes[id])
			nodes[id].queue_free()
			nodes.erase(id)

func _part(parent: Node3D, mesh: Mesh, material: Material, point: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = point
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _material(color: Color, unshaded: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.65
	if unshaded:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
