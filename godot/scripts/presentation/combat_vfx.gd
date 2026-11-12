class_name CombatVfx
extends Node3D
## Presentation-only, seekable lightweight ribbons and sparks for Compatibility.
## All randomness is local. Nothing here queries or mutates the combat simulation.

const GROUND: float = 0.27
const MAX_EFFECTS: int = 64
const WARM_HITS: int = MAX_EFFECTS
const WARM_PLAGUE_PULSES: int = 4
const WARM_DEATHS: int = MAX_EFFECTS
const RENDER_WARMUP_BATCH: int = 4
const WARM_COMBAT: Array[String] = ["sword", "sword", "sword", "sword", "sword", "sword", "sword", "sword", "hero_sword", "projectile", "projectile", "projectile", "projectile", "projectile", "projectile", "projectile", "projectile", "archer", "mage", "whirlwind", "rage", "flying_kick", "rage_aura"]
const MESH_CACHE_LIMIT: int = 192
const IVORY: Color = Color("fff8dc")
const GOLD: Color = Color("ffbc4c")
const CYAN: Color = Color("69e9ed")
const BUFF_COLORS: Dictionary = {"shield": Color("72c8ff"), "empower": Color("ffdb79"), "regeneration": Color("77e9a0"), "rapid_strikes": Color("78e6ee"), "bloodlust": Color("ed766d")}

var _effects: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _aura: Node3D
var _aura_parts: Array[Dictionary] = []
var _aura_phase: float = 0.0
var _rage_left: float = 0.0
var _hero_position: Vector2 = Vector2.ZERO
var _buff_auras: Dictionary = {}
var _return_marker: Node3D
var _return_parts: Array[Dictionary] = []
var _return_phase: float = 0.0
var _return_left: float = 0.0
var _damage_projectiles: Dictionary = {}
var boss_hazards
var _damage_areas: Dictionary = {}
var _effect_pools: Dictionary = {}
var _spark_mesh: ImmediateMesh
var _plague_ring_cache: Dictionary = {}
var _mesh_cache: Dictionary = {}
var _shared_dust_mesh: SphereMesh
var visual_style: String = "dark_epic"
## Loading screens can build the same pools over several frames. Direct users
## keep synchronous preparation so the first hit never loses its feedback.
var defer_initial_warmup: bool = false
var _prepared_hits: int = 0
var _prepared_plague_pulses: int = 0
var _prepared_deaths: int = 0
var _prepared_combat: int = 0
var _preparing_resources: bool = false

func _init() -> void:
	_rng.seed = 83017

func _ready() -> void:
	if not defer_initial_warmup:
		while not prepare_step(1000000, WARM_HITS + WARM_PLAGUE_PULSES):
			pass

func is_prepared() -> bool:
	return _prepared_hits >= WARM_HITS and _prepared_plague_pulses >= WARM_PLAGUE_PULSES and _prepared_deaths >= WARM_DEATHS and _prepared_combat >= WARM_COMBAT.size()

func preparation_progress() -> float:
	return float(_prepared_hits + _prepared_plague_pulses + _prepared_deaths + _prepared_combat) / float(WARM_HITS + WARM_PLAGUE_PULSES + WARM_DEATHS + WARM_COMBAT.size())

func prepare_step(budget_usec: int = 1500, max_groups: int = 8) -> bool:
	if is_prepared():
		return true
	# This API belongs to the loading phase. Never evict live effects if a caller
	# accidentally tries to resume preparation after combat has begun.
	if active_count() > 0:
		return false
	var started: int = Time.get_ticks_usec()
	var random_state: int = _rng.state
	_preparing_resources = true
	for index: int in range(maxi(1, max_groups)):
		if _prepared_hits < WARM_HITS:
			_hit(Vector2.ZERO, Vector2.RIGHT, 90.0, true)
			_prepared_hits += 1
		elif _prepared_plague_pulses < WARM_PLAGUE_PULSES:
			_plague_tick(Vector2.ZERO, 2.5)
			_prepared_plague_pulses += 1
		elif _prepared_deaths < WARM_DEATHS:
			# Match the simultaneous-effect cap: even a crowded wave wipe must
			# recycle dust instead of constructing meshes/materials during combat.
			_dust(Vector2.ZERO, 0.7, Color("b6c4b8"), 9)
			_prepared_deaths += 1
		elif _prepared_combat < WARM_COMBAT.size():
			match WARM_COMBAT[_prepared_combat]:
				"sword": _sword(Vector2.ZERO, Vector2.RIGHT, 0.75, 0.18, Color("d5e4d7"), false)
				"hero_sword": _sword(Vector2.ZERO, Vector2.RIGHT, 1.65, 0.25, GOLD, true)
				"projectile": _projectile(Vector2.ZERO, Vector2.RIGHT, 0.25, 0)
				"archer", "mage": _projectile(Vector2.ZERO, Vector2.RIGHT, 0.25, 0, WARM_COMBAT[_prepared_combat])
				"whirlwind": _whirlwind(Vector2.ZERO, 2.5)
				"rage": _rage(Vector2.ZERO)
				"flying_kick": _dash(Vector2.ZERO, Vector2(5, 0))
				"rage_aura":
					_build_aura()
					_aura.hide()
			_prepared_combat += 1
		else:
			break
		# Each new group immediately joins its hidden pool; no visible warm-up
		# particles or active effects survive a yield between loading frames.
		while not _effects.is_empty():
			_release_effect(_effects.pop_back())
		if Time.get_ticks_usec() - started >= maxi(1, budget_usec):
			break
	_preparing_resources = false
	_rng.state = random_state
	return is_prepared()

func warmup_render(world_point: Vector3) -> int:
	# Compatibility compiles on first DRAW. Hidden pools alone never exercise
	# the renderer. Only call behind the opaque loading cover, before gameplay.
	if not is_prepared() or active_count() > 0 or not get_tree().paused:
		return 0
	var groups: Array[Node3D] = []
	for pool: Array in _effect_pools.values():
		for effect: Dictionary in pool:
			groups.append(effect.node)
	if is_instance_valid(_aura):
		groups.append(_aura)
	# Warm each actual instance, including the last-in-first-out pool entries
	# consumed first in combat. Small batches bound loading-time overdraw.
	for offset: int in range(0, groups.size(), RENDER_WARMUP_BATCH):
		var saved: Array[Dictionary] = []
		for index: int in range(offset, mini(offset + RENDER_WARMUP_BATCH, groups.size())):
			var group: Node3D = groups[index]
			var visibility: Array[bool] = []
			saved.append({"node": group, "transform": group.transform, "children": visibility})
			group.global_position = world_point
			group.show()
			for child: Node3D in group.get_children():
				visibility.append(child.visible)
				child.show()
		if DisplayServer.get_name() == "headless":
			await get_tree().process_frame
		else:
			await RenderingServer.frame_post_draw
		for state: Dictionary in saved:
			var group: Node3D = state.node
			group.hide()
			group.transform = state.transform
			var children: Array[Node] = group.get_children()
			for index: int in range(children.size()):
				(children[index] as Node3D).visible = state.children[index]
	return groups.size()

func active_count() -> int:
	var hazards: int = boss_hazards.bolts.size() + boss_hazards.traps.size() if is_instance_valid(boss_hazards) else 0
	return _effects.size() + _damage_projectiles.size() + _damage_areas.size() + _buff_auras.size() + hazards + (1 if is_instance_valid(_aura) and _aura.visible else 0) + (1 if is_instance_valid(_return_marker) and _return_marker.visible else 0)

func play(event: Dictionary) -> void:
	var kind: String = str(event.get("kind", ""))
	if kind == "action_cancel" and int(event.get("source_id", -1)) == 0:
		_clear_hero_projectiles()
		return
	var visual: String = str(event.get("visual", ""))
	var point: Vector2 = event.get("position", Vector2.ZERO)
	var direction: Vector2 = event.get("direction", Vector2.RIGHT)
	var target: Vector2 = event.get("target_position", point + direction)
	if direction.length_squared() < 0.0001:
		direction = (target - point).normalized()
	if direction.length_squared() < 0.0001:
		direction = Vector2.RIGHT
	if kind == "chain_arc":
		_chain_arc(point, target, maxf(0.08, float(event.get("duration", 0.12))), int(event.get("target_id", -1)))
		return
	if kind == "projectile_hit" and visual == "fireball":
		_fireball_hit(point, direction)
		return
	if kind == "area_tick" and visual == "plague":
		_plague_tick(point, float(event.get("radius", 2.5)))
		return
	if kind == "hit":
		_hit(event.get("impact_position", point), direction, float(event.get("amount", 0.0)), int(event.get("source_id", -1)) == 0)
		if int(event.get("target_id", -1)) == 0 and float(event.get("absorbed", 0.0)) > 0.0:
			_buff_burst(point, "shield", true)
		return
	if kind == "death":
		var hero_died: bool = int(event.get("target_id", -1)) == 0
		if hero_died:
			_clear_hero_projectiles()
			_clear_buff_auras()
			_clear_damage_entities()
			_rage_left = 0.0
			if is_instance_valid(_aura):
				_aura.hide()
			_clear_return_marker()
		_dust(point, 1.1 if hero_died else 0.7, Color("b6c4b8"), 9)
		return
	if kind == "mobility_start" and visual == "leap_strike":
		_leap_launch(point)
		return
	if kind == "attack_start":
		# Ranged units' logical travel delay is represented by their attack windup.
		if visual == "projectile":
			var profession: String = str(event.get("profession_id", "")) if int(event.get("source_id", -1)) == 0 else ""
			_projectile(point, target, maxf(0.05, float(event.get("duration", 0.25))), int(event.get("team", 0)), profession)
		return
	if kind == "attack":
		if visual == "projectile":
			return
		elif visual == "boss":
			_sword(point, direction, 2.5, 0.4, Color("ff9662"), true)
		else:
			var hero: bool = visual == "sword" or int(event.get("source_id", -1)) == 0
			_sword(point, direction, 1.65 if hero else 0.75, 0.25 if hero else 0.18, GOLD if hero else Color("d5e4d7"), hero)
		return
	if kind in ["cast", "boss_spawn"]:
		match visual:
			"boss_bolt_hit": _hit(point, direction, 50.0, false)
			"boss_trap_hit": _boss_impact(point, float(event.get("radius", 1.1)))
			"fireball", "chain_lightning", "plague": _spell_release(point, direction, visual)
			"earth_slash": _earth_slash(point, direction, float(event.get("radius", 4.0)), float(event.get("angle", 70.0)))
			"whirlwind": _whirlwind(point, maxf(1.0, float(event.get("radius", 2.5))))
			"rage": _rage(point)
			"shield", "empower", "regeneration", "rapid_strikes", "bloodlust": _buff_burst(point, visual)
			"flash", "shadow_step", "shadow_veil":
				var origin: Vector2 = event.get("origin", event.get("start_position", point))
				var destination: Vector2 = event.get("target_position", point)
				_blink(origin, destination, visual)
			"leap_strike": _leap_landing(point, maxf(0.1, float(event.get("radius", 2.0))))
			"flying_kick":
				var origin: Vector2 = event.get("origin", event.get("start_position", event.get("target_position", point)))
				var destination: Vector2 = event.get("destination", point)
				_dash(origin, destination)
			"boss": _boss_impact(point, maxf(1.0, float(event.get("radius", 3.0))))
			_:
				if kind == "boss_spawn":
					_boss_impact(point, 2.0)

