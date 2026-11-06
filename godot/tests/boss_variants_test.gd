extends SceneTree
## Enemy-only boss rotation, real hazards, phase changes, lifecycle and model binding.

const Bosses = preload("res://scripts/combat/battle_boss_catalog.gd")
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func near(a: float, b: float) -> bool:
	return absf(a - b) <= maxf(0.0001, absf(b) * 0.00001)

func arena(floor_value: int = 2) -> PveBattle:
	var battle := PveBattle.new(floor_value)
	battle.auto_attack_enabled = false
	battle.units.assign(battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind == "core"))
	battle.hero_position = Vector2.ZERO
	battle.elapsed = 60.0
	battle._step_boss_spawn(0.01)
	battle._step_boss_spawn(1.01)
	battle._find_kind("boss").position = Vector2(5, 0)
	battle._find_kind("boss").facing = Vector2.LEFT
	battle._boss_skill_left = 1000.0
	battle._wave_left = 1000.0
	battle.warnings.clear()
	battle.consume_events()
	return battle

func tick(battle: PveBattle, delta: float) -> void:
	battle.step(delta, battle.hero_position, Vector2.RIGHT, false, false)
	battle.take_motion_request()

func _run() -> void:
	_test_rotation()
	_test_basic_and_interception()
	_test_fan()
	_test_trap_and_lifecycle()
	_test_recoil()
	await _test_models_and_hazards()
	print("Boss variants: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_rotation() -> void:
	for floor_value: int in range(1, 11):
		var expected: String = Bosses.WARLORD if floor_value % 2 == 1 else Bosses.ARBALIST
		var battle := PveBattle.new(floor_value)
		check(battle.snapshot().boss_id == expected and not str(battle.snapshot().boss_name).is_empty(), "Floor has a named stable enemy Boss before appearing")
		battle = arena(floor_value)
		var boss: Dictionary = battle._find_kind("boss")
		var definition: Dictionary = Bosses.definition(expected)
		check(boss.boss_id == expected and near(boss.max_hp, float(definition.health) * pow(1.17, floor_value - 1)) and near(boss.attack, float(definition.attack) * pow(1.17, floor_value - 1)), "Both Boss types scale health and attack exactly once")
		battle.restart(floor_value)
		check(battle.snapshot().boss_id == expected and battle.boss_runtime.bolts.is_empty() and battle.boss_runtime.traps.is_empty(), "Retry preserves the selected Boss and clears hazards")
	var copy: Dictionary = Bosses.definition(Bosses.ARBALIST)
	copy.health = 1.0
	check(near(Bosses.definition(Bosses.ARBALIST).health, 6800.0), "Boss definitions remain immutable")

func _test_basic_and_interception() -> void:
	var battle := arena()
	var boss: Dictionary = battle._find_kind("boss")
	var hp: float = battle.hero_hp
	tick(battle, 0.01)
	check(near(boss.windup, 0.5) and near(boss.cooldown, 1.8), "Arbalist uses a ranged windup and independent attack interval")
	tick(battle, 0.5)
	check(near(battle.hero_hp, hp) and battle.boss_runtime.bolts.size() == 1, "Basic attack releases a real bolt without instant damage")
	tick(battle, 0.25)
	check(near(battle.hero_hp, hp), "Distant basic bolt can still be dodged while in flight")
	tick(battle, 0.4)
	var expected: float = float(boss.attack) * 100.0 / (100.0 + float(battle.stats.armor))
	check(near(hp - battle.hero_hp, expected), "Basic bolt applies exactly its scaled damage on contact")
	battle = arena()
	boss = battle._find_kind("boss")
	var friendly: Dictionary = battle._spawn("melee", 0, Vector2(2.5, 0), 10000.0, 0.0, 0.32, 0.1)
	friendly.stun_until = 1000.0
	battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 90.0)
	hp = battle.hero_hp
	tick(battle, 1.0)
	check(near(friendly.hp, 9910.0) and near(battle.hero_hp, hp), "Friendly minion intercepts a bolt before it reaches the hero")

