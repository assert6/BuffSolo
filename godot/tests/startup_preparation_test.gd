extends SceneTree
## Loading is a real lifecycle boundary: no combat/input until preparation ends.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error(message)

func _new_staged() -> TrainingApp:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = "fresh_adventure"
	app.staged_loading = true
	return app

func _run() -> void:
	root.size = Vector2i(1280, 720)
	await _prepare_scene()
	await _cancel_scene()
	await _shell_transition()
	_check(not paused, "Startup checks leave the scene tree unpaused")
	# As in game_audio_test, let the last crossfade and mixer references finish
	# before exiting this unusually fast sequence of screen transitions.
	var audio: Node = root.get_node_or_null("AudioManager")
	if audio != null:
		audio.stop_effects()
		audio.set_context("")
		await create_timer(0.7).timeout
	print("Startup preparation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _prepare_scene() -> void:
	var app: TrainingApp = _new_staged()
	var progress_values: Array[float] = []
	var messages: Array[String] = []
	var completed: Array[bool] = [false]
	app.loading_progress.connect(func(fraction: float, message: String) -> void:
		progress_values.append(fraction)
		messages.append(message)
	)
	app.preparation_finished.connect(func() -> void: completed[0] = true)
	root.add_child(app)
	_check(not app.is_prepared(), "Staged entrance yields before completing preparation")
	var loading_frames: int = 0
	var frozen: bool = true
	var input_blocked: bool = true
	while not app.is_prepared() and loading_frames < 360:
		app._on_attack_changed(true)
		app._cast_skill("damage", Vector2.RIGHT)
		if InputMap.has_action("move_right"):
			Input.action_press("move_right")
		var position: Vector2 = app.movement.position if app.movement != null else Vector2.ZERO
		app._physics_process(1.0 / 60.0)
		if app.battle != null:
			frozen = frozen and is_zero_approx(app.battle.elapsed)
			input_blocked = input_blocked and is_zero_approx(float(app.battle.cooldowns.damage)) and not app._attack_held
		if app.movement != null:
			input_blocked = input_blocked and app.movement.position.is_equal_approx(position)
		if InputMap.has_action("move_right"):
			Input.action_release("move_right")
		loading_frames += 1
		await process_frame
	_check(app.is_prepared() and completed[0], "Preparation completes and emits its completion signal")
	_check(loading_frames > 1 and frozen, "Combat clock stays at zero across loading frames")
	_check(input_blocked, "Loading rejects attacks, skills and movement")
	var monotonic: bool = not progress_values.is_empty()
	var previous: float = 0.0
	for value: float in progress_values:
		monotonic = monotonic and value >= previous and value >= 0.0 and value <= 1.0
		previous = value
	_check(monotonic and is_equal_approx(previous, 1.0) and not messages.is_empty(), "Loading reports monotonic progress through completion")
	_check(not app.startup_timings.is_empty(), "Startup exposes stage timing diagnostics")
	if app.is_prepared():
		var vfx: CombatVfx = app.battle_view.vfx
		_check(vfx.is_prepared() and vfx._effect_pools.hit.size() == CombatVfx.WARM_HITS and vfx._effect_pools.plague.size() == CombatVfx.WARM_PLAGUE_PULSES, "Prepared gameplay owns complete hit and plague pools")
		app.set_physics_process(false)
		app.set_window_active(true)
		var elapsed: float = app.battle.elapsed
		app._physics_process(1.0 / 60.0)
		_check(app.battle.elapsed > elapsed, "Combat advances once preparation has completed")
		app._cast_skill("damage", Vector2.RIGHT)
		_check(float(app.battle.cooldowns.damage) > 0.0, "First damage skill works after preparation")
	app.queue_free()
	await process_frame
	_check(not paused, "Leaving a prepared scene releases pause state")

func _cancel_scene() -> void:
	var app: TrainingApp = _new_staged()
	root.add_child(app)
	var frames: int = 0
	while is_instance_valid(app) and not app.is_prepared() and frames < 90:
		if app.battle_view != null and app.battle_view.vfx != null and not app.battle_view.vfx.is_prepared():
			break
		frames += 1
		await process_frame
	_check(not app.is_prepared(), "Cancellation fixture reaches an unfinished loading phase")
	app.queue_free()
	await process_frame
	await process_frame
	_check(not is_instance_valid(app) and not paused, "Freeing a loading scene cancels preparation without leaving global pause")

func _shell_transition() -> void:
	var shell: GameShell = GameShell.new()
	root.add_child(shell)
	_check(shell.screen is HomeLobby, "Game shell starts on its lobby")
	shell.enter_training()
	shell.enter_training()
	var first_training_id: int = 0
	var frames: int = 0
	while frames < 360:
		if shell.screen is TrainingApp:
			var training: TrainingApp = shell.screen as TrainingApp
			if first_training_id == 0:
				first_training_id = training.get_instance_id()
			if training.is_prepared() and not shell._switching:
				break
		# Rapid repeated entry requests must not enqueue replacement scenes while
		# the first request is loading, including before its deferred call starts.
		shell.enter_training()
		frames += 1
		await process_frame
	var prepared: bool = shell.screen is TrainingApp and (shell.screen as TrainingApp).is_prepared()
	_check(prepared and not shell._switching, "Shell completes its staged battle transition")
	_check(prepared and shell.screen.get_instance_id() == first_training_id, "Repeated entry while loading keeps the original training instance")
	_check(shell.get_child_count() == 1, "Finished transition retains one screen and removes loading UI")
	shell.return_home()
	shell.return_home()
	frames = 0
	while (not shell.screen is HomeLobby or shell._switching) and frames < 120:
		frames += 1
		await process_frame
	_check(shell.screen is HomeLobby and shell.get_child_count() == 1 and not paused, "Returning home restores one screen without a loading pause")
	shell.queue_free()
	await process_frame
