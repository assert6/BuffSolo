extends SceneTree
## Headless PvP rules regression; drives the same commands used by the server.

const Battle = preload("res://scripts/combat/pvp_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")
var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_initial_and_movement()
	_test_minion_projectile_speed()
	_test_minion_target_priority()
	_test_minions_attack_tower_before_hero()
	_test_combat_and_ownership()
	_test_cards_keep_world_running()
	_test_skills_and_buffs()
	_test_projectiles_after_death()
	_test_simultaneous_win()
	_test_structures_and_forfeit()
	_test_sustained_simulation()
	_test_live_lane_progression()
	_test_live_duel_completion()
	print("PVP_COMBAT_TEST: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _battle(loadout: Dictionary = {}, profession: String = "warrior"):
	var profiles: Array[Dictionary] = [{"profession_id": profession, "loadout": loadout}, {"profession_id": profession, "loadout": loadout}]
	var battle = Battle.new(profiles)
	battle._rng.seed = 101
	for hero: Dictionary in battle.players:
		hero.protection_left = 0.0
		hero.position = Vector2(-1 if int(hero.id) == 1 else 1, 0)
		hero.movement.position = hero.position
	# Keep structures, remove minions to isolate hero interactions.
	for index: int in range(battle.units.size() - 1, -1, -1):
		if battle.units[index].kind not in ["tower", "core"]:
			battle.units.remove_at(index)
	return battle


func _advance(battle, seconds: float, inputs: Dictionary = {}) -> void:
	for index: int in range(int(ceil(seconds * 60.0))):
		battle.step(1.0 / 60.0, inputs)


func _quiet_inputs() -> Dictionary:
	return {1: {"aiming": true}, 2: {"aiming": true}}


func _test_initial_and_movement() -> void:
	var battle = Battle.new()
	_expect(battle.players.size() == 2, "two independent players")
	_expect(battle.units.size() == 18, "six structures and twelve first-wave minions")
	_expect(battle.players[0].modifiers != battle.players[1].modifiers, "separate modifiers")
	_expect(battle.players[0].buffs != battle.players[1].buffs, "separate buffs")
	var origin: Vector2 = battle.players[0].position
	_advance(battle, 0.5, {1: {"move": Vector2(1000, 0), "aiming": true}})
	_expect(Vector2(battle.players[0].position).distance_to(origin) <= 2.01, "movement input is normalized, no speed hack")
	_expect(Vector2(battle.players[0].position).x > origin.x, "movement advances server position")
	_expect(Vector2(battle.players[1].velocity).is_zero_approx(), "remote player does not share input")
	battle.step(1.0 / 60.0, {1: {"move": Vector2(INF, 0)}})
	_expect(Vector2(battle.players[0].position).is_finite(), "non-finite movement is rejected")
	_expect(not battle.cast(9, "damage"), "unknown player rejected")
	_expect(not battle.cast(1, "not_a_slot"), "unknown slot rejected")
	_expect(not battle.cast(1, "damage", Vector2(NAN, 0)), "non-finite aim rejected")
	var snapshot: Dictionary = battle.snapshot(2)
	_expect(int(snapshot.hero_id) == 2 and snapshot.hero_position == battle.players[1].position, "snapshot scoped to viewer")
	_expect(not snapshot.players[0].has("movement") and not snapshot.players[0].has("modifiers"), "wire snapshot has no runtime objects")
	_expect(snapshot.skill_info.has("damage"), "HUD skill metadata")


func _test_combat_and_ownership() -> void:
	var battle = _battle()
	var hp: float = battle.players[1].hp
	_advance(battle, 0.5, {1: {"attack": true}, 2: {"aiming": true}})
	_expect(float(battle.players[1].hp) < hp, "manual basic damages opponent")
	_expect(float(battle.players[0].hp) == float(battle.players[0].max_hp), "other player's aiming suppresses automatic attacks")
	var had_hit: bool = false
	for event: Dictionary in battle.consume_events():
		if event.kind == "hit" and int(event.source_id) == 1 and int(event.target_id) == 2:
			had_hit = true
	_expect(had_hit, "events preserve real source and target identity")
	battle = _battle()
	hp = battle.players[0].hp
	_expect(battle.cast(2, "damage", Vector2.LEFT), "second player can cast")
	_expect(not battle.cast(2, "damage", Vector2.LEFT), "duplicate cast rejected by cooldown")
	_advance(battle, 0.3, _quiet_inputs())
	_expect(float(battle.players[0].hp) < hp, "second player's skill damages team zero")
	_expect(float(battle.players[1].hp) == float(battle.players[1].max_hp), "skill does not damage caster")
	battle._queue_hit(2, 1, 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(float(battle.players[0].hp) == 0.0 and int(battle.players[1].kills) == 1, "hero death credits opposing hero")
	_expect(float(battle.players[0].respawn_left) == 8.0, "PvP respawn delay")
	_expect(not battle.cast(1, "buff"), "dead hero cannot cast")
	_advance(battle, 7.8, _quiet_inputs())
	_expect(float(battle.players[0].hp) == 0.0, "does not respawn early")
	_advance(battle, 0.25, _quiet_inputs())
	_expect(float(battle.players[0].hp) > 0.0 and int(battle.players[0].life_id) == 2, "respawns into a new life")
	_expect(int(battle.players[1].kills) == 1, "death credited exactly once")
	_expect(int(battle.players[0].last_enemy_id) == 0, "previous life's damage cannot credit another death")


func _test_cards_keep_world_running() -> void:
	var battle = _battle()
	battle.award_xp(1, 20)
	_expect(not battle.players[0].draft_options.is_empty(), "upgrade offers cards")
	var draft: int = battle.players[0].draft_id
	var time_before: float = battle.elapsed
	var hp: float = battle.players[0].hp
	_advance(battle, 0.5, {1: {"aiming": true}, 2: {"attack": true}})
	_expect(battle.elapsed > time_before + 0.49, "card panel does not pause simulation")
	_expect(float(battle.players[0].hp) < hp, "choosing player remains vulnerable")
	_expect(battle.cast(1, "buff"), "card selection does not block skills")
	_expect(not battle.choose_card(1, "invalid_card", draft), "invalid card rejected")
	var selected: String = battle.players[0].draft_options[0].id
	_expect(not battle.choose_card(1, selected, draft + 1), "stale/wrong draft rejected")
	_expect(battle.choose_card(1, selected, draft), "valid card accepted")
	_expect(not battle.choose_card(1, selected, draft), "duplicate selection is idempotent")
	_expect(int(battle.players[0].modifiers.counts[selected]) == 1, "one card application")
	_expect(battle.players[1].modifiers.counts.is_empty(), "cards belong only to their owner")
	battle.award_xp(1, 30)
	selected = battle.players[0].draft_options[0].id
	var previous_count: int = battle.players[0].modifiers.counts.get(selected, 0)
	battle._queue_hit(2, 1, 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(not battle.players[0].draft_options.is_empty(), "death preserves pending choice")
	_expect(battle.choose_card(1, selected, int(battle.players[0].draft_id)), "dead hero can select card")
	_expect(int(battle.players[0].modifiers.counts[selected]) == previous_count + 1, "dead selection applies once")
	battle.award_xp(2, 100)
	var first: String = battle.players[1].draft_options[0].id
	_advance(battle, 8.1, _quiet_inputs())
	_expect(int(battle.players[1].modifiers.counts.get(first, 0)) >= 1, "eight-second timeout chooses first card")


func _test_minion_projectile_speed() -> void:
	for team: int in [0, 1]:
		var battle = _battle()
		battle.units.clear()
		for player: Dictionary in battle.players:
			player.position = Vector2(-30 if int(player.team) == 0 else 30, 4)
		var shooter: Dictionary = battle._spawn("ranged", team, Vector2.ZERO, 110.0, 22.0, 0.32, 5.0)
		var target: Dictionary = battle._spawn("melee", 1 - team, Vector2(4, 0), 10000.0, 0.0, 0.32, 0.9)
		target.cooldown = 1000.0
		battle._step_units(0.01)
		_expect(is_equal_approx(float(shooter.windup), 0.3 / 0.7), "PvP ranged minion uses seventy-percent projectile speed for either team")
		var starts: Array = battle.events.filter(func(event: Dictionary) -> bool: return event.kind == "attack_start" and int(event.source_id) == int(shooter.id))
		_expect(starts.size() == 1 and is_equal_approx(float(starts[0].duration), 0.3 / 0.7), "PvP visual travel uses the same delayed damage timer")
		battle._step_units(0.3)
		battle._resolve_hits()
		_expect(is_equal_approx(float(target.hp), 10000.0), "PvP slower shot causes no early damage")
		battle._step_units(float(shooter.windup) + 0.00001)
		battle._resolve_hits()
		_expect(is_equal_approx(float(target.hp), 9978.0), "PvP slower shot resolves its damage once at arrival")

func _test_minion_target_priority() -> void:
	for team: int in [0, 1]:
		for kind: String in ["melee", "ranged"]:
			var battle = _battle()
			battle.units.clear()
			var direction := Vector2.RIGHT if team == 0 else Vector2.LEFT
			var hero: Dictionary = battle.players[1 - team]
			hero.position = direction * 1.5
			battle.players[team].position = -direction * 20.0
			var source: Dictionary = battle._spawn(kind, team, Vector2.ZERO, 1000, 28, 0.32, 5.0 if kind == "ranged" else 0.9)
			var tower: Dictionary = battle._spawn("tower", 1 - team, direction * 2.5, 1200, 0, 1.2, 7.0)
			var nearest: Dictionary = battle._spawn("melee", 1 - team, direction * 3.5, 320, 0, 0.32, 0.9)
			var farther: Dictionary = battle._spawn("ranged", 1 - team, direction * 6.0, 220, 0, 0.32, 5.0)
			# These closer or higher-priority candidates must never be selected.
			battle._spawn("melee", team, direction * 0.8, 320, 0, 0.32, 0.9)
			battle._spawn("melee", 1 - team, direction * 0.9, 0, 0, 0.32, 0.9)
			battle._spawn("melee", 1 - team, direction * 9.0, 320, 0, 0.32, 0.9)
			var label: String = "team %d %s: " % [team, kind]
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(nearest.id), label + "nearest enemy minion wins over a closer hero and tower")
			nearest.hp = 0.0
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(farther.id), label + "remaining live enemy minion wins over buildings and heroes")
			farther.hp = 0.0
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(tower.id), label + "tower wins over a closer hero when no enemy minion is in range")
			# A surviving outer tower protects both an inner tower and the core.
			tower["tier"] = 1
			var outer: Dictionary = battle._spawn("tower", 1 - team, direction * 20.0, 1200, 0, 1.2, 7.0)
			outer["tier"] = 0
			var core: Dictionary = battle._spawn("core", 1 - team, direction * 1.8, 3500, 0, 1.55, 0)
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(hero.id), label + "protected buildings and out-of-range enemies do not prevent attacking the hero")
			outer.hp = 0.0
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(tower.id), label + "unprotected inner tower takes priority over the hero")
			tower.hp = 0.0
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(core.id), label + "unprotected core takes priority over the hero")
			core.hp = 0.0
			_expect(int(battle._select_target(source, 8.0, true).get("id", 0)) == int(hero.id), label + "hero is selected after nearby minions and buildings are gone")
			hero.hp = 0.0
			_expect(battle._select_target(source, 8.0, true).is_empty(), label + "dead, friendly, and out-of-range candidates leave no valid target")
	var battle = _battle()
	battle.units.clear()
	battle.players[0].position = Vector2.ZERO
	battle.players[1].position = Vector2(3, 0)
	battle._spawn("melee", 1, Vector2(1, 0), 320, 0, 0.32, 0.9)
	battle._spawn("tower", 1, Vector2(2, 0), 1200, 0, 1.2, 7.0)
	var tower: Dictionary = battle._spawn("tower", 0, Vector2.ZERO, 1200, 0, 1.2, 7.0)
	_expect(int(battle._select_target(battle.players[0], 8.0, true).get("id", 0)) == 2, "hero retains its existing hero-first targeting")
	_expect(int(battle._select_target(tower, 7.0, true).get("id", 0)) == 2, "tower retains its existing hero-first targeting")