func _test_fan() -> void:
	for second_phase: bool in [false, true]:
		var battle := arena()
		var boss: Dictionary = battle._find_kind("boss")
		if second_phase:
			boss.hp = float(boss.max_hp) * 0.5
		battle._boss_skill_left = 0.0
		battle._step_boss(boss, 0.01)
		check(battle.warnings.size() == 1 and battle.warnings[0].kind == "fan" and int(battle.warnings[0].count) == (5 if second_phase else 3), "Fan warning exposes the phase's actual three or five shot directions")
		var hp: float = battle.hero_hp
		battle._step_warnings(0.99)
		check(near(battle.hero_hp, hp) and battle.boss_runtime.bolts.is_empty(), "Fan warning cannot deal early damage")
		battle._step_warnings(0.02)
		check(battle.boss_runtime.bolts.size() == (5 if second_phase else 3), "Fan warning releases its visible projectile count")
		battle.boss_runtime.bolts.clear()
		boss.position = Vector2(1.6, 0)
		battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0, 5)
		battle.elapsed += 0.15
		battle.boss_runtime.step(battle, 0.15)
		check(near(hp - battle.hero_hp, 70.0 * 100.0 / (100.0 + float(battle.stats.armor))), "Overlapping fan arrows hit one target once per volley")

func _test_trap_and_lifecycle() -> void:
	var battle := arena()
	var boss: Dictionary = battle._find_kind("boss")
	battle._boss_skill_index = 1
	battle._boss_skill_left = 0.0
	battle._step_boss(boss, 0.01)
	check(battle.warnings[0].effect == "boss_trap" and Vector2(battle.warnings[0].position) == battle.hero_position, "Trap locks the hero position when its warning begins")
	var hp: float = battle.hero_hp
	battle._step_warnings(0.99)
	check(battle.boss_runtime.traps.is_empty() and near(battle.hero_hp, hp), "Trap remains harmless throughout its warning")
	battle._step_warnings(0.02)
	check(battle.boss_runtime.traps.size() == 1, "Finished trap warning arms a persistent trap")
	battle.boss_runtime.step(battle, 0.01)
	check(battle.hero_hp < hp and near(battle.boss_runtime.hero_slow_left, 2.0) and near(battle.hero_move_speed_multiplier(), 0.7), "Triggered trap deals damage and slows actual movement thirty percent for two seconds")
	hp = battle.hero_hp
	battle.boss_runtime.step(battle, 0.5)
	check(near(battle.hero_hp, hp) and battle.boss_runtime.traps.is_empty(), "Triggered trap cannot deal repeated damage")
	battle.boss_runtime.fire(battle, boss, Vector2.UP, 70.0)
	var state: Dictionary = battle.snapshot()
	battle.draft_options.assign([BattleCatalog.cards()[0]])
	tick(battle, 10.0)
	check(near(battle.elapsed, state.elapsed) and near(battle.boss_runtime.hero_slow_left, 1.5) and battle.snapshot().boss_projectiles == state.boss_projectiles, "Upgrade pause freezes slow time and hostile bolts")
	battle.draft_options.clear()
	battle.boss_runtime.step(battle, 1.51)
	check(near(battle.hero_move_speed_multiplier(), 1.0), "Trap slow expires back to the hero's original speed")
	battle.boss_runtime.arm_trap(battle, {"source_id": boss.id, "position": Vector2(0, 4), "radius": 1.1, "damage": 120.0})
	battle.elapsed += 6.01
	battle.boss_runtime.step(battle, 6.01)
	check(battle.boss_runtime.traps.is_empty(), "Untriggered traps expire after six seconds")
	battle.boss_runtime.fire(battle, boss, Vector2.UP, 70.0)
	battle.boss_runtime.arm_trap(battle, {"source_id": boss.id, "position": Vector2(0, 4), "radius": 1.1, "damage": 120.0})
	battle._damage_unit(boss, 1000000.0, true)
	check(battle.boss_state == "defeated" and battle.boss_runtime.bolts.is_empty() and battle.boss_runtime.traps.is_empty(), "Defeating the Boss removes live projectiles and traps")
	battle = arena()
	boss = battle._find_kind("boss")
	battle.boss_runtime.fire(battle, boss, Vector2.UP, 70.0)
	battle.elapsed = PveBattle.LIMIT - 0.01
	tick(battle, 0.02)
	check(battle.result == "timeout" and battle.boss_runtime.bolts.is_empty(), "Challenge timeout clears hostile hazards")