func _clear_hero_projectiles() -> void:
	for index: int in range(_effects.size() - 1, -1, -1):
		if _effects[index].get("profession_id", "") in ["mage", "archer"]:
			_release_effect(_effects[index])
			_effects.remove_at(index)

func sync_hero(position: Vector2, rage_left: float, buffs: Dictionary = {}, alive: bool = true) -> void:
	_hero_position = position
	_rage_left = maxf(0.0, rage_left) if alive else 0.0
	if _rage_left > 0.0 and not is_instance_valid(_aura):
		_build_aura()
	if is_instance_valid(_aura):
		_aura.visible = _rage_left > 0.0
		_aura.position = Vector3(position.x, GROUND, position.y)
	for id: String in _buff_auras.keys():
		if not alive or not buffs.has(id):
			_dispose(_buff_auras[id].node)
			_buff_auras.erase(id)
	if not alive:
		return
	for id: String in buffs:
		if not BUFF_COLORS.has(id):
			continue
		var state: Dictionary = buffs[id]
		if not _buff_auras.has(id):
			_buff_auras[id] = _build_buff_aura(id)
		var aura: Dictionary = _buff_auras[id]
		aura.remaining = float(state.get("remaining", -1.0))
		aura.shield_ratio = clampf(float(state.get("shield", state.get("amount", 1.0))) / maxf(1.0, float(state.get("shield_max", state.get("amount", 1.0)))), 0.0, 1.0)
		aura.node.position = Vector3(position.x, GROUND, position.y)
		_animate_buff_aura(aura, 0.0)

func _clear_buff_auras() -> void:
	for aura: Dictionary in _buff_auras.values():
		_dispose(aura.node)
	_buff_auras.clear()

func sync_mobility(state: Dictionary) -> void:
	var shadow: Dictionary = state.get("shadow_return", {})
	if shadow.is_empty() or float(state.get("hero_hp", 1.0)) <= 0.0:
		_clear_return_marker()
		return
	if not is_instance_valid(_return_marker):
		_return_marker = Node3D.new()
		_return_marker.name = "ShadowReturnMarker"
		add_child(_return_marker)
		var aura: Dictionary = {"node": _return_marker, "parts": []}
		for index: int in range(4):
			var angle: float = index * TAU / 4.0
			_buff_part(aura, _crescent(1.08, 0.13, -0.68, 0.68, 24), Color("69e9ed"), Vector3(0, 0.07, 0), Vector3(0, angle, 0))
			_buff_part(aura, _crescent(0.84, 0.065, -0.65, 0.65, 20, true), Color("ffe1a0"), Vector3(0, 0.09, 0), Vector3(0, angle + 0.2, 0))
		for index: int in range(12):
			var angle: float = index * TAU / 12.0
			_buff_part(aura, _diamond(0.055, 0.2 if index % 3 else 0.32), Color("ffdb80"), Vector3(cos(angle), 0.11, sin(angle)), Vector3(PI * 0.5, angle, 0))
		_buff_part(aura, _diamond(0.18, 0.46), Color("ffe6a1"), Vector3(0, 0.75, 0), Vector3.ZERO)
		_buff_part(aura, _diamond(0.18, 0.46), Color("a2f8fb"), Vector3(0, 1.15, 0), Vector3.ZERO)
		_return_parts.assign(aura.parts)
	var point: Vector2 = shadow.position
	_return_marker.position = Vector3(point.x, GROUND, point.y)
	_return_left = float(shadow.get("remaining", 0.0))

func _clear_return_marker() -> void:
	if is_instance_valid(_return_marker):
		_dispose(_return_marker)
	_return_marker = null
	_return_parts.clear()
	_return_left = 0.0
	_return_phase = 0.0

func clear() -> void:
	if is_instance_valid(boss_hazards):
		boss_hazards.clear()
	_clear_damage_entities()
	_clear_buff_auras()
	_clear_return_marker()
	for effect: Dictionary in _effects:
		_release_effect(effect)
	_effects.clear()
	if is_instance_valid(_aura):
		_dispose(_aura)
	_aura = null
	_aura_parts.clear()
	_rage_left = 0.0
	_aura_phase = 0.0

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	if delta <= 0.0 or (is_inside_tree() and get_tree().paused):
		return
	for index: int in range(_effects.size() - 1, -1, -1):
		var effect: Dictionary = _effects[index]
		effect.age = float(effect.age) + delta
		var t: float = clampf(float(effect.age) / float(effect.duration), 0.0, 1.0)
		if t >= 1.0:
			_release_effect(effect)
			_effects.remove_at(index)
			continue
		var node: Node3D = effect.node
		if effect.get("type", "") == "projectile":
			var launch_delay: float = float(effect.get("launch_delay", 0.0))
			node.visible = float(effect.age) >= launch_delay
			var travel: float = clampf((float(effect.age) - launch_delay) / maxf(0.001, float(effect.duration) - launch_delay), 0.0, 1.0)
			node.position = Vector3(effect.from).lerp(Vector3(effect.to), travel) + Vector3.UP * sin(travel * PI) * float(effect.get("arc", 0.13))
		else:
			node.rotation.y = float(effect.yaw) + float(effect.spin) * t
		for part_index: int in range(int(effect.part_count)):
			var part: Dictionary = effect.parts[part_index]
			var mesh: MeshInstance3D = part.node
			var local_t: float = clampf((t - float(part.delay)) / maxf(0.001, 1.0 - float(part.delay)), 0.0, 1.0)
			mesh.visible = t >= float(part.delay)
			if not mesh.visible:
				continue
			var part_ease: float = 1.0 - pow(1.0 - local_t, 3.0)
			mesh.position = Vector3(part.origin) + Vector3(part.velocity) * local_t + Vector3.DOWN * float(part.gravity) * local_t * local_t
			mesh.rotation = Vector3(part.rotation) + Vector3(part.turn) * local_t
			mesh.scale = Vector3(part.start_scale).lerp(Vector3(part.end_scale), part_ease if bool(part.get("ease_scale", true)) else local_t)
			var color: Color = part.color
			var fade_t: float = clampf((local_t - float(part.hold_until)) / maxf(0.01, 1.0 - float(part.hold_until)), 0.0, 1.0)
			color.a *= pow(1.0 - fade_t, float(part.fade_power))
			if float(part.get("fade_in", 0.0)) > 0.0:
				color.a *= minf(1.0, local_t / float(part.fade_in))
			_tint_ribbon(part.material, color, float(effect.age))
	for entity: Dictionary in _damage_projectiles.values():
		_animate_damage_entity(entity, delta)
	for entity: Dictionary in _damage_areas.values():
		_animate_damage_entity(entity, delta)
	for aura: Dictionary in _buff_auras.values():
		_animate_buff_aura(aura, delta)
	if is_instance_valid(_return_marker):
		_return_phase += delta
		_return_marker.rotation.y = _return_phase * -0.85
		for part: Dictionary in _return_parts:
			var color: Color = part.color
			color.a *= (0.88 + sin(_return_phase * 3.0) * 0.12) * minf(1.0, _return_left * 3.0)
			part.material.albedo_color = color
	if is_instance_valid(_aura) and _aura.visible:
		_aura_phase += delta
		_aura.rotation.y = _aura_phase * 0.95
		for index: int in range(_aura_parts.size()):
			var part: Dictionary = _aura_parts[index]
			var phase: float = _aura_phase * 2.2 + float(index) * 1.7
			part.node.position.y = float(part.height) + sin(phase) * 0.06
			if bool(part.get("ember", false)):
				part.node.position.y = 0.15 + fposmod(_aura_phase * 1.15 + float(index) * 0.23, 2.25)
			var color: Color = part.color
			color.a *= (0.72 + sin(phase) * 0.16) * minf(1.0, _rage_left * 3.0)
			_tint_ribbon(part.material, color, _aura_phase)

