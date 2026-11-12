class_name TrainingApp
extends Node

const MouseSkillAim = preload("res://scripts/app/mouse_skill_aim.gd")

signal home_requested
signal loading_progress(fraction: float, message: String)
signal preparation_finished

@export var prototype_settings: PrototypeSettings
@export var lane_definition: LaneDefinition

@onready var world: Node3D = $World
@onready var map_view: LaneMap = $World/LaneMap
@onready var hero: HeroView = $World/Hero
@onready var ground_ray: RayCast3D = $World/GroundRay
@onready var camera_rig: Node3D = $World/CameraRig
@onready var camera: Camera3D = $World/CameraRig/Camera3D
@onready var hud: TrainingHud = $HudLayer/TrainingHud
@onready var _audio: Node = get_node("/root/AudioManager")

var battle: PveBattle
var battle_view: BattleView
var floor_number: int = 1
var profession_id: String = "warrior"
var selected_loadout: Dictionary = BattleCatalog.warrior_loadout()
var progress: ClimbProgress
var _aim_slot: String = ""
var _aim_direction: Vector2 = Vector2.ZERO
var _aim_with_mouse: bool = false
var _attack_held: bool = false
var _result_shown: bool = false
var _draft_shown: bool = false
var _motion_locked: bool = false
var screen_shake: CombatScreenShake = CombatScreenShake.new()

var runtime_settings: PrototypeSettings
var movement: PrototypeMovement
var _focused: bool = true
var _web_portrait: bool = false
var _hud_accumulator: float = 0.0
var visual_style: String = BuildConfig.DEFAULT_VISUAL_STYLE
var _style_button: Button
var material_test_enabled: bool = true
var _material_button: Button
var skill_preview: SkillPreviewSession = SkillPreviewSession.new()
var skill_preview_panel: SkillPreviewPanel
var _preview_button: Button
var staged_loading: bool = false
var _prepared: bool = false
var startup_timings: Dictionary = {}
var _presentation_dirty: bool = false
var _structure_nodes: Array[Node] = []


