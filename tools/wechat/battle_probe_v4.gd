extends Node
## Inherited wrappers measure the original exported implementations.
const Meter = preload("res://diagnostics/probe_meter.gd")

class MemoryProgress extends ClimbProgress:
	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true

class ProfiledBattle extends PveBattle:
	const M = preload("res://diagnostics/probe_meter.gd")
	func step(delta: float, player_position: Vector2, facing: Vector2, moving: bool, attack_held: bool) -> void:
		var started := M.begin()
		super.step(delta, player_position, facing, moving, attack_held)
		M.end("simulation", started)
	func snapshot() -> Dictionary:
		var started := M.begin()
		var result := super.snapshot()
		M.end("snapshot", started)
		return result

class ProfiledHud extends TrainingHud:
	const M = preload("res://diagnostics/probe_meter.gd")
	func update_battle(state: Dictionary) -> void:
		if M.skip_hud:
			return
		var started := M.begin()
		super.update_battle(state)
		M.end("hud", started)
	func update_boss_locator(camera: Camera3D, hero_position: Vector2) -> void:
		if M.skip_hud:
			return
		var started := M.begin()
		super.update_boss_locator(camera, hero_position)
		M.end("locator", started)
	func update_state(elapsed: float, speed: float) -> void:
		if not M.skip_hud:
			super.update_state(elapsed, speed)

class ProfiledHero extends HeroView:
	const M = preload("res://diagnostics/probe_meter.gd")
	func _process(delta: float) -> void:
		if M.skip_animation:
			return
		var started := M.begin()
		super._process(delta)
		M.end("hero_animation", started)
	func sync_mobility(state: Dictionary) -> void:
		if M.skip_animation:
			return
		var started := M.begin()
		super.sync_mobility(state)
		M.end("hero_sync", started)
	func play_combat(event: Dictionary) -> void:
		if not M.skip_animation:
			super.play_combat(event)

class ProfiledApp extends TrainingApp:
	const M = preload("res://diagnostics/probe_meter.gd")
	func _ready() -> void:
		super._ready()
		var bounds: Rect2 = battle.walk_bounds
		battle = ProfiledBattle.new(floor_number, profession_id, selected_loadout)
		battle.walk_bounds = bounds
		_update_battle()
	func _physics_process(delta: float) -> void:
		var started := M.begin()
		super._physics_process(delta)
		M.end("physics_callback", started)
	func _process(delta: float) -> void:
		var started := M.begin()
		super._process(delta)
		M.end("idle_callback", started)
	func _update_battle() -> void:
		var started := M.begin()
		super._update_battle()
		M.end("view_sync", started)
	func _sync_structure_life(state: Dictionary, animate: bool = true) -> void:
		var started := M.begin()
		super._sync_structure_life(state, animate)
		M.end("structures", started)
	func _present_events() -> void:
		var started := M.begin()
		super._present_events()
		M.end("events", started)
	func _update_visual_surface() -> void:
		var started := M.begin()
		super._update_visual_surface()
		M.end("ground_rays", started)
	func _update_aim() -> void:
		var started := M.begin()
		super._update_aim()
		M.end("aim", started)

const PHASES: Array[String] = ["A BASE", "B HUD OFF", "C APP PHYS OFF", "D APP IDLE OFF", "E ANIM TICK OFF", "F BASE AGAIN"]
var app: TrainingApp
var audio: Node
var title: Label
var table: Label
var details: Label
var run_button: Button
var phase: int = -1
var phase_start: int = 0
var sample_start: int = 0
var previous_frame: int = 0
var warm_seconds: float = 2.0
var measure_seconds: float = 8.0
var frames: int = 0
var draws: float = 0.0
var simulation_start: float = 0.0
var unit_min: int = 0
var unit_max: int = 0
var intervals: Array[float] = []
var results: Array[Dictionary] = []
var mixer_states: Array[Dictionary] = []
var mixer_ids: Dictionary = {}
var frozen_modes: Array[Dictionary] = []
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
	Meter.enabled = false
	Meter.skip_hud = false
	Meter.skip_animation = false
	GraphicsQuality.set_choice("smooth", false)
	ShadowQuality.set_choice("off", false)
	get_node("/root/GraphicsManager").set_stats_visible(false, false)
	get_node("/root/GraphicsManager").refresh()
	audio = get_node("/root/AudioManager")
	app = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	var settings := app.prototype_settings
	var lane := app.lane_definition
	app.set_script(ProfiledApp)
	app.prototype_settings = settings
	app.lane_definition = lane
	app.get_node("HudLayer/TrainingHud").set_script(ProfiledHud)
	app.get_node("World/Hero").set_script(ProfiledHero)
	app.visual_style = "fresh_adventure"
	app.progress = MemoryProgress.new()
	app.get_node("World/Hero").style_id = "fresh_adventure"
	add_child(app)
	app.set_window_active(true)
	get_tree().node_added.connect(_on_node_added)
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	var panel := ColorRect.new()
	panel.position = Vector2(96, 22)
	panel.size = Vector2(1088, 450)
	panel.color = Color(0.015, 0.025, 0.035, 0.96)
	layer.add_child(panel)
	title = _label(layer, Vector2(112, 30), 23)
	title.text = "BATTLE V4 | function timings | audio off in every phase"
	table = _label(layer, Vector2(112, 70), 20)
	details = _label(layer, Vector2(112, 267), 19)
	run_button = Button.new()
	run_button.position = Vector2(112, 400)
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

