class_name TrainingApp
extends Node

signal home_requested

@export var prototype_settings: PrototypeSettings
@export var lane_definition: LaneDefinition

@onready var world: Node3D = $World
@onready var map_view: LaneMap = $World/LaneMap
@onready var hero: HeroView = $World/Hero
@onready var ground_ray: RayCast3D = $World/GroundRay
@onready var camera_rig: Node3D = $World/CameraRig
@onready var camera: Camera3D = $World/CameraRig/Camera3D
@onready var hud: TrainingHud = $HudLayer/TrainingHud

var runtime_settings: PrototypeSettings
var movement: PrototypeMovement
var _focused: bool = true
var _hud_accumulator: float = 0.0
var visual_style: String = "dark_epic"
var _style_button: Button
var material_test_enabled: bool = true
var _material_button: Button


func _ready() -> void:
	BuildConfig.debug_log("BuffSolo build: " + BuildConfig.MODE)
	_register_input_actions()
	runtime_settings = prototype_settings.duplicate(true) as PrototypeSettings
	movement = PrototypeMovement.new(runtime_settings, lane_definition)
	map_view.build(lane_definition, visual_style, material_test_enabled)
	hero.set_style(visual_style)
	hud.setup(runtime_settings)
	hud.parameter_changed.connect(_on_parameter_changed)
	hud.reset_requested.connect(reset_training)
	hud.modal_changed.connect(_on_modal_changed)
	hud.home_requested.connect(func() -> void: home_requested.emit())
	_build_style_switch()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = runtime_settings.camera_fov_degrees
	reset_training()
	_update_camera_pose()


func _build_style_switch() -> void:
	_style_button = Button.new()
	_style_button.name = "VisualStyleSwitch"
	_style_button.position = Vector2(24, 340)
	_style_button.custom_minimum_size = Vector2(244, 40)
	_style_button.focus_mode = Control.FOCUS_NONE
	_style_button.text = "当前：暗黑  /  切换清新"
	_style_button.pressed.connect(func() -> void:
		set_visual_style("fresh_adventure" if visual_style == "dark_epic" else "dark_epic")
	)
	hud.add_child(_style_button)
	_material_button = Button.new()
	_material_button.name = "MaterialTestSwitch"
	_material_button.position = Vector2(24, 386)
	_material_button.custom_minimum_size = Vector2(244, 40)
	_material_button.focus_mode = Control.FOCUS_NONE
	_material_button.text = "材质：测试  /  切换原版"
	_material_button.pressed.connect(func() -> void: set_material_test(not material_test_enabled))
	hud.add_child(_material_button)


func set_material_test(enabled: bool) -> void:
	if material_test_enabled == enabled:
		return
	_clear_input()
	material_test_enabled = enabled
	map_view.build(lane_definition, visual_style, material_test_enabled)
	_material_button.text = "材质：测试  /  切换原版" if enabled else "材质：原版  /  切换测试"
	_update_visual_surface()


func set_visual_style(value: String) -> void:
	if value not in ["dark_epic", "fresh_adventure"] or value == visual_style:
		return
	_clear_input()
	visual_style = value
	map_view.build(lane_definition, visual_style, material_test_enabled)
	hero.set_style(visual_style)
	_update_visual_surface()
	_style_button.text = "当前：暗黑  /  切换清新" if value == "dark_epic" else "当前：清新  /  切换暗黑"
	_material_button.visible = value == "dark_epic"


func _physics_process(delta: float) -> void:
	if movement == null or get_tree().paused:
		return
	var axis: Vector2 = hud.joystick.axis
	if axis.length_squared() < 0.0001:
		axis = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	movement.step(_screen_movement_direction(axis), delta)
	hero.movement_speed = movement.velocity.length()
	hero.facing_direction = movement.facing


func _process(delta: float) -> void:
	if movement == null:
		return
	if not get_tree().paused:
		var fraction: float = clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
		var point: Vector2 = movement.previous_position.lerp(movement.position, fraction)
		hero.position = Vector3(point.x, 0.0, point.y)
		_update_visual_surface()
		var target: Vector3 = _camera_target()
		camera_rig.position = camera_rig.position.lerp(target, 1.0 - exp(-runtime_settings.camera_follow * delta))
	hud.hero_health_bar.follow_world_point(camera, hero.global_position + Vector3.UP * 2.2)
	_hud_accumulator += delta
	if _hud_accumulator >= 0.1:
		_hud_accumulator = 0.0
		hud.update_state(float(movement.tick) / 60.0, movement.velocity.length())


