extends SceneTree
## Compare exact target/pair semantics against the pre-grid implementation.

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Reference = preload("res://tests/support/brute_force_battle.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_nearest_targets()
	_test_live_changes()
	_test_push_enters_new_cell()
	_test_separation_reference()
	_test_step_reference()
	print("Battle spatial regression: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func troop(battle, point: Vector2, team: int = 0, kind: String = "melee") -> Dictionary:
	return battle._spawn(kind, team, point, 10000.0, 20.0, 1.2 if kind == "boss" else 0.32, 5.0 if kind == "ranged" else 0.9)

func empty_battle():
	var battle = Battle.new()
	battle.units.clear()
	battle.hero_position = Vector2(-25, 4)
	battle.auto_attack_enabled = false
	battle._wave_left = 10000.0
	battle.events.clear()
	return battle

func reference(battle):
	var old = Reference.new()
	old.units = battle.units.duplicate(true)
	old.hero_position = battle.hero_position
	old.hero_hp = battle.hero_hp
	old.max_hp = battle.max_hp
	old.protection_left = battle.protection_left
	old._stealth_left = battle._stealth_left
	old._mobility_state = battle._mobility_state.duplicate(true)
	old.auto_attack_enabled = battle.auto_attack_enabled
	old._wave_left = battle._wave_left
	old._next_id = battle._next_id
	old.events.clear()
	return old

func target_id(battle, unit: Dictionary) -> int:
	return int(battle._unit_target(unit).get("id", -1))

func check_targets(battle, message: String) -> void:
	var old = reference(battle)
	battle._begin_unit_queries()
	var same: bool = true
	for index: int in range(battle.units.size()):
		if target_id(battle, battle.units[index]) != target_id(old, old.units[index]):
			print("Target mismatch actor=%s grid=%s reference=%s" % [battle.units[index].id, target_id(battle, battle.units[index]), target_id(old, old.units[index])])
			same = false
			break
	check(same, message)
	battle._end_unit_queries()

func _test_nearest_targets() -> void:
	for seed_number: int in range(16):
		var rng := RandomNumberGenerator.new()
		rng.seed = 2300 + seed_number
		var battle = Battle.new()
		battle.hero_position = Vector2(rng.randf_range(-22, 22), rng.randf_range(-4, 4))
		battle._stealth_left = 1.0 if seed_number % 3 == 0 else 0.0
		for index: int in range(52):
			var kind: String = "boss" if index == 0 else ("ranged" if index % 2 else "melee")
			var unit: Dictionary = troop(battle, Vector2(rng.randf_range(-30, 30), rng.randf_range(-5, 5)), index % 2, kind)
			unit.hp = 0.0 if index % 13 == 0 else 10000.0
			unit["invulnerable"] = index % 11 == 0
		check_targets(battle, "Nearest target, buildings, immunity, hero and tower preference match reference seed %d" % seed_number)
		battle.units[1].hp = 0.0
		check_targets(battle, "Destroying outer tower unlocks inner target seed %d" % seed_number)
	var battle = empty_battle()
	var actor: Dictionary = troop(battle, Vector2.ZERO)
	var first: Dictionary = troop(battle, Vector2(1, 0), 1)
	var second: Dictionary = troop(battle, Vector2(-1, 0), 1)
	for index: int in range(25):
		troop(battle, Vector2(20 + index * 0.1, 4), 0)
	battle._begin_unit_queries()
	check(target_id(battle, actor) == int(first.id), "Equal-distance targets use array order, including across cells")
	battle._end_unit_queries()
	battle.units[1] = second
	battle.units[2] = first
	battle._begin_unit_queries()
	check(target_id(battle, actor) == int(second.id), "Reordered array ties follow new order rather than IDs or bucket order")
	battle._end_unit_queries()
	first.position = Vector2(10, 0)
	second.position = Vector2(-10, 0)
	check_targets(battle, "No nearby target still pursues exact nearest distant enemy")

func _test_live_changes() -> void:
	var battle = empty_battle()
	var actor: Dictionary = troop(battle, Vector2.ZERO)
	var moving: Dictionary = troop(battle, Vector2(8, 0), 1)
	var other: Dictionary = troop(battle, Vector2(4, 0), 1)
	for index: int in range(25):
		troop(battle, Vector2(-20, index * 0.05), 0)
	battle._begin_unit_queries()
	check(target_id(battle, actor) == int(other.id), "Initial far target is found outside local query")
	battle._move_unit(moving, Vector2(0.25, 0), 4.0)
	check(target_id(battle, actor) == int(moving.id), "Moving across grid cells updates queries within the same pass")
	moving.hp = 0.0
	check(target_id(battle, actor) == int(other.id), "Death immediately stops selection without waiting for grid rebuild")
	var spawned: Dictionary = troop(battle, Vector2(0.5, 0), 1)
	check(target_id(battle, actor) == int(spawned.id) and battle._find(int(spawned.id)) == spawned, "Mid-pass spawn enters target and ID lookup immediately")
	var outer: Dictionary = battle._spawn("tower", 1, Vector2(10, 0), 1200, 0, 1.2, 7)
	outer.tier = 0
	var inner: Dictionary = battle._spawn("tower", 1, Vector2(1, 0), 1200, 0, 1.2, 7)
	inner.tier = 1
	spawned.hp = 0.0
	other.hp = 0.0
	check(target_id(battle, actor) == int(outer.id), "New protected inner tower stays excluded")
	outer.hp = 0.0
	check(target_id(battle, actor) == int(inner.id), "Outer death unlocks inner tower in the same pass")
	battle._end_unit_queries()
	battle._cleanup_dead()
	check_targets(battle, "Compaction after deaths rebuilds shifted grid indices")
	inner.position = Vector2(15, 4)
	other.hp = 10000.0
	battle.units.append(other)
	check(target_id(battle, actor) == int(other.id), "Public dictionary edits outside a pass are visible immediately")
	check_targets(battle, "New pass sees direct external position and membership edits")
	battle.restart()
	check(not battle._queries_active, "Restart releases transient query scope")
	check_targets(battle, "Restart removes old index entries and restores initial wave")

func _same_positions(battle, old) -> bool:
	if battle.units.size() != old.units.size() or not battle.hero_position.is_equal_approx(old.hero_position):
		return false
	for index: int in range(battle.units.size()):
		if not Vector2(battle.units[index].position).is_equal_approx(old.units[index].position):
			return false
	return battle._motion_request == old._motion_request

func _test_push_enters_new_cell() -> void:
	var battle = empty_battle()
	troop(battle, Vector2(1.34, 0))
	troop(battle, Vector2(1.24, 0))
	var later: Dictionary = troop(battle, Vector2(2.05, 0))
	for index: int in range(25):
		troop(battle, Vector2(-20 + index * 0.7, 4))
	var old = reference(battle)
	battle._separate_units()
	old._separate_units()
	check(_same_positions(battle, old) and float(later.position.x) > 2.05, "A push crossing a query boundary discovers the later pair in original order")

func _test_separation_reference() -> void:
	for seed_number: int in range(24):
		var rng := RandomNumberGenerator.new()
		rng.seed = 9100 + seed_number
		var battle = Battle.new()
		battle.hero_position = Vector2(8.3, 0) if seed_number % 3 == 0 else Vector2.ZERO
		battle.protection_left = 1.0 if seed_number % 5 == 0 else 0.0
		var center: Vector2 = Vector2(9, 0) if seed_number % 3 == 0 else Vector2.ZERO
		for index: int in range(8 if seed_number < 12 else 52):
			var kind: String = "boss" if index == seed_number % 8 else ("ranged" if index % 2 else "melee")
			var point: Vector2 = center + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2))
			if index < 3:
				point = center # exact-center overlap must stay finite
			var unit: Dictionary = troop(battle, point, index % 2, kind)
			unit.hp = 0.0 if index % 17 == 0 else 10000.0
		var old = reference(battle)
		var same: bool = true
		for frame: int in range(12):
			battle._separate_units()
			old._separate_units()
			same = same and _same_positions(battle, old)
		check(same, "Sequential crowd, hero, Boss and building separation matches old solver seed %d" % seed_number)
		check(not battle._queries_active, "Separation never leaves a live cache across external edits")

