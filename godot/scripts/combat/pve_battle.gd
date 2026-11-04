class_name PveBattle
extends RefCounted
## Pure battle state: no nodes, scene time, input polling, animations, or UI dependencies.

const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Modifiers = preload("res://scripts/combat/battle_modifiers.gd")
const Effects = preload("res://scripts/combat/battle_effect_registry.gd")
const Professions = preload("res://scripts/combat/profession_catalog.gd")
const Passives = preload("res://scripts/combat/battle_passives.gd")
const HERO_ID: int = 0
const LIMIT: float = 300.0
const SPAWN: Vector2 = Vector2(-26, 0)
const BOSS_RADIUS: float = 1.2
const BOSS_SPAWN_AHEAD: float = 5.0

var floor_number: int = 1
var profession_id: String = "warrior"
var profession: Dictionary = {}
var passives = Passives.new()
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
var _pending_cast: Dictionary = {}
var _motion_request: Dictionary = {}
var _pending_drafts: int = 0
var _rage_left: float = 0.0
var _rage_amount: float = 0.0
var _hero_root_left: float = 0.0

func _init(floor_value: int = 1, profession_value: String = "warrior") -> void:
	restart(floor_value, profession_value)

static func floor_multiplier(floor_value: int) -> float:
	return pow(1.17, maxi(1, floor_value) - 1)

func restart(floor_value: int = 1, profession_value: String = "") -> void:
	if not profession_value.is_empty():
		profession_id = profession_value if Professions.supports(profession_value) else "warrior"
	profession = Professions.definition(profession_id)
	passives.configure(profession)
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
	_pending_cast.clear()
	_motion_request.clear()
	_pending_drafts = 0
	_rage_left = 0.0
	_rage_amount = 0.0
	_hero_root_left = 0.0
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
		return
	elapsed += delta
	if hero_hp > 0.0 and _motion_request.is_empty():
		if _hero_root_left <= 0.0 and player_position.is_finite():
			hero_position = player_position
		else:
			_motion_request = {"position": hero_position, "respawn": false}
	if facing.length_squared() > 0.0001 and facing.is_finite():
		hero_facing = facing.normalized()
	for slot: String in cooldowns:
		cooldowns[slot] = maxf(0.0, float(cooldowns[slot]) - delta)
	_basic_left = maxf(0.0, _basic_left - delta)
	_rage_left = maxf(0.0, _rage_left - delta)
	_hero_root_left = maxf(0.0, _hero_root_left - delta)
	protection_left = maxf(0.0, protection_left - delta)
	if hero_hp > 0.0:
		passives.advance(delta)
	if hero_hp <= 0.0:
		respawn_left = maxf(0.0, respawn_left - delta)
		if respawn_left <= 0.0:
			hero_hp = max_hp
			hero_position = SPAWN
			_motion_request = {"position": SPAWN, "respawn": true}
			protection_left = 2.0
			_event("respawn", hero_position, 0)
	if hero_hp > 0.0:
		_step_hero(delta, moving, attack_held)
	_wave_left -= delta
	if _wave_left <= 0.0:
		_wave_left += 12.0
		_spawn_wave(false)
	_step_boss_spawn(delta)
	_step_warnings(delta)
	_step_units(delta)
	_separate_units()
	_resolve_result()
	_cleanup_dead()
	if result.is_empty() and hero_hp > 0.0:
		_open_draft()

func cast(slot: String, direction: Vector2 = Vector2.ZERO) -> bool:
	if not result.is_empty() or hero_hp <= 0.0 or not draft_options.is_empty() or not skill_definitions.has(slot):
		return false
	if float(cooldowns.get(slot, 0.0)) > 0.0:
		return false
	if not _pending_cast.is_empty() and slot != "mobility":
		return false
	if slot == "mobility" and _hero_root_left > 0.0:
		return false
	var definition: Dictionary = effective_skill(slot)
	var aim: Vector2 = direction.normalized() if direction.is_finite() and direction.length_squared() > 0.0001 else hero_facing
	if slot == "mobility" and _dash_endpoint(hero_position, aim, float(definition.range)).distance_to(hero_position) < 0.02:
		return false
	protection_left = 0.0
	if _basic_target >= 0 or not _pending_cast.is_empty():
		_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID})
	_basic_target = -1
	_basic_windup = 0.0
	_pending_cast = {"definition": definition, "slot": slot, "direction": aim, "remaining": float(definition.windup), "attack": _attack_value(), "origin": hero_position, "action_id": _new_action_id(), "passive_targets": {}}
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
	var aim: Vector2 = direction.normalized() if direction.is_finite() and direction.length_squared() > 0.0001 else hero_facing
	return _dash_endpoint(hero_position, aim, float(effective_skill("mobility").range))

