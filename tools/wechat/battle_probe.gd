extends Node
## Diagnostic entry only. Original game scripts/assets stay byte-identical.

class MemoryProgress extends ClimbProgress:
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

const PHASES: Array[String] = ["A FULL", "B AUDIO OFF", "C 3D OFF", "D FROZEN", "E FROZEN+3D OFF", "F FULL AGAIN"]
var app: TrainingApp
var audio: Node
var title: Label
var table: Label
var run_button: Button
var stage: int = -1
var stage_start: int = 0
var sample_start: int = 0
var warm_seconds: float = 2.0
var measure_seconds: float = 8.0
var frames: int = 0
var sums: Vector3 = Vector3.ZERO
var intervals: Array[float] = []
var previous_frame: int = 0
var simulation_start: float = 0.0
var unit_min: int = 0
var unit_max: int = 0
var results: Array[Dictionary] = []
var modes: Array[Dictionary] = []
var running: bool = false
var invalidated: bool = false
var quick: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 60
	quick = OS.get_cmdline_user_args().has("--probe-quick")
	if quick:
		warm_seconds = 0.2
		measure_seconds = 0.8
	GraphicsQuality.set_choice("smooth", false)
	ShadowQuality.set_choice("off", false)
	get_node("/root/GraphicsManager").set_stats_visible(false, false)
	get_node("/root/GraphicsManager").refresh()
	audio = get_node("/root/AudioManager")
	app = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	app.progress = MemoryProgress.new()
	app.get_node("World/Hero").style_id = "fresh_adventure"
	add_child(app)
	app.set_window_active(true)
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var panel := ColorRect.new()
	panel.position = Vector2(96, 38)
	panel.size = Vector2(1088, 365)
	panel.color = Color(0.015, 0.025, 0.035, 0.94)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(panel)
	title = Label.new()
	title.position = Vector2(112, 48)
	title.add_theme_font_size_override("font_size", 23)
	title.text = "BATTLE V3 | six comparisons | keep app in foreground"
	layer.add_child(title)
	table = Label.new()
	table.position = Vector2(112, 90)
	table.add_theme_font_size_override("font_size", 20)
	layer.add_child(table)
	run_button = Button.new()
	run_button.position = Vector2(112, 334)
	run_button.size = Vector2(440, 55)
	run_button.text = "RUN TEST (~60 seconds)"
	run_button.add_theme_font_size_override("font_size", 24)
	run_button.pressed.connect(_start)
	layer.add_child(run_button)
	_stop_audio()
	_freeze()
	_update_table()
	if OS.get_cmdline_user_args().has("--probe-auto"):
		_start.call_deferred()

func _start() -> void:
	if running:
		return
	results.clear()
	invalidated = false
	running = true
	run_button.hide()
	stage = -1
	_next_stage()

func _stop_audio() -> void:
	audio.muted = true
	audio._unlocked = false
	if audio._fade != null and audio._fade.is_valid():
		audio._fade.kill()
	for player: AudioStreamPlayer in audio._music + audio._voices:
		player.stop()
	# Stopping streams, rather than setting bus volume to zero, removes playback.

func _enable_audio() -> void:
	# Only transient test settings; do not call setters that persist preferences.
	audio.muted = false
	audio.music_volume = 0.35
	audio.sfx_volume = 0.75
	audio._unlocked = true
	audio._apply_volumes()
	audio.begin_battle()

func _freeze() -> void:
	if not modes.is_empty():
		return
	var nodes: Array[Node] = [app]
	nodes.append_array(app.find_children("*", "", true, false))
	for node: Node in nodes:
		modes.append({"node": node, "mode": node.process_mode})
		node.process_mode = Node.PROCESS_MODE_DISABLED

func _unfreeze() -> void:
	for item: Dictionary in modes:
		if is_instance_valid(item.node):
			item.node.process_mode = item.mode
	modes.clear()

