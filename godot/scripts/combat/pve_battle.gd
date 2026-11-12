class_name PveBattle
extends RefCounted
## Pure battle state: no nodes, scene time, input polling, animations, or UI dependencies.

const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Modifiers = preload("res://scripts/combat/battle_modifiers.gd")
const Effects = preload("res://scripts/combat/battle_effect_registry.gd")
const Professions = preload("res://scripts/combat/profession_catalog.gd")
const Passives = preload("res://scripts/combat/battle_passives.gd")
const Buffs = preload("res://scripts/combat/battle_buffs.gd")
const DamageRuntime = preload("res://scripts/combat/battle_damage_runtime.gd")
const SpatialIndex = preload("res://scripts/combat/battle_spatial_index.gd")
const Bosses = preload("res://scripts/combat/battle_boss_catalog.gd")
const BossRuntime = preload("res://scripts/combat/battle_boss_runtime.gd")
const HERO_ID: int = 0
const LIMIT: float = 300.0
const LEVEL_CAP: int = 12
const SPAWN: Vector2 = Vector2(-26, 0)
const BOSS_RADIUS: float = 1.2
const BOSS_SPAWN_AHEAD: float = 5.0
const GRID_MIN_UNITS: int = 24
const LOCAL_TARGET_RADIUS: float = 1.0
# KayKit Death_A lasts 0.8s; settle after the fall with a small visual margin.
const MINION_XP_DELAY: float = 0.9
const BOSS_SPAWN_TIME: float = 60.0
const BOSS_SPAWN_WARNING: float = 1.0

var floor_number: int = 1
var walk_bounds: Rect2 = LaneDefinition.DEFAULT_WALK_BOUNDS
var profession_id: String = "warrior"
var profession: Dictionary = {}
var passives = Passives.new()
var buffs = Buffs.new()
var damage_runtime = DamageRuntime.new()
var boss_runtime = BossRuntime.new()
var hero_shield: float:
	get:
		return buffs.shield_total()
var shield_max: float:
	get:
		return buffs.shield_capacity()
var elapsed: float = 0.0
var result: String = ""
var hero_position: Vector2 = Vector2(-5, 0)
var hero_facing: Vector2 = Vector2.RIGHT
var hero_hp: float = 1100.0
var max_hp: float = 1100.0
var level: int = 1
var xp: int = 0
var deaths: int = 0
var respawn_left: float = 0.0
var protection_left: float = 0.0
var boss_state: String = "waiting"
var boss_phase: int = 1
var units: Array[Dictionary] = []
var warnings: Array[Dictionary] = []
var events: Array[Dictionary] = []
var cooldowns: Dictionary = {"damage": 0.0, "buff": 0.0, "mobility": 0.0}
var loadout: Dictionary = Catalog.warrior_loadout()
var skill_definitions: Dictionary = {}
var card_definitions: Array[Dictionary] = Catalog.cards()
var draft_options: Array[Dictionary] = []
var modifiers = Modifiers.new()
var effects = Effects.new()
var stats: Dictionary = {}
var seed_value: int = 17
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_id: int = 1
var _next_event_id: int = 1
var _next_action_id: int = 1
var _wave_left: float = 12.0
var _boss_warning_left: float = 0.0
var _boss_spawn_position: Vector2 = Vector2.ZERO
var _boss_skill_left: float = 3.0
var _boss_skill_index: int = 0
var _basic_left: float = 0.0
var _basic_windup: float = 0.0
var _basic_target: int = -1
var auto_attack_enabled: bool = true
var auto_attack_suspended: bool = false
var _auto_attack_left: float = 0.0
var _pending_cast: Dictionary = {}
var _motion_request: Dictionary = {}
var _pending_drafts: int = 0
var _pending_death_xp: Array[Dictionary] = []
var _rage_left: float = 0.0
var _rage_amount: float = 0.0
var _rage_status: Dictionary = {}
var _hero_root_left: float = 0.0
var _hero_stun_left: float = 0.0
var _stealth_left: float = 0.0
var _shadow_return: Dictionary = {}
var _mobility_state: Dictionary = {}
# Scope caches to a unit-update/separation pass: skills, fixtures and debugging
# can edit the public dictionaries between passes without leaving stale queries.
var _unit_grid = SpatialIndex.new()
var _queries_active: bool = false
var _grid_active: bool = false
var _query_buildings: Array[Dictionary] = []
var _query_enemies: Dictionary = {}
var _query_by_id: Dictionary = {}
var _query_indices: Dictionary = {}
var _query_max_mobile_radius: float = 0.0
var _step_query_scope: bool = false

func _init(floor_value: int = 1, profession_value: String = "warrior", loadout_value: Dictionary = {}) -> void:
	restart(floor_value, profession_value, loadout_value)

static func floor_multiplier(floor_value: int) -> float:
	return pow(1.17, maxi(1, floor_value) - 1)

func restart(floor_value: int = 1, profession_value: String = "", loadout_value: Dictionary = {}) -> void:
	_end_unit_queries()
	loadout = Catalog.sanitize_loadout(loadout if loadout_value.is_empty() else loadout_value)
	if not profession_value.is_empty():
		profession_id = profession_value if Professions.supports(profession_value) else "warrior"
	profession = Professions.definition(profession_id)
	passives.configure(profession)
	buffs.clear()
	damage_runtime.clear()
	boss_runtime.clear()
	floor_number = clampi(floor_value, 1, 10)
	elapsed = 0.0
	result = ""
	hero_position = Vector2(-5, 0)
	hero_facing = Vector2.RIGHT
	level = 1
	xp = 0
	deaths = 0
	respawn_left = 0.0
	protection_left = 0.0
	boss_state = "waiting"
	boss_phase = 1
	units.clear()
	warnings.clear()
	events.clear()
	draft_options.clear()
	modifiers = Modifiers.new()
	stats = modifiers.hero_stats(level, profession_id)
	max_hp = stats.max_hp
	hero_hp = max_hp
	_rng.seed = seed_value + floor_number
	_next_id = 1
	_next_event_id = 1
	_next_action_id = 1
	_wave_left = 12.0
	_boss_warning_left = 0.0
	_boss_spawn_position = Vector2.ZERO
	_boss_skill_left = 3.0
	_boss_skill_index = 0
	_basic_left = 0.0
	_basic_windup = 0.0
	_basic_target = -1
	_auto_attack_left = 0.0
	auto_attack_suspended = false
	_pending_cast.clear()
	_motion_request.clear()
	_pending_drafts = 0
	_pending_death_xp.clear()
	_rage_left = 0.0
	_rage_amount = 0.0
	_rage_status.clear()
	_hero_root_left = 0.0
	_hero_stun_left = 0.0
	_stealth_left = 0.0
	_shadow_return.clear()
	_mobility_state.clear()
	skill_definitions.clear()
	for slot: String in loadout:
		skill_definitions[slot] = Catalog.skill(loadout[slot])
		cooldowns[slot] = 0.0
	_spawn("core", 0, Vector2(-30, 0), 3500.0, 0.0, 1.55, 0.0)
	var outer: Dictionary = _spawn("tower", 1, Vector2(10, 0), 1200.0 * pow(1.12, floor_number - 1), 70.0 * pow(1.08, floor_number - 1), 1.2, 7.0)
	outer["tier"] = 0
	var inner: Dictionary = _spawn("tower", 1, Vector2(20, 0), 1500.0 * pow(1.12, floor_number - 1), 85.0 * pow(1.08, floor_number - 1), 1.2, 7.0)
	inner["tier"] = 1
	_spawn_wave(true)

func step(delta: float, player_position: Vector2, facing: Vector2, moving: bool, attack_held: bool) -> void:
	if delta <= 0.0 or not result.is_empty() or not draft_options.is_empty():
		return
	if hero_hp > 0.0 and _pending_drafts > 0:
		_open_draft()
		if not draft_options.is_empty():
			return
	# No events at or beyond the deadline are accepted, including one large test step.
	if elapsed + delta >= LIMIT:
		elapsed = LIMIT
		result = "timeout"
		boss_runtime.clear()
		_pending_death_xp.clear()
		_cancel_mobility("result")
		_shadow_return.clear()
		_stealth_left = 0.0
		_clear_skill_outputs()
		return
	elapsed += delta
	if hero_hp > 0.0 and _motion_request.is_empty():
		if not _motion_locked() and player_position.is_finite():
			hero_position = player_position
		else:
			_motion_request = {"position": hero_position, "respawn": false}
	if facing.length_squared() > 0.0001 and facing.is_finite():
		hero_facing = facing.normalized()
	for slot: String in cooldowns:
		cooldowns[slot] = maxf(0.0, float(cooldowns[slot]) - delta)
	_basic_left = maxf(0.0, _basic_left - delta)
	_auto_attack_left = maxf(0.0, _auto_attack_left - delta)
	_rage_left = maxf(0.0, _rage_left - delta)
	_hero_root_left = maxf(0.0, _hero_root_left - delta)
	_hero_stun_left = maxf(0.0, _hero_stun_left - delta)
	_stealth_left = maxf(0.0, _stealth_left - delta)
	if not _shadow_return.is_empty():
		_shadow_return.remaining = maxf(0.0, float(_shadow_return.remaining) - delta)
		if float(_shadow_return.remaining) <= 0.000001:
			_shadow_return.clear()
	protection_left = maxf(0.0, protection_left - delta)
	if hero_hp > 0.0:
		passives.advance(delta)
		var changes: Dictionary = buffs.advance(delta)
		for healing: Dictionary in changes.healing:
			_heal_hero(float(healing.amount), str(healing.id))
		if bool(changes.stats_changed):
			_refresh_attack_speed()
	if hero_hp <= 0.0:
		respawn_left = maxf(0.0, respawn_left - delta)
		if respawn_left <= 0.0:
			hero_hp = max_hp
			hero_position = SPAWN
			_motion_request = {"position": SPAWN, "respawn": true}
			protection_left = 2.0
			_event("respawn", hero_position, 0)
	if hero_hp > 0.0:
		_step_mobility(delta)
		if _mobility_state.is_empty() and _hero_stun_left <= 0.0:
			_step_hero(delta, moving, attack_held)
	damage_runtime.step(self)
	boss_runtime.step(self, delta)
	_wave_left -= delta
	if _wave_left <= 0.0:
		_wave_left += 12.0
		_spawn_wave(false)
	_step_boss_spawn(delta)
	_step_warnings(delta)
	_refresh_zone_slows()
	_step_query_scope = true
	_step_units(delta)
	_separate_units()
	_step_query_scope = false
	_end_unit_queries()
	_refresh_zone_slows()
	_resolve_result()
	_settle_death_xp()
	_cleanup_dead()
	if result.is_empty() and hero_hp > 0.0:
		_open_draft()

