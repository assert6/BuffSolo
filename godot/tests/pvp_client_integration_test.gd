extends SceneTree
## Real server + two WebSockets + the production lobby/battle/result scene.

var failed: int = 0
var checks: int = 0
var url: String = "ws://127.0.0.1:19090"
var capture_dir: String = ""

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		url = args[0]
	if args.size() > 1:
		capture_dir = args[1]
		DirAccess.make_dir_recursive_absolute(capture_dir)
	root.size = Vector2i(1280, 720)
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate()
	root.add_child(shell)
	shell.pvp_client.endpoint = url
	var bot: PvpClient = PvpClient.new()
	bot.endpoint = url
	root.add_child(bot)
	var lobby: HomeLobby = shell.screen
	lobby.selected_loadout["mobility"] = "leap_strike"
	lobby.set_motion_enabled(false)
	lobby.match_panel.code_input.text = "0628"
	lobby.match_panel.code_input.text_changed.emit("0628")
	await _capture("network-match-input.png")
	lobby.pvp_join_requested.emit("0628")
	_check(await _until(func() -> bool: return shell.pvp_client.connected, 10000), "first connection opens")
	await create_timer(0.15).timeout
	_check(shell.screen is HomeLobby, "first player waits in lobby")
	var bot_loadout: Dictionary = BattleCatalog.warrior_loadout()
	bot_loadout["mobility"] = "leap_strike"
	bot.join("0628", "mage", bot_loadout)
	_check(await _until(func() -> bool: return shell.screen is PvpApp and not shell.pvp_client.latest_state.is_empty(), 20000), "same code automatically enters PvP")
	if not shell.screen is PvpApp:
		bot.leave()
		shell.queue_free()
		bot.queue_free()
		await process_frame
		quit(1)
		return
	var app: PvpApp = shell.screen
	_check(await _until(func() -> bool: return not app.state.is_empty(), 5000), "real scene receives authoritative snapshot")
	_check(app.state.get("players", []).size() == 2, "both player states present")
	_check(app.opponent.profession_id == "mage", "remote profession rendered")
	_check(not paused, "network match never pauses SceneTree")
	app.client.cast("mobility", Vector2.RIGHT)
	bot.cast("mobility", Vector2.LEFT)
	_check(await _until(func() -> bool: return not app.state.get("mobility_state", {}).is_empty(), 2000), "real WebSocket carries local leap snapshot")
	_check(app.state.get("mobility_state", {}).get("target") is Vector2, "nested mobility target decoded as vector")
	_check(await _until(func() -> bool: return not app.opponent._leap_state.is_empty(), 2000), "remote leap synchronizes hero presentation")
	await create_timer(0.7).timeout
	_check(app.hero._leap_state.is_empty(), "network leap completes without stale presentation")
	var before: float = float(app.state.get("elapsed", 0.0))
	app._focused = false
	await create_timer(0.2).timeout
	_check(float(app.state.get("elapsed", 0.0)) > before, "combat advances when local client loses focus")
	app._focused = true
	var opponent_before: Vector2 = app._opponent_target
	for index: int in range(12):
		bot.send_input(Vector2(0, 1), false, false)
		await create_timer(0.04).timeout
	bot.send_input(Vector2.ZERO, false, false)
	_check(app._opponent_target.distance_to(opponent_before) > 0.2, "remote authoritative movement reaches production view")
	var tick_before: int = int(app.state.tick)
	await create_timer(0.15).timeout
	_check(int(app.state.tick) > tick_before, "network tick continues")
	await _capture("network-battle.png")
	bot.leave()
	_check(await _until(func() -> bool: return app._finished, 6000), "opponent leave produces server-confirmed result")
	_check(int(app.state.get("winner_id", 0)) == app.client.player_id, "winner matches server identity")
	_check(app.result_panel.visible, "victory overlay visible")
	_check(not paused, "result does not stop network processing")
	await _capture("network-victory.png")
	app.home_requested.emit()
	_check(await _until(func() -> bool: return shell.screen is HomeLobby, 4000), "return to lobby clears match")
	_check(not shell.pvp_client.in_match, "leaving removes old identity")
	bot.queue_free()
	shell.queue_free()
	await process_frame
	await process_frame
	print("PvP client integration: %d checks, %d failed" % [checks, failed])
	quit(1 if failed else 0)

func _until(predicate: Callable, timeout_ms: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + timeout_ms
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await process_frame
	return false

func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(label)

func _capture(filename: String) -> void:
	if capture_dir.is_empty() or DisplayServer.get_name() == "headless":
		return
	await create_timer(0.3).timeout
	await process_frame
	RenderingServer.force_draw(false)
	_check(root.get_texture().get_image().save_png(capture_dir.path_join(filename)) == OK, "capture " + filename)
