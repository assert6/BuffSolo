class_name RuneUpgradeDraft
extends Control
## Owns the short selection transition, including when the simulation is paused.

signal chosen(id: String)
const DESIGN_SIZE: Vector2 = Vector2(1000, 568)
var cards: Array[RuneUpgradeCard] = []
var _committed: bool = false
var _time: float = 0.0

func setup(options: Array) -> void:
	custom_minimum_size = DESIGN_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title: Label = Label.new()
	title.text = "升级！"
	title.position = Vector2(350, 59)
	title.size = Vector2(300, 56)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", RuneUpgradeCard.BOLD)
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", RuneUpgradeCard.INK)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title)
	var gap: float = 24
	var start: float = (DESIGN_SIZE.x - options.size() * 300 - (options.size() - 1) * gap) * 0.5
	for i: int in range(options.size()):
		var card: RuneUpgradeCard = RuneUpgradeCard.new()
		card.configure(options[i])
		card.position = Vector2(start + i * (300 + gap), 124)
		card.size = Vector2(300, 438)
		card.pressed.connect(_select.bind(card))
		add_child(card)
		cards.append(card)
		card.enter()

func _select(card: RuneUpgradeCard) -> void:
	if _committed:
		return
	_committed = true
	for item: RuneUpgradeCard in cards:
		item.resolve(item == card)
	# The tween is bound to this modal: leaving/retrying cancels a pending choice.
	var transition: Tween = create_tween()
	transition.tween_interval(0.38)
	transition.tween_callback(func() -> void: chosen.emit(card.card_id))

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()

func _draw() -> void:
	var p: Vector2 = Vector2(500, 29 + sin(_time * 1.7) * 3)
	var top: Vector2 = p + Vector2(0, -23)
	var bottom: Vector2 = p + Vector2(0, 23)
	var left: Vector2 = p + Vector2(-13, 0)
	var right: Vector2 = p + Vector2(13, 0)
	for i: int in range(3):
		draw_circle(p, 25 + i * 7, Color(0.35, 1, 0.62, 0.022))
	draw_colored_polygon(PackedVector2Array([top, left, p]), Color("c9ffbe"))
	draw_colored_polygon(PackedVector2Array([top, p, right]), Color("7edc8d"))
	draw_colored_polygon(PackedVector2Array([left, bottom, p]), Color("4eae74"))
	draw_colored_polygon(PackedVector2Array([p, bottom, right]), Color("2b795a"))
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(500 + side * 111, 87), Vector2(500 + side * 194, 87), Color("c6a760"), 1.5, true)
	for i: int in range(8):
		var point: Vector2 = Vector2(500 + sin(i * 9.3) * 75, 17 + fmod(i * 11.0 - _time * 9 + 10000, 65))
		var opacity: float = (0.4 + sin(_time * 1.5 + i) * 0.3) * (1.0 - absf(point.y - 40) / 45)
		draw_colored_polygon(PackedVector2Array([point + Vector2(0, -3), point + Vector2(2, 0), point + Vector2(0, 3), point + Vector2(-2, 0)]), Color(0.7, 1, 0.66, opacity))
