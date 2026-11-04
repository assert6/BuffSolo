class_name LobbyPresentation
extends Control
## One small transparent 3D viewport, behind UI and isolated from the training world.

signal hero_pressed

var viewport: SubViewport
var knight: LobbyKnight
var image: TextureRect
var profession_id: String = "warrior"
var _hit: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport = SubViewport.new()
	viewport.name = "KnightViewport"
	viewport.size = Vector2i(600, 560)
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var environment: WorldEnvironment = WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("c1d8e8")
	environment.environment.ambient_light_energy = 0.42
	viewport.add_child(environment)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-35, 150, 0)
	light.light_color = Color("fff0d0")
	light.light_energy = 1.05
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 10.0
	viewport.add_child(light)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20, -35, 0)
	fill.light_color = Color("9edee4")
	fill.light_energy = 0.5
	viewport.add_child(fill)
	knight = LobbyKnight.new()
	knight.name = "LobbyKnight"
	viewport.add_child(knight)
	var camera: Camera3D = Camera3D.new()
	viewport.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.65
	camera.position = Vector3(0, 2.8, -6)
	camera.look_at(Vector3(0, 1.24, 0))
	camera.current = true
	image = TextureRect.new()
	image.texture = viewport.get_texture()
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_SCALE
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)
	image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hit: Button = Button.new()
	hit.name = "LobbyHeroButton"
	hit.flat = true
	hit.focus_mode = Control.FOCUS_NONE
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	hit.tooltip_text = "点一下，和战士打个招呼"
	for state: String in ["normal", "hover", "pressed", "focus"]:
		hit.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	add_child(hit)
	hit.position = Vector2(100, 55)
	hit.size = Vector2(320, 370)
	hit.pressed.connect(func() -> void: hero_pressed.emit())
	_hit = hit
	show_profession(profession_id)


static func supports_profession(id: String) -> bool:
	return KayKitCharacter.supports_character(id)


func show_profession(id: String) -> void:
	if not supports_profession(id):
		return
	profession_id = id
	if is_instance_valid(knight):
		knight.show_profession(id)
	if is_instance_valid(_hit):
		var titles: Dictionary = {"warrior": "战士", "mage": "法师", "assassin": "刺客", "archer": "射手"}
		_hit.tooltip_text = "点一下，和%s打个招呼" % titles[id]
	if is_instance_valid(viewport):
		# Refresh a new model even when the motion preference has frozen this viewport.
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func advance(delta: float, ambient: bool) -> void:
	knight.advance(delta, ambient)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if ambient else SubViewport.UPDATE_ONCE


func set_active(active: bool) -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if active else SubViewport.UPDATE_ONCE
