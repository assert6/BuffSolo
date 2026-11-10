class_name PvpBattle
extends RefCounted
## Server-owned two-player lane battle. No scene tree, wall clock or network calls.
## Commands select intent; only step() advances time and resolves queued damage.

const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Professions = preload("res://scripts/combat/profession_catalog.gd")
const Modifiers = preload("res://scripts/combat/battle_modifiers.gd")
const Buffs = preload("res://scripts/combat/battle_buffs.gd")
const Passives = preload("res://scripts/combat/battle_passives.gd")
const Movement = preload("res://scripts/simulation/prototype_movement.gd")
const LEVEL_CAP: int = 12
const RESPAWN_SECONDS: float = 8.0
const DRAFT_SECONDS: float = 8.0
const BOUNDS: Rect2 = Rect2(-36, -4.8, 72, 9.6)

var players: Array[Dictionary] = []
var units: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var areas: Array[Dictionary] = []
var events: Array[Dictionary] = []
var elapsed: float = 0.0
var tick: int = 0
var winner_id: int = 0
var result: String = ""
var _next_id: int = 10
var _next_event_id: int = 1
var _next_action_id: int = 1
var _wave_left: float = 12.0
var _hits: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _cards: Array[Dictionary] = Catalog.cards()


func _init(profiles: Array[Dictionary] = []) -> void:
	_rng.randomize()
	for index: int in range(2):
		var profile: Dictionary = profiles[index] if index < profiles.size() else {}
		var profession_id: String = str(profile.get("profession_id", "warrior"))
		if not Professions.supports(profession_id):
			profession_id = "warrior"
		var modifiers = Modifiers.new()
		var passive = Passives.new()
		passive.configure(Professions.definition(profession_id))
		var stats: Dictionary = modifiers.hero_stats(1, profession_id)
		var settings: PrototypeSettings = preload("res://data/prototype_settings.tres").duplicate(true)
		settings.move_speed = float(stats.move_speed)
		var lane: LaneDefinition = LaneDefinition.new()
		lane.spawn = Vector2(-26 if index == 0 else 26, 0)
		var movement = Movement.new(settings, lane)
		players.append({"id": index + 1, "team": index, "kind": "hero", "profession_id": profession_id,
			"position": lane.spawn, "facing": Vector2.RIGHT if index == 0 else Vector2.LEFT,
			"velocity": Vector2.ZERO, "radius": 0.4, "hp": stats.max_hp, "max_hp": stats.max_hp,
			"stats": stats, "level": 1, "xp": 0, "kills": 0, "deaths": 0, "life_id": 1,
			"respawn_left": 0.0, "protection_left": 2.0, "stun_left": 0.0, "stealth_left": 0.0,
			"slow": 0.0, "rage_left": 0.0, "rage_amount": 0.0, "basic_left": 0.0,
			"basic_windup": 0.0, "basic_target": 0, "auto_left": 0.0, "pending_cast": {},
			"mobility_state": {}, "shadow_return": {}, "draft_options": [], "draft_id": 0,
			"draft_remaining": 0.0, "pending_drafts": 0, "last_enemy_hit": -100.0,
			"last_enemy_id": 0, "dead_rewarded": false, "loadout": Catalog.sanitize_loadout(profile.get("loadout", {})),
			"cooldowns": {"damage": 0.0, "buff": 0.0, "mobility": 0.0},
			"modifiers": modifiers, "buffs": Buffs.new(), "passives": passive, "movement": movement})
	for team: int in [0, 1]:
		var side: float = -1.0 if team == 0 else 1.0
		_spawn("core", team, Vector2(side * 30.0, 0), 3500, 0, 1.55, 0)
		var outer: Dictionary = _spawn("tower", team, Vector2(side * 10.0, 0), 1200, 70, 1.2, 7.0)
		outer["tier"] = 0
		var inner: Dictionary = _spawn("tower", team, Vector2(side * 20.0, 0), 1500, 85, 1.2, 7.0)
		inner["tier"] = 1
	_spawn_wave()


func step(delta: float, inputs: Dictionary = {}) -> void:
	if not result.is_empty() or not is_finite(delta) or delta <= 0.0:
		return
	# Bounded substeps also keep deterministic tests from tunnelling through attacks.
	var left: float = minf(delta, 1.0)
	while left > 0.000001 and result.is_empty():
		var dt: float = minf(left, 1.0 / 60.0)
		_step_once(dt, inputs)
		left -= dt


func _step_once(delta: float, inputs: Dictionary) -> void:
	elapsed += delta
	tick += 1
	for player: Dictionary in players:
		_step_player(player, delta, inputs.get(int(player.id), {}))
	_step_outputs(delta)
	_wave_left -= delta
	if _wave_left <= 0.0:
		_wave_left += 12.0
		_spawn_wave()
	_step_units(delta)
	_separate()
	_resolve_hits()
	_resolve_deaths()
	_resolve_result()
	for player: Dictionary in players:
		_open_draft(player)
	for index: int in range(units.size() - 1, -1, -1):
		if float(units[index].hp) <= 0.0 and units[index].kind not in ["tower", "core"]:
			units.remove_at(index)


