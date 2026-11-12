class_name BattleView
extends Node3D
## Snapshot-only unit bodies and telegraphs. Never applies combat effects.

const NUMBER_CAPACITY: int = 128
const NUMBER_DURATION: float = 0.6
const HIT_FLASH_DURATION: float = 0.14
const HIT_MATERIAL_CAPACITY: int = 64
const FEEDBACK_WARMUP_BATCH: int = 4

var bodies: Dictionary = {}
var structures: Dictionary = {}
var _warnings: Node3D
var _effects: Array[Dictionary] = []
var vfx: CombatVfx
var _last_event_id: int = 0
var _reactions: Array[Dictionary] = []
var _hit_flashes: Dictionary = {}
var _active_flashes: Array[Dictionary] = []
var _available_hit_materials: Array[StandardMaterial3D] = []
var _number_pool: Array[Label3D] = []
var _available_numbers: Array[Label3D] = []
var _font: Font = preload("res://assets/fonts/buffsolo_ui_bold.ttf")
var _health_shader: Shader = preload("res://assets/shaders/unit_health_bar.gdshader")
var _aim: Node3D
var _corpses: Array[Dictionary] = []
var visual_style: String = "dark_epic"
var defer_vfx_warmup: bool = false

func _ready() -> void:
	vfx = CombatVfx.new()
	vfx.name = "CombatVfx"
	vfx.visual_style = visual_style
	vfx.defer_initial_warmup = defer_vfx_warmup
	add_child(vfx)
	_warnings = Node3D.new()
	add_child(_warnings)
	_aim = Node3D.new()
	add_child(_aim)
	_warm_number_pool()

func set_visual_style(value: String) -> void:
	visual_style = value
	if is_instance_valid(vfx) and vfx.visual_style != value:
		vfx.clear()
		vfx.visual_style = value
	for body: Node3D in bodies.values():
		var model: KayKitBattleUnit = body.get_node_or_null("Model") as KayKitBattleUnit
		if model == null:
			continue
		model.set_visual_style(value)
		_forget_hit_flash(body)
		_cache_hit_flash(body)
		if model.kind == "boss":
			body.get_node("HealthBar").position.y = _boss_bar_height()
	for corpse: Dictionary in _corpses:
		(corpse.model as KayKitBattleUnit).set_visual_style(value)

func _boss_bar_height() -> float:
	return 4.75 if visual_style == "fresh_adventure" else 3.7

func aim(origin: Vector2, endpoint: Vector2, radius: float, active: bool) -> void:
	for child: Node in _aim.get_children():
		_aim.remove_child(child)
		child.queue_free()
	if not active:
		return
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = maxf(0.05, radius - 0.04)
	ring.outer_radius = maxf(0.1, radius)
	ring.ring_segments = 4
	_mesh(_aim, ring, Vector3(endpoint.x, 0.30, endpoint.y), Color("88ffff"))
	if origin.distance_to(endpoint) > 0.1:
		var line: ImmediateMesh = ImmediateMesh.new()
		line.surface_begin(Mesh.PRIMITIVE_LINES)
		line.surface_add_vertex(Vector3(origin.x, 0.32, origin.y))
		line.surface_add_vertex(Vector3(endpoint.x, 0.32, endpoint.y))
		line.surface_end()
		_mesh(_aim, line, Vector3.ZERO, Color("88ffff"))