func _ready() -> void:
	var started: int = Time.get_ticks_usec()
	BuildConfig.debug_log("BuffSolo build: " + BuildConfig.MODE)
	_register_input_actions()
	runtime_settings = prototype_settings.duplicate(true) as PrototypeSettings
	if not ProfessionCatalog.is_available(profession_id):
		profession_id = "warrior"
	runtime_settings.move_speed = float(ProfessionCatalog.definition(profession_id).base.move_speed)
	lane_definition = lane_definition.duplicate(true) as LaneDefinition
	lane_definition.pve = true
	lane_definition.friendly_tower_positions.clear()
	movement = PrototypeMovement.new(runtime_settings, lane_definition)
	selected_loadout = BattleCatalog.sanitize_loadout(selected_loadout)
	battle = PveBattle.new(floor_number, profession_id, selected_loadout)
	battle.walk_bounds = lane_definition.walk_bounds
	if progress == null:
		progress = ClimbProgress.new()
	battle_view = BattleView.new()
	battle_view.visual_style = visual_style
	battle_view.defer_vfx_warmup = staged_loading
	world.add_child(battle_view)
	# Hero children become ready before this node. Rebuild only when needed,
	# and apply both choices together instead of building two extra models.
	if hero.style_id != visual_style or hero.profession_id != profession_id:
		hero.profession_id = profession_id
		hero.set_style(visual_style)
	startup_timings["data_and_views_ms"] = float(Time.get_ticks_usec() - started) / 1000.0
	if staged_loading:
		loading_progress.emit(0.25, "准备战场…")
		get_tree().paused = true
		await get_tree().process_frame
	var hud_started: int = Time.get_ticks_usec()
	hud.setup(runtime_settings)
	hud.parameter_changed.connect(_on_parameter_changed)
	hud.reset_requested.connect(reset_training)
	hud.modal_changed.connect(_on_modal_changed)
	hud.home_requested.connect(func() -> void:
		_close_skill_preview()
		home_requested.emit()
	)
	hud.attack_changed.connect(_on_attack_changed)
	hud.skill_requested.connect(_cast_skill)
	hud.skill_aimed.connect(_aim_skill)
	hud.card_selected.connect(_choose_card)
	hud.retry_requested.connect(reset_training)
	hud.next_floor_requested.connect(_next_floor)
	_build_style_switch()
	_build_skill_preview()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = runtime_settings.camera_fov_degrees
	startup_timings["hud_setup_ms"] = float(Time.get_ticks_usec() - hud_started) / 1000.0
	if staged_loading:
		loading_progress.emit(0.45, "布置秘境…")
		await get_tree().process_frame
	var scene_started: int = Time.get_ticks_usec()
	reset_training()
	_update_camera_pose()
	startup_timings["map_and_first_units_ms"] = float(Time.get_ticks_usec() - scene_started) / 1000.0
	if OS.has_feature("web"):
		get_viewport().size_changed.connect(_on_web_viewport_changed)
		_on_web_viewport_changed()
	if staged_loading:
		# No simulation or input until all pools exist; the opaque loading screen
		# stays above the actual scene while its first render work is submitted.
		while not battle_view.vfx.is_prepared():
			battle_view.vfx.prepare_step()
			loading_progress.emit(0.55 + 0.35 * battle_view.vfx.preparation_progress(), "准备招式…")
			await get_tree().process_frame
		if bool(ProjectSettings.get_setting("application/config/wechat_minigame", false)) and DisplayServer.get_name() != "headless":
			loading_progress.emit(0.92, "准备招式画面…")
			var render_started: int = Time.get_ticks_usec()
			var warmed: int = await battle_view.vfx.warmup_render(Vector3(movement.position.x, CombatVfx.GROUND, movement.position.y))
			startup_timings["fx_render_warmup_ms"] = float(Time.get_ticks_usec() - render_started) / 1000.0
			startup_timings["fx_render_warmup_groups"] = warmed
			loading_progress.emit(0.94, "准备战斗画面…")
			var feedback_started: int = Time.get_ticks_usec()
			var feedback: Dictionary = await battle_view.warmup_feedback(Vector3(movement.position.x, CombatVfx.GROUND, movement.position.y))
			startup_timings["feedback_render_warmup_ms"] = float(Time.get_ticks_usec() - feedback_started) / 1000.0
			startup_timings["feedback_render_warmup_counts"] = feedback
		loading_progress.emit(0.95, "即将出发…")
		await get_tree().process_frame
		await get_tree().process_frame
	_prepared = true
	startup_timings["total_wall_ms"] = float(Time.get_ticks_usec() - started) / 1000.0
	_sync_pause()
	loading_progress.emit(1.0, "准备完成")
	preparation_finished.emit()


func is_prepared() -> bool:
	return _prepared


func _build_style_switch() -> void:
	if BuildConfig.VISUAL_STYLES.size() < 2:
		return
	_style_button = Button.new()
	_style_button.name = "VisualStyleSwitch"
	_style_button.position = Vector2(24, 340)
	_style_button.custom_minimum_size = Vector2(244, 40)
	_style_button.focus_mode = Control.FOCUS_NONE
	_style_button.text = "当前：暗黑  /  切换清新"
	_style_button.pressed.connect(func() -> void:
		set_visual_style("fresh_adventure" if visual_style == "dark_epic" else "dark_epic")
	)
	hud.add_child(_style_button)
	_material_button = Button.new()
	_material_button.name = "MaterialTestSwitch"
	_material_button.position = Vector2(24, 386)
	_material_button.custom_minimum_size = Vector2(244, 40)
	_material_button.focus_mode = Control.FOCUS_NONE
	_material_button.text = "材质：测试  /  切换原版"
	_material_button.pressed.connect(func() -> void: set_material_test(not material_test_enabled))
	hud.add_child(_material_button)
	_style_button.hide()
	_material_button.hide()