func cast(slot: String, direction: Vector2 = Vector2.ZERO) -> bool:
	if not result.is_empty() or hero_hp <= 0.0 or not draft_options.is_empty() or not skill_definitions.has(slot):
		return false
	if _hero_stun_left > 0.0 or not _mobility_state.is_empty():
		return false
	var definition: Dictionary = effective_skill(slot)
	var secondary: bool = slot == "mobility" and _return_available(definition)
	if float(cooldowns.get(slot, 0.0)) > 0.0 and not secondary:
		return false
	if not _pending_cast.is_empty() and slot != "mobility":
		return false
	if slot == "mobility" and _hero_root_left > 0.0:
		return false
	var aim: Vector2 = _skill_direction(definition, direction)
	var endpoint: Vector2 = hero_position
	var target_id: int = -1
	if slot == "damage":
		var preview: Dictionary = preview_skill(slot, direction)
		if not bool(preview.valid):
			return false
		endpoint = preview.endpoint
		aim = preview.direction
		target_id = int(preview.target_id)
	if slot == "mobility":
		endpoint = _return_endpoint() if secondary else _movement_endpoint(definition, aim)
		if not endpoint.is_finite() or endpoint.distance_to(hero_position) < 0.02:
			return false
		if secondary:
			aim = hero_position.direction_to(endpoint)
	protection_left = 0.0
	_stealth_left = 0.0
	if _basic_target >= 0 or not _pending_cast.is_empty():
		_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID})
	_basic_target = -1
	_basic_windup = 0.0
	_pending_cast = {"definition": definition, "slot": slot, "direction": aim, "remaining": float(definition.windup), "attack": _attack_value(), "origin": hero_position, "endpoint": endpoint, "target_id": target_id, "secondary": secondary, "action_id": _new_action_id(), "passive_targets": {}, "skill_bonus": modifiers.bonus("skill_damage"), "crit": stats.crit, "crit_damage": stats.crit_damage}
	# Charge is spent on accepted casting, and its multiplier belongs to this whole instance.
	_pending_cast["damage_multiplier"] = buffs.consume_skill_charge(slot)
	if secondary:
		_shadow_return.clear()
	else:
		cooldowns[slot] = float(definition.cooldown)
	if float(definition.windup) > 0.0:
		_event("attack_start", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID, "visual": definition.get("visual", ""), "direction": aim, "duration": float(definition.windup), "radius": float(definition.radius)})
	if float(definition.windup) <= 0.0:
		_finish_cast()
	return true

func effective_skill(slot: String) -> Dictionary:
	var definition: Dictionary = skill_definitions.get(slot, {}).duplicate(true)
	if definition.is_empty():
		return definition
	definition.cooldown = modifiers.cooldown(slot, float(definition.cooldown))
	if slot == "damage":
		definition.radius = float(definition.radius) * (1.0 + minf(1.0, modifiers.bonus("damage_radius")))
	return definition

func take_motion_request() -> Dictionary:
	var request: Dictionary = _motion_request.duplicate()
	_motion_request.clear()
	return request

func preview_position(direction: Vector2) -> Vector2:
	var definition: Dictionary = effective_skill("mobility")
	if not _mobility_state.is_empty():
		return _mobility_state.target
	if _return_available(definition):
		var endpoint: Vector2 = _return_endpoint()
		return endpoint if endpoint.is_finite() else hero_position
	return _movement_endpoint(definition, _skill_direction(definition, direction))

func preview_skill(slot: String, direction: Vector2 = Vector2.ZERO) -> Dictionary:
	var definition: Dictionary = effective_skill(slot)
	if definition.is_empty():
		return {"valid": false}
	var shape: String = str(definition.get("shape", "movement" if slot == "mobility" else "circle"))
	var aim: Vector2 = _skill_direction(definition, direction)
	var endpoint: Vector2 = hero_position
	var target_id: int = -1
	var valid: bool = true
	if slot == "mobility":
		endpoint = preview_position(direction)
	elif shape == "ground":
		if direction.is_finite() and not direction.is_zero_approx():
			endpoint = hero_position + direction.limit_length(1.0) * float(definition.range)
		else:
			var target: Dictionary = _skill_target(float(definition.range))
			endpoint = target.position if not target.is_empty() else hero_position + aim * float(definition.range)
			if not target.is_empty():
				target_id = int(target.id)
		endpoint = _clamp_point(endpoint, 0.0)
		if hero_position.distance_squared_to(endpoint) > 0.0001:
			aim = hero_position.direction_to(endpoint)
	elif shape == "chain":
		var target: Dictionary = _skill_target(float(definition.range), direction)
		valid = not target.is_empty()
		if valid:
			endpoint = target.position
			target_id = int(target.id)
			aim = hero_position.direction_to(endpoint)
	elif shape in ["line", "cone"]:
		var reach: float = float(definition.range) if shape == "line" else float(definition.radius)
		if direction.is_zero_approx():
			var target: Dictionary = _skill_target(reach)
			if not target.is_empty():
				aim = hero_position.direction_to(target.position)
				target_id = int(target.id)
		endpoint = hero_position + aim * reach
	return {"shape": shape, "origin": hero_position, "target_position": endpoint, "endpoint": endpoint, "direction": aim,
		"radius": float(definition.radius), "range": float(definition.range), "length": float(definition.radius) if shape == "cone" else float(definition.range),
		"angle": float(definition.get("angle", 360.0)), "target_id": target_id, "valid": valid}

func _skill_targetable(unit: Dictionary) -> bool:
	return not unit.is_empty() and int(unit.team) == 1 and float(unit.hp) > 0.0 and unit.kind not in ["tower", "core"] and not bool(unit.get("invulnerable", false))

func _skill_target(distance_limit: float, direction: Vector2 = Vector2.ZERO) -> Dictionary:
	var best: Dictionary = {}
	var score: float = INF
	for unit: Dictionary in units:
		if not _skill_targetable(unit):
			continue
		var offset: Vector2 = Vector2(unit.position) - hero_position
		if offset.length() > distance_limit:
			continue
		var candidate: float = offset.length()
		if direction.is_finite() and direction.length_squared() > 0.0001:
			candidate = absf(direction.angle_to(offset)) * 100.0 + offset.length()
		if candidate < score:
			best = unit
			score = candidate
	return best

func consume_events() -> Array[Dictionary]:
	var output: Array[Dictionary] = events.duplicate(true)
	events.clear()
	return output

func snapshot() -> Dictionary:
	var core: Dictionary = _find_kind("core")
	var boss: Dictionary = _find_kind("boss")
	var boss_definition: Dictionary = Bosses.for_floor(floor_number)
	var info: Dictionary = {}
	for slot: String in skill_definitions:
		var definition: Dictionary = effective_skill(slot)
		info[slot] = {"id": definition.id, "name": definition.name, "cooldown": cooldowns[slot], "duration": definition.cooldown, "radius": definition.radius, "range": definition.range, "shape": definition.get("shape", "movement" if slot == "mobility" else "circle"), "angle": definition.get("angle", 360.0)}
		if slot == "mobility":
			info[slot]["secondary"] = _return_available(definition)
			info[slot]["remaining"] = float(_shadow_return.get("remaining", 0.0))
	return {"floor_number": floor_number, "elapsed": elapsed, "result": result,
		"profession_id": profession_id, "stats": stats.duplicate(true), "base_stats": Professions.level_stats(profession_id, level), "passive_state": passives.snapshot(),
		"hero_hp": hero_hp, "max_hp": max_hp, "hero_position": hero_position, "hero_facing": hero_facing,
		"level": level, "level_cap": LEVEL_CAP, "xp": xp, "xp_needed": xp_needed(), "deaths": deaths, "respawn_left": respawn_left,
		"protection_left": protection_left, "rage_left": _rage_left, "root_left": _hero_root_left,
		"active_buffs": _active_buffs(), "hero_shield": hero_shield, "shield_max": shield_max,
		"mobility_state": _mobility_snapshot(), "shadow_return": _shadow_return.duplicate(true), "hero_stealth_left": _stealth_left, "motion_locked": _motion_locked(), "stun_left": _hero_stun_left,
		"projectiles": damage_runtime.projectile_snapshot(), "areas": damage_runtime.area_snapshot(),
		"move_speed_multiplier": hero_move_speed_multiplier(), "boss_slow_left": boss_runtime.hero_slow_left,
		"move_speed": stats.move_speed * (0.7 if boss_runtime.hero_slow_left > 0.0 else 1.0), "basic_range": stats.basic_range,
		"core_hp": core.get("hp", 0.0), "core_max_hp": core.get("max_hp", 3500.0),
		"boss_hp": boss.get("hp", 0.0), "boss_max_hp": boss.get("max_hp", boss_definition.health * floor_multiplier(floor_number)),
		"boss_id": boss_definition.id, "boss_name": boss_definition.name,
		"boss_projectiles": boss_runtime.snapshot(boss_runtime.bolts), "boss_traps": boss_runtime.snapshot(boss_runtime.traps),
		"boss_state": boss_state, "boss_phase": boss_phase, "boss_spawn_remaining": boss_spawn_remaining(),
		"skill_info": info, "draft_options": draft_options.duplicate(true), "card_counts": modifiers.counts.duplicate(),
		"units": units.duplicate(true), "warnings": warnings.duplicate(true), "events": events.duplicate(true)}