func cast(player_id: int, slot: String, direction: Vector2 = Vector2.ZERO) -> bool:
	var player: Dictionary = _player(player_id)
	if player.is_empty() or not result.is_empty() or float(player.hp) <= 0.0 or not direction.is_finite():
		return false
	if not player.loadout.has(slot) or float(player.stun_left) > 0.0 or not player.mobility_state.is_empty():
		return false
	var definition: Dictionary = effective_skill(player_id, slot)
	var secondary: bool = slot == "mobility" and str(definition.id) == "shadow_step" and not player.shadow_return.is_empty()
	if float(player.cooldowns[slot]) > 0.0 and not secondary:
		return false
	if not player.pending_cast.is_empty() and slot != "mobility":
		return false
	var aim: Vector2 = direction.normalized() if direction.length_squared() > 0.0001 else Vector2(player.facing)
	var endpoint: Vector2 = player.position
	var target_id: int = 0
	if direction.is_zero_approx() and slot == "damage":
		var target: Dictionary = _select_target(player, maxf(float(definition.range), float(definition.radius)), false)
		if not target.is_empty():
			aim = Vector2(player.position).direction_to(target.position)
			target_id = int(target.id)
	if str(definition.get("shape", "")) == "chain":
		var target: Dictionary = _select_target(player, float(definition.range), false, aim)
		if target.is_empty():
			return false
		target_id = int(target.id)
		endpoint = target.position
	elif str(definition.get("shape", "")) == "ground":
		endpoint = Vector2(player.position) + (direction.limit_length() if not direction.is_zero_approx() else aim) * float(definition.range)
		if direction.is_zero_approx() and target_id > 0:
			endpoint = _entity(target_id).position
		endpoint = _clamp(endpoint, 0.0)
	elif slot == "mobility":
		if direction.is_zero_approx() and str(definition.get("default_direction", "")) == "backward":
			aim = -Vector2(player.facing)
		endpoint = Vector2(player.shadow_return.position) if secondary else Vector2(player.position) + aim * float(definition.range)
		endpoint = _movement_endpoint(player, endpoint, str(definition.get("movement", "dash")) == "dash")
		if endpoint.distance_to(player.position) < 0.02:
			return false
	player.protection_left = 0.0
	player.stealth_left = 0.0
	player.basic_target = 0
	player.basic_windup = 0.0
	var context: Dictionary = {"definition": definition, "slot": slot, "direction": aim,
		"origin": player.position, "endpoint": endpoint, "target_id": target_id, "secondary": secondary,
		"remaining": float(definition.windup), "source_id": player_id, "team": player.team,
		"attack": _attack_value(player), "skill_bonus": player.modifiers.bonus("skill_damage"),
		"damage_multiplier": player.buffs.consume_skill_charge(slot), "action_id": _action_id(),
		"crit": player.stats.crit, "crit_damage": player.stats.crit_damage, "passive_targets": {}}
	if secondary:
		player.shadow_return = {}
	else:
		player.cooldowns[slot] = definition.cooldown
	player.pending_cast = context
	if float(definition.windup) <= 0.0:
		_finish_cast(player)
	else:
		_event("attack_start", player, {"visual": definition.visual, "direction": aim, "duration": definition.windup, "radius": definition.radius})
	return true


func effective_skill(player_id: int, slot: String) -> Dictionary:
	var player: Dictionary = _player(player_id)
	if player.is_empty() or not player.loadout.has(slot):
		return {}
	var definition: Dictionary = Catalog.skill(str(player.loadout[slot]))
	definition.cooldown = player.modifiers.cooldown(slot, float(definition.cooldown))
	if slot == "damage":
		definition.radius = float(definition.radius) * (1.0 + minf(1.0, player.modifiers.bonus("damage_radius")))
	return definition


func choose_card(player_id: int, card_id: String, draft_id: int = -1) -> bool:
	var player: Dictionary = _player(player_id)
	if player.is_empty() or not result.is_empty() or player.draft_options.is_empty():
		return false
	if draft_id >= 0 and draft_id != int(player.draft_id):
		return false
	var selected: Dictionary = {}
	for card: Dictionary in player.draft_options:
		if str(card.id) == card_id:
			selected = card
	if selected.is_empty():
		return false
	var previous: Dictionary = {}
	for slot: String in player.loadout:
		previous[slot] = float(effective_skill(player_id, slot).cooldown)
	player.modifiers.counts[card_id] = int(player.modifiers.counts.get(card_id, 0)) + 1
	player.modifiers.rebuild(_cards)
	_rebuild_stats(player)
	for slot: String in player.cooldowns:
		player.cooldowns[slot] = float(player.cooldowns[slot]) * float(effective_skill(player_id, slot).cooldown) / float(previous[slot])
	player.draft_options = []
	player.draft_remaining = 0.0
	player.pending_drafts = maxi(0, int(player.pending_drafts) - 1)
	return true


func forfeit(player_id: int, reason: String = "disconnect_timeout") -> void:
	if result.is_empty() and player_id in [1, 2]:
		winner_id = 3 - player_id
		result = reason
		_event("result", _player(winner_id), {"winner_id": winner_id, "reason": result})


func consume_events() -> Array[Dictionary]:
	var output: Array[Dictionary] = events.duplicate(true)
	events.clear()
	return output


func snapshot(viewer_id: int = 1) -> Dictionary:
	var player: Dictionary = _player(viewer_id if viewer_id in [1, 2] else 1)
	var skill_info: Dictionary = {}
	for slot: String in player.loadout:
		var definition: Dictionary = effective_skill(int(player.id), slot)
		skill_info[slot] = {"id": definition.id, "name": definition.name, "cooldown": player.cooldowns[slot],
			"duration": definition.cooldown, "radius": definition.radius, "range": definition.range,
			"shape": definition.get("shape", "movement" if slot == "mobility" else "circle"),
			"angle": definition.get("angle", 360.0), "secondary": slot == "mobility" and not player.shadow_return.is_empty(),
			"remaining": player.shadow_return.get("remaining", 0.0)}
	var public_players: Array[Dictionary] = []
	for hero: Dictionary in players:
		var state: Dictionary = hero.duplicate(false)
		for key: String in ["modifiers", "buffs", "passives", "movement", "pending_cast", "draft_options", "pending_drafts", "last_enemy_hit", "last_enemy_id"]:
			state.erase(key)
		state["active_buffs"] = _active_buffs(hero)
		state["hero_shield"] = hero.buffs.shield_total()
		state["shield_max"] = hero.buffs.shield_capacity()
		state["mobility_state"] = _mobility_snapshot(hero)
		public_players.append(state.duplicate(true))
	var core: Dictionary = _core(int(player.team))
	var enemy_core: Dictionary = _core(1 - int(player.team))
	return {"tick": tick, "elapsed": elapsed, "result": result, "winner_id": winner_id, "hero_id": player.id,
		"local_player_id": player.id, "team": player.team, "players": public_players, "units": units.duplicate(true),
		"events": [], "warnings": [], "projectiles": _public_outputs(projectiles), "areas": _public_outputs(areas),
		"profession_id": player.profession_id, "stats": player.stats.duplicate(true),
		"base_stats": Professions.level_stats(str(player.profession_id), int(player.level)), "passive_state": player.passives.snapshot(),
		"hero_hp": player.hp, "max_hp": player.max_hp, "hero_position": player.position, "hero_facing": player.facing, "velocity": player.velocity,
		"level": player.level, "level_cap": LEVEL_CAP, "xp": player.xp, "xp_needed": 20 + 10 * (int(player.level) - 1),
		"kills": player.kills, "deaths": player.deaths, "respawn_left": player.respawn_left,
		"protection_left": player.protection_left, "rage_left": player.rage_left, "root_left": 0.0,
		"active_buffs": _active_buffs(player), "hero_shield": player.buffs.shield_total(), "shield_max": player.buffs.shield_capacity(),
		"mobility_state": _mobility_snapshot(player), "shadow_return": player.shadow_return.duplicate(true),
		"hero_stealth_left": player.stealth_left, "motion_locked": float(player.stun_left) > 0.0 or not player.mobility_state.is_empty(),
		"stun_left": player.stun_left, "move_speed_multiplier": player.stats.move_speed_multiplier,
		"move_speed": player.stats.move_speed, "basic_range": player.stats.basic_range,
		"core_hp": core.hp, "core_max_hp": core.max_hp, "enemy_core_hp": enemy_core.hp,
		"skill_info": skill_info, "draft_options": player.draft_options.duplicate(true),
		"cooldowns": player.cooldowns.duplicate(),
		"draft_id": player.draft_id, "draft_remaining": player.draft_remaining, "card_counts": player.modifiers.counts.duplicate(),
		"boss_hp": 0.0, "boss_max_hp": 1.0, "boss_state": "waiting", "boss_phase": 1, "floor_number": 1}


