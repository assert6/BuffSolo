class_name BattleView
extends Node3D
## Snapshot-only unit bodies and telegraphs. Never applies combat effects.

var bodies: Dictionary = {}
var structures: Dictionary = {}
var _warnings: Node3D
var _effects: Array[Dictionary] = []
var vfx: CombatVfx
var _last_event_id: int = 0
var _reactions: Array[Dictionary] = []
var _font: Font = preload("res://assets/fonts/buffsolo_ui.ttf")
var _health_shader: Shader = preload("res://assets/shaders/unit_health_bar.gdshader")
var _aim: Node3D
var _corpses: Array[Dictionary] = []

func _ready() -> void:
	vfx = CombatVfx.new()
	vfx.name = "CombatVfx"
	add_child(vfx)
	_warnings = Node3D.new()
	add_child(_warnings)
	_aim = Node3D.new()
	add_child(_aim)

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

func sync(state: Dictionary) -> void:
	vfx.sync_hero(state.get("hero_position", Vector2.ZERO), float(state.get("rage_left", 0.0)))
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
		body.position = Vector3(point.x, 0.24, point.y)
		var bar: MeshInstance3D = body.get_node("HealthBar")
		var bar_material: ShaderMaterial = bar.material_override as ShaderMaterial
		bar_material.set_shader_parameter("health_ratio", clampf(float(unit.hp) / maxf(float(unit.max_hp), 1.0), 0.0, 1.0))
		var model: Node3D = body.get_node_or_null("Model")
		if model != null:
			var facing: Vector2 = unit.get("facing", Vector2.RIGHT)
			model.rotation.y = atan2(-facing.x, -facing.y)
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
		body.queue_free()
	bodies.clear()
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
		effect.node.queue_free()
	_effects.clear()

func handle_event(event: Dictionary) -> void:
	var id: int = int(event.get("event_id", 0))
	if id > 0 and id <= _last_event_id:
		return
	_last_event_id = maxi(_last_event_id, id)
	vfx.play(event)
	var target_id: int = int(event.get("target_id", -1))
	if event.kind == "hit":
		var point: Vector2 = event.position
		_number(Vector3(point.x, 1.8, point.y), float(event.get("amount", 0.0)))
		if is_instance_valid(structures.get(target_id)):
			structures[target_id].play_hit()
		if bodies.has(target_id):
			var body: Node3D = bodies[target_id]
			var flash: StandardMaterial3D = StandardMaterial3D.new()
			flash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flash.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			flash.albedo_color = Color(1.0, 0.88, 0.62, 0.65)
			for mesh: Node in body.find_children("*", "MeshInstance3D", true, false):
				if mesh.name == "HealthBar":
					continue
				mesh.material_overlay = flash
			_reactions.append({"body": body, "material": flash, "left": 0.14})
	elif event.kind == "attack":
		var source_id: int = int(event.get("source_id", -1))
		if bodies.has(source_id):
			var model: Node3D = bodies[source_id].get_node_or_null("Model")
			if model != null:
				_reactions.append({"model": model, "left": 0.25})

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	advance_deaths(delta)
	for i: int in range(_reactions.size() - 1, -1, -1):
		var reaction: Dictionary = _reactions[i]
		reaction.left -= delta
		if reaction.has("material"):
			reaction.material.albedo_color.a = maxf(0.0, float(reaction.left) / 0.14) * 0.65
		elif is_instance_valid(reaction.get("model")):
			reaction.model.rotation.x = sin(clampf(float(reaction.left) / 0.25, 0, 1) * PI) * -0.28
		if reaction.left <= 0.0:
			if reaction.has("body") and is_instance_valid(reaction.body):
				for mesh: Node in reaction.body.find_children("*", "MeshInstance3D", true, false):
					if mesh.material_overlay == reaction.material:
						mesh.material_overlay = null
			_reactions.remove_at(i)
	for i: int in range(_effects.size() - 1, -1, -1):
		_effects[i].left -= delta
		if _effects[i].get("float", false):
			_effects[i].node.position.y += delta * 1.2
		if _effects[i].left <= 0.0:
			_effects[i].node.queue_free()
			_effects.remove_at(i)

func _retire_body(body: Node3D) -> void:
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
	if _corpses.size() >= 32:
		_corpses.pop_front().body.queue_free()
	_corpses.append({"body": body, "model": model, "base": model.transform, "clearance": model.get_meta("death_clearance", 0.26), "time": 0.0})

func advance_deaths(delta: float) -> void:
	for i: int in range(_corpses.size() - 1, -1, -1):
		var corpse: Dictionary = _corpses[i]
		corpse.time += maxf(0.0, delta)
		DeathMotion.apply(corpse.model, corpse.base, corpse.time, corpse.clearance)
		if corpse.time >= DeathMotion.DURATION:
			corpse.body.queue_free()
			_corpses.remove_at(i)

func _number(point: Vector3, amount: float) -> void:
	if _effects.size() > 50:
		return
	var label: Label3D = _label(self, "-%d" % roundi(amount), point, Color("ffe6a0"))
	label.font_size = 42
	_effects.append({"node": label, "left": 0.6, "float": true})

func _body(unit: Dictionary) -> Node3D:
	var node: Node3D = Node3D.new()
	add_child(node)
	var boss: bool = str(unit.kind) == "boss"
	var building: bool = str(unit.kind) in ["tower", "core"]
	var color: Color = Color("e27365") if int(unit.team) == 1 else Color("71d8cf")
	if not building:
		var model: Node3D = Node3D.new()
		model.name = "Model"
		model.set_meta("death_clearance", 0.85 if boss else 0.26)
		node.add_child(model)
		var mesh: CapsuleMesh = CapsuleMesh.new()
		mesh.radius = 0.32 if not boss else 1.0
		mesh.height = 0.95 if not boss else 2.6
		_mesh(model, mesh, Vector3.UP * mesh.height * 0.5, color.darkened(0.15))
		var head: SphereMesh = SphereMesh.new()
		head.radius = 0.24 if not boss else 0.65
		head.height = head.radius * 2.0
		_mesh(model, head, Vector3(0, mesh.height, 0), color.lightened(0.25))
		var weapon: BoxMesh = BoxMesh.new()
		weapon.size = Vector3(0.12, 0.9 if str(unit.kind) == "ranged" else 0.5, 0.12)
		_mesh(model, weapon, Vector3(mesh.radius + 0.12, 0.55, 0), Color("e5d7b6"))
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
	bar.position = Vector3.UP * (3.4 if boss or building else 1.5)
	var bar_material: ShaderMaterial = ShaderMaterial.new()
	bar_material.shader = _health_shader
	bar_material.set_shader_parameter("segment_count", 12 if boss or building else 8)
	bar_material.set_shader_parameter("fill_color", Color("e05b50") if int(unit.team) == 1 else Color("5cd93f"))
	bar.material_override = bar_material
	node.add_child(bar)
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
