extends Node
## A-E use the exact playable V8 scripts, with no per-function timing wrappers.
const FocusedBattle = preload("res://diagnostics/runtime_profile_battle.gd")
const PHASES: Array[String] = ["A RAW FIRST", "B RAW REPEAT", "C RAW 30 Hz", "D RAW 30 REPEAT", "E RAW 60 AGAIN", "F CPU PROFILE"]
const RATES: Array[int] = [60, 60, 30, 30, 60, 60]

class MemoryProgress extends ClimbProgress:
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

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
var first_physics: int = 0
var measure_seconds: float = 8.0
var intervals: Array[float] = []
var results: Array[Dictionary] = []
var cast_index: int = 0
var cast_results: Array[Dictionary] = []
var unit_min: int = 0
var unit_max: int = 0
var max_effects: int = 0
var cues: int = 0
var original_rate: int = 60
var original_cap: int = 8

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 10000
	original_rate = Engine.physics_ticks_per_second
	original_cap = Engine.max_physics_steps_per_frame
	Engine.max_fps = 60
	quick = OS.get_cmdline_user_args().has("--probe-quick")
	if quick:
		measure_seconds = 2.4
	GraphicsQuality.set_choice("smooth", false)
	ShadowQuality.set_choice("off", false)
	get_node("/root/GraphicsManager").set_stats_visible(false, false)
	get_node("/root/GraphicsManager").refresh()
	audio = get_node("/root/AudioManager")
	audio.cue_played.connect(func(_cue: String) -> void:
		if measuring:
			cues += 1)
	app = load("res://scenes/app/app.tscn").instantiate()
	app.progress = MemoryProgress.new()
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

func _label(parent: Node, text: String, size: int = 18) -> Label:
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
	panel.position = Vector2(72, 20)
	panel.size = Vector2(1140, 482)
	panel.color = Color(0.015, 0.025, 0.035, 0.94)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	title = _label(panel, "RUNTIME V9 | V8 without function timers (~50 seconds)", 23)
	title.position = Vector2(16, 10)
	table = GridContainer.new()
	table.columns = 8
	table.position = Vector2(16, 52)
	table.add_theme_constant_override("h_separation", 17)
	table.add_theme_constant_override("v_separation", 4)
	panel.add_child(table)
	details = _label(panel, "A-E: exact V8 battle / HUD / FX / audio scripts; no function timers.\nSame 11 units, normal damage; automatic rage / whirlwind / kick.\nC-D: 30 physics ticks/sec experiment. Max catch-up stays 8.\nSim/wall near 1.00 = normal game speed; FPS alone is not enough.\nF: separate CPU profiling; inclusive/nested timings, DO NOT add.", 18)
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
	audio._unlocked = true
	_next_phase()

func _stop_audio() -> void:
	if audio._fade != null and audio._fade.is_valid():
		audio._fade.kill()
	for player: AudioStreamPlayer in audio._music + audio._voices:
		player.stop()

func _next_phase() -> void:
	measuring = false
	get_tree().paused = true
	phase += 1
	if phase >= PHASES.size():
		_finish()
		return
	Engine.physics_ticks_per_second = RATES[phase]
	Engine.max_physics_steps_per_frame = 8
	# Recreate only the simulation. Presentation pools stay warm across phases,
	# exactly as in V7/V8. The first five phases use the original base class.
	app.battle = FocusedBattle.new() if phase == 5 else PveBattle.new()
	app.battle.walk_bounds = app.lane_definition.walk_bounds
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
	for unit: Dictionary in app.battle.units:
		unit.hp = 1000000.0
		unit.max_hp = 1000000.0
		if unit.kind in ["melee", "ranged"]:
			unit.position.x = (-1.0 if int(unit.team) == 0 else 1.0) * (0.9 if unit.kind == "melee" else 2.8)
	app.hero.position = Vector3(app.movement.position.x, 0, 0)
	app._update_battle()
	app.camera_rig.position = app._camera_target()
	app.battle.events.clear()
	app.battle_view.vfx.clear()
	intervals.clear()
	cast_results.clear()
	cast_index = 0
	max_effects = 0
	cues = 0
	unit_min = app.battle.units.size()
	unit_max = unit_min
	title.text = "RUNTIME V9 RUNNING %d/6 | %s | keep foreground" % [phase + 1, PHASES[phase]]
	_update_table()
	for index: int in range(3):
		await get_tree().process_frame
	if phase == 5:
		app.battle.profiling = true
	started = Time.get_ticks_usec()
	previous = started
	first_physics = Engine.get_physics_frames()
	measuring = true
	get_tree().paused = false

func _process(_delta: float) -> void:
	if not measuring:
		return
	var now: int = Time.get_ticks_usec()
	var seconds: float = float(now - started) / 1000000.0
	intervals.append(float(now - previous) / 1000.0)
	previous = now
	unit_min = mini(unit_min, app.battle.units.size())
	unit_max = maxi(unit_max, app.battle.units.size())
	max_effects = maxi(max_effects, app.battle_view.vfx.active_count())
	if seconds >= measure_seconds:
		_end_phase(seconds)
		return
	if cast_index < 3:
		var deadlines: Array = [0.15, 0.55, 1.1] if quick else [0.5, 1.2, 2.4]
		if app.battle.elapsed >= deadlines[cast_index]:
			var slot: String = ["buff", "damage", "mobility"][cast_index]
			app._cast_skill(slot, Vector2.RIGHT)
			cast_results.append({"slot": slot, "accepted": float(app.battle.cooldowns[slot]) > 0.0, "simulation_seconds": app.battle.elapsed})
			cast_index += 1

