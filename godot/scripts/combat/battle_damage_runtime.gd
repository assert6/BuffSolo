class_name BattleDamageRuntime
extends RefCounted
## Persistent skill instances. Each retains its accepted cast snapshot and hit memory.

var projectiles: Array[Dictionary] = []
var areas: Array[Dictionary] = []
var _next_id: int = 1

func clear() -> void:
	projectiles.clear()
	areas.clear()
	_next_id = 1

func projectile(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	var distance: float = float(context.definition.range)
	var speed: float = float(effect.speed)
	projectiles.append({"id": _next_id, "skill_id": context.definition.id, "visual": context.definition.visual,
		"origin": world.hero_position, "position": world.hero_position, "direction": context.direction,
		"radius": float(context.definition.radius), "speed": speed, "range": distance, "travelled": 0.0,
		"remaining": distance / speed, "duration": distance / speed, "updated_at": context.get("resolved_at", world.elapsed),
		"context": context, "effect": effect, "hit_ids": {}, "hit_count": 0})
	_next_id += 1

func zone(world: RefCounted, context: Dictionary, effect: Dictionary) -> void:
	areas.append({"id": _next_id, "skill_id": context.definition.id, "visual": context.definition.visual,
		"position": context.endpoint, "radius": float(context.definition.radius), "remaining": float(effect.duration),
		"duration": float(effect.duration), "slow": float(effect.slow), "ticks_left": int(effect.ticks), "next_tick": float(effect.interval),
		"created_at": context.get("resolved_at", world.elapsed), "ticks_done": 0, "context": context, "effect": effect})
	_next_id += 1

func step(world: RefCounted) -> void:
	for projectile_state: Dictionary in projectiles.duplicate():
		var delta: float = maxf(0.0, world.elapsed - float(projectile_state.updated_at))
		projectile_state.updated_at = world.elapsed
		var from: Vector2 = projectile_state.position
		projectile_state.travelled = minf(float(projectile_state.range), float(projectile_state.travelled) + float(projectile_state.speed) * delta)
		var to: Vector2 = Vector2(projectile_state.origin) + Vector2(projectile_state.direction) * float(projectile_state.travelled)
		projectile_state.position = to
		projectile_state.remaining = maxf(0.0, (float(projectile_state.range) - float(projectile_state.travelled)) / float(projectile_state.speed))
		var hits: Array[Dictionary] = []
		if delta > 0.0:
			for unit: Dictionary in world.units:
				if not world._skill_targetable(unit) or projectile_state.hit_ids.has(int(unit.id)):
					continue
				var entry: float = _segment_entry(from, to, unit.position, float(unit.radius) + float(projectile_state.radius))
				if is_finite(entry):
					hits.append({"unit": unit, "entry": entry})
		hits.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.unit.id) < int(b.unit.id) if is_equal_approx(float(a.entry), float(b.entry)) else float(a.entry) < float(b.entry)
		)
		for hit: Dictionary in hits:
			var unit: Dictionary = hit.unit
			projectile_state.hit_ids[int(unit.id)] = true
			var effect: Dictionary = projectile_state.effect.duplicate()
			effect.coefficient = float(effect.coefficient) * pow(float(effect.falloff), int(projectile_state.hit_count))
			projectile_state.hit_count = int(projectile_state.hit_count) + 1
			var actual: float = world._damage_unit(unit, world._skill_damage(projectile_state.context, effect, unit), true, 0, world._skill_hit_context(projectile_state.context))
			world._event("projectile_hit", from.lerp(to, float(hit.entry)), 0, actual, unit.position, {"source_id": 0, "target_id": unit.id, "visual": projectile_state.visual, "radius": projectile_state.radius, "direction": projectile_state.direction, "instance_id": projectile_state.id})
		if float(projectile_state.remaining) <= 0.000001:
			projectiles.erase(projectile_state)
	for area: Dictionary in areas.duplicate():
		var age: float = maxf(0.0, world.elapsed - float(area.created_at))
		var effect: Dictionary = area.effect
		var due: int = mini(int(effect.ticks), int(floor((age + 0.000001) / float(effect.interval))))
		while int(area.ticks_done) < due:
			for unit: Dictionary in world.units:
				if world._skill_targetable(unit) and _inside(area, unit):
					world._damage_unit(unit, world._skill_damage(area.context, effect, unit, bool(effect.direct)), true, 0, world._skill_hit_context(area.context, bool(effect.direct)))
			area.ticks_done = int(area.ticks_done) + 1
			world._event("area_tick", area.position, 0, 0.0, Vector2.INF, {"source_id": 0, "visual": area.visual, "radius": area.radius, "instance_id": area.id, "tick": area.ticks_done})
		area.ticks_left = int(effect.ticks) - int(area.ticks_done)
		area.next_tick = maxf(0.0, (int(area.ticks_done) + 1) * float(effect.interval) - age)
		area.remaining = maxf(0.0, float(area.duration) - age)
		if float(area.remaining) <= 0.000001:
			areas.erase(area)

func slow_for(unit: Dictionary) -> float:
	var slow: float = 0.0
	if int(unit.team) != 1 or unit.kind in ["tower", "core"] or float(unit.hp) <= 0.0 or bool(unit.get("invulnerable", false)):
		return slow
	for area: Dictionary in areas:
		if _inside(area, unit):
			slow = maxf(slow, float(area.slow))
	return minf(0.3 if unit.kind == "boss" else 0.9, slow)

func projectile_snapshot() -> Array[Dictionary]:
	return _public_states(projectiles, ["context", "effect", "updated_at", "hit_ids", "hit_count"])

func area_snapshot() -> Array[Dictionary]:
	return _public_states(areas, ["context", "effect", "created_at", "ticks_done"])

func _public_states(states: Array[Dictionary], private_keys: Array) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for state: Dictionary in states:
		var copy: Dictionary = state.duplicate(true)
		for key: String in private_keys:
			copy.erase(key)
		output.append(copy)
	return output

func _inside(area: Dictionary, unit: Dictionary) -> bool:
	return Vector2(area.position).distance_to(unit.position) <= float(area.radius) + float(unit.radius)

func _segment_entry(from: Vector2, to: Vector2, center: Vector2, radius: float) -> float:
	var offset: Vector2 = from - center
	var motion: Vector2 = to - from
	var c: float = offset.length_squared() - radius * radius
	if c <= 0.0:
		return 0.0
	var a: float = motion.length_squared()
	if a <= 0.000001:
		return INF
	var b: float = 2.0 * offset.dot(motion)
	var discriminant: float = b * b - 4.0 * a * c
	if discriminant < 0.0:
		return INF
	var entry: float = (-b - sqrt(discriminant)) / (2.0 * a)
	return entry if entry >= 0.0 and entry <= 1.0 else INF
