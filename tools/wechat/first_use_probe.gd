extends Node
## Fixed first-wave fixture; compare first/repeat and isolate effects/audio.
const Meter = preload("res://diagnostics/first_use_meter.gd")
const PHASES: Array[String] = ["A COMBAT FIRST", "B COMBAT REPEAT", "C SKILLS FIRST", "D SKILLS REPEAT", "E SKILLS VFX OFF", "F SKILLS AUDIO OFF"]
var app: TrainingApp
var audio: Node
var title: Label
var table: GridContainer
var details: Label
var run_button: Button
var phase: int = -1
var measuring: bool = false
var running: bool = false
var invalidated: bool = false
var quick: bool = false
var run_count: int = 0
var started: int = 0
var previous: int = 0
var measure_seconds: float = 8.0
var frames: Array[Dictionary] = []
var results: Array[Dictionary] = []
var cast_index: int = 0
var cast_results: Array[Dictionary] = []
var unit_min: int = 0
var unit_max: int = 0
var max_effects: int = 0
var cues: int = 0
var scene_initial: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Read timings after the scene's idle callbacks. Each interval includes the
	# preceding render submission plus this frame's physics/idle script work.
	process_priority = 10000
	Engine.max_fps = 60
	quick = OS.get_cmdline_user_args().has("--probe-quick")
	if quick:
		measure_seconds = 2.4
	Meter.enabled = false
	GraphicsQuality.set_choice("smooth", false)
	ShadowQuality.set_choice("off", false)
	get_node("/root/GraphicsManager").set_stats_visible(false, false)
	get_node("/root/GraphicsManager").refresh()
	audio = get_node("/root/AudioManager")
	audio.cue_played.connect(func(_cue: String) -> void:
		if measuring:
			cues += 1)
	app = load("res://scenes/app/app.tscn").instantiate()
	app.visual_style = "fresh_adventure"
	app.get_node("World/Hero").style_id = "fresh_adventure"
	add_child(app)
	app.set_window_active(true)
	app.hud.set_combat_input_enabled(false)
	get_tree().paused = true
	_stop_audio()
	_build_ui()
	if OS.get_cmdline_user_args().has("--probe-auto"):
		_start.call_deferred()

func _label(parent: Node, text: String, size: int = 19) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var panel := ColorRect.new()
	panel.position = Vector2(96, 20)
	panel.size = Vector2(1100, 482)
	panel.color = Color(0.015, 0.025, 0.035, 0.94)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	title = _label(panel, "FIRST USE V7 | automatic combat + skills (~50 seconds)", 23)
	title.position = Vector2(16, 10)
	table = GridContainer.new()
	table.columns = 7
	table.position = Vector2(16, 52)
	table.add_theme_constant_override("h_separation", 18)
	table.add_theme_constant_override("v_separation", 4)
	panel.add_child(table)
	details = _label(panel, "First wave only; same 8 minions + 3 structures in every phase.\nNo new waves/deaths; standard damage still resolves. No manual input.\nFirst/repeat is within this launch; device driver caches are not cleared.\nTimes include nested calls. Shader compilation is not directly measured.", 18)
	details.position = Vector2(16, 272)
	run_button = Button.new()
	run_button.position = Vector2(16, 413)
	run_button.size = Vector2(490, 52)
	run_button.text = "RUN TEST (~50 seconds)"
	run_button.add_theme_font_size_override("font_size", 23)
	run_button.pressed.connect(_start)
	panel.add_child(run_button)
	_update_table()

func _start() -> void:
	if running:
		return
	run_count += 1
	running = true
	invalidated = false
	results.clear()
	phase = -1
	run_button.hide()
	audio._unlocked = true # RUN is a user gesture on phone.
	_next_phase()

func _stop_audio() -> void:
	if audio._fade != null and audio._fade.is_valid():
		audio._fade.kill()
	for player: AudioStreamPlayer in audio._music + audio._voices:
		player.stop()

