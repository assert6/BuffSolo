class_name KayKitCharacter
extends Node3D
## Shared rig; the owner advances animation so modals and focus freeze the pose too.

const PROFILES: Dictionary = {
	"warrior": {"model": "res://assets/characters/kaykit/Knight.glb", "attachments": [
		{"bone": "handslot.r", "scene": "res://assets/characters/kaykit/sword_1handed.gltf", "name": "SwordAttachment"},
		{"bone": "handslot.l", "scene": "res://assets/characters/kaykit/shield_badge_color.gltf", "name": "ShieldAttachment"},
	]},
	"mage": {"model": "res://assets/characters/kaykit_adventurers/Mage.glb", "attachments": [
		{"bone": "handslot.r", "scene": "res://assets/characters/kaykit_adventurers/wand.gltf", "name": "StaffAttachment", "rotation": Vector3(0.75, 0, 0.75)},
	]},
	"assassin": {"model": "res://assets/characters/kaykit_adventurers/Rogue.glb", "attachments": [
		{"bone": "handslot.r", "scene": "res://assets/characters/kaykit_adventurers/dagger.gltf", "name": "RightDaggerAttachment"},
		{"bone": "handslot.l", "scene": "res://assets/characters/kaykit_adventurers/dagger.gltf", "name": "LeftDaggerAttachment"},
	]},
	"archer": {"model": "res://assets/characters/kaykit_adventurers/Ranger.glb", "attachments": [
		{"bone": "handslot.l", "scene": "res://assets/characters/kaykit_adventurers/bow_withString.gltf", "name": "BowAttachment", "rotation": Vector3(0, PI * 0.5, 0), "scale": Vector3.ONE * 0.75},
	]},
}

var character_id: String = "warrior"
var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var _combat_base: Array[Transform3D] = []

func _ready() -> void:
	_load_character()

static func supports_character(id: String) -> bool:
	return PROFILES.has(id)

func set_character(id: String) -> void:
	if not supports_character(id) or character_id == id:
		return
	character_id = id
	if is_node_ready():
		clear_combat_pose()
		remove_child(model)
		model.queue_free()
		_load_character()

func _load_character() -> void:
	var profile: Dictionary = PROFILES[character_id]
	model = (load(profile.model) as PackedScene).instantiate() as Node3D
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var library: AnimationLibrary = animation_player.get_animation_library("").duplicate(true) as AnimationLibrary
	animation_player.remove_animation_library("")
	animation_player.add_animation_library("", library)
	for clip: String in ["Idle_A", "Idle_B", "Running_B", "Walking_A"]:
		animation_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for attachment: Dictionary in profile.attachments:
		var weapon: Node3D = _attach(str(attachment.bone), load(attachment.scene) as PackedScene, str(attachment.name))
		weapon.rotation = attachment.get("rotation", Vector3.ZERO)
		weapon.scale = attachment.get("scale", Vector3.ONE)
	play_clip("Idle_B")
	animation_player.advance(0.0)

