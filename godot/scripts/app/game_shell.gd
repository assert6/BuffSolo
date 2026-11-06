class_name GameShell
extends Node
## Owns the lobby/climbing lifecycle; only one screen is alive at a time.

var progress: ClimbProgress = ClimbProgress.new()
var selected_floor: int = 1
var selected_profession: String = "warrior"
var selected_loadout: Dictionary = BattleCatalog.warrior_loadout()
var screen: Node
var _switching: bool = false
var pvp_client: PvpClient


func _ready() -> void:
	pvp_client = PvpClient.new()
	pvp_client.name = "PvpClient"
	add_child(pvp_client)
	var saved: ConfigFile = ConfigFile.new()
	if saved.load("user://pvp_settings.cfg") == OK and not OS.has_feature("web") and OS.get_environment("BUFFSOLO_SERVER").is_empty():
		pvp_client.endpoint = str(saved.get_value("connection", "server", pvp_client.endpoint))
	pvp_client.status_changed.connect(_on_pvp_status)
	pvp_client.matched.connect(_on_pvp_matched)
	_show_home()


func enter_training() -> void:
	if _switching:
		return
	pvp_client.leave()
	if screen is HomeLobby:
		selected_floor = (screen as HomeLobby).selected_floor
		selected_profession = (screen as HomeLobby).selected_profession
		selected_loadout = BattleCatalog.sanitize_loadout((screen as HomeLobby).selected_loadout)
	_switching = true
	_show_training.call_deferred()


func return_home() -> void:
	if _switching:
		return
	if screen is TrainingApp:
		selected_loadout = BattleCatalog.sanitize_loadout((screen as TrainingApp).selected_loadout)
	pvp_client.leave()
	_switching = true
	_show_home.call_deferred()


func _show_home() -> void:
	var home: HomeLobby = load("res://scenes/home/home.tscn").instantiate() as HomeLobby
	home.selected_profession = selected_profession
	home.selected_loadout = selected_loadout.duplicate(true)
	home.server_url = pvp_client.endpoint
	home.pvp_join_requested.connect(_join_pvp)
	home.pvp_cancel_requested.connect(func() -> void: pvp_client.leave())
	home.server_url_changed.connect(_set_server_url)
	home.profession_selected.connect(func(id: String) -> void: selected_profession = id)
	home.loadout_selected.connect(func(value: Dictionary) -> void: selected_loadout = BattleCatalog.sanitize_loadout(value))
	_replace(home)
	get_node("/root/AudioManager").set_context("lobby")
	screen.set_progress(progress.highest)
	screen.training_requested.connect(enter_training)


func _set_server_url(url: String) -> void:
	pvp_client.endpoint = url.strip_edges()
	var config: ConfigFile = ConfigFile.new()
	config.set_value("connection", "server", pvp_client.endpoint)
	config.save("user://pvp_settings.cfg")


func _join_pvp(code: String) -> void:
	if _switching or not screen is HomeLobby:
		return
	selected_profession = screen.selected_profession
	selected_loadout = screen.selected_loadout.duplicate(true)
	pvp_client.join(code, selected_profession, selected_loadout)


func _on_pvp_status(status: String, message: String) -> void:
	if screen is HomeLobby:
		screen.set_match_status(status, message)


func _on_pvp_matched(_data: Dictionary) -> void:
	if screen is PvpApp or _switching:
		return
	_switching = true
	_show_pvp.call_deferred()


func _show_pvp() -> void:
	var loading: BattleLoading = BattleLoading.new()
	add_child(loading)
	loading.update_progress(0.25, "对手已就位，准备对战…")
	await get_tree().process_frame
	await get_tree().process_frame
	if not pvp_client.in_match:
		loading.queue_free()
		_switching = false
		return
	var battle_screen: PvpApp = load("res://scenes/app/pvp.tscn").instantiate()
	battle_screen.client = pvp_client
	battle_screen.profession_id = selected_profession
	battle_screen.selected_loadout = selected_loadout.duplicate(true)
	var hero: HeroView = battle_screen.get_node("World/Hero")
	hero.style_id = "fresh_adventure"
	hero.profession_id = selected_profession
	battle_screen.home_requested.connect(return_home)
	_replace(battle_screen)
	loading.queue_free()


func _show_training() -> void:
	var loading := BattleLoading.new()
	add_child(loading)
	# Present the cover before doing scene/resource work, including on Web.
	await get_tree().process_frame
	await get_tree().process_frame
	var battle_screen: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	battle_screen.floor_number = selected_floor
	battle_screen.profession_id = selected_profession
	battle_screen.selected_loadout = selected_loadout.duplicate(true)
	battle_screen.progress = progress
	battle_screen.visual_style = "fresh_adventure"
	battle_screen.staged_loading = true
	# Set the child before _ready too, so non-warrior choices aren't first
	# constructed as a warrior and immediately replaced.
	var hero: HeroView = battle_screen.get_node("World/Hero") as HeroView
	hero.style_id = battle_screen.visual_style
	hero.profession_id = selected_profession
	battle_screen.loading_progress.connect(loading.update_progress)
	_replace(battle_screen, false)
	if not battle_screen.is_prepared():
		await battle_screen.preparation_finished
	remove_child(loading)
	loading.queue_free()
	_switching = false
	screen.home_requested.connect(return_home)


func _replace(next: Node, finish_switch: bool = true) -> void:
	if is_instance_valid(screen):
		remove_child(screen)
		screen.queue_free()
	get_tree().paused = false
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		if InputMap.has_action(action):
			Input.action_release(action)
	screen = next
	add_child(screen)
	_switching = not finish_switch
