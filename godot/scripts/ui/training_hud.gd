class_name TrainingHud
extends Control

signal parameter_changed(key: StringName, value: float)
signal reset_requested
signal home_requested
signal modal_changed(open: bool)
signal attack_changed(held: bool)
signal skill_requested(slot: String, direction: Vector2)
signal skill_aimed(slot: String, direction: Vector2, active: bool)
signal card_selected(id: String)
signal retry_requested
signal next_floor_requested

const TEXT: Color = Color("fff4d6")
const MUTED: Color = Color("d5dfbe")
const ACCENT: Color = Color("f7d77d")
const TOUCH_CONTROLS_INSET: float = 64.0
const CARD_PANEL_RAISE: float = 32.0

var joystick: SoloJoystick
var hero_health_bar: HeroHealthBar
var config: PrototypeSettings
var _timer_label: Label
var _speed_label: Label
var _backdrop: ColorRect
var _settings_panel: PanelContainer
var _pause_panel: PanelContainer
var _manual_pause: bool = false
var _mission_label: Label
var _respawn_label: Label
var _buff_status: VBoxContainer
var _buff_labels: Dictionary = {}
var _mobility_status_label: Label
var _boss_label: Label
var _boss_locator: Label
var _boss_position: Vector2 = Vector2.INF
var _battle_panel: PanelContainer
var _battle_modal_kind: String = ""
var _draft_signature: String = ""
var _skill_buttons: Dictionary = {}
var _keyboard_attack: bool = false
var _combat_enabled: bool = true
var _external_input_enabled: bool = true
var _keyboard_skills: Dictionary = {}
var _health_slider: HSlider
var _health_debug_value: Label
var _max_health_slider: HSlider
var _max_health_debug_value: Label


func _ready() -> void:
	var ui_theme: Theme = Theme.new()
	ui_theme.default_font = load("res://assets/fonts/buffsolo_ui.ttf") as Font
	ui_theme.default_font_size = 16
	# Native debug controls also use touch feedback without a hover appearance.
	var defaults: Theme = ThemeDB.get_default_theme()
	ui_theme.set_stylebox("hover", "Button", defaults.get_stylebox("normal", "Button"))
	ui_theme.set_stylebox("hover_pressed", "Button", defaults.get_stylebox("pressed", "Button"))
	ui_theme.set_color("font_hover_color", "Button", defaults.get_color("font_color", "Button"))
	ui_theme.set_color("font_hover_pressed_color", "Button", defaults.get_color("font_pressed_color", "Button"))
	ui_theme.set_icon("grabber_highlight", "HSlider", defaults.get_icon("grabber", "HSlider"))
	ui_theme.set_stylebox("grabber_area_highlight", "HSlider", defaults.get_stylebox("grabber_area", "HSlider"))
	theme = ui_theme
	resized.connect(_layout_card_panel)


func setup(settings: PrototypeSettings) -> void:
	config = settings
	_build_top()
	_build_controls()
	hero_health_bar = HeroHealthBar.new()
	add_child(hero_health_bar)
	_build_overlays()


func update_state(_elapsed: float, speed: float) -> void:
	if is_instance_valid(_speed_label):
		_speed_label.text = "%.1f m/s  ·  %s" % [speed, "移动中" if speed > 0.1 else "待命"]


func is_modal_open() -> bool:
	return _manual_pause or not _battle_modal_kind.is_empty() or (is_instance_valid(_settings_panel) and _settings_panel.visible)


# Legacy debug callers are harmless; live health is exclusively a simulation snapshot.
func set_preview_health(_value: float) -> void:
	pass


func set_preview_max_health(_value: float) -> void:
	pass


func toggle_pause() -> void:
	if not _battle_modal_kind.is_empty():
		return
	if is_instance_valid(_settings_panel) and _settings_panel.visible:
		close_settings()
		return
	_manual_pause = not _manual_pause
	_refresh_modal()


func open_settings() -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED or not _battle_modal_kind.is_empty():
		return
	_settings_panel.show()
	_refresh_modal()


func close_settings() -> void:
	if not is_instance_valid(_settings_panel):
		return
	_settings_panel.hide()
	_refresh_modal()


