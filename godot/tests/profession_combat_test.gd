extends SceneTree

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Professions = preload("res://scripts/combat/profession_catalog.gd")
const Modifiers = preload("res://scripts/combat/battle_modifiers.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")

# Keep real input-independent hero/state/damage logic; isolate it from enemy movement.
class Arena extends Battle:
	func _step_units(_delta: float) -> void:
		pass
	func _spawn_wave(_first: bool) -> void:
		pass
	func _separate_units() -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_catalog_and_stats()
	_test_armor_only_damage()
	_test_basic_range_and_warrior()
	_test_shadow()
	_test_resonance()
	_test_piercing()
	_test_lifecycle_and_moving_cast()
	print("Profession combat: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func near(actual: float, expected: float) -> bool:
	return absf(actual - expected) < maxf(0.00001, absf(expected) * 0.00001)

func arena(id: String) -> Arena:
	var battle := Arena.new(1, id)
	battle.auto_attack_enabled = false # Isolate explicit skill/passive damage from idle auto-attacks.
	battle.stats.crit = 0.0
	return battle

func target(battle: Arena, offset: Vector2 = Vector2(1.2, 0), armor: float = 0.0) -> Dictionary:
	var enemy: Dictionary = battle._spawn("melee", 1, battle.hero_position + offset, 100000.0, 0.0, 0.32, 0.0)
	enemy["armor"] = armor
	return enemy

func tick(battle: Arena, delta: float, moving: bool = false) -> void:
	battle.step(delta, battle.hero_position, Vector2.RIGHT, moving, false)
	battle.take_motion_request()

func basic(battle: Arena, enemy: Dictionary, miss: bool = false) -> float:
	# Exercise the real target selection and windup resolution, with a fresh interval.
	battle._basic_left = 0.0
	var before: float = float(enemy.hp)
	var origin: Vector2 = enemy.position
	# Keep the requested target closest, but preserve positions after the attack.
	var positions: Dictionary = {}
	for unit: Dictionary in battle.units:
		if unit.kind not in ["core", "tower"] and int(unit.id) != int(enemy.id):
			positions[int(unit.id)] = unit.position
			unit.position = Vector2(30, 4)
	battle.step(0.001, battle.hero_position, Vector2.RIGHT, false, true)
	if miss:
		enemy.position = Vector2(30, 4)
	tick(battle, 0.31)
	enemy.position = origin
	for unit: Dictionary in battle.units:
		if positions.has(int(unit.id)):
			unit.position = positions[int(unit.id)]
	return before - float(enemy.hp)

func _test_catalog_and_stats() -> void:
	check(Professions.ids() == ["warrior", "assassin", "mage", "archer"], "Exactly four implemented professions are selectable")
	check(not Professions.supports("tank") and not Professions.supports("unknown"), "Tank and unknown IDs stay unavailable")
	var copy: Dictionary = Professions.definition("mage")
	copy.base.attack = 1.0
	copy.growth.attack = 1.0
	check(Professions.definition("mage").base.attack == 95.0 and Professions.definition("mage").growth.attack == 8.0, "Catalog callers cannot mutate shared base/growth")
	var expected: Dictionary = {
		"warrior": [1100.0, 90.0, 80.0, 1.0, 4.0, 1.8, 1280.0, 104.0, 90.0, 1.02],
		"assassin": [800.0, 105.0, 50.0, 1.15, 4.4, 1.8, 910.0, 123.0, 56.0, 1.1845],
		"mage": [850.0, 95.0, 50.0, 0.9, 4.0, 6.0, 970.0, 111.0, 56.0, 0.909],
		"archer": [900.0, 85.0, 60.0, 1.25, 4.1, 6.5, 1030.0, 97.0, 66.0, 1.3],
	}
	var keys: Array[String] = ["max_hp", "attack", "armor", "attack_speed", "move_speed", "basic_range"]
	for id: String in expected:
		var mods := Modifiers.new()
		var first: Dictionary = mods.hero_stats(1, id)
		var third: Dictionary = mods.hero_stats(3, id)
		for index: int in range(keys.size()):
			check(near(first[keys[index]], expected[id][index]), "%s base %s matches design" % [id, keys[index]])
		check(not first.has("resistance") and not third.has("resistance"), id + " has no resistance stat")
		for index: int in range(4):
			check(near(third[keys[index]], expected[id][index + 6]), "%s level-three %s matches design" % [id, keys[index]])
		mods.counts = {"attack": 2, "health": 1, "armor": 1, "attack_speed": 1, "move_speed": 1}
		mods.rebuild(Catalog.cards())
		var boosted: Dictionary = mods.hero_stats(3, id)
		check(near(boosted.attack, third.attack * 1.3) and near(boosted.max_hp, third.max_hp * 1.2), id + " attack/health cards scale its own grown base")
		check(near(boosted.armor, third.armor + 30.0), id + " armor card adds after growth")
		check(near(boosted.attack_speed, third.attack_speed + first.attack_speed * 0.2), id + " attack-speed cards and growth share the additive bonus group")
		check(near(boosted.move_speed, first.move_speed * 1.2) and near(boosted.move_speed_multiplier, 1.2), id + " final movement includes the profession and card")
		var battle: Arena = arena(id)
		battle.hero_hp -= 200.0
		battle.award_xp(50)
		check(near(battle.hero_hp, third.max_hp - 200.0) and battle.level == 3, id + " level growth only fills the gained maximum")
		check(battle.snapshot().profession_id == id and near(battle.snapshot().basic_range, first.basic_range), id + " snapshot exposes profession and attack reach")
	check(near(Modifiers.new().hero_stats(1).attack, 90.0), "Existing default modifier API remains warrior")
	check(Battle.new(1, "tank").profession_id == "warrior", "Unavailable profession safely resolves to warrior")
	var mage: Arena = arena("mage")
	mage.hero_hp = 500.0
	for card: Dictionary in Catalog.cards():
		if card.id == "health":
			mage.draft_options.assign([card])
	check(mage.choose_card("health") and near(mage.max_hp, 1020.0) and near(mage.hero_hp, 670.0), "Actual card selection fills only the mage's added maximum")
	mage.modifiers.counts["attack"] = 1
	mage.modifiers.rebuild(Catalog.cards())
	mage._rebuild_stats()
	mage.cast("buff")
	check(near(mage._attack_value(), 137.75), "Rage and attack cards add against the mage's own base attack")

func _test_armor_only_damage() -> void:
	var battle: Arena = arena("warrior")
	check(not Catalog.cards().any(func(card: Dictionary) -> bool: return card.id == "resistance"), "Resistance card is absent from the draft catalog")
	var before: float = battle.hero_hp
	battle._damage_hero(100.0)
	check(near(before - battle.hero_hp, 100.0 * 100.0 / 180.0), "Incoming hero damage uses armor only")
	var enemy: Dictionary = target(battle, Vector2(1.2, 0), 20.0)
	enemy["resistance"] = 100.0
	check(near(battle._damage_unit(enemy, 100.0, false), 100.0 * 100.0 / 120.0), "Unit damage ignores legacy resistance data")

func _test_basic_range_and_warrior() -> void:
	for id: String in Professions.ids():
		var battle: Arena = arena(id)
		var enemy: Dictionary = target(battle, Vector2(5.0, 0))
		var damage: float = basic(battle, enemy)
		check((damage > 0.0) == (id in ["mage", "archer"]), id + " uses its actual melee/ranged targeting distance")
		if id in ["mage", "archer"]:
			var starts: Array = battle.events.filter(func(event: Dictionary) -> bool: return event.kind == "attack_start")
			check(starts.size() == 1 and starts[0].visual == "projectile" and starts[0].profession_id == id, id + " emits one profession-tagged projectile start")
			enemy.position = battle.hero_position + Vector2(float(battle.stats.basic_range) + 0.33, 0)
			check(near(basic(battle, enemy), 0.0), id + " cannot hit beyond target collision radius plus reach")
		battle = arena(id)
		enemy = target(battle)
		battle.hero_hp = battle.max_hp * 0.5
		basic(battle, enemy)
		var expected: float = battle.max_hp * (0.51 if id == "warrior" else 0.5)
		check(near(battle.hero_hp, expected), id + " only warrior retains lifesteal")
	var warrior: Arena = arena("warrior")
	var shielded: Dictionary = target(warrior)
	shielded["shield"] = 1000.0
	warrior.hero_hp = 500.0
	basic(warrior, shielded)
	check(near(warrior.hero_hp, 500.0), "Warrior shield-only hit does not heal")
	shielded.shield = 0.0
	shielded.invulnerable = true
	basic(warrior, shielded)
	check(near(warrior.hero_hp, 500.0), "Warrior invulnerable hit does not heal")

func _test_shadow() -> void:
	var battle: Arena = arena("assassin")
	var enemy: Dictionary = target(battle)
	tick(battle, 2.99)
	check(not battle.passives.shadow_ready, "Shadow needs a full three seconds")
	battle._damage_hero(10.0, int(enemy.id))
	tick(battle, 0.02)
	check(not battle.passives.shadow_ready, "Receiving enemy damage resets the quiet interval")
	tick(battle, 2.98)
	check(battle.passives.shadow_ready, "Three quiet seconds grant the guaranteed critical")
	check(battle.cast("damage"), "Assassin can use the shared damage skill")
	tick(battle, 0.16, true)
	check(battle.passives.shadow_ready and near(battle.passives.quiet_time, 0.0), "Skill damage resets quiet time but does not consume the charged basic")
	check(near(basic(battle, enemy, true), 0.0) and battle.passives.shadow_ready, "A missed basic does not consume Shadow")
	check(near(basic(battle, enemy), 157.5) and not battle.passives.shadow_ready, "Effective basic uses the generic 150% crit multiplier and consumes once")
	check(near(basic(battle, enemy), 105.0), "Next immediate basic is ordinary damage")
	tick(battle, 2.8)
	battle._damage_unit(enemy, 1.0, true, Battle.HERO_ID, {"direct": false})
	tick(battle, 0.3)
	check(not battle.passives.shadow_ready, "Outgoing damage over time also resets the quiet interval")
	tick(battle, 2.7)
	battle.stats.crit_damage = 2.1
	check(near(basic(battle, enemy), 220.5), "Shadow uses modified critical damage instead of a hardcoded multiplier")
	battle.passives.reset()
	tick(battle, 2.0)
	battle.protection_left = 1.0
	battle._damage_hero(100.0, int(enemy.id))
	check(near(battle.passives.quiet_time, 2.0), "Protected zero-damage hits do not reset Shadow's quiet timer")
	battle.protection_left = 0.0
	tick(battle, 3.0)
	var tower: Dictionary = battle.units[1]
	battle.hero_position = Vector2(7.5, 0)
	var before: float = float(tower.hp)
	basic(battle, tower)
	check(near(before - float(tower.hp), 105.0 / 1.3) and battle.passives.shadow_ready, "Buildings cannot crit or consume a charged life-target passive")
	# A paused draft must not advance charge time.
	battle.passives.reset()
	battle.draft_options.assign([{"id": "paused"}])
	tick(battle, 4.0)
	check(not battle.passives.shadow_ready and near(battle.passives.quiet_time, 0.0), "Draft pause freezes Shadow time")

func _test_resonance() -> void:
	var battle: Arena = arena("mage")
	var enemy: Dictionary = target(battle)
	var second: Dictionary = target(battle, Vector2(1.1, 1.0))
	for index: int in range(7):
		var amount: float = battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, {"direct": true})
		check(near(amount, 100.0 + mini(index, 5) * 5.0), "Resonance applies old stacks before increment, hit %d" % index)
	check(near(battle._damage_unit(second, 100.0, true, Battle.HERO_ID), 100.0), "A new target starts at zero resonance")
	check(near(battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID), 125.0), "Switching targets preserves the original target stacks")
	var remaining: float = float(battle.passives.resonance[int(enemy.id)].remaining)
	var dot: float = battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, {"direct": false})
	check(near(dot, 125.0) and int(battle.passives.resonance[int(enemy.id)].stacks) == 5 and near(battle.passives.resonance[int(enemy.id)].remaining, remaining), "DoT receives existing bonus but neither stacks nor refreshes it")
	tick(battle, 3.0)
	check(battle.passives.resonance.is_empty(), "Three seconds without a direct hit clears each target")
	check(near(battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID), 100.0), "The first hit after expiry has no old bonus")
	# A skill with two registered damage effects must only add one layer per target.
	battle.passives.reset()
	battle.skill_definitions.damage.effects.append({"type": "area_damage", "coefficient": 1.5})
	var before: float = float(enemy.hp)
	var second_before: float = float(second.hp)
	battle.cast("damage")
	tick(battle, 0.16, true)
	check(near(before - float(enemy.hp), 285.0) and near(second_before - float(second.hp), 285.0), "All segments and AoE targets use their pre-cast layer count")
	check(int(battle.passives.resonance[int(enemy.id)].stacks) == 1 and int(battle.passives.resonance[int(second.id)].stacks) == 1, "One cast adds at most one layer independently per target")
	# Delayed segments retain their cast identity even across an intervening cast / expiry.
	var context: Dictionary = {"direct": true}
	battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, context)
	battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, {"direct": true})
	var layers: int = int(battle.passives.resonance[int(enemy.id)].stacks)
	check(near(battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, context), 105.0) and int(battle.passives.resonance[int(enemy.id)].stacks) == layers, "Interleaved segments cannot re-stack the same cast")
	tick(battle, 3.0)
	battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, context)
	check(not battle.passives.resonance.has(int(enemy.id)), "A delayed segment cannot stack again after the same cast's layer expires")
	enemy["shield"] = 500.0
	var life: float = float(enemy.hp)
	battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID, {"direct": true})
	check(near(enemy.hp, life) and near(enemy.shield, 400.0) and int(battle.passives.resonance[int(enemy.id)].stacks) == 1, "Effective shield absorption counts as a direct resonance hit")
	var tower: Dictionary = battle.units[1]
	battle._damage_unit(tower, 100.0, true, Battle.HERO_ID)
	check(not battle.passives.resonance.has(int(tower.id)), "Buildings never acquire resonance")
	second.invulnerable = true
	battle._damage_unit(second, 100.0, true, Battle.HERO_ID)
	check(not battle.passives.resonance.has(int(second.id)), "Invulnerability is not a direct hit")
	enemy.shield = 0.0
	battle.modifiers.values["damage"] = 0.2
	check(near(battle._damage_unit(enemy, 100.0, true, Battle.HERO_ID), 125.0), "Resonance adds with other generic damage bonuses in the same region")
	check(arena("mage").passives.resonance.is_empty(), "New battle instances cannot inherit another mage's target layers")