func aim_skill(preview: Dictionary, active: bool) -> void:
	aim(Vector2.ZERO, Vector2.ZERO, 0.0, false)
	if not active:
		return
	var origin: Vector2 = preview.get("origin", Vector2.ZERO)
	var endpoint: Vector2 = preview.get("endpoint", preview.get("target_position", origin))
	var direction: Vector2 = preview.get("direction", Vector2.RIGHT)
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	direction = direction.normalized()
	var radius: float = maxf(0.0, float(preview.get("radius", 0.0)))
	var color: Color = Color("93f0ef") if bool(preview.get("valid", true)) else Color("efab8f")
	var shape: String = str(preview.get("shape", "circle"))
	var outline: Array[Vector2] = []
	match shape:
		"line":
			var side: Vector2 = direction.orthogonal() * radius
			outline = [origin - side, endpoint - side, endpoint + side, origin + side]
			_aim_fill(outline, Color(color, 0.12), "AimCorridor")
			_aim_outline(outline, color, true)
			_aim_outline([endpoint - direction * 0.45 - side * 0.65, endpoint, endpoint - direction * 0.45 + side * 0.65], color)
		"cone":
			outline.append(origin)
			var angle: float = deg_to_rad(float(preview.get("angle", 70.0)))
			var length: float = maxf(0.0, float(preview.get("length", radius)))
			for index: int in range(37):
				outline.append(origin + direction.rotated(-angle * 0.5 + angle * index / 36.0) * length)
			_aim_fill(outline, Color(color, 0.13), "AimCone")
			_aim_outline(outline, color, true)
		"chain":
			if bool(preview.get("valid", false)):
				_aim_outline([origin, endpoint], color)
				_aim_circle(endpoint, 0.48, color)
				_aim_circle(endpoint, radius, Color(color, 0.48), true)
			else:
				_aim_circle(origin, float(preview.get("range", 8.0)), Color(color, 0.55), true)
		"ground":
			var disk: Array[Vector2] = []
			for index: int in range(48):
				disk.append(endpoint + Vector2.from_angle(index * TAU / 48.0) * radius)
			_aim_fill(disk, Color(color, 0.10), "AimGround")
			_aim_circle(endpoint, radius, color)
			_aim_outline([origin, endpoint], Color(color, 0.6))
		_:
			aim(origin, endpoint, radius, true)

func _aim_fill(points: Array[Vector2], color: Color, node_name: String) -> void:
	if points.size() < 3:
		return
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(1, points.size() - 1):
		for point: Vector2 in [points[0], points[index], points[index + 1]]:
			mesh.surface_add_vertex(Vector3(point.x, 0.31, point.y))
	mesh.surface_end()
	_mesh(_aim, mesh, Vector3.ZERO, color).name = node_name

func _aim_outline(points: Array[Vector2], color: Color, closed: bool = false) -> void:
	if points.size() < 2:
		return
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for index: int in range(points.size() if closed else points.size() - 1):
		for point: Vector2 in [points[index], points[(index + 1) % points.size()]]:
			mesh.surface_add_vertex(Vector3(point.x, 0.325, point.y))
	mesh.surface_end()
	_mesh(_aim, mesh, Vector3.ZERO, color).name = "AimBoundary"

func _aim_circle(point: Vector2, radius: float, color: Color, dashed: bool = false) -> void:
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINES)
	for index: int in range(64):
		if dashed and index % 4 >= 2:
			continue
		for offset: int in [0, 1]:
			var vertex: Vector2 = point + Vector2.from_angle((index + offset) * TAU / 64.0) * radius
			mesh.surface_add_vertex(Vector3(vertex.x, 0.325, vertex.y))
	mesh.surface_end()
	_mesh(_aim, mesh, Vector3.ZERO, color).name = "AimSearchRadius" if dashed else "AimTarget"

func sync(state: Dictionary) -> void:
	vfx.sync_hero(state.get("hero_position", Vector2.ZERO), float(state.get("rage_left", 0.0)), state.get("active_buffs", {}), float(state.get("hero_hp", 1.0)) > 0.0)
	vfx.sync_mobility(state)
	vfx.sync_damage(state)
	var live: Dictionary = {}
	for unit: Dictionary in state.get("units", []):
		var id: int = unit.id
		if float(unit.hp) <= 0.0:
			continue
		live[id] = true
		if not bodies.has(id):
			bodies[id] = _body(unit)
		var body: Node3D = bodies[id]
		var point: Vector2 = unit.position
		var previous: Vector2 = body.get_meta("last_position", point)
		body.set_meta("last_position", point)
		body.position = Vector3(point.x, 0.24, point.y)
		_sync_stun_marker(body, unit, float(state.get("elapsed", 0.0)))
		_sync_slow_marker(body, unit, float(state.get("elapsed", 0.0)))
		var bar: MeshInstance3D = body.get_node("HealthBar")
		var bar_material: ShaderMaterial = bar.material_override as ShaderMaterial
		bar_material.set_shader_parameter("health_ratio", clampf(float(unit.hp) / maxf(float(unit.max_hp), 1.0), 0.0, 1.0))
		var model: Node3D = body.get_node_or_null("Model")
		if model != null:
			var facing: Vector2 = unit.get("facing", Vector2.RIGHT)
			model.rotation.y = atan2(-facing.x, -facing.y)
			if model is KayKitBattleUnit:
				(model as KayKitBattleUnit).set_moving(previous.distance_to(point) > 0.002)
	for id: int in bodies.keys():
		if not live.has(id):
			_retire_body(bodies[id])
			bodies.erase(id)
	for child: Node in _warnings.get_children():
		_warnings.remove_child(child)
		child.queue_free()
	for warning: Dictionary in state.get("warnings", []):
		_telegraph(warning)

