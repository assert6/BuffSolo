class_name PrototypeMovement
extends RefCounted
## 无场景树依赖的单角色移动。完整战斗/单位 AI 在后续阶段实现。

var position: Vector2
var previous_position: Vector2
var velocity: Vector2 = Vector2.ZERO
var facing: Vector2 = Vector2.RIGHT
var tick: int = 0
var settings: PrototypeSettings
var lane: LaneDefinition


func _init(config: PrototypeSettings, map_definition: LaneDefinition) -> void:
	settings = config
	lane = map_definition
	reset()


func reset() -> void:
	position = lane.spawn
	previous_position = position
	velocity = Vector2.ZERO
	facing = Vector2.RIGHT
	tick = 0


func stop() -> void:
	velocity = Vector2.ZERO
	previous_position = position


func step(axis: Vector2, delta: float) -> void:
	if delta <= 0.0 or not axis.is_finite():
		return
	previous_position = position
	var desired: Vector2 = axis.limit_length() * settings.move_speed
	var rate: float = settings.acceleration if desired.length_squared() > 0.0001 else settings.deceleration
	if desired.length_squared() > 0.0001:
		# 转身立即响应输入，反向移动加速减小掉头时的前冲。
		facing = desired.normalized()
		if velocity.dot(desired) < 0.0:
			rate *= 2.0
	velocity = velocity.move_toward(desired, rate * delta)
	position = _slide(position, velocity * delta)
	position = _clamp_to_lane(position)
	velocity = (position - previous_position) / delta
	tick += 1


func _clamp_to_lane(point: Vector2) -> Vector2:
	var margin: float = settings.player_radius
	return Vector2(
		clampf(point.x, lane.walk_bounds.position.x + margin, lane.walk_bounds.end.x - margin),
		clampf(point.y, lane.walk_bounds.position.y + margin, lane.walk_bounds.end.y - margin)
	)


func _slide(origin: Vector2, motion: Vector2) -> Vector2:
	var current: Vector2 = origin
	var remaining: Vector2 = motion
	var circles: Array[Vector3] = lane.blocker_circles()
	for iteration: int in range(3):
		if remaining.length_squared() < 0.0000001:
			break
		var first_t: float = 1.0
		var hit_normal: Vector2 = Vector2.ZERO
		for circle: Vector3 in circles:
			var center: Vector2 = Vector2(circle.x, circle.y)
			var radius: float = circle.z + settings.player_radius
			var relative: Vector2 = current - center
			if relative.length_squared() < radius * radius:
				var normal: Vector2 = relative.normalized() if relative.length_squared() > 0.000001 else Vector2.UP
				current = center + normal * (radius + 0.001)
				relative = current - center
			var a: float = remaining.length_squared()
			var b: float = relative.dot(remaining)
			var c: float = relative.length_squared() - radius * radius
			var discriminant: float = b * b - a * c
			if discriminant < 0.0 or b >= 0.0:
				continue
			var hit_t: float = (-b - sqrt(discriminant)) / a
			if hit_t >= 0.0 and hit_t < first_t:
				first_t = hit_t
				hit_normal = (relative + remaining * hit_t).normalized()
		if hit_normal == Vector2.ZERO:
			current += remaining
			break
		var safe_t: float = maxf(0.0, first_t - 0.001 / remaining.length())
		current += remaining * safe_t
		remaining = (remaining * (1.0 - first_t)).slide(hit_normal)
	return current
