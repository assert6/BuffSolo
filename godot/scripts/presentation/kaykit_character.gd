class_name KayKitCharacter
extends Node3D
## Shared rig; the owner advances animation so modals and focus freeze the pose too.

var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var _combat_base: Array[Transform3D] = []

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
	clear_combat_pose()
	play_clip("Running_B" if speed > 0.1 else "Idle_B")
	advance(delta * clampf(speed / 5.0, 0.65, 1.5) if speed > 0.1 else delta)


func reset_pose() -> void:
	clear_combat_pose()
	animation_player.play("Idle_B", 0.0)
	animation_player.seek(0.0, true)


func clear_combat_pose() -> void:
	# Restore the sampled locomotion pose before advancing it; omitted animation
	# tracks must not retain last frame's additive rotations.
	if not is_instance_valid(skeleton):
		_combat_base.clear()
		return
	for bone: int in range(_combat_base.size()):
		skeleton.set_bone_pose(bone, _combat_base[bone])
	_combat_base.clear()


func apply_combat_pose(visual: String, phase: float, strength: float = 1.0) -> void:
	clear_combat_pose()
	for bone: int in range(skeleton.get_bone_count()):
		_combat_base.append(skeleton.get_bone_pose(bone))
	var weight: float = clampf(strength, 0.0, 1.0)
	var p: float = clampf(phase, 0.0, 1.0)
	var blade_direction: Vector3 = Vector3.ZERO
	var blade_weight: float = 0.0
	match visual:
		"sword_ready":
			var ready: float = smoothstep(0.0, 1.0, p) * weight
			blade_direction = Vector3(-0.5, 1.0, -0.15)
			blade_weight = ready
			_combat_rotate("chest", -0.24 * ready, Vector3.UP)
			_combat_rotate("upperarm.r", 0.95 * ready, Vector3.RIGHT)
			_combat_rotate("upperarm.r", -0.65 * ready, Vector3.BACK)
			_combat_rotate("lowerarm.r", -0.60 * ready, Vector3.RIGHT)
			_combat_rotate("upperarm.l", -0.45 * ready, Vector3.RIGHT)
		"sword":
			var ready: float = (1.0 - smoothstep(0.0, 0.35, p)) * weight
			var strike: float = sin(smoothstep(0.0, 0.45, p) * PI * 0.5) * (1.0 - smoothstep(0.45, 1.0, p)) * weight
			blade_direction = Vector3(-0.5, 1.0, -0.15).lerp(Vector3(-0.4, 0.15, 1.0), smoothstep(0.0, 0.45, p))
			blade_weight = maxf(ready, strike)
			_combat_rotate("chest", -0.24 * ready + 0.45 * strike, Vector3.UP)
			_combat_rotate("upperarm.r", 0.95 * ready - 1.20 * strike, Vector3.RIGHT)
			_combat_rotate("upperarm.r", -0.65 * ready - 0.25 * strike, Vector3.BACK)
			_combat_rotate("lowerarm.r", -0.60 * ready + 0.35 * strike, Vector3.RIGHT)
			_combat_rotate("upperarm.r", -0.40 * strike, Vector3.UP)
			_combat_rotate("upperarm.l", -0.45 * (ready + strike), Vector3.RIGHT)
		"whirlwind":
			var extend: float = sin(PI * p) * weight
			blade_direction = Vector3(-1.0, 0.03, 0.0)
			blade_weight = extend
			_combat_rotate("upperarm.r", -1.15 * extend, Vector3.BACK)
			_combat_rotate("lowerarm.r", -0.40 * extend, Vector3.RIGHT)
			_combat_rotate("upperarm.l", 0.65 * extend, Vector3.BACK)
			_combat_rotate("chest", -0.15 * extend, Vector3.UP)
		"rage":
			var brace: float = sin(PI * p) * weight
			_combat_rotate("upperarm.r", -1.0 * brace, Vector3.RIGHT)
			_combat_rotate("upperarm.l", -0.9 * brace, Vector3.RIGHT)
			_combat_rotate("lowerarm.r", -0.65 * brace, Vector3.RIGHT)
			_combat_rotate("lowerarm.l", -0.55 * brace, Vector3.RIGHT)
			_combat_rotate("chest", 0.12 * brace, Vector3.RIGHT)
		"flying_kick":
			var kick: float = sin(PI * p) * weight
			_combat_rotate("upperleg.r", -1.5 * kick, Vector3.RIGHT)
			_combat_rotate("lowerleg.r", 0.25 * kick, Vector3.RIGHT)
			_combat_rotate("upperleg.l", 0.6 * kick, Vector3.RIGHT)
			_combat_rotate("lowerleg.l", -0.7 * kick, Vector3.RIGHT)
			_combat_rotate("upperarm.r", 0.5 * kick, Vector3.RIGHT)
			_combat_rotate("upperarm.l", -0.65 * kick, Vector3.RIGHT)

	if blade_weight > 0.0:
		var wrist: int = skeleton.find_bone("wrist.r")
		var slot: int = skeleton.find_bone("handslot.r")
		var pose: Transform3D = skeleton.get_bone_global_pose(wrist)
		# The verified sword mesh's long axis is handslot local +Y.
		var current_blade: Vector3 = skeleton.get_bone_global_pose(slot).basis.y.normalized()
		var turn: Quaternion = Quaternion(current_blade, blade_direction.normalized())
		pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, blade_weight)) * pose.basis
		skeleton.set_bone_global_pose(wrist, pose)


func _combat_rotate(bone_name: String, angle: float, axis: Vector3) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
