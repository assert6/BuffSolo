extends Node3D
## Same engine and canvas path, with no game assets, AI, physics bodies or audio.

var cube: MeshInstance3D
var label: Label
var sample_start: int = 0
var frames: int = 0
var draws: float = 0.0
var process_ms: float = 0.0
var physics_ms: float = 0.0

func _ready() -> void:
	Engine.max_fps = 60
	var camera := Camera3D.new()
	camera.position = Vector3(0, 1.4, 4)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	cube = MeshInstance3D.new()
	cube.mesh = BoxMesh.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.15, 0.8, 0.45)
	cube.material_override = material
	add_child(cube)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-45, -25, 0)
	light.shadow_enabled = false
	add_child(light)
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(96, 80)
	label.add_theme_font_size_override("font_size", 24)
	layer.add_child(label)
	get_viewport().size_changed.connect(_quality)
	_quality()
	sample_start = Time.get_ticks_usec()

func _quality() -> void:
	var viewport := get_viewport()
	var size: Vector2 = viewport.get_texture().get_size()
	viewport.scaling_3d_scale = minf(1.0, minf(1280.0 / maxf(size.x, size.y), 720.0 / minf(size.x, size.y)))
	viewport.msaa_3d = Viewport.MSAA_DISABLED

func _process(delta: float) -> void:
	cube.rotate_y(delta * 0.5)
	frames += 1
	draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	process_ms += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	physics_ms += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
	# Wall-clock FPS stays meaningful even if the engine clamps a slow frame's delta.
	var seconds: float = float(Time.get_ticks_usec() - sample_start) / 1000000.0
	if seconds < 1.0:
		return
	var size: Vector2 = get_viewport().get_texture().get_size()
	label.text = "EMPTY V2: one rotating cube\nFPS %.1f (wall) | Draw %.0f\nViewport %dx%d | 3D scale %.2f\nProcess %.2f ms | Physics %.2f ms\nNo shadows / MSAA / gameplay / audio" % [
		frames / seconds, draws / frames, int(size.x), int(size.y), get_viewport().scaling_3d_scale,
		process_ms / frames, physics_ms / frames]
	sample_start = Time.get_ticks_usec()
	frames = 0
	draws = 0.0
	process_ms = 0.0
	physics_ms = 0.0
