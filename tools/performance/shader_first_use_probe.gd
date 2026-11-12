extends Node
## Local WebGL reproduction only. Never included in the playable phone build.
var bridge
var view: BattleView

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	bridge = JavaScriptBridge.get_interface("CompileProbe")
	bridge.phase("setup")
	view = BattleView.new()
	view.visual_style = "fresh_adventure"
	add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 16.0
	camera.position = Vector3(7, 8, 10)
	add_child(camera)
	camera.look_at(Vector3(0, 1, 0))
	camera.make_current()
	var body := view._body({"kind": "melee", "team": 1, "radius": 0.32})
	view.bodies[1] = body
	get_tree().paused = true
	await _frames()
	bridge.phase("vfx-warmup")
	await view.vfx.warmup_render(Vector3.ZERO)
	await _frames()
	if view.has_method("warmup_feedback"):
		bridge.phase("feedback-warmup")
		await view.warmup_feedback(Vector3.ZERO)
		await _frames()
	bridge.phase("hit-overlay-first")
	view._flash_body(body)
	await _frames()
	view._clear_hit_overlay(view._hit_flashes[body.get_instance_id()])
	bridge.phase("number-first")
	view._number(Vector3(0, 1.8, 0), 85.0, false, 1)
	await _frames()
	bridge.phase("number-repeat")
	view._number(Vector3(1, 1.8, 0), 1234567890.0, true, 2)
	await _frames()
	bridge.phase("deaths")
	for index: int in range(4):
		view.vfx.play({"kind": "death", "position": Vector2(index, 0), "target_id": index + 1})
	await _frames()
	bridge.done()

func _frames() -> void:
	for frame: int in range(3):
		await RenderingServer.frame_post_draw