func set_material_test(enabled: bool) -> void:
	if material_test_enabled == enabled:
		return
	_clear_input()
	material_test_enabled = enabled
	map_view.build(lane_definition, visual_style, material_test_enabled)
	_structure_nodes = map_view.find_children("*", "FactionStructure", true, false)
	if is_instance_valid(_material_button):
		_material_button.text = "材质：测试  /  切换原版" if enabled else "材质：原版  /  切换测试"
	_update_visual_surface()
	_sync_structure_life(battle.snapshot(), false)


func set_visual_style(value: String) -> void:
	if value not in BuildConfig.VISUAL_STYLES or value == visual_style:
		return
	_clear_input()
	visual_style = value
	battle_view.set_visual_style(value)
	map_view.build(lane_definition, visual_style, material_test_enabled)
	_structure_nodes = map_view.find_children("*", "FactionStructure", true, false)
	hero.set_style(visual_style)
	_update_visual_surface()
	_sync_structure_life(battle.snapshot(), false)
	if is_instance_valid(_style_button):
		_style_button.text = "当前：暗黑  /  切换清新" if value == "dark_epic" else "当前：清新  /  切换暗黑"
	if is_instance_valid(_material_button):
		_material_button.visible = false


func _physics_process(delta: float) -> void:
	if not _prepared or movement == null or get_tree().paused:
		return
	if skill_preview.active:
		skill_preview.advance(delta)
	var axis: Vector2 = hud.joystick.axis
	if axis.length_squared() < 0.0001:
		axis = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var movement_requested: bool = axis.length_squared() > 0.0001
	if battle.hero_hp <= 0.0 or not battle.result.is_empty() or _motion_locked:
		axis = Vector2.ZERO
	var base_speed: float = runtime_settings.move_speed
	runtime_settings.move_speed = base_speed * battle.hero_move_speed_multiplier()
	if _motion_locked:
		movement.stop()
	else:
		movement.step(_screen_movement_direction(axis), delta)
	runtime_settings.move_speed = base_speed
	battle.step(delta, movement.position, movement.facing, movement_requested, _attack_held)
	var motion: Dictionary = battle.take_motion_request()
	if not motion.is_empty():
		movement.position = motion.position
		movement.stop()
	hero.movement_speed = movement.velocity.length()
	hero.facing_direction = battle.hero_facing
	movement.facing = battle.hero_facing
	# Simulation remains fixed-step. Catch-up ticks must not each rebuild the
	# snapshot, HUD and scene when only the final state can be displayed.
	_motion_locked = battle._motion_locked()
	_sync_walk_blockers()
	_presentation_dirty = true
	# Result/draft modals must stop simulation immediately, before another tick.
	if not battle.result.is_empty() or not battle.draft_options.is_empty():
		flush_battle_presentation()


func flush_battle_presentation() -> void:
	if not _presentation_dirty:
		return
	_update_battle()
	_present_events()


func _present_events() -> void:
	if _presentation_dirty:
		_update_battle()
	for event: Dictionary in battle.consume_events():
		battle_view.handle_event(event)
		_audio.handle_battle_event(event, battle.hero_position)
		if not get_tree().paused and _focused and _aim_slot.is_empty() and battle.hero_hp > 0.0:
			screen_shake.handle_event(event)
		var kind: String = event.kind
		if (kind in ["hit", "death"] and int(event.get("target_id", -1)) == 0) or (kind not in ["hit", "death"] and int(event.get("source_id", -1)) == 0):
			hero.play_combat(event)


