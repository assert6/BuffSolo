extends SceneTree
## Runs against the exported pack, never ships inside the game.

class MemoryProgress extends "res://scripts/app/climb_progress.gd":
	func _init() -> void:
		highest = 1
		records.clear()

	func complete(floor_number: int, seconds: float) -> bool:
		highest = maxi(highest, mini(floor_number + 1, 10))
		records[str(floor_number)] = seconds
		return true


const PROFESSIONS: Dictionary = {
	"warrior": {"model": "Knight.glb", "attachments": ["SwordAttachment", "ShieldAttachment"]},
	"assassin": {"model": "Rogue.glb", "attachments": ["RightDaggerAttachment", "LeftDaggerAttachment"]},
	"mage": {"model": "Mage.glb", "attachments": ["StaffAttachment"]},
	"archer": {"model": "Ranger.glb", "attachments": ["BowAttachment"]},
}
const ENEMIES: Dictionary = {
	"melee": {"model": "Skeleton_Minion.glb", "weapon": "Skeleton_Blade.gltf", "attack": "1H_Melee_Attack_Chop"},
	"ranged": {"model": "Skeleton_Rogue.glb", "weapon": "Skeleton_Crossbow.gltf", "attack": "1H_Ranged_Shoot"},
	"boss": {"model": "Skeleton_Warrior.glb", "weapon": "Skeleton_Blade.gltf", "attack": "2H_Melee_Attack_Chop"},
}
const TRANSITION_TIMEOUT_MS: int = 10000
const ENEMY_ANIMATIONS: Array[String] = [
	"Idle_B", "Running_B", "Death_A",
	"1H_Ranged_Shoot", "2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop",
]

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var expected: String = OS.get_cmdline_user_args()[0]
	var debug: bool = expected == "debug"
	var config = load("res://scripts/app/build_config.gd")
	_check(config.MODE == expected, "pack mode matches requested mode")
	var verbose: bool = debug and not OS.get_cmdline_user_args().has("--quiet")
	_check(config.DEBUG_TOOLS_ENABLED == debug and config.VERBOSE_LOGGING == verbose, "debug tools and logging match requested mode")
	_check(config.VISUAL_STYLES == ["fresh_adventure"] and config.DEFAULT_VISUAL_STYLE == "fresh_adventure", "WeChat only enables fresh adventure")
	for path: String in ["assets/styles/dark_epic", "assets/characters/crimson_knight", "tests", "wechat_build"]:
		_check(not DirAccess.dir_exists_absolute("res://" + path), "unused directory excluded: " + path)
	if OS.get_cmdline_user_args().has("--wechat-optimized"):
		_check(not DirAccess.dir_exists_absolute("res://tools/import"), "WeChat import tools excluded")
		_check(bool(ProjectSettings.get_setting("application/config/wechat_minigame", false)), "WeChat pack carries its runtime platform marker")
		var quality = load("res://scripts/app/graphics_quality.gd")
		var shadows = load("res://scripts/app/shadow_quality.gd")
		_check(quality.resolved("auto") == "smooth", "WeChat automatic quality selects smooth even in native pack verification")
		# Never let local tester preferences mask an exported default, or write
		# those fixture choices back to the user's shared graphics.cfg.
		quality.set_choice("auto", false)
		shadows.set_choice("auto", false)
		var graphics := root.get_node_or_null("GraphicsManager")
		_check(graphics != null, "WeChat pack installs its graphics runtime")
		if graphics != null:
			graphics.refresh()
	for path: String in ["crimson_character.gd", "dark_lane.gd", "material_pack.gd"]:
		_check(not ResourceLoader.exists("res://scripts/presentation/" + path), "dark implementation excluded: " + path)
	_check(not FileAccess.file_exists("res://tests/test_runner.gd"), "test runner excluded")
	if not debug:
		for path: String in ["debug", "scripts/debug", "scenes/debug", "assets/debug"]:
			_check(not DirAccess.dir_exists_absolute("res://" + path), "debug resources excluded: " + path)
	var shell = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	shell.progress = MemoryProgress.new()
	root.add_child(shell)
	if not await _wait_for_screen(shell, false, "exported game starts at lobby"):
		await _finish(shell, expected)
		return
	_check(shell.screen.find_child("StartTrainingButton", true, false) != null, "lobby has working floor-climbing entry")
	if OS.get_cmdline_user_args().has("--wechat-optimized"):
		_verify_wechat_graphics(shell.screen, true)
	shell.screen.enter_training()
	if not await _wait_for_screen(shell, true, "exported lobby prepares battle"):
		await _finish(shell, expected)
		return
	var app = shell.screen
	var hud = app.hud
	if OS.get_cmdline_user_args().has("--wechat-optimized"):
		_verify_wechat_graphics(app, false)
	_check(shell.get_child_count() == 2 and shell.get_node_or_null("PvpClient") != null and _effects_prepared(app), "battle entrance keeps network client, removes loading UI and completes effect preparation")
	_check(app.visual_style == "fresh_adventure" and app.hero.style_id == "fresh_adventure", "battle starts with fresh map and hero")
	_check(app.map_view.find_child("FreshGrassGround", true, false) != null, "fresh terrain loaded")
	_check(app.map_view.find_child("KayKitFoliage", true, false) != null, "fresh foliage loaded")
	_check(app.hero.find_child("KayKitKnight", true, false) != null, "fresh character loaded")
	_check(hud.find_child("VisualStyleSwitch", true, false) == null, "single-style build has no style switch")
	app.set_visual_style("dark_epic")
	_check(app.visual_style == "fresh_adventure", "excluded style cannot be selected")
	_check(hud.find_child("HealthPreviewSlider", true, false) == null, "battle has no health preview slider in either mode")
	_check(hud.find_child("MaxHealthPreviewSlider", true, false) == null, "battle has no max-health preview slider in either mode")
	_check((hud.find_child("DebugSettingsButton", true, false) != null) == debug, "settings button matches mode")
	_check(is_instance_valid(hud._settings_panel) == debug, "settings panel is not constructed in release")
	_check(is_instance_valid(hud._speed_label) == debug, "speed readout matches mode")
	app.battle.hero_hp = 500.0
	app._update_battle()
	hud.set_preview_health(400.0)
	hud.set_preview_max_health(2000.0)
	_check(app.battle.hero_hp == 500.0 and hud.hero_health_bar.current_health == 500.0, "legacy health preview cannot alter battle health")
	_check(hud.hero_health_bar.max_health == app.battle.max_hp, "battle state owns maximum health in both modes")
	var initial_move_speed: float = app.runtime_settings.move_speed
	var initial_camera_size: float = app.runtime_settings.camera_size
	hud.parameter_changed.emit(&"move_speed", 7.0)
	hud.parameter_changed.emit(&"camera_size", 20.0)
	_check(app.runtime_settings.move_speed == (7.0 if debug else initial_move_speed), "movement tuning entry guarded")
	_check(app.runtime_settings.camera_size == (20.0 if debug else initial_camera_size), "camera tuning entry guarded")
	hud.open_settings()
	_check(paused == debug, "settings entry guarded")
	hud.close_settings()
	hud.toggle_pause()
	_check(paused and not hud.joystick.enabled, "normal pause works in both modes")
	hud.toggle_pause()
	_check(not paused and hud.joystick.enabled, "normal resume works in both modes")
	app.reset_training()
	_check(hud.hero_health_bar.current_health == hud.hero_health_bar.max_health, "retry restores battle health")
	_check(app.movement.position == app.lane_definition.spawn, "retry restores spawn position")
	app.movement.step(Vector2.RIGHT, 1.0 / 60.0)
	_check(app.movement.velocity.length() > 0.0, "movement works in both modes")
	hud.toggle_pause()
	hud.home_requested.emit()
	if not await _wait_for_screen(shell, false, "exported battle returns to lobby"):
		await _finish(shell, expected)
		return
	_check(shell.screen.name == "HomeLobby" and not paused, "return to lobby clears pause in both modes")
	if not await _verify_professions(shell):
		await _finish(shell, expected)
		return
	await _verify_enemies()
	await _finish(shell, expected)


