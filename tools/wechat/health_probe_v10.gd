extends Node
## Isolate the million-HP diagnostic artifact; preserve ordinary gameplay afterward.
const Bars = preload("res://diagnostics/health_probe_bars.gd")
const PHASES: Array[String] = ["A OLD MILLION HP", "B OLD NORMAL HP", "C FIX MILLION HP", "D FIX NORMAL HP", "E FIX NORMAL REPEAT"]
const RATES: Array[int] = [60, 60, 60, 60, 60]

class MemoryProgress extends ClimbProgress:
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

var app: TrainingApp
var legacy_bar: HeroHealthBar
var fixed_bar: HeroHealthBar
var playable_bar: HeroHealthBar
var initial_hero_hp: float = 0.0
var panel: ColorRect
var play_button: Button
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
	playable_bar = app.hud.hero_health_bar
	playable_bar.hide()
	legacy_bar = Bars.LegacyBar.new()
	fixed_bar = Bars.CachedBar.new()
	app.hud.add_child(legacy_bar)
	app.hud.add_child(fixed_bar)
	legacy_bar.hide()
	fixed_bar.hide()
	app.hud.hero_health_bar = fixed_bar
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
	panel = ColorRect.new()
	panel.position = Vector2(72, 20)
	panel.size = Vector2(1140, 482)
	panel.color = Color(0.015, 0.025, 0.035, 0.94)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	title = _label(panel, "HEALTH V10 | test fixture correction (~40 seconds)", 23)
	title.position = Vector2(16, 10)
	table = GridContainer.new()
	table.columns = 8
	table.position = Vector2(16, 52)
	table.add_theme_constant_override("h_separation", 17)
	table.add_theme_constant_override("v_separation", 4)
	panel.add_child(table)
	details = _label(panel, "Earlier probes used 1,000,000 hero HP: the old bar drew 9,999 ticks.\nA/B: old tick drawing. C/D/E: cached, merged, batched ticks.\nNormal HP comes from actual warrior stats; all groups stay at 60 Hz.\nSame 11 units, normal damage, FX/audio, and three automatic skills.\nAfter the result screenshot, PLAY NORMAL GAME uses normal HP for all units.", 18)
	details.position = Vector2(16, 272)
	run_button = Button.new()
	run_button.position = Vector2(16, 413)
	run_button.size = Vector2(490, 52)
	run_button.text = "RUN TEST (~40 seconds)"
	run_button.add_theme_font_size_override("font_size", 23)
	run_button.pressed.connect(_start)
	panel.add_child(run_button)
	play_button = Button.new()
	play_button.position = Vector2(530, 413)
	play_button.size = Vector2(480, 52)
	play_button.text = "PLAY NORMAL GAME"
	play_button.add_theme_font_size_override("font_size", 22)
	play_button.pressed.connect(_play_normal)
	play_button.hide()
	panel.add_child(play_button)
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
	play_button.hide()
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
	# Simulation and all other presentation remain V8. Only the bar variant
	# and the synthetic hero HP are varied, never the simulation tick rate.
	app.battle = PveBattle.new()
	legacy_bar.hide()
	fixed_bar.hide()
	app.hud.hero_health_bar = legacy_bar if phase < 2 else fixed_bar
	app.hud.hero_health_bar.show()
	app.battle.walk_bounds = app.lane_definition.walk_bounds
	audio.muted = false
	audio.music_volume = 0.55
	audio.sfx_volume = 0.65
	app.reset_training()
	app.set_window_active(true)
	app.hud.set_combat_input_enabled(false)
	get_tree().paused = true
	app.battle._wave_left = 10000.0
	initial_hero_hp = 1000000.0 if phase in [0, 2] else float(app.battle.stats.max_hp)
	app.battle.hero_hp = initial_hero_hp
	app.battle.max_hp = initial_hero_hp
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
	title.text = "HEALTH V10 RUNNING %d/5 | %s | keep foreground" % [phase + 1, PHASES[phase]]
	_update_table()
	for index: int in range(3):
		await get_tree().process_frame
	app.hud.hero_health_bar.draw_usec = 0
	app.hud.hero_health_bar.draw_count = 0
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
	var damaged: bool = app.battle.hero_hp < initial_hero_hp
	for unit: Dictionary in app.battle.units:
		damaged = damaged or float(unit.hp) < 1000000.0
	var physics: int = Engine.get_physics_frames() - first_physics
	results.append({"phase": PHASES[phase], "physics_hz": RATES[phase], "frames": intervals.size(), "seconds": seconds,
		"fps": intervals.size() / seconds, "late_fps": late_frames / maxf(0.001, late_time),
		"max_frame_ms": sorted[-1], "p95_frame_ms": sorted[mini(sorted.size() - 1, ceili(sorted.size() * 0.95) - 1)],
		"physics_steps": physics, "physics_per_frame": float(physics) / intervals.size(),
		"simulation_seconds": app.battle.elapsed, "sim_wall": app.battle.elapsed / seconds,
		"casts": cast_results.duplicate(true), "damage_resolved": damaged, "initial_hero_hp": initial_hero_hp, "final_hero_hp": app.battle.hero_hp, "deaths": app.battle.deaths,
		"tick_lines": ceili(initial_hero_hp / 100.0) - 1 if phase < 2 else HeroHealthBar.health_tick_lines(initial_hero_hp).size() / 2,
		"draw_usec": app.hud.hero_health_bar.draw_usec, "draw_count": app.hud.hero_health_bar.draw_count,
		"units_min": unit_min, "units_max": unit_max, "max_active_vfx": max_effects, "audio_cues_played": cues,
		"paused": get_tree().paused, "raw_script": app.battle.get_script() == preload("res://scripts/combat/pve_battle.gd")})
	print("[Health V10] ", JSON.stringify(results[-1]))
	_next_phase.call_deferred()

