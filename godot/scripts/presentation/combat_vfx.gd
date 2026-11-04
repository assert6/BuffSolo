class_name CombatVfx
extends Node3D
## Presentation-only, seekable lightweight ribbons and sparks for Compatibility.
## All randomness is local. Nothing here queries or mutates the combat simulation.

const GROUND: float = 0.27
const MAX_EFFECTS: int = 64
const IVORY: Color = Color("fff8dc")
const GOLD: Color = Color("ffbc4c")
const CYAN: Color = Color("69e9ed")

var _effects: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _aura: Node3D
var _aura_parts: Array[Dictionary] = []
var _aura_phase: float = 0.0
var _rage_left: float = 0.0
var _hero_position: Vector2 = Vector2.ZERO

func _init() -> void:
	_rng.seed = 83017

func active_count() -> int:
	return _effects.size() + (1 if is_instance_valid(_aura) and _aura.visible else 0)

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
	if kind == "hit":
		_hit(event.get("impact_position", point), direction, float(event.get("amount", 0.0)), int(event.get("source_id", -1)) == 0)
		return
	if kind == "death":
		var hero_died: bool = int(event.get("target_id", -1)) == 0
		if hero_died:
			_clear_hero_projectiles()
		_dust(point, 1.1 if hero_died else 0.7, Color("b6c4b8"), 9)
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
			"whirlwind": _whirlwind(point, maxf(1.0, float(event.get("radius", 2.5))))
			"rage": _rage(point)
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
			_dispose(_effects[index].node)
			_effects.remove_at(index)

func sync_hero(position: Vector2, rage_left: float) -> void:
	_hero_position = position
	_rage_left = maxf(0.0, rage_left)
	if _rage_left > 0.0 and not is_instance_valid(_aura):
		_build_aura()
	if is_instance_valid(_aura):
		_aura.visible = _rage_left > 0.0
		_aura.position = Vector3(position.x, GROUND, position.y)

func clear() -> void:
	for effect: Dictionary in _effects:
		_dispose(effect.node)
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
	if delta <= 0.0:
		return
	for index: int in range(_effects.size() - 1, -1, -1):
		var effect: Dictionary = _effects[index]
		effect.age = float(effect.age) + delta
		var t: float = clampf(float(effect.age) / float(effect.duration), 0.0, 1.0)
		if t >= 1.0:
			_dispose(effect.node)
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
		for part: Dictionary in effect.parts:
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
			part.material.albedo_color = color
	if is_instance_valid(_aura) and _aura.visible:
		_aura_phase += delta
		_aura.rotation.y = _aura_phase * 0.65
		for index: int in range(_aura_parts.size()):
			var part: Dictionary = _aura_parts[index]
			var phase: float = _aura_phase * 2.2 + float(index) * 1.7
			part.node.position.y = float(part.height) + sin(phase) * 0.06
			if bool(part.get("ember", false)):
				part.node.position.y = 0.15 + fposmod(_aura_phase * 0.8 + float(index) * 0.23, 1.4)
			var color: Color = part.color
			color.a *= (0.72 + sin(phase) * 0.16) * minf(1.0, _rage_left * 3.0)
			part.material.albedo_color = color

func _group(point: Vector2, duration: float, yaw: float = 0.0, spin: float = 0.0) -> Dictionary:
	while _effects.size() >= MAX_EFFECTS:
		_dispose(_effects[0].node)
		_effects.remove_at(0)
	var node: Node3D = Node3D.new()
	node.name = "CombatEffect"
	node.position = Vector3(point.x, GROUND, point.y)
	node.rotation.y = yaw
	add_child(node)
	var effect: Dictionary = {"node": node, "parts": [], "duration": duration, "age": 0.0, "yaw": yaw, "spin": spin}
	_effects.append(effect)
	return effect

func _part(effect: Dictionary, mesh: Mesh, color: Color, point: Vector3 = Vector3.ZERO, options: Dictionary = {}) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = point
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material: StandardMaterial3D = _material(color, bool(options.get("additive", false)))
	node.material_override = material
	effect.node.add_child(node)
	var part: Dictionary = {"node": node, "material": material, "color": color, "origin": point,
		"velocity": options.get("velocity", Vector3.ZERO), "gravity": options.get("gravity", 0.0),
		"rotation": options.get("rotation", Vector3.ZERO), "turn": options.get("turn", Vector3.ZERO),
		"start_scale": options.get("start_scale", Vector3.ONE), "end_scale": options.get("end_scale", Vector3.ONE),
		"delay": options.get("delay", 0.0), "fade_power": options.get("fade_power", 1.3),
		"hold_until": options.get("hold_until", 0.25),
		"fade_in": options.get("fade_in", 0.0), "ease_scale": options.get("ease_scale", true)}
	node.rotation = part.rotation
	node.scale = part.start_scale
	effect.parts.append(part)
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