func _wait_for_screen(shell: Node, battle_ready: bool, description: String) -> bool:
	# Loading now spans frames, including a lobby animation and budgeted VFX
	# preparation. Wait for the actual lifecycle boundary, not a frame count.
	var deadline: int = Time.get_ticks_msec() + TRANSITION_TIMEOUT_MS
	while Time.get_ticks_msec() < deadline:
		if not is_instance_valid(shell):
			_check(false, description + ": game shell was freed during transition")
			return false
		var screen: Node = shell.get("screen")
		if is_instance_valid(screen) and not bool(shell.get("_switching")):
			if battle_ready:
				# Older packs initialize synchronously and do not expose is_prepared.
				if screen.get("battle") != null and (not screen.has_method("is_prepared") or bool(screen.call("is_prepared"))):
					return true
			elif screen.name == "HomeLobby":
				return true
		await process_frame
	if not is_instance_valid(shell):
		_check(false, description + ": game shell was freed during transition")
		return false
	var screen: Node = shell.get("screen")
	var current: String = str(screen.name) if is_instance_valid(screen) else "none"
	_check(false, "%s: timed out after %d ms (screen=%s, switching=%s)" % [description, TRANSITION_TIMEOUT_MS, current, shell.get("_switching")])
	return false


func _finish(shell: Node, expected: String) -> void:
	if is_instance_valid(shell):
		shell.queue_free()
	await process_frame
	paused = false
	# Stop persistent audio before exiting the headless fixture so the audio server
	# has time to release active stream playback resources.
	var audio := root.get_node_or_null("AudioManager")
	if audio != null:
		for child: Node in audio.get_children():
			if child is AudioStreamPlayer:
				child.stop()
				child.stream = null
		audio.queue_free()
		await create_timer(0.1).timeout
	print("Pack mode checks: %s, failures: %d" % [expected, failures])
	quit(1 if failures else 0)