func _test_piercing() -> void:
	var battle: Arena = arena("archer")
	var enemy: Dictionary = target(battle, Vector2(4.0, 0), 100.0)
	var second: Dictionary = target(battle, Vector2(4.0, 1), 100.0)
	check(near(basic(battle, enemy), 42.5) and battle.passives.basic_hits == 1, "Archer first hit uses full armor")
	check(near(basic(battle, second), 42.5) and battle.passives.basic_hits == 2, "Archer count survives switching targets")
	check(near(basic(battle, enemy, true), 0.0) and battle.passives.basic_hits == 2, "Archer miss does not count")
	check(near(basic(battle, enemy), 50.0) and battle.passives.basic_hits == 0, "Every third hit changes armor 100 to 70, not flat damage by 30%")
	basic(battle, enemy)
	var count_before: int = battle.passives.basic_hits
	var tower: Dictionary = battle.units[1]
	battle.hero_position = Vector2(5.0, 0)
	basic(battle, tower)
	check(battle.passives.basic_hits == count_before, "Building basic does not advance the non-building counter")
	enemy.position = battle.hero_position + Vector2(1.1, 0)
	battle.cast("damage")
	tick(battle, 0.16, true)
	check(battle.passives.basic_hits == count_before, "Shared skills do not advance Archer's basic counter")
	enemy.invulnerable = true
	basic(battle, enemy)
	check(battle.passives.basic_hits == count_before, "Invulnerable basic does not count")

