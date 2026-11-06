extends SceneTree

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Mods = preload("res://scripts/combat/battle_modifiers.gd")
var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	_test_scaling()
	_test_minion_floor_growth()
	_test_skills_and_cards()
	_test_equipped_skill_descriptions()
	_test_extension_contract()
	_test_boss_and_results()
	_test_boss_countdown()
	_test_boss_spawn_positions()
	_test_minion_target_distance()
	_test_death_pause_retry()
	_test_delayed_minion_xp()
	_test_tower_traffic()
	_test_full_session()
	print("Combat: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _xp_arena() -> PveBattle:
	var battle: PveBattle = Battle.new()
	battle.auto_attack_enabled = false
	for unit: Dictionary in battle.units:
		unit.cooldown = 1000.0
	return battle

func _kill_xp_minion(battle: PveBattle, summoned: bool = false) -> Dictionary:
	var unit: Dictionary = battle._spawn("melee", 1, Vector2(0, 2), 10.0, 0.0, 0.32, 0.9)
	unit.summoned = summoned
	battle._damage_unit(unit, 100000.0, true)
	return unit

func _test_delayed_minion_xp() -> void:
	var battle: PveBattle = _xp_arena()
	var victim: Dictionary = _kill_xp_minion(battle)
	check(battle.xp == 0 and battle.level == 1, "Lethal damage does not award minion XP before its fall")
	battle._damage_unit(victim, 100000.0, true)
	battle.step(0.8, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 0 and battle.draft_options.is_empty() and battle._target_state(victim.id).is_empty(), "Dead minion is removed immediately while XP waits for its animation")
	battle.step(0.1, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 5, "Minion XP settles after 0.9 seconds of battle time")
	battle.step(1.0, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 5, "Repeated damage and later ticks cannot duplicate a delayed reward")
	battle = _xp_arena()
	for index: int in range(4):
		_kill_xp_minion(battle)
	battle.step(0.89, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.level == 1 and battle.draft_options.is_empty(), "Multi-kill cannot interrupt falling minions with an early draft")
	battle.step(0.01, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.level == 2 and battle.xp == 0 and battle.draft_options.size() == 3, "Multi-kill XP and upgrade choices resolve after the fall")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle.step(0.5, battle.hero_position, Vector2.RIGHT, false, false)
	_kill_xp_minion(battle, true)
	battle.step(0.4, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 5, "Staggered deaths keep independent reward times")
	battle.step(0.5, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 7, "Summoned minions retain their two-XP reward")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle.award_xp(20)
	tick(battle, 1)
	var frozen: float = battle.elapsed
	battle.step(5.0, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.elapsed == frozen and battle.xp == 0, "Card pause freezes delayed XP along with battle time")
	battle.choose_card(str(battle.draft_options[0].id))
	battle.step(0.9, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 5, "Resuming settles pending XP once")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle._damage_hero(100000.0)
	battle.step(0.9, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.hero_hp == 0.0 and battle.xp == 5, "Hero death does not lose an earned pending reward")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle.restart()
	battle.auto_attack_enabled = false
	battle.step(1.0, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.xp == 0 and battle._pending_death_xp.is_empty(), "Restart discards rewards from the previous run")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle.elapsed = Battle.LIMIT - 0.1
	battle.step(0.1, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.result == "timeout" and battle.xp == 0 and battle._pending_death_xp.is_empty(), "Timeout cannot award pending XP or open an upgrade")
	battle = _xp_arena()
	_kill_xp_minion(battle)
	battle.boss_state = "defeated"
	battle.step(0.9, battle.hero_position, Vector2.RIGHT, false, false)
	check(battle.result == "victory" and battle.xp == 0 and battle._pending_death_xp.is_empty(), "Victory takes precedence over delayed rewards")

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func near(a: float, b: float) -> bool:
	return absf(a - b) <= maxf(0.00001, absf(b) * 0.00001)

func tick(battle: RefCounted, count: int, attack: bool = false) -> void:
	for index: int in range(count):
		battle.step(1.0 / 60.0, battle.hero_position, Vector2.RIGHT, false, attack)
		battle.take_motion_request()

func kind(battle: RefCounted, name: String, team: int = -1) -> Dictionary:
	for unit: Dictionary in battle.units:
		if unit.kind == name and (team < 0 or int(unit.team) == team):
			return unit
	return {}

func _test_scaling() -> void:
	var first = Battle.new(1)
	var tenth = Battle.new(10)
	check(near(Battle.floor_multiplier(1), 1.0), "First floor must use base stats")
	check(near(Battle.floor_multiplier(2), 1.17), "Second floor must use x1.17")
	check(near(Battle.floor_multiplier(10), pow(1.17, 9)), "Floor growth must be exponential")
	check(near(float(kind(tenth, "melee", 1).max_hp) / float(kind(first, "melee", 1).max_hp), pow(1.17, 9)), "Enemy minion health scales exactly once")
	check(near(float(kind(tenth, "ranged", 1).attack) / float(kind(first, "ranged", 1).attack), pow(1.17, 9)), "Enemy minion attack scales exactly once")
	check(near(float(kind(tenth, "melee", 0).max_hp) / float(kind(first, "melee", 0).max_hp), pow(1.17, 9)), "Friendly minion health scales exactly once")
	check(near(tenth.hero_hp, first.hero_hp), "Hero does not scale with floor")
	check(near(float(kind(tenth, "tower").max_hp) / float(kind(first, "tower").max_hp), pow(1.12, 9)), "Tower growth remains independently configured")
	var template: Dictionary = Catalog.skill("whirlwind")
	template.cooldown = 99.0
	check(near(Catalog.skill("whirlwind").cooldown, 6.0), "Runtime copies cannot mutate skill templates")

func _test_minion_floor_growth() -> void:
	var battle: PveBattle = Battle.new()
	# Reuse one battle across floors, including downward restart, to catch compounding.
	for floor_value: int in [1, 2, 5, 10, 10, 1]:
		battle.restart(floor_value)
		var multiplier: float = pow(1.17, floor_value - 1)
		for first_wave: bool in [true, false]:
			if not first_wave:
				battle.units.assign(battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind in ["tower", "core"]))
				battle._spawn_wave(false)
			for team: int in [0, 1]:
				var minions: Array[Dictionary] = []
				for unit: Dictionary in battle.units:
					if int(unit.team) == team and unit.kind in ["melee", "ranged"]:
						minions.append(unit)
				check(minions.size() == 4, "Floor %d team %d wave retains four minions" % [floor_value, team])
				for unit: Dictionary in minions:
					var ranged: bool = unit.kind == "ranged"
					var expected_hp: float = (110.0 if ranged else 180.0) * multiplier
					var expected_attack: float = (22.0 if ranged else 28.0) * multiplier
					check(near(unit.hp, expected_hp) and near(unit.max_hp, expected_hp) and near(unit.attack, expected_attack), "Floor %d team %d %s %s wave has matching health and attack growth" % [floor_value, team, unit.kind, "first" if first_wave else "later"])
			check(near(float(kind(battle, "core").max_hp), 3500.0), "Minion growth does not alter core health")
			check(near(battle.max_hp, 1100.0) and near(battle.stats.attack, 90.0), "Floor growth remains separate from hero progression")