func _build_top() -> void:
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var player: PanelContainer = _panel()
		_place(player, Vector2.ZERO, Vector2(24.0, 111.0), Vector2(244.0, 42.0))
		var player_box: VBoxContainer = _vbox(player, 4)
		_speed_label = _label(player_box, "0.0 m/s  ·  待命", 12, MUTED)
	var mission: Control = Control.new()
	mission.name = "BattleMission"
	mission.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(mission, Vector2(0.5, 0.0), Vector2(-247.0, 6.0), Vector2(494.0, 126.0))
	_stone_art(mission, Rect2(Vector2.ZERO, mission.size))
	_mission_label = _label(mission, "第 1 层", 25, TEXT)
	_mission_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mission_label.position = Vector2(54, 30)
	_mission_label.size = Vector2(386, 35)
	var divider: ColorRect = ColorRect.new()
	divider.color = Color("e6c879")
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mission.add_child(divider)
	divider.position = Vector2(70, 71)
	divider.size = Vector2(354, 1)
	_timer_label = _label(mission, "Boss 登场 01:01", 15, MUTED)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label.position = Vector2(54, 77)
	_timer_label.size = Vector2(386, 28)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var actions_width: float = 246.0 if BuildConfig.DEBUG_TOOLS_ENABLED else 122.0
	_place(actions, Vector2(1.0, 0.0), Vector2(-actions_width - 22.0, 22.0), Vector2(actions_width, 56.0))
	var pause_button: Button = _button("Ⅱ  暂停", Vector2(122.0, 56.0))
	pause_button.name = "BattlePauseButton"
	pause_button.add_theme_font_size_override("font_size", 19)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		pause_button.add_theme_stylebox_override(state, LobbyRuneArt.style(LobbyRuneArt.bar(), Color(0.82, 0.88, 0.78) if state in ["pressed", "hover_pressed"] else Color.WHITE))
	pause_button.pressed.connect(toggle_pause)
	actions.add_child(pause_button)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var tune: Button = _button("调手感", Vector2(110.0, 40.0), true)
		tune.name = "DebugSettingsButton"
		tune.pressed.connect(open_settings)
		actions.add_child(tune)


