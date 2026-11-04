extends SceneTree
## Native rendering and pointer-input smoke test for the three lobby pages.

var shell: GameShell
var output: String = "res://../docs/previews/lobby-pages-implemented"
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	root.size = Vector2i(1280, 720)
	shell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	await create_timer(0.5).timeout
	var home: HomeLobby = shell.screen as HomeLobby
	await _click(home, "Nav_class")
	await create_timer(0.4).timeout
	_expect(home.modal is LobbyPages, "Pointer opens profession page")
	await _capture("profession.png")
	await _click(home.modal, "NextProfessionButton")
	_expect((home.modal as LobbyPages).content.preview_profession == "assassin", "Pointer browses profession")
	await _click(home.modal, "PreviousProfessionButton")
	await _click(home.modal, "PageNav_skills")
	await create_timer(0.3).timeout
	await _capture("skills.png")
	await _click(home.modal, "NextSkill")
	_expect((home.modal as LobbyPages).content.current_preview().id == "ice_arrow", "Pointer browses skill")
	await create_timer(0.3).timeout
	await _capture("skill-preview.png")
	await _click(home.modal, "SkillSlotPassive")
	_expect((home.modal as LobbyPages).content.active_slot == "passive", "Pointer changes skill slot")
	await create_timer(0.3).timeout
	await _capture("passive.png")
	await _click(home.modal, "PageNav_cards")
	await _capture("cards.png")
	await _click(home.modal, "NextCards")
	_expect((home.modal as LobbyPages).content.page_index == 1, "Pointer pages through catalog")
	await _click(home.modal, "PreviousCards")
	for dimensions: Vector2i in [Vector2i(1024, 576), Vector2i(1560, 720)]:
		root.size = dimensions
		await create_timer(0.15).timeout
		for key: String in ["class", "skills", "cards"]:
			await _click(home.modal, "PageNav_" + key)
			_expect((home.modal as LobbyPages).active_section == StringName(key), "Scaled pointer navigation: " + key)
			await create_timer(0.25).timeout
			await _capture("%s-%dx%d.png" % [key, dimensions.x, dimensions.y])
	root.size = Vector2i(1280, 720)
	await process_frame
	# Capture one exact period from the real rendering path for visual motion review.
	home.set_process(false)
	home.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var cards: LobbyCardsPage = (home.modal as LobbyPages).content as LobbyCardsPage
	cards.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	(home.modal as LobbyPages).set_motion_active(true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output.path_join("motion")))
	for frame: int in range(60):
		await _capture("motion/frame-%03d.png" % frame)
		(home.modal as LobbyPages).advance(0.05)
	await _click(home.modal, "CloseLobbyModalButton")
	_expect(not is_instance_valid(home.modal), "Pointer returns to home")
	await _capture("returned-home.png")
	print("Lobby page visual/input smoke: %d failures" % failures)
	shell.queue_free()
	await process_frame
	quit(1 if failures else 0)

func _capture(filename: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var result: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	_expect(result == OK, "Capture " + filename)

func _click(parent: Node, child_name: String) -> void:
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