func _test_minions_attack_tower_before_hero() -> void:
	for team: int in [0, 1]:
		for kind: String in ["melee", "ranged"]:
			var battle = _battle()
			var direction := Vector2.RIGHT if team == 0 else Vector2.LEFT
			var defender: Dictionary = battle.players[1 - team]
			defender.position = direction * 12.0
			defender.movement.position = defender.position
			battle.players[team].position = -direction * 26.0
			battle.players[team].movement.position = battle.players[team].position
			var tower: Dictionary = {}
			for unit: Dictionary in battle.units:
				unit.cooldown = 1000.0
				if unit.kind == "tower" and int(unit.team) == 1 - team and int(unit.tier) == 0:
					tower = unit
			var minion: Dictionary = battle._spawn(kind, team, direction * 6.0, 1000, 28, 0.32, 5.0 if kind == "ranged" else 0.9)
			var hero_hp: float = defender.hp
			var tower_hp: float = tower.hp
			_advance(battle, 4.0, _quiet_inputs())
			var label: String = "team %d %s: " % [team, kind]
			_expect(float(tower.hp) < tower_hp, label + "advancing minion actually damages the tower with an enemy hero behind it")
			_expect(is_equal_approx(float(defender.hp), hero_hp), label + "hero behind a live tower takes no minion damage")
			_expect(Vector2(minion.position).dot(direction) < Vector2(tower.position).dot(direction), label + "minion remains in front of the tower instead of circling past it")


