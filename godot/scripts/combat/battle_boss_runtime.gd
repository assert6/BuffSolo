class_name BattleBossRuntime
extends RefCounted
## Authoritative enemy bolts, armed traps and arbalist recoil; no scene nodes.

const Bosses = preload("res://scripts/combat/battle_boss_catalog.gd")
const Geometry = preload("res://scripts/combat/battle_damage_runtime.gd")
const RECOIL_DISTANCE: float = 0.45
const RECOIL_DURATION: float = 0.18
var bolts: Array[Dictionary] = []
var traps: Array[Dictionary] = []
var hero_slow_left: float = 0.0
var _next_id: int = 1
var _recoil: Dictionary = {}
var _geometry = Geometry.new()

func clear() -> void:
	bolts.clear()
	traps.clear()
	hero_slow_left = 0.0
	_recoil.clear()
	_next_id = 1

func step(world: RefCounted, delta: float) -> void:
	hero_slow_left = maxf(0.0, hero_slow_left - delta)
	for bolt: Dictionary in bolts.duplicate():
		var source: Dictionary = world._find(int(bolt.source_id))
		if source.is_empty() or float(source.hp) <= 0.0:
			bolts.erase(bolt)
			continue
		var from: Vector2 = bolt.position
		var dt: float = maxf(0.0, world.elapsed - float(bolt.updated_at))
		bolt.updated_at = world.elapsed
		bolt.travelled = minf(float(bolt.range), float(bolt.travelled) + float(bolt.speed) * dt)
		var to: Vector2 = Vector2(bolt.origin) + Vector2(bolt.direction) * float(bolt.travelled)
		bolt.position = to
		bolt.remaining = maxf(0.0, (float(bolt.range) - float(bolt.travelled)) / float(bolt.speed))
		var hit: Dictionary = {}
		var nearest: float = INF
		var candidates: Array[Dictionary] = []
		if world.hero_hp > 0.0:
			candidates.append({"id": 0, "position": world.hero_position, "radius": 0.4})
		for unit: Dictionary in world.units:
			if int(unit.team) == 0 and unit.kind != "core" and float(unit.hp) > 0.0:
				candidates.append(unit)
		for target: Dictionary in candidates:
			var entry: float = _geometry._segment_entry(from, to, target.position, float(target.radius) + float(bolt.radius))
			if entry < nearest:
				nearest = entry
				hit = target
		if not hit.is_empty():
			# A fan can hit several units, but never shotgun one unit with all rays.
			var hit_ids: Dictionary = bolt.hit_ids
			if not hit_ids.has(int(hit.id)):
				hit_ids[int(hit.id)] = true
				if int(hit.id) == 0:
					world._damage_hero(float(bolt.damage), int(bolt.source_id))
				else:
					world._damage_unit(hit, float(bolt.damage), false, int(bolt.source_id))
			world._event("cast", from.lerp(to, nearest), 1, 0.0, Vector2.INF, {"visual": "boss_bolt_hit", "direction": bolt.direction, "source_id": bolt.source_id})
			bolts.erase(bolt)
		elif float(bolt.remaining) <= 0.000001:
			bolts.erase(bolt)
	for trap: Dictionary in traps.duplicate():
		var source: Dictionary = world._find(int(trap.source_id))
		trap.remaining = maxf(0.0, float(trap.expires_at) - world.elapsed)
		if source.is_empty() or float(source.hp) <= 0.0 or float(trap.remaining) <= 0.0:
			traps.erase(trap)
			continue
		var triggered: bool = false
		if world.hero_hp > 0.0 and Vector2(trap.position).distance_to(world.hero_position) <= float(trap.radius) + 0.4:
			triggered = true
			world._damage_hero(float(trap.damage), int(trap.source_id))
			if world.hero_hp > 0.0 and world.protection_left <= 0.0:
				hero_slow_left = 2.0
		for unit: Dictionary in world.units:
			if int(unit.team) == 0 and unit.kind != "core" and float(unit.hp) > 0.0 and Vector2(trap.position).distance_to(unit.position) <= float(trap.radius) + float(unit.radius):
				triggered = true
				world._damage_unit(unit, float(trap.damage), false, int(trap.source_id))
				unit["boss_slow_until"] = world.elapsed + 2.0
		if triggered:
			world._event("cast", trap.position, 1, 0.0, Vector2.INF, {"visual": "boss_trap_hit", "radius": trap.radius, "source_id": trap.source_id})
			traps.erase(trap)