func _update_battle() -> void:
	_presentation_dirty = false
	_update_aim()
	var state: Dictionary = battle.snapshot()
	hero.set_alive(float(state.hero_hp) > 0.0)
	_motion_locked = bool(state.get("motion_locked", false))
	hero.sync_mobility(state)
	hud.update_battle(state)
	if skill_preview.active:
		hud._mission_label.text = "技能特效预览"
		hud._timer_label.text = "点击技能即释放 · 当前对局已暂停"
	hud.update_boss_locator(camera, movement.position)
	if hero.dead:
		hud.hero_health_bar.hide()
	battle_view.sync(state)
	_sync_walk_blockers()
	_sync_structure_life(state)
	if not battle.result.is_empty() and not _result_shown:
		_result_shown = true
		var won: bool = battle.result == "victory"
		var reason: String = {"victory": "Boss 已击败", "timeout": "挑战时间耗尽", "core_destroyed": "我方核心被摧毁"}.get(battle.result, battle.result)
		if won and not progress.complete(floor_number, battle.elapsed):
			reason += "（纪录暂未保存）"
		hud.show_result(won, floor_number, reason)
		_audio.play_result(won)
	elif not battle.draft_options.is_empty() and not _draft_shown:
		_draft_shown = true
		hud.show_card_choices(battle.draft_options)


func _sync_walk_blockers() -> void:
	# Movement consumes these on the next physics tick, independently of visuals.
	var living_towers: Array[Vector2] = []
	for unit: Dictionary in battle.units:
		if unit.kind == "tower" and float(unit.hp) > 0.0:
			living_towers.append(unit.position)
	lane_definition.tower_positions = living_towers


func _sync_structure_life(state: Dictionary, animate: bool = true) -> void:
	battle_view.structures.clear()
	for structure: FactionStructure in _structure_nodes:
		for unit: Dictionary in state.units:
			if str(unit.kind) not in ["tower", "core"]:
				continue
			if (str(unit.kind) == "core") == structure.core and Vector2(structure.position.x, structure.position.z).is_equal_approx(unit.position):
				battle_view.structures[int(unit.id)] = structure
				structure.set_alive(float(unit.hp) > 0.0, animate)
				break

func _aim_skill(slot: String, direction: Vector2, active: bool) -> void:
	_aim_slot = slot if active else ""
	_aim_direction = direction
	_aim_with_mouse = active and hud.skill_input_uses_mouse
	if battle != null:
		battle.auto_attack_suspended = not _aim_slot.is_empty()
	if active:
		_clear_screen_shake()
	_update_aim()


func _update_aim() -> void:
	if battle_view == null or battle == null:
		return
	if _aim_slot.is_empty():
		battle_view.aim_skill({}, false)
		return
	var direction: Vector2 = _screen_skill_direction(_aim_slot, _aim_direction, _aim_with_mouse)
	battle_view.aim_skill(battle.preview_skill(_aim_slot, direction), true)


func _screen_skill_direction(slot: String, screen_direction: Vector2, mouse_aim: bool = false) -> Vector2:
	if mouse_aim:
		var saved_offset: Vector2 = Vector2(camera.h_offset, camera.v_offset)
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		var foot: Vector3 = Vector3(movement.position.x, 0.0, movement.position.y)
		var aimed: Vector2 = MouseSkillAim.direction(camera, foot, get_viewport().get_mouse_position(), battle.effective_skill(slot))
		camera.h_offset = saved_offset.x
		camera.v_offset = saved_offset.y
		return aimed
	if screen_direction.is_zero_approx():
		return Vector2.ZERO
	var direction: Vector2 = _screen_movement_direction(screen_direction).normalized()
	if str(battle.effective_skill(slot).get("shape", "")) == "ground":
		return direction * minf(1.0, screen_direction.length())
	return direction


func _on_attack_changed(held: bool) -> void:
	_attack_held = false
	if not _prepared or not held or battle == null or not _focused or get_tree().paused or hud.is_modal_open():
		return
	_attack_held = true
	# Accept a tap on its press edge, even when press and release share one physics frame.
	if battle.request_basic_attack():
		_update_battle()
		_present_events()