func _step_player(player: Dictionary, delta: float, input: Dictionary) -> void:
	for name: String in ["respawn_left", "protection_left", "stun_left", "stealth_left", "rage_left", "basic_left", "auto_left"]:
		player[name] = maxf(0.0, float(player[name]) - delta)
	for slot: String in player.cooldowns:
		player.cooldowns[slot] = maxf(0.0, float(player.cooldowns[slot]) - delta)
	if not player.shadow_return.is_empty():
		player.shadow_return.remaining = maxf(0.0, float(player.shadow_return.remaining) - delta)
		if float(player.shadow_return.remaining) <= 0.0:
			player.shadow_return = {}
	if not player.draft_options.is_empty():
		player.draft_remaining = maxf(0.0, float(player.draft_remaining) - delta)
		if float(player.draft_remaining) <= 0.0:
			choose_card(int(player.id), str(player.draft_options[0].id), int(player.draft_id))
	if float(player.hp) <= 0.0:
		player.velocity = Vector2.ZERO
		if float(player.respawn_left) <= 0.0:
			player.hp = player.max_hp
			player.position = Vector2(-26 if int(player.team) == 0 else 26, 0)
			player.movement.position = player.position
			player.movement.stop()
			player.protection_left = 2.0
			player.dead_rewarded = false
			player.life_id = int(player.life_id) + 1
			player.last_enemy_id = 0
			player.last_enemy_hit = -100.0
			_event("respawn", player)
		return
	player.passives.advance(delta)
	var changes: Dictionary = player.buffs.advance(delta)
	for healing: Dictionary in changes.healing:
		_heal(player, float(healing.amount), str(healing.id))
	if bool(changes.stats_changed):
		_rebuild_stats(player)
	player.slow = _slow_for(player)
	var axis: Vector2 = input.get("move", Vector2.ZERO) if input.get("move", Vector2.ZERO) is Vector2 else Vector2.ZERO
	if not axis.is_finite():
		axis = Vector2.ZERO
	axis = axis.limit_length()
	var moving: bool = axis.length_squared() > 0.0001
	if float(player.stun_left) > 0.0:
		axis = Vector2.ZERO
		player.pending_cast = {}
		player.basic_target = 0
	if not player.mobility_state.is_empty():
		var motion: Dictionary = player.mobility_state
		motion.remaining = maxf(0.0, float(motion.remaining) - delta)
		var progress: float = 1.0 - float(motion.remaining) / float(motion.duration)
		motion.progress = progress
		player.position = Vector2(motion.origin).lerp(motion.target, progress)
		player.movement.position = player.position
		player.movement.stop()
		player.velocity = Vector2.ZERO
		if float(motion.remaining) <= 0.0:
			_finish_mobility(player, motion)
			player.mobility_state = {}
	else:
		_update_lane(player.movement.lane)
		player.movement.settings.move_speed = float(player.stats.move_speed) * (1.0 - float(player.slow))
		player.movement.position = player.position
		player.movement.step(axis, delta)
		player.position = player.movement.position
		player.velocity = player.movement.velocity
		if not axis.is_zero_approx():
			player.facing = axis.normalized()
	if not player.pending_cast.is_empty():
		player.pending_cast.remaining = float(player.pending_cast.remaining) - delta
		if moving and not bool(player.pending_cast.definition.get("cast_while_moving", false)):
			player.pending_cast = {}
		elif float(player.pending_cast.remaining) <= 0.0:
			_finish_cast(player)
	if int(player.basic_target) > 0:
		if moving or float(player.stun_left) > 0.0 or not player.mobility_state.is_empty():
			player.basic_target = 0
			_event("action_cancel", player)
		else:
			player.basic_windup = float(player.basic_windup) - delta
			if float(player.basic_windup) <= 0.0:
				_finish_basic(player)
	var automatic: bool = not moving and not bool(input.get("aiming", false)) and float(player.stealth_left) <= 0.0 and float(player.protection_left) <= 0.0 and float(player.auto_left) <= 0.0
	if (bool(input.get("attack", false)) or automatic) and float(player.stun_left) <= 0.0 and player.mobility_state.is_empty() and player.pending_cast.is_empty():
		_start_basic(player)


func _start_basic(player: Dictionary) -> void:
	if float(player.basic_left) > 0.0 or int(player.basic_target) > 0:
		return
	var target: Dictionary = _select_target(player, float(player.stats.basic_range), true)
	if target.is_empty():
		return
	player.protection_left = 0.0
	player.stealth_left = 0.0
	player.basic_target = target.id
	player.basic_windup = 0.2 / maxf(0.25, float(player.stats.attack_speed))
	player.basic_left = 1.0 / float(player.stats.attack_speed)
	player.facing = Vector2(player.position).direction_to(target.position)
	_event("attack_start", player, {"target_id": target.id, "target_position": target.position, "visual": Professions.definition(str(player.profession_id)).basic_visual,
		"direction": player.facing, "radius": player.stats.basic_range, "duration": player.basic_windup, "profession_id": player.profession_id})