# Entity existence and positions follow the authoritative snapshot; only decorative
# phase is advanced here, so pause, collision, death and retry cannot diverge.
func sync_damage(state: Dictionary) -> void:
	if not state.get("boss_projectiles", []).is_empty() or not state.get("boss_traps", []).is_empty() or is_instance_valid(boss_hazards):
		if not is_instance_valid(boss_hazards):
			boss_hazards = preload("res://scripts/presentation/boss_hazard_view.gd").new()
			add_child(boss_hazards)
		boss_hazards.sync(state)
	if float(state.get("hero_hp", 1.0)) <= 0.0:
		_clear_damage_entities()
		return
	_sync_damage_entities(state.get("projectiles", []), _damage_projectiles, "fireball")
	_sync_damage_entities(state.get("areas", []), _damage_areas, "plague")

func _sync_damage_entities(states: Array, entities: Dictionary, visual: String) -> void:
	var live: Dictionary = {}
	for state: Dictionary in states:
		if str(state.get("visual", "")) != visual:
			continue
		var id: int = int(state.id)
		live[id] = true
		if not entities.has(id):
			entities[id] = _build_damage_entity(visual)
			if visual == "plague":
				_plague_pulse_meshes(float(state.get("radius", 2.5)))
		var entity: Dictionary = entities[id]
		var point: Vector2 = state.position
		entity.node.position = Vector3(point.x, 0.95 if visual == "fireball" else GROUND + 0.025, point.y)
		entity.remaining = float(state.get("remaining", 1.0))
		var radius: float = maxf(0.01, float(state.get("radius", 1.0)))
		entity.node.scale = Vector3(radius, radius, radius) if visual == "fireball" else Vector3(radius, 1.0, radius)
		if visual == "fireball":
			var direction: Vector2 = state.get("direction", Vector2.RIGHT)
			entity.node.rotation.y = -direction.angle()
		_animate_damage_entity(entity, 0.0)
	for id: int in entities.keys():
		if not live.has(id):
			_dispose(entities[id].node)
			entities.erase(id)

func _clear_damage_entities() -> void:
	for entities: Dictionary in [_damage_projectiles, _damage_areas]:
		for entity: Dictionary in entities.values():
			_dispose(entity.node)
		entities.clear()