func _test_skills_and_buffs() -> void:
	for skill_id: String in Catalog.SKILLS:
		var definition: Dictionary = Catalog.skill(skill_id)
		var loadout: Dictionary = Catalog.warrior_loadout()
		loadout[definition.slot] = skill_id
		var battle = _battle(loadout)
		battle.players[0].hp = 500.0
		battle.players[0].stats.crit = 0.0
		var hp: float = battle.players[1].hp
		var origin: Vector2 = battle.players[0].position
		_expect(battle.cast(1, str(definition.slot), Vector2.RIGHT), "accept skill " + skill_id)
		_advance(battle, 0.7, _quiet_inputs())
		if definition.slot == "damage":
			if skill_id == "plague":
				# Ground aim encodes distance as a fraction of range.
				battle = _battle(loadout)
				battle.cast(1, "damage", Vector2(0.25, 0))
				_advance(battle, 0.8, _quiet_inputs())
			_expect(float(battle.players[1].hp) < hp, "damage skill hits " + skill_id)
		elif definition.slot == "mobility":
			_expect(Vector2(battle.players[0].position).distance_to(origin) > 0.1, "mobility moves " + skill_id)
		else:
			if skill_id == "rage":
				_expect(float(battle.players[0].rage_left) > 0.0, "rage active")
			elif skill_id == "regeneration":
				_advance(battle, 1.0, _quiet_inputs())
				_expect(float(battle.players[0].hp) > 500.0, "regeneration heals")
			else:
				_expect(battle.players[0].buffs.active.has(skill_id), "buff active " + skill_id)
		_expect(float(battle.players[0].cooldowns[definition.slot]) > 0.0, "skill cooldown " + skill_id)
	var battle = _battle({"damage": "whirlwind", "buff": "shield", "mobility": "shadow_step"})
	_expect(battle.cast(1, "buff"), "shield accepted")
	var before: float = battle.players[0].hp
	battle._queue_hit(2, 1, 90.0)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(float(battle.players[0].hp) == before, "shield absorbs damage")
	var origin: Vector2 = battle.players[0].position
	battle.cast(1, "mobility", Vector2.UP)
	_expect(not battle.players[0].shadow_return.is_empty(), "return anchor stored")
	_expect(battle.cast(1, "mobility"), "return allowed while cooldown runs")
	_expect(Vector2(battle.players[0].position).distance_to(origin) < 0.1, "return restores origin")
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		battle = _battle({}, profession)
		_expect(str(battle.snapshot(2).profession_id) == profession, "profession preserved " + profession)