func xp_needed() -> int:
	return 20 + 10 * (level - 1)

func hero_move_speed_multiplier() -> float:
	return float(stats.move_speed_multiplier) * (0.7 if boss_runtime.hero_slow_left > 0.0 else 1.0)

func boss_spawn_remaining() -> float:
	if boss_state == "waiting":
		return maxf(0.0, BOSS_SPAWN_TIME - elapsed) + BOSS_SPAWN_WARNING
	if boss_state == "warning":
		return maxf(0.0, _boss_warning_left)
	return 0.0

func award_xp(amount: int) -> void:
	if not result.is_empty():
		return
	xp += amount
	while level < LEVEL_CAP and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		_pending_drafts += 1
		_rebuild_stats()
		_event("level", hero_position, 0)

func choose_card(id: String) -> bool:
	if draft_options.is_empty() or not result.is_empty():
		return false
	var selected: Dictionary = {}
	for option: Dictionary in draft_options:
		if option.id == id:
			selected = option
			break
	if selected.is_empty():
		return false
	var old_durations: Dictionary = {}
	for slot: String in skill_definitions:
		old_durations[slot] = float(effective_skill(slot).cooldown)
	modifiers.counts[id] = int(modifiers.counts.get(id, 0)) + 1
	modifiers.rebuild(card_definitions)
	_rebuild_stats()
	for slot: String in skill_definitions:
		cooldowns[slot] = float(cooldowns[slot]) * float(effective_skill(slot).cooldown) / float(old_durations[slot])
	draft_options.clear()
	_pending_drafts = maxi(0, _pending_drafts - 1)
	# The next draft is opened by the next simulation step. Duplicate UI commands
	# for this completed draft cannot accidentally select a card in the next one.
	return true

func apply_area_effect(context: Dictionary, effect: Dictionary) -> void:
	for unit: Dictionary in units:
		if int(unit.team) != 1 or unit.kind in ["tower", "core"] or float(unit.hp) <= 0.0:
			continue
		if hero_position.distance_to(unit.position) <= float(context.definition.radius) + float(unit.radius):
			_damage_unit(unit, _skill_damage(context, effect, unit), true, HERO_ID, _skill_hit_context(context))

func apply_projectile_effect(context: Dictionary, effect: Dictionary) -> void:
	damage_runtime.projectile(self, context, effect)

func apply_zone_effect(context: Dictionary, effect: Dictionary) -> void:
	damage_runtime.zone(self, context, effect)
	_refresh_zone_slows()

func apply_chain_effect(context: Dictionary, effect: Dictionary) -> void:
	var target: Dictionary = _find(int(context.target_id))
	if not _skill_targetable(target) or hero_position.distance_to(target.position) > float(context.definition.range):
		return
	context.endpoint = target.position
	context.direction = hero_position.direction_to(target.position)
	var from: Vector2 = hero_position
	var visited: Dictionary = {}
	for hop: int in range(int(effect.bounces) + 1):
		if target.is_empty():
			break
		visited[int(target.id)] = true
		var hit_effect: Dictionary = effect.duplicate()
		hit_effect.coefficient = effect.coefficient if hop == 0 else effect.bounce_coefficient
		var point: Vector2 = target.position
		_damage_unit(target, _skill_damage(context, hit_effect, target), true, HERO_ID, _skill_hit_context(context))
		_event("chain_arc", from, 0, 0.0, point, {"source_id": HERO_ID, "target_id": target.id, "visual": context.definition.visual, "direction": from.direction_to(point), "duration": 0.12, "hop": hop, "instance_id": context.action_id})
		from = point
		target = {}
		var closest: float = INF
		for candidate: Dictionary in units:
			if not _skill_targetable(candidate) or visited.has(int(candidate.id)):
				continue
			var distance: float = from.distance_to(candidate.position)
			if distance <= float(context.definition.radius) and distance < closest:
				target = candidate
				closest = distance

func apply_cone_effect(context: Dictionary, effect: Dictionary) -> void:
	var cone: Dictionary = {"kind": "cone", "position": hero_position, "direction": context.direction, "radius": context.definition.radius, "angle": context.definition.angle}
	for unit: Dictionary in units:
		if _skill_targetable(unit) and _inside_warning(unit.position, float(unit.radius), cone):
			_damage_unit(unit, _skill_damage(context, effect, unit), true, HERO_ID, _skill_hit_context(context))
			_apply_unit_stun(unit, float(effect.stun))

func _refresh_zone_slows() -> void:
	for unit: Dictionary in units:
		unit["slow"] = damage_runtime.slow_for(unit)
		if float(unit.get("boss_slow_until", 0.0)) > elapsed:
			unit["slow"] = maxf(float(unit.slow), 0.3)

func _clear_skill_outputs() -> void:
	damage_runtime.clear()
	_refresh_zone_slows()

func apply_buff_effect(context: Dictionary, effect: Dictionary) -> void:
	_rage_left = float(effect.duration)
	_rage_amount = float(effect.amount)
	_rage_status = {"id": context.definition.id, "name": context.definition.name, "type": effect.type, "duration": effect.duration, "amount": effect.amount}
	for unit: Dictionary in units:
		if int(unit.team) == 0 and unit.kind != "core" and hero_position.distance_to(unit.position) <= float(context.definition.radius):
			unit.buff_left = float(effect.duration)
			unit.buff_amount = float(effect.amount)

func apply_status_effect(context: Dictionary, effect: Dictionary) -> void:
	buffs.apply(context.definition, effect, max_hp, modifiers.bonus("shield"))
	if effect.type == "attack_speed_buff":
		_refresh_attack_speed()

func apply_blink_effect(context: Dictionary, effect: Dictionary) -> void:
	hero_position = context.endpoint
	_motion_request = {"position": hero_position, "respawn": false}
	if float(effect.get("return_window", 0.0)) > 0.0 and not bool(context.secondary):
		_shadow_return = {"id": context.definition.id, "position": context.origin, "remaining": float(effect.return_window), "duration": float(effect.return_window)}

func apply_stealth_effect(_context: Dictionary, effect: Dictionary) -> void:
	_stealth_left = float(effect.duration)
	for unit: Dictionary in units:
		if int(unit.team) == 1 and int(unit.target) == HERO_ID and float(unit.windup) > 0.0:
			_cancel_unit_attack(unit, "stealth")

func apply_leap_effect(context: Dictionary, effect: Dictionary) -> void:
	context["deferred"] = true
	_mobility_state = {"id": context.definition.id, "phase": "travel", "origin": hero_position, "target": context.endpoint,
		"remaining": float(effect.duration), "duration": float(effect.duration), "progress": 0.0, "context": context, "stun": float(effect.stun)}
	_event("mobility_start", hero_position, 0, 0.0, context.endpoint, {"source_id": HERO_ID, "slot": context.slot, "visual": context.definition.visual,
		"origin": hero_position, "start_position": hero_position, "direction": context.direction, "duration": effect.duration, "radius": context.definition.radius})

func _step_mobility(delta: float) -> void:
	if _mobility_state.is_empty():
		return
	_mobility_state.remaining = maxf(0.0, float(_mobility_state.remaining) - delta)
	_mobility_state.progress = 1.0 - float(_mobility_state.remaining) / float(_mobility_state.duration)
	hero_position = Vector2(_mobility_state.origin).lerp(_mobility_state.target, float(_mobility_state.progress))
	hero_facing = _mobility_state.context.direction
	_motion_request = {"position": hero_position, "respawn": false}
	if float(_mobility_state.remaining) > 0.000001:
		return
	var landing: Dictionary = _mobility_state
	_mobility_state = {}
	# Recheck mobile occupancy at landing while keeping the accepted path/range.
	hero_position = _land_along_segment(landing.origin, landing.target)
	_motion_request = {"position": hero_position, "respawn": false}
	for unit: Dictionary in units:
		if int(unit.team) == 1 and float(unit.hp) > 0.0 and hero_position.distance_to(unit.position) <= float(landing.context.definition.radius) + float(unit.radius):
			_apply_unit_stun(unit, float(landing.stun))
	_emit_cast(landing.context, "land")

func _mobility_snapshot() -> Dictionary:
	var state: Dictionary = _mobility_state.duplicate(true)
	state.erase("context")
	return state

func _motion_locked() -> bool:
	return not _mobility_state.is_empty() or _hero_stun_left > 0.0 or _hero_root_left > 0.0

func apply_hero_stun(duration: float) -> void:
	if hero_hp <= 0.0 or duration <= 0.0:
		return
	_hero_stun_left = maxf(_hero_stun_left, duration)
	_basic_target = -1
	_basic_windup = 0.0
	_pending_cast.clear()
	var was_traveling: bool = not _mobility_state.is_empty()
	_cancel_mobility("stun")
	if not was_traveling:
		_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID, "reason": "stun"})

func apply_hero_root(duration: float) -> void:
	if hero_hp <= 0.0 or duration <= 0.0:
		return
	_hero_root_left = maxf(_hero_root_left, duration)
	_cancel_mobility("root")

func _cancel_mobility(reason: String) -> void:
	if _mobility_state.is_empty():
		return
	_mobility_state.clear()
	hero_position = _nearby_landing(hero_position, hero_position)
	if not hero_position.is_finite():
		hero_position = _clamp_point(Vector2(_motion_request.get("position", SPAWN)), 0.4)
	_motion_request = {"position": hero_position, "respawn": false}
	_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID, "reason": reason})

func _cancel_unit_attack(unit: Dictionary, reason: String) -> void:
	unit.windup = 0.0
	unit.target = -1
	_event("action_cancel", unit.position, int(unit.team), 0.0, Vector2.INF, {"source_id": unit.id, "reason": reason})

