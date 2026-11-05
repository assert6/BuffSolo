extends SceneTree
## Frequent area hits reuse presentation resources without losing or mixing amounts.

var checks: int = 0
var failures: int = 0
var _event_id: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func _event(target: int, amount: float, healing: bool = false) -> Dictionary:
	_event_id += 1
	return {"event_id": _event_id, "kind": "heal" if healing else "hit", "target_id": target, "source_id": 0, "position": Vector2(target * 0.2, 0.0), "amount": amount}

func _labels(view: BattleView) -> Dictionary:
	var labels: Dictionary = {}
	for label: Label3D in view.find_children("*", "Label3D", true, false):
		labels[label.get_instance_id()] = label
	return labels

func _unit(id: int) -> Dictionary:
	return {"id": id, "kind": "melee", "team": 1, "position": Vector2(id * 0.2, 0.0), "radius": 0.32, "hp": 1000.0, "max_hp": 1000.0}

func _run() -> void:
	var view: BattleView = BattleView.new()
	view.visual_style = "fresh_adventure"
	root.add_child(view)
	view.set_process(false)
	view.vfx.set_process(false)
	var labels: Dictionary = _labels(view)
	_check(labels.size() == 128, "all 128 number nodes exist before the first hit")
	view.sync({"units": [_unit(1), _unit(2)]})
	_test_flash(view)
	_test_material_reuse(view)
	view.clear()
	await process_frame
	_test_repeated_ticks(view, labels)
	_test_capacity(view)
	view.clear()
	await process_frame
	_check(_labels(view).keys() == labels.keys(), "clearing a battle retains the same warm number nodes")
	_check(view._effects.is_empty() and view._active_flashes.is_empty() and view._hit_flashes.is_empty(), "clear releases every active number and unit flash")
	for label: Label3D in labels.values():
		_check(not label.visible and not label.is_queued_for_deletion(), "clear hides pooled labels without deleting them")
	# Retry can reuse unit IDs without keeping references to the old body/material.
	view.sync({"units": [_unit(1)]})
	view.handle_event(_event(1, 9.0))
	_check(view._effects.size() == 1 and view._effects[0].node.text == "-9", "a retry displays a new hit immediately from the existing pool")
	view.sync({"units": []})
	_check(view._hit_flashes.is_empty() and view._active_flashes.is_empty() and view._corpses.size() == 1, "a dying unit releases its flash cache while retaining its death animation")
	for mesh: MeshInstance3D in view._corpses[0].model.find_children("*", "MeshInstance3D", true, false):
		_check(mesh.material_overlay == null, "dead model has no stale hit overlay")
	view.advance_deaths(DeathMotion.DURATION + 0.1)
	await process_frame
	_check(view._corpses.is_empty(), "death completion releases the retired body")
	view.queue_free()
	await process_frame
	for label: Variant in labels.values():
		_check(not is_instance_valid(label), "destroying BattleView frees every pooled label")
	print("Hit feedback pool: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _test_flash(view: BattleView) -> void:
	var body: Node3D = view.bodies[1]
	var meshes: Array[Node] = body.get_node("Model").find_children("*", "MeshInstance3D", true, false)
	view.handle_event(_event(1, 10.0))
	var material: Material = (meshes[0] as MeshInstance3D).material_overlay
	_check(material != null and body.get_node("HealthBar").material_overlay == null, "hit flashes the actual model while preserving the health bar")
	view._process(0.10)
	view.handle_event(_event(1, 11.0))
	view.handle_event(_event(1, 12.0))
	view._process(0.10)
	_check((meshes[0] as MeshInstance3D).material_overlay == material and material.albedo_color.a > 0.0, "overlapping hits reuse one material and the latest hit keeps its full lifetime")
	_check(view._effects.size() == 3, "same-frame hits preserve all three separate damage numbers")
	paused = true
	var alpha: float = material.albedo_color.a
	var y: float = view._effects[0].node.position.y
	view._process(1.0)
	_check(material.albedo_color.a == alpha and view._effects[0].node.position.y == y, "pause freezes both hit fade and floating number motion")
	paused = false
	view._process(0.05)
	_check((meshes[0] as MeshInstance3D).material_overlay == null, "the final hit expires without leaving an overlay")
	view.handle_event(_event(1, 13.0))
	_check((meshes[0] as MeshInstance3D).material_overlay == material, "a later hit reuses the original material after expiry")
	var duplicate: Dictionary = _event(2, 14.0)
	view.handle_event(duplicate)
	var count: int = view._effects.size()
	view.handle_event(duplicate)
	_check(view._effects.size() == count, "replayed event IDs do not duplicate a damage number")
	var second: MeshInstance3D = view.bodies[2].get_node("Model").find_children("*", "MeshInstance3D", true, false)[0]
	_check(second.material_overlay != material, "different units have independent hit fade materials")
	view.set_visual_style("fresh_adventure")
	view.handle_event(_event(1, 15.0))
	_check((meshes[0] as MeshInstance3D).material_overlay != null, "refreshing the visual style rebuilds a usable flash cache")

func _model_material(view: BattleView, target: int) -> Material:
	var mesh: MeshInstance3D = view.bodies[target].get_node("Model").find_children("*", "MeshInstance3D", true, false)[0]
	return mesh.material_overlay

func _test_material_reuse(view: BattleView) -> void:
	view.clear()
	view.sync({"units": [_unit(1), _unit(2)]})
	view.handle_event(_event(1, 3.0))
	view.handle_event(_event(2, 4.0))
	var used: Array[Material] = [_model_material(view, 1), _model_material(view, 2)]
	view.clear()
	view.sync({"units": [_unit(11), _unit(12)]})
	view.handle_event(_event(11, 3.0))
	view.handle_event(_event(12, 4.0))
	var first: Material = _model_material(view, 11)
	var second: Material = _model_material(view, 12)
	_check(used.has(first) and used.has(second) and first != second, "new units reuse the previously used material instances after clear, with one material per live unit")
	view.sync({"units": [_unit(12)]})
	view.sync({"units": [_unit(12), _unit(13)]})
	view.handle_event(_event(13, 5.0))
	_check(_model_material(view, 13) == first and _model_material(view, 12) == second, "a newly spawned unit reuses the dead unit's material without borrowing a living unit's fade")
	view._process(0.10)
	view.handle_event(_event(12, 6.0))
	_check(is_equal_approx(first.albedo_color.a, 0.65 * (0.04 / 0.14)) and is_equal_approx(second.albedo_color.a, 0.65), "reused material fades remain independent between live units")
	view.clear()
	# Exceed the normal unit budget using lightweight building bodies to verify
	# excess live materials work correctly without increasing retained capacity.
	var many: Array[Dictionary] = []
	for target: int in range(1, 67):
		var unit: Dictionary = _unit(target)
		unit.kind = "tower"
		many.append(unit)
	view.sync({"units": many})
	var materials: Dictionary = {}
	for flash: Dictionary in view._hit_flashes.values():
		materials[flash.material.get_instance_id()] = true
	_check(materials.size() == 66, "even an over-budget scene gives each live unit an independent material")
	view.clear()
	_check(view._available_hit_materials.size() == 64, "retired material retention stays bounded at 64 across clear")
	view.clear()
	_check(view._available_hit_materials.size() == 64, "repeated clear does not duplicate retained materials")

func _test_repeated_ticks(view: BattleView, labels: Dictionary) -> void:
	var first_tick: Dictionary = {}
	var reused: bool = false
	for tick: int in range(8):
		for target: int in range(1, 61):
			view.handle_event(_event(target, float(target)))
		var totals: Dictionary = {}
		for effect: Dictionary in view._effects:
			var label: Label3D = effect.node
			_check(labels.has(label.get_instance_id()) and label.visible, "area hit uses a prewarmed visible label")
			_check(label.modulate == Color("ffe6a0") and is_equal_approx(label.position.x, float(effect.target_id) * 0.2), "damage keeps its original color and target position")
			totals[effect.target_id] = int(totals.get(effect.target_id, 0)) + int(label.text.trim_prefix("-"))
			if tick == 0:
				first_tick[label.get_instance_id()] = true
			elif tick >= 2 and first_tick.has(label.get_instance_id()):
				reused = true
		_check(view._effects.size() == (60 if tick == 0 else 120), "two overlapping 60-target ticks retain all damage numbers")
		for target: int in range(1, 61):
			_check(int(totals.get(target, 0)) == target * (1 if tick == 0 else 2), "each target retains its own complete tick amounts")
		_check(_labels(view).keys() == labels.keys(), "repeated ticks do not add or remove Label3D nodes")
		view._process(0.5)
		view.vfx.advance(0.5)
	_check(reused, "later area ticks actually reuse expired labels")
	view._process(0.11)
	_check(view._effects.is_empty(), "the final tick expires at the original 0.6 second lifetime")

func _test_capacity(view: BattleView) -> void:
	view.clear()
	for target: int in range(1, 129):
		view.handle_event(_event(target, 2.0, true))
	view.handle_event(_event(64, 7.0, true))
	var sum: int = 0
	for effect: Dictionary in view._effects:
		var label: Label3D = effect.node
		sum += int(label.text.trim_prefix("+"))
		_check(label.text == ("+9" if effect.target_id == 64 else "+2"), "at capacity only the same target's healing combines")
		_check(label.modulate == Color("87efac"), "reused healing labels retain the green healing color")
	_check(view._effects.size() == 128 and sum == 263, "capacity merge retains the full displayed total")
	view.handle_event(_event(129, 5.0, true))
	_check(view._effects.size() == 128 and view._effects.back().node.text == "+5" and is_equal_approx(view._effects.back().node.position.x, 25.8), "a new target at capacity gets its own number instead of borrowing another target's amount")