func _finish_basic(player: Dictionary) -> void:
	var target: Dictionary = _entity(int(player.basic_target))
	player.basic_target = 0
	if not _targetable(player, target, true) or Vector2(player.position).distance_to(target.position) > float(player.stats.basic_range) + float(target.radius) + 0.35:
		return
	var relative_target: Dictionary = target.duplicate(false)
	relative_target.team = 1
	var context: Dictionary = {"basic": true, "direct": true, "action_id": _action_id(), "passive_targets": {},
		"armor_ignore": player.passives.basic_armor_ignore(relative_target)}
	var damage: float = _attack_value(player) * (1.0 + player.modifiers.bonus("basic_damage"))
	if player.passives.force_basic_crit() or _rng.randf() < float(player.stats.crit):
		damage *= float(player.stats.crit_damage)
	_queue_hit(int(player.id), int(target.id), damage, context)
	_event("attack", player, {"target_id": target.id, "target_position": target.position, "visual": Professions.definition(str(player.profession_id)).basic_visual,
		"direction": player.facing, "radius": player.stats.basic_range, "duration": 0.28, "profession_id": player.profession_id})


func _finish_cast(player: Dictionary) -> void:
	var context: Dictionary = player.pending_cast
	player.pending_cast = {}
	context.origin = player.position
	var definition: Dictionary = context.definition
	for effect: Dictionary in definition.effects:
		match str(effect.type):
			"area_damage", "cone_damage":
				for target: Dictionary in _entities():
					if _targetable(player, target, false, true) and Vector2(player.position).distance_to(target.position) <= float(definition.radius) + float(target.radius):
						if effect.type == "cone_damage" and absf(Vector2(context.direction).angle_to(Vector2(target.position) - Vector2(player.position))) > deg_to_rad(float(definition.angle) * 0.5):
							continue
						_skill_hit(context, effect, target)
						if effect.has("stun"):
							_stun(target, float(effect.stun))
			"piercing_projectile":
				projectiles.append({"id": _action_id(), "source_id": player.id, "team": player.team, "skill_id": definition.id, "visual": definition.visual,
					"origin": player.position, "position": player.position, "direction": context.direction, "radius": definition.radius,
					"speed": effect.speed, "range": definition.range, "travelled": 0.0, "remaining": float(definition.range) / float(effect.speed),
					"duration": float(definition.range) / float(effect.speed), "context": context, "effect": effect, "hit_ids": {}, "hit_count": 0})
			"damage_zone":
				areas.append({"id": _action_id(), "source_id": player.id, "team": player.team, "skill_id": definition.id, "visual": definition.visual,
					"position": context.endpoint, "radius": definition.radius, "remaining": effect.duration, "duration": effect.duration,
					"slow": effect.slow, "next_tick": effect.interval, "ticks_left": effect.ticks, "context": context, "effect": effect})
			"chain_damage":
				_chain(context, effect)
			"attack_buff":
				player.rage_left = effect.duration
				player.rage_amount = effect.amount
				for unit: Dictionary in units:
					if int(unit.team) == int(player.team) and unit.kind not in ["core", "tower"] and Vector2(player.position).distance_to(unit.position) <= float(definition.radius):
						unit.buff_left = effect.duration
						unit.buff_amount = effect.amount
			"shield_buff", "skill_charge", "periodic_heal", "attack_speed_buff", "lifesteal_buff":
				player.buffs.apply(definition, effect, float(player.max_hp), 0.0)
				_rebuild_stats(player)
			"dash_damage", "leap_control":
				var duration: float = float(effect.get("duration", 0.2))
				var motion: Dictionary = {"id": definition.id, "kind": "leap" if effect.type == "leap_control" else "dash", "visual": definition.visual,
					"origin": player.position, "target": context.endpoint, "position": player.position,
					"direction": context.direction, "duration": duration, "remaining": duration, "progress": 0.0, "context": context, "effect": effect}
				if effect.type == "dash_damage":
					# Flying-kick art already animates from its accepted origin to endpoint.
					player.position = context.endpoint
					player.movement.position = player.position
					player.movement.stop()
					_finish_mobility(player, motion)
				else:
					player.mobility_state = motion
					_event("mobility_start", player, {"visual": definition.visual, "direction": context.direction,
						"target_position": context.endpoint, "start_position": player.position, "duration": duration, "radius": definition.radius})
			"blink":
				if effect.has("return_window") and not bool(context.secondary):
					player.shadow_return = {"position": player.position, "remaining": effect.return_window, "duration": effect.return_window}
				player.position = context.endpoint
				player.movement.position = player.position
				player.movement.stop()
			"stealth":
				player.stealth_left = effect.duration
	player.auto_left = 0.3
	if str(definition.id) == "leap_strike":
		return
	_event("cast", player, {"visual": definition.visual, "slot": context.slot, "direction": context.direction,
		"target_position": context.endpoint, "origin": context.origin, "start_position": context.origin,
		"radius": definition.radius, "range": definition.range, "angle": definition.get("angle", 360.0), "secondary": context.secondary})


func _finish_mobility(player: Dictionary, motion: Dictionary) -> void:
	var context: Dictionary = motion.context
	var effect: Dictionary = motion.effect
	for target: Dictionary in _entities():
		if not _targetable(player, target, false, true):
			continue
		var hit: bool = Vector2(player.position).distance_to(target.position) <= float(context.definition.radius) + float(target.radius)
		if effect.type == "dash_damage":
			hit = _segment_distance(target.position, motion.origin, motion.target) <= float(context.definition.radius) + float(target.radius)
		if hit:
			if effect.has("coefficient"):
				_skill_hit(context, effect, target)
			if effect.has("stun"):
				_stun(target, float(effect.stun))
			if effect.has("knockback"):
				target.position = _movement_endpoint(target, Vector2(target.position) + Vector2(context.direction) * float(effect.knockback), true)
	_event("mobility_end", player, {"visual": context.definition.visual, "radius": context.definition.radius, "direction": context.direction})
	if str(context.definition.id) == "leap_strike":
		_event("cast", player, {"visual": context.definition.visual, "slot": "mobility", "phase": "land",
			"direction": context.direction, "radius": context.definition.radius, "origin": context.origin, "target_position": player.position})