func _next_stage() -> void:
	stage += 1
	if stage >= PHASES.size():
		_finish()
		return
	get_viewport().disable_3d = false
	if stage != 3 and stage != 4:
		_unfreeze()
		app.reset_training()
		app.set_window_active(true)
		get_tree().paused = false
	if stage == 0 or stage == 5:
		_enable_audio()
	else:
		_stop_audio()
	if stage == 3:
		_freeze() # D/E share exactly the same snapshot produced at the end of C.
	get_viewport().disable_3d = stage == 2 or stage == 4
	stage_start = Time.get_ticks_usec()
	sample_start = 0
	frames = 0
	sums = Vector3.ZERO
	intervals.clear()
	previous_frame = 0
	simulation_start = app.battle.elapsed
	_update_table()

func _process(_delta: float) -> void:
	if not running:
		return
	var now: int = Time.get_ticks_usec()
	if float(now - stage_start) / 1000000.0 < warm_seconds:
		return
	if sample_start == 0:
		sample_start = now
		previous_frame = now
		unit_min = app.battle.units.size()
		unit_max = unit_min
		return
	frames += 1
	intervals.append(float(now - previous_frame) / 1000.0)
	previous_frame = now
	sums += Vector3(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
	unit_min = mini(unit_min, app.battle.units.size())
	unit_max = maxi(unit_max, app.battle.units.size())
	var elapsed: float = float(now - sample_start) / 1000000.0
	if elapsed < measure_seconds:
		return
	intervals.sort()
	var active_streams: int = 0
	for player: AudioStreamPlayer in audio._music + audio._voices:
		if player.playing:
			active_streams += 1
	results.append({"phase": PHASES[stage], "fps": frames / elapsed, "draw": sums.x / frames,
		"process_ms": sums.y / frames, "physics_ms": sums.z / frames,
		"p95_frame_ms": intervals[mini(intervals.size() - 1, int(ceil(intervals.size() * 0.95)) - 1)],
		"units_min": unit_min, "units_max": unit_max, "playing_streams": active_streams,
		"frozen_nodes": modes.size(), "disable_3d": get_viewport().disable_3d,
		"simulation_advance_seconds": app.battle.elapsed - simulation_start,
		"tree_paused": get_tree().paused, "visible_throughout": not invalidated})
	print("[BuffSolo battle probe] ", JSON.stringify(results.back()))
	_next_stage()

func _update_table() -> void:
	var lines := PackedStringArray(["Phase                         FPS      Draw       Process / Physics (ms)"])
	for row: Dictionary in results:
		lines.append("%s    %.1f      %.0f         %.2f / %.2f" % [row.phase, row.fps, row.draw, row.process_ms, row.physics_ms])
	if running and stage < PHASES.size():
		lines.append("Running %d/6: %s ..." % [stage + 1, PHASES[stage]])
	table.text = "\n".join(lines)

func _finish() -> void:
	running = false
	_stop_audio()
	_freeze()
	get_viewport().disable_3d = false
	title.text = "BATTLE V3 DONE - send this results screen" if not invalidated else "INVALID: app lost focus - tap RUN again"
	_update_table()
	run_button.text = "RUN AGAIN (~60 seconds)"
	run_button.show()
	var output := {"version": "BATTLE V3", "wall_clock_fps": true, "invalidated": invalidated, "results": results}
	var file := FileAccess.open("user://battle-probe-v3.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(output, "  "))
	print("[BuffSolo battle probe complete] ", JSON.stringify(output))
	if quick:
		# Smoke checks validate the isolation switches, not desktop/phone speed.
		var valid: bool = results.size() == 6
		for i: int in range(results.size()):
			valid = valid and (results[i].disable_3d == (i == 2 or i == 4))
			valid = valid and ((results[i].frozen_nodes > 0) == (i == 3 or i == 4))
			valid = valid and not results[i].tree_paused
			valid = valid and ((results[i].simulation_advance_seconds > 0.0) == (i != 3 and i != 4))
			if i > 0 and i < 5:
				valid = valid and results[i].playing_streams == 0
		_unfreeze()
		app.queue_free()
		await get_tree().process_frame
		print("Battle probe isolation smoke: ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		invalidated = true