func consume_events() -> Array[Dictionary]:
	var output: Array[Dictionary] = events.duplicate(true)
	events.clear()
	return output

func snapshot() -> Dictionary:
	var core: Dictionary = _find_kind("core")
	var boss: Dictionary = _find_kind("boss")
	var info: Dictionary = {}
	for slot: String in skill_definitions:
		var definition: Dictionary = effective_skill(slot)
		info[slot] = {"id": definition.id, "name": definition.name, "cooldown": cooldowns[slot], "duration": definition.cooldown, "radius": definition.radius, "range": definition.range}
	return {"floor_number": floor_number, "elapsed": elapsed, "result": result,
		"profession_id": profession_id, "stats": stats.duplicate(true), "base_stats": Professions.level_stats(profession_id, level), "passive_state": passives.snapshot(),
		"hero_hp": hero_hp, "max_hp": max_hp, "hero_position": hero_position, "hero_facing": hero_facing,
		"level": level, "xp": xp, "xp_needed": xp_needed(), "deaths": deaths, "respawn_left": respawn_left,
		"protection_left": protection_left, "rage_left": _rage_left, "root_left": _hero_root_left,
		"move_speed_multiplier": stats.move_speed_multiplier,
		"move_speed": stats.move_speed, "basic_range": stats.basic_range,
		"core_hp": core.get("hp", 0.0), "core_max_hp": core.get("max_hp", 3500.0),
		"boss_hp": boss.get("hp", 0.0), "boss_max_hp": boss.get("max_hp", 8000.0 * floor_multiplier(floor_number)),
		"boss_state": boss_state, "boss_phase": boss_phase,
		"skill_info": info, "draft_options": draft_options.duplicate(true), "card_counts": modifiers.counts.duplicate(),
		"units": units.duplicate(true), "warnings": warnings.duplicate(true), "events": events.duplicate(true)}

func xp_needed() -> int:
	return 20 + 10 * (level - 1)

func award_xp(amount: int) -> void:
	if not result.is_empty():
		return
	xp += amount
	while level < 12 and xp >= xp_needed():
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

func apply_buff_effect(context: Dictionary, effect: Dictionary) -> void:
	_rage_left = float(effect.duration)
	_rage_amount = float(effect.amount)
	for unit: Dictionary in units:
		if int(unit.team) == 0 and unit.kind != "core" and hero_position.distance_to(unit.position) <= float(context.definition.radius):
			unit.buff_left = float(effect.duration)
			unit.buff_amount = float(effect.amount)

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