func _test_step_reference() -> void:
	var battle = Battle.new()
	battle.hero_position = Vector2(-18, 3)
	battle.auto_attack_enabled = false
	battle._wave_left = 0.0 # first step exercises spawn before the query scope
	for index: int in range(36):
		var unit: Dictionary = troop(battle, Vector2(-1.2 + index % 6 * 0.48, -1.2 + index / 6 * 0.48), index % 2, "ranged" if index % 3 == 0 else "melee")
		unit.hp = 15.0 if index % 7 == 0 else 10000.0
	var old = reference(battle)
	var same: bool = true
	var initial_units: int = battle.units.size()
	var removed_dead: bool = false
	for frame: int in range(150):
		battle.step(1.0 / 60, battle.hero_position, Vector2.RIGHT, false, false)
		old.step(1.0 / 60, old.hero_position, Vector2.RIGHT, false, false)
		if frame == 0:
			check(battle.units.size() == initial_units + 8, "Full-step fixture actually adds a new wave before indexing")
		removed_dead = removed_dead or battle.units.size() < initial_units + 8
		var frame_same: bool = _same_positions(battle, old) and battle.events == old.events
		for index: int in range(mini(battle.units.size(), old.units.size())):
			frame_same = frame_same and is_equal_approx(float(battle.units[index].hp), float(old.units[index].hp)) and battle.units[index].target == old.units[index].target
		if same and not frame_same:
			print("First step mismatch frame=", frame, " positions_equal=", _same_positions(battle, old), " events_equal=", battle.events == old.events)
		same = same and frame_same
		battle.events.clear()
		old.events.clear()
	check(same, "Multi-step movement, attacks, death, cleanup and wave spawns match the brute-force reference")
	check(removed_dead, "Full-step fixture actually removes killed troops and shifts indices")
	check_targets(battle, "Targets remain correct after the multi-step simulation")
