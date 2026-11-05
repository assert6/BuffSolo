class_name LobbyKnight
extends Node3D
## KayKit character display: one actor and the author's idle/interaction clips.

const DISPLAY_YAW: float = PI + 0.25

var actor: KayKitCharacter
var phase: float = 0.0
var reaction_left: float = 0.0
var departing: bool = false
var departure_time: float = 0.0

func _ready() -> void:
	_build_paving()
	actor = KayKitCharacter.new()
	actor.name = "KayKitKnight"
	actor.scale = Vector3.ONE * (1.08 * 1.2)
	actor.rotation.y = DISPLAY_YAW
	actor.position.y = 0.035
	add_child(actor)

func show_profession(id: String) -> void:
	if not KayKitCharacter.supports_character(id) or actor.character_id == id:
		return
	reaction_left = 0.0
	departing = false
	departure_time = 0.0
	phase = 0.0
	actor.set_character(id)
	actor.scale = Vector3.ONE * (1.05 if id == "mage" else 1.296)
	actor.rotation.y = DISPLAY_YAW

func _build_paving() -> void:
	var shadow: MeshInstance3D = MeshInstance3D.new()
	shadow.name = "PavingContactShadow"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(3.5, 3.0)
	shadow.mesh = plane
	shadow.position.y = -0.10
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://assets/styles/fresh_adventure/contact_shadow.gdshader")
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shadow)
	var mesh: ArrayMesh = FreshTerrain.slab(Vector3(0.83, 0.12, 0.70), 0.07)
	for row: int in range(3):
		for column: int in range(3):
			if row == 0 and column == 0 or row == 2 and column == 2:
				continue
			var stone: MeshInstance3D = MeshInstance3D.new()
			stone.name = "LobbyPaving%d%d" % [row, column]
			stone.mesh = mesh
			stone.material_override = FreshTerrain.STONE
			stone.position = Vector3((column - 1) * 0.86 + (0.16 if row == 1 else 0.0), -0.03, (row - 1) * 0.74)
			stone.rotation.y = 0.025 * (column - row)
			add_child(stone)

func react() -> void:
	if not departing and reaction_left <= 0.0:
		actor.play_clip("Interact")
		reaction_left = actor.animation_player.get_animation("Interact").length

func advance(delta: float, ambient: bool) -> void:
	if not ambient:
		return
	phase += delta
	reaction_left = maxf(0.0, reaction_left - delta)
	if departing:
		departure_time += delta
		actor.play_clip("Walking_A")
		actor.rotation.y = lerp_angle(actor.rotation.y, PI - 0.75, 1.0 - exp(-6.0 * delta))
	elif reaction_left <= 0.0:
		actor.play_clip("Idle_B")
	actor.advance(delta)
