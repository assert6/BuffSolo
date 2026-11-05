extends SceneTree

const Battle = preload("res://scripts/combat/pve_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")

class Arena extends Battle:
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	_test_catalog_and_collision()
	_test_shadow_step()
	_test_leap()
	_test_veil()
	_test_lifecycle()
	print("Mobility skills: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func near(actual: float, expected: float) -> bool:
	return absf(actual - expected) < maxf(0.00001, absf(expected) * 0.00001)

func arena(id: String) -> Arena:
	var battle := Arena.new(1, "warrior", {"buff": "shield", "mobility": id})
	battle.auto_attack_enabled = false # Isolate explicit skill/passive damage from idle auto-attacks.
	battle.stats.crit = 0.0
	for unit: Dictionary in battle.units:
		unit.cooldown = 1000.0
	return battle

func target(battle: Arena, point: Vector2, kind: String = "melee", team: int = 1) -> Dictionary:
	var unit: Dictionary = battle._spawn(kind, team, point, 10000.0, 50.0, 1.2 if kind == "boss" else 0.32, 20.0)
	unit.cooldown = 1000.0
	return unit

func tick(battle: Arena, delta: float, moving: bool = false, attack: bool = false) -> void:
	battle.step(delta, battle.hero_position, Vector2.RIGHT, moving, attack)
	battle.take_motion_request()

func events_of(battle: Arena, kind: String, visual: String = "") -> Array:
	return battle.events.filter(func(event: Dictionary) -> bool: return event.kind == kind and (visual.is_empty() or event.get("visual", "") == visual))

func _test_catalog_and_collision() -> void:
	var expected: Dictionary = {"flash": [4.0, 10.0], "shadow_step": [3.0, 12.0], "leap_strike": [3.0, 10.0], "shadow_veil": [4.0, 9.0]}
	for id: String in expected:
		var definition: Dictionary = Catalog.skill(id)
		check(definition.slot == "mobility" and definition.visual == id and near(definition.range, expected[id][0]) and near(definition.cooldown, expected[id][1]), id + " uses the confirmed range, cooldown and independent visual")
		var battle: Arena = arena(id)
		check(battle.loadout.buff == "shield" and battle.loadout.mobility == id, id + " can be selected independently from a buff")
		var preview: Vector2 = battle.preview_position(Vector2.RIGHT)
		var origin: Vector2 = battle.hero_position
		check(near(origin.distance_to(preview), expected[id][0]) and battle.cast("mobility", Vector2.RIGHT), id + " previews and accepts its full unobstructed distance")
		if id == "leap_strike":
			tick(battle, 0.35)
		check(battle.hero_position.is_equal_approx(preview), id + " ends at its previewed point")
		check(near(battle.cooldowns.mobility, expected[id][1] - (0.35 if id == "leap_strike" else 0.0)), id + " starts one cooldown at acceptance")
		battle = arena(id)
		battle.hero_position = Vector2(7.7, 0)
		preview = battle.preview_position(Vector2.RIGHT)
		check(preview.x < 8.4 and preview.x >= 7.7, id + " cannot cross a living tower")
		battle.cast("mobility", Vector2.RIGHT)
		if id == "leap_strike":
			tick(battle, 0.35)
		check(battle.hero_position.is_equal_approx(preview), id + " shortened obstacle endpoint matches preview")
		battle = arena(id)
		battle.hero_position = Vector2(battle.walk_bounds.end.x - 0.4, 0)
		check(not battle.cast("mobility", Vector2.RIGHT) and near(battle.cooldowns.mobility, 0.0), id + " zero legal displacement rejects without spending cooldown")
		battle = arena(id)
		battle.hero_position = Vector2(30.0, 3.0)
		preview = battle.preview_position(Vector2(1, 1))
		check(battle._clamp_point(preview, 0.4).is_equal_approx(preview) and preview.distance_to(battle.hero_position) <= float(definition.range) + 0.0001, id + " diagonal movement remains inside the lane and range")
		check(absf((preview - battle.hero_position).cross(Vector2.ONE)) < 0.0001, id + " boundary shortening preserves the requested direction")
	var flash: Arena = arena("flash")
	var minion: Dictionary = target(flash, Vector2(-3, 0))
	check(flash.preview_position(Vector2.RIGHT).is_equal_approx(Vector2(-1, 0)), "Blink crosses minions along the path")
	minion.position = Vector2(-1, 0)
	var endpoint: Vector2 = flash.preview_position(Vector2.RIGHT)
	check(endpoint.distance_to(minion.position) >= 0.72 and endpoint.x < -1.0, "Blink corrects an occupied endpoint without exceeding its range")
	flash.cast("mobility", Vector2.RIGHT)
	check(flash.hero_position.is_equal_approx(endpoint), "Occupied blink endpoint and preview remain identical")
	var hp: float = flash.hero_hp
	flash._damage_hero(180.0)
	check(near(hp - flash.hero_hp, 100.0), "Flash grants no invulnerability")
	flash = arena("flash")
	flash.hero_facing = Vector2.UP
	check(flash.preview_position(Vector2.ZERO).is_equal_approx(Vector2(-5, -4)), "Tap flash follows the current facing direction")
	flash = arena("flash")
	target(flash, Vector2(-3, 0), "boss")
	check(flash.preview_position(Vector2.RIGHT).is_equal_approx(Vector2(-1, 0)), "Teleport can cross a Boss while keeping a clear landing point")

func _test_shadow_step() -> void:
	var battle: Arena = arena("shadow_step")
	var origin: Vector2 = battle.hero_position
	check(battle.cast("mobility"), "Shadow step accepts its forward first stage")
	battle.take_motion_request()
	var state: Dictionary = battle.snapshot()
	check(state.skill_info.mobility.secondary and near(state.skill_info.mobility.remaining, 2.0) and state.shadow_return.position == origin, "Snapshot exposes the two-second return window and original point")
	check(near(battle.cooldowns.mobility, 12.0), "The first stage starts the twelve-second cooldown")
	tick(battle, 0.4)
	battle.hero_position += Vector2(0.0, 1.0)
	var cooldown: float = battle.cooldowns.mobility
	check(battle.preview_position(Vector2.LEFT).is_equal_approx(origin), "Second-stage preview points to the afterimage regardless of aim")
	check(battle.cast("mobility", Vector2.DOWN) and battle.hero_position.is_equal_approx(origin), "Second stage returns during the active cooldown")
	check(near(battle.cooldowns.mobility, cooldown) and not battle.snapshot().skill_info.mobility.secondary, "Return neither restarts cooldown nor leaves a third stage")
	var casts: Array = events_of(battle, "cast", "shadow_step")
	check(casts.size() == 2 and not casts[0].secondary and casts[1].secondary, "Both stages have one distinct cast event with an explicit secondary flag")
	check(not battle.cast("mobility"), "A consumed return cannot be repeated during cooldown")
	battle = arena("shadow_step")
	battle.cast("mobility")
	battle.take_motion_request()
	var occupied: Dictionary = target(battle, origin)
	var preview: Vector2 = battle.preview_position(Vector2.ZERO)
	check(preview.distance_to(origin) <= 1.5 and preview.distance_to(occupied.position) >= 0.72, "Occupied afterimage corrects to a nearby legal point")
	check(battle.cast("mobility") and battle.hero_position.is_equal_approx(preview), "Return uses the same occupied-point correction as preview")
	battle = arena("shadow_step")
	battle.cast("mobility")
	battle.take_motion_request()
	var blocker: Dictionary = target(battle, origin)
	blocker.radius = 3.0
	var window: float = battle.snapshot().skill_info.mobility.remaining
	check(not battle.cast("mobility") and near(battle.snapshot().skill_info.mobility.remaining, window), "No nearby legal return point rejects without consuming the window")
	blocker.hp = 0.0
	check(battle.cast("mobility"), "Return can be retried after the obstruction clears within its window")
	battle = arena("shadow_step")
	battle.cast("mobility")
	battle.take_motion_request()
	tick(battle, 1.999)
	check(battle.snapshot().skill_info.mobility.secondary, "Return is available immediately before two seconds")
	tick(battle, 0.001)
	check(not battle.snapshot().skill_info.mobility.secondary and not battle.cast("mobility") and near(battle.cooldowns.mobility, 10.0), "Return expires exactly at two seconds while the initial cooldown continues")
	battle = arena("shadow_step")
	battle.cast("mobility")
	battle.take_motion_request()
	battle.apply_hero_root(0.5)
	check(not battle.cast("mobility") and battle.snapshot().skill_info.mobility.secondary, "Root blocks return without consuming the remaining opportunity")
	tick(battle, 0.5)
	check(battle.cast("mobility"), "Return becomes legal when root ends before the window expires")

func _test_leap() -> void:
	var battle: Arena = arena("leap_strike")
	var origin: Vector2 = battle.hero_position
	var endpoint: Vector2 = battle.preview_position(Vector2.RIGHT)
	var minion: Dictionary = target(battle, endpoint + Vector2(0, 1.2))
	var boss: Dictionary = target(battle, endpoint + Vector2(0, -2.0), "boss")
	var hp: float = float(minion.hp)
	check(battle.cast("mobility", Vector2.RIGHT) and battle.hero_position == origin, "Leap starts travel instead of teleporting or applying immediate control")
	check(events_of(battle, "mobility_start", "leap_strike").size() == 1 and events_of(battle, "cast", "leap_strike").is_empty(), "Leap emits a launch event and defers its landing cast")
	battle.step(0.175, origin + Vector2(10, 0), Vector2.RIGHT, true, true)
	battle.take_motion_request()
	check(battle.hero_position.is_equal_approx(origin.lerp(endpoint, 0.5)) and near(battle.snapshot().mobility_state.progress, 0.5), "Leap follows linear world motion while ignoring external walking")
	check(battle.snapshot().motion_locked and near(minion.stun_left, 0.0) and near(minion.hp, hp), "Midair state locks motion and has no early stun or damage")
	check(not battle.cast("buff") and not battle.cast("damage") and not battle.cast("mobility"), "All new actions are locked during an active leap")
	tick(battle, 0.174)
	check(near(minion.stun_left, 0.0), "Leap control does not occur before the landing boundary")
	tick(battle, 0.001)
	check(battle.hero_position.is_equal_approx(endpoint) and battle.snapshot().mobility_state.is_empty() and not battle.snapshot().motion_locked, "Landing completes the accepted displacement and releases movement")
	check(near(minion.stun_left, 1.0) and near(boss.stun_left, 0.25) and near(minion.hp, hp), "Landing applies one second of control, Boss tenacity, and zero damage")
	var casts: Array = events_of(battle, "cast", "leap_strike")
	check(casts.size() == 1 and casts[0].phase == "land" and near(casts[0].radius, 2.0), "Exactly one landing event carries the actual two-meter control radius")
	check(int(minion.target) == -1 and near(minion.windup, 0.0), "Stun cancels unit attack windups")
	tick(battle, 0.25)
	check(near(boss.stun_left, 0.0) and near(boss.control_immunity_left, 2.0), "Boss control is followed by two seconds of hard-control immunity")
	battle._apply_unit_stun(boss, 1.0)
	check(near(boss.stun_left, 0.0), "Boss cannot be restunned during its immunity window")
	tick(battle, 0.75)
	check(near(minion.stun_left, 0.0), "Minion stun expires after a full second from landing")
	tick(battle, 1.25)
	battle._apply_unit_stun(boss, 1.0)
	check(near(boss.stun_left, 0.25), "Boss accepts reduced-duration control after immunity ends")
	var tower: Dictionary = battle.units[1]
	battle._apply_unit_stun(tower, 1.0)
	check(near(tower.stun_left, 0.0), "Buildings cannot be stunned")
	for control: String in ["stun", "root", "death"]:
		battle = arena("leap_strike")
		minion = target(battle, Vector2(-2, 1.2))
		battle.cast("mobility")
		tick(battle, 0.1)
		if control == "stun":
			battle.apply_hero_stun(1.0)
		elif control == "root":
			battle.apply_hero_root(1.0)
		else:
			battle._damage_hero(1e9)
		tick(battle, 0.5)
		check(battle.snapshot().mobility_state.is_empty() and events_of(battle, "cast", "leap_strike").is_empty() and near(minion.stun_left, 0.0), control + " interruption cancels travel without a phantom landing stun")
		check(battle.cooldowns.mobility > 9.0, control + " interruption does not refund the accepted cooldown")
	battle = arena("leap_strike")
	battle.apply_hero_stun(1.0)
	check(not battle.cast("mobility") and not battle.cast("damage") and near(battle.cooldowns.mobility, 0.0), "Hard control blocks new actions without spending cooldown")

func _test_veil() -> void:
	var battle: Arena = arena("shadow_veil")
	var origin: Vector2 = battle.hero_position
	check(battle.preview_position(Vector2.ZERO).is_equal_approx(origin + Vector2(-4, 0)), "Tap veil previews retreat opposite the current facing")
	var minion: Dictionary = target(battle, origin + Vector2(1, 0))
	var tower: Dictionary = battle.units[1]
	for unit: Dictionary in [minion, tower]:
		unit.target = 0
		unit.windup = 0.2
	check(battle.cast("mobility") and battle.hero_position.is_equal_approx(origin + Vector2(-4, 0)), "Tap veil retreats four meters before stealth")
	check(near(battle.snapshot().hero_stealth_left, 1.5) and minion.target == -1 and tower.target == -1 and near(minion.windup, 0.0), "Stealth cancels unfinished targeted attacks from both minions and towers")
	check(battle._unit_target(minion).get("id", -1) != 0 and battle._unit_target(tower).get("id", -1) != 0 and battle._target_state(0).is_empty(), "Hidden hero cannot be newly targeted or resolve as a locked single target")
	var hp: float = battle.hero_hp
	battle.warnings.append({"id": 9999, "kind": "circle", "position": battle.hero_position, "direction": Vector2.RIGHT, "radius": 2.0, "angle": 360.0, "remaining": 0.1, "duration": 0.1, "effect": "sweep", "damage": 180.0})
	tick(battle, 0.1)
	check(near(hp - battle.hero_hp, 100.0) and near(battle.snapshot().hero_stealth_left, 0.0), "Area damage still hits the hidden hero and breaks stealth")
	battle = arena("shadow_veil")
	check(battle.preview_position(Vector2.UP).is_equal_approx(Vector2(-5, -4)), "Explicit drag direction overrides veil's backward tap direction")
	battle.cast("mobility", Vector2.UP)
	check(battle.hero_position.is_equal_approx(Vector2(-5, -4)), "Dragged veil uses the same direction as its preview")
	check(battle.cast("buff") and near(battle.snapshot().hero_stealth_left, 0.0), "Casting an accepted buff breaks stealth")
	battle = arena("shadow_veil")
	battle.cast("mobility")
	battle.take_motion_request()
	minion = target(battle, battle.hero_position + Vector2(1.2, 0))
	battle.step(0.001, battle.hero_position, Vector2.RIGHT, false, true)
	check(near(battle.snapshot().hero_stealth_left, 0.0) and events_of(battle, "attack_start").size() == 1, "Beginning a basic attack breaks stealth before impact")
	battle = arena("shadow_veil")
	battle.cast("mobility")
	battle.take_motion_request()
	tick(battle, 1.499)
	check(battle.snapshot().hero_stealth_left > 0.0, "Stealth lasts immediately before one and a half seconds")
	tick(battle, 0.001)
	check(near(battle.snapshot().hero_stealth_left, 0.0) and not battle._target_state(0).is_empty(), "Stealth expiration restores targetability at its exact duration")
	battle = arena("shadow_veil")
	battle.cast("buff")
	battle.cast("mobility")
	battle._damage_hero(18.0)
	check(near(battle.hero_hp, battle.max_hp) and near(battle.snapshot().hero_stealth_left, 0.0), "Effective enemy shield damage also breaks stealth without granting invulnerability")

func _test_lifecycle() -> void:
	for id: String in ["flash", "shadow_step", "leap_strike", "shadow_veil"]:
		var battle: Arena = arena(id)
		battle.cast("mobility", Vector2.RIGHT)
		battle.take_motion_request()
		battle.draft_options.assign([{"id": "pause"}])
		var before: Dictionary = battle.snapshot()
		tick(battle, 5.0)
		var after: Dictionary = battle.snapshot()
		check(after.mobility_state == before.mobility_state and after.shadow_return == before.shadow_return and near(after.hero_stealth_left, before.hero_stealth_left) and near(battle.cooldowns.mobility, before.skill_info.mobility.cooldown), id + " pause freezes travel, return window, stealth and cooldown together")
		battle.draft_options.clear()
		battle._damage_hero(1e9)
		after = battle.snapshot()
		check(after.mobility_state.is_empty() and after.shadow_return.is_empty() and near(after.hero_stealth_left, 0.0), id + " death clears all mobility runtime state")
		battle.restart(2)
		after = battle.snapshot()
		check(battle.loadout.mobility == id and battle.loadout.buff == "shield" and after.mobility_state.is_empty() and after.shadow_return.is_empty() and near(after.hero_stealth_left, 0.0) and near(battle.cooldowns.mobility, 0.0), id + " retry retains both selections without stale transient state")
		battle.cast("mobility", Vector2.RIGHT)
		battle.elapsed = 299.99
		tick(battle, 0.02)
		after = battle.snapshot()
		check(battle.result == "timeout" and after.mobility_state.is_empty() and after.shadow_return.is_empty() and near(after.hero_stealth_left, 0.0), id + " timeout clears mobility visuals and return opportunities")
	var battle: Arena = arena("shadow_step")
	battle.modifiers.counts = {"mobility_haste": 1}
	battle.modifiers.rebuild(Catalog.cards())
	battle.cast("mobility")
	check(near(battle.cooldowns.mobility, 8.4), "Mobility cooldown card applies to shadow step's first stage")
	battle.take_motion_request()
	battle.cast("mobility")
	check(near(battle.cooldowns.mobility, 8.4), "Returning does not overwrite the card-modified cooldown")
	battle.restart(1, "", {"buff": "bloodlust", "mobility": "flash"})
	check(battle.loadout.buff == "bloodlust" and battle.loadout.mobility == "flash" and battle.snapshot().shadow_return.is_empty(), "Changing selection cannot preserve a previous skill's return state")