func _sword(point: Vector2, direction: Vector2, radius: float, duration: float, color: Color, detailed: bool) -> void:
	var effect: Dictionary = _group(point, duration, -direction.angle() + 0.38, -0.9)
	var height: float = 0.85 if detailed else 0.65
	var blade: Mesh = _crescent(radius, radius * 0.29, -1.12, 1.0, 28)
	_part(effect, blade, Color(color, 0.88), Vector3(0, height, 0), {"start_scale": Vector3(0.75, 1, 0.75), "end_scale": Vector3(1.1, 1, 1.1), "rotation": Vector3(0, 0, -0.15), "hold_until": 0.6})
	_part(effect, _crescent(radius * 1.01, radius * 0.12, -0.95, 0.9, 24, true), IVORY, Vector3(0, height + 0.015, 0), {"start_scale": Vector3(0.78, 1, 0.78), "end_scale": Vector3(1.1, 1, 1.1), "rotation": Vector3(0, 0, -0.15), "fade_power": 0.85, "hold_until": 0.55})
	if detailed:
		_part(effect, _crescent(radius * 0.88, radius * 0.035, -1.45, 0.7, 22), Color(color, 0.8), Vector3(0, height - 0.08, 0), {"rotation": Vector3(0.08, 0, -0.15), "end_scale": Vector3(1.15, 1, 1.15)})
		_sparks(effect, Vector3(radius * 0.85, height, 0), 6, color, 0.8, 0.065)

func _whirlwind(point: Vector2, radius: float) -> void:
	var effect: Dictionary = _group(point, 0.58, _rng.randf() * TAU, -2.6)
	for index: int in range(3):
		var phase: float = float(index) * TAU / 3.0
		var height: float = 0.38 + float(index) * 0.34
		var outer: Color = Color(CYAN, 0.94 - float(index) * 0.04)
		var rotation: Vector3 = Vector3(0, phase, 0.12 * float(index - 1))
		var start: Vector3 = Vector3(0.68, 1, 0.68)
		_part(effect, _crescent(radius, 0.43, -0.95, 0.45, 28), outer, Vector3(0, height, 0), {"rotation": rotation, "start_scale": start, "end_scale": Vector3.ONE, "delay": float(index) * 0.045, "fade_power": 1.0, "hold_until": 0.6})
		_part(effect, _crescent(radius + 0.015, 0.14, -0.88, 0.45, 28, true), Color(IVORY, 1.0), Vector3(0, height + 0.012, 0), {"rotation": rotation, "start_scale": start, "delay": float(index) * 0.045, "fade_power": 0.9, "hold_until": 0.55})
		_part(effect, _crescent(radius * 0.77, 0.065, -1.45, -0.15, 20, true), Color(CYAN, 0.72), Vector3(0, height + 0.18, 0), {"rotation": rotation, "start_scale": Vector3(0.6, 1, 0.6), "end_scale": Vector3(1.1, 1, 1.1), "hold_until": 0.45})
		var leading: Vector3 = Vector3(cos(0.45 - phase) * radius, height, sin(0.45 - phase) * radius)
		_part(effect, _diamond(0.08, 0.4), IVORY, leading, {"rotation": Vector3(PI * 0.5, phase, 0), "end_scale": Vector3(0.1, 0.25, 0.1), "hold_until": 0.5})
	for index: int in range(10):
		var angle: float = float(index) * TAU / 10.0
		var offset: Vector3 = Vector3(cos(angle), 0.15, sin(angle)) * radius * 0.62
		_part(effect, _diamond(0.045, 0.34), Color(IVORY, 0.8), offset, {"velocity": Vector3(cos(angle), 0.3, sin(angle)) * 0.65, "rotation": Vector3(0, -angle, PI * 0.5), "end_scale": Vector3(0.15, 0.2, 0.15), "delay": 0.06})
	_dust(point, radius * 0.85, Color("a8d3c4"), 10)