func _build_damage_entity(visual: String) -> Dictionary:
	var node: Node3D = Node3D.new()
	node.name = "Fireball" if visual == "fireball" else "PlagueArea"
	add_child(node)
	var entity: Dictionary = {"node": node, "parts": [], "phase": 0.0, "remaining": 1.0, "visual": visual}
	if visual == "fireball":
		# The bright core stays on the swept projectile; the larger silhouette is its flame envelope.
		var flame: MeshInstance3D = _buff_part(entity, _dust_mesh(), Color("ff7c24"), Vector3(-0.42, 0, 0), Vector3.ZERO, "flame")
		flame.scale = Vector3(2.1, 1.45, 1.18)
		var halo: MeshInstance3D = _buff_part(entity, _dust_mesh(), Color(1.0, 0.34, 0.08, 0.24), Vector3(-0.18, 0, 0), Vector3.ZERO, "halo")
		halo.scale = Vector3(2.4, 1.8, 1.6)
		(halo.material_override as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		var core: MeshInstance3D = _buff_part(entity, _dust_mesh(), Color("fffbd2"), Vector3(0.38, 0.48, 0), Vector3.ZERO)
		core.scale = Vector3(1.1, 0.85, 0.82)
		for index: int in range(6):
			var angle: float = index * TAU / 6.0
			var tail_length: float = 5.8 - index * 0.34
			_buff_part(entity, _straight_ribbon(tail_length, 0.48 if index % 2 == 0 else 0.25), Color(1.0, 0.35 + index * 0.09, 0.10, 0.92), Vector3(-tail_length, sin(angle) * 0.52, cos(angle) * 0.52), Vector3(angle, 0, 0), "tail")
			var ember: MeshInstance3D = _buff_part(entity, _diamond(0.15, 0.7), Color("ffe4a4"), Vector3(-1.0 - index * 0.6, sin(angle) * 0.9, cos(angle) * 0.9), Vector3(0, 0, PI * 0.5), "ember")
			ember.set_meta("seed", index * 0.17)
	else:
		var disk: CylinderMesh = CylinderMesh.new()
		disk.top_radius = 1.0
		disk.bottom_radius = 1.0
		disk.height = 0.012
		disk.radial_segments = 48
		_buff_part(entity, disk, Color(0.12, 0.38, 0.14, 0.40), Vector3.ZERO, Vector3.ZERO, "pool")
		for index: int in range(6):
			_buff_part(entity, _crescent(0.99, 0.085, -0.5, 0.5, 18), Color(0.70, 1.0, 0.32, 0.92), Vector3(0, 0.025, 0), Vector3(0, index * TAU / 6.0, 0), "edge")
		for index: int in range(3):
			var swirl: MeshInstance3D = _buff_part(entity, _crescent(0.50 + index * 0.15, 0.13, -1.1, 0.9, 22), Color(0.44, 0.85, 0.19, 0.48), Vector3(0, 0.05 + index * 0.018, 0), Vector3.ZERO, "swirl")
			swirl.set_meta("seed", index * TAU / 3.0)
		for index: int in range(15):
			var angle: float = index * 2.39996
			var radial: float = 0.22 + float(index % 4) * 0.19
			var bubble: MeshInstance3D = _buff_part(entity, _dust_mesh(), Color(0.75, 0.97, 0.35, 0.70), Vector3(cos(angle) * radial, 0.12, sin(angle) * radial), Vector3.ZERO, "bubble")
			bubble.scale = Vector3(0.07, 0.15, 0.07)
		for index: int in range(4):
			var angle: float = index * TAU / 4.0
			var mist: MeshInstance3D = _buff_part(entity, _dust_mesh(), Color(0.40, 0.73, 0.28, 0.12), Vector3(cos(angle) * 0.38, 0.22, sin(angle) * 0.38), Vector3.ZERO, "mist")
			mist.scale = Vector3(0.38, 0.4, 0.38)
	return entity

func _animate_damage_entity(entity: Dictionary, delta: float) -> void:
	entity.phase = float(entity.phase) + delta
	var phase: float = float(entity.phase)
	for index: int in range(entity.parts.size()):
		var part: Dictionary = entity.parts[index]
		var node: MeshInstance3D = part.node
		var color: Color = part.color
		var pulse: float = 0.88 + sin(phase * (16.0 if entity.visual == "fireball" else 2.8) + index) * 0.1
		if part.mode == "bubble":
			var rise: float = fposmod(phase * 0.65 + index * 0.29, 1.0)
			node.position.y = 0.06 + rise * 1.05
			pulse *= sin(rise * PI)
		elif part.mode == "tail":
			node.scale.z = 0.95 + sin(phase * 19.0 + index) * 0.25
		elif part.mode == "ember":
			var drift: float = fposmod(phase * 2.5 + float(node.get_meta("seed", 0.0)), 1.0)
			node.position = Vector3(part.origin) + Vector3(-1.8 * drift, drift * 0.5, 0)
			pulse *= sin(drift * PI)
		elif part.mode == "swirl":
			node.rotation.y = float(node.get_meta("seed", 0.0)) + phase * (0.6 if index % 2 == 0 else -0.8)
		elif part.mode == "mist":
			node.position.y = float(part.origin.y) + sin(phase * 2.0 + index) * 0.12
		if entity.visual == "plague":
			pulse *= minf(1.0, float(entity.remaining) * 4.0)
		color.a *= pulse
		part.material.albedo_color = color

func _spell_release(point: Vector2, direction: Vector2, visual: String) -> void:
	var color: Color = Color("ffbd66") if visual == "fireball" else (Color("b1baff") if visual == "chain_lightning" else Color("a9df70"))
	var effect: Dictionary = _group(point, 0.38, -direction.angle())
	effect.node.name = "SpellRelease"
	_sparks(effect, Vector3(0.6, 0.85, 0), 12, color, 1.1, 0.075)
	_part(effect, _crescent(1.0, 0.24, -1.1, 1.1, 28), Color(color, 0.9), Vector3(0, 0.8, 0), {"start_scale": Vector3(0.35, 1, 0.35), "end_scale": Vector3.ONE, "hold_until": 0.25})
	_part(effect, _crescent(1.0, 0.065, -1.0, 1.0, 24, true), IVORY, Vector3(0, 0.82, 0), {"start_scale": Vector3(0.35, 1, 0.35), "end_scale": Vector3.ONE, "hold_until": 0.3})
	_part(effect, _diamond(0.22, 1.25), Color(color, 0.75), Vector3(0.6, 0.9, 0), {"rotation": Vector3(0, 0, PI * 0.5), "start_scale": Vector3(0.4, 0.4, 0.4), "end_scale": Vector3(0.1, 1.2, 0.1), "fade_power": 0.8})

func _fireball_hit(point: Vector2, direction: Vector2) -> void:
	var effect: Dictionary = _group(point, 0.48, -direction.angle())
	effect.node.name = "FireballHit"
	_sparks(effect, Vector3(0, 0.8, 0), 15, Color("ffba5c"), 1.25, 0.09)
	_part(effect, _dust_mesh(), Color(1.0, 0.43, 0.12, 0.58), Vector3(0, 0.7, 0), {"start_scale": Vector3.ONE * 0.22, "end_scale": Vector3.ONE * 0.82, "hold_until": 0.08})
	_part(effect, _dust_mesh(), Color("fff5be"), Vector3(0, 0.85, 0), {"start_scale": Vector3.ONE * 0.32, "end_scale": Vector3.ONE * 0.08, "hold_until": 0.08, "fade_power": 0.8})
	_part(effect, _crescent(1.05, 0.22, -1.4, 1.4, 28), Color("ffd36e"), Vector3(0, 0.82, 0), {"start_scale": Vector3(0.25, 1, 0.25), "end_scale": Vector3.ONE, "rotation": Vector3(0, 0, -0.3), "hold_until": 0.12})

func _chain_arc(origin: Vector2, target: Vector2, duration: float, target_id: int) -> void:
	var difference: Vector2 = target - origin
	if difference.length_squared() < 0.001:
		return
	var effect: Dictionary = _group(origin, maxf(duration, 0.27), -difference.angle())
	effect.node.name = "ChainArc"
	effect.type = "chain_arc"
	effect.target_id = target_id
	effect.from = origin
	effect.to = target
	var points: Array[Vector3] = []
	var segments: int = maxi(4, int(difference.length() * 3.0))
	for index: int in range(segments + 1):
		var t: float = float(index) / segments
		var jitter: float = 0.0 if index in [0, segments] else _rng.randf_range(-0.32, 0.32)
		points.append(Vector3(t * difference.length(), 0.8 + jitter * 0.6, jitter))
	_part(effect, _path_ribbon(points, 0.24), Color(0.36, 0.37, 1.0, 0.44), Vector3.ZERO, {"hold_until": 0.35, "fade_power": 0.6, "additive": true})
	_part(effect, _path_ribbon(points, 0.115), Color("7dafff"), Vector3(0, 0.008, 0), {"hold_until": 0.5, "fade_power": 0.6})
	_part(effect, _path_ribbon(points, 0.042), Color("efffff"), Vector3(0, 0.02, 0), {"hold_until": 0.55, "fade_power": 0.7})
	# Forks decorate this exact segment; they never imply another target or chain bounce.
	for index: int in range(2, segments, 3):
		var start: Vector3 = points[index]
		var side: float = -1.0 if index % 2 == 0 else 1.0
		var fork: Array[Vector3] = [start, start + Vector3(0.18, 0.1, side * 0.32), start + Vector3(0.48, 0.17, side * 0.56)]
		_part(effect, _path_ribbon(fork, 0.04, true), Color(0.7, 0.85, 1.0, 0.82), Vector3.ZERO, {"hold_until": 0.3})
	_sparks(effect, Vector3(difference.length(), 0.8, 0), 8, Color("d4f2ff"), 0.8, 0.065)
	_part(effect, _crescent(0.62, 0.10, 0, TAU, 28), Color("b1c4ff"), Vector3(difference.length(), 0.2, 0), {"start_scale": Vector3(0.3, 1, 0.3), "end_scale": Vector3.ONE, "hold_until": 0.15})

func _plague_tick(point: Vector2, radius: float) -> void:
	var effect: Dictionary = _group(point, 0.46, 0.0, 0.0, "plague")
	effect.node.name = "PlaguePulse"
	var rings: Array = _plague_pulse_meshes(radius)
	_part(effect, rings[0], Color(0.70, 1.0, 0.32, 0.78), Vector3(0, 0.06, 0), {"start_scale": Vector3(0.48, 1, 0.48), "end_scale": Vector3.ONE, "hold_until": 0.12})
	_part(effect, rings[1], Color(0.88, 1.0, 0.56, 0.75), Vector3(0, 0.075, 0), {"start_scale": Vector3(0.48, 1, 0.48), "end_scale": Vector3.ONE, "hold_until": 0.05})
	for index: int in range(6):
		var angle: float = index * TAU / 6.0
		var position: Vector3 = Vector3(cos(angle), 0, sin(angle)) * radius * 0.64
		var dimensions: Vector3 = Vector3(0.08, 0.6, 0.08)
		_part(effect, _shared_spark_mesh(), Color(0.75, 1.0, 0.36, 0.85), position + Vector3.UP * 0.12, {"velocity": Vector3.UP * 0.75, "start_scale": dimensions, "end_scale": dimensions * Vector3(0.15, 0.3, 0.15), "delay": index * 0.035})

func _plague_pulse_meshes(radius: float) -> Array:
	if not _plague_ring_cache.has(radius):
		# Radius is snapshotted at cast time. Keep the cache bounded even when
		# different upgrade combinations are previewed throughout a session.
		if _plague_ring_cache.size() >= 8:
			_plague_ring_cache.erase(_plague_ring_cache.keys()[0])
		_plague_ring_cache[radius] = [_crescent(radius * 0.98, 0.18, 0, TAU, 48), _crescent(radius * 0.96, 0.05, 0, TAU, 48, true)]
	return _plague_ring_cache[radius]

func _shared_spark_mesh() -> ImmediateMesh:
	if _spark_mesh == null:
		_spark_mesh = _diamond(1.0, 1.0)
	return _spark_mesh

func _earth_slash(point: Vector2, direction: Vector2, length: float, angle_degrees: float) -> void:
	var effect: Dictionary = _group(point, 0.82, -direction.angle())
	effect.node.name = "EarthSlash"
	var half_angle: float = deg_to_rad(angle_degrees * 0.5)
	for branch: int in range(3):
		var angle: float = lerpf(-half_angle * 0.64, half_angle * 0.64, branch / 2.0)
		var branch_length: float = length * (1.0 if branch == 1 else 0.93)
		var points: Array[Vector3] = []
		for index: int in range(9):
			var t: float = index / 8.0
			var jitter: float = sin(index * 13.0 + branch * 2.0) * length * 0.08 * sin(t * PI)
			points.append(Vector3(cos(angle) * branch_length * t, 0.035, sin(angle) * branch_length * t + jitter))
		_earth_crack(effect, points, 0.26)
		for split: int in [3, 5]:
			var origin: Vector3 = points[split]
			var side: float = -1.0 if (branch + split) % 2 == 0 else 1.0
			var split_direction: Vector3 = Vector3(cos(angle + side * 0.48), 0, sin(angle + side * 0.48))
			var twig: Array[Vector3] = [origin, origin + split_direction * length * 0.10 + Vector3(0, 0, side * 0.07), origin + split_direction * length * 0.23]
			_earth_crack(effect, twig, 0.14)
		var end: Vector3 = points[-1]
		_sparks(effect, end + Vector3.UP * 0.15, 6, Color("ffd88e"), 0.75, 0.09)
		for index: int in [2, 4, 6]:
			var position: Vector3 = points[index]
			_part(effect, _dust_mesh(), Color(0.43, 0.31, 0.19, 0.86), position, {"velocity": Vector3(0.14, 0.6 + index * 0.08, 0.05), "gravity": 0.8, "rotation": Vector3(index, branch, 0), "turn": Vector3(0.7, 1.2, 0.4), "start_scale": Vector3.ONE * 0.12, "end_scale": Vector3.ONE * 0.05, "delay": index * 0.025})
		# Upright, individually shaded rock facets keep the fissure readable on wood
		# as well as grass. They rise inside the same cone, without extending its edge.
		for index: int in [4, 6]:
			var rock: ImmediateMesh = ImmediateMesh.new()
			rock.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
			var rock_height: float = 0.78 + (0.15 if index == 6 else 0.0)
			var tip: Vector3 = Vector3(0.08, rock_height, -0.035)
			var base: Array[Vector3] = [Vector3(0.25, 0, 0.05), Vector3(0.035, 0, 0.23), Vector3(-0.22, 0, -0.02), Vector3(-0.04, 0, -0.24)]
			var shades: Array[Color] = [Color("9a5827"), Color("e5af60"), Color("623713"), Color("c1873c")]
			for side: int in range(4):
				_triangle(rock, tip, base[side], base[(side + 1) % 4], shades[side])
			rock.surface_end()
			var position: Vector3 = points[index]
			_part(effect, rock, Color.WHITE, position, {"rotation": Vector3(0, branch * 0.8 + index, 0), "start_scale": Vector3(0.45, 0.04, 0.45), "end_scale": Vector3.ONE, "delay": index * 0.018, "hold_until": 0.60, "fade_power": 1.6})
			_part(effect, _diamond(0.065, rock_height + 0.24), Color("ffe7a0"), position + Vector3(0, rock_height * 0.55, 0), {"start_scale": Vector3(0.4, 0.1, 0.4), "end_scale": Vector3.ONE, "delay": index * 0.018, "hold_until": 0.25, "fade_power": 1.5})
	for index: int in range(2):
		_part(effect, _crescent(length, 0.48 if index == 0 else 0.09, -half_angle, half_angle, 32, index == 1), Color("ffd791") if index == 0 else IVORY, Vector3(0, 0.12 + index * 0.03, 0), {"start_scale": Vector3(0.15, 1, 0.15), "end_scale": Vector3.ONE, "hold_until": 0.10, "fade_power": 1.1})
	_part(effect, _crescent(length * 0.90, 0.20, -half_angle, half_angle, 32), Color(1.0, 0.63, 0.22, 0.72), Vector3(0, 0.45, 0), {"start_scale": Vector3(0.12, 1, 0.12), "end_scale": Vector3.ONE, "delay": 0.08, "hold_until": 0.18})

func _earth_crack(effect: Dictionary, points: Array[Vector3], width: float) -> void:
	_part(effect, _path_ribbon(points, width, true), Color(0.20, 0.13, 0.08, 0.95), Vector3.ZERO, {"hold_until": 0.65, "fade_power": 1.4})
	_part(effect, _path_ribbon(points, width * 0.52, true), Color("ffad42"), Vector3(0, 0.014, 0), {"hold_until": 0.42})
	_part(effect, _path_ribbon(points, width * 0.17, true), Color("fff0b7"), Vector3(0, 0.028, 0), {"hold_until": 0.28})

func _path_ribbon(points: Array[Vector3], width: float, taper: bool = false) -> ImmediateMesh:
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(points.size() - 1):
		var direction: Vector3 = (points[index + 1] - points[index]).normalized()
		var side: Vector3 = Vector3(-direction.z, 0, direction.x) * width
		var first: Vector3 = side * (lerpf(1.0, 0.05, float(index) / (points.size() - 1)) if taper else 1.0)
		var second: Vector3 = side * (lerpf(1.0, 0.05, float(index + 1) / (points.size() - 1)) if taper else 1.0)
		_quad(mesh, points[index] - first, points[index + 1] - second, points[index + 1] + second, points[index] + first, Color.WHITE, Color.WHITE)
	mesh.surface_end()
	return mesh

func _group(point: Vector2, duration: float, yaw: float = 0.0, spin: float = 0.0, pool_key: String = "") -> Dictionary:
	while _effects.size() >= MAX_EFFECTS:
		_release_effect(_effects[0])
		_effects.remove_at(0)
	var effect: Dictionary
	if not _preparing_resources and not pool_key.is_empty() and _effect_pools.has(pool_key) and not _effect_pools[pool_key].is_empty():
		effect = _effect_pools[pool_key].pop_back()
	else:
		var created: Node3D = Node3D.new()
		add_child(created)
		effect = {"node": created, "parts": []}
	var node: Node3D = effect.node
	node.name = "CombatEffect"
	node.position = Vector3(point.x, GROUND, point.y)
	node.rotation = Vector3(0, yaw, 0)
	node.scale = Vector3.ONE
	node.show()
	effect.merge({"duration": duration, "age": 0.0, "yaw": yaw, "spin": spin, "pool_key": pool_key, "part_count": 0}, true)
	_effects.append(effect)
	return effect

func _release_effect(effect: Dictionary) -> void:
	var pool_key: String = str(effect.get("pool_key", ""))
	if pool_key.is_empty():
		_dispose(effect.node)
		return
	effect.node.hide()
	for part: Dictionary in effect.parts:
		part.node.hide()
	if not _effect_pools.has(pool_key):
		_effect_pools[pool_key] = []
	if _effect_pools[pool_key].size() < MAX_EFFECTS:
		_effect_pools[pool_key].append(effect)
	else:
		_dispose(effect.node)

func _part(effect: Dictionary, mesh: Mesh, color: Color, point: Vector3 = Vector3.ZERO, options: Dictionary = {}) -> MeshInstance3D:
	var part: Dictionary
	var index: int = int(effect.part_count)
	if index < effect.parts.size():
		part = effect.parts[index]
	else:
		var created: MeshInstance3D = MeshInstance3D.new()
		created.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var created_material: Material = _flow_material(color, float(options.get("flow_offset", 0.0))) if bool(options.get("flowing", false)) else _material(color, bool(options.get("additive", false)))
		created.material_override = created_material
		effect.node.add_child(created)
		part = {"node": created, "material": created_material}
		effect.parts.append(part)
	var node: MeshInstance3D = part.node
	var material: Material = part.material
	if node.mesh != mesh:
		node.mesh = mesh
	node.position = point
	_tint_ribbon(material, color, 0.0)
	if material is StandardMaterial3D:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bool(options.get("additive", false)) else BaseMaterial3D.BLEND_MODE_MIX
	part.merge({"color": color, "origin": point,
		"velocity": options.get("velocity", Vector3.ZERO), "gravity": options.get("gravity", 0.0),
		"rotation": options.get("rotation", Vector3.ZERO), "turn": options.get("turn", Vector3.ZERO),
		"start_scale": options.get("start_scale", Vector3.ONE), "end_scale": options.get("end_scale", Vector3.ONE),
		"delay": options.get("delay", 0.0), "fade_power": options.get("fade_power", 1.3),
		"hold_until": options.get("hold_until", 0.25),
		"fade_in": options.get("fade_in", 0.0), "ease_scale": options.get("ease_scale", true)}, true)
	node.rotation = part.rotation
	node.scale = part.start_scale
	node.visible = float(part.delay) <= 0.0
	effect.part_count = index + 1
	return node

func _material(color: Color, additive: bool = false) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_color = color
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	material.disable_receive_shadows = true
	return material

func _flow_material(color: Color, offset: float = 0.0) -> ShaderMaterial:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://assets/shaders/combat_flow_ribbon.gdshader")
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("offset", offset)
	return material

func _tint_ribbon(material: Material, color: Color, phase: float) -> void:
	if material is ShaderMaterial:
		material.set_shader_parameter("tint", color)
		material.set_shader_parameter("phase", phase)
	else:
		(material as StandardMaterial3D).albedo_color = color

func _flow_part(effect: Dictionary, mesh: Mesh, color: Color, point: Vector3, options: Dictionary = {}) -> MeshInstance3D:
	# Flowing groups use style-specific pools; each part keeps its own uniforms.
	var settings: Dictionary = options.duplicate()
	settings.flowing = visual_style == "fresh_adventure"
	settings.flow_offset = float(effect.part_count) * 0.37
	return _part(effect, mesh, color, point, settings)

func _sword(point: Vector2, direction: Vector2, radius: float, duration: float, color: Color, detailed: bool) -> void:
	var effect: Dictionary = _group(point, duration, -direction.angle() + 0.38, -0.9, "hero_sword" if detailed else "sword")
	var height: float = 0.85 if detailed else 0.65
	var blade: Mesh = _crescent(radius, radius * 0.29, -1.12, 1.0, 28)
	_part(effect, blade, Color(color, 0.88), Vector3(0, height, 0), {"start_scale": Vector3(0.75, 1, 0.75), "end_scale": Vector3(1.1, 1, 1.1), "rotation": Vector3(0, 0, -0.15), "hold_until": 0.6})
	_part(effect, _crescent(radius * 1.01, radius * 0.12, -0.95, 0.9, 24, true), IVORY, Vector3(0, height + 0.015, 0), {"start_scale": Vector3(0.78, 1, 0.78), "end_scale": Vector3(1.1, 1, 1.1), "rotation": Vector3(0, 0, -0.15), "fade_power": 0.85, "hold_until": 0.55})
	if detailed:
		_part(effect, _crescent(radius * 0.88, radius * 0.035, -1.45, 0.7, 22), Color(color, 0.8), Vector3(0, height - 0.08, 0), {"rotation": Vector3(0.08, 0, -0.15), "end_scale": Vector3(1.15, 1, 1.15)})
		_sparks(effect, Vector3(radius * 0.85, height, 0), 6, color, 0.8, 0.065)

func _whirlwind(point: Vector2, radius: float) -> void:
	var effect: Dictionary = _group(point, 0.86, _rng.randf() * TAU, -4.5, "whirlwind_" + visual_style)
	effect.node.name = "Whirlwind"
	for index: int in range(5):
		var phase: float = float(index) * TAU / 5.0
		var height: float = 0.28 + float(index) * 0.33
		var outer: Color = Color(CYAN, 0.96 - float(index) * 0.035)
		var rotation: Vector3 = Vector3(0, phase, 0.07 * float(index - 2))
		var start: Vector3 = Vector3(0.58, 1, 0.58)
		_flow_part(effect, _crescent(radius, 0.64, -1.25, 0.65, 32), outer, Vector3(0, height, 0), {"rotation": rotation, "start_scale": start, "end_scale": Vector3.ONE, "delay": float(index) * 0.035, "fade_power": 1.0, "hold_until": 0.62})
		_part(effect, _crescent(radius, 0.19, -1.18, 0.65, 30, true), Color(IVORY, 1.0), Vector3(0, height + 0.018, 0), {"rotation": rotation, "start_scale": start, "delay": float(index) * 0.035, "fade_power": 0.9, "hold_until": 0.55})
		_flow_part(effect, _crescent(radius * 0.77, 0.11, -1.6, -0.15, 24, true), Color(CYAN, 0.82), Vector3(0, height + 0.16, 0), {"rotation": rotation, "start_scale": Vector3(0.5, 1, 0.5), "end_scale": Vector3.ONE, "hold_until": 0.45})
		var leading: Vector3 = Vector3(cos(0.65 - phase) * radius, height, sin(0.65 - phase) * radius)
		_part(effect, _diamond(0.10, 0.6), IVORY, leading, {"rotation": Vector3(PI * 0.5, phase, 0), "end_scale": Vector3(0.1, 0.25, 0.1), "hold_until": 0.5})
	_part(effect, _crescent(radius, 0.18, 0, TAU, 48), Color(CYAN, 0.65), Vector3(0, 0.06, 0), {"start_scale": Vector3(0.42, 1, 0.42), "end_scale": Vector3.ONE, "hold_until": 0.4})
	for index: int in range(16):
		var angle: float = float(index) * TAU / 16.0
		var offset: Vector3 = Vector3(cos(angle), 0.15, sin(angle)) * radius * 0.62
		_part(effect, _diamond(0.07, 0.48), Color(IVORY, 0.9), offset, {"velocity": Vector3(cos(angle), 0.7, sin(angle)) * minf(0.8, radius * 0.3), "rotation": Vector3(0, -angle, PI * 0.5), "end_scale": Vector3(0.15, 0.2, 0.15), "delay": 0.06})
	_dust(point, radius * 0.92, Color("a8d3c4"), 14)

func _rage(point: Vector2) -> void:
	var effect: Dictionary = _group(point, 0.82, 0.0, 1.6, "rage_" + visual_style)
	for index: int in range(8):
		var angle: float = float(index) * TAU / 8.0
		var start: Vector3 = Vector3(cos(angle) * 0.55, 0.55, sin(angle) * 0.55)
		_part(effect, _diamond(0.17, 1.55), Color("ffce60"), start, {"velocity": Vector3(cos(angle) * 0.6, 1.25, sin(angle) * 0.6), "end_scale": Vector3(0.15, 0.45, 0.15), "rotation": Vector3(0.0, angle, 0.22), "hold_until": 0.35, "fade_power": 1.0})
		_part(effect, _crescent(1.6, 0.24, -0.4, 0.55, 16), Color("fa7240"), Vector3(0, 0.08, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.3, 1, 0.3), "end_scale": Vector3.ONE, "hold_until": 0.35})
	for index: int in range(3):
		_flow_part(effect, _rising_ribbon(0.9, 2.6, index * TAU / 3.0, 0.2), Color("ffe8a0"), Vector3.ZERO, {"start_scale": Vector3(0.5, 0.65, 0.5), "end_scale": Vector3.ONE, "hold_until": 0.35})
	_sparks(effect, Vector3(0, 1.0, 0), 14, IVORY, 1.7, 0.095)

