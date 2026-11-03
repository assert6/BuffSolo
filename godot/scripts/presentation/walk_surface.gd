class_name WalkSurface
extends RefCounted
## 仅供角色视觉贴地查询；不参与二维移动阻挡。

const LAYER: int = 1 << 5

static func attach_mesh(view: MeshInstance3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "WalkSurface"
	body.collision_layer = LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = view.mesh.create_trimesh_shape()
	body.add_child(shape)
	view.add_child(body)


static func add_box(parent: Node3D, center: Vector3, dimensions: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = "WalkSurface"
	body.position = center
	body.collision_layer = LAYER
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = dimensions
	shape.shape = box
	body.add_child(shape)
	parent.add_child(body)
