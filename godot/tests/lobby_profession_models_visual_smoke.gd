extends SceneTree
## Native-only, deterministic captures: three authored character previews and return to warrior.
## Run: Godot --path godot --script res://tests/lobby_profession_models_visual_smoke.gd

var output: String = "res://../docs/previews/lobby-profession-models"
var failures: int = 0
var _home: HomeLobby

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("Profession screenshots require the native renderer; omit --headless.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(1280, 720)
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	await process_frame
	var home: HomeLobby = shell.screen as HomeLobby
	_home = home
	home.set_process(false)
	home.set_motion_enabled(true)
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _click(home, "Nav_class")
	var pages: LobbyPages = home.modal as LobbyPages
	if pages == null:
		push_error("The real lobby profession entry did not open its page.")
		quit(1)
		return
	var professions: LobbyProfessionPage = pages.content as LobbyProfessionPage
	for id: String in ["mage", "assassin", "archer"]:
		professions.show_profession(id)
		await process_frame
		home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		pages.advance(0.35)
		_expect(professions.presentation.visible and professions.presentation.knight.actor.character_id == id, "The " + id + " capture uses its corresponding real model")
		await _capture(id + "-idle.png")
		await _click(professions.presentation, "LobbyHeroButton")
		home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		var interaction_length: float = professions.presentation.knight.actor.animation_player.get_animation("Interact").length
		pages.advance(interaction_length * 0.5)
		_expect(professions.presentation.knight.actor.animation_player.current_animation == "Interact", "The " + id + " interaction capture uses the authored clip")
		await _capture(id + "-interact.png")
	professions.show_profession("warrior")
	await process_frame
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	pages.advance(0.35)
	_expect(professions.presentation.knight.actor.character_id == "warrior" and professions.selected_profession == "warrior", "Return restores the current warrior while playable selection remains unchanged")
	await _capture("returned-warrior.png")
	print("Profession model visual smoke: %d failures; output: %s" % [failures, ProjectSettings.globalize_path(output)])
	shell.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _capture(filename: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var result: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	_expect(result == OK, "Capture " + filename)

func _click(parent: Node, child_name: String) -> void:
	# A native capture can run while the developer's desktop regains focus.
	# Pin the requested display phase here; focus-freeze behavior is tested separately.
	if is_instance_valid(_home):
		_home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var control: Control = parent.find_child(child_name, true, false) as Control
	_expect(control != null, "Find " + child_name)
	if control == null:
		return
	var point: Vector2 = control.get_global_transform_with_canvas() * (control.size * 0.5)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = point
	motion.global_position = point
	root.push_input(motion, true)
	for pressed: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = point
		event.global_position = point
		event.pressed = pressed
		root.push_input(event, true)
	await process_frame

func _expect(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
