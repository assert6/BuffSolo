extends "res://tests/mobility_presentation_test.gd"
## Fresh-style integration: committed damage entities, true targets, aim and lifecycle.

const DAMAGE_IDS: Array[String] = ["fireball", "chain_lightning", "plague", "earth_slash"]

func _run() -> void:
	root.size = Vector2i(1280, 720)
	for profession: String in ["warrior", "assassin", "mage", "archer"]:
		var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate() as TrainingApp
		app.profession_id = profession
		app.visual_style = "fresh_adventure"
		root.add_child(app)
		await process_frame
		app.set_physics_process(false)
		app.set_process(false)
		app.set_window_active(true)
		app.hero.set_process(false)
		app.battle_view.set_process(false)
		app.battle_view.vfx.set_process(false)
		await _damage_fireball(app, profession)
		await _damage_chain(app, profession)
		await _damage_plague(app, profession)
		await _damage_earth(app, profession)
		if profession == "warrior":
			_damage_aim(app)
		app.queue_free()
		await process_frame
	_check(not paused, "Damage presentation leaves no modal pause")
	print("Damage presentation: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _damage_setup(app: TrainingApp, id: String) -> void:
	app.selected_loadout = BattleCatalog.sanitize_loadout({"damage": id})
	app.reset_training()
	app.battle.units = app.battle.units.filter(func(unit: Dictionary) -> bool: return unit.kind in ["tower", "core"])
	app.battle_view.clear()
	app.battle._basic_left = 100.0
	app.battle._wave_left = 100.0
	app.movement.position = Vector2(-6, -1)
	app.movement.previous_position = app.movement.position
	app.movement.facing = Vector2.RIGHT
	app.battle.hero_position = app.movement.position
	app.battle.hero_facing = Vector2.RIGHT
	app.hero.position = Vector3(-6, 0, -1)
	app._update_visual_surface()
	app.camera_rig.position = app._camera_target()
	app._update_battle()

func _damage_enemy(app: TrainingApp, offset: Vector2) -> Dictionary:
	var enemy: Dictionary = app.battle._spawn("melee", 1, app.battle.hero_position + offset, 10000.0, 0.0, 0.2, 100.0)
	enemy.cooldown = 100.0
	return enemy

func _damage_pose(app: TrainingApp, label: String, visual: String) -> void:
	app.hero._advance_combat(0.0)
	var character: KayKitCharacter = app.hero._kaykit
	var changed: int = 0
	for bone: int in range(character._combat_base.size()):
		if not character.skeleton.get_bone_pose(bone).is_equal_approx(character._combat_base[bone]):
			changed += 1
	_check(app.hero._combat_visual == visual and changed >= 3, label + ": accepted cast visibly changes the selected profession skeleton")

func _damage_fireball(app: TrainingApp, profession: String) -> void:
	_damage_setup(app, "fireball")
	var victim: Dictionary = _damage_enemy(app, Vector2(3.6, 0))
	app._update_battle()
	await _tap(app.hud._skill_buttons.damage)
	_advance(app, 0.16)
	_damage_pose(app, profession + " fireball", "spell_cast")
	_check(app.battle_view.vfx._damage_projectiles.size() == 1, profession + ": accepted fireball becomes one visible projectile")
	_advance(app, 0.15)
	var state: Dictionary = app.battle.snapshot().projectiles[0]
	var entity: Dictionary = app.battle_view.vfx._damage_projectiles[int(state.id)]
	_check(Vector2(entity.node.position.x, entity.node.position.z).distance_to(state.position) < 0.001, profession + ": rendered fireball follows actual travelled position")
	var phase: float = entity.phase
	var position: Vector3 = entity.node.position
	app.hud.toggle_pause()
	_advance(app, 0.6)
	_check(entity.node.position == position and entity.phase == phase, profession + ": pause freezes fireball travel and flicker")
	app.hud.toggle_pause()
	_advance(app, 0.16)
	_check(float(victim.hp) < 10000.0 and not app.battle_view.vfx._effects.filter(func(e: Dictionary) -> bool: return e.node.name == "FireballHit").is_empty(), profession + ": real piercing hit has a fire impact")
	app.battle.apply_hero_stun(0.1)
	app._present_events()
	_check(app.battle_view.vfx._damage_projectiles.size() == 1, profession + ": later control does not erase an already released projectile")
	_advance(app, 0.55)
	_check(app.battle_view.vfx._damage_projectiles.is_empty() and app.battle_view.vfx._damage_areas.is_empty(), profession + ": travel ends without any burning area")
	_damage_setup(app, "fireball")
	await _tap(app.hud._skill_buttons.damage)
	_advance(app, 0.2)
	app.battle._damage_hero(1000000.0)
	app._update_battle()
	app._present_events()
	_check(app.battle_view.vfx._damage_projectiles.is_empty(), profession + ": death removes committed player projectile geometry")
	app.reset_training()
	_check(app.battle_view.vfx.active_count() == 0, profession + ": retry removes projectile and impact remnants")

func _damage_chain(app: TrainingApp, profession: String) -> void:
	_damage_setup(app, "chain_lightning")
	for offset: Vector2 in [Vector2(2.4, 0), Vector2(4.2, 0.8), Vector2(5.4, -0.8), Vector2(6.5, 1.1)]:
		_damage_enemy(app, offset)
	app._update_battle()
	await _tap(app.hud._skill_buttons.damage)
	_advance(app, 0.16)
	_damage_pose(app, profession + " lightning", "spell_cast")
	var arcs: Array = app.battle_view.vfx._effects.filter(func(e: Dictionary) -> bool: return e.get("type", "") == "chain_arc")
	_check(arcs.size() == 4, profession + ": lightning renders exactly the actual four chain segments")
	var previous: Vector2 = app.battle.hero_position
	var seen: Dictionary = {}
	for arc: Dictionary in arcs:
		var target_id: int = int(arc.target_id)
		_check(not seen.has(target_id) and Vector2(arc.from).distance_to(previous) < 0.001, profession + ": chain visual connects the previous impact to a distinct actual target")
		seen[target_id] = true
		previous = arc.to
	var age: float = arcs[0].age
	app.hud.toggle_pause()
	_advance(app, 0.5)
	_check(arcs[0].age == age, profession + ": pause freezes short lightning arcs")
	app.hud.toggle_pause()
	_advance(app, 0.3)
	_check(app.battle_view.vfx._effects.filter(func(e: Dictionary) -> bool: return e.get("type", "") == "chain_arc").is_empty(), profession + ": lightning arcs fade after the strike")

func _damage_plague(app: TrainingApp, profession: String) -> void:
	_damage_setup(app, "plague")
	var victim: Dictionary = _damage_enemy(app, Vector2(4, 0))
	app._update_battle()
	_check(app.battle.cast("damage", Vector2(0.5, 0)), profession + ": half-distance ground cast is accepted")
	app._present_events()
	_advance(app, 0.16)
	_damage_pose(app, profession + " plague", "spell_cast")
	var area: Dictionary = app.battle.snapshot().areas[0]
	var entity: Dictionary = app.battle_view.vfx._damage_areas[int(area.id)]
	_check(Vector2(entity.node.position.x, entity.node.position.z).distance_to(app.battle.hero_position + Vector2(4, 0)) < 0.001 and is_equal_approx(entity.node.scale.x, 2.5), profession + ": poison area uses actual half-drag center and effective radius")
	_advance(app, 0.55)
	var marker: Node3D = app.battle_view.bodies[int(victim.id)].get_node_or_null("SlowMarker")
	_check(float(victim.hp) < 10000.0 and marker != null and marker.visible, profession + ": real poison tick and slow produce a visible target marker")
	var phase: float = entity.phase
	var remaining: float = app.battle.snapshot().areas[0].remaining
	app.hud.toggle_pause()
	_advance(app, 0.8)
	_check(entity.phase == phase and is_equal_approx(float(app.battle.snapshot().areas[0].remaining), remaining), profession + ": pause freezes poison breathing and lifetime")
	app.hud.toggle_pause()
	victim.position = app.battle.hero_position + Vector2(8, 4)
	_advance(app, 0.05)
	_check(not marker.visible, profession + ": leaving the poison immediately clears the slow marker")
	_advance(app, 2.6)
	_check(app.battle_view.vfx._damage_areas.is_empty(), profession + ": the completed area leaves no green pool")
	_damage_setup(app, "plague")
	await _tap(app.hud._skill_buttons.damage)
	_advance(app, 0.2)
	app.battle._damage_hero(1000000.0)
	app._update_battle()
	app._present_events()
	_check(app.battle_view.vfx._damage_areas.is_empty(), profession + ": death clears player poison area")
	app.reset_training()
	_check(app.battle_view.vfx.active_count() == 0, profession + ": retry clears poison bubbles and pulses")

func _damage_earth(app: TrainingApp, profession: String) -> void:
	_damage_setup(app, "earth_slash")
	var victim: Dictionary = _damage_enemy(app, Vector2(2.5, 0))
	app._update_battle()
	await _tap(app.hud._skill_buttons.damage)
	_advance(app, 0.16)
	_damage_pose(app, profession + " earth", "earth_slash")
	var marker: Node3D = app.battle_view.bodies[int(victim.id)].get_node_or_null("StunMarker")
	_check(float(victim.hp) < 10000.0 and marker != null and marker.visible and not app.battle_view.vfx._effects.filter(func(e: Dictionary) -> bool: return e.node.name == "EarthSlash").is_empty(), profession + ": ground fissures accompany the actual cone hit and stun stars")
	_advance(app, 2.1)
	_check(not marker.visible and app.hero._combat_visual.is_empty(), profession + ": earth recovery and stun marker end")

func _damage_aim(app: TrainingApp) -> void:
	for id: String in DAMAGE_IDS:
		_damage_setup(app, id)
		_damage_enemy(app, Vector2(3, 0))
		var preview: Dictionary = app.battle.preview_skill("damage", Vector2(0.5, 0))
		app.battle_view.aim_skill(preview, true)
		_check(app.battle_view._aim.get_child_count() > 0, id + ": accepted geometry has a visible preview")
		var geometry: MeshInstance3D = app.battle_view._aim.get_child(0) as MeshInstance3D
		var before: AABB = geometry.mesh.get_aabb()
		app.battle.modifiers.counts = {"area": 2}
		app.battle.modifiers.rebuild(BattleCatalog.cards())
		var expanded: Dictionary = app.battle.preview_skill("damage", Vector2(0.5, 0))
		app.battle_view.aim_skill(expanded, true)
		_check(is_equal_approx(float(expanded.radius), float(preview.radius) * 2.0) and is_equal_approx(float(expanded.range), float(preview.range)), id + ": area enhancement expands the preview effect dimension without inventing extra cast range")
		if id == "fireball":
			geometry = app.battle_view._aim.get_child(0) as MeshInstance3D
			_check(is_equal_approx(geometry.mesh.get_aabb().size.z, before.size.z * 2.0) and is_equal_approx(geometry.mesh.get_aabb().size.x, before.size.x), "Fireball corridor widens without growing longer")
		app.battle_view.aim_skill({}, false)
		_check(app.battle_view._aim.get_child_count() == 0, id + ": releasing aim clears all preview meshes")
