class_name FactionStructure
extends Node3D
## A stationary bastion with independently rotating, floating faction crystals.
## Visual only: gameplay positions and blocker radii still come from LaneDefinition.

var friendly: bool = true
var core: bool = false
var dark: bool = false
var rotor: Node3D
var phase: float = 0.0
var _hover_height: float
var _aura: ShaderMaterial
var _aura_mesh: MeshInstance3D
var _light: OmniLight3D
var _stone: StandardMaterial3D
var _edge: StandardMaterial3D
var _metal: StandardMaterial3D
var _energy: StandardMaterial3D
var destroyed: bool = false
var collapse_time: float = 0.0
var _collapse_pivot: Node3D
var _rubble: Node3D
const COLLAPSE_DURATION: float = 1.8
const HIT_DURATION: float = 0.18
const FRESH_AURA_STRENGTH: float = 2.0
var _hit_left: float = 0.0
var _hit_overlay: StandardMaterial3D
var _hit_meshes: Array[MeshInstance3D] = []

func _ready() -> void:
	dark = dark and "dark_epic" in BuildConfig.VISUAL_STYLES
	var color: Color = FactionColors.color_for(friendly)
	_stone = _material(Color("343e49") if dark else Color("80949a"))
	_edge = _material(Color("63717b") if dark else Color("c3cfca"))
	_metal = _material(Color("967548") if dark else Color("c3a76a"), 0.5)
	_energy = _material(color, 0.24)
	_energy.emission_enabled = true
	_energy.emission = color
	_energy.emission_energy_multiplier = 0.42
	if core:
		_build_core()
	else:
		_build_tower()
	rotor = Node3D.new()
	rotor.name = "CrystalRotor"
	_hover_height = 3.22 if core else (3.00 if dark else 3.50)
	rotor.position.y = _hover_height
	rotor.rotation.y = PI / 4.0
	add_child(rotor)
	if core:
		_diamond(rotor, Vector3.ZERO, 0.58, 1.95)
		for i: int in range(4):
			var angle: float = i * PI * 0.5
			var shard: Node3D = Node3D.new()
			rotor.add_child(shard)
			shard.position = Vector3(cos(angle) * 0.76, -0.12, sin(angle) * 0.76)
			shard.rotation.z = sin(angle) * 0.24
			shard.rotation.x = cos(angle) * 0.24
			_diamond(shard, Vector3.ZERO, 0.17, 0.72)
	else:
		_build_tower_crystal()
	_build_light(color)
	_hit_overlay = StandardMaterial3D.new()
	_hit_overlay.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hit_overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_hit_overlay.albedo_color = Color(1.0, 0.88, 0.62, 0.0)
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if mesh.name != "CrystalAura":
			_hit_meshes.append(mesh)

func play_hit() -> void:
	if destroyed:
		return
	# Refresh one material per building; simultaneous hits never stack overlays.
	_hit_left = HIT_DURATION
	_hit_overlay.albedo_color.a = 0.62
	for mesh: MeshInstance3D in _hit_meshes:
		mesh.material_overlay = _hit_overlay

func clear_hit() -> void:
	_hit_left = 0.0
	for mesh: MeshInstance3D in _hit_meshes:
		if mesh.material_overlay == _hit_overlay:
			mesh.material_overlay = null
	if _hit_overlay != null:
		_hit_overlay.albedo_color.a = 0.0