func _apply_unit_stun(unit: Dictionary, duration: float) -> void:
	if unit.kind in ["tower", "core"] or float(unit.hp) <= 0.0 or bool(unit.get("invulnerable", false)) or bool(unit.get("unstoppable", false)) or float(unit.get("control_immunity_until", 0.0)) > elapsed:
		return
	var tenacity: float = float(unit.get("tenacity", 0.75 if unit.kind == "boss" else (0.25 if unit.kind == "elite" else 0.0)))
	var actual: float = duration * (1.0 - clampf(tenacity, 0.0, 1.0))
	if actual <= 0.0:
		return
	unit["stun_until"] = maxf(float(unit.get("stun_until", 0.0)), elapsed + actual)
	unit["stun_left"] = float(unit.stun_until) - elapsed
	if unit.kind == "boss":
		unit["control_immunity_until"] = float(unit.stun_until) + 2.0
		unit["control_immunity_left"] = 2.0
	_cancel_unit_attack(unit, "stun")
	for index: int in range(warnings.size() - 1, -1, -1):
		if int(warnings[index].get("source_id", warnings[index].get("boss_id", -1))) == int(unit.id):
			warnings.remove_at(index)
	_event("control", unit.position, int(unit.team), 0.0, Vector2.INF, {"source_id": HERO_ID, "target_id": unit.id, "visual": "stun", "duration": actual})

func _active_buffs() -> Dictionary:
	var state: Dictionary = buffs.snapshot()
	if _rage_left > 0.0 and not _rage_status.is_empty():
		var rage: Dictionary = _rage_status.duplicate(true)
		rage["remaining"] = _rage_left
		state[str(rage.id)] = rage
	return state

func _refresh_attack_speed() -> void:
	stats.attack_speed = _effective_attack_speed(modifiers)

func _effective_attack_speed(source_modifiers: RefCounted) -> float:
	var base: Dictionary = Professions.level_stats(profession_id, level)
	return minf(3.0, float(base.attack_speed) * (1.0 + float(base.attack_speed_bonus) + source_modifiers.bonus("attack_speed") + buffs.bonus("attack_speed_buff")))

func _heal_hero(amount: float, buff_id: String = "") -> float:
	if hero_hp <= 0.0 or amount <= 0.0:
		return 0.0
	var actual: float = minf(amount, maxf(0.0, max_hp - hero_hp))
	hero_hp += actual
	if actual > 0.0:
		_event("heal", hero_position, 0, actual, Vector2.INF, {"source_id": HERO_ID, "target_id": HERO_ID, "buff_id": buff_id})
	return actual

func apply_dash_effect(context: Dictionary, effect: Dictionary) -> void:
	var origin: Vector2 = hero_position
	var endpoint: Vector2 = _dash_endpoint(origin, context.direction, float(context.definition.range))
	hero_position = endpoint
	_motion_request = {"position": endpoint, "respawn": false}
	for unit: Dictionary in units:
		if int(unit.team) != 1 or unit.kind in ["tower", "core"] or float(unit.hp) <= 0.0:
			continue
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(unit.position, origin, endpoint)
		if nearest.distance_to(unit.position) <= float(unit.radius) + float(context.definition.radius):
			_damage_unit(unit, _skill_damage(context, effect, unit), true, HERO_ID, _skill_hit_context(context))
			if unit.kind != "boss":
				unit.position = _clamp_point(unit.position + context.direction * float(effect.knockback), float(unit.radius))

func request_basic_attack() -> bool:
	# Handle the press itself so a tap shorter than one physics frame is not lost.
	if hero_hp <= 0.0 or not result.is_empty() or not draft_options.is_empty() or _pending_drafts > 0:
		return false
	if _hero_stun_left > 0.0 or not _mobility_state.is_empty() or not _pending_cast.is_empty():
		return false
	if _basic_left > 0.0 or _basic_target >= 0:
		return false
	var target: Dictionary = _hero_target()
	if target.is_empty():
		return false
	protection_left = 0.0
	_stealth_left = 0.0
	_basic_target = int(target.id)
	_basic_left = 1.0 / float(stats.attack_speed)
	_basic_windup = minf(0.3, _basic_left * 0.3)
	hero_facing = hero_position.direction_to(target.position)
	_event("attack_start", hero_position, 0, 0.0, target.position, {"source_id": HERO_ID, "target_id": target.id, "visual": profession.basic_visual, "profession_id": profession_id, "direction": hero_facing, "radius": stats.basic_range, "duration": _basic_windup})
	return true

func _step_hero(delta: float, moving: bool, attack_held: bool) -> void:
	if not _pending_cast.is_empty():
		# Skill definitions decide whether movement interrupts their accepted windup.
		if moving and _hero_root_left <= 0.0 and not bool(_pending_cast.definition.get("cast_while_moving", false)):
			_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID})
			_pending_cast.clear()
		else:
			_pending_cast.remaining = float(_pending_cast.remaining) - delta
			if float(_pending_cast.remaining) <= 0.0:
				_pending_cast["resolved_at"] = elapsed + float(_pending_cast.remaining)
				_finish_cast()
		return
	if _basic_target >= 0:
		# Walking never cancels an accepted attack. Recheck range at impact instead.
		var target: Dictionary = _find(_basic_target)
		if not target.is_empty() and float(target.hp) > 0.0:
			hero_facing = hero_position.direction_to(target.position)
		_basic_windup -= delta
		if _basic_windup <= 0.0:
			_basic_target = -1
			_event("attack", hero_position, 0, 0.0, target.get("position", hero_position + hero_facing * float(stats.basic_range)), {"source_id": HERO_ID, "target_id": target.get("id", -1), "visual": profession.basic_visual, "profession_id": profession_id, "direction": hero_facing, "radius": stats.basic_range, "duration": 0.28})
			if not target.is_empty() and float(target.hp) > 0.0 and hero_position.distance_to(target.position) <= float(stats.basic_range) + float(target.radius):
				var damage: float = _attack_value() * (1.0 + modifiers.bonus("basic_damage"))
				if target.kind not in ["tower", "core"]:
					damage *= _critical_multiplier(passives.force_basic_crit())
				_damage_unit(target, damage, true, HERO_ID, {"action_id": _new_action_id(), "basic": true, "direct": true, "armor_ignore": passives.basic_armor_ignore(target)})
	var automatic: bool = auto_attack_enabled and not auto_attack_suspended and not moving and _auto_attack_left <= 0.0 and _stealth_left <= 0.0 and protection_left <= 0.0
	if attack_held or automatic:
		request_basic_attack()

func _finish_cast() -> void:
	var context: Dictionary = _pending_cast
	_pending_cast = {}
	if context.slot == "damage":
		context.origin = hero_position
	effects.execute(self, context)
	if not bool(context.get("deferred", false)):
		_emit_cast(context)

func _emit_cast(context: Dictionary, phase: String = "") -> void:
	# Automatic attacks give the skill impact a readable recovery; manual input stays responsive.
	_auto_attack_left = 0.3
	var target: Vector2 = context.endpoint if context.definition.get("shape", "") in ["ground", "chain"] else hero_position
	_event("cast", hero_position, 0, float(context.definition.radius), target, {"source_id": HERO_ID, "slot": context.slot, "visual": context.definition.get("visual", ""), "direction": context.direction, "radius": float(context.definition.radius), "angle": float(context.definition.get("angle", 360.0)), "range": float(context.definition.range), "origin": context.origin, "start_position": context.origin, "secondary": bool(context.get("secondary", false)), "phase": phase})

func _attack_value() -> float:
	return float(stats.base_attack) * (1.0 + modifiers.bonus("attack") + (_rage_amount if _rage_left > 0.0 else 0.0))

func _skill_damage(context: Dictionary, effect: Dictionary, _target: Dictionary, direct: bool = true) -> float:
	var damage: float = float(context.attack) * float(effect.coefficient)
	if context.slot == "damage":
		damage *= 1.0 + float(context.get("skill_bonus", modifiers.bonus("skill_damage")))
	var critical: float = 1.0
	if direct and _rng.randf() < float(context.get("crit", stats.crit)):
		critical = float(context.get("crit_damage", stats.crit_damage))
	return damage * float(context.get("damage_multiplier", 1.0)) * critical

func _skill_hit_context(context: Dictionary, direct: bool = true) -> Dictionary:
	# This shared per-cast memory also supports multiple effects / delayed direct segments.
	if not context.has("passive_targets"):
		context["passive_targets"] = {}
	return {"action_id": context.get("action_id", -1), "direct": direct, "passive_targets": context.passive_targets}

func _critical_multiplier(force: bool = false) -> float:
	return float(stats.crit_damage) if force or _rng.randf() < float(stats.crit) else 1.0

func _new_action_id() -> int:
	var id: int = _next_action_id
	_next_action_id += 1
	return id

func _spawn(kind: String, team: int, point: Vector2, hp: float, attack: float, radius: float, attack_range: float) -> Dictionary:
	var unit: Dictionary = {"id": _next_id, "kind": kind, "team": team, "position": point, "hp": hp, "max_hp": hp,
		"attack": attack, "radius": radius, "range": attack_range, "facing": Vector2.RIGHT if team == 0 else Vector2.LEFT,
		"cooldown": 0.0, "windup": 0.0, "target": -1, "buff_left": 0.0, "buff_amount": 0.0, "dead_rewarded": false,
		"stun_until": 0.0, "stun_left": 0.0, "control_immunity_until": 0.0, "control_immunity_left": 0.0, "slow": 0.0}
	_next_id += 1
	units.append(unit)
	if _queries_active:
		_cache_query_unit(unit, units.size() - 1)
	return unit

func _begin_unit_queries() -> void:
	_query_buildings.clear()
	_query_enemies = {0: [], 1: []}
	_query_by_id.clear()
	_query_indices.clear()
	_query_max_mobile_radius = 0.0
	_unit_grid.clear()
	_grid_active = units.size() >= GRID_MIN_UNITS
	for index: int in range(units.size()):
		_cache_query_unit(units[index], index)
	_queries_active = true