func _test_lifecycle_and_moving_cast() -> void:
	for id: String in Professions.ids():
		var battle: Arena = arena(id)
		var enemy: Dictionary = target(battle, Vector2(3.2, 0))
		battle.modifiers.counts = {"attack": 1}
		battle.modifiers.rebuild(Catalog.cards())
		battle.level = 2
		battle._rebuild_stats()
		battle.stats.crit = 0.0
		var attack_value: float = float(battle.stats.attack)
		var before: float = float(enemy.hp)
		check(battle.cast("damage"), id + " accepts the unchanged whirlwind skill")
		battle.hero_position += Vector2(1.0, 0)
		tick(battle, 0.16, true)
		check(near(before - float(enemy.hp), attack_value * 1.5), id + " moving whirlwind resolves once using its own attack stat")
		var casts: Array = battle.events.filter(func(event: Dictionary) -> bool: return event.kind == "cast" and event.get("slot") == "damage")
		check(casts.size() == 1 and near(battle.cooldowns.damage, 5.84), id + " moving cast has one event and one cooldown")
		battle.passives.basic_hits = 2
		battle.passives.shadow_ready = true
		battle._damage_hero(1e9, int(enemy.id))
		check(battle.profession_id == id and battle.passives.basic_hits == 0 and not battle.passives.shadow_ready and battle.passives.resonance.is_empty(), id + " death clears passive runtime without changing profession")
		tick(battle, 5.0)
		check(near(battle.hero_hp, battle.max_hp) and battle.level == 2 and battle.modifiers.counts.get("attack", 0) == 1 and battle.profession_id == id, id + " respawn retains profession, growth and cards")
		check(near(battle.cooldowns.damage, 0.84), id + " skill cooldown continues through death")
		battle.restart(2)
		check(battle.profession_id == id and battle.level == 1 and battle.modifiers.counts.is_empty() and battle.cooldowns.damage == 0.0, id + " retry preserves profession but resets the local build")
		check(battle.loadout == Catalog.warrior_loadout(), id + " keeps the current three implemented active skills")
		battle.restart(1, "warrior")
		check(battle.profession_id == "warrior" and near(battle.stats.attack, 90.0), id + " explicit profession switch rebuilds all base stats")