func _next_phase() -> void:
	measuring = false
	Meter.enabled = false
	get_tree().paused = true
	phase += 1
	if phase >= PHASES.size():
		_finish()
		return
	Meter.skip_vfx = false
	Meter.skip_audio = false
	audio.muted = false
	audio.music_volume = 0.55
	audio.sfx_volume = 0.65
	app.reset_training()
	app.set_window_active(true)
	app.hud.set_combat_input_enabled(false)
	get_tree().paused = true
	app.battle._wave_left = 10000.0
	app.battle.hero_hp = 1000000.0
	app.battle.max_hp = 1000000.0
	app.movement.position = Vector2(-0.5, 0)
	app.movement.previous_position = app.movement.position
	app.battle.hero_position = app.movement.position
	# Keep all original unit kinds, ranges, attack timers and damage. Large HP
	# prevents deaths, drafts and differing crowd sizes from confounding A/B.
	for unit: Dictionary in app.battle.units:
		unit.hp = 1000000.0
		unit.max_hp = 1000000.0
		if unit.kind in ["melee", "ranged"]:
			var side: float = -1.0 if int(unit.team) == 0 else 1.0
			unit.position.x = side * (0.9 if unit.kind == "melee" else 2.8)
	app.hero.position = Vector3(app.movement.position.x, 0, 0)
	app._update_battle()
	app.camera_rig.position = app._camera_target()
	app.battle.events.clear()
	app.battle_view.vfx.clear()
	Meter.skip_vfx = phase == 4
	Meter.skip_audio = phase == 5
	if Meter.skip_audio:
		audio.muted = true
		_stop_audio()
	scene_initial = app.battle.snapshot()
	frames.clear()
	cast_results.clear()
	cast_index = 0
	max_effects = 0
	cues = 0
	unit_min = app.battle.units.size()
	unit_max = unit_min
	title.text = "FIRST USE V7 RUNNING %d/6 | %s | keep foreground" % [phase + 1, PHASES[phase]]
	_update_table()
	# Submit fixture setup while paused. The first attacks/skills have not run.
	for index: int in range(3):
		await get_tree().process_frame
	Meter.reset()
	started = Time.get_ticks_usec()
	previous = started
	Meter.enabled = true
	measuring = true
	get_tree().paused = false

func _process(_delta: float) -> void:
	if not measuring:
		return
	var now: int = Time.get_ticks_usec()
	var seconds: float = float(now - started) / 1000000.0
	frames.append({"wall_ms": float(now - previous) / 1000.0,
		"end_seconds": seconds, "cpu_ms": Meter.take_frame(),
		"draw": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)})
	previous = now
	unit_min = mini(unit_min, app.battle.units.size())
	unit_max = maxi(unit_max, app.battle.units.size())
	max_effects = maxi(max_effects, app.battle_view.vfx.active_count())
	if seconds >= measure_seconds:
		_end_phase(seconds)
		return
	if phase >= 2 and cast_index < 3:
		var deadlines: Array = [0.15, 0.55, 1.1] if quick else [0.5, 1.2, 2.4]
		if app.battle.elapsed >= deadlines[cast_index]:
			var slot: String = ["buff", "damage", "mobility"][cast_index]
			app._cast_skill(slot, Vector2.RIGHT)
			cast_results.append({"slot": slot, "accepted": float(app.battle.cooldowns[slot]) > 0.0, "simulation_seconds": app.battle.elapsed})
			cast_index += 1

func _end_phase(seconds: float) -> void:
	measuring = false
	Meter.enabled = false
	var report: Dictionary = Meter.report(frames.size())
	var worst: Dictionary = frames[0]
	var intervals: Array[float] = []
	var draws: float = 0.0
	var late_time: float = 0.0
	var late_frames: int = 0
	for sample: Dictionary in frames:
		intervals.append(sample.wall_ms)
		draws += float(sample.draw)
		if float(sample.wall_ms) > float(worst.wall_ms):
			worst = sample
		# Include only whole intervals starting after the halfway point.
		if float(sample.end_seconds) - float(sample.wall_ms) / 1000.0 >= seconds * 0.5:
			late_time += float(sample.wall_ms) / 1000.0
			late_frames += 1
	intervals.sort()
	var damage_resolved: bool = app.battle.hero_hp < float(scene_initial.hero_hp)
	for unit: Dictionary in app.battle.units:
		damage_resolved = damage_resolved or float(unit.hp) < 1000000.0
	report.merge({"phase": PHASES[phase], "frames": frames.size(), "seconds": seconds,
		"fps": frames.size() / seconds, "late_fps": late_frames / maxf(0.001, late_time),
		"draw": draws / frames.size(), "physics_per_frame": float(Meter.calls.get("Physics", 0)) / frames.size(),
		"max_frame_ms": worst.wall_ms, "worst_frame": worst,
		"p95_frame_ms": intervals[mini(intervals.size() - 1, ceili(intervals.size() * 0.95) - 1)],
		"casts": cast_results.duplicate(true), "simulation_seconds": app.battle.elapsed,
		"units_min": unit_min, "units_max": unit_max, "damage_resolved": damage_resolved,
		"max_active_vfx": max_effects, "audio_cues_played": cues, "paused": get_tree().paused})
	results.append(report)
	print("[FirstUse V7] ", JSON.stringify(report))
	_next_phase.call_deferred()

