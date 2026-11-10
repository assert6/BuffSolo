extends RefCounted
## Convert a viewport cursor into the same world-space intent used by touch casts.


static func direction(camera: Camera3D, source: Vector3, screen_point: Vector2, definition: Dictionary) -> Vector2:
	var shape: String = str(definition.get("shape", ""))
	if shape not in ["line", "cone", "chain", "ground", "movement"] and str(definition.get("slot", "")) != "mobility":
		return Vector2.ZERO
	if not is_instance_valid(camera) or not source.is_finite() or not screen_point.is_finite():
		return Vector2.ZERO
	var ray_origin: Vector3 = camera.project_ray_origin(screen_point)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_point)
	if ray_direction.y >= -0.0001:
		return Vector2.ZERO
	var distance: float = (source.y - ray_origin.y) / ray_direction.y
	if distance < 0.0:
		return Vector2.ZERO
	var point: Vector3 = ray_origin + ray_direction * distance
	var offset: Vector2 = Vector2(point.x - source.x, point.z - source.z)
	if not offset.is_finite():
		return Vector2.ZERO
	if shape == "ground":
		var cast_range: float = float(definition.get("range", 0.0))
		if cast_range <= 0.0:
			return Vector2.ZERO
		var intent: Vector2 = (offset / cast_range).limit_length()
		# Zero is reserved for touch auto-targeting in the existing cast protocol.
		# An explicit cursor at our feet needs a nonzero intent (0.8 mm at range 8).
		return Vector2(0.0001, 0.0) if intent.is_zero_approx() else intent
	return offset.normalized()
