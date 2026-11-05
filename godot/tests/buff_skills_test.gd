extends SceneTree

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")

# Exercise real casting, damage, time, cards and lifecycle without enemy AI noise.
class Arena extends Battle:
	func _step_units(_delta: float) -> void:
		pass
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass
	func _separate_units() -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_catalog_and_loadout()
	_test_shield()
	_test_empower()
	_test_regeneration()
	_test_rapid_strikes()
	_test_bloodlust()
	_test_pause_death_and_retry()
	print("Buff skills: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func near(actual: float, expected: float) -> bool:
	return absf(actual - expected) < maxf(0.00001, absf(expected) * 0.00001)

func arena(buff_id: String, profession_id: String = "archer") -> Arena:
	var battle := Arena.new(1, profession_id, {"buff": buff_id})
	battle.auto_attack_enabled = false # Isolate explicit skill/passive damage from idle auto-attacks.
	battle.stats.crit = 0.0
	return battle

func tick(battle: Arena, delta: float, moving: bool = false) -> void:
	battle.step(delta, battle.hero_position, Vector2.RIGHT, moving, false)
	battle.take_motion_request()

func enemy(battle: Arena, offset: Vector2 = Vector2(1.2, 0), health: float = 10000.0) -> Dictionary:
	return battle._spawn("melee", 1, battle.hero_position + offset, health, 0.0, 0.32, 0.0)

func card(id: String) -> Dictionary:
	for definition: Dictionary in Catalog.cards():
		if definition.id == id:
			return definition
	return {}

func basic(battle: Arena) -> void:
	battle._basic_left = 0.0
	battle.step(0.001, battle.hero_position, Vector2.RIGHT, false, true)
	tick(battle, 0.31)

func events_of(battle: Arena, kind: String) -> Array:
	return battle.events.filter(func(event: Dictionary) -> bool: return event.kind == kind)

func _test_catalog_and_loadout() -> void:
	var defaults: Dictionary = Catalog.warrior_loadout()
	check(Catalog.sanitize_loadout({}) == defaults, "Empty selection resolves to the current three-skill default")
	check(Catalog.sanitize_loadout({"damage": "shield", "buff": "unknown", "mobility": "rage", "extra": "empower"}) == defaults, "Invalid IDs, wrong slots and extra entries cannot enter a loadout")
	var selected: Dictionary = Catalog.sanitize_loadout({"buff": "shield"})
	check(selected.size() == 3 and selected.damage == "whirlwind" and selected.buff == "shield" and selected.mobility == "flying_kick", "Partial selection produces three valid slots")
	var battle := Arena.new(1, "mage", selected)
	selected.buff = "rage"
	check(battle.loadout.buff == "shield" and battle.skill_definitions.buff.id == "shield", "Battle copies and applies the selected loadout")
	battle.restart(2)
	check(battle.loadout.buff == "shield" and battle.profession_id == "mage", "Empty restart arguments preserve both selected profession and loadout")
	battle.restart(3, "assassin", {"buff": "empower"})
	check(battle.loadout.buff == "empower" and battle.profession_id == "assassin", "Explicit restart replaces the requested loadout")
	var expected: Dictionary = {"shield": [10.0, 6.0], "empower": [10.0, -1.0], "regeneration": [15.0, 5.0], "rapid_strikes": [10.0, 4.0], "bloodlust": [10.0, 3.0]}
	for id: String in expected:
		battle = arena(id)
		var definition: Dictionary = Catalog.skill(id)
		check(definition.slot == "buff" and definition.visual == id and near(definition.cooldown, expected[id][0]), id + " is a data-driven buff with its own visual and cooldown")
		check(battle.cast("buff") and not battle.cast("buff"), id + " accepts once and rejects duplicate input during cooldown")
		var state: Dictionary = battle.snapshot()
		check(state.skill_info.buff.id == id and state.active_buffs.has(id) and near(state.active_buffs[id].duration, expected[id][1]), id + " exposes live status and loadout identity")
		check(events_of(battle, "cast").size() == 1 and events_of(battle, "cast")[0].visual == id, id + " emits exactly one activation event")
		state.active_buffs[id].amount = 999.0
		check(float(battle.snapshot().active_buffs[id].amount) != 999.0, id + " snapshots cannot mutate live status")
	var template: Dictionary = Catalog.skill("shield")
	template.effects[0].amount = 8.0
	check(near(Catalog.skill("shield").effects[0].amount, 0.2), "Runtime shield effects cannot mutate the catalog")
	check(near(Catalog.skill("rage").cooldown, 12.0) and near(Catalog.skill("rage").effects[0].amount, 0.3), "Existing rage definition remains unchanged")

func _test_shield() -> void:
	var battle: Arena = arena("shield", "warrior")
	check(battle.cast("buff") and near(battle.hero_shield, 220.0) and near(battle.shield_max, 220.0), "Shield grants 20% maximum health without healing")
	battle._damage_hero(180.0)
	check(near(battle.hero_hp, 1100.0) and near(battle.hero_shield, 120.0), "Armor reduces 180 raw damage to 100 before shield absorption")
	var hit: Dictionary = events_of(battle, "hit").back()
	check(near(hit.amount, 0.0) and near(hit.absorbed, 100.0), "Shield and life damage remain separate in hit events")
	battle._damage_hero(360.0)
	check(near(battle.hero_hp, 1020.0) and near(battle.hero_shield, 0.0), "Damage exceeding the remaining shield reaches life exactly once")
	check(not battle.snapshot().active_buffs.has("shield"), "A broken shield immediately removes its active presentation state")
	battle = arena("shield", "warrior")
	battle.cast("buff")
	tick(battle, 5.999)
	check(near(battle.hero_shield, 220.0), "Shield remains available immediately before six seconds")
	tick(battle, 0.001)
	check(near(battle.hero_shield, 0.0) and near(battle.shield_max, 0.0), "Shield expires exactly at six seconds")
	battle = arena("shield", "warrior")
	battle.card_definitions.assign([card("shield"), card("attack"), card("health")])
	battle.award_xp(20)
	tick(battle, 0.01)
	check(battle.draft_options.any(func(option: Dictionary) -> bool: return option.id == "shield"), "Equipped shield enables the shield-strength card in actual drafts")
	check(battle.choose_card("shield") and battle.cast("buff"), "A drafted shield-strength card applies to the selected buff")
	check(near(battle.hero_shield, 1190.0 * 0.2 * 1.4), "Shield strength multiplies the grown maximum-health-based shield")
	var shield_value: float = battle.hero_shield
	battle.hero_hp -= 100.0
	battle.award_xp(30)
	check(near(battle.hero_shield, shield_value), "Existing shield keeps its cast-time amount when maximum health grows")
	var other: Arena = arena("rage")
	other.card_definitions.assign([card("shield")])
	other.award_xp(20)
	tick(other, 0.01)
	check(other.draft_options.is_empty(), "Shield-strength cards remain excluded without an equipped shield tag")
	battle = arena("shield")
	battle.modifiers.counts = {"buff_haste": 1, "global_haste": 1}
	battle.modifiers.rebuild(Catalog.cards())
	battle.cast("buff")
	check(near(battle.cooldowns.buff, 6.75), "Buff and global cooldown cards apply to newly equipped buffs")
	tick(battle, 1.0)
	battle.draft_options.assign([card("buff_haste")])
	check(battle.choose_card("buff_haste") and near(battle.cooldowns.buff, 5.75 * 0.75), "Choosing cooldown reduction rescales an active buff cooldown proportionally")

func _test_empower() -> void:
	var battle: Arena = arena("empower")
	var first: Dictionary = enemy(battle)
	var second: Dictionary = enemy(battle, Vector2(1.2, 1.0))
	battle.cast("buff")
	tick(battle, 20.0)
	check(battle.snapshot().active_buffs.empower.charges == 1, "Empower has no timeout")
	battle.cast("buff")
	check(battle.snapshot().active_buffs.size() == 1 and battle.snapshot().active_buffs.empower.charges == 1, "Recasting empowerment never stacks charges")
	basic(battle)
	check(battle.snapshot().active_buffs.has("empower"), "Basic attacks do not consume damage-slot empowerment")
	battle.skill_definitions.damage.effects.append({"type": "area_damage", "coefficient": 1.5})
	var first_hp: float = float(first.hp)
	var second_hp: float = float(second.hp)
	check(battle.cast("damage") and not battle.snapshot().active_buffs.has("empower"), "An accepted damage cast consumes the charge before its windup resolves")
	tick(battle, 0.16, true)
	check(near(first_hp - float(first.hp), 382.5) and near(second_hp - float(second.hp), 382.5), "Empower multiplies every segment and target of the entire accepted instance once")
	battle.cooldowns.damage = 0.0
	first_hp = float(first.hp)
	battle.cast("damage")
	tick(battle, 0.16, true)
	check(near(first_hp - float(first.hp), 255.0), "Following damage casts do not retain the consumed multiplier")
	battle = arena("empower")
	battle.cast("buff")
	battle.cooldowns.damage = 1.0
	check(not battle.cast("damage") and battle.snapshot().active_buffs.has("empower"), "A rejected damage cast does not consume empowerment")
	battle.cooldowns.damage = 0.0
	battle.cast("damage")
	tick(battle, 0.16)
	check(not battle.snapshot().active_buffs.has("empower"), "An accepted empty-area cast consumes empowerment")
	battle = arena("empower")
	first = enemy(battle)
	battle.cast("buff")
	battle.skill_definitions.damage.cast_while_moving = false
	first_hp = float(first.hp)
	battle.cast("damage")
	tick(battle, 0.01, true)
	check(not battle.snapshot().active_buffs.has("empower") and near(first.hp, first_hp) and battle.cooldowns.damage > 0.0, "Movement interruption after acceptance refunds neither charge nor cooldown")
	battle = arena("empower")
	battle.cast("buff")
	check(battle.cast("mobility") and battle.snapshot().active_buffs.has("empower"), "Mobility casting does not spend the damage-slot charge")

func _test_regeneration() -> void:
	var battle: Arena = arena("regeneration")
	battle.hero_hp = 100.0
	battle.cast("buff")
	check(near(battle.hero_hp, 100.0), "Regeneration does not front-load healing on activation")
	tick(battle, 0.999)
	check(near(battle.hero_hp, 100.0), "No regeneration pulse occurs before one second")
	tick(battle, 0.001)
	check(near(battle.hero_hp, 127.0) and events_of(battle, "heal").size() == 1, "One-second boundary restores exactly 3% maximum health")
	tick(battle, 4.0)
	check(near(battle.hero_hp, 235.0) and events_of(battle, "heal").size() == 5, "A large step resolves all remaining pulses including the fifth at expiration")
	check(not battle.snapshot().active_buffs.has("regeneration"), "Regeneration expires after its fifth pulse")
	tick(battle, 10.0)
	check(near(battle.hero_hp, 235.0) and events_of(battle, "heal").size() == 5, "Elapsed regeneration cannot heal a sixth time")
	battle = arena("regeneration")
	battle.cast("buff")
	tick(battle, 1.0)
	check(near(battle.hero_hp, battle.max_hp) and events_of(battle, "heal").is_empty() and battle.snapshot().active_buffs.regeneration.ticks_left == 4, "A full-health pulse is consumed without overhealing or a false heal event")
	battle.hero_hp = 100.0
	tick(battle, 4.0)
	check(near(battle.hero_hp, 208.0), "Missed healing at full health is not stored for later")
	battle = arena("regeneration")
	battle.hero_hp = 100.0
	battle.cast("buff")
	battle.max_hp = 1200.0
	tick(battle, 5.0)
	check(near(battle.hero_hp, 235.0), "Regeneration snapshots the original maximum-health amount for all five pulses")

func _test_rapid_strikes() -> void:
	var battle: Arena = arena("rapid_strikes", "assassin")
	battle.level = 3
	battle.modifiers.counts = {"attack_speed": 2}
	battle.modifiers.rebuild(Catalog.cards())
	battle._rebuild_stats()
	battle.cast("buff")
	check(near(battle.stats.attack_speed, 2.3345), "Speed buff adds 60% with profession growth and card bonuses before multiplying base speed")
	check(battle._card_has_benefit(card("attack_speed")), "Temporary speed does not hide a useful permanent attack-speed card")
	check(battle._card_preview(card("attack_speed")) == "2.33 → 2.56 次/秒", "Attack-speed card preview includes the active temporary bonus on both sides")
	battle.draft_options.assign([card("attack_speed")])
	battle.choose_card("attack_speed")
	check(near(battle.stats.attack_speed, 2.5645), "Choosing an attack-speed card rebuilds stats without erasing the active buff")
	tick(battle, 3.999)
	check(near(battle.stats.attack_speed, 2.5645), "Speed bonus lasts until immediately before four seconds")
	tick(battle, 0.001)
	check(near(battle.stats.attack_speed, 1.8745), "Expiry removes only the temporary speed bonus")
	battle = arena("rapid_strikes")
	battle.level = 12
	battle.modifiers.counts = {"attack_speed": 3}
	battle.modifiers.rebuild(Catalog.cards())
	battle._rebuild_stats()
	battle.cast("buff")
	check(near(battle.stats.attack_speed, 3.0), "Final attack speed respects the three-attacks-per-second cap")
	tick(battle, 4.0)
	check(near(battle.stats.attack_speed, 2.275), "Capped attack speed returns to the correct permanent value after expiry")
	battle = arena("rapid_strikes")
	enemy(battle)
	battle.cast("buff")
	battle.step(0.001, battle.hero_position, Vector2.RIGHT, false, true)
	check(near(battle._basic_left, 0.5) and near(battle._basic_windup, 0.15), "Live basic attack cadence uses the derived boosted attack speed")

func _test_bloodlust() -> void:
	var battle: Arena = arena("bloodlust")
	var target: Dictionary = enemy(battle)
	target["armor"] = 100.0
	battle.hero_hp = 100.0
	battle.cast("buff")
	var actual: float = battle._damage_unit(target, 100.0, true, Battle.HERO_ID)
	check(near(actual, 50.0) and near(battle.hero_hp, 115.0), "Bloodlust heals 30% of post-mitigation life damage")
	check(events_of(battle, "heal").size() == 1 and near(events_of(battle, "heal")[0].amount, 15.0), "Lifesteal emits one actual-healing event without recursion")
	target["shield"] = 100.0
	battle._damage_unit(target, 100.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 115.0), "Shield absorption contributes no lifesteal")
	target.shield = 0.0
	target["invulnerable"] = true
	battle._damage_unit(target, 100.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 115.0), "Invulnerable hits contribute no lifesteal")
	target.invulnerable = false
	target.armor = 0.0
	target.hp = 20.0
	battle._damage_unit(target, 1000.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 121.0), "Overkill does not inflate actual life damage or healing")
	var ally: Dictionary = battle._spawn("melee", 0, Vector2.ZERO, 1000.0, 0.0, 0.32, 0.0)
	battle._damage_unit(ally, 100.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 121.0), "Damage to friendly units never grants lifesteal")
	target = enemy(battle)
	battle._damage_unit(target, 100.0, true, int(ally.id))
	check(near(battle.hero_hp, 121.0), "Friendly minion damage cannot heal the hero")
	var tower: Dictionary = battle.units[1]
	battle._damage_unit(tower, 130.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 151.0), "Bloodlust includes effective hero life damage to buildings")
	battle._damage_unit(battle.units[2], 130.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 151.0), "Protected buildings yield no life damage or lifesteal")
	battle.hero_hp = battle.max_hp - 5.0
	battle._damage_unit(target, 100.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, battle.max_hp) and near(events_of(battle, "heal").back().amount, 5.0), "Lifesteal clamps to maximum health and reports only actual restoration")
	battle.hero_hp = 100.0
	tick(battle, 3.0)
	battle._damage_unit(target, 100.0, true, Battle.HERO_ID)
	check(near(battle.hero_hp, 100.0), "Lifesteal stops exactly at three seconds")
	battle = arena("bloodlust")
	target = enemy(battle)
	battle.hero_hp = 100.0
	battle.cast("buff")
	basic(battle)
	check(near(battle.hero_hp, 125.5), "The actual basic-attack path triggers bloodlust")
	battle.cast("damage")
	tick(battle, 0.16, true)
	check(near(battle.hero_hp, 163.75), "The actual moving-whirlwind path triggers bloodlust on its life damage")
	battle = arena("bloodlust", "warrior")
	enemy(battle)
	battle.hero_hp = 500.0
	battle.cast("buff")
	basic(battle)
	check(near(battle.hero_hp, 539.0), "Bloodlust coexists with warrior's once-per-basic missing-health passive")

