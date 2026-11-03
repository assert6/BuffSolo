class_name ContinuousRoad
extends RefCounted
## 两种风格共用的平坦道路网格；河道断口由调用方指定。

static func mesh(from_x: float, to_x: float, height: float) -> ArrayMesh:
	var vertices: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var colors: PackedColorArray = PackedColorArray()
	var indices: PackedInt32Array = PackedInt32Array()
	var steps: int = ceili((to_x - from_x) / 0.5)
	for i: int in range(steps + 1):
		var x: float = lerpf(from_x, to_x, float(i) / float(steps))
		# 中心线保持笔直，只让边界缓慢变化。
		var half_width: float = 5.03 + 0.23 * sin(x * 0.59) + 0.12 * sin(x * 1.47 + 0.8)
		for row: int in range(9):
			var across: float = float(row - 4) / 4.0
			vertices.append(Vector3(x, height, across * half_width))
			normals.append(Vector3.UP)
			colors.append(Color(1.0 - smoothstep(0.68, 1.0, absf(across)), 0.0, 0.0))
		if i > 0:
			for row: int in range(8):
				var a: int = (i - 1) * 9 + row
				var b: int = i * 9 + row
				indices.append_array(PackedInt32Array([a, b, a + 1, a + 1, b, b + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var result: ArrayMesh = ArrayMesh.new()
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return result