func _attach(bone: String, scene: PackedScene, node_name: String) -> Node3D:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.name = node_name
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var weapon: Node3D = scene.instantiate() as Node3D
	attachment.add_child(weapon)
	return weapon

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
		"spell_cast_ready", "spell_cast":
			var cast: float = (smoothstep(0.0, 0.7, p) if visual.ends_with("ready") else 1.0 - smoothstep(0.12, 1.0, p)) * weight
			_combat_rotate("chest", -0.14 * cast, Vector3.UP)
			_combat_aim("upperarm.r", "lowerarm.r", Vector3(-0.25, 0.2, 1.0), cast)
			_combat_aim("lowerarm.r", "wrist.r", Vector3(0.10, 0.15, 1.0), cast)
			_combat_rotate("upperarm.l", -0.45 * cast, Vector3.RIGHT)
			_combat_rotate("lowerarm.l", -0.65 * cast, Vector3.RIGHT)
		"earth_slash_ready", "earth_slash":
			var strike: float = (smoothstep(0.0, 1.0, p) if visual.ends_with("ready") else 1.0 - smoothstep(0.2, 1.0, p)) * weight
			var raised: bool = visual.ends_with("ready")
			_combat_rotate("upperarm.r", (-2.1 if raised else -0.8) * strike, Vector3.RIGHT)
			_combat_rotate("upperarm.l", (-1.8 if raised else -0.65) * strike, Vector3.RIGHT)
			_combat_rotate("lowerarm.r", -0.45 * strike, Vector3.RIGHT)
			_combat_rotate("lowerarm.l", -0.5 * strike, Vector3.RIGHT)
			_combat_rotate("chest", (-0.16 if raised else 0.3) * strike, Vector3.RIGHT)
			_combat_rotate("upperleg.r", -0.3 * strike, Vector3.RIGHT)
			_combat_rotate("lowerleg.r", 0.45 * strike, Vector3.RIGHT)
		"magic_shot_ready", "magic_shot":
			var aim: float = smoothstep(0.0, 0.22, p) if visual.ends_with("ready") else 1.0 - smoothstep(0.0, 1.0, p)
			var release: float = smoothstep(0.22, 0.4, p) if visual.ends_with("ready") else 1.0
			aim *= weight
			_combat_rotate("chest", -0.13 * aim, Vector3.UP)
			_combat_aim("upperarm.r", "lowerarm.r", Vector3(-0.35, 0.20, 0.80), aim)
			_combat_aim("lowerarm.r", "wrist.r", Vector3(0.10, 0.65 - release * 0.4, 0.80), aim)
			var wand_axis: Vector3 = Basis.from_euler(PROFILES.mage.attachments[0].rotation) * Vector3.UP
			_aim_hand_axis("wrist.r", "handslot.r", wand_axis, Vector3(-0.05, 0.70 - release * 0.48, 1.0), aim)
			_combat_rotate("upperarm.l", -0.45 * aim, Vector3.RIGHT)
			_combat_rotate("lowerarm.l", -0.50 * aim, Vector3.RIGHT)
		"bow_shot_ready", "bow_shot":
			var aim: float = smoothstep(0.0, 0.22, p) if visual.ends_with("ready") else 1.0 - smoothstep(0.0, 1.0, p)
			var release: float = smoothstep(0.22, 0.42, p) if visual.ends_with("ready") else 1.0
			aim *= weight
			_combat_rotate("chest", 0.18 * aim, Vector3.UP)
			_combat_aim("upperarm.l", "lowerarm.l", Vector3(0.05, 0.25, 1.0), aim)
			_combat_aim("lowerarm.l", "wrist.l", Vector3(-0.15, 0.08, 1.0), aim)
			_combat_aim("upperarm.r", "lowerarm.r", Vector3(-0.85, 0.45, -0.15), aim)
			_combat_aim("lowerarm.r", "wrist.r", Vector3(0.8 - release * 0.25, 0.25, 0.75 - release * 0.30), aim)
			_aim_hand_axis("wrist.l", "handslot.l", Vector3.RIGHT, Vector3.UP, aim)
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
		"blink":
			var settle: float = sin(PI * p) * weight
			_combat_rotate("chest", 0.16 * settle, Vector3.RIGHT)
			_combat_rotate("upperleg.l", -0.25 * settle, Vector3.RIGHT)
			_combat_rotate("upperleg.r", -0.25 * settle, Vector3.RIGHT)
			_combat_rotate("lowerleg.l", 0.38 * settle, Vector3.RIGHT)
			_combat_rotate("lowerleg.r", 0.38 * settle, Vector3.RIGHT)
		"leap_strike":
			var tuck: float = sin(PI * p) * weight
			_combat_rotate("upperleg.r", -0.85 * tuck, Vector3.RIGHT)
			_combat_rotate("upperleg.l", -0.7 * tuck, Vector3.RIGHT)
			_combat_rotate("lowerleg.r", 1.2 * tuck, Vector3.RIGHT)
			_combat_rotate("lowerleg.l", 1.05 * tuck, Vector3.RIGHT)
			_combat_rotate("upperarm.r", -0.75 * tuck, Vector3.RIGHT)
			_combat_rotate("upperarm.l", -0.65 * tuck, Vector3.RIGHT)
			_combat_rotate("chest", 0.12 * tuck, Vector3.RIGHT)
		"leap_land":
			var brace: float = sin(PI * p) * weight
			_combat_rotate("upperleg.r", -0.6 * brace, Vector3.RIGHT)
			_combat_rotate("upperleg.l", -0.55 * brace, Vector3.RIGHT)
			_combat_rotate("lowerleg.r", 0.95 * brace, Vector3.RIGHT)
			_combat_rotate("lowerleg.l", 0.85 * brace, Vector3.RIGHT)
			_combat_rotate("chest", 0.22 * brace, Vector3.RIGHT)

	if blade_weight > 0.0:
		# The verified sword mesh's long axis is handslot local +Y.
		_aim_hand_axis("wrist.r", "handslot.r", Vector3.UP, blade_direction, blade_weight)


func _combat_aim(bone_name: String, child_name: String, direction: Vector3, weight: float) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var child: int = skeleton.find_bone(child_name)
	if bone < 0 or child < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	var current: Vector3 = (skeleton.get_bone_global_pose(child).origin - pose.origin).normalized()
	var turn: Quaternion = Quaternion(current, direction.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)


func _aim_hand_axis(wrist_name: String, slot_name: String, axis: Vector3, direction: Vector3, weight: float) -> void:
	var wrist: int = skeleton.find_bone(wrist_name)
	var slot: int = skeleton.find_bone(slot_name)
	if wrist < 0 or slot < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(wrist)
	var current: Vector3 = (skeleton.get_bone_global_pose(slot).basis * axis).normalized()
	var turn: Quaternion = Quaternion(current, direction.normalized())
	pose.basis = Basis(Quaternion.IDENTITY.slerp(turn, weight)) * pose.basis
	skeleton.set_bone_global_pose(wrist, pose)


func _combat_rotate(bone_name: String, angle: float, axis: Vector3) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	if bone < 0:
		return
	var pose: Transform3D = skeleton.get_bone_global_pose(bone)
	pose.basis = Basis(axis, angle) * pose.basis
	skeleton.set_bone_global_pose(bone, pose)