func clear() -> void:
	for structure: FactionStructure in structures.values():
		if is_instance_valid(structure):
			structure.clear_hit()
	structures.clear()
	for body: Node3D in bodies.values():
		_forget_hit_flash(body)
		body.queue_free()
	bodies.clear()
	_hit_flashes.clear()
	_active_flashes.clear()
	for corpse: Dictionary in _corpses:
		corpse.body.queue_free()
	_corpses.clear()
	_last_event_id = 0
	_reactions.clear()
	if vfx != null:
		vfx.clear()
	for child: Node in _warnings.get_children():
		child.queue_free()
	aim(Vector2.ZERO, Vector2.ZERO, 0, false)
	for effect: Dictionary in _effects:
		_release_number(effect.node)
	_effects.clear()

func _sync_stun_marker(body: Node3D, unit: Dictionary, elapsed: float) -> void:
	var marker: Node3D = body.get_node_or_null("StunMarker") as Node3D
	var stunned: bool = float(unit.get("stun_left", 0.0)) > 0.0
	if stunned and marker == null:
		marker = Node3D.new()
		marker.name = "StunMarker"
		marker.position.y = _boss_bar_height() - 0.3 if unit.kind == "boss" else 2.05
		body.add_child(marker)
		for index: int in range(3):
			var star: SphereMesh = SphereMesh.new()
			star.radius = 0.075
			star.height = 0.22
			star.radial_segments = 4
			star.rings = 1
			var angle: float = index * TAU / 3.0
			_mesh(marker, star, Vector3(cos(angle) * 0.32, 0, sin(angle) * 0.32), Color("ffe5a0"))
	if marker != null:
		marker.visible = stunned
		marker.rotation.y = elapsed * 3.5

func _sync_slow_marker(body: Node3D, unit: Dictionary, elapsed: float) -> void:
	var marker: Node3D = body.get_node_or_null("SlowMarker") as Node3D
	var slowed: bool = float(unit.get("slow", 0.0)) > 0.0
	if slowed and marker == null:
		marker = Node3D.new()
		marker.name = "SlowMarker"
		body.add_child(marker)
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 0.32
		ring.outer_radius = 0.38
		ring.rings = 24
		ring.ring_segments = 4
		_mesh(marker, ring, Vector3(0, 0.07, 0), Color(0.65, 0.85, 0.35, 0.7))
		for side: int in [-1, 1]:
			var drop: SphereMesh = SphereMesh.new()
			drop.radius = 0.05
			drop.height = 0.19
			drop.radial_segments = 6
			drop.rings = 2
			_mesh(marker, drop, Vector3(side * 0.28, 0.34, 0), Color(0.72, 0.93, 0.43, 0.8))
	if marker != null:
		marker.visible = slowed
		marker.position.y = sin(elapsed * 4.0) * 0.025