func _test_projectiles_after_death() -> void:
	var battle = _battle({"damage": "fireball", "buff": "rage", "mobility": "flash"})
	battle.players[0].position = Vector2(-4, 0)
	battle.players[1].position = Vector2(4, 0)
	battle.cast(1, "damage", Vector2.RIGHT)
	_advance(battle, 0.17, _quiet_inputs())
	_expect(battle.projectiles.size() == 1, "fireball launched")
	var hp: float = battle.players[1].hp
	battle._queue_hit(2, 1, 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(float(battle.players[0].hp) == 0.0 and not battle.projectiles.is_empty(), "death keeps launched projectile")
	_advance(battle, 0.7, _quiet_inputs())
	# Killing the caster awards XP and can raise max HP before the fireball lands.
	_expect(float(battle.players[1].hp) < float(battle.players[1].max_hp), "dead caster's projectile still hits enemy")


func _test_simultaneous_win() -> void:
	var battle = _battle()
	battle.players[0].kills = 2
	battle.players[1].kills = 2
	battle._queue_hit(1, 2, 100000)
	battle._queue_hit(2, 1, 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(int(battle.players[0].kills) == 3 and int(battle.players[1].kills) == 3, "both same-tick kills counted")
	_expect(battle.winner_id == -1 and battle.result == "draw", "simultaneous third kills draw")
	var time_before: float = battle.elapsed
	battle.step(1.0)
	_expect(battle.elapsed == time_before, "finished match stops advancing")


func _test_structures_and_forfeit() -> void:
	var battle = _battle()
	var core: Dictionary = battle._core(1)
	var before: float = core.hp
	battle._queue_hit(1, int(core.id), 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(float(core.hp) == before, "core protected by towers")
	var inner: Dictionary = {}
	var outer: Dictionary = {}
	for unit: Dictionary in battle.units:
		if unit.kind == "tower" and int(unit.team) == 1:
			if int(unit.tier) == 0:
				outer = unit
			else:
				inner = unit
	before = inner.hp
	battle._queue_hit(1, int(inner.id), 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(float(inner.hp) == before, "inner protected by outer")
	battle._queue_hit(1, int(outer.id), 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	battle._queue_hit(1, int(inner.id), 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	battle._queue_hit(1, int(core.id), 100000)
	battle.step(1.0 / 60.0, _quiet_inputs())
	_expect(battle.winner_id == 1 and battle.result == "core_destroyed", "sequential tower/core destruction wins")
	battle = _battle()
	battle.forfeit(1, "forfeit")
	_expect(battle.winner_id == 2 and battle.snapshot(2).result == "forfeit", "forfeit ends match for opponent")
	battle.forfeit(2)
	_expect(battle.winner_id == 2, "result is immutable")


func _test_sustained_simulation() -> void:
	var profiles: Array[Dictionary] = [
		{"profession_id": "mage", "loadout": {"damage": "plague", "buff": "regeneration", "mobility": "leap_strike"}},
		{"profession_id": "archer", "loadout": {"damage": "fireball", "buff": "rapid_strikes", "mobility": "shadow_step"}}]
	var battle = Battle.new(profiles)
	for frame: int in range(900):
		var inputs: Dictionary = {}
		for hero: Dictionary in battle.players:
			var opponent: Dictionary = battle.players[2 - int(hero.id)]
			var toward: Vector2 = Vector2(hero.position).direction_to(opponent.position)
			var axis: Vector2 = toward if Vector2(hero.position).distance_to(opponent.position) > 5.0 else Vector2.ZERO
			inputs[int(hero.id)] = {"move": axis, "attack": true, "aiming": false}
			if frame % 30 == 0:
				battle.cast(int(hero.id), "damage", toward * 0.5)
				battle.cast(int(hero.id), "buff")
			if frame % 180 == 0:
				battle.cast(int(hero.id), "mobility", toward)
		battle.step(1.0 / 60.0, inputs)
	_expect(battle.elapsed > 14.9 or not battle.result.is_empty(), "sustained combat advances despite skill and draft activity")
	_expect(_wire_safe(battle.snapshot(1)) and _wire_safe(battle.snapshot(2)), "snapshots contain no engine object references")
	for hero: Dictionary in battle.players:
		_expect(Vector2(hero.position).is_finite() and is_finite(float(hero.hp)), "sustained player state remains finite")
	var last_id: int = 0
	for event: Dictionary in battle.consume_events():
		if int(event.event_id) <= last_id:
			_expect(false, "events ordered and unique")
			return
		last_id = int(event.event_id)
	_expect(last_id > 0, "sustained battle emitted real events")


func _wire_safe(value: Variant) -> bool:
	if value is Object:
		return false
	if value is Dictionary:
		for item: Variant in value.values():
			if not _wire_safe(item):
				return false
	if value is Array:
		for item: Variant in value:
			if not _wire_safe(item):
				return false
	return true


func _test_live_lane_progression() -> void:
	var battle = Battle.new()
	var reached_middle: bool = false
	var minion_hit: bool = false
	for frame: int in range(2700):
		battle.step(1.0 / 60.0, _quiet_inputs())
		for unit: Dictionary in battle.units:
			if unit.kind in ["melee", "ranged"] and absf(float(unit.position.x)) < 6.0:
				reached_middle = true
		for event: Dictionary in battle.consume_events():
			if event.kind == "hit" and int(event.source_id) >= 10 and int(event.get("target_id", 0)) >= 10:
				minion_hit = true
	_expect(reached_middle, "minions navigate their own towers and reach the middle")
	_expect(minion_hit, "opposing waves exchange real damage without hero input")
	if not reached_middle:
		print("LANE POSITIONS ", battle.units.map(func(unit: Dictionary) -> String: return "%s:%s:%s" % [unit.id, unit.kind, unit.position]))


func _test_live_duel_completion() -> void:
	var profiles: Array[Dictionary] = [{"profession_id": "warrior", "loadout": Catalog.warrior_loadout()}, {"profession_id": "assassin", "loadout": Catalog.warrior_loadout()}]
	var battle = Battle.new(profiles)
	battle._rng.seed = 72
	var saw_death: bool = false
	var saw_damage: bool = false
	var saw_respawn: bool = false
	for frame: int in range(60 * 300):
		var inputs: Dictionary = {}
		for hero: Dictionary in battle.players:
			var opponent: Dictionary = battle.players[2 - int(hero.id)]
			# Approach along the outside of the friendly tower footprints, then duel.
			var goal: Vector2 = opponent.position
			if absf(float(hero.position.x)) > 8.0:
				goal = Vector2(float(hero.position.x), 2.8) if absf(float(hero.position.y) - 2.8) > 0.2 else Vector2(0, 2.8)
			var axis: Vector2 = Vector2(hero.position).direction_to(goal)
			if absf(float(hero.position.x)) <= 8.0 and Vector2(hero.position).distance_to(opponent.position) < 1.5:
				axis = Vector2.ZERO
			inputs[int(hero.id)] = {"move": axis, "attack": true, "aiming": false}
			if float(hero.hp) > 0.0 and Vector2(hero.position).distance_to(opponent.position) < 2.8:
				battle.cast(int(hero.id), "damage", Vector2(hero.position).direction_to(opponent.position))
				battle.cast(int(hero.id), "buff")
		battle.step(1.0 / 60.0, inputs)
		for event: Dictionary in battle.consume_events():
			if event.kind == "death" and int(event.get("target_id", 0)) in [1, 2]:
				saw_death = true
			if event.kind == "respawn":
				saw_respawn = true
			if event.kind == "hit" and int(event.source_id) in [1, 2] and int(event.get("target_id", 0)) in [1, 2]:
				saw_damage = true
		if not battle.result.is_empty():
			break
	_expect(saw_damage and saw_death, "real movement and attacks produce hero damage and death")
	_expect(saw_respawn, "real duel includes a respawn")
	_expect(not battle.result.is_empty(), "real duel reaches a terminal result within five simulated minutes")
	_expect(battle.winner_id in [-1, 1, 2], "real duel yields server winner or draw")
	if battle.result == "three_kills":
		_expect(int(battle.players[battle.winner_id - 1].kills) == 3, "real third kill ends the game")
	print("LIVE_DUEL: result=%s winner=%d elapsed=%.2f kills=%d:%d" % [battle.result, battle.winner_id, battle.elapsed, battle.players[0].kills, battle.players[1].kills])
