extends SceneTree

const MatchPanel = preload("res://scripts/ui/pvp_match_panel.gd")
const ResultPanel = preload("res://scripts/ui/pvp_result_panel.gd")
const DraftPanel = preload("res://scripts/ui/pvp_draft_panel.gd")

var checks: int = 0
var failures: int = 0
var submitted: Array[String] = []
var chosen: Array = []
var cancelled: int = 0
var homes: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func _run() -> void:
	_test_saved_connection()
	root.size = Vector2i(1280, 720)
	var match_panel = MatchPanel.new()
	root.add_child(match_panel)
	match_panel.join_requested.connect(func(code: String) -> void: submitted.append(code))
	match_panel.cancel_requested.connect(func() -> void: cancelled += 1)
	_check(match_panel.join_button.disabled, "Empty code cannot join")
	match_panel.code_input.text = "0a01 2z9"
	match_panel.code_input.text_changed.emit(match_panel.code_input.text)
	_check(match_panel.code_input.text == "0012", "Code filtering keeps four ASCII digits and leading zeroes")
	_check(not match_panel.join_button.disabled, "Four digits enable join")
	match_panel.code_input.text = "１２３４"
	match_panel.code_input.text_changed.emit(match_panel.code_input.text)
	_check(match_panel.code_input.text == "1234", "Code filtering normalizes full-width digits from mobile input methods")
	match_panel.code_input.text = "0000"
	match_panel.code_input.text_changed.emit("0000")
	match_panel.code_input.text_submitted.emit("0000")
	_check(submitted == ["0000"] and match_panel.is_busy(), "Enter sends the exact string 0000")
	match_panel.join_button.pressed.emit()
	_check(submitted.size() == 1, "Busy state blocks duplicate join")
	match_panel.set_status("waiting")
	_check(not match_panel.code_input.editable and match_panel.cancel_button.visible, "Waiting locks code and offers cancellation")
	match_panel.cancel_button.pressed.emit()
	_check(cancelled == 1 and not match_panel.is_busy() and match_panel.code_input.editable, "Cancellation restores input")
	match_panel.set_status("error", "房间已满")
	_check(not match_panel.join_button.disabled and match_panel._detail.text == "房间已满", "Network errors support retry")
	match_panel.queue_free()
	await process_frame
	var draft = DraftPanel.new()
	root.add_child(draft)
	draft.card_selected.connect(func(id: String, draft_id: int) -> void: chosen.append([id, draft_id]))
	var options: Array = BattleCatalog.cards().slice(0, 3)
	draft.update_draft(options, 7, 8.0)
	_check(draft.visible and draft._cards.size() == 3 and not paused, "Draft opens three cards without pausing")
	_check(draft.mouse_filter == Control.MOUSE_FILTER_IGNORE and draft._stage.mouse_filter == Control.MOUSE_FILTER_IGNORE, "Draft root and layout do not swallow combat input")
	_check(draft._cards[0].get_global_rect().end.y < 350, "Draft stays clear of bottom movement and skill controls")
	draft._cards[1].pressed.emit()
	draft._cards[1].pressed.emit()
	_check(chosen == [[str(options[1].id), 7]], "Choice is sent once with server draft id")
	draft.update_draft(options, 7, 5.0)
	_check(draft._cards[0].disabled, "Repeated snapshot does not unlock an already submitted draft")
	draft.update_draft(options, 8, 8.0)
	_check(not draft._cards[0].disabled, "A new draft unlocks choices")
	draft.update_draft([], 8, 0.0)
	_check(not draft.visible, "Empty authoritative options close the draft")
	draft.queue_free()
	await process_frame
	var result = ResultPanel.new()
	root.add_child(result)
	result.home_requested.connect(func() -> void: homes += 1)
	result.show_result({"outcome": "victory", "my_kills": 3, "opponent_kills": 1, "elapsed": 183.0, "room_code": "0012", "reason": "three_kills"})
	_check(result.visible and result._title.text == "胜 利" and result._score.text == "3  :  1", "Victory uses authoritative outcome and scores")
	_check("03:03" in result._details.text and "0012" in result._details.text, "Result retains room leading zeroes and duration")
	(result.find_child("PvpResultHomeButton", true, false) as Button).pressed.emit()
	_check(homes == 1, "Result offers return to home")
	root.size = Vector2i(1024, 576)
	await process_frame
	# Root viewport stretch preserves logical size; exercise the component's own
	# resize contract independently of the OS window's backing pixel dimensions.
	result.size = Vector2(1024, 576)
	result._layout()
	_check(is_equal_approx(result.stage.scale.x, 0.8), "Compact result scales to a 16:9 safe area")
	result.show_result({"outcome": "defeat", "my_kills": 1, "opponent_kills": 3})
	_check(result._title.text == "惜 败", "Defeat is not mislabeled victory")
	result.show_result({"outcome": "draw"})
	_check(result._title.text == "平 局", "Draw has its own result")
	result.show_result({"outcome": "victory", "reason": "leave"})
	_check(result._reason.text == "对手已退出战斗", "Explicit opponent leave uses the server reason")
	result.show_result({"outcome": "defeat", "reason": "disconnect_timeout"})
	_check(result._reason.text == "本局已结束", "Disconnected loser is not told the opponent quit")
	result.queue_free()
	await process_frame
	var home: HomeLobby = load("res://scenes/home/home.tscn").instantiate() as HomeLobby
	root.add_child(home)
	home.set_motion_enabled(false)
	_check(home.match_panel != null and home.find_child("StartTrainingButton", true, false) != null, "Home exposes room input alongside the single-player entry")
	home.set_match_status("waiting")
	_check((home.find_child("Nav_class", true, false) as Button).disabled and (home.find_child("StartTrainingButton", true, false) as Button).disabled, "Waiting locks the submitted build and single-player navigation")
	home.set_match_status("idle")
	_check(not (home.find_child("Nav_class", true, false) as Button).disabled, "Cancel unlocks lobby selection")
	home.open_connection_settings()
	var address: LineEdit = home.find_child("PvpServerAddressInput", true, false) as LineEdit
	_check(address != null and address.text == home.server_url, "Connection settings show the configured server")
	address.text = "ws://192.168.1.2:9080"
	(home.find_child("CloseLobbyModalButton", true, false) as Button).pressed.emit()
	_check(home.server_url == "ws://192.168.1.2:9080" and not is_instance_valid(home.modal), "Connection settings accept and preserve an App LAN server address")
	home.queue_free()
	await process_frame
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("PvP UI: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_saved_connection() -> void:
	var had_environment: bool = OS.has_environment("BUFFSOLO_SERVER")
	var original_environment: String = OS.get_environment("BUFFSOLO_SERVER")
	OS.unset_environment("BUFFSOLO_SERVER")
	var settings := ConfigFile.new()
	_check(PvpClient.default_endpoint() == "wss://assert6.com/pvp", "Unconfigured clients use the deployed WSS service")
	_check(PvpClient.endpoint_from_settings(settings) == PvpClient.DEFAULT_ENDPOINT, "A fresh install uses the online server")
	settings.set_value("connection", "server", "ws://127.0.0.1:9080")
	var original_settings: String = settings.encode_to_text()
	_check(PvpClient.endpoint_from_settings(settings) == PvpClient.DEFAULT_ENDPOINT, "Old saved loopback defaults no longer send phone clients to themselves")
	_check(settings.encode_to_text() == original_settings, "Reading legacy preferences does not overwrite the saved file")
	if not OS.has_feature("web"):
		settings.set_value("connection", "server", "ws://192.168.1.2:9080")
		_check(PvpClient.endpoint_from_settings(settings) == "ws://192.168.1.2:9080", "Existing custom LAN servers survive the default change")
		settings.set_value("connection", "server", "ws://127.0.0.1:9080")
		settings.set_value("connection", "version", PvpClient.SETTINGS_VERSION)
		_check(PvpClient.endpoint_from_settings(settings) == "ws://127.0.0.1:9080", "A new explicit loopback selection remains available for local testing")
	OS.set_environment("BUFFSOLO_SERVER", "ws://127.0.0.1:19080")
	_check(PvpClient.endpoint_from_settings(settings) == "ws://127.0.0.1:19080", "An explicit launch endpoint wins over saved settings")
	if had_environment:
		OS.set_environment("BUFFSOLO_SERVER", original_environment)
	else:
		OS.unset_environment("BUFFSOLO_SERVER")