func fire(world: RefCounted, boss: Dictionary, direction: Vector2, damage: float, count: int = 1) -> void:
	boss.facing = direction
	var hit_ids: Dictionary = {}
	for index: int in range(count):
		var angle: float = deg_to_rad(-25.0 + 50.0 * float(index) / float(count - 1)) if count > 1 else 0.0
		var aim: Vector2 = direction.rotated(angle).normalized()
		var origin: Vector2 = Vector2(boss.position) + aim * (float(boss.radius) + 0.15)
		bolts.append({"id": _next_id, "source_id": boss.id, "origin": origin, "position": origin, "direction": aim, "damage": damage,
			"speed": 7.0, "radius": 0.18, "range": 11.0, "travelled": 0.0, "remaining": 11.0 / 7.0, "updated_at": world.elapsed, "hit_ids": hit_ids})
		_next_id += 1
	world._event("attack", boss.position, 1, 0.0, Vector2.INF, {"source_id": boss.id, "boss_id": Bosses.ARBALIST, "visual": "projectile", "direction": direction})
	if world.boss_phase == 2:
		_begin_recoil(world, boss)

func arm_trap(world: RefCounted, warning: Dictionary) -> void:
	traps.append({"id": _next_id, "source_id": warning.source_id, "position": warning.position, "radius": warning.radius,
		"damage": warning.damage, "expires_at": world.elapsed + 6.0, "remaining": 6.0})
	_next_id += 1

func begin_skill(world: RefCounted, boss: Dictionary) -> void:
	var target: Dictionary = world._unit_target(boss)
	if target.is_empty():
		return
	var direction: Vector2 = Vector2(boss.position).direction_to(target.position)
	boss.facing = direction
	var fan: bool = world._boss_skill_index % 2 == 0
	world._boss_skill_index += 1
	world._boss_skill_left = 6.0
	var point: Vector2 = boss.position if fan else (world.hero_position if world.hero_hp > 0.0 else target.position)
	world.warnings.append({"id": world._next_id, "source_id": boss.id, "kind": "fan" if fan else "circle", "position": point, "direction": direction,
		"radius": 11.0 if fan else 1.1, "angle": 50.0, "remaining": 1.0, "duration": 1.0,
		"effect": "boss_fan" if fan else "boss_trap", "damage": (70.0 if fan else 120.0) * world.floor_multiplier(world.floor_number), "count": 5 if world.boss_phase == 2 else 3})
	world._next_id += 1
	boss.windup = 0.0
	world._event("attack_start", boss.position, 1, 0.0, point + direction, {"source_id": boss.id, "boss_id": Bosses.ARBALIST, "visual": "boss_aim", "duration": 1.0})

func is_recoiling(boss: Dictionary) -> bool:
	return not _recoil.is_empty() and int(_recoil.id) == int(boss.id)

func advance_recoil(world: RefCounted, boss: Dictionary, delta: float) -> bool:
	if not is_recoiling(boss):
		return false
	_recoil.left = maxf(0.0, float(_recoil.left) - delta)
	# Kick backward quickly, then ease to a stop while keeping the aim unchanged.
	var progress: float = 1.0 - pow(float(_recoil.left) / RECOIL_DURATION, 3.0)
	boss.position = Vector2(_recoil.from).lerp(_recoil.to, progress)
	if world._grid_active:
		world._unit_grid.move(int(world._query_indices[int(boss.id)]), boss.position)
	if float(_recoil.left) <= 0.0:
		_recoil.clear()
	return true

func _begin_recoil(world: RefCounted, boss: Dictionary) -> void:
	var backward: Vector2 = -Vector2(boss.facing).normalized()
	var origin: Vector2 = boss.position
	var destination: Vector2 = origin
	# Stop along this ray at an obstacle; never turn a blocked kick into a sidestep.
	var steps: int = ceili(RECOIL_DISTANCE / 0.03)
	for index: int in range(1, steps + 1):
		var point: Vector2 = origin + backward * RECOIL_DISTANCE * float(index) / float(steps)
		if not world._clamp_point(point, float(boss.radius)).is_equal_approx(point) or not world._project_out_of_buildings(point, float(boss.radius)).is_equal_approx(point):
			break
		destination = point
	_recoil = {"id": boss.id, "from": origin, "to": destination, "left": RECOIL_DURATION} if destination.distance_to(origin) > 0.001 else {}

func snapshot(states: Array[Dictionary]) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for state: Dictionary in states:
		var copy: Dictionary = state.duplicate(true)
		for key: String in ["damage", "updated_at", "hit_ids", "expires_at"]:
			copy.erase(key)
		output.append(copy)
	return output