func _step_hero(delta: float, moving: bool, attack_held: bool) -> void:
	if not _pending_cast.is_empty():
		# Skill definitions decide whether movement interrupts their accepted windup.
		if moving and not bool(_pending_cast.definition.get("cast_while_moving", false)):
			_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID})
			_pending_cast.clear()
		else:
			_pending_cast.remaining = float(_pending_cast.remaining) - delta
			if float(_pending_cast.remaining) <= 0.0:
				_finish_cast()
	if _basic_target >= 0:
		if moving:
			_event("action_cancel", hero_position, 0, 0.0, Vector2.INF, {"source_id": HERO_ID})
			_basic_target = -1
			_basic_windup = 0.0
		else:
			_basic_windup -= delta
			if _basic_windup <= 0.0:
				var target: Dictionary = _find(_basic_target)
				_basic_target = -1
				_event("attack", hero_position, 0, 0.0, target.get("position", hero_position + hero_facing * float(stats.basic_range)), {"source_id": HERO_ID, "target_id": target.get("id", -1), "visual": profession.basic_visual, "profession_id": profession_id, "direction": hero_facing, "radius": stats.basic_range, "duration": 0.28})
				if not target.is_empty() and float(target.hp) > 0.0 and hero_position.distance_to(target.position) <= float(stats.basic_range) + float(target.radius):
					var damage: float = _attack_value() * (1.0 + modifiers.bonus("basic_damage"))
					if target.kind not in ["tower", "core"]:
						damage *= _critical_multiplier(passives.force_basic_crit())
						if target.kind == "boss":
							damage *= 1.0 + modifiers.bonus("elite_damage")
					_damage_unit(target, damage, true, HERO_ID, {"action_id": _new_action_id(), "basic": true, "direct": true, "armor_ignore": passives.basic_armor_ignore(target)})
	if attack_held and not moving and _basic_left <= 0.0 and _pending_cast.is_empty():
		var target: Dictionary = _hero_target()
		if not target.is_empty():
			protection_left = 0.0
			_basic_target = int(target.id)
			_basic_left = 1.0 / float(stats.attack_speed)
			_basic_windup = minf(0.3, _basic_left * 0.3)
			hero_facing = (target.position - hero_position).normalized()
			_event("attack_start", hero_position, 0, 0.0, target.position, {"source_id": HERO_ID, "target_id": target.id, "visual": profession.basic_visual, "profession_id": profession_id, "direction": hero_facing, "radius": stats.basic_range, "duration": _basic_windup})

func _finish_cast() -> void:
	var context: Dictionary = _pending_cast
	_pending_cast = {}
	effects.execute(self, context)
	_event("cast", hero_position, 0, float(context.definition.radius), hero_position, {"source_id": HERO_ID, "slot": context.slot, "visual": context.definition.get("visual", ""), "direction": context.direction, "radius": float(context.definition.radius), "origin": context.origin, "start_position": context.origin})

func _attack_value() -> float:
	return float(stats.base_attack) * (1.0 + modifiers.bonus("attack") + (_rage_amount if _rage_left > 0.0 else 0.0))

func _skill_damage(context: Dictionary, effect: Dictionary, target: Dictionary) -> float:
	var damage: float = float(context.attack) * float(effect.coefficient)
	if context.slot == "damage":
		damage *= 1.0 + modifiers.bonus("skill_damage")
	if target.kind == "boss":
		damage *= 1.0 + modifiers.bonus("elite_damage")
	return damage * _critical_multiplier()

func _skill_hit_context(context: Dictionary) -> Dictionary:
	# This shared per-cast memory also supports multiple effects / delayed direct segments.
	if not context.has("passive_targets"):
		context["passive_targets"] = {}
	return {"action_id": context.get("action_id", -1), "direct": true, "passive_targets": context.passive_targets}

func _critical_multiplier(force: bool = false) -> float:
	return float(stats.crit_damage) if force or _rng.randf() < float(stats.crit) else 1.0

func _new_action_id() -> int:
	var id: int = _next_action_id
	_next_action_id += 1
	return id

func _spawn(kind: String, team: int, point: Vector2, hp: float, attack: float, radius: float, attack_range: float) -> Dictionary:
	var unit: Dictionary = {"id": _next_id, "kind": kind, "team": team, "position": point, "hp": hp, "max_hp": hp,
		"attack": attack, "radius": radius, "range": attack_range, "facing": Vector2.RIGHT if team == 0 else Vector2.LEFT,
		"cooldown": 0.0, "windup": 0.0, "target": -1, "buff_left": 0.0, "buff_amount": 0.0, "dead_rewarded": false}
	_next_id += 1
	units.append(unit)
	return unit

