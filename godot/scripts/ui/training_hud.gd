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

const TEXT: Color = Color("e4ede2")
const MUTED: Color = Color("a4bdb3")
const ACCENT: Color = Color("91e7c9")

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
var _progress_label: Label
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
	var brand: PanelContainer = _panel()
	_place(brand, Vector2.ZERO, Vector2(24.0, 22.0), Vector2(244.0, 77.0))
	var brand_box: VBoxContainer = _vbox(brand, 0)
	_label(brand_box, "不服 SOLO", 26, TEXT)
	_label(brand_box, "觉醒之森  /  秘境爬层", 12, MUTED)
	if BuildConfig.DEBUG_TOOLS_ENABLED:
		var player: PanelContainer = _panel()
		_place(player, Vector2.ZERO, Vector2(24.0, 111.0), Vector2(244.0, 42.0))
		var player_box: VBoxContainer = _vbox(player, 4)
		_speed_label = _label(player_box, "0.0 m/s  ·  待命", 12, MUTED)
	var mission: PanelContainer = _panel()
	_place(mission, Vector2(0.5, 0.0), Vector2(-180.0, 22.0), Vector2(360.0, 77.0))
	var mission_box: VBoxContainer = _vbox(mission, 1)
	_mission_label = _label(mission_box, "第 1 层 · 秘境爬层", 18, ACCENT)
	_mission_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer_label = _label(mission_box, "05:00  ·  击败 Boss", 12, MUTED)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	var actions_width: float = 298.0 if BuildConfig.DEBUG_TOOLS_ENABLED else 168.0
	_place(actions, Vector2(1.0, 0.0), Vector2(-actions_width - 24.0, 24.0), Vector2(actions_width, 40.0))
	var reset: Button = _button("重试本层", Vector2(94.0, 40.0))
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
	var main_hint: Label = _label(hints, "清兵升级 · 躲避预警 · 击败 Boss", 16, TEXT)
	main_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub_hint: Label = _label(hints, "WASD 移动 · 空格普攻 · 1 / 2 / 3 技能", 12, MUTED)
	sub_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skill_area: Control = Control.new()
	skill_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(skill_area, Vector2.ONE, Vector2(-340.0, -280.0), Vector2(316.0, 256.0))
	_add_skill(skill_area, Vector2(104, 104), Vector2(110, 110), "普攻", "Space", "attack", Color("9acbbc"))
	_add_skill(skill_area, Vector2(116, 0), Vector2(84, 84), "伤害", "1", "damage", Color("d5c28e"))
	_add_skill(skill_area, Vector2(6, 108), Vector2(84, 84), "增益", "2", "buff", Color("88c3c6"))
	_add_skill(skill_area, Vector2(224, 108), Vector2(84, 84), "位移", "3", "mobility", Color("c5b5d4"))
	var hint: Label = _label(skill_area, "长按普攻 · 拖动技能可瞄准", 11, MUTED)
	hint.position = Vector2(0, 235)
	hint.size.x = 316
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_label = Label.new()
	_progress_label.add_theme_font_size_override("font_size", 14)
	_progress_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_progress_label, Vector2.ZERO, Vector2(26, 166), Vector2(310, 76))
	_boss_label = Label.new()
	_boss_label.add_theme_font_size_override("font_size", 14)
	_boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_place(_boss_label, Vector2(0.5, 0), Vector2(-240, 105), Vector2(480, 50))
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
	_place(_pause_panel, Vector2(0.5, 0.5), Vector2(-170.0, -132.0), Vector2(340.0, 264.0))
	var pause_box: VBoxContainer = _vbox(_pause_panel, 12)
	var title: Label = _label(pause_box, "挑战已暂停", 24, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var detail: Label = _label(pause_box, "歇一下，再试试新的走位。", 14, MUTED)
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume: Button = _button("继续挑战", Vector2(0.0, 44.0), true)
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
	var remaining: int = maxi(0, int(ceil(300.0 - float(state.get("elapsed", 0.0)))))
	_mission_label.text = "第 %d 层  ·  敌军生命 / 攻击 ×%.2f" % [floor_number, pow(1.17, floor_number - 1)]
	_mission_label.add_theme_font_size_override("font_size", 15)
	_timer_label.text = "%02d:%02d  ·  守住核心，击败 Boss" % [remaining / 60, remaining % 60]
	hero_health_bar.set_health(float(state.get("hero_hp", 1100.0)), float(state.get("max_hp", 1100.0)))
	var level: int = int(state.get("level", 1))
	var profession_id: String = str(state.get("profession_id", "warrior"))
	var profession_name: String = str(ProfessionCatalog.definition(profession_id).name)
	hero_health_bar.set_level(level, profession_id)
	var respawn: float = float(state.get("respawn_left", 0.0))
	_progress_label.text = "%s Lv.%d  ·  经验 %d / %d\n我方核心  %d / %d" % [profession_name, level, int(state.get("xp", 0)), int(state.get("xp_needed", 20)), int(state.get("core_hp", 0)), int(state.get("core_max_hp", 0))]
	if respawn > 0.0:
		_progress_label.text += "\n%.1f 秒后满血复活" % respawn
	var boss_state: String = str(state.get("boss_state", "waiting"))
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
		_boss_label.text = "Boss 最迟 %d 秒后登场 · 拆完两塔可提前" % maxi(0, int(ceil(60.0 - float(state.get("elapsed", 0.0)))))
	var info: Dictionary = state.get("skill_info", {})
	for slot: String in info:
		if _skill_buttons.has(slot):
			var data: Dictionary = info[slot]
			var button: BattleSkillButton = _skill_buttons[slot]
			button.title = str(data.get("name", slot))
			button.icon_id = str(data.get("id", button.icon_id))
			button.cooldown = float(data.get("cooldown", 0.0))
			button.cooldown_duration = float(data.get("duration", 0.0))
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
