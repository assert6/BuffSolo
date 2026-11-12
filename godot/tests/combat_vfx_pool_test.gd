extends SceneTree
## Frequent area ticks must reuse presentation resources without stale transforms.

var checks: int = 0
var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)

func _run() -> void:
	_deferred_preparation()
	var vfx: CombatVfx = CombatVfx.new()
	vfx.set_process(false)
	root.add_child(vfx)
	_check(vfx.active_count() == 0 and _all_hidden(vfx), "Prewarming leaves no visible effects")
	var warm_resources: Dictionary = _resources(vfx)
	var warm_nodes: int = vfx.get_child_count()
	for tick: int in range(6):
		for victim: int in range(60):
			_hit(vfx, Vector2(victim * 0.2, tick), 36.0)
		vfx.play({"kind": "area_tick", "visual": "plague", "position": Vector2(2, 1), "radius": 2.5})
		_check(vfx.active_count() == 61 and _resources(vfx) == warm_resources, "Tick %d reuses every group, mesh and material for 60 hits and its pulse" % tick)
		vfx.advance(0.1)
		vfx.advance(0.4)
		_check(vfx.active_count() == 0 and _all_hidden(vfx) and vfx.get_child_count() == warm_nodes, "Tick %d expires without node growth or visible remnants" % tick)
	_reuse_variants(vfx)
	_pulse_sizes(vfx)
	_pause_and_clear(vfx)
	_capacity(vfx)
	_combat_pools()
	_death_bursts()
	vfx.queue_free()
	await process_frame
	print("Combat VFX pool: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)

func _deferred_preparation() -> void:
	var vfx: CombatVfx = CombatVfx.new()
	vfx.defer_initial_warmup = true
	vfx.set_process(false)
	root.add_child(vfx)
	_check(not vfx.is_prepared() and vfx.get_child_count() == 0, "Deferred warm-up creates no groups in ready")
	var random_state: int = vfx._rng.state
	vfx.prepare_step(1000000, 1)
	_check(not vfx.is_prepared() and vfx.get_child_count() == 1 and _all_hidden(vfx), "One preparation slice creates only its budgeted hidden group")
	_check(vfx._rng.state == random_state, "Preparation preserves the combat random sequence")
	_hit(vfx, Vector2.ZERO, 90.0)
	var live: Dictionary = vfx._effects[0]
	_check(not vfx.prepare_step() and vfx.active_count() == 1 and vfx._effects[0] == live, "Preparation refuses to evict an active combat effect")
	vfx.clear()
	# Resume as a loading screen would, yielding between bounded groups. The
	# explicit group bound keeps this test independent of machine clock speed.
	var slices: int = 0
	while not vfx.is_prepared() and slices < 100:
		vfx.prepare_step(1000000, 3)
		_check(vfx.active_count() == 0 and _all_hidden(vfx), "Preparation slice leaves no visible or advancing effects")
		slices += 1
	_check(vfx.is_prepared() and is_equal_approx(vfx.preparation_progress(), 1.0), "Deferred warm-up finishes the full pool")
	_check(vfx._effect_pools.hit.size() == CombatVfx.WARM_HITS and vfx._effect_pools.plague.size() == CombatVfx.WARM_PLAGUE_PULSES, "Sliced preparation retains the original hit and plague capacities")
	# Gameplay RNG can have advanced in the deliberately injected hit above;
	# preparation itself must leave the current state unchanged.
	var complete_state: int = vfx._rng.state
	var resources: Dictionary = _resources(vfx)
	_check(vfx.prepare_step() and vfx._rng.state == complete_state and _resources(vfx) == resources, "Completed preparation is idempotent")
	for victim: int in range(60):
		_hit(vfx, Vector2(victim, 0), 36.0)
	vfx.play({"kind": "area_tick", "visual": "plague", "position": Vector2.ZERO, "radius": 2.5})
	_check(vfx.active_count() == 61 and _resources(vfx) == resources, "First combat burst after sliced preparation reuses all resources")
	vfx.clear()
	vfx.free()

func _hit(vfx: CombatVfx, position: Vector2, amount: float, hero: bool = true, direction: Vector2 = Vector2.RIGHT) -> void:
	vfx.play({"kind": "hit", "position": position, "impact_position": position, "amount": amount, "source_id": 0 if hero else 7, "direction": direction})

func _combat_pools() -> void:
	var vfx: CombatVfx = CombatVfx.new()
	vfx.set_process(false)
	root.add_child(vfx)
	var warm: Dictionary = _resources(vfx)
	for repeat: int in range(4):
		for index: int in range(8):
			vfx._sword(Vector2(index, repeat), Vector2.DOWN, 0.75, 0.18, Color.RED, false)
			vfx._projectile(Vector2(index, repeat), Vector2(index + 2, repeat), 0.25, index % 2)
		vfx._sword(Vector2.ZERO, Vector2.UP, 1.65, 0.25, Color.WHITE, true)
		vfx._projectile(Vector2.ZERO, Vector2.RIGHT, 0.25, 0, "mage")
		vfx._projectile(Vector2.ZERO, Vector2.RIGHT, 0.25, 0, "archer")
		vfx._whirlwind(Vector2(3, repeat), 2.5)
		vfx._rage(Vector2.ZERO)
		vfx._dash(Vector2.ZERO, Vector2(5, 0))
		_check(_resources(vfx) == warm, "Full combat burst %d reuses prepared nodes, meshes and materials" % repeat)
		vfx.advance(2.0)
		_check(vfx.active_count() == 0 and _all_hidden(vfx), "All combat families expire without remnants")
	vfx._whirlwind(Vector2.ZERO, 2.5)
	var original: Dictionary = vfx._effects[0]
	var original_mesh: Mesh = original.parts[0].node.mesh
	var id: int = original.node.get_instance_id()
	vfx.clear()
	vfx._whirlwind(Vector2(4, 5), 4.25)
	var upgraded: Dictionary = vfx._effects[0]
	_check(upgraded.node.get_instance_id() == id and upgraded.node.position == Vector3(4, CombatVfx.GROUND, 5), "Upgraded whirlwind reuses the group at the new origin")
	_check(upgraded.parts[0].node.mesh != original_mesh, "Upgraded radius gets distinct geometry")
	vfx.clear()
	vfx._whirlwind(Vector2.ZERO, 2.5)
	_check(vfx._effects[0].parts[0].node.mesh == original_mesh, "Returning to the original radius recovers the cached mesh")
	vfx.clear()
	vfx.visual_style = "fresh_adventure"
	vfx._whirlwind(Vector2.ZERO, 2.5)
	_check(vfx._effects[0].parts[0].material is ShaderMaterial, "Alternate style uses its own flowing shader pool")
	vfx.clear()
	vfx.visual_style = "dark_epic"
	vfx._whirlwind(Vector2.ZERO, 2.5)
	_check(vfx._effects[0].parts[0].material is StandardMaterial3D, "Returning style restores the original material type")
	vfx.clear()
	vfx._projectile(Vector2.ZERO, Vector2.RIGHT, 0.25, 0, "archer")
	var projectile_id: int = vfx._effects[0].node.get_instance_id()
	vfx.play({"kind": "action_cancel", "source_id": 0})
	_check(vfx.active_count() == 0, "Cancelling a hero projectile releases its group")
	vfx._projectile(Vector2(3, 4), Vector2(6, 7), 0.5, 0, "archer")
	_check(vfx._effects[0].node.get_instance_id() == projectile_id and vfx._effects[0].to == Vector3(6, 1, 7), "Next hero projectile reuses the cancelled group with a new endpoint")
	vfx.clear()
	for index: int in range(CombatVfx.MESH_CACHE_LIMIT + 10):
		vfx._diamond(0.1 + index * 0.001, 0.5)
	_check(vfx._mesh_cache.size() <= CombatVfx.MESH_CACHE_LIMIT and original_mesh.get_surface_count() > 0, "Geometry cache remains bounded and eviction preserves referenced meshes")
	vfx.free()

func _death_bursts() -> void:
	var vfx := CombatVfx.new()
	vfx.visual_style = "fresh_adventure"
	vfx.set_process(false)
	root.add_child(vfx)
	var prepared: Dictionary = _resources(vfx)
	# Cover the observed four simultaneous deaths, overlapping waves, and the
	# existing effect cap. Pool growth must not merely move to a bigger wave.
	for count: int in [4, 8, CombatVfx.MAX_EFFECTS, CombatVfx.MAX_EFFECTS + 16]:
		for index: int in range(count):
			vfx.play({"kind": "death", "target_id": index + 1, "position": Vector2(index % 8, index / 8)})
		_check(vfx.active_count() == mini(count, CombatVfx.MAX_EFFECTS), "Death burst %d preserves feedback and effect cap" % count)
		_check(_resources(vfx) == prepared, "Death burst %d allocates no new nodes, meshes, or materials" % count)
		vfx.advance(0.7)
		_check(vfx.active_count() == 0 and _all_hidden(vfx), "Death burst %d releases every dust group" % count)
	var ids: Dictionary = {}
	for effect: Dictionary in vfx._effect_pools.dust_9:
		ids[effect.node.get_instance_id()] = true
	_check(ids.size() == CombatVfx.MAX_EFFECTS and ids.size() == vfx._effect_pools.dust_9.size(), "Death pool remains bounded with no duplicate entries after overflow")
	vfx.free()

func _reuse_variants(vfx: CombatVfx) -> void:
	_hit(vfx, Vector2(2, 3), 90.0)
	var first: Dictionary = vfx._effects[-1]
	var node_id: int = first.node.get_instance_id()
	_check(first.part_count == 8 and _visible_parts(first) == 8, "Player hit uses all eight parts")
	var spark_sizes: Dictionary = {}
	var sizes_valid: bool = true
	for index: int in range(3, 8):
		var dimensions: Vector3 = first.parts[index].start_scale
		sizes_valid = sizes_valid and is_equal_approx(dimensions.x, 0.04) and is_equal_approx(dimensions.z, 0.04) and dimensions.y >= 0.12 and dimensions.y <= 0.2
		spark_sizes[dimensions.y] = true
	_check(sizes_valid and spark_sizes.size() > 1, "Shared spark mesh preserves independent random sizes")
	vfx.advance(0.28)
	_hit(vfx, Vector2(-4, 7), 10000.0, false, Vector2.DOWN)
	var second: Dictionary = vfx._effects[-1]
	_check(second.node.get_instance_id() == node_id and second.part_count == 6 and _visible_parts(second) == 6, "Enemy hit reuses player group and hides its two unused sparks")
	_check(second.node.position.is_equal_approx(Vector3(-4, CombatVfx.GROUND, 7)) and is_equal_approx(second.node.rotation.y, -PI / 2.0), "Reused hit takes its new target and facing")
	_check(Vector3(second.parts[0].start_scale).is_equal_approx(Vector3(0.055, 0.62 * 1.65, 0.055) * Vector3(0.5, 0.7, 0.5)), "Reused hit applies damage-scaled geometry without modifying the shared mesh")
	_check(Color(second.parts[3].material.albedo_color).is_equal_approx(Color(Color("ffb784"), 0.95)), "Reused enemy spark resets the player tint")
	vfx.advance(0.1)
	_check(_visible_parts(second) == 6, "Advance does not reveal unused pooled parts")
	vfx.clear()
	_hit(vfx, Vector2.ZERO, 0.0)
	var third: Dictionary = vfx._effects[-1]
	_check(third.node.get_instance_id() == node_id and third.part_count == 8 and _visible_parts(third) == 8, "Player hit restores both sparks after an enemy reuse")
	_check(Color(third.parts[3].material.albedo_color).is_equal_approx(Color(CombatVfx.GOLD, 0.95)), "Reactivated sparks reset alpha and tint")
	vfx.clear()

func _pulse_sizes(vfx: CombatVfx) -> void:
	vfx.play({"kind": "area_tick", "visual": "plague", "position": Vector2(1, 2), "radius": 2.5})
	var normal: Dictionary = vfx._effects[-1]
	var normal_mesh: Mesh = normal.parts[0].node.mesh
	vfx.play({"kind": "area_tick", "visual": "plague", "position": Vector2(6, -2), "radius": 4.0})
	var larger: Dictionary = vfx._effects[-1]
	_check(normal.parts[0].node.mesh != larger.parts[0].node.mesh and is_equal_approx(normal_mesh.get_aabb().size.x, 2.5 * 0.98 * 2.0) and is_equal_approx(larger.parts[0].node.mesh.get_aabb().size.x, 4.0 * 0.98 * 2.0), "Simultaneous poison radii retain their own exact ring geometry")
	_check(Vector3(larger.parts[2].origin).is_equal_approx(Vector3(4.0 * 0.64, 0.12, 0.0)) and larger.node.position.is_equal_approx(Vector3(6, CombatVfx.GROUND, -2)), "Larger pulse resets particle origins and world position")
	vfx.advance(0.1)
	for index: int in range(20):
		vfx._plague_pulse_meshes(5.0 + index * 0.125)
	_check(vfx._plague_ring_cache.size() <= 8 and normal.parts[0].node.mesh == normal_mesh and is_equal_approx(normal_mesh.get_aabb().size.x, 2.5 * 0.98 * 2.0), "Bounded radius cache eviction does not invalidate a live pulse")
	vfx.clear()

func _pause_and_clear(vfx: CombatVfx) -> void:
	_hit(vfx, Vector2.ZERO, 90.0)
	vfx.advance(0.1)
	var effect: Dictionary = vfx._effects[0]
	var age: float = effect.age
	var transform: Transform3D = effect.parts[3].node.transform
	paused = true
	vfx.advance(1.0)
	_check(effect.age == age and effect.parts[3].node.transform == transform and vfx.active_count() == 1, "Pause freezes an active pooled effect")
	paused = false
	var resources: Dictionary = _resources(vfx)
	vfx.clear()
	vfx.clear()
	_check(vfx.active_count() == 0 and _all_hidden(vfx) and _resources(vfx) == resources, "Repeated clear hides effects and retains reusable resources")

func _capacity(vfx: CombatVfx) -> void:
	for index: int in range(200):
		_hit(vfx, Vector2(index, 0), 90.0)
	_check(vfx.active_count() == CombatVfx.MAX_EFFECTS, "Hit burst preserves the simultaneous effect cap")
	var resources: Dictionary = _resources(vfx)
	var count: int = vfx.get_child_count()
	for index: int in range(200):
		_hit(vfx, Vector2(index, 1), 40.0)
	_check(vfx.get_child_count() == count and _resources(vfx) == resources, "Repeated capacity evictions recycle groups without allocating more resources")
	vfx.advance(0.5)
	_check(vfx.active_count() == 0 and _all_hidden(vfx) and vfx._effect_pools.hit.size() <= CombatVfx.MAX_EFFECTS, "Expired overflow remains bounded and invisible")
	var ids: Dictionary = {}
	for effect: Dictionary in vfx._effect_pools.hit:
		ids[effect.node.get_instance_id()] = true
	_check(ids.size() == vfx._effect_pools.hit.size(), "Recycled pool contains no duplicate group references")

func _resources(vfx: CombatVfx) -> Dictionary:
	var result: Dictionary = {}
	for group: Node in vfx.get_children():
		result[group.get_instance_id()] = []
		for child: Node in group.get_children():
			if child is MeshInstance3D:
				result[child.get_instance_id()] = [child.mesh.get_instance_id(), child.material_override.get_instance_id()]
	return result

func _all_hidden(vfx: CombatVfx) -> bool:
	for child: Node3D in vfx.get_children():
		if child.visible:
			return false
	return true

func _visible_parts(effect: Dictionary) -> int:
	var count: int = 0
	for part: Dictionary in effect.parts:
		if part.node.visible:
			count += 1
	return count