func _test_skills_and_cards() -> void:
	var battle = Battle.new()
	var enemy: Dictionary = kind(battle, "melee", 1)
	enemy.position = battle.hero_position + Vector2(1, 0)
	var original_hp: float = enemy.hp
	check(battle.cast("damage", Vector2.RIGHT), "Damage skill accepted")
	check(not battle.cast("damage", Vector2.RIGHT), "Cooldown prevents duplicate cast")
	tick(battle, 10)
	check(float(enemy.hp) < original_hp, "Registered area effect causes real damage")
	check(float(battle.cooldowns.damage) > 5.7, "Cooldown starts on accepted cast")
	var tower: Dictionary = kind(battle, "tower")
	battle.hero_position = Vector2(7.7, 0)
	var preview: Vector2 = battle.preview_position(Vector2.RIGHT)
	check(preview.x < 8.41, "Dash preview stops before tower collision")
	check(battle.cast("mobility", Vector2.RIGHT), "Legal shortened dash accepted")
	check(battle.hero_position.is_equal_approx(preview), "Dash destination matches preview")
	check(float(tower.hp) == float(tower.max_hp), "Ordinary skills cannot damage buildings")
	var inner: Dictionary = battle.units[2]
	battle._damage_unit(inner, 10000.0, true)
	check(float(inner.hp) == float(inner.max_hp), "Inner tower protected while outer survives")
	var mods = Mods.new()
	mods.counts = {"damage_haste": 2, "area": 2, "attack": 2}
	mods.rebuild(Catalog.cards())
	check(near(mods.cooldown("damage", 6.0), 2.94), "Cooldown modifiers multiply to 2.94 seconds")
	check(near(mods.bonus("damage_radius"), 1.0), "Range cards add to twice base radius")
	check(near(mods.hero_stats(1).attack, 117.0), "Attack cards add in their own modifier group")
	mods.rebuild(Catalog.cards())
	check(near(mods.hero_stats(1).attack, 117.0), "Rebuild cannot repeatedly compound stats")
	battle = Battle.new()
	battle.award_xp(50)
	check(battle.level == 3, "Large XP reward levels sequentially")
	tick(battle, 1)
	check(battle.draft_options.size() == 3, "Upgrade gives three choices")
	var candidates: Array = battle.draft_options.map(func(card: Dictionary) -> String: return card.id)
	check(candidates[0] != candidates[1] and candidates[1] != candidates[2] and candidates[0] != candidates[2], "Draft cards are distinct")
	check(not candidates.has("shield") and not candidates.has("burn"), "Removed shield and burn cards never enter the draft")
	var frozen_time: float = battle.elapsed
	var frozen_cooldown: float = battle.cooldowns.damage
	tick(battle, 120)
	check(near(battle.elapsed, frozen_time) and near(battle.cooldowns.damage, frozen_cooldown), "Card draft freezes all battle time")
	check(battle.choose_card(candidates[0]), "Legal card chosen once")
	check(not battle.choose_card(candidates[0]), "Duplicate choice cannot affect the queued next draft")
	tick(battle, 1)
	check(battle.draft_options.size() == 3, "Multiple upgrades queue separate drafts")