func _end_phase(seconds: float) -> void:
	measuring = false
	var profile: Dictionary = {}
	if phase == 5:
		app.battle.profiling = false
		profile = app.battle.profile_report()
	var clock: float = 0.0
	var late_time: float = 0.0
	var late_frames: int = 0
	for interval: float in intervals:
		if clock >= seconds * 0.5:
			late_time += interval / 1000.0
			late_frames += 1
		clock += interval / 1000.0
	var sorted: Array[float] = intervals.duplicate()
	sorted.sort()
	var damaged: bool = app.battle.hero_hp < 1000000.0
	for unit: Dictionary in app.battle.units:
		damaged = damaged or float(unit.hp) < 1000000.0
	var physics: int = Engine.get_physics_frames() - first_physics
	results.append({"phase": PHASES[phase], "physics_hz": RATES[phase], "frames": intervals.size(), "seconds": seconds,
		"fps": intervals.size() / seconds, "late_fps": late_frames / maxf(0.001, late_time),
		"max_frame_ms": sorted[-1], "p95_frame_ms": sorted[mini(sorted.size() - 1, ceili(sorted.size() * 0.95) - 1)],
		"physics_steps": physics, "physics_per_frame": float(physics) / intervals.size(),
		"simulation_seconds": app.battle.elapsed, "sim_wall": app.battle.elapsed / seconds,
		"casts": cast_results.duplicate(true), "damage_resolved": damaged, "profile": profile,
		"units_min": unit_min, "units_max": unit_max, "max_active_vfx": max_effects, "audio_cues_played": cues,
		"paused": get_tree().paused, "raw_script": app.battle.get_script() == preload("res://scripts/combat/pve_battle.gd")})
	print("[Runtime V9] ", JSON.stringify(results[-1]))
	_next_phase.call_deferred()

func _update_table() -> void:
	for child: Node in table.get_children():
		table.remove_child(child)
		child.queue_free()
	for text: String in ["Phase", "Hz", "FPS", "LateFPS", "P95 ms", "Max ms", "Phys/fr", "Sim/wall"]:
		_label(table, text)
	for row: Dictionary in results:
		for text: String in [row.phase, str(row.physics_hz), "%.1f" % row.fps, "%.1f" % row.late_fps, "%.0f" % row.p95_frame_ms, "%.0f" % row.max_frame_ms, "%.2f" % row.physics_per_frame, "%.2f" % row.sim_wall]:
			_label(table, text)
	if results.size() == 6:
		var profile: Dictionary = results[5].profile
		details.text = "F: average inclusive CPU ms / physics step (nested; DO NOT add)\nSim %.2f | Units %.2f | Target %.2f | Move %.2f | Queries %.2f\nSeparate %.2f | Pairs %.2f | Buildings %.2f | HeroYield %.2f\nA-E have no function timers. All phases keep gameplay, FX and audio.\nSim/wall near 1.00 = normal game speed. 30 Hz is an experiment." % [
			profile.Sim.ms_per_step, profile.Units.ms_per_step, profile.Target.ms_per_step,
			profile.Move.ms_per_step, profile.Queries.ms_per_step, profile.Separate.ms_per_step,
			profile.Pairs.ms_per_step, profile.Buildings.ms_per_step, profile.HeroYield.ms_per_step]

func _finish() -> void:
	running = false
	_stop_audio()
	Engine.physics_ticks_per_second = original_rate
	Engine.max_physics_steps_per_frame = original_cap
	_update_table()
	var valid: bool = results.size() == 6 and not invalidated
	for index: int in range(results.size()):
		var row: Dictionary = results[index]
		valid = valid and row.units_min == 11 and row.units_max == 11 and row.damage_resolved and not row.paused
		valid = valid and row.physics_steps > 0 and row.simulation_seconds > 0.0 and row.casts.size() == 3
		valid = valid and row.max_active_vfx > 0 and row.audio_cues_played > 0 and row.raw_script == (index < 5)
		valid = valid and absf(row.simulation_seconds * row.physics_hz - row.physics_steps) <= 1.01
		for cast: Dictionary in row.casts:
			valid = valid and cast.accepted
		if index == 5:
			valid = valid and row.profile.Sim.calls == row.physics_steps and row.profile.Target.calls > 0 and row.profile.Pairs.calls > 0
	title.text = "RUNTIME V9 DONE - send full screen" if valid else "INVALID - send full screen"
	run_button.text = "RUN AGAIN (already warmed this launch)"
	run_button.show()
	var report: Dictionary = {"version": "RUNTIME V9", "run_count": run_count, "valid": valid, "invalidated": invalidated,
		"results": results, "catch_up_limit": 8,
		"limitations": "A-E exclude function wrappers but retain a small frame sampler. F adds CPU timing overhead. 30 Hz changes simulation granularity, not time_scale; it is not a proven production setting. A is cold only within this launch; driver caches not cleared."}
	FileAccess.open("user://runtime-v9.json", FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("[Runtime V9 complete] ", JSON.stringify(report))
	if quick:
		app.queue_free()
		await get_tree().process_frame
		audio.queue_free()
		await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		print("Runtime probe validation: ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		invalidated = true
