class_name BattleLoading
extends CanvasLayer
## Covers the battle until preparation finishes; input cannot leak through it.

var _label: Label
var _progress: ProgressBar


func _ready() -> void:
	name = "BattleLoading"
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Loading must keep advancing while gameplay is paused, even when no
	# always-processing diagnostic node exists. This node is freed on entry.
	set_process(true)
	var shade := ColorRect.new()
	shade.color = Color("172b25")
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.add_child(center)
	var stack := VBoxContainer.new()
	stack.custom_minimum_size.x = 320
	stack.add_theme_constant_override("separation", 20)
	center.add_child(stack)
	_label = Label.new()
	_label.text = "准备出发…"
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_override("font", preload("res://assets/fonts/buffsolo_ui_bold.ttf"))
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_color", Color("fff0c1"))
	stack.add_child(_label)
	_progress = ProgressBar.new()
	_progress.custom_minimum_size.y = 12
	_progress.show_percentage = false
	for part: String in ["background", "fill"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("304a3b") if part == "background" else Color("86cb6c")
		style.set_corner_radius_all(6)
		_progress.add_theme_stylebox_override(part, style)
	stack.add_child(_progress)


func update_progress(fraction: float, message: String) -> void:
	_label.text = message
	_progress.value = clampf(fraction, 0.0, 1.0) * 100.0