func _spawn_wave(first: bool) -> void:
	for team: int in [0, 1]:
		for index: int in range(4):
			if _mobile_count(team) >= 30:
				break
			var ranged: bool = index >= 2
			var x: float = (-12.0 if first else -26.0) if team == 0 else (12.0 if first else 26.0)
			var multiplier: float = floor_multiplier(floor_number) if team == 1 else 1.0
			_spawn("ranged" if ranged else "melee", team, Vector2(x + (1.0 if team == 1 else -1.0) * (index / 2), -1.25 + float(index % 2) * 2.5), (110.0 if ranged else 180.0) * multiplier, (22.0 if ranged else 28.0) * multiplier, 0.32, 5.0 if ranged else 0.9)

func _mobile_count(team: int) -> int:
	var count: int = 0
	for unit: Dictionary in units:
		if int(unit.team) == team and unit.kind in ["melee", "ranged"] and float(unit.hp) > 0.0:
			count += 1
	return count

func _step_units(delta: float) -> void:
	# Capture the list because a Boss may spawn summons while stepping.
	for unit: Dictionary in units.duplicate():
		if float(unit.hp) <= 0.0 or unit.kind == "core":
			continue
		unit.cooldown = maxf(0.0, float(unit.cooldown) - delta)
		unit.buff_left = maxf(0.0, float(unit.buff_left) - delta)
		if unit.kind == "boss":
			_step_boss(unit, delta)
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
				unit.windup = 0.4 if unit.kind == "boss" else 0.25
				unit.cooldown = (1.275 if boss_phase == 2 else 1.5) if unit.kind == "boss" else 1.3
				if unit.kind == "boss" and float(unit.buff_left) > 0.0:
					unit.cooldown = float(unit.cooldown) / 1.25
				_event("attack_start", unit.position, int(unit.team), 0.0, target.position, {"source_id": unit.id, "target_id": target.id, "visual": "projectile" if unit.kind in ["ranged", "tower"] else ("boss" if unit.kind == "boss" else "melee"), "direction": unit.facing, "duration": float(unit.windup), "radius": float(unit.range)})
		elif unit.kind != "tower":
			_move_unit(unit, target.position, delta)

func _target_state(id: int) -> Dictionary:
	if id == HERO_ID:
		return {"id": 0, "position": hero_position, "radius": 0.4, "hp": hero_hp} if hero_hp > 0.0 else {}
	var unit: Dictionary = _find(id)
	return unit if not unit.is_empty() and float(unit.hp) > 0.0 else {}

