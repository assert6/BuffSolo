class_name TrainingHud
extends Control

signal parameter_changed(key: StringName, value: float)
signal reset_requested
signal home_requested
signal modal_changed(open: bool)

const TEXT: Color = Color("e4ede2")
const MUTED: Color = Color("a4bdb3")
const ACCENT: Color = Color("91e7c9")

var joystick: SoloJoystick
var hero_health_bar: HeroHealthBar
var config: PrototypeSettings
var _timer_label: Label
var _speed_label: Label
var _minimap: LaneMinimap
var _backdrop: ColorRect
var _settings_panel: PanelContainer
var _pause_panel: PanelContainer
var _manual_pause: bool = false
var _health_slider: HSlider
var _health_debug_value: Label
var _max_health_slider: HSlider
var _max_health_debug_value: Label


func _ready() -> void:
	var ui_theme: Theme = Theme.new()
	ui_theme.default_font = load("res://assets/fonts/buffsolo_ui.ttf") as Font
	ui_theme.default_font_size = 16
	theme = ui_theme


func setup(settings: PrototypeSettings, map_definition: LaneDefinition) -> void:
	config = settings
	_build_top()
	_minimap.definition = map_definition
	_build_controls()
	hero_health_bar = HeroHealthBar.new()
	add_child(hero_health_bar)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		_build_health_debug()
	_build_overlays()


func update_state(elapsed: float, speed: float, hero_x: float) -> void:
	var seconds: int = int(elapsed)
	_timer_label.text = "%02d:%02d  ·  无时间限制" % [seconds / 60, seconds % 60]
	if is_instance_valid(_speed_label):
		_speed_label.text = "%.1f m/s  ·  %s" % [speed, "移动中" if speed > 0.1 else "待命"]
	_minimap.hero_x = hero_x
	_minimap.queue_redraw()


func is_modal_open() -> bool:
	return _manual_pause or (is_instance_valid(_settings_panel) and _settings_panel.visible)


func set_lane_direction(direction: Vector2) -> void:
	_minimap.lane_direction = direction.normalized()
	_minimap.queue_redraw()


func set_preview_health(value: float) -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	hero_health_bar.set_health(roundf(value), hero_health_bar.max_health)
	_health_slider.set_value_no_signal(hero_health_bar.current_health)
	_health_debug_value.text = "%d / %d" % [int(hero_health_bar.current_health), int(hero_health_bar.max_health)]


func set_preview_max_health(value: float) -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	var maximum: float = clampf(roundf(value), 100.0, 10000.0)
	# 增加上限保留当前血量，降低上限时仅截断超出的部分。
	hero_health_bar.set_health(hero_health_bar.current_health, maximum)
	_health_slider.max_value = maximum
	_max_health_slider.set_value_no_signal(maximum)
	_max_health_debug_value.text = "%d" % int(maximum)
	set_preview_health(hero_health_bar.current_health)