func _cast_skill(slot: String, screen_direction: Vector2) -> void:
	if not _prepared or battle == null or not _focused or get_tree().paused or hud.is_modal_open():
		return
	var direction: Vector2 = _screen_skill_direction(slot, screen_direction, hud.skill_input_uses_mouse)
	if battle.cast(slot, direction):
		var motion: Dictionary = battle.take_motion_request()
		if not motion.is_empty():
			movement.position = motion.position
			movement.stop()
			hero.position.x = movement.position.x
			hero.position.z = movement.position.y
			_update_visual_surface()
		_update_battle()
		_present_events()


func _choose_card(id: String) -> void:
	if battle.choose_card(id):
		_draft_shown = false
		hud.hide_battle_modal()
		_update_battle()


func _next_floor() -> void:
	if battle.result != "victory" or floor_number >= 10:
		return
	floor_number += 1
	reset_training()


func _process(delta: float) -> void:
	if not _prepared or movement == null:
		return
	flush_battle_presentation()
	# A result pauses gameplay immediately; finish only death visuals behind its overlay.
	if get_tree().paused and _result_shown and _focused and hud._battle_modal_kind == "result":
		hero.advance_death(delta)
		battle_view.advance_deaths(delta)
		for structure: FactionStructure in _structure_nodes:
			structure.advance_collapse(delta)
	if not get_tree().paused:
		var fraction: float = clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0)
		var point: Vector2 = movement.previous_position.lerp(movement.position, fraction)
		hero.position = Vector3(point.x, 0.0, point.y)
		_update_visual_surface()
		var target: Vector3 = _camera_target()
		camera_rig.position = camera_rig.position.lerp(target, 1.0 - exp(-runtime_settings.camera_follow * delta))
	_update_screen_shake(delta)
	hud.update_boss_locator(camera, movement.position)
	hud.hero_health_bar.follow_world_point(camera, hero.health_bar_anchor())
	if hero.dead:
		hud.hero_health_bar.hide()
	_hud_accumulator += delta
	if _hud_accumulator >= 0.1:
		_hud_accumulator = 0.0
		hud.update_state(battle.elapsed, movement.velocity.length())


