class_name RuneUpgradeCard
extends Button
## Live text and input over a reusable stone frame; the art contains no baked-in stats.

const FRAME: Texture2D = preload("res://assets/ui/upgrade/rune-card.png")
const ICONS: Texture2D = preload("res://assets/ui/upgrade/rune-icons.png")
const BOLD: Font = preload("res://assets/fonts/buffsolo_ui_bold.ttf")
const INK: Color = Color("fff0c1")
const GOLD: Color = Color("f4d080")
const BREATH_PERIOD: float = 2.8
const BREATH_AMPLITUDE: float = 0.018
var card_id: String
var icon_index: int = 0
var accent: Color = GOLD
var emphasis: float = 0.0
var burst: float = 0.0
var chosen: bool = false
var _motion: Tween
var _hover: Tween
var _breathing: bool = false
var _breath_time: float = 0.0

func configure(option: Dictionary) -> void:
	card_id = str(option.id)
	name = "Card_" + card_id
	tooltip_text = str(option.get("name", "强化")) + " · " + str(option.get("description", ""))
	icon_index = _icon_for(card_id)
	accent = [GOLD, Color("91e0b5"), Color("8bcefa"), GOLD, Color("a0d3e9"), Color("fba4a2"), GOLD, Color("91e0b5"), Color("ffb663")][icon_index]
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_ALL
	mouse_entered.connect(_set_emphasis.bind(true))
	mouse_exited.connect(_set_emphasis.bind(false))
	focus_entered.connect(_set_emphasis.bind(true))
	focus_exited.connect(_set_emphasis.bind(false))
	_label(str(option.get("name", "强化")), Rect2(23, 247, 254, 45), 30, true)
	_label(str(option.get("description", "")), Rect2(31, 320, 238, 74), 19, false)

func _label(value: String, rect: Rect2, font_size: int, bold: bool) -> void:
	var label: Label = Label.new()
	label.text = value
	label.position = rect.position
	label.size = rect.size
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", INK)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	label.add_theme_constant_override("shadow_offset_y", 2)
	if bold:
		label.add_theme_font_override("font", BOLD)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)

func enter() -> void:
	_breathing = false
	_breath_time = 0.0
	pivot_offset = size * 0.5
	var destination: Vector2 = position
	position.y += 24
	modulate.a = 0
	scale = Vector2.ONE * 0.94
	_motion = create_tween()
	_motion.set_parallel(true)
	_motion.tween_property(self, "position", destination, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion.tween_property(self, "modulate:a", 1.0, 0.22)
	_motion.finished.connect(func() -> void: _breathing = true)

func _set_emphasis(active: bool) -> void:
	if disabled:
		return
	if _hover != null:
		_hover.kill()
	_hover = create_tween()
	_hover.tween_property(self, "emphasis", 1.0 if active or has_focus() else 0.0, 0.13)

func resolve(selected: bool) -> void:
	_breathing = false
	disabled = true
	chosen = selected
	if _motion != null:
		_motion.kill()
	if _hover != null:
		_hover.kill()
	_motion = create_tween().set_parallel(true)
	if selected:
		modulate.a = 1.0
		_motion.tween_property(self, "emphasis", 1.0, 0.08)
		_motion.tween_property(self, "scale", Vector2.ONE * 1.06, 0.20).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_motion.tween_property(self, "position:y", position.y - 12, 0.20)
		_motion.tween_property(self, "burst", 1.0, 0.38)
	else:
		_motion.tween_property(self, "modulate:a", 0.12, 0.24)
		_motion.tween_property(self, "scale", Vector2.ONE * 0.94, 0.24)

func _process(delta: float) -> void:
	if _breathing and not disabled:
		_breath_time += delta
		# Fade in after entrance; selection takes over from the current scale without a jump.
		var fade: float = smoothstep(0.0, 0.6, _breath_time)
		var wave: float = sin(_breath_time * TAU / BREATH_PERIOD)
		scale = Vector2.ONE * (1.0 + wave * BREATH_AMPLITUDE * fade)
	queue_redraw()

func _draw() -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, size)
	draw_texture_rect(FRAME, rect, false, Color(1 + emphasis * 0.12, 1 + emphasis * 0.10, 1 + emphasis * 0.06))
	# The atlas is sampled directly; source images stay intact.
	var cell: Vector2 = Vector2(ICONS.get_size()) / 3.0
	var source: Rect2 = Rect2(Vector2(icon_index % 3, icon_index / 3) * cell, cell)
	draw_texture_rect_region(ICONS, Rect2(53, 50 - emphasis * 4, 194, 194), source)
	var center: Vector2 = Vector2(150, 307)
	draw_line(center + Vector2(-63, 0), center + Vector2(-14, 0), Color(GOLD, 0.5 + emphasis * 0.5), 1.4, true)
	draw_line(center + Vector2(14, 0), center + Vector2(63, 0), Color(GOLD, 0.5 + emphasis * 0.5), 1.4, true)
	_diamond(center, Vector2(5, 7), GOLD)
	if emphasis > 0.01:
		var rim: PackedVector2Array = PackedVector2Array([Vector2(30, 18), Vector2(265, 18), Vector2(286, 53), Vector2(286, 382), Vector2(260, 421), Vector2(35, 421), Vector2(13, 383), Vector2(13, 55), Vector2(30, 18)])
		draw_polyline(rim, Color(GOLD, emphasis * 0.10), 9, true)
		draw_polyline(rim, Color(GOLD, emphasis * 0.55), 1.5, true)
	if chosen:
		for i: int in range(14):
			var angle: float = i * TAU / 14.0
			var p: Vector2 = Vector2(150, 190) + Vector2(cos(angle) * 135, sin(angle) * 175) * (0.45 + burst * 0.65)
			_diamond(p, Vector2(3, 6) * (1.0 - burst * 0.6), Color(accent, sin(burst * PI)))

func _diamond(p: Vector2, radius: Vector2, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -radius.y), p + Vector2(radius.x, 0), p + Vector2(0, radius.y), p + Vector2(-radius.x, 0)]), color)

static func _icon_for(id: String) -> int:
	match id:
		"move_speed": return 1
		"mobility_haste": return 2
		"damage_haste", "buff_haste", "global_haste": return 3
		"armor", "resistance", "shield": return 4
		"health": return 5
		"crit", "crit_damage", "elite_damage": return 6
		"area": return 7
		"burn": return 8
		_: return 0
