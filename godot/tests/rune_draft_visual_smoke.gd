extends SceneTree
## Native renderer checks for the selected concept, compact layout and selection feedback.

var app: TrainingApp
var output: String = "/tmp/buffsolo-rune-review"

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(output)
	root.size = Vector2i(1280, 720)
	app = load("res://scenes/app/app.tscn").instantiate()
	root.add_child(app)
	app.set_visual_style("fresh_adventure")
	app.set_physics_process(false)
	app.set_window_active(true)
	await create_timer(0.3).timeout
	app.battle.award_xp(20)
	app.battle.step(1.0 / 60, app.movement.position, Vector2.RIGHT, false, false)
	app.battle.draft_options.clear()
	for id: String in ["basic_damage", "move_speed", "mobility_haste"]:
		for data: Dictionary in BattleCatalog.CARDS:
			if data.id == id:
				app.battle.draft_options.append(data.duplicate(true))
	app._update_battle()
	await create_timer(0.65).timeout
	await capture("cards.png")
	root.size = Vector2i(960, 540)
	await create_timer(0.15).timeout
	await capture("cards-compact.png")
	root.size = Vector2i(1280, 720)
	await create_timer(0.1).timeout
	var card: Button = app.hud.find_child("Card_move_speed", true, false)
	card.grab_focus()
	await create_timer(0.18).timeout
	await capture("cards-focus.png")
	# Use an actual touch press/release through the viewport, including paused UI input.
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.index = 0
	touch.position = card.get_global_rect().get_center()
	touch.pressed = true
	root.push_input(touch, true)
	touch = touch.duplicate()
	touch.pressed = false
	root.push_input(touch, true)
	await create_timer(0.16).timeout
	await capture("cards-selected.png")
	await create_timer(0.35).timeout
	if app.hud.is_modal_open() or app.battle.modifiers.counts.get("move_speed", 0) != 1:
		push_error("Touch choice did not complete exactly once while paused")
		quit(1)
		return
	app.queue_free()
	await process_frame
	print("Rune draft visual and touch check passed")
	quit()

func capture(file: String) -> void:
	await process_frame
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(output.path_join(file))