func _chain(context: Dictionary, effect: Dictionary) -> void:
	var source: Dictionary = _player(int(context.source_id))
	var target: Dictionary = _entity(int(context.target_id))
	var visited: Dictionary = {}
	var origin: Vector2 = source.position
	for hop: int in range(int(effect.bounces) + 1):
		if not _targetable(source, target, false) or origin.distance_to(target.position) > float(context.definition.range if hop == 0 else context.definition.radius):
			break
		visited[int(target.id)] = true
		var hit_effect: Dictionary = effect.duplicate()
		hit_effect.coefficient = effect.coefficient if hop == 0 else effect.bounce_coefficient
		_skill_hit(context, hit_effect, target)
		_event("chain_arc", source, {"position": origin, "target_id": target.id, "target_position": target.position,
			"visual": context.definition.visual, "direction": origin.direction_to(target.position), "duration": 0.12, "hop": hop, "instance_id": context.action_id})
		origin = target.position
		target = {}
		var nearest: float = INF
		for candidate: Dictionary in _entities():
			if not visited.has(int(candidate.id)) and _targetable(source, candidate, false):
				var distance: float = origin.distance_to(candidate.position)
				if distance <= float(context.definition.radius) and distance < nearest:
					target = candidate
					nearest = distance


func _step_outputs(delta: float) -> void:
	for projectile: Dictionary in projectiles.duplicate():
		var from: Vector2 = projectile.position
		projectile.travelled = minf(float(projectile.range), float(projectile.travelled) + float(projectile.speed) * delta)
		var to: Vector2 = Vector2(projectile.origin) + Vector2(projectile.direction) * float(projectile.travelled)
		projectile.position = to
		projectile.remaining = maxf(0.0, (float(projectile.range) - float(projectile.travelled)) / float(projectile.speed))
		var candidates: Array[Dictionary] = []
		for target: Dictionary in _entities():
			if _targetable(_player(int(projectile.source_id)), target, false, true) and not projectile.hit_ids.has(int(target.id)):
				if _segment_distance(target.position, from, to) <= float(projectile.radius) + float(target.radius):
					candidates.append(target)
		candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return from.distance_squared_to(a.position) < from.distance_squared_to(b.position))
		for target: Dictionary in candidates:
			projectile.hit_ids[int(target.id)] = true
			var effect: Dictionary = projectile.effect.duplicate()
			effect.coefficient = float(effect.coefficient) * pow(float(effect.falloff), int(projectile.hit_count))
			projectile.hit_count = int(projectile.hit_count) + 1
			_skill_hit(projectile.context, effect, target)
			_event("projectile_hit", _player(int(projectile.source_id)), {"position": target.position, "target_id": target.id,
				"target_position": target.position, "visual": projectile.visual, "radius": projectile.radius, "direction": projectile.direction, "instance_id": projectile.id})
		if float(projectile.remaining) <= 0.000001:
			projectiles.erase(projectile)
	for area: Dictionary in areas.duplicate():
		area.remaining = maxf(0.0, float(area.remaining) - delta)
		area.next_tick = float(area.next_tick) - delta
		while float(area.next_tick) <= 0.000001 and int(area.ticks_left) > 0:
			area.next_tick = float(area.next_tick) + float(area.effect.interval)
			area.ticks_left = int(area.ticks_left) - 1
			for target: Dictionary in _entities():
				if _targetable(_player(int(area.source_id)), target, false, true) and Vector2(area.position).distance_to(target.position) <= float(area.radius) + float(target.radius):
					_skill_hit(area.context, area.effect, target, false)
			_event("area_tick", _player(int(area.source_id)), {"position": area.position, "visual": area.visual, "radius": area.radius, "instance_id": area.id})
		if float(area.remaining) <= 0.000001:
			areas.erase(area)


func _skill_hit(context: Dictionary, effect: Dictionary, target: Dictionary, direct: bool = true) -> void:
	var damage: float = float(context.attack) * float(effect.coefficient) * float(context.damage_multiplier)
	if context.slot == "damage":
		damage *= 1.0 + float(context.skill_bonus)
	if direct and _rng.randf() < float(context.crit):
		damage *= float(context.crit_damage)
	_queue_hit(int(context.source_id), int(target.id), damage, {"action_id": context.action_id, "direct": direct, "passive_targets": context.passive_targets})


func _queue_hit(source_id: int, target_id: int, damage: float, context: Dictionary = {}) -> void:
	if damage > 0.0 and is_finite(damage):
		_hits.append({"source_id": source_id, "target_id": target_id, "damage": damage, "context": context})


func _resolve_hits() -> void:
	# All attacks accepted for this tick resolve even if their owner dies this tick.
	for hit: Dictionary in _hits:
		var source: Dictionary = _entity(int(hit.source_id))
		var target: Dictionary = _entity(int(hit.target_id))
		if source.is_empty() or target.is_empty() or float(target.hp) <= 0.0 or int(source.team) == int(target.team) or _protected(target):
			continue
		if target.kind == "hero" and float(target.protection_left) > 0.0:
			continue
		var raw: float = hit.damage
		var armor: float = float(target.stats.armor) if target.kind == "hero" else float(target.get("armor", 0.0))
		var relative_target: Dictionary = target.duplicate(false)
		relative_target.team = 1
		if source.kind == "hero":
			raw *= 1.0 + source.passives.outgoing_bonus(relative_target, hit.context)
			armor *= 1.0 - clampf(float(hit.context.get("armor_ignore", 0.0)), 0.0, 1.0)
		var effective: float = raw * 100.0 / (100.0 + maxf(0.0, armor))
		var absorbed: float = target.buffs.absorb(effective) if target.kind == "hero" else 0.0
		var actual: float = minf(float(target.hp), maxf(0.0, effective - absorbed))
		target.hp = maxf(0.0, float(target.hp) - actual)
		if target.kind == "hero":
			target.stealth_left = 0.0
			target.passives.on_received_damage(actual + absorbed)
			if source.kind == "hero" and actual + absorbed > 0.0:
				target.last_enemy_hit = elapsed
				target.last_enemy_id = source.id
		if source.kind == "hero":
			var missing: float = source.passives.on_dealt_damage(relative_target, actual, absorbed, hit.context)
			_heal(source, (float(source.max_hp) - float(source.hp)) * missing)
			for healing: Dictionary in source.buffs.healing_from_damage(actual):
				_heal(source, float(healing.amount), str(healing.id))
		_event("hit", source, {"position": target.position, "target_id": target.id, "team": target.team,
			"amount": actual, "absorbed": absorbed, "radius": target.radius, "visual": "impact",
			"direction": Vector2(source.position).direction_to(target.position), "impact_position": target.position})
	_hits.clear()


