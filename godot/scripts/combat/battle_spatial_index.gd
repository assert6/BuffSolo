extends RefCounted
## Transient center-point grid. Values are unit-array indices, never hash order.
## The caller owns exact radius/target filtering and rebuilds at phase boundaries.

const CELL_SIZE: float = 1.0
var _buckets: Dictionary = {}
var _locations: Dictionary = {}

func clear() -> void:
	_buckets.clear()
	_locations.clear()

func insert(index: int, point: Vector2) -> void:
	var cell := Vector2i(floori(point.x / CELL_SIZE), floori(point.y / CELL_SIZE))
	_locations[index] = cell
	if not _buckets.has(cell):
		_buckets[cell] = []
	_buckets[cell].append(index)

func move(index: int, point: Vector2) -> void:
	var cell := Vector2i(floori(point.x / CELL_SIZE), floori(point.y / CELL_SIZE))
	var previous: Vector2i = _locations[index]
	if previous == cell:
		return
	_buckets[previous].erase(index)
	if _buckets[previous].is_empty():
		_buckets.erase(previous)
	insert(index, point)

func bounds(point: Vector2, radius: float) -> Rect2i:
	var first := Vector2i(floori((point.x - radius) / CELL_SIZE), floori((point.y - radius) / CELL_SIZE))
	var last := Vector2i(floori((point.x + radius) / CELL_SIZE), floori((point.y + radius) / CELL_SIZE))
	return Rect2i(first, last - first + Vector2i.ONE)

func query_cells(area: Rect2i, first_index: int = 0) -> Array[int]:
	var found: Array[int] = []
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			var key := Vector2i(x, y)
			if not _buckets.has(key):
				continue
			for index: int in _buckets[key]:
				if index >= first_index:
					found.append(index)
	# Equal-distance targeting and sequential pair resolution follow units order.
	found.sort()
	return found