func _buff_burst(point: Vector2, id: String, hit: bool = false) -> void:
	var color: Color = BUFF_COLORS[id]
	var effect: Dictionary = _group(point, 0.32 if hit else 0.7, 0.0, 0.7)
	_sparks(effect, Vector3(0, 1.1, 0), 7 if hit else 12, color.lightened(0.22), 0.9 if hit else 1.4, 0.075)
	if not hit:
		for index: int in range(4):
			var angle: float = index * TAU / 4.0
			_part(effect, _crescent(1.25, 0.18, -0.7, 0.7, 20), Color(color, 0.95), Vector3(0, 0.1, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.35, 1, 0.35), "end_scale": Vector3.ONE, "hold_until": 0.4})
			_part(effect, _rising_ribbon(0.85, 2.3, angle, 0.13), Color(color.lightened(0.3), 0.78), Vector3.ZERO, {"start_scale": Vector3(0.5, 0.65, 0.5), "end_scale": Vector3.ONE, "hold_until": 0.25})
		_part(effect, _crescent(0.95, 0.055, -PI, PI, 48, true), Color(IVORY, 0.95), Vector3(0, 0.13, 0), {"start_scale": Vector3(0.25, 1, 0.25), "end_scale": Vector3(1.3, 1, 1.3), "hold_until": 0.25})

