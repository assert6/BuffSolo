extends SceneTree
## Real simulation events must put the Boss's weapon at contact when damage lands.

const BOSS_CONTACT_TIME: float = 0.8

var checks: int = 0
var failures: int = 0
var battle: PveBattle
var view: BattleView
var boss: Dictionary
var model: KayKitBattleUnit


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS ", message)
	else:
		failures += 1
		push_error(message)


func _run() -> void:
	_setup()
	var initial_hp: float = battle.hero_hp
	var opening: Array[Dictionary] = _advance(0.01)
	var start: Dictionary = _event_of(opening, "attack_start")
	_check(not start.is_empty() and int(start.get("source_id", -1)) == int(boss.id), "Boss emits a real attack_start before impact")
	_check(model._action and model.animation_player.current_animation == "2H_Melee_Attack_Chop", "attack_start immediately starts the Boss chop animation")
	_check(is_zero_approx(model.animation_player.current_animation_position) and battle.hero_hp == initial_hp, "the opening pose deals no early damage")
	var windup: float = float(start.get("duration", 0.4))
	var skeleton: Skeleton3D = model.character.find_child("Skeleton3D", true, false) as Skeleton3D
	var hand: int = skeleton.find_bone("handslot.r")
	var opening_hand: Transform3D = skeleton.get_bone_global_pose(hand)
	_advance(windup * 0.5)
	_check(not skeleton.get_bone_global_pose(hand).is_equal_approx(opening_hand), "the actual weapon hand moves during windup")
	_check(battle.hero_hp == initial_hp, "halfway through the windup the target has not been damaged")
	_advance(windup * 0.49)
	_check(battle.hero_hp == initial_hp and model.animation_player.current_animation_position < BOSS_CONTACT_TIME, "just before contact neither the pose nor damage has reached impact")
	var impact: Array[Dictionary] = _advance(windup * 0.01 + 0.00001)
	var strike: Dictionary = _event_of(impact, "attack")
	_check(not strike.is_empty() and not _event_of(impact, "hit").is_empty() and battle.hero_hp < initial_hp, "windup completion emits the strike and applies real damage together")
	_check(absf(model.animation_player.current_animation_position - BOSS_CONTACT_TIME) < 0.002, "the authored 0.8-second weapon-contact pose coincides with simulation damage")
	_check(model._action and model.animation_player.current_animation_position > 0.79, "the impact event does not restart the animation at its opening pose")
	var hp_after_hit: float = battle.hero_hp
	model.animation_player.advance(0.05)
	var recovery_position: float = model.animation_player.current_animation_position
	view.handle_event(strike)
	_check(is_equal_approx(model.animation_player.current_animation_position, recovery_position), "re-delivering the same strike cannot rewind the attack")
	model.animation_player.advance(1.0)
	_check(battle.hero_hp == hp_after_hit and not model._action, "visual recovery finishes without replaying damage")
	await _teardown()

	_setup()
	initial_hp = battle.hero_hp
	# A delayed render can receive opening and impact in the same delivery batch.
	battle.step(0.01, battle.hero_position, Vector2.RIGHT, false, false)
	battle.step(0.41, battle.hero_position, Vector2.RIGHT, false, false)
	var batched: Array[Dictionary] = _route()
	_check(not _event_of(batched, "attack_start").is_empty() and not _event_of(batched, "attack").is_empty() and battle.hero_hp < initial_hp, "a delayed presentation receives the actual start and hit together")
	_check(absf(model.animation_player.current_animation_position - BOSS_CONTACT_TIME) < 0.002, "a batched impact catches the pose up to contact without showing a fresh windup")
	model.animation_player.advance(0.06)
	recovery_position = model.animation_player.current_animation_position
	model.confirm_attack_impact()
	_check(is_equal_approx(model.animation_player.current_animation_position, recovery_position), "impact confirmation never rewinds an already advanced recovery pose")
	await _teardown()

	_setup()
	initial_hp = battle.hero_hp
	_advance(0.01)
	_advance(0.2)
	battle.hero_position = Vector2(10, 0)
	var missed: Array[Dictionary] = _advance(0.21)
	_check(battle.hero_hp == initial_hp and _event_of(missed, "attack").is_empty(), "leaving the attack range before contact avoids damage")
	_check(model.animation_player.current_animation_position > BOSS_CONTACT_TIME, "a missed attack can finish its swing without creating a hit")
	await _teardown()

	_setup()
	initial_hp = battle.hero_hp
	_advance(0.01)
	_advance(0.1)
	battle._apply_unit_stun(boss, 1.0)
	var cancelled: Array[Dictionary] = _route()
	_check(not _event_of(cancelled, "action_cancel").is_empty() and not model._action, "stunning the Boss cancels both its pending hit and attack animation")
	boss.cooldown = 100.0
	_advance(0.8)
	_check(battle.hero_hp == initial_hp and float(boss.windup) == 0.0, "a cancelled windup cannot produce delayed damage")
	await _teardown()

	_setup()
	initial_hp = battle.hero_hp
	_advance(0.01)
	_advance(0.1)
	battle._damage_unit(boss, 100000.0, true, PveBattle.HERO_ID)
	_route()
	_check(model._dying and not model._action and model.animation_player.current_animation == "Death_A", "death interrupts the attack and begins the corpse animation")
	model.play_attack(0.4)
	_check(model.animation_player.current_animation == "Death_A", "a late attack start cannot overwrite the death pose")
	_advance(0.5)
	_check(battle.hero_hp == initial_hp, "dying during windup prevents its pending damage")
	await _teardown()
	print("Boss attack timing: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _setup() -> void:
	battle = PveBattle.new()
	battle.auto_attack_enabled = false
	battle.units = battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind == "core")
	battle.hero_position = Vector2.ZERO
	battle.boss_state = "active"
	battle._boss_skill_left = 100.0
	battle._wave_left = 100.0
	battle.consume_events()
	boss = battle._spawn("boss", 1, Vector2(2, 0), 8000.0, 120.0, PveBattle.BOSS_RADIUS, 2.2)
	view = BattleView.new()
	view.visual_style = "fresh_adventure"
	root.add_child(view)
	view.set_process(false)
	view.vfx.set_process(false)
	view.sync(battle.snapshot())
	model = view.bodies[int(boss.id)].get_node("Model") as KayKitBattleUnit
	# Keep the native clip clock deterministic while consuming real battle events.
	model.animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	model.animation_player.advance(0.0)


func _advance(delta: float) -> Array[Dictionary]:
	model.animation_player.advance(delta)
	battle.step(delta, battle.hero_position, Vector2.RIGHT, false, false)
	return _route()


func _route() -> Array[Dictionary]:
	# Same order as TrainingApp: update the snapshot, then route each accepted event.
	view.sync(battle.snapshot())
	var emitted: Array[Dictionary] = battle.consume_events()
	for event: Dictionary in emitted:
		view.handle_event(event)
	return emitted


func _event_of(emitted: Array[Dictionary], kind: String) -> Dictionary:
	for event: Dictionary in emitted:
		if event.kind == kind:
			return event
	return {}


func _teardown() -> void:
	view.queue_free()
	await process_frame
