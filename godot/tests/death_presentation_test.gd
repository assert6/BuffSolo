extends SceneTree

var failures: int = 0
var checks: int = 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func run() -> void:
	for style: String in ["fresh_adventure", "dark_epic"]:
		var app: TrainingApp = load("res://scenes/app/app.tscn").instantiate()
		root.add_child(app)
		app.set_window_active(true)
		app.set_visual_style(style)
		app.set_process(false)
		app.set_physics_process(false)
		app.hero.set_process(false)
		app.battle_view.set_process(false)
		var tower: FactionStructure
		for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
			structure.set_process(false)
			if not structure.core and is_equal_approx(structure.position.x, 10.0):
				tower = structure
		var target: Dictionary = app.battle._spawn("melee", 1, Vector2(7, 1), 100.0, 0.0, 0.32, 0.9)
		app._update_battle()
		var unit_body: Node3D = app.battle_view.bodies[target.id]
		var tower_position: Vector3 = tower.position
		app.battle._damage_hero(100000.0)
		app.battle._damage_unit(target, 100000.0, false)
		for unit: Dictionary in app.battle.units:
			if unit.kind == "tower" and is_equal_approx(unit.position.x, 10.0):
				app.battle._damage_unit(unit, 100000.0, false)
		app._update_battle()
		app._present_events()
		check(app.hero.dead and app.hero._body.visible and not app.hero._ring.visible, style + " hero should remain visible at death without selection ring")
		check(not app.hud.hero_health_bar.visible, "dead hero health bar must hide")
		check(tower.destroyed and tower.visible and not app.lane_definition.tower_positions.has(Vector2(10, 0)), "tower visual survives removal of logical blocker")
		check(not app.battle_view.bodies.has(target.id) and app.battle_view._corpses.size() == 1 and not unit_body.get_node("HealthBar").visible, "NPC leaves live bodies but retains corpse without health bar")
		app.hero.advance_death(0.4)
		tower.advance_collapse(0.4)
		app.battle_view.advance_deaths(0.4)
		check(app.hero._body.basis.y.dot(Vector3.UP) < 0.8 and tower._collapse_pivot.position.y < -0.1, "death must produce a visible fall and collapse")
		check(tower.position == tower_position, "collapse must preserve the logical building position")
		app._update_battle()
		app.hero.play_combat({"kind": "death"})
		check(is_equal_approx(app.hero.death_time, 0.4) and is_equal_approx(tower.collapse_time, 0.4) and app.battle_view._corpses.size() == 1, "repeated snapshots/events must not restart or duplicate death")
		paused = true
		app.hero._process(0.2)
		tower._process(0.2)
		app.battle_view._process(0.2)
		check(is_equal_approx(app.hero.death_time, 0.4) and is_equal_approx(tower.collapse_time, 0.4) and is_equal_approx(app.battle_view._corpses[0].time, 0.4), "normal pause must freeze all death motions")
		paused = false
		app.hero.advance_death(2.0)
		tower.advance_collapse(2.0)
		app.battle_view.advance_deaths(2.0)
		check(not app.hero._body.visible and not tower.visible and app.battle_view._corpses.is_empty(), "finished death motions must remove their visuals")
		check(app.battle.hero_hp == 0.0 and app.battle.respawn_left > 0.0, "advancing death visuals must not advance simulation")
		app._physics_process(5.1)
		check(not app.hero.dead and app.hero._body.visible and app.hero._ring.visible and app.hero._body.basis.y.is_equal_approx(Vector3.UP), "respawn must restore upright visible character")
		app.battle.protection_left = 0.0
		app.battle._damage_hero(100000.0)
		app._update_battle()
		app.hero.advance_death(0.3)
		app.set_visual_style("dark_epic" if style == "fresh_adventure" else "fresh_adventure")
		check(app.hero.dead and not app.hero._ring.visible and app.hero._body.basis.y.dot(Vector3.UP) < 0.9, "style switching during death must retain fall progress")
		app.reset_training()
		check(not app.hero.dead and app.battle_view._corpses.is_empty(), "retry must clear all death state")
		var core: FactionStructure
		for structure: FactionStructure in app.map_view.find_children("*", "FactionStructure", true, false):
			structure.set_process(false)
			if structure.core:
				core = structure
		for unit: Dictionary in app.battle.units:
			if unit.kind == "core":
				app.battle._damage_unit(unit, 100000.0, false)
		app._physics_process(0.01)
		check(paused and app._result_shown, "destroying core should end and pause battle")
		var elapsed: float = app.battle.elapsed
		app._process(0.5)
		check(core.collapse_time >= 0.5 and app.battle.elapsed == elapsed, "result overlay must allow collapse to finish without advancing battle")
		app.set_window_active(false)
		var frozen: float = core.collapse_time
		app._process(0.5)
		check(core.collapse_time == frozen, "focus loss must freeze result death animation")
		app.queue_free()
		await process_frame
	print("DEATH PRESENTATION: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
