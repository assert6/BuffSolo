class_name LobbyRuneArt
extends RefCounted
## Native controls share the approved rune stone art; no labels are baked into images.

const PANEL: Texture2D = preload("res://assets/ui/upgrade/rune-card.png")
const BAR: Texture2D = preload("res://assets/ui/lobby_rune/stone-bar.png")
const EMERALD: Texture2D = preload("res://assets/ui/lobby_rune/emerald-button.png")
const NAV_ICONS: Texture2D = preload("res://assets/ui/lobby_rune/gold-nav-icons.png")
const SKILL_ICONS: Texture2D = preload("res://assets/ui/upgrade/rune-icons.png")

static func bar(primary: bool = false) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = EMERALD if primary else BAR
	# Remove only transparent outer padding at render time; original files stay intact.
	texture.region = Rect2(10, 30, 2152, 660) if primary else Rect2(0, 84, 2172, 502)
	return texture

static func icon(index: int, skills: bool = false) -> AtlasTexture:
	var texture: AtlasTexture = AtlasTexture.new()
	texture.atlas = SKILL_ICONS if skills else NAV_ICONS
	var cell: Vector2 = texture.atlas.get_size() / 3.0
	texture.region = Rect2(Vector2(index % 3, index / 3) * cell, cell)
	return texture

static func style(texture: Texture2D, tint: Color = Color.WHITE) -> StyleBoxTexture:
	var box: StyleBoxTexture = StyleBoxTexture.new()
	box.texture = texture
	box.modulate_color = tint
	return box