func _resolve_deaths() -> void:
	for entity: Dictionary in _entities():
		if float(entity.hp) > 0.0 or bool(entity.get("dead_rewarded", false)):
			continue
		entity.dead_rewarded = true
		_event("death", entity, {"target_id": entity.id, "radius": entity.radius})
		if entity.kind == "hero":
			entity.deaths = int(entity.deaths) + 1
			entity.respawn_left = RESPAWN_SECONDS
			entity.pending_cast = {}
			entity.basic_target = 0
			entity.mobility_state = {}
			entity.shadow_return = {}
			entity.stealth_left = 0.0
			entity.rage_left = 0.0
			entity.buffs.clear()
			entity.passives.reset()
			entity.velocity = Vector2.ZERO
			entity.movement.stop()
			_rebuild_stats(entity)
			# Launched projectiles/zones intentionally survive their caster's death.
			if int(entity.last_enemy_id) > 0 and elapsed - float(entity.last_enemy_hit) <= 10.0:
				var killer: Dictionary = _player(int(entity.last_enemy_id))
				killer.kills = int(killer.kills) + 1
				award_xp(int(killer.id), 40)
		else:
			for player: Dictionary in players:
				if int(player.team) == int(entity.team):
					continue
				if entity.kind == "tower":
					award_xp(int(player.id), 30)
				elif entity.kind != "core" and float(player.hp) > 0.0 and Vector2(player.position).distance_to(entity.position) <= 12.0:
					award_xp(int(player.id), 5)


func _resolve_result() -> void:
	var winners: Array[int] = []
	for player: Dictionary in players:
		if int(player.kills) >= 3 or float(_core(1 - int(player.team)).hp) <= 0.0:
			winners.append(int(player.id))
	if winners.is_empty():
		return
	winner_id = -1 if winners.size() == 2 else winners[0]
	result = "draw" if winner_id == -1 else ("three_kills" if int(_player(winner_id).kills) >= 3 else "core_destroyed")
	_event("result", players[0], {"winner_id": winner_id, "reason": result})


func award_xp(player_id: int, amount: int) -> void:
	var player: Dictionary = _player(player_id)
	if player.is_empty() or amount <= 0 or not result.is_empty():
		return
	player.xp = int(player.xp) + amount
	while int(player.level) < LEVEL_CAP and int(player.xp) >= 20 + 10 * (int(player.level) - 1):
		player.xp = int(player.xp) - (20 + 10 * (int(player.level) - 1))
		player.level = int(player.level) + 1
		player.pending_drafts = int(player.pending_drafts) + 1
		_rebuild_stats(player)
		_event("level", player)
	_open_draft(player)


func _open_draft(player: Dictionary) -> void:
	if not result.is_empty() or int(player.pending_drafts) <= 0 or not player.draft_options.is_empty():
		return
	var options: Array[Dictionary] = []
	var definitions: Dictionary = Catalog.skills_for_loadout(player.loadout)
	var tags: Array = []
	for definition: Dictionary in definitions.values():
		tags.append_array(definition.get("tags", []))
	for card: Dictionary in _cards:
		if int(player.modifiers.counts.get(card.id, 0)) >= int(card.limit):
			continue
		if card.has("requires") and not tags.has(card.requires):
			continue
		if not _card_has_benefit(player, card):
			continue
		options.append(card.duplicate(true))
	var draft: Array[Dictionary] = []
	while draft.size() < 3 and not options.is_empty():
		var index: int = _rng.randi_range(0, options.size() - 1)
		var card: Dictionary = options[index]
		options.remove_at(index)
		card.description = Catalog.format_description(str(card.description), definitions)
		card["preview"] = "已选 %d / %d" % [int(player.modifiers.counts.get(card.id, 0)), int(card.limit)]
		draft.append(card)
	player.draft_options = draft
	player.draft_id = int(player.draft_id) + 1
	player.draft_remaining = DRAFT_SECONDS if not draft.is_empty() else 0.0
	if draft.is_empty():
		player.pending_drafts = 0


func _card_has_benefit(player: Dictionary, card: Dictionary) -> bool:
	var candidate = Modifiers.new()
	candidate.counts = player.modifiers.counts.duplicate()
	candidate.counts[card.id] = int(candidate.counts.get(card.id, 0)) + 1
	candidate.rebuild(_cards)
	var stat: String = card.stat
	if stat.ends_with("_cooldown"):
		for slot: String in player.loadout:
			var base: float = float(Catalog.skill(str(player.loadout[slot])).cooldown)
			if candidate.cooldown(slot, base) < player.modifiers.cooldown(slot, base) - 0.00001:
				return true
		return false
	if stat == "damage_radius":
		return minf(1.0, candidate.bonus(stat)) > minf(1.0, player.modifiers.bonus(stat)) + 0.00001
	var key: String = "max_hp" if stat == "health" else ("move_speed_multiplier" if stat == "move_speed" else stat)
	var next_stats: Dictionary = candidate.hero_stats(int(player.level), str(player.profession_id))
	var current: Dictionary = player.modifiers.hero_stats(int(player.level), str(player.profession_id))
	return float(next_stats[key]) > float(current[key]) + 0.00001 if next_stats.has(key) else candidate.bonus(stat) > player.modifiers.bonus(stat) + 0.00001


func _rebuild_stats(player: Dictionary) -> void:
	var old_max: float = player.max_hp
	player.stats = player.modifiers.hero_stats(int(player.level), str(player.profession_id))
	player.stats.attack_speed = minf(3.0, float(player.stats.attack_speed) + float(Professions.definition(str(player.profession_id)).base.attack_speed) * player.buffs.bonus("attack_speed_buff"))
	player.max_hp = player.stats.max_hp
	if float(player.hp) > 0.0:
		player.hp = minf(float(player.max_hp), float(player.hp) + maxf(0.0, float(player.max_hp) - old_max))


