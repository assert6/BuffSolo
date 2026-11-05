class_name LobbyPageArt
extends RefCounted
## One shared art vocabulary for all lobby pages; text always stays native and live.

const INK: Color = Color("fff0c1")
const MUTED: Color = Color("c6c8ac")
const GOLD: Color = Color("f4d080")
const ATLAS: Texture2D = preload("res://assets/ui/lobby_pages/skill-and-controls.png")
const BOLD: Font = preload("res://assets/fonts/buffsolo_ui_bold.ttf")
const REGULAR: Font = preload("res://assets/fonts/buffsolo_ui.ttf")
const SKILL_ATLAS: Texture2D = preload("res://assets/ui/skills/skill-icons.webp")
const SKILL_INDICES: Dictionary = {"shield": 0, "empower": 1, "regeneration": 2, "rapid_strikes": 3, "bloodlust": 4, "flash": 5, "shadow_step": 6, "leap_strike": 7, "shadow_veil": 8}
const DAMAGE_ATLAS: Texture2D = preload("res://assets/ui/skills/damage-icons.webp")
const DAMAGE_INDICES: Dictionary = {"chain_lightning": 0, "plague": 1, "earth_slash": 2}
static var _icons: Dictionary = {}

static func put(node: Control, parent: Node, rectangle: Rect2) -> void:
	parent.add_child(node)
	node.position = rectangle.position
	node.size = rectangle.size

static func label(parent: Node, value: String, rectangle: Rect2, font_size: int = 22, color: Color = INK, centered: bool = false) -> Label:
	var node: Label = Label.new()
	# Keep the authored rectangle while callers enable wrapping or change text.
	# Otherwise a long unwrapped line permanently expands the control on insertion.
	node.clip_text = true
	node.text = value
	node.add_theme_font_override("font", BOLD if font_size >= 22 else REGULAR)
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0.04, 0.02, 0.8))
	node.add_theme_constant_override("shadow_offset_y", 2)
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(node, parent, rectangle)
	return node

static func picture(parent: Node, texture: Texture2D, rectangle: Rect2) -> TextureRect:
	var node: TextureRect = TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	put(node, parent, rectangle)
	return node

static func panel(parent: Node, rectangle: Rect2) -> Panel:
	var node: Panel = Panel.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("panel", LobbyRuneArt.style(LobbyRuneArt.PANEL))
	put(node, parent, rectangle)
	return node

static func button(parent: Node, value: String, rectangle: Rect2, selected: bool = false) -> Button:
	var node: Button = Button.new()
	node.focus_mode = Control.FOCUS_NONE
	node.text = value
	node.add_theme_font_override("font", BOLD)
	node.add_theme_font_size_override("font_size", 24)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		var tint: Color = Color.WHITE
		if state in ["pressed", "hover_pressed"]:
			tint = Color(0.8, 0.9, 0.85)
		elif state == "disabled":
			tint = Color(0.6, 0.65, 0.6)
		node.add_theme_stylebox_override(state, LobbyRuneArt.style(LobbyRuneArt.bar(selected), tint))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(state, INK)
	put(node, parent, rectangle)
	return node

static func arrow(parent: Node, rectangle: Rect2, direction: int) -> Button:
	var node: Button = Button.new()
	node.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		node.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	put(node, parent, rectangle)
	var art: TextureRect = picture(node, icon("left" if direction < 0 else "right"), Rect2(Vector2.ZERO, rectangle.size))
	art.name = "StoneArrowArt"
	node.button_down.connect(func() -> void: art.modulate = Color(0.82, 0.88, 0.82))
	node.button_up.connect(func() -> void: art.modulate = Color.WHITE)
	return node

static func icon(key: String) -> Texture2D:
	if _icons.has(key):
		return _icons[key]
	if DAMAGE_INDICES.has(key):
		var damage_icon: AtlasTexture = AtlasTexture.new()
		damage_icon.atlas = DAMAGE_ATLAS
		damage_icon.region = Rect2(Vector2(int(DAMAGE_INDICES[key]) * 256 + 8, 8), Vector2(240, 240))
		damage_icon.filter_clip = true
		_icons[key] = damage_icon
		return damage_icon
	if SKILL_INDICES.has(key):
		var skill_icon: AtlasTexture = AtlasTexture.new()
		var index: int = int(SKILL_INDICES[key])
		skill_icon.atlas = SKILL_ATLAS
		skill_icon.region = Rect2(Vector2(index % 3, index / 3) * 256.0 + Vector2(8, 8), Vector2(240, 240))
		skill_icon.filter_clip = true
		_icons[key] = skill_icon
		return skill_icon
	var indices: Dictionary = {"whirlwind": 0, "fireball": 1, "ice_arrow": 2, "rage": 3, "flying_kick": 4, "blood": 5, "warrior": 6, "left": 7, "right": 8}
	var texture: Texture2D
	if indices.has(key):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = ATLAS
		var cell: Vector2 = ATLAS.get_size() / 3.0
		var index: int = indices[key]
		# Trim the atlas cell's safety gutter at sampling time, without editing the asset.
		atlas.region = Rect2(Vector2(index % 3, index / 3) * cell + cell * 0.07, cell * 0.86)
		atlas.filter_clip = true
		texture = atlas
	else:
		var rune_indices: Dictionary = {"sword": 0, "daggers": 0, "boots": 1, "roll": 1, "arrow": 2, "bow": 2, "flash": 2, "shield": 4, "heart": 5, "wand": 6}
		texture = rune_icon(rune_indices[key]) if rune_indices.has(key) else LobbyRuneArt.icon(0)
	_icons[key] = texture
	return texture

static func rune_icon(index: int) -> Texture2D:
	return LobbyRuneArt.icon(index, true)

static func divider(parent: Node, rectangle: Rect2) -> void:
	var ornament: LobbyRuneOrnament = LobbyRuneOrnament.new()
	ornament.crystal = false
	put(ornament, parent, rectangle)