func _cache_query_unit(unit: Dictionary, index: int) -> void:
	_query_by_id[int(unit.id)] = unit
	_query_indices[int(unit.id)] = index
	if unit.kind in ["tower", "core"]:
		_query_buildings.append(unit)
	else:
		_query_max_mobile_radius = maxf(_query_max_mobile_radius, float(unit.radius))
	if int(unit.team) != 0:
		_query_enemies[0].append(unit)
	if int(unit.team) != 1:
		_query_enemies[1].append(unit)
	if _grid_active:
		_unit_grid.insert(index, unit.position)

func _end_unit_queries() -> void:
	_queries_active = false
	_grid_active = false

func _spawn_wave(first: bool) -> void:
	# Both armies grow with the floor so the friendly wave remains useful.
	var multiplier: float = floor_multiplier(floor_number)
	for team: int in [0, 1]:
		for index: int in range(4):
			if _mobile_count(team) >= 30:
				break
			var ranged: bool = index >= 2
			var x: float = (-12.0 if first else -26.0) if team == 0 else (12.0 if first else 26.0)
			_spawn("ranged" if ranged else "melee", team, Vector2(x + (1.0 if team == 1 else -1.0) * (index / 2), -1.25 + float(index % 2) * 2.5), (110.0 if ranged else 180.0) * multiplier, (22.0 if ranged else 28.0) * multiplier, 0.32, 5.0 if ranged else 0.9)

func _mobile_count(team: int) -> int:
	var count: int = 0
	for unit: Dictionary in units:
		if int(unit.team) == team and unit.kind in ["melee", "ranged"] and float(unit.hp) > 0.0:
			count += 1
	return count

func _step_units(delta: float) -> void:
	_begin_unit_queries()
	# Capture the list because a Boss may spawn summons while stepping.
	for unit: Dictionary in units.duplicate():
		if float(unit.hp) <= 0.0 or unit.kind == "core":
			continue
		unit.cooldown = maxf(0.0, float(unit.cooldown) - delta)
		unit.buff_left = maxf(0.0, float(unit.buff_left) - delta)
		unit.stun_left = maxf(0.0, float(unit.get("stun_until", 0.0)) - elapsed)
		unit.control_immunity_left = maxf(0.0, float(unit.get("control_immunity_until", 0.0)) - maxf(elapsed, float(unit.get("stun_until", 0.0))))
		if float(unit.stun_left) > 0.000001:
			if unit.kind == "boss":
				_boss_skill_left -= delta
			continue
		if unit.kind == "boss":
			if Bosses.is_arbalist(unit) and boss_runtime.advance_recoil(self, unit, delta):
				continue
			_step_boss(unit, delta)
			if Bosses.is_arbalist(unit) and warnings.any(func(warning: Dictionary) -> bool: return int(warning.get("source_id", -1)) == int(unit.id)):
				continue
		var target: Dictionary = _unit_target(unit)
		if target.is_empty():
			if unit.kind not in ["tower", "boss"]:
				_move_unit(unit, Vector2(27 if int(unit.team) == 0 else -30, 0), delta)
			continue
		var distance: float = unit.position.distance_to(target.position)
		var reach: float = float(unit.range) + float(target.radius)
		unit.facing = (target.position - unit.position).normalized()
		if float(unit.windup) > 0.0:
			unit.windup = maxf(0.0, float(unit.windup) - delta)
			if float(unit.windup) <= 0.0:
				var locked: Dictionary = _target_state(int(unit.target))
				if not locked.is_empty() and unit.position.distance_to(locked.position) <= float(unit.range) + float(locked.radius) + 0.25:
					if Bosses.is_arbalist(unit):
						boss_runtime.fire(self, unit, Vector2(unit.position).direction_to(locked.position), float(unit.attack))
						continue
					_event("attack", unit.position, int(unit.team), 0.0, locked.position, {"source_id": unit.id, "target_id": unit.target, "visual": "projectile" if unit.kind in ["ranged", "tower"] else ("boss" if unit.kind == "boss" else "melee"), "direction": unit.facing, "duration": 0.25, "radius": float(unit.range)})
					var damage: float = float(unit.attack) * (1.0 + (float(unit.buff_amount) if float(unit.buff_left) > 0.0 else 0.0))
					if int(unit.target) == HERO_ID:
						_damage_hero(damage, int(unit.id))
					else:
						_damage_unit(_find(int(unit.target)), damage, int(unit.team) == 0, int(unit.id))
			continue
		if distance <= reach:
			if float(unit.cooldown) <= 0.0:
				unit.target = int(target.id)
				unit.windup = 0.25
				if unit.kind == "ranged":
					# Flight and damage share this timer: 30% slower means duration / 0.7.
					unit.windup /= Catalog.RANGED_MINION_PROJECTILE_SPEED_SCALE
				unit.cooldown = 1.3
				if unit.kind == "boss":
					var definition: Dictionary = Bosses.definition(str(unit.get("boss_id", Bosses.WARLORD)))
					unit.windup = definition.windup
					unit.cooldown = definition.phase_two_interval if boss_phase == 2 else definition.interval
				if unit.kind == "boss" and float(unit.buff_left) > 0.0:
					unit.cooldown = float(unit.cooldown) / 1.25
				_event("attack_start", unit.position, int(unit.team), 0.0, target.position, {"source_id": unit.id, "target_id": target.id, "boss_id": unit.get("boss_id", ""), "visual": "boss_aim" if Bosses.is_arbalist(unit) else ("projectile" if unit.kind in ["ranged", "tower"] else ("boss" if unit.kind == "boss" else "melee")), "direction": unit.facing, "duration": float(unit.windup), "radius": float(unit.range)})
		elif unit.kind != "tower":
			_move_unit(unit, target.position, delta)
	if not _step_query_scope:
		_end_unit_queries()

func _target_state(id: int) -> Dictionary:
	if id == HERO_ID:
		return {"id": 0, "position": hero_position, "radius": 0.4, "hp": hero_hp} if hero_hp > 0.0 and _stealth_left <= 0.0 else {}
	var unit: Dictionary = _find(id)
	return unit if not unit.is_empty() and float(unit.hp) > 0.0 else {}

func _unit_target(unit: Dictionary) -> Dictionary:
	var actor_kind: String = unit.kind
	var actor_team: int = int(unit.team)
	var actor_position: Vector2 = unit.position
	var best: Dictionary = {}
	var best_distance_squared: float = INF
	var best_distance: float = INF
	var minion: bool = actor_kind == "melee" or actor_kind == "ranged"
	var all_candidates: Array = _query_enemies.get(actor_team, units) if _queries_active else units
	var candidates: Array = all_candidates
	var local_search: bool = _grid_active and actor_kind != "tower"
	if local_search:
		candidates = []
		for index: int in _unit_grid.query_cells(_unit_grid.bounds(actor_position, LOCAL_TARGET_RADIUS)):
			candidates.append(units[index])
	# Minions compare all attackable enemies by distance, including buildings.
	# Towers still prefer in-range minions; Bosses still target mobile units.
	for attempt: int in range(2 if local_search else 1):
		for candidate: Dictionary in candidates:
			if int(candidate.team) == actor_team or float(candidate.hp) <= 0.0 or bool(candidate.get("invulnerable", false)):
				continue
			if not minion and (candidate.kind == "tower" or candidate.kind == "core"):
				continue
			var distance_squared: float = actor_position.distance_squared_to(candidate.position)
			if distance_squared >= best_distance_squared:
				continue
			if _protected(candidate):
				continue
			# Vector2 distance rounds to real_t. Preserve its equal-distance ties
			# in tightly packed crowds; only potential new minima need the sqrt.
			var distance: float = actor_position.distance_to(candidate.position)
			if actor_kind == "tower" and distance > float(unit.range) + float(candidate.radius):
				continue
			if distance < best_distance:
				best = candidate
				best_distance_squared = distance_squared
				best_distance = distance
		# A result strictly inside the query radius beats every unvisited cell.
		# Otherwise scan all enemies: pursuing a distant tower must still work.
		if not local_search or attempt == 1 or best_distance_squared < LOCAL_TARGET_RADIUS * LOCAL_TARGET_RADIUS:
			break
		candidates = all_candidates
		best = {}
		best_distance_squared = INF
		best_distance = INF
	if actor_team == 1 and hero_hp > 0.0 and _stealth_left <= 0.0:
		var distance: float = actor_position.distance_to(hero_position)
		if distance < best_distance and (actor_kind != "tower" or best.is_empty()) and (actor_kind != "tower" or distance <= float(unit.range) + 0.4):
			best = {"id": 0, "position": hero_position, "radius": 0.4, "hp": hero_hp}
	return best

func _hero_target() -> Dictionary:
	var best: Dictionary = {}
	var score: float = INF
	for unit: Dictionary in units:
		if int(unit.team) != 1 or float(unit.hp) <= 0.0 or bool(unit.get("invulnerable", false)) or _protected(unit):
			continue
		var distance: float = hero_position.distance_to(unit.position)
		if distance > float(stats.basic_range) + float(unit.radius):
			continue
		var candidate_score: float = distance + (0.0 if unit.kind == "boss" else (100.0 if unit.kind != "tower" else 200.0))
		if candidate_score < score:
			score = candidate_score
			best = unit
	return best

func _protected(unit: Dictionary) -> bool:
	if unit.get("kind", "") != "tower" or int(unit.get("tier", 0)) == 0:
		return false
	for other: Dictionary in _query_buildings if _queries_active else units:
		if other.kind == "tower" and int(other.get("tier", 0)) == 0 and float(other.hp) > 0.0:
			return true
	return false

