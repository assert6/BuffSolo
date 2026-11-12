extends SceneTree
const Meter = preload("res://diagnostics/hitch_meter_v12.gd")
var failures: int = 0
var checks: int = 0
var rendered_groups: int = 0
var visible_groups: Dictionary = {}
var max_visible_per_frame: int = 0
var view: CombatVfx
var camera: Camera3D

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	var meter_v13: Variant = Meter
	Meter.set_active(false)
	Meter.records.clear()
	Meter.worst.clear()
	Meter.count = 0
	Meter.set_active(true)
	Meter.finish_frame(1000000, 0)
	Meter.totals[Meter.VFX] = 12000
	Meter.finish_frame(1016000, 2000)
	check(Meter.records.is_empty(), "Ordinary frames do not count as hitches")
	Meter.totals[Meter.PHYSICS] = 40000
	Meter.steps = 3
	if OS.get_cmdline_user_args().has("--all-instances"):
		meter_v13.part_created("dust_9")
	Meter.finish_frame(1516000, 300000)
	check(Meter.count == 1 and Meter.worst.wall_ms == 500.0 and Meter.worst.submit_ms == 300.0, "Post-draw wall gap and submission interval retain their units")
	check(Meter.worst.cpu_us[Meter.VFX] == 0 and Meter.worst.cpu_us[Meter.PHYSICS] == 40000 and Meter.worst.physics_steps == 3, "Hitch contains only work in its own frame interval")
	if OS.get_cmdline_user_args().has("--all-instances"):
		check(Meter.worst.parts_by_pool == {"dust_9": 1} and meter_v13.parts_by_pool.is_empty(), "Allocation origin survives the per-frame counter reset")
	Meter.set_active(false)
	Meter.finish_frame(5000000, 0)
	Meter.set_active(true)
	Meter.finish_frame(10000000, 0)
	check(Meter.count == 1, "Loading, pause, and resume gaps are excluded")
	for index: int in range(20):
		Meter.finish_frame(10200000 + index * 200000, 1000)
	check(Meter.records.size() == Meter.CAPACITY and Meter.count == 21, "History is bounded while retaining the true count")
	check(Meter.worst.wall_ms == 500.0 and not Meter.overlay().is_empty(), "Worst hitch remains available after newer smaller hitches")
	if OS.get_cmdline_user_args().has("--gl-trace"):
		var gl_report: Dictionary = {"measured_calls": 12, "gl_ms": 501, "slowest": "bufferSubData", "slowest_ms": 490,
			"hooks": 20, "failed_hooks": 0, "top": [{"name": "bufferSubData", "ms": 501, "calls": 12, "max_ms": 490}],
			"compile": 0, "link": 0, "texture_calls": 0, "buffer_calls": 12, "buffer_bytes": 8192, "largest_buffer": 4096}
		meter_v13.finish_frame(20000000, 510000, gl_report)
		check(Meter.worst.gl == gl_report and Meter.overlay().contains("bufferSubData"), "GL report is attached to the same saved worst interval and displayed")
		meter_v13.finish_frame(20016000, 2000, {})
		check(Meter.worst.gl == gl_report, "Later ordinary frame cannot overwrite a saved GL diagnosis")
	Meter.set_active(false)
	view = CombatVfx.new()
	view.visual_style = "fresh_adventure"
	root.add_child(view)
	var saved: Dictionary = {}
	for group: Node3D in view.get_children():
		var visibility: Array[bool] = []
		for child: Node3D in group.get_children():
			visibility.append(child.visible)
		saved[group.get_instance_id()] = {"transform": group.transform, "visible": group.visible, "children": visibility}
	var random_state: int = view._rng.state
	var group_count: int = view.get_child_count()
	check(view.active_count() == 0 and is_instance_valid(view._aura) and not view._aura.visible, "Preparation includes an inactive persistent rage aura")
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	camera.position = Vector3(7, 8, 10)
	root.add_child(camera)
	camera.look_at(Vector3(0, 1, 0))
	camera.make_current()
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.connect(_observe_render)
	paused = true
	var warmed: int = await view.warmup_render(Vector3.ZERO)
	var expected: int = view._effect_pools.size() + 1
	if OS.get_cmdline_user_args().has("--all-instances"):
		expected = 1
		for pool: Array in view._effect_pools.values():
			expected += pool.size()
	check(warmed == expected, "Expected prepared instances and the rage aura are offered to the renderer")
	check(view._rng.state == random_state and view.active_count() == 0 and view.get_child_count() == group_count, "Render preparation creates no combat events, active effects, or RNG changes")
	var restored: bool = true
	for group: Node3D in view.get_children():
		var state: Dictionary = saved[group.get_instance_id()]
		restored = restored and group.transform == state.transform and group.visible == state.visible
		var children: Array[Node] = group.get_children()
		for index: int in range(children.size()):
			restored = restored and children[index].visible == state.children[index]
	check(restored, "Every pool transform and child visibility is restored after warm-up")
	if DisplayServer.get_name() != "headless":
		check(visible_groups.size() == warmed and rendered_groups >= warmed, "Every warm group really entered the camera frustum in submitted frames")
		if OS.get_cmdline_user_args().has("--all-instances"):
			check(max_visible_per_frame <= 4, "Visible warm-up groups remain bounded per loading frame")
		RenderingServer.frame_pre_draw.disconnect(_observe_render)
	view.sync_hero(Vector2.ZERO, 5.0)
	check(view._aura.visible and view._aura.get_child(0).visible, "First real rage can show the prebuilt aura")
	var refused: int = await view.warmup_render(Vector3.ZERO)
	check(refused == 0 and view.active_count() == 1, "Warm-up refuses to disturb an active effect")
	paused = false
	view.queue_free()
	camera.queue_free()
	await process_frame
	print("V12 hitch / warm-up checks: %d, failures: %d; submitted groups: %d" % [checks, failures, visible_groups.size()])
	quit(1 if failures else 0)

func _observe_render() -> void:
	var visible_this_frame: int = 0
	for group: Node3D in view.get_children():
		if not group.visible:
			continue
		for child: Node3D in group.get_children():
			if child.visible and camera.is_position_in_frustum(child.global_position):
				visible_groups[group.get_instance_id()] = true
				rendered_groups += 1
				visible_this_frame += 1
				break
	max_visible_per_frame = maxi(max_visible_per_frame, visible_this_frame)
