extends SceneTree
## Troops yield to the player without weakening map, Boss or skill collisions.

const Battle = preload("res://scripts/combat/pve_battle.gd")

class Arena extends Battle:
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_crowd_cannot_push()
	_test_auto_attack_in_crowd()
	_test_player_movement()
	_test_walls_and_buildings()
	_test_core_circuits()
	_test_boss_and_skills()
	print("Crowd collision: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func arena(mobility: String = "flying_kick") -> Arena:
	var battle := Arena.new(1, "warrior", {"mobility": mobility})
	battle.hero_position = Vector2.ZERO
	for unit: Dictionary in battle.units:
		unit.cooldown = 10000.0
	return battle

func troop(battle: Arena, point: Vector2, team: int = 0) -> Dictionary:
	var unit: Dictionary = battle._spawn("melee", team, point, 10000.0, 0.0, 0.32, 0.9)
	unit.cooldown = 10000.0
	return unit

func _test_crowd_cannot_push() -> void:
	for team: int in [0, 1]:
		var battle: Arena = arena()
		var troops: Array[Dictionary] = []
		for index: int in range(30):
			var point: Vector2 = Vector2(-0.4 - float(index / 6) * 0.45, float(index % 6) * 0.25 - 0.625)
			troops.append(troop(battle, point, team))
		var stationary: bool = true
		var no_forced_motion: bool = true
		for frame: int in range(360):
			battle._step_units(1.0 / 60.0)
			battle._separate_units()
			stationary = stationary and battle.hero_position == Vector2.ZERO
			no_forced_motion = no_forced_motion and battle.take_motion_request().is_empty()
		check(stationary, "Thirty team %d troops cannot carry a stationary hero" % team)
		check(no_forced_motion, "Troop separation never requests a forced player move or stop")
		var clear_hero: bool = true
		var finite: bool = true
		for unit: Dictionary in troops:
			finite = finite and Vector2(unit.position).is_finite()
			clear_hero = clear_hero and Vector2(unit.position).length() >= 0.7199
		check(clear_hero and finite, "Crowd remains finite and clears the hero body")
		var closest: float = INF
		for index: int in range(troops.size()):
			for other_index: int in range(index + 1, troops.size()):
				closest = minf(closest, Vector2(troops[index].position).distance_to(troops[other_index].position))
		check(closest > 0.45, "Crowd still separates soldiers instead of stacking them")

func _test_player_movement() -> void:
	var battle: Arena = arena()
	var unit: Dictionary = troop(battle, Vector2(0.4, 0))
	var accepted: bool = true
	for frame: int in range(90):
		var requested: Vector2 = Vector2(float(frame + 1) * 0.04, 0)
		battle.hero_position = requested
		battle._separate_units()
		accepted = accepted and battle.hero_position.is_equal_approx(requested) and battle.take_motion_request().is_empty()
	check(accepted, "Player walking through a troop keeps the requested position without a crowd stop")
	check(Vector2(unit.position).distance_to(battle.hero_position) >= 0.7199, "Troop yields in the direction of player movement")
	unit.position = battle.hero_position
	battle._separate_units()
	check(Vector2(unit.position).is_finite() and Vector2(unit.position).distance_to(battle.hero_position) >= 0.7199, "Exact center overlap has a finite escape direction")

func _test_auto_attack_in_crowd() -> void:
	var battle: Arena = arena()
	battle.stats.crit = 0.0
	var enemies: Array[Dictionary] = []
	for index: int in range(16):
		troop(battle, Vector2(-0.4 - float(index / 4) * 0.4, float(index % 4) * 0.3 - 0.45))
		enemies.append(troop(battle, Vector2(0.4 + float(index / 4) * 0.4, float(index % 4) * 0.3 - 0.45), 1))
	var anchored: bool = true
	for frame: int in range(240):
		battle.step(1.0 / 60.0, battle.hero_position, Vector2.RIGHT, false, false)
		anchored = anchored and battle.hero_position == Vector2.ZERO and battle.take_motion_request().is_empty()
	var damage: float = 0.0
	for unit: Dictionary in enemies:
		damage += 10000.0 - float(unit.hp)
	check(anchored, "Automatic attacks amid both waves cannot cause crowd-driven player movement")
	check(damage > 0.0, "Stationary hero really auto-attacks nearby enemies amid both waves")

func _test_walls_and_buildings() -> void:
	var bounds: Rect2 = LaneDefinition.DEFAULT_WALK_BOUNDS.grow(-0.4)
	for point: Vector2 in [bounds.end, bounds.position, Vector2(8.3, 0), Vector2(11.7, 0)]:
		var battle: Arena = arena()
		battle.hero_position = point
		var troops: Array[Dictionary] = []
		for index: int in range(8):
			troops.append(troop(battle, point + Vector2.from_angle(float(index) * TAU / 8.0) * 0.25))
		for frame: int in range(90):
			battle._separate_units()
		check(battle.hero_position.is_equal_approx(point) and battle.take_motion_request().is_empty(), "Crowd cannot squeeze hero at wall or tower: " + str(point))
		var legal: bool = true
		for unit: Dictionary in troops:
			legal = legal and Vector2(unit.position).distance_to(point) >= 0.7199
			legal = legal and battle._clamp_point(unit.position, float(unit.radius)).is_equal_approx(unit.position)
			for building: Dictionary in battle.units:
				if building.kind in ["tower", "core"]:
					legal = legal and Vector2(unit.position).distance_to(building.position) >= float(unit.radius) + float(building.radius) - 0.0001
		check(legal, "Troops slide to legal spaces outside hero, buildings and lane boundary: " + str(point))
	var battle: Arena = arena()
	battle.hero_position = Vector2(10, 0)
	battle._separate_units()
	check(battle.hero_position.distance_to(Vector2(10, 0)) >= 1.6 and not battle.take_motion_request().is_empty(), "Solid buildings still correct an illegal hero position")

func _test_core_circuits() -> void:
	var lane: LaneDefinition = LaneDefinition.new()
	for player_radius: float in [0.4, 0.8]:
		var settings: PrototypeSettings = PrototypeSettings.new()
		settings.player_radius = player_radius
		for core: Vector2 in [lane.core_position, lane.enemy_core_position]:
			for direction: float in [-1.0, 1.0]:
				var movement: PrototypeMovement = PrototypeMovement.new(settings, lane)
				var battle: Arena = arena()
				battle._spawn("core", 1, lane.enemy_core_position, 3500.0, 0.0, 1.55, 0.0)
				movement.position = core + Vector2(3.2, 0)
				var completed: bool = true
				for waypoint: int in range(1, 97):
					var destination: Vector2 = core + Vector2.from_angle(direction * TAU * waypoint / 96.0) * 3.2
					for frame: int in range(60):
						if movement.position.distance_to(destination) < 0.08:
							break
						movement.step((destination - movement.position) * 5.0, 1.0 / 60.0)
						# Actual combat corrections must accept the full rear passage too.
						var corrected: Vector2 = battle._project_out_of_buildings(battle._clamp_point(movement.position, player_radius), player_radius)
						completed = completed and corrected.is_equal_approx(movement.position)
						completed = completed and movement.position.distance_to(core) >= 1.55 + player_radius
					completed = completed and movement.position.distance_to(destination) < 0.08
				check(completed, "Full core circuit stays clear in both directions, core=%s radius=%s direction=%s" % [core, player_radius, direction])
	var blink: Arena = arena("flash")
	blink.hero_position = Vector2(-31.5, 2.8)
	var preview: Vector2 = blink.preview_position(Vector2.LEFT)
	check(preview.x < -35.0 and blink.cast("mobility", Vector2.LEFT), "Blink can enter the passage behind the friendly core")
	check(blink.hero_position.is_equal_approx(preview), "Rear-passage blink matches its preview")

func _test_boss_and_skills() -> void:
	var battle: Arena = arena()
	var boss: Dictionary = battle._spawn("boss", 1, Vector2(0.5, 0), 10000.0, 0.0, 1.2, 2.0)
	battle._separate_units()
	check(battle.hero_position.distance_to(boss.position) >= 1.5999 and not battle.take_motion_request().is_empty(), "Boss body remains solid")
	battle = arena()
	var victim: Dictionary = troop(battle, Vector2(2, 0), 1)
	var old_position: Vector2 = victim.position
	check(battle.cast("mobility", Vector2.RIGHT), "Flying kick is accepted through ordinary troops")
	check(Vector2(victim.position).distance_to(old_position) > 0.9, "Flying kick still applies its explicit knockback")
	var endpoint: Vector2 = battle.hero_position
	battle.take_motion_request()
	battle._separate_units()
	check(battle.hero_position.is_equal_approx(endpoint), "Post-dash troop correction cannot displace the accepted endpoint")
	battle = arena("flash")
	# Test an occupied destination at the current skill range. Keeping the hero
	# at zero assumed a 4m blink; a 10m blink instead hits the distant outer tower.
	var landing: Vector2 = Vector2(4, 0)
	battle.hero_position = landing - Vector2.RIGHT * float(battle.effective_skill("mobility").range)
	var occupant: Dictionary = troop(battle, landing, 1)
	var preview: Vector2 = battle.preview_position(Vector2.RIGHT)
	check(preview.x < landing.x and preview.distance_to(landing) >= 0.4 + float(occupant.radius) and battle.cast("mobility", Vector2.RIGHT), "Teleport shortens an occupied landing enough to clear both collision radii")
	check(battle.hero_position.is_equal_approx(preview), "Teleport destination still matches the preview")
	battle = arena("leap_strike")
	troop(battle, Vector2(1.5, 0), 1)
	check(battle.cast("mobility", Vector2.RIGHT), "Leap starts through ordinary troops")
	battle.take_motion_request()
	battle._step_mobility(0.175)
	var midair: Vector2 = battle.hero_position
	battle._separate_units()
	check(midair.is_equal_approx(Vector2(1.5, 0)) and battle.hero_position.is_equal_approx(midair), "Troops cannot alter an airborne leap path")