func _damage_unit(unit: Dictionary, raw: float, player_team: bool, source_id: int = -1, context: Dictionary = {}) -> float:
	if unit.is_empty() or float(unit.hp) <= 0.0 or _protected(unit) or bool(unit.get("invulnerable", false)):
		return 0.0
	var armor: float = maxf(0.0, float(unit.get("armor", 20.0 if unit.kind == "boss" else (30.0 if unit.kind == "tower" else 0.0))))
	var bonus: float = 0.0
	if source_id == HERO_ID:
		bonus = modifiers.bonus("damage") + passives.outgoing_bonus(unit, context)
		armor *= 1.0 - clampf(float(context.get("armor_ignore", 0.0)), 0.0, 1.0)
	var effective: float = maxf(0.0, raw) * (1.0 + bonus) * 100.0 / (100.0 + armor)
	var absorbed: float = minf(maxf(0.0, float(unit.get("shield", 0.0))), effective)
	if absorbed > 0.0:
		unit.shield = float(unit.shield) - absorbed
	var actual: float = minf(float(unit.hp), effective - absorbed)
	unit.hp = maxf(0.0, float(unit.hp) - actual)
	if source_id == HERO_ID:
		var heal_missing: float = passives.on_dealt_damage(unit, actual, absorbed, context)
		hero_hp = minf(max_hp, hero_hp + (max_hp - hero_hp) * heal_missing)
		if int(unit.team) == 1:
			for healing: Dictionary in buffs.healing_from_damage(actual):
				_heal_hero(float(healing.amount), str(healing.id))
	var source: Dictionary = _target_state(source_id)
	var direction: Vector2 = (Vector2(unit.position) - Vector2(source.get("position", unit.position))).normalized()
	var impact: Vector2 = unit.position
	if unit.kind in ["tower", "core"]:
		# Keep the logical center for health text; sparks land on the visible near face.
		impact -= direction * float(unit.radius)
	_event("hit", unit.position, int(unit.team), actual, Vector2.INF, {"target_id": unit.id, "source_id": source_id, "source_kind": "hero" if source_id == HERO_ID else str(source.get("kind", "")), "radius": unit.radius, "visual": "impact", "direction": direction, "impact_position": impact, "absorbed": absorbed})
	if float(unit.hp) <= 0.0 and not bool(unit.dead_rewarded):
		unit.dead_rewarded = true
		_event("death", unit.position, int(unit.team), 0.0, Vector2.INF, {"target_id": unit.id, "radius": unit.radius})
		if unit.kind == "boss":
			boss_state = "defeated"
			boss_runtime.clear()
			warnings.assign(warnings.filter(func(warning: Dictionary) -> bool: return int(warning.get("source_id", -1)) != int(unit.id)))
		elif player_team and int(unit.team) == 1:
			if unit.kind == "tower":
				award_xp(30)
			else:
				# The unit can be removed immediately; its reward survives independently.
				_pending_death_xp.append({"ready_at": elapsed + MINION_XP_DELAY, "amount": 2 if bool(unit.get("summoned", false)) else 5})
	return actual

func _damage_hero(raw: float, source_id: int = -1) -> void:
	if hero_hp <= 0.0 or protection_left > 0.0:
		return
	var damage: float = maxf(0.0, raw) * 100.0 / (100.0 + float(stats.armor))
	var absorbed: float = buffs.absorb(damage)
	var actual: float = minf(hero_hp, maxf(0.0, damage - absorbed))
	hero_hp = maxf(0.0, hero_hp - actual)
	if actual + absorbed > 0.0:
		_stealth_left = 0.0
	passives.on_received_damage(actual + absorbed)
	_event("hit", hero_position, 0, actual, Vector2.INF, {"target_id": HERO_ID, "source_id": source_id, "source_kind": str(_find(source_id).get("kind", "")), "visual": "impact", "absorbed": absorbed})
	if hero_hp <= 0.0:
		_cancel_mobility("death")
		deaths += 1
		respawn_left = 5.0
		_basic_target = -1
		_pending_cast.clear()
		_rage_left = 0.0
		_rage_status.clear()
		_hero_root_left = 0.0
		_hero_stun_left = 0.0
		_stealth_left = 0.0
		_shadow_return.clear()
		_clear_skill_outputs()
		passives.reset()
		buffs.clear()
		_refresh_attack_speed()
		_event("death", hero_position, 0, 0.0, Vector2.INF, {"target_id": HERO_ID})

func _step_boss_spawn(delta: float) -> void:
	if boss_state == "waiting" and (elapsed >= BOSS_SPAWN_TIME or _towers_destroyed()):
		boss_state = "warning"
		_boss_warning_left = BOSS_SPAWN_WARNING
		_boss_spawn_position = _boss_spawn_point()
		warnings.append({"id": _next_id, "kind": "circle", "position": _boss_spawn_position, "direction": Vector2.LEFT, "radius": 1.6, "angle": 360.0, "remaining": BOSS_SPAWN_WARNING, "duration": BOSS_SPAWN_WARNING, "effect": "spawn"})
		_next_id += 1
	elif boss_state == "warning":
		_boss_warning_left -= delta
		if _boss_warning_left <= 0.0:
			boss_state = "active"
			var multiplier: float = floor_multiplier(floor_number)
			var definition: Dictionary = Bosses.for_floor(floor_number)
			var boss: Dictionary = _spawn("boss", 1, _boss_spawn_position, float(definition.health) * multiplier, float(definition.attack) * multiplier, BOSS_RADIUS, float(definition.range))
			boss["boss_id"] = definition.id
			boss["boss_name"] = definition.name
			_event("boss_spawn", _boss_spawn_position, 1, 0.0, Vector2.INF, {"boss_id": definition.id, "boss_name": definition.name})

func _boss_spawn_point() -> Vector2:
	var front: Vector2 = hero_position
	if _towers_destroyed():
		# Dead towers remain in battle state, so use the actual inner-tower site.
		front = Vector2(20, 0)
		for unit: Dictionary in units:
			if unit.kind == "tower" and int(unit.team) == 1 and unit.position.x > front.x:
				front = unit.position
	elif hero_hp <= 0.0:
		front = SPAWN
		for unit: Dictionary in units:
			if int(unit.team) == 0 and unit.kind in ["melee", "ranged"] and float(unit.hp) > 0.0 and unit.position.x > front.x:
				front = unit.position
	var desired: Vector2 = front + Vector2(BOSS_SPAWN_AHEAD, 0)
	var point: Vector2 = _project_out_of_buildings(_clamp_point(desired, BOSS_RADIUS), BOSS_RADIUS)
	# At the map edge, shift sideways instead of warning directly under the hero.
	if hero_hp > 0.0 and point.distance_to(hero_position) < BOSS_RADIUS + 0.4 + 0.2:
		for side: float in [-3.0, 3.0]:
			var alternative: Vector2 = _project_out_of_buildings(_clamp_point(desired + Vector2(0, side), BOSS_RADIUS), BOSS_RADIUS)
			if alternative.distance_to(hero_position) >= BOSS_RADIUS + 0.4 + 0.2:
				return alternative
	return point

func _towers_destroyed() -> bool:
	for unit: Dictionary in units:
		if unit.kind == "tower" and int(unit.team) == 1 and float(unit.hp) > 0.0:
			return false
	return true

func _step_boss(boss: Dictionary, delta: float) -> void:
	if float(boss.hp) <= float(boss.max_hp) * 0.5:
		boss_phase = 2
	_boss_skill_left -= delta
	if _boss_skill_left > 0.0 or not warnings.is_empty():
		return
	if Bosses.is_arbalist(boss):
		boss_runtime.begin_skill(self, boss)
		return
	var target: Dictionary = _unit_target(boss)
	if target.is_empty():
		return
	var skill_index: int = _boss_skill_index % (3 if boss_phase == 2 else 2)
	_boss_skill_index += 1
	_boss_skill_left = 6.0
	if skill_index == 0:
		var direction: Vector2 = (target.position - boss.position).normalized()
		warnings.append({"id": _next_id, "source_id": boss.id, "kind": "cone", "position": boss.position, "direction": direction, "radius": 4.0, "angle": 100.0, "remaining": 0.8, "duration": 0.8, "effect": "sweep", "damage": 240.0 * floor_multiplier(floor_number)})
	elif skill_index == 1:
		warnings.append({"id": _next_id, "source_id": boss.id, "kind": "circle", "position": boss.position, "direction": Vector2.LEFT, "radius": 1.4, "angle": 360.0, "remaining": 1.0, "duration": 1.0, "effect": "roar", "boss_id": boss.id})
	elif hero_hp > 0.0:
		warnings.append({"id": _next_id, "source_id": boss.id, "kind": "circle", "position": hero_position, "direction": Vector2.LEFT, "radius": 1.5, "angle": 360.0, "remaining": 1.2, "duration": 1.2, "effect": "root", "damage": 100.0 * floor_multiplier(floor_number)})
	_next_id += 1

func _step_warnings(delta: float) -> void:
	var finished: Array[Dictionary] = []
	for warning: Dictionary in warnings:
		warning.remaining = float(warning.remaining) - delta
		if float(warning.remaining) > 0.0:
			continue
		finished.append(warning)
		if warning.effect == "spawn":
			continue
		if warning.effect in ["boss_fan", "boss_trap"]:
			var caster: Dictionary = _find(int(warning.source_id))
			if not caster.is_empty() and float(caster.hp) > 0.0:
				if warning.effect == "boss_fan":
					boss_runtime.fire(self, caster, warning.direction, float(warning.damage), int(warning.count))
				else:
					boss_runtime.arm_trap(self, warning)
			continue
		if warning.effect == "roar":
			var boss: Dictionary = _find(int(warning.boss_id))
			if boss.is_empty() or float(boss.hp) <= 0.0:
				continue
			boss.buff_left = 4.0
			boss.buff_amount = 0.0
			for offset: float in [-1.8, 1.8]:
				if _mobile_count(1) < 30:
					var unit: Dictionary = _spawn("melee", 1, _clamp_point(warning.position + Vector2(0, offset), 0.32), 180.0 * floor_multiplier(floor_number), 28.0 * floor_multiplier(floor_number), 0.32, 0.9)
					unit["summoned"] = true
			continue
		if hero_hp > 0.0 and _inside_warning(hero_position, 0.4, warning):
			_damage_hero(float(warning.damage))
			if warning.effect == "root" and hero_hp > 0.0 and protection_left <= 0.0:
				apply_hero_root(2.0)
		for unit: Dictionary in units:
			if int(unit.team) == 0 and unit.kind != "core" and float(unit.hp) > 0.0 and _inside_warning(unit.position, float(unit.radius), warning):
				_damage_unit(unit, float(warning.damage), false)
		_event("cast", warning.position, 1, float(warning.radius), Vector2.INF, {"source_id": -1, "visual": "boss", "direction": warning.direction, "radius": warning.radius})
	for warning: Dictionary in finished:
		warnings.erase(warning)