func _step_units(delta: float) -> void:
	for unit: Dictionary in units:
		if float(unit.hp) <= 0.0 or unit.kind == "core":
			continue
		unit.cooldown = maxf(0.0, float(unit.cooldown) - delta)
		unit.stun_left = maxf(0.0, float(unit.stun_left) - delta)
		unit.buff_left = maxf(0.0, float(unit.buff_left) - delta)
		unit.slow = _slow_for(unit)
		if float(unit.stun_left) > 0.0:
			unit.target = 0
			continue
		if int(unit.target) > 0 and float(unit.windup) > 0.0:
			unit.windup = maxf(0.0, float(unit.windup) - delta)
			if float(unit.windup) <= 0.0:
				var locked: Dictionary = _entity(int(unit.target))
				if _targetable(unit, locked, true) and Vector2(unit.position).distance_to(locked.position) <= float(unit.range) + float(locked.radius) + 0.4:
					_queue_hit(int(unit.id), int(locked.id), float(unit.attack) * (1.0 + (float(unit.buff_amount) if float(unit.buff_left) > 0.0 else 0.0)))
					_event("attack", unit, {"target_id": locked.id, "target_position": locked.position, "visual": "projectile" if unit.kind in ["ranged", "tower"] else "melee", "direction": unit.facing, "duration": 0.25})
				unit.target = 0
			continue
		var target: Dictionary = _select_target(unit, float(unit.range) if unit.kind == "tower" else 8.0, true)
		if not target.is_empty():
			unit.facing = Vector2(unit.position).direction_to(target.position)
			if Vector2(unit.position).distance_to(target.position) <= float(unit.range) + float(target.radius):
				if float(unit.cooldown) <= 0.0:
					unit.target = target.id
					unit.windup = 0.3
					if unit.kind == "ranged":
						unit.windup /= Catalog.RANGED_MINION_PROJECTILE_SPEED_SCALE
					unit.cooldown = 1.2 if unit.kind == "ranged" else 1.0
					_event("attack_start", unit, {"target_id": target.id, "target_position": target.position, "visual": "projectile" if unit.kind in ["ranged", "tower"] else "melee", "direction": unit.facing, "duration": unit.windup})
			elif unit.kind != "tower":
				_move_unit(unit, target.position, delta)
		elif unit.kind != "tower":
			_move_unit(unit, Vector2(30 if int(unit.team) == 0 else -30, 0), delta)


func _select_target(source: Dictionary, distance_limit: float, buildings: bool, aim: Vector2 = Vector2.ZERO) -> Dictionary:
	var best: Dictionary = {}
	var score: float = INF
	for candidate: Dictionary in _entities():
		if not _targetable(source, candidate, buildings):
			continue
		var distance: float = Vector2(source.position).distance_to(candidate.position)
		if distance > distance_limit + float(candidate.radius):
			continue
		var priority: float = 0.0 if candidate.kind == "hero" else (100.0 if candidate.kind not in ["tower", "core"] else 200.0)
		if source.kind in ["melee", "ranged"]:
			# Lane minions clear the wave and structures before pursuing heroes.
			priority = 200.0 if candidate.kind == "hero" else (100.0 if candidate.kind in ["tower", "core"] else 0.0)
		var value: float = priority + distance
		if not aim.is_zero_approx():
			value += absf(aim.angle_to(Vector2(candidate.position) - Vector2(source.position))) * 10.0
		if value < score:
			score = value
			best = candidate
	return best


func _targetable(source: Dictionary, target: Dictionary, buildings: bool, area: bool = false) -> bool:
	if source.is_empty() or target.is_empty() or int(source.team) == int(target.team) or float(target.hp) <= 0.0:
		return false
	if not buildings and target.kind in ["tower", "core"]:
		return false
	if _protected(target):
		return false
	if target.kind == "hero" and (float(target.protection_left) > 0.0 or (not area and float(target.stealth_left) > 0.0)):
		return false
	return true


func _protected(target: Dictionary) -> bool:
	if target.kind not in ["tower", "core"]:
		return false
	for unit: Dictionary in units:
		if int(unit.team) != int(target.team) or unit.kind != "tower" or float(unit.hp) <= 0.0:
			continue
		if target.kind == "core" or int(unit.get("tier", 0)) < int(target.get("tier", 0)):
			return true
	return false


func _spawn(kind: String, team: int, point: Vector2, hp: float, attack: float, radius: float, attack_range: float) -> Dictionary:
	var unit: Dictionary = {"id": _next_id, "kind": kind, "team": team, "position": point,
		"facing": Vector2.RIGHT if team == 0 else Vector2.LEFT, "hp": hp, "max_hp": hp, "attack": attack,
		"radius": radius, "range": attack_range, "armor": 30.0 if kind in ["tower", "core"] else 0.0,
		"cooldown": 0.0, "windup": 0.0, "target": 0, "stun_left": 0.0, "buff_left": 0.0,
		"buff_amount": 0.0, "slow": 0.0, "dead_rewarded": false, "summoned": false}
	_next_id += 1
	units.append(unit)
	return unit


func _spawn_wave() -> void:
	for team: int in [0, 1]:
		var count: int = 0
		for unit: Dictionary in units:
			if int(unit.team) == team and unit.kind not in ["tower", "core"] and float(unit.hp) > 0.0:
				count += 1
		for index: int in range(mini(6, 30 - count)):
			var side: float = -1.0 if team == 0 else 1.0
			var ranged: bool = index >= 3
			_spawn("ranged" if ranged else "melee", team, Vector2(side * (25 + (1 if ranged else 0)), (index % 3 - 1) * 0.8),
				220 if ranged else 320, 22 if ranged else 28, 0.32, 5.0 if ranged else 0.9)


func _move_unit(unit: Dictionary, goal: Vector2, delta: float) -> void:
	var motion: Vector2 = (goal - Vector2(unit.position)).limit_length(2.0 * (1.0 - float(unit.slow)) * delta)
	var next: Vector2 = Vector2(unit.position) + motion
	for building: Dictionary in units:
		if building.kind not in ["tower", "core"] or float(building.hp) <= 0.0:
			continue
		var gap: float = float(building.radius) + float(unit.radius) + 0.02
		var away: Vector2 = next - Vector2(building.position)
		if away.length() < gap:
			var normal: Vector2 = (Vector2(unit.position) - Vector2(building.position)).normalized()
			if normal.is_zero_approx():
				normal = Vector2.UP
			var slide: Vector2 = motion.slide(normal)
			if slide.length_squared() < 0.000001:
				slide = normal.orthogonal() * (1.0 if int(unit.id) % 2 == 0 else -1.0) * motion.length()
			next = Vector2(unit.position) + slide
			away = next - Vector2(building.position)
			if away.length() < gap:
				next = Vector2(building.position) + away.normalized() * gap
	unit.position = _clamp(next, float(unit.radius))
	if not motion.is_zero_approx():
		unit.facing = motion.normalized()


