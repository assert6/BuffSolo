extends SceneTree
## Real accepted casts drive presentation; visuals never drive combat or timers.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
		app.profession_id = profession
		app.visual_style = "fresh_adventure"
		root.add_child(app)
		await process_frame
		app.set_physics_process(false)
		app.set_process(false)
		app.set_window_active(true)
		app.hero.set_process(false)
		app.battle_view.set_process(false)
		app.battle_view.vfx.set_process(false)
		for id: String in ["shield", "empower", "regeneration", "rapid_strikes", "bloodlust"]:
			await _test_buff(app, profession, id)
		app.queue_free()
		await process_frame
	_check(not paused, "Buff checks leave no pause lock")
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.7).timeout
	print("Buff presentation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_buff(app: TrainingApp, profession: String, id: String) -> void:
	var context: String = profession + "/" + id + ": "
	app.battle.restart(1, profession, {"buff": id})
	app.battle_view.clear()
	app.hero.reset_pose()
	# Isolate status lifetimes from kills, drafts and unrelated enemy attacks.
	app.battle.units = app.battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind in ["tower", "core"])
	app.battle.hero_position = app.movement.position
	app.battle.hero_hp -= 200.0
	app._update_battle()
	app._cast_skill("buff", Vector2.ZERO)
	var vfx: CombatVfx = app.battle_view.vfx
	_check(vfx._buff_auras.has(id) and vfx._buff_auras[id].node.visible and app.hud._buff_labels.has(id) and app.hud._buff_status.visible, context + "accepted cast creates the corresponding visible effect and HUD status")
	_check(app.hud._skill_buttons.buff.icon_id == id, context + "equipped button uses the actual skill icon")
	var count: int = vfx.active_count()
	app.battle_view.sync(app.battle.snapshot())
	_check(vfx.active_count() == count and vfx._buff_auras.size() == 1, context + "repeated snapshots do not duplicate sustained objects")

	app.hud.toggle_pause()
	var phase: float = vfx._buff_auras[id].phase
	var pose_time: float = app.hero._combat_time
	var remaining: float = app.battle.snapshot().active_buffs[id].remaining
	app._physics_process(1.0)
	vfx.advance(1.0)
	app.hero._process(1.0)
	_check(vfx._buff_auras[id].phase == phase and app.hero._combat_time == pose_time and app.battle.snapshot().active_buffs[id].remaining == remaining, context + "manual pause freezes the status timer, aura and cast pose")
	app.hud.toggle_pause()
	var hp: float = app.battle.hero_hp
	var elapsed: float = app.battle.elapsed
	vfx.advance(1.0)
	app.hero._process(0.2)
	_check(app.battle.hero_hp == hp and app.battle.elapsed == elapsed and vfx._buff_auras[id].phase > phase, context + "presentation advances after resume without applying damage, healing or game time")

	if id == "shield":
		var before: float = app.battle.snapshot().hero_shield
		app.battle._damage_hero(100.0)
		app._update_battle()
		var after: float = app.battle.snapshot().hero_shield
		_check(after > 0.0 and after < before and is_equal_approx(app.hud.hero_health_bar.current_shield, after) and "%d" % ceili(after) in app.hud._buff_labels[id].text, context + "absorbed damage updates both the shield bar and remaining amount")
	if id == "empower":
		for tick: int in range(100):
			app.battle.step(0.1, app.movement.position, Vector2.RIGHT, false, false)
		app._update_battle()
		_check(vfx._buff_auras.has(id) and "1 次" in app.hud._buff_labels[id].text and "秒" not in app.hud._buff_labels[id].text, context + "unspent empowerment stays visible without an invented expiry timer")
		app.battle.cast("damage", Vector2.RIGHT)
		app._update_battle()
	else:
		for tick: int in range(115):
			app.battle.step(0.1, app.movement.position, Vector2.RIGHT, false, false)
		app._update_battle()
		app._present_events()
		if id == "regeneration":
			var healing_text: bool = false
			for effect: Dictionary in app.battle_view._effects:
				if effect.node is Label3D and str(effect.node.text).begins_with("+"):
					healing_text = true
			_check(healing_text, context + "real regeneration ticks produce positive healing text")
	_check(not vfx._buff_auras.has(id) and not app.hud._buff_labels.has(id), context + "expiration or consumption removes the aura and HUD status")

	app.battle.cooldowns.buff = 0.0
	app.battle.cast("buff")
	app._update_battle()
	app.battle._damage_hero(1000000.0)
	app._update_battle()
	app._present_events()
	_check(vfx._buff_auras.is_empty() and not app.hud._buff_status.visible and app.hud.hero_health_bar.current_shield == 0.0, context + "death clears every active buff display and shield")
	app.reset_training()
	_check(vfx.active_count() == 0 and not app.hud._buff_status.visible and app.hud.hero_health_bar.current_shield == 0.0, context + "retry leaves no effects, status labels or shield from the previous run")
	await process_frame