func _build_health_debug() -> void:
	var panel: PanelContainer = _panel()
	_place(panel, Vector2.ZERO, Vector2(24.0, 165.0), Vector2(244.0, 165.0))
	var box: VBoxContainer = _vbox(panel, 6)
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	var title: Label = _label(row, "血量调试", 14, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_health_debug_value = _label(row, "", 12, ACCENT)
	_health_slider = HSlider.new()
	_health_slider.name = "HealthPreviewSlider"
	_health_slider.min_value = 0.0
	_health_slider.max_value = hero_health_bar.max_health
	_health_slider.step = 1.0
	_health_slider.custom_minimum_size.y = 27.0
	_health_slider.focus_mode = Control.FOCUS_NONE
	_health_slider.value_changed.connect(set_preview_health)
	box.add_child(_health_slider)
	var max_row: HBoxContainer = HBoxContainer.new()
	box.add_child(max_row)
	var max_title: Label = _label(max_row, "血量上限", 14, TEXT)
	max_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_max_health_debug_value = _label(max_row, "%d" % int(hero_health_bar.max_health), 12, ACCENT)
	_max_health_slider = HSlider.new()
	_max_health_slider.name = "MaxHealthPreviewSlider"
	_max_health_slider.min_value = 100.0
	_max_health_slider.max_value = 10000.0
	_max_health_slider.step = 100.0
	_max_health_slider.value = hero_health_bar.max_health
	_max_health_slider.custom_minimum_size.y = 27.0
	_max_health_slider.focus_mode = Control.FOCUS_NONE
	_max_health_slider.value_changed.connect(set_preview_max_health)
	box.add_child(_max_health_slider)
	_label(box, "仅预览血条", 11, MUTED)
	set_preview_health(hero_health_bar.max_health)


func toggle_pause() -> void:
	if is_instance_valid(_settings_panel) and _settings_panel.visible:
		close_settings()
		return
	_manual_pause = not _manual_pause
	_refresh_modal()


func open_settings() -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	_settings_panel.show()
	_refresh_modal()


func close_settings() -> void:
	if not is_instance_valid(_settings_panel):
		return
	_settings_panel.hide()
	_refresh_modal()


func _build_top() -> void:
	var brand: PanelContainer = _panel()
	_place(brand, Vector2.ZERO, Vector2(24.0, 22.0), Vector2(244.0, 77.0))
	var brand_box: VBoxContainer = _vbox(brand, 0)
	_label(brand_box, "不服 SOLO", 26, TEXT)
	_label(brand_box, "觉醒之森  /  操作训练场", 12, MUTED)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var player: PanelContainer = _panel()
		_place(player, Vector2.ZERO, Vector2(24.0, 111.0), Vector2(244.0, 42.0))
		var player_box: VBoxContainer = _vbox(player, 4)
		_speed_label = _label(player_box, "0.0 m/s  ·  待命", 12, MUTED)
	var mission: PanelContainer = _panel()
	_place(mission, Vector2(0.5, 0.0), Vector2(-180.0, 22.0), Vector2(360.0, 77.0))
	var mission_box: VBoxContainer = _vbox(mission, 1)
	var title: Label = _label(mission_box, "自由训练", 18, ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label = _label(mission_box, "00:00  ·  无时间限制", 12, MUTED)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var actions_width: float = 298.0 if BuildConfig.DEBUG_TOOLS_ENABLED else 168.0
	_place(actions, Vector2(1.0, 0.0), Vector2(-actions_width - 24.0, 24.0), Vector2(actions_width, 40.0))
	var reset: Button = _button("回到起点", Vector2(94.0, 40.0))
	reset.pressed.connect(func() -> void: reset_requested.emit())
	actions.add_child(reset)
	var pause_button: Button = _button("暂停", Vector2(66.0, 40.0))
	pause_button.pressed.connect(toggle_pause)
	actions.add_child(pause_button)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var tune: Button = _button("调手感", Vector2(110.0, 40.0), true)
		tune.name = "DebugSettingsButton"
		tune.pressed.connect(open_settings)
		actions.add_child(tune)
	var mini_panel: PanelContainer = _panel()
	_place(mini_panel, Vector2(1.0, 0.0), Vector2(-246.0, 78.0), Vector2(222.0, 126.0))
	var mini_box: VBoxContainer = _vbox(mini_panel, 2)
	_label(mini_box, "中路  /  地图概览", 12, MUTED)
	_minimap = LaneMinimap.new()
	_minimap.custom_minimum_size = Vector2(180.0, 70.0)
	mini_box.add_child(_minimap)


func _build_controls() -> void:
	joystick = SoloJoystick.new()
	_place(joystick, Vector2(0.0, 1.0), Vector2(24.0, -282.0), Vector2(300.0, 260.0))
	joystick.configure(config)
	var move_label: Label = Label.new()
	move_label.text = "移动  /  MOVE"
	move_label.add_theme_font_size_override("font_size", 12)
	move_label.add_theme_color_override("font_color", MUTED)
	move_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(move_label, Vector2(0.0, 1.0), Vector2(65.0, -260.0), Vector2(190.0, 22.0))
	var hints: VBoxContainer = VBoxContainer.new()
	hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hints.add_theme_constant_override("separation", 3)
	_place(hints, Vector2(0.5, 1.0), Vector2(-220.0, -82.0), Vector2(440.0, 60.0))
	var main_hint: Label = _label(hints, "拖动左侧摇杆，探索这条中路", 16, TEXT)
	main_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub_hint: Label = _label(hints, "电脑：WASD / 方向键移动   ·   Esc 暂停", 12, MUTED)
	sub_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skill_area: Control = Control.new()
	skill_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(skill_area, Vector2.ONE, Vector2(-340.0, -280.0), Vector2(316.0, 256.0))
	_add_skill(skill_area, Vector2(104.0, 104.0), Vector2(110.0, 138.0), "普攻", "", 0, Color("9acbbc"), true)
	_add_skill(skill_area, Vector2(116.0, 0.0), Vector2(84.0, 106.0), "伤害", "1", 1, Color("d5c28e"))
	_add_skill(skill_area, Vector2(6.0, 96.0), Vector2(84.0, 106.0), "增益", "2", 2, Color("88c3c6"))
	_add_skill(skill_area, Vector2(224.0, 96.0), Vector2(84.0, 106.0), "位移", "3", 3, Color("c5b5d4"))
	var preview: Label = _label(skill_area, "技能布局预览 · 尚未接入战斗", 11, MUTED)
	preview.position = Vector2(0.0, 245.0)
	preview.size.x = 316.0
	preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_overlays() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.025, 0.06, 0.075, 0.65)
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.hide()
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		_build_settings_panel()
	_pause_panel = _panel()
	_place(_pause_panel, Vector2(0.5, 0.5), Vector2(-170.0, -132.0), Vector2(340.0, 264.0))
	var pause_box: VBoxContainer = _vbox(_pause_panel, 12)
	var title: Label = _label(pause_box, "训练已暂停", 24, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail: Label = _label(pause_box, "歇一下，再试试新的走位。", 14, MUTED)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume: Button = _button("继续训练", Vector2(0.0, 44.0), true)
	resume.pressed.connect(toggle_pause)
	pause_box.add_child(resume)
	var home: Button = _button("返回主界面", Vector2(0.0, 44.0))
	home.name = "ReturnHomeButton"
	home.pressed.connect(func() -> void: home_requested.emit())
	pause_box.add_child(home)
	_pause_panel.hide()


func _build_settings_panel() -> void:
	_settings_panel = _panel()
	_place(_settings_panel, Vector2(0.5, 0.5), Vector2(-220.0, -314.0), Vector2(440.0, 628.0))
	var box: VBoxContainer = _vbox(_settings_panel, 12)
	_label(box, "找到你的手感", 25, TEXT)
	_label(box, "调整即时生效，关闭后继续训练", 13, MUTED)
	_slider(box, &"move_speed", "移动速度", 2.0, 8.0, 0.1, config.move_speed)
	_slider(box, &"camera_size", "视野大小（越小越近）", 10.0, 26.0, 0.5, config.camera_size)
	_slider(box, &"camera_azimuth_degrees", "镜头旋转", 0.0, 70.0, 1.0, config.camera_azimuth_degrees)
	_slider(box, &"camera_elevation_degrees", "俯视角度（越小越低）", 25.0, 60.0, 1.0, config.camera_elevation_degrees)
	_slider(box, &"joystick_radius", "摇杆大小", 56.0, 100.0, 1.0, config.joystick_radius)
	_slider(box, &"joystick_deadzone", "摇杆死区", 0.0, 0.35, 0.01, config.joystick_deadzone)
	_label(box, "本轮调整仅在当前运行中保留。", 12, MUTED)
	var close: Button = _button("继续训练", Vector2(0.0, 44.0), true)
	close.pressed.connect(close_settings)
	box.add_child(close)
	_settings_panel.hide()


func _refresh_modal() -> void:
	var modal: bool = is_modal_open()
	_backdrop.visible = modal
	_pause_panel.visible = _manual_pause and not (is_instance_valid(_settings_panel) and _settings_panel.visible)
	joystick.set_enabled(not modal)
	modal_changed.emit(modal)


func _slider(parent: Control, key: StringName, title: String, low: float, high: float, step_value: float, initial: float) -> void:
	var group: VBoxContainer = VBoxContainer.new()
	group.add_theme_constant_override("separation", 3)
	parent.add_child(group)
	var row: HBoxContainer = HBoxContainer.new()
	group.add_child(row)
	var text: Label = _label(row, title, 15, TEXT)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var value_label: Label = _label(row, _format_value(key, initial), 14, ACCENT)
	var slider: HSlider = HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step_value
	slider.value = initial
	slider.custom_minimum_size.y = 29.0
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = _format_value(key, value)
		parameter_changed.emit(key, value)
	)
	group.add_child(slider)


func _format_value(key: StringName, value: float) -> String:
	match key:
		&"move_speed": return "%.1f m/s" % value
		&"joystick_deadzone": return "%.0f%%" % (value * 100.0)
		&"joystick_radius": return "%.0f px" % value
		&"camera_azimuth_degrees": return "%.0f°" % value
		&"camera_elevation_degrees": return "%.0f°" % value
		_: return "%.1f" % value


func _add_skill(parent: Control, point: Vector2, dimensions: Vector2, title: String, slot: String, kind: int, color: Color, large: bool = false) -> void:
	var skill: SkillPreview = SkillPreview.new()
	skill.position = point
	skill.size = dimensions
	skill.title = title
	skill.slot_text = slot
	skill.icon_kind = kind
	skill.accent = color
	skill.large = large
	parent.add_child(skill)


func _place(control: Control, anchor: Vector2, point: Vector2, dimensions: Vector2) -> void:
	add_child(control)
	control.anchor_left = anchor.x
	control.anchor_right = anchor.x
	control.anchor_top = anchor.y
	control.anchor_bottom = anchor.y
	control.offset_left = point.x
	control.offset_top = point.y
	control.offset_right = point.x + dimensions.x
	control.offset_bottom = point.y + dimensions.y


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.045, 0.1, 0.12, 0.9), Color(0.58, 0.78, 0.69, 0.18), 14, 14))
	return panel


func _vbox(parent: Control, separation: int) -> VBoxContainer:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	parent.add_child(box)
	return box


func _label(parent: Control, text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(text: String, minimum: Vector2, highlighted: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("102b29") if highlighted else TEXT)
	var base: Color = Color("96d9be") if highlighted else Color("1a3238")
	button.add_theme_stylebox_override("normal", _style(base, Color("56766a"), 9, 8))
	button.add_theme_stylebox_override("hover", _style(base.lightened(0.1), ACCENT, 9, 8))
	button.add_theme_stylebox_override("pressed", _style(base.darkened(0.12), ACCENT, 9, 8))
	return button


func _style(fill: Color, border: Color, radius: int, padding: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(1 if border.a > 0.0 else 0)
	style.set_corner_radius_all(radius)
	style.content_margin_left = float(padding)
	style.content_margin_right = float(padding)
	style.content_margin_top = float(padding)
	style.content_margin_bottom = float(padding)
	return style