func _blink(origin: Vector2, destination: Vector2, id: String) -> void:
	var color: Color = Color("6deaff") if id == "flash" else (Color("73e6ec") if id == "shadow_step" else Color("ab76ed"))
	var core: Color = Color("ffe29b") if id == "shadow_step" else Color("f0faff")
	var difference: Vector2 = destination - origin
	if difference.length() > 0.05:
		var trail: Dictionary = _group(origin, 0.42, -difference.angle())
		for index: int in range(3):
			_part(trail, _straight_ribbon(difference.length(), 0.1 if index == 1 else 0.035), Color(color, 0.8), Vector3(0, 0.75 + index * 0.22, (index - 1) * 0.22), {"end_scale": Vector3(1, 0.1, 0.1), "hold_until": 0.15})
	for point: Vector2 in [origin, destination]:
		var effect: Dictionary = _group(point, 0.62, 0.0, -0.8 if id == "shadow_step" else 0.8)
		for index: int in range(4):
			var angle: float = index * TAU / 4.0
			_part(effect, _rising_ribbon(0.82, 2.5, angle, 0.18), Color(color, 0.93), Vector3.ZERO, {"start_scale": Vector3(0.35, 0.7, 0.35), "end_scale": Vector3.ONE, "hold_until": 0.25, "fade_power": 1.2})
			_part(effect, _crescent(1.2, 0.16, -0.68, 0.68, 18), Color(core, 0.9), Vector3(0, 0.1, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.25, 1, 0.25), "end_scale": Vector3.ONE, "hold_until": 0.3})
			_part(effect, _diamond(0.11, 1.3), Color(core, 0.96), Vector3(0, 1.05, 0), {"rotation": Vector3(0, angle, PI * 0.25), "end_scale": Vector3(0.15, 1.4, 0.15), "hold_until": 0.16})
		_sparks(effect, Vector3(0, 1.05, 0), 10, color.lightened(0.35), 1.25, 0.085)
		if id == "shadow_step":
			_part(effect, _crescent(1.05, 0.09, -PI, PI, 48, true), Color("ffd579"), Vector3(0, 0.15, 0), {"start_scale": Vector3(0.7, 1, 0.7), "end_scale": Vector3.ONE, "hold_until": 0.4})
	if id == "shadow_veil":
		var smoke: Dictionary = _group(origin, 0.78)
		for index: int in range(7):
			var angle: float = index * TAU / 7.0
			var offset: Vector3 = Vector3(cos(angle) * 0.4, 0.45 + index * 0.12, sin(angle) * 0.4)
			_part(smoke, _dust_mesh(), Color(0.24, 0.1, 0.4, 0.46), offset, {"velocity": Vector3(cos(angle) * 0.35, 0.4, sin(angle) * 0.35), "start_scale": Vector3.ONE * 0.35, "end_scale": Vector3.ONE * 0.75, "hold_until": 0.15})

func _leap_launch(point: Vector2) -> void:
	var effect: Dictionary = _group(point, 0.35)
	for index: int in range(3):
		_part(effect, _rising_ribbon(0.6, 2.1, index * TAU / 3.0, 0.14), Color("d9edff"), Vector3.ZERO, {"start_scale": Vector3(0.5, 0.5, 0.5), "end_scale": Vector3.ONE, "hold_until": 0.25})
	_part(effect, _crescent(0.95, 0.15, -PI, PI, 40), Color("8dbdff"), Vector3(0, 0.08, 0), {"start_scale": Vector3(0.2, 1, 0.2), "end_scale": Vector3.ONE})
	_dust(point, 0.85, Color("c1d9e6"), 9)

func _leap_landing(point: Vector2, radius: float) -> void:
	var effect: Dictionary = _group(point, 0.72)
	for index: int in range(6):
		var angle: float = index * TAU / 6.0
		_part(effect, _crescent(radius, 0.24, -0.5, 0.5, 24), Color("9cc9ff"), Vector3(0, 0.08, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.2, 1, 0.2), "end_scale": Vector3.ONE, "hold_until": 0.35, "fade_power": 1.0})
		_part(effect, _crescent(radius * 0.97, 0.065, -0.48, 0.48, 24, true), Color("f1f6ff"), Vector3(0, 0.12, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.25, 1, 0.25), "end_scale": Vector3.ONE, "hold_until": 0.4})
		_part(effect, _straight_ribbon(radius * 0.94, 0.13), Color("dceaff"), Vector3(0, 0.09, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.3, 1, 0.3), "end_scale": Vector3.ONE, "hold_until": 0.3})
		_part(effect, _diamond(0.12, 0.65), Color("a9b9db"), Vector3(cos(angle) * radius * 0.5, 0.15, sin(angle) * radius * 0.5), {"velocity": Vector3(cos(angle) * 0.4, 0.9, sin(angle) * 0.4), "gravity": 0.9, "rotation": Vector3(0.2, angle, 0.5), "turn": Vector3(1.2, 0.7, 0), "end_scale": Vector3.ONE * 0.35})
	_sparks(effect, Vector3(0, 0.3, 0), 12, Color("eef7ff"), radius * 0.85, 0.09)
	_dust(point, radius * 0.8, Color("b9c7c6"), 12)

func _dash(origin: Vector2, destination: Vector2) -> void:
	var difference: Vector2 = destination - origin
	var length: float = difference.length()
	if length < 0.05:
		return
	var direction: Vector2 = difference / length
	var effect: Dictionary = _group(origin, 0.64, -direction.angle(), 0.0, "flying_kick")
	for index: int in range(7):
		var lateral: float = (float(index) - 3.0) * 0.17
		var y: float = 0.3 + float(index % 3) * 0.36
		var color: Color = Color("83e4ff") if index % 2 == 0 else Color("b0a7ff")
		_part(effect, _straight_ribbon(length * (0.82 + 0.03 * index), 0.075 if index % 2 else 0.13), Color(color, 0.92), Vector3(0, y, lateral), {"end_scale": Vector3(1, 0.15, 0.15), "hold_until": 0.35, "fade_power": 1.1})
		_part(effect, _straight_ribbon(length * 0.75, 0.05), Color(IVORY, 0.98), Vector3(length * 0.2, y + 0.05, lateral), {"end_scale": Vector3(1, 0.1, 0.1), "hold_until": 0.3})
	_dust(origin, 0.7, Color("b9d5db"), 8)
	var impact: Dictionary = _group(destination, 0.65, -direction.angle(), 0.0, "flying_kick_impact")
	for index: int in range(3):
		_part(impact, _crescent(1.15 - index * 0.15, 0.25 - index * 0.05, -1.6, 1.6, 28), Color("e6f5ff") if index == 0 else Color("78d8ff"), Vector3(0, 0.5 + index * 0.35, 0), {"start_scale": Vector3(0.3, 1, 0.3), "end_scale": Vector3.ONE, "rotation": Vector3(0, 0, -0.45), "hold_until": 0.3})
	_sparks(impact, Vector3(0, 0.75, 0), 12, Color("edf9ff"), 1.4, 0.1)
	_dust(destination, 1.1, Color("d4c9b1"), 10)

func _hit(point: Vector2, direction: Vector2, amount: float, hero_source: bool) -> void:
	var effect: Dictionary = _group(point, 0.27, -direction.angle(), 0.0, "hit")
	var power: float = clampf(sqrt(maxf(0.0, amount) / 90.0), 0.65, 1.65)
	var color: Color = GOLD if hero_source else Color("ffb784")
	var center: Vector3 = Vector3(0, 1.0, 0)
	var dimensions: Vector3 = Vector3(0.055, 0.62 * power, 0.055)
	for index: int in range(3):
		_part(effect, _shared_spark_mesh(), Color(IVORY, 0.95), center, {"rotation": Vector3(0.15, float(index) * PI / 3.0, float(index) * PI / 3.0), "start_scale": dimensions * Vector3(0.5, 0.7, 0.5), "end_scale": dimensions * Vector3(0.15, 1.3, 0.15), "fade_power": 0.8})
	_sparks(effect, center, 5 if hero_source else 3, color, 0.6 * power, 0.04)

