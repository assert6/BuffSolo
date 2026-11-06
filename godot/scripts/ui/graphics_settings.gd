extends VBoxContainer
## The same immediate graphics controls are available in the lobby and pause menu.

var _quality: Button
var _shadow: Button


func _ready() -> void:
	name = "GraphicsSettings"
	add_theme_constant_override("separation", 6)
	_quality = _button("GraphicsQualityButton")
	_quality.pressed.connect(func() -> void:
		var index: int = GraphicsQuality.CHOICES.find(GraphicsQuality.choice())
		GraphicsQuality.set_choice(GraphicsQuality.CHOICES[(index + 1) % GraphicsQuality.CHOICES.size()])
		_apply()
	)
	_shadow = _button("ShadowQualityButton")
	_shadow.pressed.connect(func() -> void:
		var index: int = ShadowQuality.CHOICES.find(ShadowQuality.choice())
		ShadowQuality.set_choice(ShadowQuality.CHOICES[(index + 1) % ShadowQuality.CHOICES.size()])
		_apply()
	)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var stats := CheckButton.new()
		stats.name = "RenderStatsToggle"
		stats.text = "显示性能数据"
		stats.focus_mode = Control.FOCUS_NONE
		stats.custom_minimum_size.y = 30
		stats.add_theme_font_size_override("font_size", 16)
		stats.add_theme_color_override("font_color", Color("fff0c1"))
		stats.button_pressed = get_node("/root/GraphicsManager").stats_visible
		stats.toggled.connect(func(value: bool) -> void:
			get_node("/root/GraphicsManager").set_stats_visible(value)
		)
		add_child(stats)
	_refresh_labels()


func _apply() -> void:
	get_node("/root/GraphicsManager").refresh()
	_refresh_labels()


func _refresh_labels() -> void:
	var quality_index: int = GraphicsQuality.CHOICES.find(GraphicsQuality.choice())
	var quality_title: String = GraphicsQuality.TITLES[quality_index]
	if GraphicsQuality.choice() == "auto":
		quality_title += " · " + GraphicsQuality.TITLES[GraphicsQuality.CHOICES.find(GraphicsQuality.resolved())]
	_quality.text = "画质：%s  ›" % quality_title
	var shadow_index: int = ShadowQuality.CHOICES.find(ShadowQuality.choice())
	var shadow_title: String = ShadowQuality.TITLES[shadow_index]
	if ShadowQuality.choice() == "auto":
		shadow_title += " · " + ShadowQuality.TITLES[ShadowQuality.CHOICES.find(ShadowQuality.resolved())]
	_shadow.text = "阴影：%s  ›" % shadow_title


func _button(node_name: String) -> Button:
	var button := Button.new()
	button.name = node_name
	button.custom_minimum_size.y = 40
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 16)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("345548") if state == "hover" else Color("253e35")
		style.border_color = Color("7e9269")
		style.set_border_width_all(1)
		style.set_corner_radius_all(8)
		button.add_theme_stylebox_override(state, style)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("fff0c1"))
	add_child(button)
	return button