func _build_controls() -> void:
	joystick = SoloJoystick.new()
	_place(joystick, Vector2(0.0, 1.0), Vector2(24.0 + TOUCH_CONTROLS_INSET, -282.0), Vector2(300.0, 260.0))
	joystick.configure(config)
	var move_label: Label = Label.new()
	move_label.text = "移 动  /  MOVE"
	move_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	move_label.add_theme_font_size_override("font_size", 14)
	move_label.add_theme_color_override("font_color", TEXT)
	move_label.add_theme_color_override("font_shadow_color", Color("1b3026"))
	move_label.add_theme_constant_override("shadow_offset_y", 2)
	move_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(move_label, Vector2(0.0, 1.0), Vector2(65.0 + TOUCH_CONTROLS_INSET, -263.0), Vector2(190.0, 24.0))
	var hint_plate: Control = Control.new()
	hint_plate.name = "BattleHints"
	hint_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(hint_plate, Vector2(0.5, 1.0), Vector2(-215.0, -78.0), Vector2(430.0, 70.0))
	_stone_art(hint_plate, Rect2(Vector2.ZERO, Vector2(430, 70)))
	var main_hint: Label = _label(hint_plate, "◆  击败 Boss  ◆", 20, TEXT)
	main_hint.add_theme_font_override("font", LobbyPageArt.BOLD)
	main_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_hint.position = Vector2(32, 19)
	main_hint.size = Vector2(366, 32)
	var skill_area: Control = Control.new()
	skill_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(skill_area, Vector2.ONE, Vector2(-380.0 - TOUCH_CONTROLS_INSET, -370.0), Vector2(360.0, 350.0))
	_add_skill(skill_area, Vector2(186, 158), Vector2(164, 164), "普攻", "Space", "attack", Color("ffd678"))
	var skill_size: Vector2 = Vector2(94, 94) * 1.1
	_add_skill(skill_area, Vector2(202, 24), skill_size, "伤害", "1", "damage", Color("6dece0"))
	_add_skill(skill_area, Vector2(80, 84), skill_size, "增益", "2", "buff", Color("ffad5c"))
	_add_skill(skill_area, Vector2(56, 210), skill_size, "位移", "3", "mobility", Color("8dc9ff"))
	_respawn_label = Label.new()
	_respawn_label.name = "RespawnCountdown"
	_respawn_label.add_theme_font_size_override("font_size", 14)
	_respawn_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_respawn_label, Vector2.ZERO, Vector2(26, 166), Vector2(310, 30))
	_respawn_label.hide()
	_buff_status = VBoxContainer.new()
	_buff_status.name = "ActiveBuffStatus"
	_buff_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_status.add_theme_constant_override("separation", 3)
	_place(_buff_status, Vector2.ZERO, Vector2(26, 166), Vector2(276, 120))
	_buff_status.hide()
	_mobility_status_label = _label(_buff_status, "", 14, Color("c6b7f6"))
	_mobility_status_label.name = "MobilityStatus"
	_mobility_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mobility_status_label.hide()
	_boss_label = Label.new()
	_boss_label.name = "BossWarning"
	_boss_label.add_theme_font_override("font", LobbyPageArt.BOLD)
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.add_theme_color_override("font_color", TEXT)
	_boss_label.add_theme_color_override("font_shadow_color", Color("213128"))
	_boss_label.add_theme_constant_override("shadow_offset_y", 2)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_boss_label, Vector2(0.5, 0), Vector2(-270, 135), Vector2(540, 36))
	_boss_locator = Label.new()
	_boss_locator.name = "BossLocator"
	_boss_locator.add_theme_font_size_override("font_size", 16)
	_boss_locator.add_theme_color_override("font_color", Color("ffe39a"))
	_boss_locator.add_theme_color_override("font_shadow_color", Color("16221f"))
	_boss_locator.add_theme_constant_override("shadow_offset_y", 2)
	_boss_locator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_locator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_boss_locator, Vector2(0.5, 0), Vector2(-240, 157), Vector2(480, 30))
	_boss_locator.hide()


