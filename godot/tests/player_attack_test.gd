extends SceneTree
## Attack intent, cadence, target legality and action priority through the real battle step.

class Arena extends PveBattle:
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_units(_delta: float) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass
	func _separate_units() -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_mobile_manual_attacks()
	_test_stationary_auto_attacks()
	_test_target_legality()
	_test_auto_suppression()
	_test_stealth_and_respawn()
	_test_action_priority_and_lifecycle()
	print("Player attacks: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func arena(profession: String = "warrior", mobility: String = "flash") -> Arena:
	var battle := Arena.new(1, profession, {"mobility": mobility})
	battle.stats.crit = 0.0
	return battle

func target(battle: Arena, offset: Vector2 = Vector2(1.2, 0), kind: String = "melee", team: int = 1) -> Dictionary:
	return battle._spawn(kind, team, battle.hero_position + offset, 100000.0, 0.0, 0.32, 0.0)

func tick(battle: Arena, duration: float, moving: bool = false, held: bool = false) -> void:
	var remaining: float = duration
	while remaining > 0.000001:
		var delta: float = minf(1.0 / 60.0, remaining)
		battle.step(delta, battle.hero_position, Vector2.LEFT, moving, held)
		battle.take_motion_request()
		remaining -= delta

func events(battle: Arena, kind: String) -> Array:
	return battle.events.filter(func(event: Dictionary) -> bool: return event.kind == kind and int(event.get("source_id", -1)) == 0)

func _test_mobile_manual_attacks() -> void:
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		var battle: Arena = arena(profession)
		var victim: Dictionary = target(battle, Vector2(1.2 if profession in ["warrior", "assassin"] else 4.5, 0))
		check(battle.request_basic_attack(), profession + ": tap accepts immediately before any physics tick")
		var interval: float = battle._basic_left
		check(not battle.request_basic_attack() and is_equal_approx(battle._basic_left, interval), profession + ": repeat press cannot reset or bypass the attack interval")
		var destination: Vector2 = battle.hero_position + Vector2(0.3, 0.1)
		battle.step(0.1, destination, Vector2.UP, true, false)
		battle.take_motion_request()
		check(battle.hero_position.is_equal_approx(destination), profession + ": accepted attack does not stop walking")
		tick(battle, 0.22, true)
		check(float(victim.hp) < 100000.0 and events(battle, "attack").size() == 1, profession + ": short tap finishes one real hit while moving after release")
		var impact: Dictionary = events(battle, "attack").back()
		check(events(battle, "action_cancel").is_empty() and Vector2(impact.direction).dot(Vector2(impact.position).direction_to(victim.position)) > 0.99, profession + ": movement cannot cancel the attack or turn its impact away from the target")
		check(not battle.request_basic_attack(), profession + ": interval remains spent after impact")
		tick(battle, 1.4, true, true)
		check(events(battle, "attack").size() >= 2, profession + ": held manual input continues attacking while moving")
		battle = arena(profession)
		victim = target(battle)
		battle.request_basic_attack()
		victim.position = Vector2(30, 4)
		tick(battle, 0.4, true)
		check(is_equal_approx(float(victim.hp), 100000.0), profession + ": an accepted attack still rechecks range at impact")

func _test_stationary_auto_attacks() -> void:
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		var battle: Arena = arena(profession)
		var origin: Vector2 = battle.hero_position
		var victim: Dictionary = target(battle)
		tick(battle, 1.6, true)
		check(events(battle, "attack_start").is_empty() and float(victim.hp) == 100000.0, profession + ": movement intent alone never auto-attacks")
		tick(battle, 1.7)
		check(events(battle, "attack").size() >= 2 and float(victim.hp) < 100000.0, profession + ": stopping starts and repeats automatic attacks at its own cadence")
		check(events(battle, "attack_start").size() <= ceili(1.7 * float(battle.stats.attack_speed)), profession + ": automatic repeats cannot exceed the profession attack-speed limit")
		var starts: int = events(battle, "attack_start").size()
		tick(battle, 2.0, true)
		check(events(battle, "attack_start").size() == starts, profession + ": resuming movement stops new automatic attacks")
		victim.position = Vector2(30, 4)
		tick(battle, 2.0)
		check(events(battle, "attack_start").size() == starts and battle.hero_position.is_equal_approx(origin), profession + ": no target means no swing or automatic chase")

func _test_target_legality() -> void:
	var battle: Arena = arena()
	var dead: Dictionary = target(battle, Vector2(0.4, 0))
	dead.hp = 0.0
	target(battle, Vector2(0.5, 0), "melee", 0)
	var invulnerable: Dictionary = target(battle, Vector2(0.6, 0))
	invulnerable["invulnerable"] = true
	var inner: Dictionary = battle.units[2]
	inner.position = battle.hero_position + Vector2(0.7, 0)
	check(not battle.request_basic_attack(), "Manual attack rejects dead, friendly, invulnerable and protected tower targets")
	tick(battle, 0.5)
	check(events(battle, "attack_start").is_empty(), "Automatic attacks apply the same legality filters")
	var minion: Dictionary = target(battle, Vector2(1.1, 0))
	var boss: Dictionary = target(battle, Vector2(1.6, 0), "boss")
	tick(battle, 0.01)
	check(int(events(battle, "attack_start").back().target_id) == int(boss.id), "Automatic selection preserves Boss priority over a closer minion")
	battle = arena()
	var outer: Dictionary = battle.units[1]
	outer.position = battle.hero_position + Vector2(1.9, 0)
	tick(battle, 0.4)
	check(float(outer.hp) < float(outer.max_hp), "Unlocked towers are legal auto-attack targets")
	check(float(minion.hp) == 100000.0, "Boss selection does not damage the unselected minion")

func _test_auto_suppression() -> void:
	for reason: String in ["disabled", "aim", "stealth", "protection"]:
		var battle: Arena = arena()
		var victim: Dictionary = target(battle)
		match reason:
			"disabled": battle.auto_attack_enabled = false
			"aim": battle.auto_attack_suspended = true
			"stealth": battle._stealth_left = 2.0
			"protection": battle.protection_left = 2.0
		tick(battle, 0.5)
		check(float(victim.hp) == 100000.0 and events(battle, "attack_start").is_empty(), reason + ": automatic attack stays suppressed")
		check(battle.request_basic_attack(), reason + ": explicit manual attack remains available")
		check(battle._stealth_left == 0.0 and battle.protection_left == 0.0, reason + ": explicit attack deliberately drops protection/stealth")
	var battle: Arena = arena()
	var victim: Dictionary = target(battle)
	battle.step(0.0, battle.hero_position, Vector2.RIGHT, false, true)
	check(events(battle, "attack_start").is_empty() and float(victim.hp) == 100000.0, "Zero simulation time cannot start an automatic or held attack")
	battle.request_basic_attack()
	var windup: float = battle._basic_windup
	battle.step(0.0, battle.hero_position, Vector2.RIGHT, false, true)
	check(battle._basic_windup == windup and float(victim.hp) == 100000.0, "Zero time freezes an already accepted attack")

func _test_stealth_and_respawn() -> void:
	var battle: Arena = arena("warrior", "shadow_veil")
	check(battle.cast("mobility"), "Real shadow veil starts its stealth window")
	battle.take_motion_request()
	var victim: Dictionary = target(battle)
	tick(battle, 1.49)
	check(events(battle, "attack_start").is_empty() and float(victim.hp) == 100000.0 and battle._stealth_left > 0.0, "Automatic attack preserves the full real shadow-veil duration")
	tick(battle, 0.04)
	check(events(battle, "attack_start").size() == 1, "Idle auto-attack resumes once real stealth naturally expires")
	battle = arena()
	battle._damage_hero(1e9)
	victim = battle._spawn("melee", 1, PveBattle.SPAWN + Vector2(1.2, 0), 100000.0, 0.0, 0.32, 0.0)
	tick(battle, 5.01)
	check(battle.hero_hp > 0.0 and battle.protection_left > 1.9, "Real death completes its respawn with protection active")
	tick(battle, 1.8)
	check(events(battle, "attack_start").is_empty() and float(victim.hp) == 100000.0, "Nearby enemies cannot make automatic input drop respawn protection early")
	tick(battle, 0.25)
	check(events(battle, "attack_start").size() == 1, "Idle auto-attack resumes after real respawn protection expires")

func _test_action_priority_and_lifecycle() -> void:
	var battle: Arena = arena()
	var victim: Dictionary = target(battle)
	battle.request_basic_attack()
	check(battle.cast("damage") and battle._basic_target < 0, "Damage skill replaces a pending basic attack")
	check(not battle.request_basic_attack(), "Manual attack cannot swallow a pending skill")
	tick(battle, 0.2, true, true)
	check(events(battle, "cast").size() == 1 and float(victim.hp) < 100000.0, "Moving and holding attack still allows the real skill impact")
	battle = arena()
	target(battle)
	battle.cast("buff")
	tick(battle, 0.2)
	check(events(battle, "attack_start").is_empty(), "Automatic input gives a newly cast skill its short visual recovery")
	tick(battle, 0.11)
	check(events(battle, "attack_start").size() == 1, "Automatic attacks resume after the skill recovery")
	battle = arena()
	target(battle)
	battle.cast("buff")
	check(battle.request_basic_attack(), "Manual attack can override automatic recovery")
	for state: String in ["stun", "death", "result", "draft", "leap"]:
		battle = arena("warrior", "leap_strike")
		victim = target(battle, Vector2(0, 1.2))
		match state:
			"stun": battle.apply_hero_stun(1.0)
			"death": battle._damage_hero(1e9)
			"result": battle.result = "timeout"
			"draft": battle.award_xp(20)
			"leap": battle.cast("mobility", Vector2.RIGHT)
		check(not battle.request_basic_attack(), state + ": disallowed action cannot manually start")
		tick(battle, 0.1, false, true)
		check(events(battle, "attack_start").is_empty() and float(victim.hp) == 100000.0, state + ": held/automatic input cannot bypass action restrictions")
	battle = arena()
	var origin: Vector2 = battle.hero_position
	victim = target(battle)
	battle.request_basic_attack()
	battle.apply_hero_stun(1.0)
	tick(battle, 0.5)
	check(float(victim.hp) == 100000.0 and events(battle, "attack").is_empty(), "Hard control still cancels an unlanded attack")
	battle.restart()
	target(battle)
	tick(battle, 0.4)
	check(events(battle, "attack").size() == 1 and battle.hero_position == origin, "Retry clears stale input/action state and permits fresh idle auto-attack")