func _build_core() -> void:
	# Broad low foundation, recessed energy chamber and four sculpted buttresses.
	_cylinder(self, 1.38, 1.50, 0.22, Vector3(0, 0.15, 0), _stone, 12)
	_cylinder(self, 1.37, 1.40, 0.09, Vector3(0, 0.31, 0), _metal, 12)
	_cylinder(self, 1.13, 1.30, 0.28, Vector3(0, 0.49, 0), _edge, 12)
	_cylinder(self, 0.96, 1.10, 0.65, Vector3(0, 0.94, 0), _stone, 12)
	_cylinder(self, 1.10, 0.98, 0.16, Vector3(0, 1.32, 0), _metal, 12)
	_cylinder(self, 0.91, 1.03, 0.16, Vector3(0, 1.48, 0), _edge, 12)
	_cylinder(self, 0.77, 0.77, 0.045, Vector3(0, 1.58, 0), _energy, 12)
	_cylinder(self, 0.35, 0.55, 0.34, Vector3(0, 1.77, 0), _metal, 8)
	_cylinder(self, 0.19, 0.30, 0.27, Vector3(0, 1.99, 0), _energy, 8)
	for i: int in range(4):
		var wing: Node3D = Node3D.new()
		wing.name = "BastionWing%d" % i
		wing.rotation.y = i * PI * 0.5 + PI * 0.25
		add_child(wing)
		_profile(wing, PackedVector2Array([Vector2(0.78, 0.35), Vector2(1.44, 0.37), Vector2(1.47, 1.34), Vector2(1.35, 2.67), Vector2(1.05, 3.34), Vector2(0.94, 2.93), Vector2(1.05, 1.65), Vector2(0.62, 0.90)]), 0.30, _stone)
		_profile(wing, PackedVector2Array([Vector2(1.12, 1.38), Vector2(1.40, 1.47), Vector2(1.30, 2.65), Vector2(1.05, 3.34), Vector2(1.04, 2.90)]), 0.32, _edge)
		_profile(wing, PackedVector2Array([Vector2(1.36, 0.46), Vector2(1.47, 0.46), Vector2(1.45, 1.35), Vector2(1.32, 1.60)]), 0.34, _metal)
		_box(wing, Vector3(0.045, 0.41, 0.33), Vector3(1.0, 1.06, 0), _energy)
	for i: int in range(8):
		var angle: float = i * TAU / 8.0
		var block: MeshInstance3D = _box(self, Vector3(0.12, 0.30, 0.27), Vector3(cos(angle) * 1.15, 0.55, sin(angle) * 1.15), _metal)
		block.rotation.y = -angle

func _build_tower() -> void:
	if dark:
		var model: Node3D = load("res://assets/styles/dark_epic/tower.glb").instantiate() as Node3D
		model.name = "TowerBody"
		add_child(model)
		# The GLB merges its runes and top crystal: keep the static body, replace energy parts.
		for part: Node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh_instance: MeshInstance3D = part as MeshInstance3D
			var body: ArrayMesh = ArrayMesh.new()
			for surface: int in range(mesh_instance.mesh.get_surface_count()):
				var material: Material = mesh_instance.get_active_material(surface)
				if material.resource_name != "rune":
					body.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, mesh_instance.mesh.surface_get_arrays(surface))
					body.surface_set_material(body.get_surface_count() - 1, material)
			if body.get_surface_count() == 0:
				mesh_instance.hide()
			else:
				mesh_instance.mesh = body
	else:
		# Original pale stone tower and four battlements beneath the floating cube.
		_cylinder(self, 1.15, 1.265, 0.28, Vector3(0, 0.16, 0), _material(Color("7d897e")), 8)
		_cylinder(self, 0.9775, 1.15, 0.25, Vector3(0, 0.41, 0), _material(Color("b8bdab")), 8)
		_cylinder(self, 0.45, 0.72, 1.9, Vector3(0, 1.41, 0), _material(Color("909f94")), 8)
		_cylinder(self, 0.80, 0.63, 0.23, Vector3(0, 2.40, 0), _material(Color("bdc7b5")), 8)
		for angle: float in [0.0, PI / 2.0, PI, PI * 1.5]:
			_box(self, Vector3(0.26, 0.58, 0.26), Vector3(cos(angle) * 0.66, 2.61, sin(angle) * 0.66), _material(Color("667f78")))
	if dark:
		for i: int in range(4):
			var angle: float = i * PI / 2.0 + PI / 4.0
			_box(self, Vector3(0.035, 0.38, 0.035), Vector3(cos(angle) * 0.63, 1.42, sin(angle) * 0.63), _energy)