func _separate() -> void:
	var entities: Array[Dictionary] = _entities()
	for first: int in range(entities.size()):
		var a: Dictionary = entities[first]
		if float(a.hp) <= 0.0:
			continue
		for second: int in range(first + 1, entities.size()):
			var b: Dictionary = entities[second]
			if float(b.hp) <= 0.0:
				continue
			var a_fixed: bool = a.kind in ["tower", "core"]
			var b_fixed: bool = b.kind in ["tower", "core"]
			if a_fixed and b_fixed:
				continue
			var offset: Vector2 = Vector2(b.position) - Vector2(a.position)
			var distance: float = offset.length()
			var gap: float = float(a.radius) + float(b.radius)
			if distance >= gap:
				continue
			var normal: Vector2 = offset / distance if distance > 0.0001 else Vector2.UP
			var correction: Vector2 = normal * (gap - distance + 0.001)
			if not a_fixed:
				a.position = _clamp(Vector2(a.position) - correction * (1.0 if b_fixed else 0.5), float(a.radius))
			if not b_fixed:
				b.position = _clamp(Vector2(b.position) + correction * (1.0 if a_fixed else 0.5), float(b.radius))


func _movement_endpoint(player: Dictionary, destination: Vector2, sweep: bool) -> Vector2:
	var endpoint: Vector2 = _clamp(destination, float(player.radius))
	var origin: Vector2 = player.position
	if sweep:
		var length: float = origin.distance_to(endpoint)
		var steps: int = maxi(1, int(ceil(length / 0.15)))
		var previous: Vector2 = origin
		for index: int in range(1, steps + 1):
			var point: Vector2 = origin.lerp(endpoint, float(index) / float(steps))
			if not _free_point(point, player):
				return previous
			previous = point
		return endpoint
	# Teleports may cross blockers but may never finish inside a living entity.
	for attempt: int in range(40):
		if _free_point(endpoint, player):
			return endpoint
		endpoint = endpoint.move_toward(origin, 0.15)
	return origin


func _free_point(point: Vector2, player: Dictionary) -> bool:
	for entity: Dictionary in _entities():
		if int(entity.id) != int(player.id) and float(entity.hp) > 0.0 and point.distance_to(entity.position) < float(player.radius) + float(entity.radius) + 0.01:
			return false
	return true


func _update_lane(lane: LaneDefinition) -> void:
	lane.friendly_tower_positions.clear()
	lane.tower_positions.clear()
	for unit: Dictionary in units:
		if unit.kind == "tower" and float(unit.hp) > 0.0:
			if int(unit.team) == 0:
				lane.friendly_tower_positions.append(unit.position)
			else:
				lane.tower_positions.append(unit.position)


func _slow_for(entity: Dictionary) -> float:
	if entity.kind in ["tower", "core"]:
		return 0.0
	var slow: float = 0.0
	for area: Dictionary in areas:
		if int(area.team) != int(entity.team) and Vector2(area.position).distance_to(entity.position) <= float(area.radius) + float(entity.radius):
			slow = maxf(slow, float(area.slow))
	return minf(0.9, slow)


func _stun(target: Dictionary, duration: float) -> void:
	if target.kind in ["tower", "core"]:
		return
	target.stun_left = maxf(float(target.stun_left), duration)
	if target.kind == "hero":
		target.pending_cast = {}
		target.basic_target = 0
	else:
		target.target = 0
	_event("control", target, {"target_id": target.id, "visual": "stun", "duration": duration})


func _heal(player: Dictionary, amount: float, buff_id: String = "") -> void:
	if amount <= 0.0 or float(player.hp) <= 0.0:
		return
	var actual: float = minf(amount, float(player.max_hp) - float(player.hp))
	player.hp = minf(float(player.max_hp), float(player.hp) + actual)
	if actual > 0.0:
		_event("heal", player, {"amount": actual, "target_id": player.id, "buff_id": buff_id})


func _attack_value(player: Dictionary) -> float:
	return float(player.stats.base_attack) * (1.0 + player.modifiers.bonus("attack") + (float(player.rage_amount) if float(player.rage_left) > 0.0 else 0.0))


func _active_buffs(player: Dictionary) -> Dictionary:
	var output: Dictionary = player.buffs.snapshot()
	if float(player.rage_left) > 0.0:
		output["rage"] = {"id": "rage", "name": "狂暴", "type": "attack_buff", "remaining": player.rage_left, "duration": 5.0, "amount": player.rage_amount}
	return output


func _mobility_snapshot(player: Dictionary) -> Dictionary:
	var output: Dictionary = player.mobility_state.duplicate(true)
	output.erase("context")
	output.erase("effect")
	return output


func _public_outputs(values: Array[Dictionary]) -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for value: Dictionary in values:
		var state: Dictionary = value.duplicate(true)
		for key: String in ["context", "effect", "hit_ids", "hit_count"]:
			state.erase(key)
		output.append(state)
	return output


func _entities() -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	output.append_array(players)
	output.append_array(units)
	return output


func _player(id: int) -> Dictionary:
	return players[id - 1] if id in [1, 2] else {}


func _entity(id: int) -> Dictionary:
	if id in [1, 2]:
		return _player(id)
	for unit: Dictionary in units:
		if int(unit.id) == id:
			return unit
	return {}


func _core(team: int) -> Dictionary:
	for unit: Dictionary in units:
		if unit.kind == "core" and int(unit.team) == team:
			return unit
	return {}


func _event(kind: String, entity: Dictionary, extra: Dictionary = {}) -> void:
	var event: Dictionary = {"event_id": _next_event_id, "tick": tick, "kind": kind, "source_id": entity.get("id", 0),
		"position": entity.get("position", Vector2.ZERO), "team": entity.get("team", 0), "amount": 0.0}
	_next_event_id += 1
	event.merge(extra, true)
	events.append(event)
	if events.size() > 1024:
		events.pop_front()


func _action_id() -> int:
	var value: int = _next_action_id
	_next_action_id += 1
	return value


func _clamp(point: Vector2, radius: float) -> Vector2:
	var bounds: Rect2 = BOUNDS.grow(-radius)
	return Vector2(clampf(point.x, bounds.position.x, bounds.end.x), clampf(point.y, bounds.position.y, bounds.end.y))


func _segment_distance(point: Vector2, from: Vector2, to: Vector2) -> float:
	var segment: Vector2 = to - from
	var weight: float = clampf((point - from).dot(segment) / maxf(0.000001, segment.length_squared()), 0.0, 1.0)
	return point.distance_to(from + segment * weight)
