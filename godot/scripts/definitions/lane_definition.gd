class_name LaneDefinition
extends Resource
## 地图视觉与移动阻挡共用定义；避免出现看不见的塔或穿过塔基。

@export var pve: bool = false
const DEFAULT_WALK_BOUNDS: Rect2 = Rect2(-36.0, -4.8, 72.0, 9.6)

@export var walk_bounds: Rect2 = DEFAULT_WALK_BOUNDS
@export var spawn: Vector2 = Vector2(-5.0, 0.0)
@export var river_x: float = 0.0
@export var core_position: Vector2 = Vector2(-30.0, 0.0)
@export var friendly_tower_positions: Array[Vector2] = [Vector2(-10.0, 0.0), Vector2(-20.0, 0.0)]
@export var enemy_core_position: Vector2 = Vector2(30.0, 0.0)
@export var tower_positions: Array[Vector2] = [Vector2(10.0, 0.0), Vector2(20.0, 0.0)]


func blocker_circles() -> Array[Vector3]:
	var result: Array[Vector3] = [
		Vector3(core_position.x, core_position.y, 1.55),
	]
	if not pve:
		result.append(Vector3(enemy_core_position.x, enemy_core_position.y, 1.55))
	for point: Vector2 in friendly_tower_positions + tower_positions:
		result.append(Vector3(point.x, point.y, 1.2))
	return result