func _build_tower_crystal() -> void:
	# An upright cube; only its parent's vertical axis rotates.
	_box(rotor, Vector3.ONE * 0.70, Vector3.ZERO, _energy)

func _build_light(color: Color) -> void:
	_light = OmniLight3D.new()
	_light.name = "CrystalLight"
	_light.light_color = color
	_light.light_energy = 1.0 if core else 0.55
	_light.omni_range = 3.5 if core else 2.2
	_light.omni_attenuation = 1.8
	_light.position.y = _hover_height - 0.3
	_light.shadow_enabled = false
	add_child(_light)
	var glow: MeshInstance3D = MeshInstance3D.new()
	glow.name = "CrystalAura"
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * ((3.8 if core else 2.1) if dark else (4.6 if core else 2.6))
	glow.mesh = quad
	glow.position.y = _hover_height
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura = ShaderMaterial.new()
	_aura.shader = preload("res://assets/shaders/crystal_aura.gdshader") if dark else preload("res://assets/shaders/crystal_aura_layered.gdshader")
	_aura.set_shader_parameter("tint", color)
	if not dark:
		_aura.set_shader_parameter("tint", color.lightened(0.16))
		_aura.set_shader_parameter("strength", FRESH_AURA_STRENGTH)
	glow.material_override = _aura
	_aura_mesh = glow
	add_child(glow)

func _process(delta: float) -> void:
	if get_tree().paused:
		return
	if destroyed:
		advance_collapse(delta)
		return
	if _hit_left > 0.0:
		_hit_left = maxf(0.0, _hit_left - delta)
		_hit_overlay.albedo_color.a = 0.62 * pow(_hit_left / HIT_DURATION, 2.0)
		if _hit_left <= 0.0:
			clear_hit()
	phase = fmod(phase + delta, TAU * 30.0)
	rotor.rotation.y = fmod(rotor.rotation.y + delta * (0.30 if core else 0.48), TAU)
	rotor.position.y = _hover_height + (sin(phase * 1.6) * 0.07 if core else 0.0)
	_aura.set_shader_parameter("strength", (0.18 if dark else FRESH_AURA_STRENGTH) + sin(phase * 1.6) * (0.025 if dark else 0.12))
	if not dark:
		_aura.set_shader_parameter("phase", phase)
		_aura_mesh.position.y = rotor.position.y

func set_alive(alive: bool, animate: bool = true) -> void:
	if alive == not destroyed:
		return
	clear_hit()
	destroyed = not alive
	if alive:
		_collapse_pivot.transform = Transform3D.IDENTITY
		for child: Node in _collapse_pivot.get_children():
			child.reparent(self)
		remove_child(_collapse_pivot)
		remove_child(_rubble)
		_collapse_pivot.queue_free()
		_rubble.queue_free()
		_light.light_energy = 1.0 if core else 0.55
		if not dark:
			_aura.set_shader_parameter("strength", FRESH_AURA_STRENGTH + sin(phase * 1.6) * 0.12)
		show()
		return
	collapse_time = 0.0 if animate else COLLAPSE_DURATION
	_collapse_pivot = Node3D.new()
	_collapse_pivot.name = "CollapsePivot"
	var parts: Array[Node] = get_children()
	add_child(_collapse_pivot)
	for child: Node in parts:
		child.reparent(_collapse_pivot)
	_rubble = Node3D.new()
	_rubble.name = "CollapseRubble"
	add_child(_rubble)
	for i: int in range(6):
		var size: float = 0.20 + float(i % 3) * 0.07
		_box(_rubble, Vector3.ONE * size, Vector3.ZERO, _stone)
	advance_collapse(0.0)

