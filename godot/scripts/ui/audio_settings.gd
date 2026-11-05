class_name AudioSettings
extends VBoxContainer
## Shared live volume controls for the lobby and the paused battle.

const INK: Color = Color("fff0c1")
const GOLD: Color = Color("e7c775")

var _manager: Node
var _music_slider: HSlider
var _sfx_slider: HSlider
var _mute: CheckButton
var _value_labels: Dictionary = {}


func _ready() -> void:
	name = "AudioSettings"
	add_theme_constant_override("separation", 4)
	custom_minimum_size.y = 92.0
	_manager = get_node_or_null("/root/AudioManager")
	_music_slider = _volume_row("音乐", "AudioMusicVolume", "set_music_volume")
	_sfx_slider = _volume_row("音效", "AudioSfxVolume", "set_sfx_volume")
	_mute = CheckButton.new()
	_mute.name = "AudioMute"
	_mute.text = "静音"
	_mute.focus_mode = Control.FOCUS_NONE
	_mute.custom_minimum_size.y = 28.0
	_mute.add_theme_font_size_override("font_size", 16)
	for state: String in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
		_mute.add_theme_color_override(state, INK)
	add_child(_mute)
	_mute.toggled.connect(func(value: bool) -> void:
		if is_instance_valid(_manager):
			_manager.call("set_muted", value)
	)
	if is_instance_valid(_manager) and _manager.has_signal("settings_changed"):
		_manager.connect("settings_changed", _sync_settings)
	_sync_settings()


func _volume_row(title: String, node_name: String, setter: String) -> HSlider:
	var row: HBoxContainer = HBoxContainer.new()
	row.custom_minimum_size.y = 28.0
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var label: Label = Label.new()
	label.text = title
	label.custom_minimum_size.x = 44.0
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", INK)
	row.add_child(label)
	var slider: HSlider = HSlider.new()
	slider.name = node_name
	slider.focus_mode = Control.FOCUS_NONE
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.add_theme_stylebox_override("slider", _track(Color("162d25")))
	slider.add_theme_stylebox_override("grabber_area", _track(Color("62be8b")))
	slider.add_theme_stylebox_override("grabber_area_highlight", _track(Color("62be8b")))
	row.add_child(slider)
	var value_label: Label = Label.new()
	value_label.custom_minimum_size.x = 43.0
	value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	value_label.add_theme_font_size_override("font_size", 15)
	value_label.add_theme_color_override("font_color", GOLD)
	row.add_child(value_label)
	_value_labels[node_name] = value_label
	slider.value_changed.connect(func(value: float) -> void:
		value_label.text = "%d%%" % roundi(value * 100.0)
		if is_instance_valid(_manager):
			_manager.call(setter, value)
	)
	return slider


func _sync_settings() -> void:
	var available: bool = is_instance_valid(_manager)
	var music: float = float(_manager.get("music_volume")) if available else 0.35
	var sfx: float = float(_manager.get("sfx_volume")) if available else 0.75
	_music_slider.set_value_no_signal(music)
	_sfx_slider.set_value_no_signal(sfx)
	_value_labels["AudioMusicVolume"].text = "%d%%" % roundi(music * 100.0)
	_value_labels["AudioSfxVolume"].text = "%d%%" % roundi(sfx * 100.0)
	_mute.set_pressed_no_signal(bool(_manager.get("muted")) if available else false)
	_music_slider.editable = available
	_sfx_slider.editable = available
	_mute.disabled = not available


func _track(color: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(3)
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	return style