func _unit_target(unit: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_distance: float = INF
	var minion: bool = unit.kind in ["melee", "ranged"]
	# Minions compare all attackable enemies by distance, including buildings.
	# Towers still prefer in-range minions; Bosses still target mobile units.
	for candidate: Dictionary in units:
		if int(candidate.team) == int(unit.team) or float(candidate.hp) <= 0.0 or bool(candidate.get("invulnerable", false)) or _protected(candidate):
			continue
		if not minion and candidate.kind in ["tower", "core"]:
			continue
		var distance: float = unit.position.distance_to(candidate.position)
		if unit.kind == "tower" and distance > float(unit.range) + float(candidate.radius):
			continue
		if distance < best_distance:
			best = candidate
			best_distance = distance
	if int(unit.team) == 1 and hero_hp > 0.0:
		var distance: float = unit.position.distance_to(hero_position)
		if distance < best_distance and (unit.kind != "tower" or best.is_empty()) and (unit.kind != "tower" or distance <= float(unit.range) + 0.4):
			best = {"id": 0, "position": hero_position, "radius": 0.4, "hp": hero_hp}
	return best

func _hero_target() -> Dictionary:
	var best: Dictionary = {}
	var score: float = INF
	for unit: Dictionary in units:
		if int(unit.team) != 1 or float(unit.hp) <= 0.0 or _protected(unit):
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
	for other: Dictionary in units:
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
	var source: Dictionary = _target_state(source_id)
	var direction: Vector2 = (Vector2(unit.position) - Vector2(source.get("position", unit.position))).normalized()
	var impact: Vector2 = unit.position
	if unit.kind in ["tower", "core"]:
		# Keep the logical center for health text; sparks land on the visible near face.
		impact -= direction * float(unit.radius)
	_event("hit", unit.position, int(unit.team), actual, Vector2.INF, {"target_id": unit.id, "source_id": source_id, "radius": unit.radius, "visual": "impact", "direction": direction, "impact_position": impact, "absorbed": absorbed})
	if float(unit.hp) <= 0.0 and not bool(unit.dead_rewarded):
		unit.dead_rewarded = true
		_event("death", unit.position, int(unit.team), 0.0, Vector2.INF, {"target_id": unit.id, "radius": unit.radius})
		if unit.kind == "boss":
			boss_state = "defeated"
		elif player_team and int(unit.team) == 1:
			award_xp(30 if unit.kind == "tower" else (2 if bool(unit.get("summoned", false)) else 5))
	return actual

func _damage_hero(raw: float, source_id: int = -1) -> void:
	if hero_hp <= 0.0 or protection_left > 0.0:
		return
	var damage: float = maxf(0.0, raw) * 100.0 / (100.0 + float(stats.armor))
	var actual: float = minf(hero_hp, damage)
	hero_hp = maxf(0.0, hero_hp - actual)
	passives.on_received_damage(actual)
	_event("hit", hero_position, 0, actual, Vector2.INF, {"target_id": HERO_ID, "source_id": source_id, "visual": "impact"})
	if hero_hp <= 0.0:
		deaths += 1
		respawn_left = 5.0
		_basic_target = -1
		_pending_cast.clear()
		_rage_left = 0.0
		_hero_root_left = 0.0
		passives.reset()
		_event("death", hero_position, 0, 0.0, Vector2.INF, {"target_id": HERO_ID})

func _step_boss_spawn(delta: float) -> void:
	if boss_state == "waiting" and (elapsed >= 60.0 or _towers_destroyed()):
		boss_state = "warning"
		_boss_warning_left = 1.0
		_boss_spawn_position = _boss_spawn_point()
		warnings.append({"id": _next_id, "kind": "circle", "position": _boss_spawn_position, "direction": Vector2.LEFT, "radius": 1.6, "angle": 360.0, "remaining": 1.0, "duration": 1.0, "effect": "spawn"})
		_next_id += 1
	elif boss_state == "warning":
		_boss_warning_left -= delta
		if _boss_warning_left <= 0.0:
			boss_state = "active"
			var multiplier: float = floor_multiplier(floor_number)
			_spawn("boss", 1, _boss_spawn_position, 8000.0 * multiplier, 120.0 * multiplier, BOSS_RADIUS, 2.2)
			_event("boss_spawn", _boss_spawn_position, 1)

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
	var target: Dictionary = _unit_target(boss)
	if target.is_empty():
		return
	var skill_index: int = _boss_skill_index % (3 if boss_phase == 2 else 2)
	_boss_skill_index += 1
	_boss_skill_left = 6.0
	if skill_index == 0:
		var direction: Vector2 = (target.position - boss.position).normalized()
		warnings.append({"id": _next_id, "kind": "cone", "position": boss.position, "direction": direction, "radius": 4.0, "angle": 100.0, "remaining": 0.8, "duration": 0.8, "effect": "sweep", "damage": 240.0 * floor_multiplier(floor_number)})
	elif skill_index == 1:
		warnings.append({"id": _next_id, "kind": "circle", "position": boss.position, "direction": Vector2.LEFT, "radius": 1.4, "angle": 360.0, "remaining": 1.0, "duration": 1.0, "effect": "roar", "boss_id": boss.id})
	elif hero_hp > 0.0:
		warnings.append({"id": _next_id, "kind": "circle", "position": hero_position, "direction": Vector2.LEFT, "radius": 1.5, "angle": 360.0, "remaining": 1.2, "duration": 1.2, "effect": "root", "damage": 100.0 * floor_multiplier(floor_number)})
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
				_hero_root_left = 2.0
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
		draft_options.clear()
		_pending_cast.clear()

func _cleanup_dead() -> void:
	for index: int in range(units.size() - 1, -1, -1):
		var unit: Dictionary = units[index]
		if float(unit.hp) <= 0.0 and unit.kind not in ["tower", "core", "boss"]:
			units.remove_at(index)

func _rebuild_stats() -> void:
	var previous_max: float = max_hp
	stats = modifiers.hero_stats(level, profession_id)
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
		return float(next_stats[property]) > float(stats[property]) + 0.00001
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
		return "%.2f → %.2f 次/秒" % [float(stats[property]), float(next_stats[property])]
	if property in ["crit", "crit_damage"]:
		return "%.0f%% → %.0f%%" % [float(stats[property]) * 100.0, float(next_stats[property]) * 100.0]
	if property == "move_speed":
		return "移速 ×%.2f → ×%.2f" % [float(stats.move_speed_multiplier), float(next_stats.move_speed_multiplier)]
	return "+%.0f%% → +%.0f%%" % [before * 100.0, (before + float(card.amount)) * 100.0]

func _find(id: int) -> Dictionary:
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
	var motion: Vector2 = (goal - unit.position).limit_length((1.5 if unit.kind == "boss" else 2.0) * delta)
	var next: Vector2 = unit.position + motion
	for obstacle: Dictionary in units:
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

func _separate_units() -> void:
	for index: int in range(units.size()):
		var unit: Dictionary = units[index]
		if float(unit.hp) <= 0.0 or unit.kind in ["tower", "core"]:
			continue
		for other_index: int in range(index + 1, units.size()):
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
		if hero_hp > 0.0 and protection_left <= 0.0:
			var away: Vector2 = hero_position - unit.position
			var gap: float = 0.4 + float(unit.radius)
			if away.length_squared() < gap * gap:
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				hero_position = _clamp_point(unit.position + normal * gap, 0.4)
				_motion_request = {"position": hero_position, "respawn": false}
	# Dynamic separation must never push a character back into a solid building.
	for unit: Dictionary in units:
		if float(unit.hp) > 0.0 and unit.kind in ["melee", "ranged"]:
			unit.position = _project_out_of_buildings(unit.position, float(unit.radius))
	if hero_hp > 0.0:
		var corrected: Vector2 = _project_out_of_buildings(hero_position, 0.4)
		if not corrected.is_equal_approx(hero_position):
			hero_position = corrected
			_motion_request = {"position": hero_position, "respawn": false}

func _project_out_of_buildings(point: Vector2, radius: float) -> Vector2:
	var corrected: Vector2 = point
	for iteration: int in range(3):
		for unit: Dictionary in units:
			if float(unit.hp) <= 0.0 or unit.kind not in ["tower", "core"]:
				continue
			var away: Vector2 = corrected - unit.position
			var gap: float = radius + float(unit.radius) + 0.001
			if away.length_squared() < gap * gap:
				var normal: Vector2 = away.normalized() if away.length_squared() > 0.00001 else Vector2.UP
				corrected = _clamp_point(unit.position + normal * gap, radius)
	return corrected

func _dash_endpoint(origin: Vector2, direction: Vector2, distance: float) -> Vector2:
	var endpoint: Vector2 = _clamp_point(origin + direction * distance, 0.4)
	var length: float = origin.distance_to(endpoint)
	var steps: int = maxi(1, ceili(length / 0.08))
	var previous: Vector2 = origin
	for index: int in range(1, steps + 1):
		var point: Vector2 = origin.lerp(endpoint, float(index) / steps)
		for unit: Dictionary in units:
			if float(unit.hp) <= 0.0 or unit.kind not in ["tower", "core", "boss"]:
				continue
			if point.distance_to(unit.position) < float(unit.radius) + 0.4:
				return previous
		previous = point
	return endpoint

func _clamp_point(point: Vector2, radius: float) -> Vector2:
	return Vector2(clampf(point.x, -32.0 + radius, 32.0 - radius), clampf(point.y, -4.8 + radius, 4.8 - radius))

func _event(kind: String, point: Vector2, team: int, amount: float = 0.0, target: Vector2 = Vector2.INF, metadata: Dictionary = {}) -> void:
	if events.size() >= 256:
		events.pop_front()
	var event: Dictionary = {"event_id": _next_event_id, "kind": kind, "position": point, "team": team, "amount": amount}
	_next_event_id += 1
	event.merge(metadata, true)
	if target.is_finite():
		event["target_position"] = target
	events.append(event)