func _inside_warning(point: Vector2, radius: float, warning: Dictionary) -> bool:
	var offset: Vector2 = point - warning.position
	if offset.length() > float(warning.radius) + radius:
		return false
	return warning.kind == "circle" or offset.length_squared() < 0.001 or absf(Vector2(warning.direction).angle_to(offset)) <= deg_to_rad(float(warning.angle) * 0.5)

func _resolve_result() -> void:
	var core: Dictionary = _find_kind("core")
	if core.is_empty() or float(core.hp) <= 0.0:
		result = "core_destroyed"
	elif boss_state == "defeated":
		result = "victory"
	if not result.is_empty():
		boss_runtime.clear()
		draft_options.clear()
		_pending_death_xp.clear()
		_pending_cast.clear()
		_cancel_mobility("result")
		_shadow_return.clear()
		_stealth_left = 0.0
		_clear_skill_outputs()

func _settle_death_xp() -> void:
	if not result.is_empty():
		return
	var amount: int = 0
	for index: int in range(_pending_death_xp.size() - 1, -1, -1):
		if elapsed + 0.000001 >= float(_pending_death_xp[index].ready_at):
			amount += int(_pending_death_xp[index].amount)
			_pending_death_xp.remove_at(index)
	if amount > 0:
		award_xp(amount)

func _cleanup_dead() -> void:
	for index: int in range(units.size() - 1, -1, -1):
		var unit: Dictionary = units[index]
		if float(unit.hp) <= 0.0 and unit.kind not in ["tower", "core", "boss"]:
			units.remove_at(index)

func _rebuild_stats() -> void:
	var previous_max: float = max_hp
	stats = modifiers.hero_stats(level, profession_id)
	_refresh_attack_speed()
	max_hp = float(stats.max_hp)
	if hero_hp > 0.0:
		hero_hp = minf(max_hp, hero_hp + maxf(0.0, max_hp - previous_max))

func _open_draft() -> void:
	if _pending_drafts <= 0 or not draft_options.is_empty() or hero_hp <= 0.0:
		return
	var legal: Array[Dictionary] = []
	var tags: Array = []
	for definition: Dictionary in skill_definitions.values():
		tags.append_array(definition.get("tags", []))
	for card: Dictionary in card_definitions:
		if int(modifiers.counts.get(card.id, 0)) >= int(card.limit):
			continue
		if card.has("requires") and not tags.has(card.requires):
			continue
		if not _card_has_benefit(card):
			continue
		legal.append(card.duplicate(true))
	while draft_options.size() < 3 and not legal.is_empty():
		var index: int = _rng.randi_range(0, legal.size() - 1)
		var card: Dictionary = legal[index]
		legal.remove_at(index)
		card["preview"] = _card_preview(card)
		card["description"] = Catalog.format_description(str(card.get("description", "")), skill_definitions)
		draft_options.append(card)
	# Custom catalogs with no legal benefits must not deadlock the simulation.
	if draft_options.is_empty():
		_pending_drafts = 0

func _card_has_benefit(card: Dictionary) -> bool:
	var candidate = Modifiers.new()
	candidate.counts = modifiers.counts.duplicate()
	candidate.counts[card.id] = int(candidate.counts.get(card.id, 0)) + 1
	candidate.rebuild(card_definitions)
	var stat: String = card.stat
	if stat.ends_with("_cooldown"):
		for slot: String in skill_definitions:
			var base: float = float(skill_definitions[slot].cooldown)
			if candidate.cooldown(slot, base) < modifiers.cooldown(slot, base) - 0.00001:
				return true
		return false
	if stat == "damage_radius":
		return minf(1.0, candidate.bonus(stat)) > minf(1.0, modifiers.bonus(stat)) + 0.00001
	var property: String = "max_hp" if stat == "health" else ("move_speed_multiplier" if stat == "move_speed" else stat)
	var next_stats: Dictionary = candidate.hero_stats(level, profession_id)
	if next_stats.has(property):
		# A temporary cap must not hide a permanent upgrade that helps when it expires.
		var current_stats: Dictionary = modifiers.hero_stats(level, profession_id)
		return float(next_stats[property]) > float(current_stats[property]) + 0.00001
	return candidate.bonus(stat) > modifiers.bonus(stat) + 0.00001

func _card_preview(card: Dictionary) -> String:
	var before: float = modifiers.bonus(card.stat)
	if card.operation == "multiply":
		var slot: String = String(card.stat).trim_suffix("_cooldown")
		if skill_definitions.has(slot):
			var duration: float = float(effective_skill(slot).cooldown)
			var base: float = float(skill_definitions[slot].cooldown)
			return "%.2f 秒 → %.2f 秒" % [duration, maxf(maxf(0.5, base * 0.25), duration * float(card.amount))]
		return "三槽冷却 ×%.2f → ×%.2f" % [modifiers.multiplier(card.stat), modifiers.multiplier(card.stat) * float(card.amount)]
	if card.stat == "damage_radius":
		var base: float = float(skill_definitions.damage.radius)
		return "%.2f 米 → %.2f 米" % [base * (1.0 + before), base * (1.0 + minf(1.0, before + float(card.amount)))]
	var next_modifiers = Modifiers.new()
	next_modifiers.counts = modifiers.counts.duplicate()
	next_modifiers.counts[card.id] = int(next_modifiers.counts.get(card.id, 0)) + 1
	next_modifiers.rebuild(card_definitions)
	var next_stats: Dictionary = next_modifiers.hero_stats(level, profession_id)
	var property: String = "max_hp" if card.stat == "health" else String(card.stat)
	if property in ["attack", "max_hp", "armor"]:
		return "%.0f → %.0f" % [float(stats[property]), float(next_stats[property])]
	if property == "attack_speed":
		return "%.2f → %.2f 次/秒" % [float(stats[property]), _effective_attack_speed(next_modifiers)]
	if property in ["crit", "crit_damage"]:
		return "%.0f%% → %.0f%%" % [float(stats[property]) * 100.0, float(next_stats[property]) * 100.0]
	if property == "move_speed":
		return "移速 ×%.2f → ×%.2f" % [float(stats.move_speed_multiplier), float(next_stats.move_speed_multiplier)]
	return "+%.0f%% → +%.0f%%" % [before * 100.0, (before + float(card.amount)) * 100.0]

func _find(id: int) -> Dictionary:
	if _queries_active:
		return _query_by_id.get(id, {})
	for unit: Dictionary in units:
		if int(unit.id) == id:
			return unit
	return {}

func _find_kind(kind: String) -> Dictionary:
	for unit: Dictionary in units:
		if unit.kind == kind:
			return unit
	return {}

func _move_unit(unit: Dictionary, goal: Vector2, delta: float) -> void:
	var motion: Vector2 = (goal - unit.position).limit_length((1.5 if unit.kind == "boss" else 2.0) * (1.0 - float(unit.get("slow", 0.0))) * delta)
	var next: Vector2 = unit.position + motion
	for obstacle: Dictionary in _query_buildings if _queries_active else units:
		if obstacle.id == unit.id or float(obstacle.hp) <= 0.0 or obstacle.kind not in ["tower", "core"]:
			continue
		var away: Vector2 = next - obstacle.position
		var gap: float = float(unit.radius) + float(obstacle.radius) + 0.02
		if away.length_squared() < gap * gap:
			# Slide along the obstacle instead of stepping toward a fixed world axis.
			var normal: Vector2 = (unit.position - Vector2(obstacle.position)).normalized()
			if normal.length_squared() < 0.00001:
				normal = Vector2.RIGHT
			var slide: Vector2 = motion - normal * motion.dot(normal)
			if slide.length_squared() < 0.00001:
				slide = normal.orthogonal() * (1.0 if int(unit.id) % 2 == 0 else -1.0)
			next = unit.position + slide.normalized() * motion.length()
			away = next - obstacle.position
			if away.length_squared() < gap * gap:
				next = obstacle.position + away.normalized() * gap
	unit.position = _clamp_point(next, float(unit.radius))
	if _grid_active:
		_unit_grid.move(int(_query_indices[int(unit.id)]), unit.position)