func _projectile(origin: Vector2, target: Vector2, duration: float, team: int, profession: String = "") -> void:
	var direction: Vector2 = (target - origin).normalized()
	var effect: Dictionary = _group(origin, duration, -direction.angle(), 0.0, "projectile_" + profession)
	effect["type"] = "projectile"
	effect["from"] = Vector3(origin.x, 1.05, origin.y)
	effect["to"] = Vector3(target.x, 1.0, target.y)
	if profession in ["mage", "archer"]:
		effect["profession_id"] = profession
		effect["launch_delay"] = duration * 0.22
		effect["arc"] = 0.04 if profession == "archer" else 0.08
		effect["from"] += Vector3(direction.x, 0.15, direction.y) * 0.45
		effect.node.visible = false
	effect.node.position = effect.from
	if profession == "archer":
		effect.node.name = "HeroArrow"
		var shaft: CylinderMesh
		if _mesh_cache.has("arrow_shaft"):
			shaft = _mesh_cache["arrow_shaft"]
		else:
			shaft = CylinderMesh.new()
			shaft.top_radius = 0.018
			shaft.bottom_radius = 0.018
			shaft.height = 0.72
			shaft.radial_segments = 6
			_cache_mesh("arrow_shaft", shaft)
		_part(effect, shaft, Color("d8ba7c"), Vector3(-0.30, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "hold_until": 0.98})
		_part(effect, _diamond(0.07, 0.24), IVORY, Vector3(0.1, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "hold_until": 0.98})
		for roll: float in [0.0, PI * 0.5]:
			_part(effect, _straight_ribbon(0.19, 0.095), Color("8fd69c"), Vector3(-0.66, 0, 0), {"rotation": Vector3(roll, 0, 0), "hold_until": 0.98})
		_part(effect, _straight_ribbon(0.65, 0.035), Color("c5edb8", 0.55), Vector3(-1.2, 0, 0), {"hold_until": 0.7})
		return
	if profession == "mage":
		effect.node.name = "HeroMagicBolt"
		var orb: SphereMesh
		if _mesh_cache.has("magic_orb"):
			orb = _mesh_cache["magic_orb"]
		else:
			orb = SphereMesh.new()
			orb.radius = 0.13
			orb.height = 0.26
			orb.radial_segments = 12
			orb.rings = 6
			_cache_mesh("magic_orb", orb)
		_part(effect, orb, Color("d9faff"), Vector3.ZERO, {"hold_until": 0.92})
		_part(effect, _diamond(0.24, 0.54), Color("a08bff", 0.6), Vector3(-0.1, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "hold_until": 0.85})
		_part(effect, _straight_ribbon(1.0, 0.15), Color("9586ff", 0.72), Vector3(-1.0, 0, 0), {"hold_until": 0.75})
		_part(effect, _straight_ribbon(0.75, 0.055), Color(CYAN, 0.95), Vector3(-0.75, 0.015, 0), {"hold_until": 0.85})
		return
	var color: Color = Color("ffad78") if team == 1 else CYAN
	_part(effect, _straight_ribbon(0.8, 0.08), Color(color, 0.75), Vector3(-0.8, 0, 0), {"fade_power": 0.1})
	_part(effect, _straight_ribbon(0.55, 0.035), Color(IVORY, 0.98), Vector3(-0.55, 0.012, 0), {"fade_power": 0.1})
	_part(effect, _diamond(0.065, 0.3), IVORY, Vector3.ZERO, {"rotation": Vector3(0, 0, PI * 0.5), "fade_power": 0.1})
	_part(effect, _diamond(0.13, 0.25), Color(color, 0.55), Vector3(-0.04, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "fade_power": 0.1})

func _boss_impact(point: Vector2, radius: float) -> void:
	var effect: Dictionary = _group(point, 0.65, _rng.randf() * TAU, -0.4)
	for index: int in range(6):
		var angle: float = float(index) * TAU / 6.0
		_part(effect, _crescent(radius, 0.18, -0.35, 0.4, 14), Color("ff9b63"), Vector3(0, 0.06, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.4, 1, 0.4), "end_scale": Vector3.ONE})
		_part(effect, _straight_ribbon(radius, 0.07), Color("ffd799"), Vector3(0, 0.08, 0), {"rotation": Vector3(0, angle + 0.15, 0), "start_scale": Vector3(0.4, 1, 0.4), "end_scale": Vector3.ONE})
	_dust(point, radius * 0.85, Color("cdb08b"), 12)

func _dust(point: Vector2, radius: float, color: Color, count: int) -> void:
	var effect: Dictionary = _group(point, 0.65, 0.0, 0.0, "dust_%d" % count)
	for index: int in range(count):
		var angle: float = float(index) * TAU / float(count) + _rng.randf_range(-0.2, 0.2)
		var radial: Vector3 = Vector3(cos(angle), 0, sin(angle))
		var start: Vector3 = radial * radius * 0.35 + Vector3.UP * 0.08
		var tint: Color = color.lightened(_rng.randf_range(0.0, 0.12))
		tint.a = 0.26
		_part(effect, _dust_mesh(), tint, start, {"velocity": radial * radius * 0.55 + Vector3.UP * _rng.randf_range(0.12, 0.4), "start_scale": Vector3.ONE * 0.13, "end_scale": Vector3.ONE * _rng.randf_range(0.28, 0.48), "rotation": Vector3(_rng.randf() * PI, _rng.randf() * PI, _rng.randf() * PI), "turn": Vector3(0.5, 0.8, 0.2), "fade_power": 1.5})

func _sparks(effect: Dictionary, origin: Vector3, count: int, color: Color, spread: float, size: float) -> void:
	for index: int in range(count):
		var angle: float = _rng.randf() * TAU
		var velocity: Vector3 = Vector3(cos(angle), _rng.randf_range(0.15, 0.8), sin(angle)) * _rng.randf_range(spread * 0.4, spread)
		var dimensions: Vector3 = Vector3(size, size * _rng.randf_range(3.0, 5.0), size)
		_part(effect, _shared_spark_mesh(), Color(color, 0.95), origin, {"velocity": velocity, "gravity": 0.35, "rotation": Vector3(_rng.randf() * PI, angle, _rng.randf() * PI), "turn": Vector3(0.4, 1.1, 0.2), "start_scale": dimensions, "end_scale": dimensions * Vector3(0.1, 0.3, 0.1), "fade_power": 0.8})

func _build_buff_aura(id: String) -> Dictionary:
	var node: Node3D = Node3D.new()
	node.name = "BuffAura_" + id
	add_child(node)
	var aura: Dictionary = {"id": id, "node": node, "parts": [], "phase": 0.0, "remaining": -1.0, "shield_ratio": 1.0}
	var color: Color = BUFF_COLORS[id]
	_buff_ground_halo(aura, color, 1.03 if id == "shield" else 0.96)
	match id:
		"shield":
			var shell: SphereMesh = SphereMesh.new()
			shell.radius = 1.08
			shell.height = 2.48
			shell.radial_segments = 24
			shell.rings = 10
			_buff_part(aura, shell, Color(color, 0.17), Vector3(0, 1.1, 0), Vector3.ZERO, "shell")
			for index: int in range(4):
				_buff_part(aura, _crescent(1.09, 0.06, -1.45, 1.45, 28), Color(color.lightened(0.35), 0.88), Vector3(0, 1.1, 0), Vector3(PI / 2.0, float(index) * TAU / 4.0, 0))
				var angle: float = index * TAU / 4.0
				_buff_part(aura, _diamond(0.1, 0.42), Color("d9f6ff"), Vector3(cos(angle) * 1.02, 1.1, sin(angle) * 1.02), Vector3(0, angle, 0), "orbit")
		"empower":
			for index: int in range(6):
				var angle: float = index * TAU / 6.0
				_buff_part(aura, _diamond(0.105, 0.52), Color("fff0b4"), Vector3(cos(angle) * 0.84, 1.25, sin(angle) * 0.84), Vector3(0.12, angle, 0.25), "orbit")
				_buff_part(aura, _crescent(0.9, 0.09, -0.28, 0.5, 16), Color(color, 0.82), Vector3(0, 1.25, 0), Vector3(0, angle, 0), "orbit")
			for index: int in range(3):
				_buff_part(aura, _rising_ribbon(0.7, 1.95, index * TAU / 3.0, 0.11), Color(color, 0.65), Vector3.ZERO, Vector3.ZERO, "orbit")
		"regeneration":
			for index: int in range(6):
				var angle: float = index * TAU / 6.0
				var point: Vector3 = Vector3(cos(angle) * 0.8, 0.25, sin(angle) * 0.8)
				for horizontal: bool in [false, true]:
					var bar: BoxMesh = BoxMesh.new()
					bar.size = Vector3(0.34, 0.1, 0.1) if horizontal else Vector3(0.1, 0.4, 0.1)
					var cross: MeshInstance3D = _buff_part(aura, bar, Color("b5ffd0"), point, Vector3(0, angle, 0), "rise")
					cross.set_meta("seed", float(index) * 0.36)
			for index: int in range(3):
				_buff_part(aura, _rising_ribbon(0.66, 1.8, index * TAU / 3.0, 0.095), Color(color, 0.7), Vector3.ZERO, Vector3.ZERO, "orbit")
		"rapid_strikes":
			for index: int in range(6):
				var height: float = 0.4 + index * 0.26
				var rotation_value: Vector3 = Vector3(0.08, index * TAU / 3.0, 0.08)
				_buff_part(aura, _crescent(0.95, 0.13, -0.9, 0.25, 24), Color(color, 0.9), Vector3(0, height, 0), rotation_value, "streak")
				_buff_part(aura, _crescent(0.96, 0.035, -0.75, 0.25, 24, true), Color("e5ffff"), Vector3(0, height + 0.02, 0), rotation_value, "streak")
		"bloodlust":
			for index: int in range(5):
				var angle: float = index * TAU / 5.0
				_buff_part(aura, _rising_ribbon(0.8, 1.9, angle, 0.15), Color("f15b73", 0.88), Vector3(0, 0.12, 0), Vector3.ZERO, "orbit")
				var droplet: MeshInstance3D = _buff_part(aura, _diamond(0.1, 0.35), Color("ffb4b0"), Vector3(cos(angle) * 0.83, 0.2, sin(angle) * 0.83), Vector3(0, angle, 0.2), "rise")
				droplet.set_meta("seed", index * 0.42)
	return aura