func _test_boss_countdown() -> void:
	var battle: PveBattle = Battle.new()
	check(near(battle.snapshot().boss_spawn_remaining, 61.0), "Boss countdown includes the sixty-second wait and one-second landing warning")
	battle.elapsed = 59.75
	check(near(battle.snapshot().boss_spawn_remaining, 1.25), "Boss countdown follows battle time before the warning")
	battle.elapsed = 60.0
	battle._step_boss_spawn(0.01)
	check(battle.boss_state == "warning" and near(battle.snapshot().boss_spawn_remaining, 1.0), "Scheduled Boss warning retains its actual remaining time")
	battle._step_boss_spawn(0.4)
	check(near(battle.snapshot().boss_spawn_remaining, 0.6), "Landing warning exposes fractional countdown time")
	battle._step_boss_spawn(0.61)
	check(battle.boss_state == "active" and near(battle.snapshot().boss_spawn_remaining, 0.0), "Spawned Boss clears the appearance countdown")
	battle.restart()
	for unit: Dictionary in battle.units:
		if unit.kind == "tower":
			unit.hp = 0.0
	battle.elapsed = 12.0
	battle._step_boss_spawn(0.01)
	check(near(battle.snapshot().boss_spawn_remaining, 1.0), "Breaking both towers replaces the normal countdown with the early landing warning")

func _test_boss_and_results() -> void:
	var battle = Battle.new(5)
	battle.elapsed = 59.99
	tick(battle, 1)
	check(battle.boss_state == "warning" and kind(battle, "boss").is_empty(), "60 seconds starts one-second Boss warning")
	for unit: Dictionary in battle.units:
		if unit.kind == "tower":
			unit.hp = 0.0
	tick(battle, 61)
	var bosses: int = 0
	for unit: Dictionary in battle.units:
		if unit.kind == "boss":
			bosses += 1
	check(bosses == 1, "Time and tower triggers cannot create duplicate Bosses")
	check(near(float(kind(battle, "boss").max_hp), 8000.0 * pow(1.17, 4)), "Boss health scales once")
	check(near(float(kind(battle, "boss").attack), 120.0 * pow(1.17, 4)), "Boss attack scales once")
	battle._damage_unit(kind(battle, "boss"), 1e9, true)
	battle._damage_unit(kind(battle, "core"), 1e9, false)
	tick(battle, 1)
	check(battle.result == "core_destroyed", "Core and Boss deaths on same tick must lose")
	battle = Battle.new()
	battle.elapsed = 299.99
	var hp: float = battle.hero_hp
	tick(battle, 1, true)
	check(battle.result == "timeout" and near(battle.elapsed, 300.0) and near(battle.hero_hp, hp), "Deadline rejects new combat events")
	battle = Battle.new()
	for unit: Dictionary in battle.units:
		if unit.kind == "tower":
			unit.hp = 0.0
	tick(battle, 62)
	check(battle.boss_state == "active" and battle.elapsed < 2.0, "Destroying both towers summons Boss early")

