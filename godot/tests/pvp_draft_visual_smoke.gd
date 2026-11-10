extends SceneTree
## Native-rendered PvP presentation fixture. No socket, server or test protocol is used.

class RecordingClient extends PvpClient:
	var sent: Array[Dictionary] = []

	func _send(message: Dictionary) -> void:
		sent.append(message.duplicate(true))


var output: String = ProjectSettings.globalize_path("res://../docs/previews/pvp")
var app: PvpApp
var client: RecordingClient
var checks: int = 0
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	for layout: Dictionary in [
		{"window": Vector2i(1280, 720), "logical": Vector2i(1280, 720), "name": "1280x720"},
		{"window": Vector2i(1024, 576), "logical": Vector2i(1280, 720), "name": "1024x576"},
		{"window": Vector2i(1024, 576), "logical": Vector2i(1024, 576), "name": "1024x576-logical"},
	]:
		root.size = layout.window
		# Verify the shipping canvas stretch and the component's compact logical layout.
		root.content_scale_size = layout.logical
		await process_frame
		await _show_match()
		for sample: int in range(20):
			await create_timer(0.05).timeout
			_check_layout("%s entrance/breathing" % layout.name)
		await _capture("draft-%s.png" % layout.name)
		var card: RuneUpgradeCard = app.draft._cards[1] if app.draft._cards.size() == 3 else null
		_check(card != null, "Shared rune card exists")
		if card != null:
			# Window focus changes can send a neutral input during scene setup.
			client.sent.clear()
			var touch := InputEventScreenTouch.new()
			touch.index = 2
			touch.position = card.get_global_rect().get_center()
			touch.pressed = true
			root.push_input(touch, true)
			touch = touch.duplicate()
			touch.pressed = false
			root.push_input(touch, true)
			_check(client.sent.size() == 1 and str(client.sent[0].get("type", "")) == "choose_card" and str(client.sent[0].get("card_id", "")) == "move_speed", layout.name + ": touch submits the chosen rune immediately and no combat command")
			for sample: int in range(8):
				await create_timer(0.05).timeout
				_check_layout("%s selection" % layout.name)
				if sample == 2:
					await _capture("draft-%s-selected.png" % layout.name)
		if layout.name == "1280x720":
			await _check_catalog_text()
		app.queue_free()
		client.queue_free()
		await process_frame
		await process_frame
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.queue_free()
		await process_frame
		await create_timer(0.1).timeout
	print("PvP draft native visual: %d checks, %d failures; captures: %s" % [checks, failures.size(), output])
	quit(1 if not failures.is_empty() else 0)


func _show_match() -> void:
	var battle := PvpBattle.new([
		{"profession_id": "warrior", "loadout": BattleCatalog.sanitize_loadout({})},
		{"profession_id": "mage", "loadout": BattleCatalog.sanitize_loadout({})},
	])
	battle.elapsed = 48.0
	for index: int in range(2):
		var player: Dictionary = battle.players[index]
		player.position = Vector2(-2.7, 0.7) if index == 0 else Vector2(3.1, -0.6)
		player.movement.position = player.position
		player.protection_left = 0.0
	for unit: Dictionary in battle.units:
		if str(unit.kind) in ["melee", "ranged"]:
			var side: float = -1.0 if int(unit.team) == 0 else 1.0
			unit.position = Vector2(side * (0.8 if str(unit.kind) == "melee" else 3.8), Vector2(unit.position).y)
	var options: Array[Dictionary] = []
	for id: String in ["basic_damage", "move_speed", "mobility_haste"]:
		for option: Dictionary in BattleCatalog.cards():
			if str(option.id) == id:
				options.append(option)
	battle.players[0].draft_options = options
	battle.players[0].draft_id = 7
	battle.players[0].draft_remaining = 8.0
	client = RecordingClient.new()
	client.player_id = 1
	client.room_code = "0717"
	client.connected = true
	client.in_match = true
	client.latency_ms = 32
	client.latest_state = battle.snapshot(1)
	root.add_child(client)
	app = load("res://scenes/app/pvp.tscn").instantiate() as PvpApp
	app.client = client
	app.selected_loadout = BattleCatalog.sanitize_loadout({})
	root.add_child(app)
	app.set_physics_process(false)
	await process_frame
	_check(not paused, "PvP draft leaves the battle unpaused")


func _check_layout(phase: String) -> void:
	var scoreboard: Control = app.hud.get_node("PvpScoreboard") as Control
	var title: Control = app.draft.find_child("PvpDraftTitle", true, false) as Control
	_check(title != null and not title.get_global_rect().intersects(scoreboard.get_global_rect()), phase + ": title stays clear of scoreboard")
	_check(not app.draft._countdown.get_global_rect().intersects(scoreboard.get_global_rect()), phase + ": countdown stays clear of scoreboard")
	for card: Button in app.draft._cards:
		var rect: Rect2 = card.get_global_rect()
		_check(not rect.intersects(app.hud.joystick.get_global_rect()), phase + ": " + card.name + " stays clear of joystick")
		for slot: String in app.hud._skill_buttons:
			var skill: Control = app.hud._skill_buttons[slot]
			_check(not rect.intersects(skill.get_global_rect()), phase + ": " + card.name + " stays clear of " + slot)
		_check(Rect2(Vector2.ZERO, Vector2(root.content_scale_size)).encloses(rect), phase + ": " + card.name + " stays inside viewport")
		for child: Node in card.get_children():
			if child is Label:
				var label := child as Label
				_check(label.get_line_count() * label.get_line_height() <= label.size.y + 1.0, phase + ": " + card.name + " text fits its label")


func _check_catalog_text() -> void:
	var draft_id: int = 100
	for option: Dictionary in BattleCatalog.cards():
		app.draft.update_draft([option], draft_id, 8.0)
		draft_id += 1
		await process_frame
		var card: RuneUpgradeCard = app.draft._cards[0]
		var title: Label = card.get_child(0) as Label
		var description: Label = card.get_child(1) as Label
		# Labels can grow to the font's minimum height; the ornament starts at y=300.
		_check(title.get_minimum_size().y <= 300.0 - title.position.y and title.get_rect().end.y <= 300.0, str(option.id) + ": full title stays above the divider ornament")
		_check(description.get_minimum_size().y <= 74.0 and description.size.y <= 74.0, str(option.id) + ": full description fits the shared rune frame")
		print("Rune text %s: title %d lines / %.0f px, description %d lines / %.0f px" % [option.id, title.get_line_count(), title.get_minimum_size().y, description.get_line_count(), description.get_minimum_size().y])


func _capture(filename: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var error: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	_check(error == OK, "Saved screenshot " + filename)


func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok and not failures.has(message):
		failures.append(message)
		push_error(message)
