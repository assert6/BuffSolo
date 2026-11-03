class_name KayKitCharacter
extends Node3D
## Shared rig; the owner advances animation so modals and focus freeze the pose too.

var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer

func _ready() -> void:
	model = preload("res://assets/characters/kaykit/Knight.glb").instantiate() as Node3D
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var library: AnimationLibrary = animation_player.get_animation_library("").duplicate(true) as AnimationLibrary
	animation_player.remove_animation_library("")
	animation_player.add_animation_library("", library)
	for clip: String in ["Idle_A", "Idle_B", "Running_B", "Walking_A"]:
		animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_attach("handslot.r", preload("res://assets/characters/kaykit/sword_1handed.gltf"), "SwordAttachment")
	_attach("handslot.l", preload("res://assets/characters/kaykit/shield_badge_color.gltf"), "ShieldAttachment")
	play_clip("Idle_B")
	animation_player.advance(0.0)

func _attach(bone: String, scene: PackedScene, node_name: String) -> void:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = node_name
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	attachment.add_child(scene.instantiate())

func play_clip(clip: String, blend: float = 0.16) -> void:
	if animation_player.current_animation != clip or not animation_player.is_playing():
		animation_player.play(clip, blend)

func advance(delta: float) -> void:
	animation_player.advance(delta)

func locomote(speed: float, delta: float) -> void:
	play_clip("Running_B" if speed > 0.1 else "Idle_B")
	advance(delta * clampf(speed / 5.0, 0.65, 1.5) if speed > 0.1 else delta)