func _test_boss_spawn_positions() -> void:
	var battle = Battle.new()
	for unit: Dictionary in battle.units:
		if unit.kind == "tower":
			unit.hp = 0.0
	battle._step_boss_spawn(0.0)
	var landing: Vector2 = battle.warnings.back().position
	check(landing.is_equal_approx(Vector2(25, 0)), "Breaking both towers warns behind the inner tower")
	battle.hero_position = Vector2(-20, 2)
	battle._step_boss_spawn(1.0)
	check(kind(battle, "boss").position.is_equal_approx(landing), "Boss spawns at the warning even if the hero moves")
	check(battle.events.back().position.is_equal_approx(landing), "Spawn VFX matches the actual landing")
	battle.restart()
	check(battle._boss_spawn_position == Vector2.ZERO, "Retry clears the previous landing")
	battle.hero_position = Vector2(-2, 1)
	battle.elapsed = 60.0
	battle._step_boss_spawn(0.0)
	check(battle.warnings.back().position.is_equal_approx(Vector2(3, 1)), "Timed Boss warns five meters ahead of the current hero")
	# Reaching 60 seconds during a warning must not move or duplicate it.
	battle.hero_position = Vector2(20, 0)
	for unit: Dictionary in battle.units:
		if unit.kind == "tower":
			unit.hp = 0.0
	battle._step_boss_spawn(1.0)
	check(kind(battle, "boss").position.is_equal_approx(Vector2(3, 1)), "Breaking towers during warning preserves the announced landing")
	for position: Vector2 in [Vector2(5, 0), Vector2(15, 0), battle.walk_bounds.end - Vector2(1.0, 0.6)]:
		battle.restart()
		battle.hero_position = position
		battle.elapsed = 60.0
		battle._step_boss_spawn(0.0)
		landing = battle.warnings.back().position
		check(battle._clamp_point(landing, Battle.BOSS_RADIUS).is_equal_approx(landing), "Boss landing respects map bounds")
		check(landing.distance_to(position) >= 1.8, "Boss warning does not overlap the hero")
		for unit: Dictionary in battle.units:
			if unit.kind in ["tower", "core"]:
				check(landing.distance_to(unit.position) >= float(unit.radius) + Battle.BOSS_RADIUS, "Boss landing clears living buildings")
	battle.restart()
	battle.hero_hp = 0.0
	battle.elapsed = 60.0
	var front: Dictionary = kind(battle, "melee", 0)
	front.position = Vector2(0, 1)
	battle._step_boss_spawn(0.0)
	check(battle.warnings.back().position.is_equal_approx(Vector2(5, 1)), "While dead, timed Boss uses the friendly wave front")