func _rage(point: Vector2) -> void:
	var effect: Dictionary = _group(point, 0.68, 0.0, 1.2)
	for index: int in range(6):
		var angle: float = float(index) * TAU / 6.0
		var start: Vector3 = Vector3(cos(angle) * 0.4, 0.45, sin(angle) * 0.4)
		_part(effect, _diamond(0.105, 0.95), Color("ffca62"), start, {"velocity": Vector3(cos(angle) * 0.38, 0.9, sin(angle) * 0.38), "end_scale": Vector3(0.1, 0.25, 0.1), "rotation": Vector3(0.0, angle, 0.14), "fade_power": 1.0})
		_part(effect, _crescent(1.0, 0.15, -0.4, 0.5, 12), Color("ed684b"), Vector3(0, 0.08, 0), {"rotation": Vector3(0, angle, 0), "start_scale": Vector3(0.45, 1, 0.45), "end_scale": Vector3(1.55, 1, 1.55)})
	_sparks(effect, Vector3(0, 0.75, 0), 10, GOLD, 1.1, 0.065)

func _dash(origin: Vector2, destination: Vector2) -> void:
	var difference: Vector2 = destination - origin
	var length: float = difference.length()
	if length < 0.05:
		return
	var direction: Vector2 = difference / length
	var effect: Dictionary = _group(origin, 0.4, -direction.angle())
	for index: int in range(5):
		var lateral: float = (float(index) - 2.0) * 0.2
		var y: float = 0.32 + float(index % 3) * 0.25
		var color: Color = Color("c8edff") if index % 2 == 0 else Color("efc9ff")
		_part(effect, _straight_ribbon(length * (0.86 + 0.04 * index), 0.045 if index % 2 else 0.09), Color(color, 0.82), Vector3(0, y, lateral), {"end_scale": Vector3(1, 0.15, 0.15), "fade_power": 1.25})
		_part(effect, _straight_ribbon(length * 0.7, 0.025), Color(IVORY, 0.85), Vector3(length * 0.2, y + 0.06, lateral), {"end_scale": Vector3(1, 0.1, 0.1)})
	_dust(origin, 0.5, Color("b9d5db"), 5)
	var impact: Dictionary = _group(destination, 0.46, -direction.angle())
	_part(impact, _crescent(0.9, 0.18, -1.5, 1.5, 24), Color("cdeaff"), Vector3(0, 0.65, 0), {"start_scale": Vector3(0.35, 1, 0.35), "end_scale": Vector3(1.3, 1, 1.3), "rotation": Vector3(0, 0, -0.45)})
	_sparks(impact, Vector3(0, 0.6, 0), 8, Color("dbeeff"), 1.15, 0.07)
	_dust(destination, 0.9, Color("d4c9b1"), 8)

func _hit(point: Vector2, direction: Vector2, amount: float, hero_source: bool) -> void:
	var effect: Dictionary = _group(point, 0.27, -direction.angle())
	var power: float = clampf(sqrt(maxf(0.0, amount) / 90.0), 0.65, 1.65)
	var color: Color = GOLD if hero_source else Color("ffb784")
	var center: Vector3 = Vector3(0, 1.0, 0)
	for index: int in range(3):
		_part(effect, _diamond(0.055, 0.62 * power), Color(IVORY, 0.95), center, {"rotation": Vector3(0.15, float(index) * PI / 3.0, float(index) * PI / 3.0), "start_scale": Vector3(0.5, 0.7, 0.5), "end_scale": Vector3(0.15, 1.3, 0.15), "fade_power": 0.8})
	_sparks(effect, center, 5 if hero_source else 3, color, 0.6 * power, 0.04)

