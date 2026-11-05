extends SceneTree

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")

class Arena extends Battle:
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass
	func _separate_units() -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_definitions_and_aim()
	_test_fireball()
	_test_chain()
	_test_plague()
	_test_earth()
	_test_instance_lifecycle()
	print("Damage skills: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func near(actual: float, expected: float) -> bool:
	return absf(actual - expected) < maxf(0.00001, absf(expected) * 0.00001)

func arena(id: String, buff: String = "rage", profession: String = "archer") -> Arena:
	var battle := Arena.new(1, profession, {"damage": id, "buff": buff, "mobility": "flash"})
	battle.auto_attack_enabled = false # Isolate explicit skill/passive damage from idle auto-attacks.
	battle.stats.crit = 0.0
	for unit: Dictionary in battle.units:
		unit.cooldown = 1000.0
	return battle

func target(battle: Arena, offset: Vector2, kind: String = "melee", team: int = 1) -> Dictionary:
	var unit: Dictionary = battle._spawn(kind, team, battle.hero_position + offset, 10000.0, 0.0, 1.2 if kind == "boss" else 0.2, 100.0)
	unit.cooldown = 1000.0
	return unit

func tick(battle: Arena, delta: float, moving: bool = false) -> void:
	battle.step(delta, battle.hero_position, battle.hero_facing, moving, false)
	battle.take_motion_request()

func events_of(battle: Arena, kind: String) -> Array:
	return battle.events.filter(func(event: Dictionary) -> bool: return event.kind == kind)

func _test_definitions_and_aim() -> void:
	var expected: Dictionary = {"fireball": [5.0, 0.35, 9.0], "chain_lightning": [8.0, 3.0, 8.0], "plague": [8.0, 2.5, 8.0], "earth_slash": [8.0, 4.0, 0.0]}
	for id: String in expected:
		var battle: Arena = arena(id)
		var definition: Dictionary = battle.effective_skill("damage")
		check(definition.id == id and definition.slot == "damage" and definition.visual == id and definition.cast_while_moving, id + " has a movable damage cast and matching visual")
		check(near(definition.cooldown, expected[id][0]) and near(definition.radius, expected[id][1]) and near(definition.range, expected[id][2]), id + " uses the confirmed initial dimensions and cooldown")
		battle.modifiers.counts = {"area": 2}
		battle.modifiers.rebuild(Catalog.cards())
		definition = battle.effective_skill("damage")
		check(near(definition.radius, expected[id][1] * 2.0) and near(definition.range, expected[id][2]), id + " range cards change its effect dimension without changing cast range")
	check(Catalog.skill("chain_lightning").name == "闪电链" and not Catalog.skill("fireball").tags.has("burn"), "Lightning keeps its requested name and fireball carries no burn mechanic")
	var battle: Arena = arena("fireball")
	battle.card_definitions.assign([{"id":"burn", "name":"持续灼烧", "stat":"burn_duration", "operation":"add", "amount":1.0, "limit":2, "description":"灼烧", "requires":"burn"}])
	battle.award_xp(20)
	tick(battle, 0.01)
	check(battle.draft_options.is_empty(), "Fireball cannot unlock an inapplicable burning card")
	for id: String in ["fireball", "earth_slash"]:
		battle = arena(id)
		battle.hero_facing = Vector2.LEFT
		var victim: Dictionary = target(battle, Vector2(2, 0))
		check(battle.preview_skill("damage").direction.is_equal_approx(Vector2.RIGHT), id + " tap aims at a nearby enemy rather than stale facing")
		battle.cast("damage")
		tick(battle, 0.4, true)
		check(float(victim.hp) < 10000.0, id + " actual moving tap cast hits the assisted target")
		battle = arena(id)
		victim = target(battle, Vector2(2, 0))
		battle.cast("damage", Vector2.LEFT)
		tick(battle, 0.4, true)
		check(near(victim.hp, 10000.0), id + " explicit drag direction overrides tap assistance")
	battle = arena("plague")
	var closest: Dictionary = target(battle, Vector2(1, 2))
	var preview: Dictionary = battle.preview_skill("damage")
	check(preview.shape == "ground" and preview.target_position == closest.position and battle.snapshot().skill_info.damage.shape == "ground", "Ground preview and HUD shape share the intelligent target position")
	check(battle.preview_skill("damage", Vector2(0.5, 0)).endpoint.is_equal_approx(battle.hero_position + Vector2(4, 0)), "Ground aim preserves half-drag distance")
	check(battle.preview_skill("damage", Vector2(2, 0)).endpoint.is_equal_approx(battle.hero_position + Vector2(8, 0)), "Ground aim clamps beyond full drag to the eight-meter cast range")

func _test_fireball() -> void:
	var battle: Arena = arena("fireball")
	# Deliberately create enemies in reverse / mixed order to reject array-order damage.
	var far: Dictionary = target(battle, Vector2(3, 0))
	var near_target: Dictionary = target(battle, Vector2(1, 0))
	var middle: Dictionary = target(battle, Vector2(2, 0))
	check(battle.cast("damage", Vector2.RIGHT), "Fireball accepts a directed cast")
	tick(battle, 0.15, true)
	check(battle.snapshot().projectiles.size() == 1 and near(battle.snapshot().projectiles[0].travelled, 0.0), "Fireball launches after windup without consuming pre-launch flight time")
	tick(battle, 0.3)
	check(near(10000.0 - float(near_target.hp), 153.0) and near(10000.0 - float(middle.hp), 122.4) and near(10000.0 - float(far.hp), 97.92), "One frame crossing several targets applies 180%, then repeated x0.8 in spatial order")
	var hits: Array = events_of(battle, "projectile_hit")
	check(hits.size() == 3 and hits[0].target_id == near_target.id and hits[1].target_id == middle.id and hits[2].target_id == far.id, "Projectile hit events follow the actual collision order")
	var hp: float = near_target.hp
	near_target.position = battle.hero_position + Vector2(6, 0)
	tick(battle, 0.3)
	check(near(near_target.hp, hp), "Moving an already-hit target ahead of the projectile cannot hit it twice")
	tick(battle, 0.15)
	check(battle.snapshot().projectiles.is_empty(), "Projectile lifetime ends after nine meters at twelve meters per second")
	check(events_of(battle, "area_tick").is_empty() and battle.snapshot().areas.is_empty(), "Fireball leaves no burning or periodic-damage effect")
	battle = arena("fireball", "empower")
	near_target = target(battle, Vector2(2, 0))
	far = target(battle, Vector2(6, 0))
	battle.cast("buff")
	battle.cast("damage", Vector2.RIGHT)
	tick(battle, 0.15)
	battle.modifiers.counts = {"attack": 4, "skill_damage": 3}
	battle.modifiers.rebuild(Catalog.cards())
	battle._rebuild_stats()
	tick(battle, 0.6)
	check(near(10000.0 - float(near_target.hp), 229.5) and near(10000.0 - float(far.hp), 183.6), "Empower and accepted attack/skill bonuses remain fixed for the entire delayed projectile")
	battle = arena("fireball", "bloodlust")
	near_target = target(battle, Vector2(2, 0))
	battle.hero_hp = 100.0
	battle.cast("buff")
	battle.cast("damage", Vector2.RIGHT)
	tick(battle, 0.4)
	check(near(battle.hero_hp, 145.9), "Delayed direct projectile damage uses actual-life bloodlust healing")
	battle = arena("fireball", "rage", "mage")
	near_target = target(battle, Vector2(2, 0))
	battle.cast("damage", Vector2.RIGHT)
	tick(battle, 0.4)
	check(int(battle.passives.resonance[int(near_target.id)].stacks) == 1, "A piercing projectile adds one resonance layer per unique hit target")

func _test_chain() -> void:
	var battle: Arena = arena("chain_lightning", "empower")
	battle.cast("buff")
	check(not battle.preview_skill("damage").valid and not battle.cast("damage") and near(battle.cooldowns.damage, 0.0) and battle.snapshot().active_buffs.has("empower"), "No-target lightning rejects before consuming cooldown or empowerment")
	var victims: Array[Dictionary] = []
	for x: float in [2.0, 3.0, 4.0, 5.0, 6.0]:
		victims.append(target(battle, Vector2(x, 0)))
	check(battle.cast("damage"), "Lightning accepts a legal first target")
	tick(battle, 0.15, true)
	check(near(10000.0 - float(victims[0].hp), 178.5), "Empowered lightning first target takes 140% x1.5")
	for index: int in range(1, 4):
		check(near(10000.0 - float(victims[index].hp), 114.75), "Every subsequent lightning target takes the fixed 90% coefficient")
	check(near(victims[4].hp, 10000.0) and events_of(battle, "chain_arc").size() == 4, "Lightning stops after three additional unique targets")
	battle = arena("chain_lightning")
	var first: Dictionary = target(battle, Vector2(4, 1))
	var second: Dictionary = target(battle, Vector2(4, 3.5))
	var through_old_target: Dictionary = target(battle, Vector2(1.5, 1))
	battle.cast("damage", Vector2(4, 1))
	tick(battle, 0.15)
	check(float(first.hp) < 10000.0 and float(second.hp) < 10000.0 and near(through_old_target.hp, 10000.0), "A used target cannot be revisited as a bridge to another enemy")
	check(events_of(battle, "chain_arc").size() == 2, "Chain terminates when no unused target is within the current hop radius")
	battle = arena("chain_lightning")
	first = target(battle, Vector2(7.9, 0))
	battle.cast("damage")
	first.position = battle.hero_position + Vector2(8.1, 0)
	tick(battle, 0.15)
	check(near(first.hp, 10000.0) and battle.cooldowns.damage > 0.0, "A target leaving first-hit range during windup causes a spent but harmless cast")
	battle = arena("chain_lightning", "rage", "mage")
	first = target(battle, Vector2(2, 0))
	second = target(battle, Vector2(3, 0))
	battle.cast("damage")
	tick(battle, 0.15)
	check(int(battle.passives.resonance[int(first.id)].stacks) == 1 and int(battle.passives.resonance[int(second.id)].stacks) == 1, "Lightning's unique targets each receive exactly one resonance layer")

func _test_plague() -> void:
	var battle: Arena = arena("plague")
	var victim: Dictionary = target(battle, Vector2(4, 0))
	battle.stats.crit = 1.0
	check(battle.cast("damage", Vector2(0.5, 0)), "Plague accepts a half-distance ground target")
	var locked: Vector2 = battle.hero_position + Vector2(4, 0)
	battle.hero_position += Vector2(1, 0)
	tick(battle, 0.15, true)
	check(battle.snapshot().areas.size() == 1 and battle.snapshot().areas[0].position == locked and near(victim.slow, 0.3), "Moving windup preserves the chosen ground point and immediately applies its area slow")
	check(near(victim.hp, 10000.0), "Plague has no extra activation hit")
	tick(battle, 0.499)
	check(near(victim.hp, 10000.0), "The first plague tick waits a full half second")
	tick(battle, 0.001)
	check(near(10000.0 - float(victim.hp), 34.0), "Each plague tick is 40% attack and cannot critically strike")
	tick(battle, 2.5)
	check(near(10000.0 - float(victim.hp), 204.0) and events_of(battle, "area_tick").size() == 6, "The sixth tick occurs at the exact three-second expiry boundary")
	check(battle.snapshot().areas.is_empty() and near(victim.slow, 0.0), "Area expiration immediately removes its slow")
	tick(battle, 1.0)
	check(near(10000.0 - float(victim.hp), 204.0), "An expired area cannot produce a seventh tick")
	battle = arena("plague", "empower")
	victim = target(battle, Vector2(4, 0))
	battle.cast("buff")
	battle.cast("damage", Vector2(0.5, 0))
	tick(battle, 0.15)
	tick(battle, 3.0)
	check(near(10000.0 - float(victim.hp), 306.0), "Empower multiplies all six periodic ticks of the entire accepted area")
	battle = arena("plague", "bloodlust")
	victim = target(battle, Vector2(4, 0))
	battle.hero_hp = 100.0
	battle.cast("buff")
	battle.cast("damage", Vector2(0.5, 0))
	tick(battle, 0.65)
	check(near(battle.hero_hp, 110.2), "Periodic skill life damage uses the same bloodlust path")
	battle = arena("plague", "rage", "mage")
	victim = target(battle, Vector2(4, 0))
	battle.cast("damage", Vector2(0.5, 0))
	tick(battle, 0.65)
	check(battle.passives.resonance.is_empty(), "Periodic poison does not create direct-hit resonance stacks")
	battle._damage_unit(victim, 1.0, true, Battle.HERO_ID, {"direct": true})
	var before: float = victim.hp
	tick(battle, 0.5)
	check(near(before - float(victim.hp), 39.9) and int(battle.passives.resonance[int(victim.id)].stacks) == 1, "Poison benefits from existing resonance without adding or refreshing a layer")
	# Accelerated cooldown combinations can create overlapping instances; slow is not additive.
	battle = arena("plague")
	for definition: Dictionary in battle.card_definitions:
		if definition.id == "damage_haste":
			definition.amount = 0.3
	battle.modifiers.counts = {"damage_haste": 2, "global_haste": 2}
	battle.modifiers.rebuild(battle.card_definitions)
	victim = target(battle, Vector2(4, 0))
	var boss: Dictionary = target(battle, Vector2(4, 1.5), "boss")
	battle.cast("damage", Vector2(0.5, 0))
	tick(battle, 0.15)
	tick(battle, 1.85)
	check(near(battle.cooldowns.damage, 0.0) and battle.cast("damage", Vector2(0.5, 0)), "Card-modified two-second cooldown permits another zone before the first expires")
	tick(battle, 0.15)
	check(battle.snapshot().areas.size() == 2 and near(victim.slow, 0.3), "Two overlapping poison zones retain distinct lifetimes without doubling slow")
	victim["invulnerable"] = true
	battle._refresh_zone_slows()
	battle._apply_unit_stun(victim, 2.0)
	check(near(victim.slow, 0.0) and near(victim.stun_left, 0.0), "Invulnerable enemies cannot acquire zone slow or new hard control")
	victim.invulnerable = false
	battle.damage_runtime.areas[1].slow = 0.6
	battle._refresh_zone_slows()
	check(near(victim.slow, 0.6) and near(boss.slow, 0.3), "Different slow sources use the strongest and respect the Boss thirty-percent cap")
	victim.position = Vector2(-20, 4)
	tick(battle, 0.001)
	check(near(victim.slow, 0.0), "Leaving all affected zones restores movement immediately in the same simulation step")
	var start: Vector2 = victim.position
	battle._move_unit(victim, start + Vector2(5, 0), 0.5)
	check(near(victim.position.distance_to(start), 1.0), "A unit outside poison moves at its original unmodified speed")

func _test_earth() -> void:
	var battle: Arena = arena("earth_slash")
	var inside: Dictionary = target(battle, Vector2(3, 0))
	var outside: Dictionary = target(battle, Vector2.from_angle(deg_to_rad(50)) * 3.0)
	var behind: Dictionary = target(battle, Vector2(-2, 0))
	var boss: Dictionary = target(battle, Vector2.from_angle(deg_to_rad(-20)) * 3.0, "boss")
	check(battle.cast("damage", Vector2.RIGHT), "Earth slash accepts a forward cone")
	tick(battle, 0.15, true)
	check(near(10000.0 - float(inside.hp), 136.0) and near(inside.stun_left, 2.0), "Cone hit applies 160% damage and a full two-second normal stun")
	check(near(outside.hp, 10000.0) and near(behind.hp, 10000.0), "Targets outside the seventy-degree forward fan are untouched")
	check(near(10000.0 - float(boss.hp), 136.0 / 1.2) and near(boss.stun_left, 0.5), "Boss receives armor-adjusted damage and half a second of stun from its tenacity")
	tick(battle, 0.5)
	check(near(boss.stun_left, 0.0) and near(boss.control_immunity_left, 2.0), "Boss stun transitions into the existing two-second control-immunity window")
	battle._apply_unit_stun(boss, 2.0)
	check(near(boss.stun_left, 0.0), "Earth slash cannot bypass the Boss control-protection window")
	var tower: Dictionary = battle.units[1]
	check(near(tower.hp, tower.max_hp) and near(tower.stun_left, 0.0), "Ordinary damage skills do not damage or control buildings")

func _test_instance_lifecycle() -> void:
	for id: String in ["fireball", "plague"]:
		var battle: Arena = arena(id)
		var victim: Dictionary = target(battle, Vector2(4, 0))
		battle.cast("damage", Vector2(0.5, 0) if id == "plague" else Vector2.RIGHT)
		tick(battle, 0.15)
		battle.draft_options.assign([{"id": "pause"}])
		var before: Dictionary = battle.snapshot()
		tick(battle, 4.0)
		var after: Dictionary = battle.snapshot()
		check(after.projectiles == before.projectiles and after.areas == before.areas and near(victim.hp, 10000.0), id + " pauses lifetime, position, periodic phase and damage together")
		battle.draft_options.clear()
		battle.apply_hero_stun(0.1)
		tick(battle, 0.01)
		check(not battle.snapshot().projectiles.is_empty() or not battle.snapshot().areas.is_empty(), id + " already-created effects survive later action interruption")
		battle._damage_hero(1e9)
		check(battle.snapshot().projectiles.is_empty() and battle.snapshot().areas.is_empty() and near(victim.slow, 0.0), id + " owner death clears transient output and residual slow")
		battle.restart(2)
		check(battle.loadout.damage == id and battle.snapshot().projectiles.is_empty() and battle.snapshot().areas.is_empty(), id + " new floor retains skill selection without old instances")
		battle.cast("damage", Vector2.RIGHT)
		tick(battle, 0.15)
		battle.elapsed = 299.99
		tick(battle, 0.02)
		check(battle.result == "timeout" and battle.snapshot().projectiles.is_empty() and battle.snapshot().areas.is_empty(), id + " result seals and clears persistent damage")
	for id: String in ["fireball", "chain_lightning", "plague", "earth_slash"]:
		var battle: Arena = arena(id)
		target(battle, Vector2(2, 0))
		battle.cast("damage", Vector2.RIGHT)
		battle.apply_hero_stun(1.0)
		tick(battle, 0.2)
		check(events_of(battle, "cast").is_empty() and battle.snapshot().projectiles.is_empty() and battle.snapshot().areas.is_empty() and battle.cooldowns.damage > 0.0, id + " interrupted pre-impact cast cannot generate delayed damage or refund its cooldown")