func _test_minion_target_distance() -> void:
	for unit_kind: String in ["melee", "ranged"]:
		var battle = Battle.new()
		var minion: Dictionary = kind(battle, unit_kind, 0)
		var enemy: Dictionary = kind(battle, "melee", 1)
		var tower: Dictionary = kind(battle, "tower", 1)
		var inner: Dictionary = battle.units[2]
		# Preserve the real actors but remove unrelated targets from this scenario.
		for unit: Dictionary in battle.units:
			if unit.kind in ["melee", "ranged"] and unit.id != minion.id and unit.id != enemy.id:
				unit.hp = 0.0
		minion.position = Vector2(8, 0)
		enemy.position = Vector2(14, 0)
		check(battle._unit_target(minion).id == tower.id, unit_kind + " targets nearby tower instead of distant enemy minion")
		var hp: float = tower.hp
		battle._step_units(0.01)
		battle._step_units(float(minion.windup) + 0.01)
		check(float(tower.hp) < hp, unit_kind + " actually damages the closer tower")
		enemy.position = Vector2(8, 1)
		check(battle._unit_target(minion).id == enemy.id, unit_kind + " switches to a nearer enemy minion")
		minion.position = Vector2(19, 0)
		enemy.position = Vector2(30, 0)
		check(battle._unit_target(minion).id == tower.id, unit_kind + " ignores protected inner tower")
		tower.hp = 0.0
		check(battle._unit_target(minion).id == inner.id, unit_kind + " attacks the inner tower once unlocked")
		inner.invulnerable = true
		check(battle._unit_target(minion).id == enemy.id, unit_kind + " ignores invulnerable targets")
		var core: Dictionary = kind(battle, "core", 0)
		enemy.position = Vector2(-28, 0)
		minion.position = Vector2(-20, 0)
		battle.hero_position = Vector2(-15, 0)
		check(battle._unit_target(enemy).id == core.id, "Enemy minion attacks nearby core rather than chasing distant mobile units")
		battle.hero_position = Vector2(-28, 0.5)
		check(battle._unit_target(enemy).id == 0, "Enemy minion chooses hero when hero is nearest")
		# The change is limited to minions; towers keep protecting the hero's wave.
		tower.hp = tower.max_hp
		minion.position = Vector2(7, 0)
		battle.hero_position = Vector2(9, 0)
		check(battle._unit_target(tower).id == minion.id, "Tower still prioritizes in-range minions over a nearer hero")

func _test_equipped_skill_descriptions() -> void:
	var battle = Battle.new()
	var templates: Array[Dictionary] = Catalog.cards()
	battle.card_definitions.clear()
	for card: Dictionary in templates:
		if card.id in ["damage_haste", "mobility_haste", "buff_haste"]:
			battle.card_definitions.append(card.duplicate(true))
	battle.award_xp(20)
	tick(battle, 1)
	var expected: Dictionary = {"damage_haste": "旋风斩冷却缩短 30%", "mobility_haste": "飞踢冷却缩短 30%", "buff_haste": "狂暴冷却缩短 25%"}
	check(battle.draft_options.size() == 3, "All three slot-specific cards can be offered")
	for card: Dictionary in battle.draft_options:
		check(str(card.description).replace(" ", "") == str(expected[card.id]).replace(" ", ""), "Live draft resolves the equipped skill name for " + str(card.id))
	var second = Battle.new()
	second.card_definitions = battle.card_definitions.duplicate(true)
	second.skill_definitions.damage.name = "火球术"
	second.skill_definitions.mobility.name = "闪现"
	second.skill_definitions.buff.name = "护盾"
	second.award_xp(20)
	tick(second, 1)
	expected = {"damage_haste": "火球术冷却缩短 30%", "mobility_haste": "闪现冷却缩短 30%", "buff_haste": "护盾冷却缩短 25%"}
	for card: Dictionary in second.draft_options:
		check(str(card.description).replace(" ", "") == str(expected[card.id]).replace(" ", ""), "Replacement skill definitions update draft text for " + str(card.id))
	check(Catalog.cards() == templates and battle.card_definitions[0].description == templates[0].description, "Formatting never mutates templates or other battle catalogs")
	check(Catalog.format_description("伤害槽技能伤害增加 30%", second.skill_definitions) == "火球术伤害增加 30%", "Slot alias resolves in skill-damage cards too")
	check(Catalog.format_description("伤害技能范围增加 50%", second.skill_definitions) == "火球术范围增加 50%", "Area card resolves its actual damage skill")
	check(Catalog.format_description("位移技能冷却缩短 30%", {}) == "位移技能冷却缩短 30%", "Missing skill context keeps a readable generic description")
	check(Catalog.format_description("攻击力增加 15%", second.skill_definitions) == "攻击力增加 15%", "Generic stat cards are unchanged")
	second.skill_definitions.damage.name = "位移技能斩"
	check(Catalog.format_description("伤害技能范围增加 50%", second.skill_definitions) == "位移技能斩范围增加 50%", "Resolved skill names are not recursively rewritten")