func _label(parent: Node, point: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = point
	label.add_theme_font_size_override("font_size", font_size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _stop_audio() -> void:
	audio.muted = true
	audio._unlocked = false
	if audio._fade != null and audio._fade.is_valid():
		audio._fade.kill()
	for player: AudioStreamPlayer in audio._music + audio._voices:
		player.stop()

func _freeze() -> void:
	for node: Node in [app] + app.find_children("*", "", true, false):
		frozen_modes.append({"node": node, "mode": node.process_mode})
		node.process_mode = Node.PROCESS_MODE_DISABLED

func _unfreeze() -> void:
	for item: Dictionary in frozen_modes:
		if is_instance_valid(item.node):
			item.node.process_mode = item.mode
	frozen_modes.clear()

func _on_node_added(node: Node) -> void:
	if running and phase == 4 and node is AnimationMixer:
		_disable_mixer.call_deferred(node)

func _disable_mixer(node: Node) -> void:
	if not is_instance_valid(node) or not running or phase != 4 or not app.is_ancestor_of(node):
		return
	if mixer_ids.has(node.get_instance_id()):
		return
	mixer_ids[node.get_instance_id()] = true
	mixer_states.append({"node": node, "active": node.active})
	node.active = false

func _restore_mixers() -> void:
	for item: Dictionary in mixer_states:
		if is_instance_valid(item.node):
			item.node.active = item.active
	mixer_states.clear()
	mixer_ids.clear()

func _start() -> void:
	if running:
		return
	_unfreeze()
	results.clear()
	invalidated = false
	running = true
	title.text = "BATTLE V4 RUNNING | keep app in foreground"
	run_button.hide()
	phase = -1
	_next_phase()

func _next_phase() -> void:
	Meter.enabled = false
	_restore_mixers()
	phase += 1
	if phase >= PHASES.size():
		_finish()
		return
	Meter.skip_hud = false
	Meter.skip_animation = false
	app.set_physics_process(true)
	app.set_process(true)
	app.reset_training()
	app.set_window_active(true)
	get_tree().paused = false
	_stop_audio()
	Meter.skip_hud = phase == 1
	Meter.skip_animation = phase == 4
	app.set_physics_process(phase != 2)
	app.set_process(phase != 3)
	if phase == 4:
		for mixer: Node in app.find_children("*", "AnimationMixer", true, false):
			_disable_mixer(mixer)
	phase_start = Time.get_ticks_usec()
	sample_start = 0
	frames = 0
	draws = 0.0
	intervals.clear()
	_update_table()

func _process(_delta: float) -> void:
	if not running:
		return
	var now := Time.get_ticks_usec()
	if float(now - phase_start) / 1000000.0 < warm_seconds:
		return
	if sample_start == 0:
		sample_start = now
		previous_frame = now
		simulation_start = app.battle.elapsed
		unit_min = app.battle.units.size()
		unit_max = unit_min
		Meter.reset()
		Meter.enabled = true
		return
	frames += 1
	draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	intervals.append(float(now - previous_frame) / 1000.0)
	previous_frame = now
	unit_min = mini(unit_min, app.battle.units.size())
	unit_max = maxi(unit_max, app.battle.units.size())
	var seconds: float = float(now - sample_start) / 1000000.0
	if seconds < measure_seconds:
		return
	Meter.enabled = false
	intervals.sort()
	var report := Meter.snapshot(frames)
	var active_mixers: int = 0
	for mixer: AnimationMixer in app.find_children("*", "AnimationMixer", true, false):
		if mixer.active:
			active_mixers += 1
	var streams: int = 0
	for player: AudioStreamPlayer in audio._music + audio._voices:
		if player.playing:
			streams += 1
	report.merge({"phase": PHASES[phase], "fps": frames / seconds, "draw": draws / frames,
		"simulation_advance_seconds": app.battle.elapsed - simulation_start,
		"units_min": unit_min, "units_max": unit_max, "playing_streams": streams,
		"active_mixers": active_mixers, "paused": get_tree().paused,
		"p95_frame_ms": intervals[mini(intervals.size() - 1, int(ceil(intervals.size() * 0.95)) - 1)]})
	results.append(report)
	print("[BuffSolo V4] ", JSON.stringify(report))
	_next_phase()

func _update_table() -> void:
	var lines := PackedStringArray(["Phase                          FPS     Draw     physics calls / rendered frame"])
	for row: Dictionary in results:
		lines.append("%s    %.1f     %.0f       %.2f" % [row.phase, row.fps, row.draw, row.calls_per_frame.get("physics_callback", 0.0)])
	if running and phase < PHASES.size():
		lines.append("Running %d/6: %s ..." % [phase + 1, PHASES[phase]])
	table.text = "\n".join(lines)
	if not results.is_empty():
		var baseline: int = 5 if results.size() == 6 else 0
		var t: Dictionary = results[baseline].inclusive_ms_per_frame
		details.text = "%s: inclusive CPU ms / rendered frame (nested; DO NOT add)\nPhysics %.1f | Sim %.1f | ViewSync %.1f | HUD %.1f\nStructures %.1f | Snapshot %.1f | Events %.1f | Aim %.1f\nIdle %.1f | GroundRays %.1f | HeroAnim %.1f | HeroSync %.1f" % [
			"F" if baseline == 5 else "A",
			t.get("physics_callback", 0.0), t.get("simulation", 0.0), t.get("view_sync", 0.0), t.get("hud", 0.0),
			t.get("structures", 0.0), t.get("snapshot", 0.0), t.get("events", 0.0), t.get("aim", 0.0),
			t.get("idle_callback", 0.0), t.get("ground_rays", 0.0), t.get("hero_animation", 0.0), t.get("hero_sync", 0.0)]

func _finish() -> void:
	running = false
	Meter.enabled = false
	Meter.skip_hud = false
	Meter.skip_animation = false
	app.set_process(true)
	app.set_physics_process(true)
	_stop_audio()
	_freeze()
	title.text = "BATTLE V4 DONE - send full results screen" if not invalidated else "INVALID: app lost focus - run again"
	_update_table()
	run_button.text = "RUN AGAIN (~60 seconds)"
	run_button.show()
	var report := {"version": "BATTLE V4", "invalidated": invalidated, "results": results,
		"physics_ticks_per_second": Engine.physics_ticks_per_second,
		"max_physics_steps_per_frame": Engine.max_physics_steps_per_frame,
		"timings_are_inclusive": true}
	var file := FileAccess.open("user://battle-probe-v4.json", FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(report, "  "))
	print("[BuffSolo V4 complete] ", JSON.stringify(report))
	if quick:
		var valid: bool = results.size() == 6
		for i: int in range(results.size()):
			var row: Dictionary = results[i]
			valid = valid and row.playing_streams == 0 and not row.paused
			valid = valid and ((row.simulation_advance_seconds > 0.0) == (i != 2))
			valid = valid and ((row.raw_calls.get("physics_callback", 0) > 0) == (i != 2))
			valid = valid and ((row.raw_calls.get("idle_callback", 0) > 0) == (i != 3))
			valid = valid and ((row.raw_calls.get("hud", 0) > 0) == (i != 1 and i != 2))
			if i == 4:
				valid = valid and row.active_mixers == 0 and row.raw_calls.get("hero_animation", 0) == 0
			else:
				valid = valid and row.active_mixers > 0 and row.raw_calls.get("hero_animation", 0) > 0
		valid = valid and results[0].active_mixers == results[5].active_mixers
		_unfreeze()
		app.queue_free()
		await get_tree().process_frame
		print("Battle probe isolation smoke: ", "PASS" if valid else "FAIL")
		get_tree().quit(0 if valid else 1)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and running:
		invalidated = true
