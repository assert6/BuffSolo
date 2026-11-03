class_name FreshTerrain
extends RefCounted
## Shared art resources for the lobby paving and the fresh training lane.

const STONE: Material = preload("res://assets/styles/fresh_adventure/stone_path.tres")
const ROAD: Material = preload("res://assets/styles/fresh_adventure/continuous_road.tres")
const GRASS: Material = preload("res://assets/styles/fresh_adventure/grass_ground.tres")
const WOOD: Material = preload("res://assets/styles/fresh_adventure/bridge_wood.tres")
const ROCK: Material = preload("res://assets/styles/fresh_adventure/river_rock.tres")

static func faceted_rock() -> ArrayMesh:
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.75
	sphere.height = 1.3
	sphere.radial_segments = 7
	sphere.rings = 3
	var faces: PackedVector3Array = sphere.get_faces()
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(0, faces.size(), 3):
		var normal: Vector3 = (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).normalized()
		for j: int in range(3):
			surface.set_normal(normal)
			surface.add_vertex(faces[i + j])
	return surface.commit()

static func slab(dimensions: Vector3, bevel: float = 0.08) -> ArrayMesh:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var x: float = dimensions.x * 0.5
	var z: float = dimensions.z * 0.5
	var y: float = dimensions.y * 0.5
	var b: float = minf(bevel, minf(x, z) * 0.3)
	var outline: Array[Vector2] = [Vector2(-x + b, -z), Vector2(x - b, -z),
		Vector2(x, -z + b), Vector2(x, z - b), Vector2(x - b, z),
		Vector2(-x + b, z), Vector2(-x, z - b), Vector2(-x, -z + b)]
	for i: int in range(8):
		var a: Vector2 = outline[i]
		var c: Vector2 = outline[(i + 1) % 8]
		var a_top: Vector3 = Vector3(a.x * (1.0 - b / x), y, a.y * (1.0 - b / z))
		var c_top: Vector3 = Vector3(c.x * (1.0 - b / x), y, c.y * (1.0 - b / z))
		var a_edge: Vector3 = Vector3(a.x, y - minf(b, dimensions.y * 0.4), a.y)
		var c_edge: Vector3 = Vector3(c.x, a_edge.y, c.y)
		_triangle(surface, Vector3(0, y, 0), c_top, a_top)
		_triangle(surface, a_top, c_top, c_edge)
		_triangle(surface, a_top, c_edge, a_edge)
		_triangle(surface, a_edge, c_edge, Vector3(c.x, -y, c.y))
		_triangle(surface, a_edge, Vector3(c.x, -y, c.y), Vector3(a.x, -y, a.y))
	return surface.commit()

static func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	# Store clockwise front faces while retaining the outward geometric normal.
	for point: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		surface.add_vertex(point)