func _projectile(origin: Vector2, target: Vector2, duration: float, team: int, profession: String = "") -> void:
	var direction: Vector2 = (target - origin).normalized()
	var effect: Dictionary = _group(origin, duration, -direction.angle())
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
		var shaft: CylinderMesh = CylinderMesh.new()
		shaft.top_radius = 0.018
		shaft.bottom_radius = 0.018
		shaft.height = 0.72
		shaft.radial_segments = 6
		_part(effect, shaft, Color("d8ba7c"), Vector3(-0.30, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "hold_until": 0.98})
		_part(effect, _diamond(0.07, 0.24), IVORY, Vector3(0.1, 0, 0), {"rotation": Vector3(0, 0, PI * 0.5), "hold_until": 0.98})
		for roll: float in [0.0, PI * 0.5]:
			_part(effect, _straight_ribbon(0.19, 0.095), Color("8fd69c"), Vector3(-0.66, 0, 0), {"rotation": Vector3(roll, 0, 0), "hold_until": 0.98})
		_part(effect, _straight_ribbon(0.65, 0.035), Color("c5edb8", 0.55), Vector3(-1.2, 0, 0), {"hold_until": 0.7})
		return
	if profession == "mage":
		effect.node.name = "HeroMagicBolt"
		var orb: SphereMesh = SphereMesh.new()
		orb.radius = 0.13
		orb.height = 0.26
		orb.radial_segments = 12
		orb.rings = 6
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
	var effect: Dictionary = _group(point, 0.65)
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
		_part(effect, _diamond(size, size * _rng.randf_range(3.0, 5.0)), Color(color, 0.95), origin, {"velocity": velocity, "gravity": 0.35, "rotation": Vector3(_rng.randf() * PI, angle, _rng.randf() * PI), "turn": Vector3(0.4, 1.1, 0.2), "end_scale": Vector3(0.1, 0.3, 0.1), "fade_power": 0.8})

func _build_aura() -> void:
	_aura = Node3D.new()
	_aura.name = "RageAura"
	add_child(_aura)
	for index: int in range(5):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _rising_ribbon(0.62, 1.65, float(index) * TAU / 5.0, 0.09)
		var color: Color = Color("ffcc6a") if index % 2 == 0 else Color("f27851")
		color.a = 0.9
		var material: StandardMaterial3D = _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.0})
	for index: int in range(3):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _crescent(0.7, 0.055, -0.6, 0.6, 16)
		node.rotation.y = float(index) * TAU / 3.0
		node.position.y = 0.08
		var color: Color = Color("ffa755")
		color.a = 0.7
		var material: StandardMaterial3D = _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.08})
	for index: int in range(5):
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = _diamond(0.035, 0.19)
		var angle: float = float(index) * TAU / 5.0
		node.position = Vector3(cos(angle) * 0.72, 0.2, sin(angle) * 0.72)
		var color: Color = Color("ffe6a4")
		var material: StandardMaterial3D = _material(color)
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_aura.add_child(node)
		_aura_parts.append({"node": node, "material": material, "color": color, "height": 0.2, "ember": true})

func _crescent(radius: float, thickness: float, start: float, finish: float, segments: int, solid: bool = false) -> ImmediateMesh:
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
		_quad(mesh, outside0, outside1, inside1, inside0, Color(1, 1, 1, 1.0), Color(1, 1, 1, 1.0 if solid else 0.04))
	mesh.surface_end()
	return mesh

func _straight_ribbon(length: float, width: float) -> ImmediateMesh:
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for index: int in range(8):
		var a: float = float(index) / 8.0
		var b: float = float(index + 1) / 8.0
		var wa: float = width * sin(a * PI)
		var wb: float = width * sin(b * PI)
		_quad(mesh, Vector3(a * length, 0, -wa), Vector3(b * length, 0, -wb), Vector3(b * length, 0, wb), Vector3(a * length, 0, wa), Color(1, 1, 1, 0.15 + b * 0.85), Color(1, 1, 1, 0.15 + a * 0.85))
	mesh.surface_end()
	return mesh

func _rising_ribbon(radius: float, height: float, phase: float, width: float) -> ImmediateMesh:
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
		_quad(mesh, p0 - w0, p1 - w1, p1 + w1, p0 + w0, Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.65))
	mesh.surface_end()
	return mesh

func _diamond(width: float, height: float) -> ImmediateMesh:
	var mesh: ImmediateMesh = ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip: Vector3 = Vector3.UP * height * 0.5
	var tail: Vector3 = -tip
	var sides: Array[Vector3] = [Vector3(width, 0, 0), Vector3(0, 0, width), Vector3(-width, 0, 0), Vector3(0, 0, -width)]
	for index: int in range(4):
		_triangle(mesh, tip, sides[index], sides[(index + 1) % 4], Color.WHITE)
		_triangle(mesh, tail, sides[(index + 1) % 4], sides[index], Color(1, 1, 1, 0.65))
	mesh.surface_end()
	return mesh

func _dust_mesh() -> SphereMesh:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.4
	mesh.radial_segments = 6
	mesh.rings = 3
	return mesh

func _quad(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3, edge: Color, inner: Color) -> void:
	_vertex(mesh, a, edge)
	_vertex(mesh, b, edge)
	_vertex(mesh, c, inner)
	_vertex(mesh, a, edge)
	_vertex(mesh, c, inner)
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