func _input(event: InputEvent) -> void:
	if movement == null:
		return
	if event.is_action_pressed("pause"):
		hud.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reset_training") and not hud.is_modal_open():
		reset_training()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_window_active(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_window_active(true)


func set_window_active(active: bool) -> void:
	if _focused == active:
		return
	_focused = active
	if movement != null and is_instance_valid(hud):
		_clear_input()
		_sync_pause()


func reset_training() -> void:
	_clear_input()
	movement.reset()
	hero.position = Vector3(movement.position.x, 0.0, movement.position.y)
	hero.reset_pose()
	_update_visual_surface()
	camera_rig.position = _camera_target()
	hud.update_state(0.0, 0.0)
	hud.hero_health_bar.set_health(hud.hero_health_bar.max_health, hud.hero_health_bar.max_health)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		hud.set_preview_health(hud.hero_health_bar.max_health)


func _camera_target() -> Vector3:
	return Vector3(clampf(movement.position.x + 2.1, lane_definition.walk_bounds.position.x + 9.0, lane_definition.walk_bounds.end.x - 9.0), 0.0, movement.position.y * 0.55)


func _update_visual_surface() -> void:
	# 中心射线确定角色脚底；圆圈边缘取最高命中面，跨台阶时不会钻进高处表面。
	var point: Vector3 = hero.position
	var feet_height: float = _surface_at(point.x, point.z, point.y)
	var ring_height: float = feet_height
	for offset: Vector2 in [Vector2(0.71, 0), Vector2(-0.71, 0), Vector2(0, 0.71), Vector2(0, -0.71)]:
		ring_height = maxf(ring_height, _surface_at(point.x + offset.x, point.z + offset.y, feet_height))
	hero.position.y = feet_height
	hero.set_ring_surface_height(ring_height)


func _surface_at(x: float, z: float, fallback: float) -> float:
	ground_ray.position = Vector3(x, 3.0, z)
	ground_ray.force_raycast_update()
	return ground_ray.get_collision_point().y if ground_ray.is_colliding() else fallback


func _update_camera_pose() -> void:
	# 旋转观察方位，让世界 +X 的中路在屏幕上从左下通向右上。
	var angle: float = deg_to_rad(runtime_settings.camera_azimuth_degrees)
	var elevation: float = deg_to_rad(runtime_settings.camera_elevation_degrees)
	# camera_size 表示焦点深度处的纵向可见高度；改变远近不改变透视强度。
	var distance: float = runtime_settings.camera_size / (2.0 * tan(deg_to_rad(camera.fov) * 0.5))
	var horizontal_distance: float = distance * cos(elevation)
	camera.position = Vector3(-sin(angle) * horizontal_distance, sin(elevation) * distance, cos(angle) * horizontal_distance)
	camera.look_at(camera_rig.global_position, Vector3.UP)


func _screen_movement_direction(axis: Vector2) -> Vector2:
	if axis.length_squared() < 0.0001:
		return Vector2.ZERO
	# 从角色脚下屏幕点向摇杆方向发射地面射线，透视与偏离画面中心时仍跟手。
	var foot: Vector3 = Vector3(movement.position.x, 0.0, movement.position.y)
	var screen_target: Vector2 = camera.unproject_position(foot) + axis.normalized()
	var ray_origin: Vector3 = camera.project_ray_origin(screen_target)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_target)
	if ray_direction.y >= -0.0001:
		return Vector2.ZERO
	var point: Vector3 = ray_origin - ray_direction * (ray_origin.y / ray_direction.y)
	return Vector2(point.x - foot.x, point.z - foot.z).normalized() * axis.limit_length().length()


func _on_parameter_changed(key: StringName, value: float) -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	match key:
		&"move_speed": runtime_settings.move_speed = clampf(value, 2.0, 8.0)
		&"camera_size":
			runtime_settings.camera_size = clampf(value, 10.0, 26.0)
			_update_camera_pose()
		&"camera_azimuth_degrees":
			runtime_settings.camera_azimuth_degrees = clampf(value, 0.0, 70.0)
			_update_camera_pose()
		&"camera_elevation_degrees":
			runtime_settings.camera_elevation_degrees = clampf(value, 25.0, 60.0)
			_update_camera_pose()
		&"joystick_radius": runtime_settings.joystick_radius = clampf(value, 56.0, 100.0)
		&"joystick_deadzone": runtime_settings.joystick_deadzone = clampf(value, 0.0, 0.35)
	hud.joystick.configure(runtime_settings)


func _on_modal_changed(_open: bool) -> void:
	_clear_input()
	_sync_pause()


func _sync_pause() -> void:
	var paused: bool = not _focused or hud.is_modal_open()
	hud.joystick.set_enabled(not paused)
	get_tree().paused = paused


func _clear_input() -> void:
	if is_instance_valid(hud) and is_instance_valid(hud.joystick):
		hud.joystick.cancel()
	if movement != null:
		movement.stop()
		if is_instance_valid(hero):
			hero.movement_speed = 0.0
			hero.position = Vector3(movement.position.x, 0.0, movement.position.y)
			_update_visual_surface()
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)


func _register_input_actions() -> void:
	var keys: Dictionary = {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"pause": [KEY_ESCAPE],
		"reset_training": [KEY_R],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in keys[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false