func handle_event(event: Dictionary) -> void:
	var id: int = int(event.get("event_id", 0))
	if id > 0 and id <= _last_event_id:
		return
	_last_event_id = maxi(_last_event_id, id)
	vfx.play(event)
	var target_id: int = int(event.get("target_id", -1))
	if event.kind == "hit":
		var point: Vector2 = event.position
		# The source type travels with the hit: it remains valid even if the
		# attacker dies before the batched presentation consumes this event.
		if float(event.get("amount", 0.0)) > 0.0 and str(event.get("source_kind", "")) not in ["melee", "ranged"]:
			_number(Vector3(point.x, 1.8, point.y), float(event.get("amount", 0.0)), false, target_id)
		if is_instance_valid(structures.get(target_id)):
			structures[target_id].play_hit()
		if bodies.has(target_id):
			_flash_body(bodies[target_id])
	elif event.kind == "heal" and float(event.get("amount", 0.0)) > 0.0:
		var point: Vector2 = event.position
		_number(Vector3(point.x, 1.8, point.y), float(event.amount), true, target_id)
	elif event.kind in ["attack_start", "attack", "action_cancel"]:
		var source_id: int = int(event.get("source_id", -1))
		if bodies.has(source_id):
			var model: Node3D = bodies[source_id].get_node_or_null("Model")
			if model is KayKitBattleUnit:
				match str(event.kind):
					"attack_start":
						(model as KayKitBattleUnit).play_attack(float(event.get("duration", 0.25)))
					"attack":
						(model as KayKitBattleUnit).confirm_attack_impact()
					"action_cancel":
						(model as KayKitBattleUnit).cancel_attack()
			elif model != null and event.kind == "attack":
				_reactions.append({"model": model, "left": 0.25})

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	advance_deaths(delta)
	for i: int in range(_active_flashes.size() - 1, -1, -1):
		var flash: Dictionary = _active_flashes[i]
		flash.left -= delta
		flash.material.albedo_color.a = maxf(0.0, float(flash.left) / HIT_FLASH_DURATION) * 0.65
		if flash.left <= 0.0:
			_clear_hit_overlay(flash)
			_active_flashes.remove_at(i)
	for i: int in range(_reactions.size() - 1, -1, -1):
		var reaction: Dictionary = _reactions[i]
		reaction.left -= delta
		if is_instance_valid(reaction.get("model")):
			reaction.model.rotation.x = sin(clampf(float(reaction.left) / 0.25, 0, 1) * PI) * -0.28
		if reaction.left <= 0.0:
			_reactions.remove_at(i)
	for i: int in range(_effects.size() - 1, -1, -1):
		_effects[i].left -= delta
		if _effects[i].get("float", false):
			_effects[i].node.position.y += delta * 1.2
		if _effects[i].left <= 0.0:
			_release_number(_effects[i].node)
			_effects.remove_at(i)

func _retire_body(body: Node3D) -> void:
	_forget_hit_flash(body)
	var model: Node3D = body.get_node_or_null("Model")
	if model == null:
		# Building geometry belongs to FactionStructure; this node only has its HUD.
		body.queue_free()
		return
	_reactions = _reactions.filter(func(reaction: Dictionary) -> bool:
		return reaction.get("body") != body and reaction.get("model") != model)
	for child: Node3D in body.get_children():
		if child != model:
			child.hide()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = null
	model.rotation.x = 0.0
	if model is KayKitBattleUnit:
		(model as KayKitBattleUnit).play_death()
	if _corpses.size() >= 32:
		_corpses.pop_front().body.queue_free()
	_corpses.append({"body": body, "model": model, "base": model.transform, "clearance": model.get_meta("death_clearance", 0.26), "animated": model is KayKitBattleUnit, "time": 0.0})

func advance_deaths(delta: float) -> void:
	for i: int in range(_corpses.size() - 1, -1, -1):
		var corpse: Dictionary = _corpses[i]
		corpse.time += maxf(0.0, delta)
		if not corpse.animated:
			DeathMotion.apply(corpse.model, corpse.base, corpse.time, corpse.clearance)
		if corpse.time >= DeathMotion.DURATION:
			corpse.body.queue_free()
			_corpses.remove_at(i)

func _cache_hit_flash(body: Node3D) -> void:
	var meshes: Array[MeshInstance3D] = []
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		if mesh.name != "HealthBar":
			meshes.append(mesh)
	var material: StandardMaterial3D
	if _available_hit_materials.is_empty():
		material = StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		material = _available_hit_materials.pop_back()
	material.albedo_color = Color(1.0, 0.88, 0.62, 0.65)
	_hit_flashes[body.get_instance_id()] = {"meshes": meshes, "material": material, "left": 0.0}

