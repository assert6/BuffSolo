extends Node
## Standalone diagnostic main scene, injected into a separate build only.
const Metrics = preload("res://perf/metrics.gd")
const Logic = preload("res://perf/logic_benchmark.gd")
var app: Node
var frames: Array = []
var draws: Array = []
var primitives: Array = []
var nodes: Array = []
var capture: bool = false
var previous: int = 0
var results: Array = []
var label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 60
	# Exercise the real lobby/loading flow without synthetic units or profiling.
	if OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.search", true)).contains("play=1"):
		get_node("/root/AudioManager").muted = true
		get_node("/root/AudioManager")._apply_volumes()
		add_child(load("res://scenes/app/game.tscn").instantiate())
		return
	# Preserve the original shadow quality for like-for-like comparisons.
	# Separate low-shadow cases measure the new mobile/Web default.
	ShadowQuality.set_choice("high", false)
	label = Label.new()
	label.position = Vector2(12, 70)
	label.add_theme_color_override("font_color", Color.YELLOW)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	layer.add_child(label)
	var staged: bool = OS.has_feature("web") and str(JavaScriptBridge.eval("window.location.search", true)).contains("staged=1")
	var loading: BattleLoading
	if staged:
		loading = BattleLoading.new()
		add_child(loading)
		await _wait_frames(2)
	var setup_start := Time.get_ticks_usec()
	if staged:
		capture = true
		previous = setup_start
	var packed: PackedScene = load("res://scenes/app/app.tscn")
	var resource_ms: float = float(Time.get_ticks_usec() - setup_start) / 1000.0
	var instantiate_start: int = Time.get_ticks_usec()
	app = packed.instantiate()
	var instantiate_ms: float = float(Time.get_ticks_usec() - instantiate_start) / 1000.0
	app.visual_style = "fresh_adventure"
	app.staged_loading = staged
	if staged:
		app.loading_progress.connect(loading.update_progress)
	var ready_start: int = Time.get_ticks_usec()
	add_child(app)
	var ready_first_slice_ms: float = float(Time.get_ticks_usec() - ready_start) / 1000.0
	get_node("/root/AudioManager").muted = true
	get_node("/root/AudioManager")._apply_volumes()
	var setup_ms := float(Time.get_ticks_usec() - setup_start) / 1000.0
	if staged:
		if not app.is_prepared():
			await app.preparation_finished
		loading.queue_free()
	# First frames include scene/shader warm-up, not network download time.
	capture = true
	if not staged:
		previous = Time.get_ticks_usec()
	await _wait_frames(60)
	capture = false
	var startup := Metrics.stats(frames)
	frames.clear()
	var cases: Array = [
		{"name":"baseline_35", "minions":32},
		{"name":"shadows_off_35", "minions":32, "shadows":false},
		{"name":"low_shadows_35", "minions":32, "shadow_quality":"low"},
		{"name":"msaa_off_35", "minions":32, "msaa":false},
		{"name":"half_3d_35", "minions":32, "scale":0.5},
		{"name":"baseline_35_repeat", "minions":32},
		{"name":"baseline_11", "minions":8},
		{"name":"baseline_63", "minions":60},
		{"name":"shadows_off_63", "minions":60, "shadows":false},
		{"name":"low_shadows_63", "minions":60, "shadow_quality":"low"},
		{"name":"half_3d_63", "minions":60, "scale":0.5},
		{"name":"baseline_63_repeat", "minions":60},
		{"name":"aim_35", "minions":32, "aim":true},
		{"name":"baseline_35_final", "minions":32},
	]
	if staged:
		cases.clear()
	for config: Dictionary in cases:
		await _scenario(config)
	label.text = "Measuring CPU logic..."
	await get_tree().process_frame
	var logic: Dictionary = {} if staged else Logic.run()
	var result := {"engine":Engine.get_version_info().string, "platform":OS.get_name(), "debug_build":OS.is_debug_build(), "gpu":RenderingServer.get_video_adapter_name(), "processor":OS.get_processor_name(), "viewport":str(get_viewport().get_visible_rect().size), "fps_cap":60, "scene_setup_ms":setup_ms, "startup_first_60_frames_ms":startup, "render_scenarios":results, "logic":logic, "notes":"Synthetic crowd with normal health-bar maxima and attack=1 to avoid deaths, fixed hero/camera, no player skill casts except aim case; audio muted for consistency; 60-frame warmup + 180-frame sample per case. Frame times include browser scheduling/vsync. No GPU timestamp measurement; nested timing categories must not be summed. This diagnostic is not a shipping build."}
	result["staged_startup"] = staged
	result["startup_stages_ms"] = app.startup_timings.duplicate()
	result["scene_resource_load_ms"] = resource_ms
	result["scene_instantiate_ms"] = instantiate_ms
	result["scene_ready_first_slice_ms"] = ready_first_slice_ms
	if staged:
		result.notes = "Staged startup only: frame intervals include scene construction/preparation and 60 frames after completion, excluding downloads; not directly comparable to the synchronous first-60-frame window."
	var payload := JSON.stringify(result)
	if OS.has_feature("web"):
		JavaScriptBridge.eval("fetch('/__benchmark_result',{method:'POST',headers:{'Content-Type':'application/json'},body:" + JSON.stringify(payload) + "}).catch(()=>{}); document.body.dataset.benchmarkDone='true';", true)
		print("PERF_COMPLETE")
		label.text = "Complete: result sent to local server"
		app.set_physics_process(false)
	else:
		var args := OS.get_cmdline_user_args()
		var file := FileAccess.open(args[0] if not args.is_empty() else "user://performance.json", FileAccess.WRITE)
		file.store_string(payload)
		file.close()
		print("PERF_COMPLETE")
		get_tree().quit()