func _test_pause_death_and_retry() -> void:
	var battle: Arena = arena("regeneration")
	battle.hero_hp = 100.0
	battle.cast("buff")
	tick(battle, 0.5)
	battle.draft_options.assign([{"id": "paused"}])
	var before: Dictionary = battle.snapshot()
	tick(battle, 8.0)
	check(battle.snapshot().active_buffs == before.active_buffs and near(battle.hero_hp, 100.0) and near(battle.cooldowns.buff, 14.5), "Draft pause freezes periodic healing, durations and cooldowns together")
	battle.draft_options.clear()
	tick(battle, 0.5)
	check(near(battle.hero_hp, 127.0), "Resume continues from the frozen pulse phase without accumulated healing")
	for id: String in ["shield", "empower", "regeneration", "rapid_strikes", "bloodlust", "rage"]:
		battle = arena(id)
		battle.cast("buff")
		battle._damage_hero(1e9)
		check(battle.snapshot().active_buffs.is_empty() and near(battle.hero_shield, 0.0) and near(battle.stats.attack_speed, 1.25), id + " death clears durations, shields, charges and temporary stats")
		tick(battle, 5.0)
		check(near(battle.hero_hp, battle.max_hp) and battle.snapshot().active_buffs.is_empty(), id + " respawn cannot revive the expired buff")
		check(near(battle.cooldowns.buff, float(Catalog.skill(id).cooldown) - 5.0), id + " death preserves the advancing cooldown")
		battle.restart(2)
		check(battle.loadout.buff == id and battle.snapshot().active_buffs.is_empty() and near(battle.cooldowns.buff, 0.0), id + " retry retains selection while resetting all temporary combat state")
		battle.cast("buff")
		battle.restart(3)
		check(battle.loadout.buff == id and battle.snapshot().active_buffs.is_empty(), id + " new floor cannot carry an active buff or charge")
	battle = arena("rage")
	battle.cast("buff")
	check(near(battle._rage_left, 5.0) and near(battle._attack_value(), 110.5) and battle.snapshot().active_buffs.has("rage"), "Rage keeps its old attack bonus and exposes the shared status contract")