func _effects_prepared(app: Node) -> bool:
	var effects: Node = app.battle_view.vfx
	return not effects.has_method("is_prepared") or bool(effects.call("is_prepared"))


func _verify_wechat_graphics(screen: Node, lobby: bool) -> void:
	_check(root.msaa_3d == Viewport.MSAA_DISABLED, "WeChat smooth preset disables root MSAA")
	_check(root.scaling_3d_scale > 0.0 and root.scaling_3d_scale <= 1.0, "WeChat root uses a valid 3D-only render scale")
	if lobby:
		var preview: SubViewport = screen.presentation.viewport
		_check(preview.is_in_group("quality_viewports") and preview.msaa_3d == Viewport.MSAA_DISABLED, "Exported lobby preview inherits smooth quality")
		_check(preview.size == Vector2i(600, 560) and preview.transparent_bg and preview.own_world_3d, "Exported preview retains its canvas size and transparent independent world")
		_check(preview.get_camera_3d() != null and screen.presentation.image.texture == preview.get_texture(), "Exported preview retains its camera and texture connection")
	else:
		var sun: DirectionalLight3D = screen.map_view.find_child("FreshSun", true, false) as DirectionalLight3D
		_check(sun != null and sun.is_in_group("quality_shadow_lights") and not sun.shadow_enabled, "Exported battle starts with smooth automatic shadows disabled")


func _verify_professions(shell: Node) -> bool:
	for id: String in PROFESSIONS:
		var home = shell.screen
		home.set_motion_enabled(false)
		home.open_info(&"class")
		home.modal.content.show_profession(id)
		home.close_modal()
		_check(home.selected_profession == id, id + ": exported lobby selects profession")
		home.enter_training()
		if not await _wait_for_screen(shell, true, id + ": exported lobby enters battle"):
			return false
		var app = shell.screen
		_check(shell.get_child_count() == 2 and shell.get_node_or_null("PvpClient") != null and _effects_prepared(app), id + ": exported battle is fully prepared")
		app.set_physics_process(false)
		app.set_process(false)
		var actor = app.hero._kaykit
		_check(app.profession_id == id and app.battle.profession_id == id, id + ": battle retains selected profession")
		_check(is_instance_valid(actor) and actor.character_id == id, id + ": combat actor loads")
		if is_instance_valid(actor):
			_check(is_instance_valid(actor.model) and actor.model.scene_file_path.ends_with(str(PROFESSIONS[id].model)), id + ": matching model is in the pack")
			_check(is_instance_valid(actor.skeleton) and actor.skeleton.get_bone_count() > 20, id + ": model retains its skeleton")
			for attachment_name: String in PROFESSIONS[id].attachments:
				var attachment: Node = actor.find_child(attachment_name, true, false)
				_check(attachment != null and attachment.get_child_count() > 0, id + ": equipped weapon loads: " + attachment_name)
			for clip: String in ["Idle_B", "Running_B", "Interact"]:
				_check(actor.animation_player.has_animation(clip), id + ": animation is in the pack: " + clip)
				if actor.animation_player.has_animation(clip):
					actor.play_clip(clip, 0.0)
					actor.advance(0.1)
		app.hud.home_requested.emit()
		if not await _wait_for_screen(shell, false, id + ": exported battle returns home"):
			return false
		_check(shell.screen.name == "HomeLobby" and shell.screen.selected_profession == id and not paused, id + ": returns to the lobby with selection intact")
	print("Pack character checks: 4 professions")
	return true