func _test_recoil() -> void:
	var battle := arena()
	var boss: Dictionary = battle._find_kind("boss")
	battle.boss_phase = 2
	var origin: Vector2 = boss.position
	battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0)
	check(battle.boss_runtime.is_recoiling(boss), "Second phase shots begin recoil")
	battle.boss_runtime.advance_recoil(battle, boss, 0.06)
	var first: float = Vector2(boss.position).distance_to(origin)
	check(first > 0.25 and first < 0.45, "Recoil gives a short fast kick without teleporting")
	battle.boss_runtime.advance_recoil(battle, boss, 0.06)
	check(Vector2(boss.position).distance_to(origin) - first < first, "Recoil slows down as the kick settles")
	battle.boss_runtime.advance_recoil(battle, boss, 0.06)
	check(not battle.boss_runtime.is_recoiling(boss) and near(Vector2(boss.position).distance_to(origin), 0.45), "Recoil finishes after 0.18 seconds at its short backward offset")
	check(near(boss.position.y, origin.y) and boss.position.x > origin.x and boss.facing == Vector2.LEFT, "Leftward firing recoils rightward without turning or side drift")
	check(battle.walk_bounds.has_point(boss.position), "Recoil stays inside the walkable map")
	for index: int in range(24):
		battle._spawn("melee", index % 2, Vector2(-20 + index, 3), 1000.0, 0.0, 0.32, 0.1)
	battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0)
	battle._step_units(0.12)
	var cell_units: Array = battle._unit_grid.query_cells(battle._unit_grid.bounds(boss.position, 0.1))
	check(cell_units.has(battle.units.find(boss)), "Recoil updates the spatial grid in a crowded wave")
	for direction: Vector2 in [Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		battle = arena()
		boss = battle._find_kind("boss")
		battle.boss_phase = 2
		origin = boss.position
		battle.boss_runtime.fire(battle, boss, direction, 70.0)
		battle.boss_runtime.advance_recoil(battle, boss, 0.18)
		check((Vector2(boss.position) - origin).is_equal_approx(-direction * 0.45) and boss.facing == direction, "Recoil follows the opposite of each shot direction and preserves aiming")
	battle = arena()
	boss = battle._find_kind("boss")
	battle.boss_phase = 2
	boss.position = Vector2(battle.walk_bounds.end.x - float(boss.radius) - 0.05, 0)
	origin = boss.position
	battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0)
	battle.boss_runtime.advance_recoil(battle, boss, 0.18)
	check(boss.position.x >= origin.x and boss.position.x <= battle.walk_bounds.end.x - float(boss.radius) and near(boss.position.y, origin.y), "Map edge shortens recoil without producing sideways motion")
	battle = arena()
	boss = battle._find_kind("boss")
	battle.boss_phase = 2
	var tower: Dictionary = battle._spawn("tower", 1, Vector2(8, 0), 1000.0, 0.0, 1.2, 0.0)
	boss.position = Vector2(5.5, 0)
	origin = boss.position
	battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0)
	battle.boss_runtime.advance_recoil(battle, boss, 0.18)
	check(Vector2(boss.position).distance_to(tower.position) >= float(boss.radius) + float(tower.radius) and near(boss.position.y, origin.y) and boss.position.x >= origin.x, "Tower stops backward recoil without redirecting the Boss sideways")

func _test_models_and_hazards() -> void:
	for floor_value: int in [1, 2]:
		var battle := arena(floor_value)
		var boss: Dictionary = battle._find_kind("boss")
		var view := BattleView.new()
		view.visual_style = "fresh_adventure"
		root.add_child(view)
		view.set_process(false)
		view.vfx.set_process(false)
		view.sync(battle.snapshot())
		var model: KayKitBattleUnit = view.bodies[int(boss.id)].get_node("Model")
		check(model.character.scene_file_path.ends_with("Skeleton_Warrior.glb" if floor_value == 1 else "Skeleton_Rogue.glb"), "Boss uses the selected enemy skeleton instead of a profession character")
		model.play_attack(0.5)
		check(model.animation_player.current_animation == ("2H_Melee_Attack_Chop" if floor_value == 1 else "1H_Ranged_Shoot"), "Boss model plays its own sword or crossbow animation")
		if floor_value == 2:
			battle.boss_runtime.fire(battle, boss, Vector2.LEFT, 70.0, 3)
			battle.boss_runtime.arm_trap(battle, {"source_id": boss.id, "position": Vector2(2, 3), "radius": 1.1, "damage": 120.0})
			view.sync(battle.snapshot())
			check(view.vfx.boss_hazards.bolts.size() == 3 and view.vfx.boss_hazards.traps.size() == 1, "All authoritative arrows and traps have visible models")
			var hp: float = battle.hero_hp
			view.vfx.advance(2.0)
			check(near(battle.hero_hp, hp), "Advancing visuals cannot cause hazard damage")
			battle.restart(2)
			view.sync(battle.snapshot())
			check(view.vfx.boss_hazards.bolts.is_empty() and view.vfx.boss_hazards.traps.is_empty(), "Retry snapshot removes all hazard models")
		view.clear()
		view.queue_free()
		await process_frame