func _update_table() -> void:
	for child: Node in table.get_children():
		table.remove_child(child)
		child.queue_free()
	for text: String in ["Phase", "FPS", "LateFPS", "Max ms", "Phys/fr", "Sim/wall", "Max HP", "HP ticks"]:
		_label(table, text)
	for row: Dictionary in results:
		for text: String in [row.phase, "%.1f" % row.fps, "%.1f" % row.late_fps, "%.0f" % row.max_frame_ms, "%.2f" % row.physics_per_frame, "%.2f" % row.sim_wall, str(int(row.initial_hero_hp)), str(row.tick_lines)]:
			_label(table, text)
	if results.size() == 5:
		details.text = "All phases: 60 physics Hz, cap 8, real damage + FX + audio.\nCompare A/B for the synthetic-HP artifact, A/C for the drawing fix.\nD/E use ordinary hero HP. Sim/wall near 1.00 = normal speed.\nThe old V7-V9 FPS included an artificial 9,999-line health bar.\nSend this screen, then PLAY NORMAL GAME for real waves and controls."

func _play_normal() -> void:
	measuring = false
	running = false
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	legacy_bar.hide()
	fixed_bar.hide()
	app.hud.hero_health_bar = playable_bar
	playable_bar.show()
	app.reset_training()
	app.set_window_active(true)
	app.hud.set_combat_input_enabled(true)
	get_tree().paused = false
	panel.hide()
	get_node("/root/GraphicsManager").set_stats_visible(true, false)

func _finish() -> void:
	running = false
	_stop_audio()
	Engine.physics_ticks_per_second = original_rate
	Engine.max_physics_steps_per_frame = original_cap
	_update_table()
	var valid: bool = results.size() == 5 and not invalidated
	for index: int in range(results.size()):
		var row: Dictionary = results[index]
		valid = valid and row.units_min == 11 and row.units_max == 11 and row.damage_resolved and not row.paused
		valid = valid and row.physics_steps > 0 and row.simulation_seconds > 0.0 and row.casts.size() == 3
		valid = valid and row.max_active_vfx > 0 and row.audio_cues_played > 0 and row.raw_script and row.deaths == 0 and row.final_hero_hp > 0
		valid = valid and absf(row.simulation_seconds * row.physics_hz - row.physics_steps) <= 1.01
		for cast: Dictionary in row.casts:
			valid = valid and cast.accepted
		valid = valid and row.initial_hero_hp == (1000000.0 if index in [0, 2] else float(app.battle.stats.max_hp))
		valid = valid and row.tick_lines == (9999 if index == 0 else (113 if index == 2 else ceili(row.initial_hero_hp / 100.0) - 1))
	title.text = "HEALTH V10 DONE - send full screen" if valid else "INVALID - send full screen"
	run_button.text = "RUN AGAIN (already warmed this launch)"
	run_button.show()
	play_button.show()
	var report: Dictionary = {"version": "HEALTH V10", "run_count": run_count, "valid": valid, "invalidated": invalidated,
		"results": results, "catch_up_limit": 8,
		"limitations": "A/C deliberately reproduce synthetic million HP. B/D/E use normal hero HP but minions remain high-HP to keep count fixed. All are 60 Hz. Normal play resets all HP and removes phase sampling. First-use driver caches not cleared."}
	FileAccess.open("user://health-v10.json", FileAccess.WRITE).store_string(JSON.stringify(report, "  "))
	print("[Health V10 complete] ", JSON.stringify(report))
	if quick or OS.get_cmdline_user_args().has("--probe-verify"):
		_play_normal()
		valid = valid and app.battle.hero_hp == app.battle.stats.max_hp and app.battle.units.size() == 11 and not get_tree().paused and not panel.visible
		valid = valid and app.hud.hero_health_bar == playable_bar and app.battle._wave_left < 100.0
		app.queue_free()
		await get_tree().process_frame
		audio.queue_free()
		await get_tree().process_frame
		await get_tree().create_timer(0.7).timeout
		print("Health probe validation: ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		invalidated = true