func advance_collapse(delta: float) -> void:
	if not destroyed:
		return
	collapse_time = minf(COLLAPSE_DURATION, collapse_time + maxf(0.0, delta))
	var fall: float = smoothstep(0.10, 0.90, collapse_time)
	var sink: float = smoothstep(1.25, COLLAPSE_DURATION, collapse_time)
	# Tilt and compress the upper mass into the foundation; no physics debris or blockers.
	_collapse_pivot.rotation.z = (0.8 if friendly else -0.8) * fall
	_collapse_pivot.position.y = -0.55 * fall - 3.0 * sink
	_collapse_pivot.scale.y = lerpf(1.0, 0.65, fall)
	_light.light_energy = (1.0 if core else 0.55) * (1.0 - fall)
	_aura.set_shader_parameter("strength", (0.18 if dark else FRESH_AURA_STRENGTH) * (1.0 - fall))
	var scatter: float = smoothstep(0.18, 1.05, collapse_time)
	for i: int in range(_rubble.get_child_count()):
		var stone: Node3D = _rubble.get_child(i)
		var angle: float = float(i) * TAU / 6.0 + 0.25
		var radius: float = scatter * (0.9 + float(i % 3) * 0.22)
		stone.visible = collapse_time >= 0.18
		stone.position = Vector3(cos(angle) * radius, lerpf(2.1, 0.18, scatter) + sin(scatter * PI) * 0.45 - sink * 0.6, sin(angle) * radius)
		stone.rotation = Vector3(scatter * (i + 1), angle, scatter * 2.5)
	visible = collapse_time < COLLAPSE_DURATION

func _diamond(parent: Node3D, point: Vector3, radius: float, height: float) -> void:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(6):
		var a: float = i * TAU / 6.0
		var b: float = (i + 1) * TAU / 6.0
		var p: Vector3 = Vector3(cos(a) * radius, -height * 0.1, sin(a) * radius)
		var q: Vector3 = Vector3(cos(b) * radius, -height * 0.1, sin(b) * radius)
		_triangle(surface, Vector3.UP * height * 0.5, q, p)
		_triangle(surface, Vector3.DOWN * height * 0.5, p, q)
	_mesh(parent, surface.commit(), point, _energy)

func _material(color: Color, roughness: float = 0.85) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _cylinder(parent: Node3D, top: float, bottom: float, height: float, point: Vector3, material: Material, sides: int) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = sides
	return _mesh(parent, mesh, point, material)

func _box(parent: Node3D, size: Vector3, point: Vector3, material: Material) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return _mesh(parent, mesh, point, material)

func _mesh(parent: Node3D, mesh: Mesh, point: Vector3, material: Material) -> MeshInstance3D:
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = point
	instance.material_override = material
	parent.add_child(instance)
	return instance

func _profile(parent: Node3D, outline: PackedVector2Array, thickness: float, material: Material) -> void:
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for side: float in [-1.0, 1.0]:
		for i: int in range(0, indices.size(), 3):
			var triangle: Array[Vector3] = []
			for j: int in range(3):
				var p: Vector2 = outline[indices[i + j]]
				triangle.append(Vector3(p.x, p.y, side * thickness * 0.5))
			if side < 0.0:
				triangle.reverse()
			_triangle(surface, triangle[0], triangle[1], triangle[2])
	for i: int in range(outline.size()):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var p: Vector3 = Vector3(a.x, a.y, -thickness * 0.5)
		var q: Vector3 = Vector3(b.x, b.y, -thickness * 0.5)
		var r: Vector3 = Vector3(b.x, b.y, thickness * 0.5)
		var s: Vector3 = Vector3(a.x, a.y, thickness * 0.5)
		_triangle(surface, p, q, r)
		_triangle(surface, p, r, s)
	_mesh(parent, surface.commit(), Vector3.ZERO, material)

func _triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal: Vector3 = (b - a).cross(c - a).normalized()
	for point: Vector3 in [a, c, b]:
		surface.set_normal(normal)
		surface.add_vertex(point)
