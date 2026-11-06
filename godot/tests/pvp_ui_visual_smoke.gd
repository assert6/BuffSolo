extends SceneTree
## Actual rendered UI fixtures, not a simulated network match or a claimed win.

var output: String = "/tmp/buffsolo-pvp-ui"


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		output = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	var home: HomeLobby = load("res://scenes/home/home.tscn").instantiate() as HomeLobby
	root.add_child(home)
	home.set_motion_enabled(false)
	home.match_panel.code_input.text = "0717"
	home.match_panel.code_input.text_changed.emit("0717")
	await create_timer(0.5).timeout
	await _capture("match-input.png")
	home.set_match_status("waiting")
	await _capture("match-waiting.png")
	home.set_match_status("idle")
	var result := PvpResultPanel.new()
	home.add_child(result)
	result.show_result({"outcome": "victory", "my_kills": 3, "opponent_kills": 1, "elapsed": 183.0, "room_code": "0717", "profession_id": "warrior", "reason": "three_kills"})
	await _capture("victory.png")
	root.size = Vector2i(1024, 576)
	await create_timer(0.1).timeout
	await _capture("victory-compact.png")
	result.queue_free()
	await process_frame
	await _capture("match-input-compact.png")
	home.queue_free()
	await process_frame
	print("PvP UI captures: ", output)
	quit()


func _capture(filename: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	var error: Error = root.get_texture().get_image().save_png(output.path_join(filename))
	if error != OK:
		push_error("PvP UI screenshot failed: " + filename)
		quit(1)