func _buff_ground_halo(aura: Dictionary, color: Color, radius: float) -> void:
	for index: int in range(4):
		var angle: float = index * TAU / 4.0
		var ring: MeshInstance3D = _buff_part(aura, _crescent(radius, 0.11, -0.6, 0.6, 20), Color(color, 0.85), Vector3(0, 0.07, 0), Vector3(0, angle, 0), "ring")
		ring.set_meta("angle", angle)
		_buff_part(aura, _diamond(0.055, 0.23), Color(color.lightened(0.25), 0.9), Vector3(cos(angle) * radius, 0.1, sin(angle) * radius), Vector3(PI * 0.5, angle, 0))

func _buff_part(aura: Dictionary, mesh: Mesh, color: Color, point: Vector3, rotation_value: Vector3, mode: String = "steady") -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	node.rotation = rotation_value
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = _material(color)
	node.material_override = material
	aura.node.add_child(node)
	aura.parts.append({"node": node, "material": material, "color": color, "origin": point, "mode": mode})
	return node

func _animate_buff_aura(aura: Dictionary, delta: float) -> void:
	aura.phase = float(aura.phase) + delta
	var phase: float = float(aura.phase)
	var id: String = str(aura.id)
	var speed: float = 4.8 if id == "rapid_strikes" else (-1.0 if id == "bloodlust" else 0.8)
	if id not in ["shield", "regeneration"]:
		aura.node.rotation.y = phase * speed
	var remaining: float = float(aura.remaining)
	var ending: float = minf(1.0, remaining * 3.0) if remaining >= 0.0 else 1.0
	for index: int in range(aura.parts.size()):
		var part: Dictionary = aura.parts[index]
		var mesh: MeshInstance3D = part.node
		var color: Color = part.color
		var pulse: float = 0.9 + sin(phase * 2.6 + index * 0.8) * 0.1
		mesh.position = part.origin
		if part.mode == "rise":
			var rise: float = fposmod(phase * 0.72 + float(mesh.get_meta("seed", 0.0)), 2.2)
			mesh.position.y = 0.2 + rise
			pulse *= sin(rise / 2.2 * PI)
		elif part.mode == "orbit":
			mesh.position.y += sin(phase * 2.0 + index) * 0.09
		elif part.mode == "ring":
			mesh.rotation.y = float(mesh.get_meta("angle", 0.0)) - phase * 0.7
		elif part.mode == "shell":
			mesh.scale = Vector3.ONE * (1.0 + sin(phase * 1.8) * 0.012)
		if id == "shield":
			pulse *= 0.45 + float(aura.shield_ratio) * 0.55
		color.a *= pulse * ending
		part.material.albedo_color = color

func _build_aura() -> void:
	_aura = Node3D.new()
	_aura.name = "RageAura"
	add_child(_aura)
	for index: int in range(7):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _rising_ribbon(0.86, 2.35, float(index) * TAU / 7.0, 0.17)
		var color: Color = Color("ffd975") if index % 2 == 0 else Color("fa7946")
		color.a = 0.95
		var material: Material = _flow_material(color, float(index) * 0.37) if visual_style == "fresh_adventure" else _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.0})
	for index: int in range(5):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _crescent(1.12, 0.14, -0.5, 0.5, 20)
		node.rotation.y = float(index) * TAU / 5.0
		node.position.y = 0.08
		var color: Color = Color("ffa755")
		color.a = 0.9
		var material: StandardMaterial3D = _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.08})
	for index: int in range(9):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _diamond(0.065, 0.3)
		var angle: float = float(index) * TAU / 9.0
		node.position = Vector3(cos(angle) * 0.95, 0.2, sin(angle) * 0.95)
		var color: Color = Color("ffe6a4")
		var material: StandardMaterial3D = _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.2, "ember": true})

func _crescent(radius: float, thickness: float, start: float, finish: float, segments: int, solid: bool = false) -> ImmediateMesh:
	var key: Array = ["crescent", radius, thickness, start, finish, segments, solid]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(segments):
		var t0: float = float(index) / float(segments)
		var t1: float = float(index + 1) / float(segments)
		var a: float = lerpf(start, finish, t0)
		var b: float = lerpf(start, finish, t1)
		var width0: float = thickness * pow(sin(t0 * PI), 0.65)
		var width1: float = thickness * pow(sin(t1 * PI), 0.65)
		var outside0: Vector3 = Vector3(cos(a), 0, sin(a)) * radius
		var outside1: Vector3 = Vector3(cos(b), 0, sin(b)) * radius
		var inside0: Vector3 = Vector3(cos(a), 0, sin(a)) * (radius - width0)
		var inside1: Vector3 = Vector3(cos(b), 0, sin(b)) * (radius - width1)
		_ribbon_quad(mesh, outside0, outside1, inside1, inside0, t0, t1, Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0 if solid else 0.04))
	mesh.surface_end()
	_cache_mesh(key, mesh)
	return mesh

func _straight_ribbon(length: float, width: float) -> ImmediateMesh:
	var key: Array = ["straight", length, width]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(8):
		var a: float = float(index) / 8.0
		var b: float = float(index + 1) / 8.0
		var wa: float = width * sin(a * PI)
		var wb: float = width * sin(b * PI)
		_quad(mesh, Vector3(a * length, 0, -wa), Vector3(b * length, 0, -wb), Vector3(b * length, 0, wb), Vector3(a * length, 0, wa), Color(1, 1, 1, 0.15 + b * 0.85), Color(1, 1, 1, 0.15 + a * 0.85))
	mesh.surface_end()
	_cache_mesh(key, mesh)
	return mesh

func _rising_ribbon(radius: float, height: float, phase: float, width: float) -> ImmediateMesh:
	var key: Array = ["rising", radius, height, phase, width]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(18):
		var t0: float = float(index) / 18.0
		var t1: float = float(index + 1) / 18.0
		var a: float = phase + t0 * 1.4
		var b: float = phase + t1 * 1.4
		var p0: Vector3 = Vector3(cos(a) * radius, t0 * height + 0.12, sin(a) * radius)
		var p1: Vector3 = Vector3(cos(b) * radius, t1 * height + 0.12, sin(b) * radius)
		var w0: Vector3 = Vector3(-sin(a), 0, cos(a)) * width * sin(t0 * PI)
		var w1: Vector3 = Vector3(-sin(b), 0, cos(b)) * width * sin(t1 * PI)
		_ribbon_quad(mesh, p0 - w0, p1 - w1, p1 + w1, p0 + w0, t0, t1, Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.65))
	mesh.surface_end()
	_cache_mesh(key, mesh)
	return mesh

func _diamond(width: float, height: float) -> ImmediateMesh:
	var key: Array = ["diamond", width, height]
	if _mesh_cache.has(key):
		return _mesh_cache[key]
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip: Vector3 = Vector3.UP * height * 0.5
	var tail: Vector3 = -tip
	var sides: Array[Vector3] = [Vector3(width, 0, 0), Vector3(0, 0, width), Vector3(-width, 0, 0), Vector3(0, 0, -width)]
	for index: int in range(4):
		_triangle(mesh, tip, sides[index], sides[(index + 1) % 4], Color.WHITE)
		_triangle(mesh, tail, sides[(index + 1) % 4], sides[index], Color(1, 1, 1, 0.65))
	mesh.surface_end()
	_cache_mesh(key, mesh)
	return mesh

func _dust_mesh() -> SphereMesh:
	if _shared_dust_mesh != null:
		return _shared_dust_mesh
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.4
	mesh.radial_segments = 6
	mesh.rings = 3
	_shared_dust_mesh = mesh
	return mesh

func _cache_mesh(key: Variant, mesh: Mesh) -> void:
	# Exact immutable parameter keys preserve upgraded radii. Eviction drops
	# only the cache's reference; live effects keep their original geometry.
	if _mesh_cache.size() >= MESH_CACHE_LIMIT:
		_mesh_cache.erase(_mesh_cache.keys()[0])
	_mesh_cache[key] = mesh

func _quad(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, edge: Color, inner: Color) -> void:
	_vertex(mesh, a, edge)
	_vertex(mesh, b, edge)
	_vertex(mesh, c, inner)
	_vertex(mesh, a, edge)
	_vertex(mesh, c, inner)
	_vertex(mesh, d, inner)

func _ribbon_quad(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, t0: float, t1: float, edge: Color, inner: Color) -> void:
	mesh.surface_set_uv(Vector2(t0, 0))
	_vertex(mesh, a, edge)
	mesh.surface_set_uv(Vector2(t1, 0))
	_vertex(mesh, b, edge)
	mesh.surface_set_uv(Vector2(t1, 1))
	_vertex(mesh, c, inner)
	mesh.surface_set_uv(Vector2(t0, 0))
	_vertex(mesh, a, edge)
	mesh.surface_set_uv(Vector2(t1, 1))
	_vertex(mesh, c, inner)
	mesh.surface_set_uv(Vector2(t0, 1))
	_vertex(mesh, d, inner)

func _triangle(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_vertex(mesh, a, color)
	_vertex(mesh, b, color)
	_vertex(mesh, c, color)

func _vertex(mesh: ImmediateMesh, point: Vector3, color: Color) -> void:
	mesh.surface_set_color(color)
	mesh.surface_add_vertex(point)

func _dispose(node: Node) -> void:
	if is_instance_valid(node):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.queue_free()
