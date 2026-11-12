extends SceneTree
## Exercise the real pools and renderer without dispatching fake combat events.
var failures: int = 0
var checks: int = 0
var view: BattleView
var camera: Camera3D
var seen_labels: Dictionary = {}
var seen_bodies: Dictionary = {}
var max_visible: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _run() -> void:
	view = BattleView.new()
	view.visual_style = "fresh_adventure"
	root.add_child(view)
	for index: int in range(3):
		var body: Node3D = view._body({"kind": ["melee", "ranged", "boss"][index], "team": 1, "radius": 0.32})
		body.position = Vector3(20 + index, 0, 0)
		body.rotation.y = 0.37
		body.visible = index != 1
		view.bodies[index] = body
	var first: Label3D = view._number_pool[0]
	first.text = "+42"
	first.position = Vector3(9, 2, 3)
	first.modulate = Color("87efac")
	var original_overlay: StandardMaterial3D = StandardMaterial3D.new()
	view._hit_flashes[view.bodies[0].get_instance_id()].meshes[0].material_overlay = original_overlay
	var labels_before: Array[Dictionary] = []
	for label: Label3D in view._number_pool:
		labels_before.append({"transform": label.transform, "text": label.text, "visible": label.visible, "color": label.modulate})
	var bodies_before: Array[Dictionary] = []
	for body: Node3D in view.bodies.values():
		bodies_before.append({"transform": body.transform, "visible": body.visible})
	var order_before: Array[Label3D] = view._available_numbers.duplicate()
	var rng_before: int = view.vfx._rng.state
	var last_event: int = view._last_event_id
	var refused: Dictionary = await view.warmup_feedback(Vector3.ZERO)
	check(refused.numbers == 0 and refused.hit_bodies == 0, "Warm-up refuses a running simulation")
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	camera.position = Vector3(7, 8, 10)
	root.add_child(camera)
	camera.look_at(Vector3(0, 1, 0))
	camera.make_current()
	paused = true
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.connect(_observe)
	var warmed: Dictionary = await view.warmup_feedback(Vector3.ZERO)
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_pre_draw.disconnect(_observe)
		check(seen_labels.size() == BattleView.NUMBER_CAPACITY, "Every actual number instance and every digit enter rendered frames")
		check(seen_bodies.size() == 3, "Melee, ranged and boss overlays enter the camera frustum")
		check(max_visible <= BattleView.FEEDBACK_WARMUP_BATCH, "Loading draws only bounded batches")
	check(warmed == {"numbers": 128, "hit_bodies": 3}, "All numbers and loaded hit materials are warmed")
	var restored: bool = true
	for index: int in range(view._number_pool.size()):
		var label: Label3D = view._number_pool[index]
		var saved: Dictionary = labels_before[index]
		restored = restored and label.transform == saved.transform and label.text == saved.text and label.visible == saved.visible and label.modulate == saved.color
	check(restored, "Number transforms, original text, visibility and color are restored")
	restored = true
	for index: int in range(bodies_before.size()):
		var body: Node3D = view.bodies[index]
		restored = restored and body.transform == bodies_before[index].transform and body.visible == bodies_before[index].visible
	check(restored, "Body position, rotation and original visibility are restored")
	check(view._hit_flashes[view.bodies[0].get_instance_id()].meshes[0].material_overlay == original_overlay, "Existing overlay is restored instead of discarded")
	check(view._available_numbers == order_before, "Number pool retains the exact LIFO order")
	check(view._effects.is_empty() and view._active_flashes.is_empty() and view.vfx.active_count() == 0, "Warm-up leaves no active feedback or FX")
	check(view.vfx._rng.state == rng_before and view._last_event_id == last_event, "Warm-up consumes no random state or combat events")
	view._number(Vector3(0, 2, 0), 85)
	check(view._effects[0].node == order_before.back() and view._effects[0].node.text == "-85", "The next real hit uses the warmed pool entry with its correct amount")
	refused = await view.warmup_feedback(Vector3.ZERO)
	check(refused.numbers == 0 and view._effects[0].node.text == "-85", "Warm-up refuses active damage feedback")
	view.clear()
	var body: Node3D = view._body({"kind": "melee", "team": 1, "radius": 0.32})
	view.bodies[0] = body
	view._flash_body(body)
	refused = await view.warmup_feedback(Vector3.ZERO)
	check(refused.hit_bodies == 0 and view._active_flashes.size() == 1, "Warm-up refuses active hit flashes")
	paused = false
	view.queue_free()
	camera.queue_free()
	await process_frame
	print("Feedback warm-up: %d checks, %d failures; visible labels %d, bodies %d" % [checks, failures, seen_labels.size(), seen_bodies.size()])
	quit(1 if failures else 0)

func _observe() -> void:
	var visible: int = 0
	for label: Label3D in view._number_pool:
		if label.is_visible_in_tree() and label.text == "+-0123456789" and camera.is_position_in_frustum(label.global_position):
			seen_labels[label.get_instance_id()] = true
			visible += 1
	for body: Node3D in view.bodies.values():
		var flash: Dictionary = view._hit_flashes[body.get_instance_id()]
		if body.is_visible_in_tree() and camera.is_position_in_frustum(body.global_position) and flash.meshes[0].material_overlay == flash.material:
			seen_bodies[body.get_instance_id()] = true
			visible += 1
	max_visible = maxi(max_visible, visible)