func _input(event: InputEvent) -> void:
	if not _prepared or movement == null:
		return
	if BuildConfig.DEBUG_TOOLS_ENABLED and event is InputEventKey and (event.physical_keycode == KEY_F6 or event.keycode == KEY_F6) and event.pressed and not event.echo:
		_toggle_skill_preview()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		hud.toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("reset_training") and not hud.is_modal_open():
		reset_training()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_window_active(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_window_active(true)


func set_window_active(active: bool) -> void:
	if _focused == active:
		return
	_focused = active
	if movement != null and is_instance_valid(hud):
		_clear_input()
		_sync_pause()


func reset_training() -> void:
	if skill_preview.active:
		skill_preview.repeating = false
		skill_preview_panel.set_repeat_enabled(false)
		skill_preview.reset_trial()
		return
	_clear_input()
	_audio.begin_battle()
	_result_shown = false
	_draft_shown = false
	hud.reset_modals()
	lane_definition.tower_positions = [Vector2(10, 0), Vector2(20, 0)]
	map_view.build(lane_definition, visual_style, material_test_enabled)
	_structure_nodes = map_view.find_children("*", "FactionStructure", true, false)
	selected_loadout = BattleCatalog.sanitize_loadout(selected_loadout)
	battle.restart(floor_number, profession_id, selected_loadout)
	battle_view.clear()
	movement.reset()
	hero.visible = true
	hero.position = Vector3(movement.position.x, 0.0, movement.position.y)
	hero.reset_pose()
	_update_visual_surface()
	camera_rig.position = _camera_target()
	_update_battle()


func _build_skill_preview() -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	_preview_button = hud._button("技能预览  F6", Vector2(158, 40))
	_preview_button.name = "SkillPreviewToggle"
	hud.add_child(_preview_button)
	_preview_button.position = Vector2(24, 60)
	_preview_button.pressed.connect(_toggle_skill_preview)
	skill_preview_panel = SkillPreviewPanel.new()
	hud.add_child(skill_preview_panel)
	skill_preview_panel.position = Vector2(20, 158)
	skill_preview_panel.hide()
	skill_preview_panel.skill_selected.connect(func(id: String) -> void:
		skill_preview.play(id)
	)
	skill_preview_panel.cast_requested.connect(func() -> void: skill_preview.play())
	skill_preview_panel.reset_requested.connect(reset_training)
	skill_preview_panel.repeat_toggled.connect(func(enabled: bool) -> void:
		skill_preview.repeating = enabled
		if enabled:
			skill_preview.play()
	)
	skill_preview_panel.closed.connect(_close_skill_preview)


func _toggle_skill_preview() -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	if skill_preview.active:
		if not hud.is_modal_open():
			_close_skill_preview()
	elif not get_tree().paused and skill_preview.begin(self):
		skill_preview_panel.set_selected(skill_preview.selected_id)
		skill_preview_panel.set_repeat_enabled(false)
		skill_preview_panel.show()
		_preview_button.text = "返回对局  F6"
		hud.get_node("BattleHints").hide()


func _close_skill_preview() -> void:
	if not skill_preview.active:
		return
	skill_preview.finish()
	skill_preview_panel.hide()
	_preview_button.text = "技能预览  F6"
	hud.get_node("BattleHints").show()


func _camera_target() -> Vector3:
	return Vector3(clampf(movement.position.x + 2.1, lane_definition.walk_bounds.position.x + 9.0, lane_definition.walk_bounds.end.x - 9.0), 0.0, movement.position.y * 0.55)


func _update_visual_surface() -> void:
	# 中心射线确定角色脚底；圆圈边缘取最高命中面，跨台阶时不会钻进高处表面。
	var point: Vector3 = hero.position
	var feet_height: float = _surface_at(point.x, point.z, point.y)
	var ring_height: float = feet_height
	for offset: Vector2 in [Vector2(0.71, 0), Vector2(-0.71, 0), Vector2(0, 0.71), Vector2(0, -0.71)]:
		ring_height = maxf(ring_height, _surface_at(point.x + offset.x, point.z + offset.y, feet_height))
	hero.position.y = feet_height
	hero.set_ring_surface_height(ring_height)


func _surface_at(x: float, z: float, fallback: float) -> float:
	ground_ray.position = Vector3(x, 3.0, z)
	ground_ray.force_raycast_update()
	return ground_ray.get_collision_point().y if ground_ray.is_colliding() else fallback


func _update_camera_pose() -> void:
	# 旋转观察方位，让世界 +X 的中路在屏幕上从左下通向右上。
	var angle: float = deg_to_rad(runtime_settings.camera_azimuth_degrees)
	var elevation: float = deg_to_rad(runtime_settings.camera_elevation_degrees)
	# camera_size 表示焦点深度处的纵向可见高度；改变远近不改变透视强度。
	var distance: float = runtime_settings.camera_size / (2.0 * tan(deg_to_rad(camera.fov) * 0.5))
	var horizontal_distance: float = distance * cos(elevation)
	camera.position = Vector3(-sin(angle) * horizontal_distance, sin(elevation) * distance, cos(angle) * horizontal_distance)
	camera.look_at(camera_rig.global_position, Vector3.UP)


func _update_screen_shake(delta: float) -> void:
	if get_tree().paused or not _aim_slot.is_empty() or hero.dead:
		_clear_screen_shake()
		return
	var pixels: Vector2 = screen_shake.advance(delta)
	var world_per_pixel: float = runtime_settings.camera_size / maxf(1.0, get_viewport().get_visible_rect().size.y)
	camera.h_offset = pixels.x * world_per_pixel
	camera.v_offset = pixels.y * world_per_pixel


func _clear_screen_shake() -> void:
	screen_shake.clear()
	if is_instance_valid(camera):
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _screen_movement_direction(axis: Vector2) -> Vector2:
	# Input rays use the stable camera. Only the rendered scene receives the impulse.
	var saved_offset: Vector2 = Vector2(camera.h_offset, camera.v_offset)
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	var direction: Vector2 = _unshaken_movement_direction(axis)
	camera.h_offset = saved_offset.x
	camera.v_offset = saved_offset.y
	return direction


func _unshaken_movement_direction(axis: Vector2) -> Vector2:
	if axis.length_squared() < 0.0001:
		return Vector2.ZERO
	# 从角色脚下屏幕点向摇杆方向发射地面射线，透视与偏离画面中心时仍跟手。
	var foot: Vector3 = Vector3(movement.position.x, 0.0, movement.position.y)
	var screen_target: Vector2 = camera.unproject_position(foot) + axis.normalized()
	var ray_origin: Vector3 = camera.project_ray_origin(screen_target)
	var ray_direction: Vector3 = camera.project_ray_normal(screen_target)
	if ray_direction.y >= -0.0001:
		return Vector2.ZERO
	var point: Vector3 = ray_origin - ray_direction * (ray_origin.y / ray_direction.y)
	return Vector2(point.x - foot.x, point.z - foot.z).normalized() * axis.limit_length().length()


func _on_parameter_changed(key: StringName, value: float) -> void:
	if not BuildConfig.DEBUG_TOOLS_ENABLED:
		return
	match key:
		&"move_speed": runtime_settings.move_speed = clampf(value, 2.0, 8.0)
		&"camera_size":
			runtime_settings.camera_size = clampf(value, 10.0, 26.0)
			_update_camera_pose()
		&"camera_azimuth_degrees":
			runtime_settings.camera_azimuth_degrees = clampf(value, 0.0, 70.0)
			_update_camera_pose()
		&"camera_elevation_degrees":
			runtime_settings.camera_elevation_degrees = clampf(value, 25.0, 60.0)
			_update_camera_pose()
		&"joystick_radius": runtime_settings.joystick_radius = clampf(value, 56.0, 100.0)
		&"joystick_deadzone": runtime_settings.joystick_deadzone = clampf(value, 0.0, 0.35)
	hud.joystick.configure(runtime_settings)


func _on_modal_changed(_open: bool) -> void:
	_clear_input()
	if skill_preview.active and is_instance_valid(skill_preview_panel):
		skill_preview_panel.visible = not _open
	_sync_pause()


func _sync_pause() -> void:
	var paused: bool = not _prepared or not _focused or _web_portrait or hud.is_modal_open()
	hud.set_combat_input_enabled(not paused)
	_audio.set_focused(_focused)
	_audio.set_battle_paused(_web_portrait or hud.is_modal_open())
	get_tree().paused = paused


func _on_web_viewport_changed() -> void:
	var size: Vector2 = get_viewport().get_visible_rect().size
	_set_web_portrait(size.y > size.x)


func _set_web_portrait(portrait: bool) -> void:
	if _web_portrait == portrait:
		return
	_web_portrait = portrait
	_clear_input()
	_sync_pause()


func _clear_input() -> void:
	_clear_screen_shake()
	_attack_held = false
	if is_instance_valid(hud):
		hud.clear_combat_input()
	if is_instance_valid(hud) and is_instance_valid(hud.joystick):
		hud.joystick.cancel()
	_aim_slot = ""
	_aim_direction = Vector2.ZERO
	_aim_with_mouse = false
	if battle != null:
		battle.auto_attack_suspended = false
	if movement != null:
		movement.stop()
		if is_instance_valid(hero):
			hero.movement_speed = 0.0
			hero.position = Vector3(movement.position.x, 0.0, movement.position.y)
			_update_visual_surface()
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)


func _register_input_actions() -> void:
	var keys: Dictionary = {
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"pause": [KEY_ESCAPE],
		"reset_training": [KEY_R],
	}
	for action: String in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: int in keys[action]:
			var event: InputEventKey = InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)


func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false
	var audio: Node = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.leave_battle()
