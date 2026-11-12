extends SceneTree
## The in-battle preview must exercise real skill events without touching the live run.

class ObservedView extends BattleView:
	var delivered: Array[Dictionary] = []
	func handle_event(event: Dictionary) -> void:
		delivered.append(event.duplicate(true))
		super.handle_event(event)

class MemoryProgress extends ClimbProgress:
	var writes: int = 0
	func _init() -> void:
		highest = 4
		records = {"1": 92.0}
	func complete(_floor_number: int, _seconds: float) -> bool:
		writes += 1
		return true

const DT: float = 1.0 / 60.0
var app: TrainingApp
var view: ObservedView
var live: PveBattle
var saved: Dictionary
var loadout: Dictionary
var position: Vector2
var progress: MemoryProgress
var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	root.size = Vector2i(1024, 576)
	progress = MemoryProgress.new()
	app = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	app.progress = progress
	app.selected_loadout = {"damage": "plague", "buff": "shield", "mobility": "shadow_step"}
	root.add_child(app)
	await process_frame
	app.set_physics_process(false)
	app.set_process(false)
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	app.set_window_active(true)
	var previous: BattleView = app.battle_view
	app.world.remove_child(previous)
	previous.queue_free()
	view = ObservedView.new()
	view.visual_style = "fresh_adventure"
	app.world.add_child(view)
	app.battle_view = view
	view.set_process(false)
	view.vfx.set_process(false)
	live = app.battle
	live.hero_hp -= 123.0
	live.elapsed = 23.5
	live.cooldowns.damage = 2.0
	live.cooldowns.buff = 4.0
	live.auto_attack_enabled = false
	app.movement.position += Vector2(0.3, 0.1)
	app.movement.stop()
	live.hero_position = app.movement.position
	position = app.movement.position
	loadout = app.selected_loadout.duplicate(true)
	live.events.clear()
	saved = live.snapshot()
	app._update_battle()
	_press("SkillPreviewToggle")
	_check(app.skill_preview.active and app.skill_preview_panel.visible and app.battle != live, "The actual debug toggle enters a separate visible trial")
	_check(app.skill_preview.selected_id == "plague" and app.skill_preview_panel.selected_id == "plague", "Opening previews the currently equipped damage skill")
	_check(app.hud._mission_label.text == "技能特效预览" and not app.hud.get_node("BattleHints").visible, "The HUD identifies preview mode instead of presenting a live challenge")
	_check(app.skill_preview_panel.size.x <= 320.1 and app.skill_preview_panel.size.y <= 390.1, "The preview panel fits the compact window")
	_test_every_skill()
	_test_followups_and_replay()
	_test_pause_and_focus()
	_check_live_untouched("after previewing all skills and repeated casts")
	_press("PreviewCloseButton")
	_check(not app.skill_preview.active and app.battle == live and not app.skill_preview_panel.visible, "Returning restores the exact original battle object and hides the preview panel")
	_check(app.movement.position.is_equal_approx(position) and app.battle.hero_position.is_equal_approx(position), "Returning restores the saved logical and presentation movement position")
	_check(app.hud._mission_label.text == "第 1 层" and app.hud.get_node("BattleHints").visible, "Returning restores the live HUD and challenge hints")
	_check(view.vfx.active_count() == 0 and view.vfx._damage_areas.is_empty() and view.vfx._damage_projectiles.is_empty(), "Preview transient and persistent effects are removed on return")
	_check_live_untouched("immediately after return")
	var before: float = live.elapsed
	_tick(6)
	_check(live.elapsed > before and float(live.cooldowns.damage) < 2.0, "The original battle resumes its clock and cooldowns after return")
	_test_reopen_and_pending_cast()
	for physical: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.pressed = true
		if physical:
			key.physical_keycode = KEY_F6
		else:
			key.keycode = KEY_F6
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		_check(app.skill_preview.active, "F6 opens preview using physical or logical keyboard codes")
		var release: InputEventKey = key.duplicate() as InputEventKey
		release.pressed = false
		Input.parse_input_event(release)
		Input.flush_buffered_events()
		_press("PreviewCloseButton")
		_check(not app.skill_preview.active, "The shortcut-opened preview returns to the live battle")
	app.queue_free()
	await process_frame
	_check(not paused and progress.writes == 0, "Leaving preview writes no progression and leaves no global pause")
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.7).timeout
	print("Skill preview: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_every_skill() -> void:
	for id: String in BattleCatalog.SKILLS:
		var definition: Dictionary = BattleCatalog.skill(id)
		_press("PreviewCategory" + str(definition.slot).capitalize())
		view.delivered.clear()
		_press("PreviewSkill_" + id)
		_check(app.skill_preview.selected_id == id and app.skill_preview_panel.selected_id == id, id + ": actual skill button selects the requested trial")
		_check(str(app.battle.loadout[str(definition.slot)]) == id and float(app.battle.cooldowns[str(definition.slot)]) > 0.0, id + ": trial accepts the real skill and starts its cooldown")
		var visible: int = view.vfx.active_count()
		for frame: int in range(45):
			_tick(1)
			visible = maxi(visible, view.vfx.active_count())
		_check(_events("cast", id).size() == 1 and visible > 0, id + ": the real cast event produces a visible effect")
		if definition.slot == "damage" or id == "flying_kick":
			_check(_target_health() < 30000.0, id + ": preview runs real damage against trial targets")
		if definition.slot == "buff":
			_check(not app.battle.snapshot().active_buffs.is_empty(), id + ": trial exposes its actual active buff")
		_check(app.battle.result.is_empty() and app.battle.draft_options.is_empty() and app.battle.xp == 0, id + ": trial cannot finish the challenge or award upgrades")
		_check_live_untouched(id)

func _test_followups_and_replay() -> void:
	_select("shadow_step")
	var start: Vector2 = app.lane_definition.spawn
	_check(not app.battle.hero_position.is_equal_approx(start), "The return preview performs its real first teleport")
	_tick(72)
	var returns: Array[Dictionary] = _events("cast", "shadow_step")
	_check(returns.size() == 2 and bool(returns.back().secondary) and app.battle.hero_position.is_equal_approx(start), "The return preview automatically demonstrates its second stage")
	_select("empower")
	_tick(90)
	_check(_events("cast", "empower").size() == 1 and _events("cast", "plague").size() == 1, "Empower preview follows with the equipped real damage skill")
	_check(not app.battle.snapshot().active_buffs.has("empower"), "The followup consumes the actual empower charge")
	for id: String in ["rapid_strikes", "bloodlust"]:
		_select(id)
		var health: float = app.battle.hero_hp
		_tick(90)
		_check(not _events("attack").is_empty() and _target_health() < 30000.0, id + ": preview automatically demonstrates a real basic attack")
		if id == "bloodlust":
			_check(app.battle.hero_hp > health, "Bloodlust demonstration restores real hero health")
	_select("fireball")
	var repeat: CheckButton = app.skill_preview_panel.find_child("PreviewRepeat", true, false) as CheckButton
	repeat.button_pressed = true
	var count_before: int = _events("cast", "fireball").size()
	_tick(320)
	_check(app.skill_preview.repeating and _events("cast", "fireball").size() >= count_before + 3, "Loop playback repeatedly refreshes the real trial and casts without the live cooldown")
	repeat.button_pressed = false
	var final_count: int = _events("cast", "fireball").size()
	_tick(180)
	_check(not app.skill_preview.repeating and _events("cast", "fireball").size() == final_count, "Disabling loop playback stops new casts")
	_press("PreviewResetButton")
	_check(app.battle.cooldowns.damage == 0.0 and app.battle.elapsed == 0.0 and view.vfx.active_count() == 0, "Reset clears only the trial, its cooldown and its visuals")
	_press("PreviewCastButton")
	_tick(16)
	_check(float(app.battle.cooldowns.damage) > 0.0 and not app.battle.snapshot().projectiles.is_empty(), "Cast button plays the selected skill after a clean reset")

func _test_pause_and_focus() -> void:
	_select("shadow_step")
	_tick(12)
	var state: Dictionary = app.battle.snapshot()
	var age: float = app.skill_preview._age
	app.hud.toggle_pause()
	_check(not app.skill_preview_panel.visible, "Pause hides preview controls behind the modal")
	_tick(120)
	_check(paused and app.battle.snapshot() == state and app.skill_preview._age == age, "Pause freezes both trial time and scheduled followup")
	_press("PreviewCastButton")
	_check(app.battle.snapshot() == state, "A cast callback while paused cannot reset or release a trial skill")
	app.hud.toggle_pause()
	_check(app.skill_preview_panel.visible, "Resuming restores preview controls")
	app.set_window_active(false)
	_tick(120)
	_check(paused and app.battle.snapshot() == state and app.skill_preview._age == age, "Focus loss freezes the trial and its automatic playback")
	app.set_window_active(true)
	_tick(66)
	_check(not paused and _events("cast", "shadow_step").size() == 2, "Focus recovery resumes the same pending return demonstration")

func _test_reopen_and_pending_cast() -> void:
	for cycle: int in range(3):
		var state: Dictionary = live.snapshot()
		_press("SkillPreviewToggle")
		_select("plague")
		_tick(60)
		_press("PreviewCloseButton")
		_check(app.battle == live and live.snapshot() == state and view.vfx.active_count() == 0, "Repeated open/close cycle %d restores live state without trial leftovers" % cycle)
	live.cooldowns.damage = 0.0
	app._cast_skill("damage", Vector2.ZERO)
	var remaining: float = float(live._pending_cast.remaining)
	_press("SkillPreviewToggle")
	_tick(30)
	_press("PreviewCloseButton")
	_check(not live._pending_cast.is_empty() and float(live._pending_cast.remaining) == remaining, "Opening during a live skill preserves its unspent windup")
	view.delivered.clear()
	_tick(16)
	_check(_events("cast", "plague").size() == 1 and live.snapshot().areas.size() == 1, "The restored live windup resolves exactly once after return")

func _select(id: String) -> void:
	var slot: String = str(BattleCatalog.skill(id).slot)
	_press("PreviewCategory" + slot.capitalize())
	view.delivered.clear()
	_press("PreviewSkill_" + id)

func _press(node_name: String) -> void:
	var button: Button = app.hud.find_child(node_name, true, false) as Button
	_check(button != null, "Control exists: " + node_name)
	if button != null:
		button.pressed.emit()

func _tick(count: int) -> void:
	for frame: int in range(count):
		app._physics_process(DT)
		app.flush_battle_presentation()
		app.hero._process(DT)
		view._process(DT)
		view.vfx.advance(DT)

func _events(kind: String, visual: String = "") -> Array[Dictionary]:
	var output: Array[Dictionary] = []
	for event: Dictionary in view.delivered:
		if str(event.kind) == kind and int(event.get("source_id", -1)) == 0 and (visual.is_empty() or str(event.get("visual", "")) == visual):
			output.append(event)
	return output

func _target_health() -> float:
	var health: float = 0.0
	for unit: Dictionary in app.battle.units:
		if int(unit.team) == 1:
			health += float(unit.hp)
	return health

func _check_live_untouched(context: String) -> void:
	_check(live.snapshot() == saved and live.loadout == loadout, context + ": the live battle clock, HP, cooldowns, units and loadout are unchanged")
	_check(app.selected_loadout == loadout and progress.writes == 0 and progress.highest == 4 and progress.records == {"1": 92.0}, context + ": preview cannot mutate equipped skills or persistent progress")