func _separate_units() -> void:
	# Small waves share immutable membership caches with the preceding unit
	# pass. Larger grids rebuild because Boss motion can bypass _move_unit.
	if not _queries_active or _grid_active:
		_begin_unit_queries()
	if not _grid_active:
		_separate_small_wave()
	else:
		for index: int in range(units.size()):
			var unit: Dictionary = units[index]
			if float(unit.hp) <= 0.0 or unit.kind in ["tower", "core"]:
				continue
			var query_radius: float = float(unit.radius) + _query_max_mobile_radius
			var area: Rect2i = _unit_grid.bounds(unit.position, query_radius) if _grid_active else Rect2i()
			var candidates: Array = _unit_grid.query_cells(area, index + 1) if _grid_active else range(index + 1, units.size())
			var cursor: int = 0
			while cursor < candidates.size():
				var other_index: int = candidates[cursor]
				cursor += 1
				var other: Dictionary = units[other_index]
				if float(other.hp) <= 0.0 or other.kind in ["tower", "core"]:
					continue
				var gap: float = float(unit.radius) + float(other.radius)
				var away: Vector2 = unit.position - other.position
				if away.length_squared() >= gap * gap:
					continue
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				var push: Vector2 = normal * (gap - away.length()) * 0.5
				if unit.kind != "boss":
					unit.position = _clamp_point(unit.position + push, float(unit.radius))
				if other.kind != "boss":
					other.position = _clamp_point(other.position - push, float(other.radius))
				if _grid_active:
					_unit_grid.move(index, unit.position)
					_unit_grid.move(other_index, other.position)
					var moved_area: Rect2i = _unit_grid.bounds(unit.position, query_radius)
					if moved_area != area:
						# A push can introduce a previously distant, later-indexed pair.
						# Requery only the unvisited suffix to preserve the old pair order.
						area = moved_area
						candidates = _unit_grid.query_cells(area, other_index + 1)
						cursor = 0
	# Ordinary troops yield to player-controlled movement. Only the Boss keeps a
	# solid body: crowd separation must not move the hero or cancel walking inertia.
	for unit: Dictionary in units:
		if unit.kind == "boss" and float(unit.hp) > 0.0 and hero_hp > 0.0 and protection_left <= 0.0 and _mobility_state.is_empty():
			var away: Vector2 = hero_position - unit.position
			var gap: float = 0.4 + float(unit.radius)
			if away.length_squared() < gap * gap:
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				hero_position = _clamp_point(unit.position + normal * gap, 0.4)
				_motion_request = {"position": hero_position, "respawn": false}
	# Dynamic separation must never push a character back into a solid building.
	if hero_hp > 0.0:
		var corrected: Vector2 = _project_out_of_buildings(hero_position, 0.4)
		if not corrected.is_equal_approx(hero_position):
			hero_position = corrected
			_motion_request = {"position": hero_position, "respawn": false}
	for unit: Dictionary in units:
		if float(unit.hp) > 0.0 and unit.kind in ["melee", "ranged"]:
			unit.position = _project_out_of_buildings(unit.position, float(unit.radius))
			if hero_hp > 0.0 and protection_left <= 0.0 and _mobility_state.is_empty():
				unit.position = _project_minion_from_hero(unit.position, float(unit.radius), int(unit.id))
	_end_unit_queries()

func _separate_small_wave() -> void:
	# Preserve the original pair order, but read dictionaries once per unit.
	# Position changes are kept in typed arrays until the pair pass completes.
	var mobiles: Array[Dictionary] = []
	var points: Array[Vector2] = []
	var radii: Array[float] = []
	var movable: Array[bool] = []
	for unit: Dictionary in units:
		var kind: String = unit.kind
		if float(unit.hp) <= 0.0 or kind == "tower" or kind == "core":
			continue
		mobiles.append(unit)
		points.append(unit.position)
		radii.append(float(unit.radius))
		movable.append(kind != "boss")
	for index: int in range(mobiles.size()):
		for other: int in range(index + 1, mobiles.size()):
			var gap: float = radii[index] + radii[other]
			var away: Vector2 = points[index] - points[other]
			var squared: float = away.length_squared()
			if squared >= gap * gap:
				continue
			var normal: Vector2 = away.normalized() if squared > 0.00001 else Vector2.UP
			var push: Vector2 = normal * (gap - away.length()) * 0.5
			if movable[index]:
				points[index] = _clamp_point(points[index] + push, radii[index])
			if movable[other]:
				points[other] = _clamp_point(points[other] - push, radii[other])
	for index: int in range(mobiles.size()):
		mobiles[index].position = points[index]

func _project_minion_from_hero(point: Vector2, radius: float, id: int) -> Vector2:
	var away: Vector2 = point - hero_position
	var gap: float = 0.4 + radius + 0.001
	if away.length_squared() >= gap * gap:
		return point
	var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.from_angle(float(id) * 2.399963)
	var corrected: Vector2 = _project_out_of_buildings(_clamp_point(hero_position + normal * gap, radius), radius)
	if corrected.distance_squared_to(hero_position) >= gap * gap - 0.00001:
		return corrected
	# A wall or building can block radial separation. Let the troop slide around
	# the fixed hero, choosing the closest legal spot instead of pushing the hero.
	var best: Vector2 = corrected
	var best_distance: float = INF
	for index: int in range(24):
		var candidate: Vector2 = hero_position + normal.rotated(TAU * float(index) / 24.0) * gap
		candidate = _project_out_of_buildings(_clamp_point(candidate, radius), radius)
		if candidate.distance_squared_to(hero_position) < gap * gap - 0.00001:
			continue
		var distance: float = candidate.distance_squared_to(point)
		if distance < best_distance:
			best = candidate
			best_distance = distance
	return best

func _project_out_of_buildings(point: Vector2, radius: float) -> Vector2:
	var corrected: Vector2 = point
	for iteration: int in range(3):
		var changed: bool = false
		for unit: Dictionary in _query_buildings if _queries_active else units:
			if float(unit.hp) <= 0.0 or unit.kind not in ["tower", "core"]:
				continue
			var away: Vector2 = corrected - unit.position
			var gap: float = radius + float(unit.radius) + 0.001
			if away.length_squared() < gap * gap:
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				corrected = _clamp_point(unit.position + normal * gap, radius)
				changed = true
		# A pass with no correction is already stable. Repeating it twice
		# cannot change the position, even near multiple adjacent buildings.
		if not changed:
			break
	return corrected

func _skill_direction(definition: Dictionary, direction: Vector2) -> Vector2:
	if direction.is_finite() and direction.length_squared() > 0.0001:
		return direction.normalized()
	return -hero_facing if definition.get("default_direction", "forward") == "backward" else hero_facing

func _movement_endpoint(definition: Dictionary, direction: Vector2) -> Vector2:
	if definition.get("movement", "dash") == "dash":
		return _dash_endpoint(hero_position, direction, float(definition.range))
	var wanted: Vector2 = _directional_bound(hero_position, direction, float(definition.range))
	var endpoint: Vector2 = _dash_endpoint(hero_position, direction, hero_position.distance_to(wanted), false)
	return _land_along_segment(hero_position, endpoint)

func _directional_bound(origin: Vector2, direction: Vector2, distance: float) -> Vector2:
	var legal_distance: float = distance
	var bounds: Rect2 = walk_bounds.grow(-0.4)
	if absf(direction.x) > 0.000001:
		legal_distance = minf(legal_distance, ((bounds.end.x if direction.x > 0.0 else bounds.position.x) - origin.x) / direction.x)
	if absf(direction.y) > 0.000001:
		legal_distance = minf(legal_distance, ((bounds.end.y if direction.y > 0.0 else bounds.position.y) - origin.y) / direction.y)
	return origin + direction * maxf(0.0, legal_distance)

func _land_along_segment(origin: Vector2, endpoint: Vector2) -> Vector2:
	var steps: int = maxi(1, ceili(origin.distance_to(endpoint) / 0.08))
	for index: int in range(steps, -1, -1):
		var point: Vector2 = origin.lerp(endpoint, float(index) / steps)
		if _landing_clear(point):
			return point
	return origin

func _landing_clear(point: Vector2) -> bool:
	if not point.is_finite() or not _clamp_point(point, 0.4).is_equal_approx(point):
		return false
	for unit: Dictionary in units:
		if float(unit.hp) > 0.0 and point.distance_to(unit.position) < 0.4 + float(unit.radius) + 0.001:
			return false
	return true

func _return_available(definition: Dictionary) -> bool:
	return not _shadow_return.is_empty() and float(_shadow_return.remaining) > 0.0 and _shadow_return.id == definition.get("id", "")

func _return_endpoint() -> Vector2:
	return _nearby_landing(_shadow_return.position, hero_position) if not _shadow_return.is_empty() else Vector2.INF

func _nearby_landing(goal: Vector2, origin: Vector2) -> Vector2:
	for ring: int in range(11):
		for index: int in range(1 if ring == 0 else 16):
			var point: Vector2 = goal + Vector2.from_angle(TAU * float(index) / 16.0) * float(ring) * 0.15
			if not _landing_clear(point):
				continue
			var offset: Vector2 = point - origin
			if _dash_endpoint(origin, offset.normalized(), offset.length(), false).distance_to(point) < 0.001:
				return point
	return Vector2.INF

func _dash_endpoint(origin: Vector2, direction: Vector2, distance: float, stop_at_boss: bool = true) -> Vector2:
	var endpoint: Vector2 = _clamp_point(origin + direction * distance, 0.4)
	var length: float = origin.distance_to(endpoint)
	var steps: int = maxi(1, ceili(length / 0.08))
	var previous: Vector2 = origin
	for index: int in range(1, steps + 1):
		var point: Vector2 = origin.lerp(endpoint, float(index) / steps)
		for unit: Dictionary in units:
			if float(unit.hp) <= 0.0 or (unit.kind not in ["tower", "core"] and not (stop_at_boss and unit.kind == "boss")):
				continue
			if point.distance_to(unit.position) < float(unit.radius) + 0.4:
				return previous
		previous = point
	return endpoint

func _clamp_point(point: Vector2, radius: float) -> Vector2:
	var bounds: Rect2 = walk_bounds.grow(-radius)
	return Vector2(clampf(point.x, bounds.position.x, bounds.end.x), clampf(point.y, bounds.position.y, bounds.end.y))

func _event(kind: String, point: Vector2, team: int, amount: float = 0.0, target: Vector2 = Vector2.INF, metadata: Dictionary = {}) -> void:
	if events.size() >= 256:
		events.pop_front()
	var event: Dictionary = {"event_id": _next_event_id, "kind": kind, "position": point, "team": team, "amount": amount}
	_next_event_id += 1
	event.merge(metadata, true)
	if target.is_finite():
		event["target_position"] = target
	events.append(event)