func _scenario(config: Dictionary) -> void:
	Metrics.recording = false
	app.battle_view.clear()
	app.battle = Logic._fixture(int(config.minions))
	# The CPU fixture uses 1e9 HP; never render it: the hero health bar draws
	# one tick per 100 HP. Keep realistic maxima and reduce attack instead.
	app.battle.hero_hp = 1100.0
	app.battle.max_hp = 1100.0
	for unit: Dictionary in app.battle.units:
		var health: float = 180.0
		match str(unit.kind):
			"ranged": health = 110.0
			"tower": health = 1200.0
			"core": health = 3500.0
		unit.hp = health
		unit.max_hp = health
		unit.attack = 1.0
	app.movement.position = Vector2(-3, 0)
	app.movement.previous_position = app.movement.position
	app.battle.hero_position = app.movement.position
	app.camera_rig.position = app._camera_target()
	app._aim_slot = "damage" if config.get("aim", false) else ""
	app._aim_direction = Vector2.RIGHT
	get_viewport().msaa_3d = Viewport.MSAA_2X if config.get("msaa", true) else Viewport.MSAA_DISABLED
	get_viewport().scaling_3d_scale = float(config.get("scale", 1.0))
	for light: Node in app.map_view.find_children("*", "DirectionalLight3D", true, false):
		if light.name != "FreshSkyFill":
			ShadowQuality.apply(light, str(config.get("shadow_quality", "high")))
			light.shadow_enabled = bool(config.get("shadows", true))
	app._update_battle()
	label.text = "Performance: " + str(config.name)
	await _wait_frames(60)
	Metrics.samples.clear()
	frames.clear()
	draws.clear()
	primitives.clear()
	nodes.clear()
	previous = Time.get_ticks_usec()
	var simulation_start: float = app.battle.elapsed
	capture = true
	Metrics.recording = true
	await _wait_frames(180)
	Metrics.recording = false
	capture = false
	var active: bool = not get_tree().paused and app.battle.elapsed > simulation_start and Metrics.samples.has("step")
	var stable_units: bool = app.battle.units.size() == int(config.minions) + 3
	var browser_visible: bool = bool(JavaScriptBridge.eval("document.visibilityState === 'visible'", true)) if OS.has_feature("web") else true
	results.append({"name":config.name, "units":app.battle.units.size(), "fixture_valid":active and stable_units and browser_visible, "browser_visible_at_end":browser_visible, "frame_ms":Metrics.stats(frames), "cpu_ms":Metrics.report(), "draw_calls":Metrics.stats(draws), "primitives":Metrics.stats(primitives), "nodes":Metrics.stats(nodes), "viewport":str(get_viewport().get_visible_rect().size), "scale_3d":get_viewport().scaling_3d_scale, "simulation_seconds":app.battle.elapsed - simulation_start, "paused_at_end":get_tree().paused, "focus_pause_disabled_in_probe":true})
	print("PERF_SCENARIO " + JSON.stringify(results[-1]))

func _wait_frames(count: int) -> void:
	for index: int in range(count):
		await get_tree().process_frame

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	if capture:
		frames.append(float(now - previous) / 1000.0)
		draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		primitives.append(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		nodes.append(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	previous = now