func _test_extension_contract() -> void:
	var battle = Battle.new()
	# An unrelated effect and skill can be plugged in without changing simulation/UI dispatch.
	battle.effects.register("test_healing", func(world: RefCounted, _context: Dictionary, effect: Dictionary) -> void:
		world.hero_hp = minf(world.max_hp, world.hero_hp + float(effect.amount))
	)
	battle.skill_definitions.buff = {"id":"test_mend", "name":"回复", "slot":"buff", "cooldown":3.0, "windup":0.0, "radius":0.0, "range":0.0, "tags":["healing"], "effects":[{"type":"test_healing", "amount":200.0}]}
	battle.hero_hp = 100.0
	check(battle.cast("buff"), "New registered effect dispatches through ordinary slot casting")
	check(near(battle.hero_hp, 300.0) and near(battle.cooldowns.buff, 3.0), "New skill owns effect data while runtime owns cooldown")
	check(battle.snapshot().skill_info.buff.name == "回复", "UI snapshot describes replacement skill generically")
	var crit_card: Dictionary = {}
	for card: Dictionary in battle.card_definitions:
		if card.id == "crit":
			card.amount = 1.0
			crit_card = card
	battle.modifiers.counts = {"crit": 1}
	battle.modifiers.rebuild(battle.card_definitions)
	battle._rebuild_stats()
	check(not battle._card_has_benefit(crit_card), "Cards with zero benefit at a stat cap are filtered even below count limit")
	battle.hero_position = Vector2(10, 0)
	battle._separate_units()
	check(battle.hero_position.distance_to(Vector2(10, 0)) >= 1.6, "Crowd correction cannot leave hero inside a tower")

func _test_death_pause_retry() -> void:
	var battle = Battle.new()
	battle.cast("buff", Vector2.RIGHT)
	battle._damage_hero(1e9)
	battle.award_xp(20)
	check(battle.hero_hp == 0.0 and battle.deaths == 1 and battle.respawn_left == 5.0, "Death starts five-second respawn")
	check(battle.level == 2 and battle.draft_options.is_empty(), "Dead hero gets growth without blocking respawn")
	tick(battle, 301)
	check(battle.hero_hp == battle.max_hp and battle.level == 2, "Respawn restores full health and retains growth")
	check(float(battle.cooldowns.buff) > 6.9 and float(battle.cooldowns.buff) < 7.1, "Cooldown advances during death and is not reset")
	check(battle.draft_options.size() == 3, "Queued draft opens only after respawn")
	battle.restart(2)
	check(battle.level == 1 and battle.modifiers.counts.is_empty() and battle.deaths == 0 and battle.result.is_empty(), "Retry resets local growth and result")
	check(battle.cooldowns.damage == 0.0 and battle.cooldowns.buff == 0.0 and battle.cooldowns.mobility == 0.0, "Fresh floor starts with ready skills")

func _test_tower_traffic() -> void:
	var battle = Battle.new()
	battle.hero_hp = 0.0
	var red_minions: Array[Dictionary] = []
	for unit: Dictionary in battle.units:
		unit.attack = 0.0
		unit.cooldown = 10000.0
		if int(unit.team) == 1 and unit.kind in ["melee", "ranged"]:
			red_minions.append(unit)
	for frame: int in range(180):
		battle._step_units(1.0 / 60.0)
		battle._separate_units()
	for unit: Dictionary in red_minions:
		check(float(unit.position.x) < 8.0, "Red minion passes its own outer tower with the wave")
		check(unit.position.distance_to(Vector2(10, 0)) >= 1.2 + float(unit.radius), "Red minion stays outside the tower")

func _test_full_session() -> void:
	var battle = Battle.new()
	# Exercise a full timed session, choosing queued cards and casting around targets.
	for index: int in range(18100):
		if not battle.result.is_empty():
			break
		if not battle.draft_options.is_empty():
			battle.choose_card(battle.draft_options[0].id)
		battle.step(1.0 / 60.0, battle.hero_position, Vector2.RIGHT, false, true)
		battle.take_motion_request()
		if index % 60 == 0:
			battle.cast("damage", Vector2.RIGHT)
			battle.cast("buff", Vector2.RIGHT)
		battle.consume_events()
	check(not battle.result.is_empty(), "Complete session reaches a terminal result")
	check(battle.hero_position.is_finite(), "Crowds and collisions retain finite coordinates")
	check(battle._mobile_count(0) <= 30 and battle._mobile_count(1) <= 30, "Waves and summons respect shared team caps")
	var saved_result: String = battle.result
	var saved_time: float = battle.elapsed
	tick(battle, 120)
	check(battle.result == saved_result and battle.elapsed == saved_time, "Result seals simulation against new events")