func _flash_body(body: Node3D) -> void:
	var flash: Dictionary = _hit_flashes[body.get_instance_id()]
	if float(flash.left) <= 0.0:
		_active_flashes.append(flash)
		for mesh: MeshInstance3D in flash.meshes:
			mesh.material_overlay = flash.material
	# Repeated hits refresh one timer; an earlier hit cannot clear a later overlay.
	flash.left = HIT_FLASH_DURATION
	flash.material.albedo_color.a = 0.65

func _clear_hit_overlay(flash: Dictionary) -> void:
	for mesh: MeshInstance3D in flash.meshes:
		if is_instance_valid(mesh) and mesh.material_overlay == flash.material:
			mesh.material_overlay = null

func _forget_hit_flash(body: Node3D) -> void:
	var key: int = body.get_instance_id()
	if not _hit_flashes.has(key):
		return
	var flash: Dictionary = _hit_flashes[key]
	_clear_hit_overlay(flash)
	_active_flashes.erase(flash)
	_hit_flashes.erase(key)
	# Keep already-used material RIDs alive across deaths, previews and retries.
	# Every live unit still owns its material, so hit fades remain independent.
	if _available_hit_materials.size() < HIT_MATERIAL_CAPACITY:
		_available_hit_materials.append(flash.material)

func warmup_feedback(world_point: Vector3) -> Dictionary:
	# Creating hidden Label3D nodes does not compile their text shaders or upload
	# all digits. Likewise, a cached hit material has never been drawn as an
	# overlay. Submit the actual pooled instances under the opaque loading cover.
	var warmed: Dictionary = {"numbers": 0, "hit_bodies": 0}
	if not is_inside_tree() or not get_tree().paused or not _effects.is_empty() or not _active_flashes.is_empty():
		return warmed
	for offset: int in range(0, _number_pool.size(), FEEDBACK_WARMUP_BATCH):
		var saved: Array[Dictionary] = []
		for index: int in range(offset, mini(offset + FEEDBACK_WARMUP_BATCH, _number_pool.size())):
			var label: Label3D = _number_pool[index]
			saved.append({"node": label, "transform": label.transform, "text": label.text, "visible": label.visible})
			label.text = "+-0123456789"
			label.global_position = world_point + Vector3.UP * 2.0
			label.show()
		await _feedback_draw_frame()
		for state: Dictionary in saved:
			var label: Label3D = state.node
			label.visible = state.visible
			label.transform = state.transform
			label.text = state.text
			warmed.numbers += 1
	var loaded_bodies: Array = bodies.values()
	for offset: int in range(0, loaded_bodies.size(), FEEDBACK_WARMUP_BATCH):
		var saved: Array[Dictionary] = []
		for index: int in range(offset, mini(offset + FEEDBACK_WARMUP_BATCH, loaded_bodies.size())):
			var body: Node3D = loaded_bodies[index]
			var flash: Dictionary = _hit_flashes[body.get_instance_id()]
			var overlays: Array[Material] = []
			for mesh: MeshInstance3D in flash.meshes:
				overlays.append(mesh.material_overlay)
				mesh.material_overlay = flash.material
			saved.append({"node": body, "transform": body.transform, "visible": body.visible, "flash": flash, "overlays": overlays})
			body.global_position = world_point
			body.show()
		await _feedback_draw_frame()
		for state: Dictionary in saved:
			var body: Node3D = state.node
			body.transform = state.transform
			body.visible = state.visible
			for index: int in range(state.flash.meshes.size()):
				(state.flash.meshes[index] as MeshInstance3D).material_overlay = state.overlays[index]
			warmed.hit_bodies += 1
	return warmed

func _feedback_draw_frame() -> void:
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
	else:
		await RenderingServer.frame_post_draw

func _warm_number_pool() -> void:
	for index: int in range(NUMBER_CAPACITY):
		var label: Label3D = _label(self, "-0", Vector3.ZERO, Color("ffe6a0"))
		label.name = "DamageNumber%d" % index
		label.font_size = 42
		label.hide()
		_number_pool.append(label)
		_available_numbers.append(label)

func _release_number(label: Label3D) -> void:
	label.hide()
	_available_numbers.append(label)