func _update_table() -> void:
	for child: Node in table.get_children():
		table.remove_child(child)
		child.queue_free()
	for text: String in ["Phase", "FPS", "LateFPS", "Max ms", "Phys/fr", "FX call ms", "New parts"]:
		_label(table, text, 18)
	for row: Dictionary in results:
		for text: String in [row.phase, "%.1f" % row.fps, "%.1f" % row.late_fps, "%.0f" % row.max_frame_ms, "%.2f" % row.physics_per_frame, "%.1f" % row.max_call_ms.get("VfxCreate", 0.0), str(row.allocations.get("new_parts", 0))]:
			_label(table, text, 18)
	if not results.is_empty():
		var peak: Dictionary = results[0]
		var peak_fx: Dictionary = results[0]
		for row: Dictionary in results:
			if float(row.max_frame_ms) > float(peak.max_frame_ms):
				peak = row
			if float(row.max_call_ms.get("VfxCreate", 0.0)) > float(peak_fx.max_call_ms.get("VfxCreate", 0.0)):
				peak_fx = row
		var cpu: Dictionary = peak.worst_frame.cpu_ms
		details.text = "Worst wall gap: %s / %.0f ms | CPU inclusive (nested; DO NOT ADD)\nPhysics %.1f  Sim %.1f  Units %.1f  Separation %.1f\nViewSync %.1f  HUD %.1f  Events %.1f  Audio %.1f\nVfxCreate %.1f  Geometry %.1f  VfxTick %.1f  NpcPose %.1f\nSlowest FX call: %s / %s / %.1f ms. Same 11 units." % [peak.phase, peak.max_frame_ms,
			cpu.get("Physics", 0.0), cpu.get("Sim", 0.0), cpu.get("Units", 0.0), cpu.get("Separation", 0.0),
			cpu.get("ViewSync", 0.0), cpu.get("HUD", 0.0), cpu.get("Events", 0.0), cpu.get("Audio", 0.0),
			cpu.get("VfxCreate", 0.0), cpu.get("Geometry", 0.0), cpu.get("VfxTick", 0.0), cpu.get("NpcPose", 0.0),
			peak_fx.phase, peak_fx.peak_context.get("VfxCreate", "none"), peak_fx.max_call_ms.get("VfxCreate", 0.0)]

func _finish() -> void:
	running = false
	_stop_audio()
	Meter.skip_audio = false
	Meter.skip_vfx = false
	_update_table()
	title.text = "FIRST USE V7 DONE - send full screen" if not invalidated else "INVALID: lost focus - run again"
	if run_count > 1:
		title.text += " | all phases now warmed"
	run_button.text = "RUN AGAIN (already warmed this launch)"
	run_button.show()
	var valid: bool = results.size() == 6 and not invalidated
	for index: int in range(results.size()):
		var row: Dictionary = results[index]
		valid = valid and row.units_min == 11 and row.units_max == 11 and row.damage_resolved and not row.paused
		valid = valid and row.simulation_seconds > 0.0 and row.calls.get("Physics", 0) > 0
		if index >= 2:
			valid = valid and row.casts.size() == 3
			for cast: Dictionary in row.casts:
				valid = valid and cast.accepted
		if index == 4:
			valid = valid and row.max_active_vfx == 0 and row.calls.get("VfxCreate", 0) == 0
		else:
			valid = valid and row.max_active_vfx > 0 and row.calls.get("VfxCreate", 0) > 0
		if index == 5:
			valid = valid and row.audio_cues_played == 0 and row.calls.get("Audio", 0) == 0
	var report: Dictionary = {"version": "FIRST USE V7", "run_count": run_count, "valid": valid, "invalidated": invalidated,
		"physics_rate": Engine.physics_ticks_per_second, "catch_up_limit": Engine.max_physics_steps_per_frame,
		"fixture": "same 8 minions + 3 structures; fixed positions, very high HP, no new waves, normal attack/damage rules; warrior default loadout",
		"limitations": "instrumentation has overhead; first means first use in this launch, driver caches not cleared; no direct shader/GPU timing; later isolation phases are already warm",
		"results": results}
	FileAccess.open("user://first-use-v7.json", FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("[FirstUse V7 complete] ", JSON.stringify(report))
	if quick:
		app.queue_free()
		await get_tree().process_frame
		audio.queue_free()
		await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		print("First-use probe validation: ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		invalidated = true
