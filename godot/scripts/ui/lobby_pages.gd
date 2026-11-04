class_name LobbyPages
extends Control
## Shared header, return control and navigation; each page owns only its content.

signal closed
signal profession_selected(id: String)

const Art = preload("res://scripts/ui/lobby_page_art.gd")
const TITLES: Dictionary = {&"class": "职业选择", &"skills": "技能选择", &"cards": "强化图鉴"}
var active_section: StringName = &"class"
var selected_profession: String = "warrior"
var content: Control
var _pages: Dictionary = {}
var _title: Label
var _nav: Dictionary = {}
var _motion_active: bool = true

func _ready() -> void:
	name = "LobbyPages"
	size = Vector2(1280, 720)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_shared_shell()
	show_section(active_section)

func _build_shared_shell() -> void:
	Art.picture(self, preload("res://assets/ui/home_logo.png"), Rect2(34, 8, 240, 100)).name = "PageLogo"
	var plate: TextureRect = Art.picture(self, LobbyRuneArt.bar(), Rect2(425, 27, 430, 73))
	plate.stretch_mode = TextureRect.STRETCH_SCALE
	plate.name = "TitlePlate"
	_title = Art.label(self, "", Rect2(440, 28, 400, 67), 38, Art.INK, true)
	_title.name = "PageTitle"
	var gem: LobbyRuneOrnament = LobbyRuneOrnament.new()
	Art.put(gem, self, Rect2(620, 6, 40, 28))
	var back: Button = Art.button(self, "", Rect2(1094, 24, 155, 61))
	back.name = "CloseLobbyModalButton"
	Art.picture(back, LobbyRuneArt.icon(5), Rect2(17, 17, 25, 28)).name = "ReturnButtonArt"
	Art.label(back, "返回", Rect2(49, 5, 91, 49), 27, Art.INK, true)
	back.pressed.connect(func() -> void: closed.emit())
	var navigation: Control = Control.new()
	navigation.name = "PageNavigation"
	navigation.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Art.put(navigation, self, Rect2(175, 630, 930, 76))
	var background: TextureRect = Art.picture(navigation, LobbyRuneArt.bar(), Rect2(0, 0, 930, 76))
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.name = "NavigationPlate"
	var keys: Array[StringName] = [&"class", &"skills", &"cards"]
	var captions: Array[String] = ["职业", "技能", "强化图鉴"]
	for index: int in range(3):
		var key: StringName = keys[index]
		var button: Button = Art.button(navigation, "", Rect2(18 + index * 302, 7, 290, 62))
		button.name = "PageNav_" + key
		Art.picture(button, LobbyRuneArt.icon(index), Rect2(41 if index < 2 else 20, 6, 50, 50))
		Art.label(button, captions[index], Rect2(99 if index < 2 else 77, 5, 195, 52), 29, Art.INK)
		button.pressed.connect(show_section.bind(key))
		_nav[key] = button

func show_section(section: StringName) -> void:
	if not TITLES.has(section):
		return
	active_section = section
	if not is_node_ready():
		return
	for page: Control in _pages.values():
		page.hide()
		page.set_motion_active(false)
	if not _pages.has(section):
		var page: Control
		match section:
			&"class":
				page = LobbyProfessionPage.new()
				page.selected_profession = selected_profession
				page.preview_changed.connect(set_profession)
			&"skills":
				page = LobbySkillsPage.new()
				page.profession_id = selected_profession
			&"cards": page = LobbyCardsPage.new()
		Art.put(page, self, Rect2(0, 0, 1280, 620))
		# Content is always behind the shared chrome and cannot cover its input.
		move_child(page, 0)
		_pages[section] = page
	content = _pages[section]
	content.show()
	content.set_motion_active(_motion_active)
	_title.text = TITLES[section]
	for key: StringName in _nav:
		var button: Button = _nav[key]
		for state: String in ["normal", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, LobbyRuneArt.style(LobbyRuneArt.bar(key == section), Color(1.12, 1.10, 1.04) if state in ["hover", "focus"] else Color.WHITE))

func set_profession(id: String) -> void:
	if not ProfessionCatalog.is_available(id) or selected_profession == id:
		return
	selected_profession = id
	if _pages.has(&"class"):
		_pages[&"class"].show_profession(id)
	if _pages.has(&"skills"):
		_pages[&"skills"].set_profession(id)
	profession_selected.emit(id)

func set_motion_active(active: bool) -> void:
	_motion_active = active
	if is_instance_valid(content):
		content.set_motion_active(active and is_visible_in_tree())

func advance(delta: float) -> void:
	if _motion_active and is_visible_in_tree() and not get_tree().paused and is_instance_valid(content):
		content.advance(delta)