func _build_overlays() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = Color(0.025, 0.06, 0.075, 0.65)
	add_child(_backdrop)
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.hide()
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		_build_settings_panel()
	_pause_panel = _panel()
	_place(_pause_panel, Vector2(0.5, 0.5), Vector2(-190.0, -280.0), Vector2(380.0, 560.0))
	var pause_box: VBoxContainer = _vbox(_pause_panel, 12)
	var title: Label = _label(pause_box, "挑战已暂停", 24, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail: Label = _label(pause_box, "歇一下，再试试新的走位。", 14, MUTED)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var audio_settings: VBoxContainer = preload("res://scripts/ui/audio_settings.gd").new()
	pause_box.add_child(audio_settings)
	pause_box.add_child(preload("res://scripts/ui/graphics_settings.gd").new())
	var resume: Button = _button("继续挑战", Vector2(0.0, 44.0), true)
	resume.pressed.connect(toggle_pause)
	pause_box.add_child(resume)
	var retry: Button = _button("重试本层", Vector2(0.0, 44.0))
	retry.pressed.connect(func() -> void: reset_requested.emit())
	pause_box.add_child(retry)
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
	_label(box, "调整即时生效，关闭后继续挑战", 13, MUTED)
	_slider(box, &"move_speed", "移动速度", 2.0, 8.0, 0.1, config.move_speed)
	_slider(box, &"camera_size", "视野大小（越小越近）", 10.0, 26.0, 0.5, config.camera_size)
	_slider(box, &"camera_azimuth_degrees", "镜头旋转", 0.0, 70.0, 1.0, config.camera_azimuth_degrees)
	_slider(box, &"camera_elevation_degrees", "俯视角度（越小越低）", 25.0, 60.0, 1.0, config.camera_elevation_degrees)
	_slider(box, &"joystick_radius", "摇杆大小", 56.0, 100.0, 1.0, config.joystick_radius)
	_slider(box, &"joystick_deadzone", "摇杆死区", 0.0, 0.35, 0.01, config.joystick_deadzone)
	_label(box, "本轮调整仅在当前运行中保留。", 12, MUTED)
	var close: Button = _button("继续挑战", Vector2(0.0, 44.0), true)
	close.pressed.connect(close_settings)
	box.add_child(close)
	_settings_panel.hide()


func _refresh_modal() -> void:
	var modal: bool = is_modal_open()
	_backdrop.visible = modal
	if _battle_modal_kind == "cards":
		if _backdrop.material == null:
			var blur: ShaderMaterial = ShaderMaterial.new()
			blur.shader = preload("res://assets/ui/upgrade/draft_backdrop.gdshader")
			_backdrop.material = blur
	else:
		_backdrop.material = null
	_pause_panel.visible = _manual_pause and _battle_modal_kind.is_empty() and not (is_instance_valid(_settings_panel) and _settings_panel.visible)
	if modal:
		clear_combat_input()
	_update_input_enabled()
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
	slider.focus_mode = Control.FOCUS_NONE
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


func _add_skill(parent: Control, point: Vector2, dimensions: Vector2, title: String, hotkey: String, slot: String, color: Color) -> void:
	var skill: BattleSkillButton = BattleSkillButton.new()
	skill.position = point
	skill.size = dimensions
	skill.title = title
	skill.hotkey = hotkey
	skill.accent = color
	skill.hold_action = slot == "attack"
	skill.icon_id = "sword" if skill.hold_action else str(BattleCatalog.warrior_loadout().get(slot, "sword"))
	parent.add_child(skill)
	_skill_buttons[slot] = skill
	if skill.hold_action:
		skill.held_changed.connect(func(held: bool) -> void: attack_changed.emit(held))
	else:
		skill.released.connect(func(direction: Vector2) -> void: skill_requested.emit(slot, direction))
		skill.aiming.connect(func(direction: Vector2, active: bool) -> void: skill_aimed.emit(slot, direction, active))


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


func _stone_art(parent: Control, rectangle: Rect2) -> TextureRect:
	var art: TextureRect = TextureRect.new()
	art.texture = LobbyRuneArt.bar()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_SCALE
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	art.position = rectangle.position
	art.size = rectangle.size
	return art


func _panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	var stone: StyleBoxFlat = _style(Color(0.075, 0.16, 0.145, 0.92), Color("dcb86b"), 14, 11)
	stone.border_color.a = 0.75
	stone.shadow_color = Color(0.01, 0.045, 0.035, 0.36)
	stone.shadow_size = 6
	stone.shadow_offset = Vector2(0, 3)
	panel.add_theme_stylebox_override("panel", stone)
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
	label.add_theme_color_override("font_shadow_color", Color(0.02, 0.075, 0.055, 0.7))
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _button(text: String, minimum: Vector2, highlighted: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = minimum
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_override("font", LobbyPageArt.BOLD)
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("183a2a") if highlighted else TEXT)
	var base: Color = Color("3ace73") if highlighted else Color("254138")
	button.add_theme_stylebox_override("normal", _style(base, Color("e5c073"), 9, 8))
	button.add_theme_stylebox_override("hover", _style(base.lightened(0.08), Color("ffe8a4"), 9, 8))
	button.add_theme_stylebox_override("pressed", _style(base.darkened(0.16), ACCENT, 9, 8))
	button.add_theme_stylebox_override("hover_pressed", button.get_theme_stylebox("pressed"))
	button.add_theme_color_override("font_hover_color", button.get_theme_color("font_color"))
	button.add_theme_color_override("font_pressed_color", button.get_theme_color("font_color"))
	button.add_theme_color_override("font_hover_pressed_color", button.get_theme_color("font_pressed_color"))
	button.add_theme_color_override("font_shadow_color", Color(0.02, 0.08, 0.04, 0.45))
	button.add_theme_constant_override("shadow_offset_y", 1)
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


func clear_combat_input() -> void:
	_keyboard_attack = false
	for slot: String in _keyboard_skills.values():
		skill_aimed.emit(slot, Vector2.ZERO, false)
	_keyboard_skills.clear()
	attack_changed.emit(false)
	for button: BattleSkillButton in _skill_buttons.values():
		button.cancel()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or event.echo or is_modal_open() or not _combat_enabled or not _external_input_enabled:
		return
	if event.physical_keycode == KEY_SPACE:
		_keyboard_attack = event.pressed
		attack_changed.emit(event.pressed)
		get_viewport().set_input_as_handled()
	else:
		var slots: Dictionary = {KEY_1: "damage", KEY_2: "buff", KEY_3: "mobility"}
		if slots.has(event.physical_keycode):
			var slot: String = slots[event.physical_keycode]
			if event.pressed:
				_keyboard_skills[event.physical_keycode] = slot
				skill_aimed.emit(slot, Vector2.ZERO, true)
			elif _keyboard_skills.has(event.physical_keycode):
				_keyboard_skills.erase(event.physical_keycode)
				skill_aimed.emit(slot, Vector2.ZERO, false)
				skill_requested.emit(slot, Vector2.ZERO)
			get_viewport().set_input_as_handled()


func update_battle(state: Dictionary) -> void:
	var floor_number: int = int(state.get("floor_number", 1))
	var elapsed: float = float(state.get("elapsed", 0.0))
	var remaining: int = maxi(0, ceili(PveBattle.LIMIT - elapsed))
	var boss_state: String = str(state.get("boss_state", "waiting"))
	_mission_label.text = "第 %d 层" % floor_number
	if boss_state in ["waiting", "warning"] and str(state.get("result", "")).is_empty():
		var fallback: float = PveBattle.BOSS_SPAWN_WARNING if boss_state == "warning" else maxf(0.0, PveBattle.BOSS_SPAWN_TIME - elapsed) + PveBattle.BOSS_SPAWN_WARNING
		var spawn_remaining: int = maxi(0, ceili(float(state.get("boss_spawn_remaining", fallback))))
		_timer_label.text = "Boss 登场 %02d:%02d  ·  敌军 ×%.2f" % [spawn_remaining / 60, spawn_remaining % 60, pow(1.17, floor_number - 1)]
	else:
		_timer_label.text = "挑战剩余 %02d:%02d  ·  敌军 ×%.2f" % [remaining / 60, remaining % 60, pow(1.17, floor_number - 1)]
	hero_health_bar.set_health(float(state.get("hero_hp", 1100.0)), float(state.get("max_hp", 1100.0)))
	hero_health_bar.set_shield(float(state.get("hero_shield", 0.0)), float(state.get("shield_max", 0.0)))
	_update_buff_status(state)
	var level: int = int(state.get("level", 1))
	var profession_id: String = str(state.get("profession_id", "warrior"))
	hero_health_bar.set_level(level, profession_id)
	hero_health_bar.set_experience(int(state.get("xp", 0)), int(state.get("xp_needed", 20)), level >= int(state.get("level_cap", 12)))
	var respawn: float = float(state.get("respawn_left", 0.0))
	_respawn_label.visible = respawn > 0.0
	_respawn_label.text = "%.1f 秒后满血复活" % respawn if respawn > 0.0 else ""
	_boss_position = Vector2.INF
	if boss_state == "active" and str(state.get("result", "")).is_empty():
		for unit: Dictionary in state.get("units", []):
			if unit.get("kind", "") == "boss" and float(unit.get("hp", 0.0)) > 0.0:
				_boss_position = unit.position
				break
	if not _boss_position.is_finite():
		_boss_locator.hide()
	if boss_state == "active":
		_boss_label.text = "丛林巨兽  ·  阶段 %d\n%d / %d" % [int(state.get("boss_phase", 1)), int(state.get("boss_hp", 0)), int(state.get("boss_max_hp", 0))]
	elif boss_state == "warning":
		_boss_label.text = "Boss 即将降临！"
	elif boss_state == "defeated":
		_boss_label.text = "Boss 已击败"
	else:
		_boss_label.text = "拆完两塔可提前召唤 Boss"
	var info: Dictionary = state.get("skill_info", {})
	for slot: String in info:
		if _skill_buttons.has(slot):
			var data: Dictionary = info[slot]
			var button: BattleSkillButton = _skill_buttons[slot]
			button.title = str(data.get("name", slot))
			button.icon_id = str(data.get("id", button.icon_id))
			button.distance_aim = str(data.get("shape", "")) == "ground"
			button.cooldown = float(data.get("cooldown", 0.0))
			button.cooldown_duration = float(data.get("duration", 0.0))
			button.secondary_available = bool(data.get("secondary", false))
			button.secondary_remaining = float(data.get("remaining", 0.0))
			button.secondary_duration = float(state.get("shadow_return", {}).get("duration", 2.0))
			button.refresh()
	var attack_button: BattleSkillButton = _skill_buttons.attack
	attack_button.icon_id = str({"warrior": "sword", "assassin": "daggers", "mage": "wand", "archer": "bow"}.get(state.get("profession_id", "warrior"), "sword"))
	attack_button.refresh()
	var can_act: bool = respawn <= 0.0 and str(state.get("result", "")).is_empty()
	if _combat_enabled != can_act:
		_combat_enabled = can_act
		if not can_act:
			clear_combat_input()
		_update_input_enabled()


func update_boss_locator(camera: Camera3D, hero_position: Vector2) -> void:
	if not _boss_position.is_finite():
		_boss_locator.hide()
		return
	var point: Vector3 = Vector3(_boss_position.x, 1.5, _boss_position.y)
	if camera.is_position_in_frustum(point):
		_boss_locator.hide()
		return
	var direction: Vector2 = camera.unproject_position(point) - camera.get_viewport().get_visible_rect().get_center()
	if camera.is_position_behind(point):
		direction = -direction
	var directions: Array[String] = ["右", "右下", "下", "左下", "左", "左上", "上", "右上"]
	var index: int = posmod(roundi(direction.angle() / (PI / 4.0)), 8)
	_boss_locator.text = "Boss 在%s方 · 距离 %d 米" % [directions[index], ceili(hero_position.distance_to(_boss_position))]
	_boss_locator.show()


func _update_buff_status(state: Dictionary) -> void:
	var buffs: Dictionary = state.get("active_buffs", {})
	var alive: bool = float(state.get("hero_hp", 1.0)) > 0.0
	var colors: Dictionary = {"rage": Color("ffd485"), "shield": Color("91d8ff"), "empower": Color("ffe69a"), "regeneration": Color("95eeb6"), "rapid_strikes": Color("92ecf0"), "bloodlust": Color("ffaaa2")}
	for id: String in _buff_labels.keys():
		if not alive or not buffs.has(id):
			_buff_labels[id].queue_free()
			_buff_status.remove_child(_buff_labels[id])
			_buff_labels.erase(id)
	for id: String in buffs:
		if not alive:
			break
		var buff: Dictionary = buffs[id]
		if not _buff_labels.has(id):
			var label: Label = _label(_buff_status, "", 14, colors.get(id, TEXT))
			label.name = "Buff_" + id
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.add_theme_color_override("font_shadow_color", Color("18302b"))
			label.add_theme_constant_override("shadow_offset_y", 1)
			_buff_labels[id] = label
		var label: Label = _buff_labels[id]
		var title: String = str(buff.get("name", id))
		if id == "empower":
			label.text = "%s · %d 次" % [title, int(buff.get("charges", 1))]
			label.tooltip_text = "下次伤害技能获得强化"
		elif id == "shield":
			label.text = "%s %d · %.1f 秒" % [title, ceili(float(state.get("hero_shield", 0.0))), maxf(0.0, float(buff.get("remaining", 0.0)))]
		else:
			label.text = "%s · %.1f 秒" % [title, maxf(0.0, float(buff.get("remaining", 0.0)))]
	var stealth_left: float = float(state.get("hero_stealth_left", 0.0))
	_mobility_status_label.visible = alive and stealth_left > 0.0
	_mobility_status_label.text = "隐身 · %.1f 秒" % maxf(0.0, stealth_left)
	_buff_status.move_child(_mobility_status_label, -1)
	_buff_status.visible = alive and (not _buff_labels.is_empty() or stealth_left > 0.0)


func show_card_choices(options: Array) -> void:
	if options.is_empty():
		if _battle_modal_kind == "cards":
			hide_battle_modal()
		return
	var ids: Array[String] = []
	for option: Dictionary in options:
		ids.append(str(option.id))
	var signature: String = "|".join(ids)
	if _battle_modal_kind == "cards" and signature == _draft_signature:
		return
	_make_battle_panel("cards", RuneUpgradeDraft.DESIGN_SIZE)
	_draft_signature = signature
	_battle_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var draft: RuneUpgradeDraft = RuneUpgradeDraft.new()
	_battle_panel.add_child(draft)
	draft.setup(options)
	draft.chosen.connect(func(id: String) -> void: card_selected.emit(id))
	_layout_card_panel()
	_refresh_modal()


func _layout_card_panel() -> void:
	if _battle_modal_kind != "cards" or not is_instance_valid(_battle_panel):
		return
	var dimensions: Vector2 = RuneUpgradeDraft.DESIGN_SIZE
	var factor: float = minf(1.0, minf((size.x - 48) / dimensions.x, (size.y - 32) / dimensions.y))
	_battle_panel.pivot_offset = dimensions * 0.5
	_battle_panel.scale = Vector2.ONE * maxf(0.1, factor)
	# Raise the whole draft, while retaining top clearance on short viewports.
	var top_clearance: float = (size.y - dimensions.y * _battle_panel.scale.y) * 0.5
	var raise_by: float = minf(CARD_PANEL_RAISE * _battle_panel.scale.y, maxf(0.0, top_clearance - 16.0))
	_battle_panel.position.y = (size.y - dimensions.y) * 0.5 - raise_by


func show_result(won: bool, floor_number: int, reason: String) -> void:
	if _battle_modal_kind == "result":
		return
	_make_battle_panel("result", Vector2(460, 330))
	var box: VBoxContainer = _vbox(_battle_panel, 13)
	var title: Label = _label(box, "第 %d 层 · %s" % [floor_number, "通关" if won else "挑战结束"], 27, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var reasons: Dictionary = {"core_destroyed": "我方核心被摧毁", "timeout": "挑战时间耗尽", "victory": "Boss 已击败，更高层等待你的挑战"}
	var detail: Label = _label(box, str(reasons.get(reason, reason)), 15, MUTED)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if won and floor_number < 10:
		var next: Button = _button("挑战下一层", Vector2(0, 48), true)
		next.pressed.connect(func() -> void: next_floor_requested.emit())
		box.add_child(next)
	elif won:
		_label(box, "已抵达当前最高层", 16, ACCENT)
	var retry: Button = _button("重试本层", Vector2(0, 48))
	retry.pressed.connect(func() -> void: retry_requested.emit())
	box.add_child(retry)
	var home: Button = _button("返回主界面", Vector2(0, 48))
	home.pressed.connect(func() -> void: home_requested.emit())
	box.add_child(home)
	_refresh_modal()


func _make_battle_panel(kind: String, dimensions: Vector2) -> void:
	if is_instance_valid(_battle_panel):
		remove_child(_battle_panel)
		_battle_panel.queue_free()
	_battle_modal_kind = kind
	_battle_panel = _panel()
	_place(_battle_panel, Vector2(0.5, 0.5), -dimensions * 0.5, dimensions)
	# It stays above the shared dimmer and consumes clicks outside the card buttons.
	_battle_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if is_instance_valid(_settings_panel):
		_settings_panel.hide()


func hide_battle_modal() -> void:
	if is_instance_valid(_battle_panel):
		remove_child(_battle_panel)
		_battle_panel.queue_free()
		_battle_panel = null
	_battle_modal_kind = ""
	_draft_signature = ""
	_refresh_modal()


func reset_modals() -> void:
	_manual_pause = false
	if is_instance_valid(_settings_panel):
		_settings_panel.hide()
	hide_battle_modal()


func set_combat_input_enabled(enabled: bool) -> void:
	# Focus/pause is independent of life state; a snapshot cannot undo focus loss.
	if _external_input_enabled == enabled:
		return
	_external_input_enabled = enabled
	clear_combat_input()
	_update_input_enabled()


func _update_input_enabled() -> void:
	var enabled: bool = _external_input_enabled and _combat_enabled and not is_modal_open()
	joystick.set_enabled(enabled)
	for button: BattleSkillButton in _skill_buttons.values():
		button.enabled = enabled