func _verify_enemies() -> void:
	var unit_script = load("res://scripts/presentation/kaykit_battle_unit.gd")
	for kind: String in ENEMIES:
		var unit = unit_script.new()
		unit.kind = kind
		unit.visual_style = "fresh_adventure"
		root.add_child(unit)
		_check(is_instance_valid(unit.character) and unit.character.scene_file_path.ends_with(str(ENEMIES[kind].model)), kind + ": matching skeleton enemy loads")
		var skeleton: Skeleton3D = unit.character.find_child("Skeleton3D", true, false) as Skeleton3D
		_check(skeleton != null and skeleton.get_bone_count() > 20, kind + ": enemy retains its skeleton")
		_verify_merged_enemy(unit.character, kind)
		var weapon_found: bool = false
		for attachment: BoneAttachment3D in unit.find_children("*", "BoneAttachment3D", true, false):
			for weapon: Node in attachment.get_children():
				weapon_found = weapon_found or weapon.scene_file_path.ends_with(str(ENEMIES[kind].weapon))
		_check(weapon_found, kind + ": enemy weapon loads")
		var player: AnimationPlayer = unit.animation_player
		_check(player != null, kind + ": enemy animation player loads")
		if player != null:
			player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			for clip: String in ENEMY_ANIMATIONS:
				_check(player.has_animation(clip), kind + ": enemy animation is in the pack: " + clip)
			# Web retains the full animation library; only WeChat trims it.
			if OS.get_cmdline_user_args().has("--wechat-optimized"):
				for clip: StringName in player.get_animation_list():
					_check(str(clip) == "RESET" or str(clip) in ENEMY_ANIMATIONS, kind + ": unused enemy animation excluded: " + str(clip))
			unit.set_moving(true)
			_check(player.current_animation == "Running_B", kind + ": movement uses the exported animation")
			unit.play_attack()
			_check(player.current_animation == str(ENEMIES[kind].attack), kind + ": attack uses the exported animation")
			unit.confirm_attack_impact()
			unit.play_death()
			player.advance(0.1)
			_check(player.current_animation == "Death_A", kind + ": death uses the exported animation")
		unit.queue_free()
		await process_frame
	print("Pack enemy checks: melee, ranged, boss")


func _verify_merged_enemy(character: Node, kind: String) -> void:
	var skinned: Array[MeshInstance3D] = []
	var merged: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in character.find_children("*", "MeshInstance3D", true, false):
		if mesh.skin != null:
			skinned.append(mesh)
		if mesh.has_meta("kaykit_merged_parts"):
			merged.append(mesh)
	if OS.get_cmdline_user_args().has("--expect-merged"):
		_check(not merged.is_empty(), kind + ": original mesh-merge importer ran before animation trimming")
	if merged.is_empty():
		return # Retain compatibility with packs built before mesh merging.
	_check(merged.size() == 1 and skinned.size() == 1 and merged[0] == skinned[0], kind + ": merged enemy has one skinned body")
	for mesh: MeshInstance3D in merged:
		_check(int(mesh.get_meta("kaykit_merged_parts")) > 1, kind + ": merged body retains its source part count")
		_check(mesh.mesh != null and mesh.mesh.get_surface_count() == 2, kind + ": merged body retains two material surfaces")


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)