func _number(point: Vector3, amount: float, healing: bool = false, target_id: int = -1) -> void:
	var displayed_amount: int = roundi(amount)
	if _available_numbers.is_empty():
		# Only combine at capacity, and only for the same unit and damage/heal type.
		for effect: Dictionary in _effects:
			if effect.target_id == target_id and effect.healing == healing:
				effect.amount += displayed_amount
				effect.node.text = ("+%d" if healing else "-%d") % int(effect.amount)
				effect.node.position = point
				effect.left = NUMBER_DURATION
				return
		# More than 128 distinct simultaneous targets: keep the newest feedback.
		# Never combine damage belonging to different units.
		_release_number(_effects.pop_front().node)
	var label: Label3D = _available_numbers.pop_back()
	var value: String = ("+%d" if healing else "-%d") % displayed_amount
	if label.text != value:
		label.text = value
	label.position = point
	label.modulate = Color("87efac") if healing else Color("ffe6a0")
	label.show()
	_effects.append({"node": label, "left": NUMBER_DURATION, "float": true, "target_id": target_id, "healing": healing, "amount": displayed_amount})

func _body(unit: Dictionary) -> Node3D:
	var node: Node3D = Node3D.new()
	add_child(node)
	var boss: bool = str(unit.kind) == "boss"
	var building: bool = str(unit.kind) in ["tower", "core"]
	var minion: bool = str(unit.kind) in ["melee", "ranged"]
	var color: Color = Color("e27365") if int(unit.team) == 1 else Color("71d8cf")
	if not building:
		var model: KayKitBattleUnit = KayKitBattleUnit.new()
		model.name = "Model"
		model.kind = str(unit.kind)
		model.boss_id = str(unit.get("boss_id", "skeleton_warlord"))
		model.visual_style = visual_style
		node.add_child(model)
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = float(unit.radius)
	ring.outer_radius = float(unit.radius) + 0.045
	ring.ring_segments = 4
	_mesh(node, ring, Vector3(0, 0.02, 0), color)
	var bar: MeshInstance3D = MeshInstance3D.new()
	bar.name = "HealthBar"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(2.0, 0.22) if boss or building else Vector2(1.25, 0.17)
	bar.mesh = quad
	bar.position = Vector3.UP * (_boss_bar_height() if boss else (3.4 if building else 1.7))
	var bar_material: ShaderMaterial = ShaderMaterial.new()
	bar_material.shader = _health_shader
	bar_material.set_shader_parameter("segment_count", 0 if minion else (12 if boss or building else 8))
	bar_material.set_shader_parameter("fill_color", Color("e05b50") if int(unit.team) == 1 else Color("5cd93f"))
	bar.material_override = bar_material
	node.add_child(bar)
	_cache_hit_flash(node)
	return node

func _label(parent: Node, value: String, point: Vector3, color: Color) -> Label3D:
	var label: Label3D = Label3D.new()
	label.text = value
	label.font = _font
	label.font_size = 28
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 8
	label.no_depth_test = true
	label.position = point
	parent.add_child(label)
	return label

func _telegraph(warning: Dictionary) -> void:
	if warning.get("kind", "") == "fan":
		var count: int = int(warning.get("count", 3))
		for index: int in range(count):
			var ray: Dictionary = warning.duplicate()
			ray["kind"] = "cone"
			ray["angle"] = 4.0
			ray["direction"] = Vector2(warning.direction).rotated(deg_to_rad(-25.0 + 50.0 * float(index) / float(count - 1)))
			_telegraph(ray)
		return
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var point: Vector2 = warning.position
	var direction: Vector2 = warning.get("direction", Vector2.RIGHT)
	var angle: float = deg_to_rad(float(warning.get("angle", 360.0))) if warning.get("kind", "circle") == "cone" else TAU
	var start: float = direction.angle() - angle * 0.5
	var radius: float = warning.radius
	for i: int in range(36):
		var a: float = start + angle * float(i) / 36.0
		var b: float = start + angle * float(i + 1) / 36.0
		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_add_vertex(Vector3(cos(a), 0, sin(a)) * radius)
		mesh.surface_add_vertex(Vector3(cos(b), 0, sin(b)) * radius)
	mesh.surface_end()
	_mesh(_warnings, mesh, Vector3(point.x, 0.29, point.y), Color(1.0, 0.24, 0.08, 0.48))

func _mesh(parent: Node, mesh: Mesh, point: Vector3, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	node.material_override = material
	parent.add_child(node)
	return node
