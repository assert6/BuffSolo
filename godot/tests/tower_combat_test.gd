extends SceneTree
## Reproduce a real held basic attack against the outer tower in both art styles.

var failures: int = 0
var checks: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(ok: bool, message: String) -> void:
	checks += 1
	if ok:
		print("PASS ", message)
	else:
		failures += 1
		push_error(message)


func _run() -> void:
	var styles: Array[String] = ["fresh_adventure"]
	if "--fresh-only" not in OS.get_cmdline_user_args():
		styles.append("dark_epic")
	for style: String in styles:
		await _test_style(style)
	print("Tower combat: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_style(style: String) -> void:
	var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
	app.visual_style = style
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process(false)
	app.set_window_active(true)
	app.battle.auto_attack_enabled = false
	app.hero.set_process(false)
	app.battle_view.set_process(false)
	app.battle_view.vfx.set_process(false)
	for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
		structure.set_process(false)
	var tower: FactionStructure = _outer_structure(app)
	_check(tower != null, style + ": outer tower is present in the actual map")
	if tower == null:
		app.queue_free()
		await process_frame
		return
	var target: Dictionary = {}
	for unit: Dictionary in app.battle.units:
		unit.cooldown = 100.0
		if unit.kind == "tower" and int(unit.get("tier", -1)) == 0:
			target = unit
	_check(not target.is_empty(), style + ": outer tower has a real battle entity")
	if target.is_empty():
		app.queue_free()
		await process_frame
		return
	app.movement.position = Vector2(8, 0)
	app.movement.previous_position = app.movement.position
	app.movement.stop()
	app.movement.facing = Vector2.RIGHT
	app.battle.hero_position = app.movement.position
	app.battle.hero_facing = Vector2.RIGHT
	app.hero.position = Vector3(8, 0, 0)
	app.hero.facing_direction = Vector2.RIGHT
	app._update_battle()
	app.hero._process(0.0)
	var rig: Node3D = app.hero._kaykit if style == "fresh_adventure" else app.hero._crimson
	var skeleton: Skeleton3D = rig.skeleton
	var weapon: int = skeleton.find_bone("handslot.r" if style == "fresh_adventure" else "bone")
	var before_weapon: Transform3D = skeleton.get_bone_global_pose(weapon)
	var before_transform: Transform3D = tower.transform
	var before_blockers: Array[Vector3] = app.lane_definition.blocker_circles()
	var before_overlays: Dictionary = _overlays(tower)
	var hp: float = float(target.hp)
	app._attack_held = true
	app._physics_process(1.0 / 60.0)
	_check(app.battle._basic_target == int(target.id), style + ": held attack chooses the outer tower")
	_check(app.hero._combat_visual == "sword" and app.hero._combat_stage == "windup", style + ": actual tower attack enters sword windup")
	app.hero._process(0.18)
	var windup_weapon: Transform3D = skeleton.get_bone_global_pose(weapon)
	_check(not windup_weapon.is_equal_approx(before_weapon), style + ": tower attack moves the real sword bone during windup")
	app._physics_process(0.31)
	app._attack_held = false
	_check(float(target.hp) < hp, style + ": real basic attack damages the outer tower")
	_check(app.hero._combat_visual == "sword" and app.hero._combat_stage == "active", style + ": tower impact enters the active sword animation")
	app.hero._process(0.10)
	_check(not skeleton.get_bone_global_pose(weapon).is_equal_approx(windup_weapon), style + ": real sword sweeps from windup into tower strike")
	_check(app.battle_view.vfx.active_count() > 0 and not app.battle_view.vfx.find_children("*", "MeshInstance3D", true, false).is_empty(), style + ": tower strike creates rendered slash and impact meshes")
	_check(tower.transform.is_equal_approx(before_transform) and app.lane_definition.blocker_circles() == before_blockers, style + ": attack presentation never moves the tower or changes blockers")
	print("Tower reproduction ", style, ": hp ", hp, " -> ", target.hp, ", hero_stage=", app.hero._combat_stage, ", vfx=", app.battle_view.vfx.active_count())
	_check(tower.has_method("play_hit") and tower.has_method("clear_hit"), style + ": structure exposes hit and cleanup hooks")
	if tower.has_method("play_hit") and tower.has_method("clear_hit"):
		_check(_overlays(tower) != before_overlays, style + ": actual routed hit lights the structure itself")
		var flash: Dictionary = _overlay_snapshot(tower)
		app.hud.toggle_pause()
		tower._process(0.20)
		_check(_overlay_snapshot(tower) == flash, style + ": pause freezes the structure hit flash")
		app.hud.toggle_pause()
		tower._process(1.0)
		_check(_overlays(tower) == before_overlays, style + ": hit flash expires and restores the original materials")
		tower.call("play_hit")
		tower.call("clear_hit")
		_check(_overlays(tower) == before_overlays, style + ": explicit cleanup restores all material overlays")
		_check(tower.transform.is_equal_approx(before_transform) and app.lane_definition.blocker_circles() == before_blockers, style + ": flash and recovery leave structure transform and collision unchanged")
		tower.call("play_hit")
		app.reset_training()
		var replacement: FactionStructure = _outer_structure(app)
		_check(replacement != null and _overlay_snapshot(replacement).is_empty(), style + ": retry creates an unflashed tower")
		_check(app.hero._combat_visual.is_empty() and app.battle_view.vfx.active_count() == 0, style + ": retry clears sword action and strike effects")
		_test_rejected_and_duplicate_hits(app, style)
	app.queue_free()
	await process_frame
	_check(not paused, style + ": leaving the battle does not retain pause")


func _test_rejected_and_duplicate_hits(app: TrainingApp, style: String) -> void:
	app.reset_training()
	var outer: Dictionary = {}
	var inner: Dictionary = {}
	for unit: Dictionary in app.battle.units:
		unit.cooldown = 100.0
		if unit.kind == "tower":
			if int(unit.tier) == 0:
				outer = unit
			else:
				inner = unit
	var tower: FactionStructure = _outer_structure(app)
	for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
		structure.set_process(false)
	var inner_hp: float = float(inner.hp)
	app.battle._damage_unit(inner, 500.0, true, 0)
	var forbidden_hit: bool = false
	for event: Dictionary in app.battle.consume_events():
		if event.kind == "hit" and int(event.target_id) == int(inner.id):
			forbidden_hit = true
	_check(float(inner.hp) == inner_hp and not forbidden_hit, style + ": protected inner tower neither takes damage nor emits an impact")

	app.movement.position = Vector2(8, 0)
	app.movement.previous_position = app.movement.position
	app.movement.stop()
	app.battle.hero_position = app.movement.position
	var outer_hp: float = float(outer.hp)
	app._attack_held = true
	app._physics_process(1.0 / 60.0)
	app._attack_held = false
	app.battle.apply_hero_stun(0.1)
	app._physics_process(0.40)
	_check(float(outer.hp) == outer_hp and _overlay_snapshot(tower).is_empty() and app.battle_view.vfx.active_count() == 0 and app.hero._combat_visual.is_empty(), style + ": hard control during windup cancels tower damage, pose, flash and impact")
	app._physics_process(0.70)
	app.battle.step(1.0 / 60.0, app.movement.position, Vector2.RIGHT, false, true)
	app.battle.consume_events()
	app.battle.step(0.31, app.movement.position, Vector2.RIGHT, false, false)
	var hit: Dictionary = {}
	for event: Dictionary in app.battle.consume_events():
		if event.kind == "hit" and int(event.target_id) == int(outer.id):
			hit = event
	_check(not hit.is_empty(), style + ": later accepted strike supplies a real tower hit event")
	if not hit.is_empty():
		var impact: Vector2 = hit.get("impact_position", hit.position)
		_check(is_equal_approx(impact.distance_to(outer.position), float(outer.radius)) and impact.distance_to(app.battle.hero_position) < outer.position.distance_to(app.battle.hero_position), style + ": impact is on the attacker-facing tower surface, not inside its body")
		app.battle_view.handle_event(hit)
		tower._process(0.05)
		var fading: Dictionary = _overlay_snapshot(tower)
		var effects: int = app.battle_view.vfx.active_count()
		app.battle_view.handle_event(hit)
		_check(_overlay_snapshot(tower) == fading and app.battle_view.vfx.active_count() == effects, style + ": duplicate hit does not restart the flash or duplicate impact effects")
	app.battle._damage_unit(outer, 100000.0, true, 0)
	app._update_battle()
	app._present_events()
	_check(tower.destroyed and _overlay_snapshot(tower).is_empty(), style + ": lethal hit transitions to collapse without retaining a hit overlay")
	tower.call("play_hit")
	_check(_overlay_snapshot(tower).is_empty(), style + ": destroyed tower ignores late hit feedback")
	app.reset_training()
	_check(not _outer_structure(app).destroyed and _overlay_snapshot(_outer_structure(app)).is_empty(), style + ": retry restores a clean living tower after destruction")


func _outer_structure(app: TrainingApp) -> FactionStructure:
	for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
		if not structure.friendly and not structure.core and is_equal_approx(structure.position.x, 10.0):
			return structure
	return null


func _overlays(structure: FactionStructure) -> Dictionary:
	var overlays: Dictionary = {}
	for mesh: MeshInstance3D in structure.find_children("*", "MeshInstance3D", true, false):
		overlays[mesh.get_instance_id()] = mesh.material_overlay
	return overlays


func _overlay_snapshot(structure: FactionStructure) -> Dictionary:
	var snapshot: Dictionary = {}
	for mesh: MeshInstance3D in structure.find_children("*", "MeshInstance3D", true, false):
		if mesh.material_overlay == null:
			continue
		var overlay: Material = mesh.material_overlay
		snapshot[mesh.get_instance_id()] = [overlay.get_instance_id(), overlay.albedo_color if overlay is StandardMaterial3D else Color.WHITE]
	return snapshot
