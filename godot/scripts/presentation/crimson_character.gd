class_name CrimsonCharacter
extends Node3D
## PolyReady 免费版：原始待机 + 本项目制作的基础原地跑步。

const ASSET: String = "res://assets/characters/crimson_knight/"
var model: Node3D
var skeleton: Skeleton3D
var animation_player: AnimationPlayer
var _base_global: Array[Transform3D] = []
var _base_local: Array[Transform3D] = []

func _ready() -> void:
	model = load(ASSET + "Idle.fbx").instantiate() as Node3D
	model.scale = Vector3.ONE * 0.05
	add_child(model)
	skeleton = model.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	animation_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var original: Animation = animation_player.get_animation("Crimson Knight Warrior Idle|Action").duplicate(true) as Animation
	original.loop_mode = Animation.LOOP_LINEAR
	animation_player.remove_animation_library("")
	var library: AnimationLibrary = AnimationLibrary.new()
	library.add_animation("idle", original)
	animation_player.add_animation_library("", library)
	animation_player.play("idle")
	animation_player.advance(0.0)
	for bone: int in range(skeleton.get_bone_count()):
		_base_global.append(skeleton.get_bone_global_pose(bone))
		_base_local.append(skeleton.get_bone_pose(bone))
	_complete_idle(original)
	library.add_animation("run", _make_run())
	_restore_pose()
	_materials()
	reset_pose()

func _complete_idle(clip: Animation) -> void:
	# 作者导出时省略了静止骨骼轨道；补齐基准，避免跑步后残留抬剑/腿部姿势。
	var root_node: Node = animation_player.get_node(animation_player.root_node)
	var path: String = str(root_node.get_path_to(skeleton)) + ":"
	for bone: int in range(skeleton.get_bone_count()):
		var bone_path: NodePath = NodePath(path + skeleton.get_bone_name(bone))
		if clip.find_track(bone_path, Animation.TYPE_POSITION_3D) == -1:
			var track: int = clip.add_track(Animation.TYPE_POSITION_3D)
			clip.track_set_path(track, bone_path)
			clip.position_track_insert_key(track, 0.0, _base_local[bone].origin)
		if clip.find_track(bone_path, Animation.TYPE_ROTATION_3D) == -1:
			var track: int = clip.add_track(Animation.TYPE_ROTATION_3D)
			clip.track_set_path(track, bone_path)
			clip.rotation_track_insert_key(track, 0.0, _base_local[bone].basis.get_rotation_quaternion())

func _materials() -> void:
	for node: Node in skeleton.get_children():
		if not node is MeshInstance3D:
			continue
		var material: StandardMaterial3D = StandardMaterial3D.new()
		var prefix: String
		var normal_path: String
		match node.name:
			"Crimson Knight Warrior":
				prefix = "Textures/1/WhiteArmorBaseColor.png"
				normal_path = "Textures/1/WhiteArmorNormal.png"
				material.metallic = 0.7
				material.roughness = 0.48
			"mantle":
				prefix = "Textures/1/WhiteCapBaseColor.png"
				normal_path = "Textures/1/WhiteCapNormal.png"
				material.roughness = 0.9
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
			"sword":
				prefix = "Textures/Wep/BaseWep.png"
				normal_path = "Textures/Wep/NormalWep.png"
				material.metallic = 0.8
				material.roughness = 0.4
			_:
				continue
		material.albedo_texture = load(ASSET + prefix)
		material.normal_enabled = true
		material.normal_texture = load(ASSET + normal_path)
		material.normal_scale = 0.65
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		node.material_override = material

func _restore_pose() -> void:
	for i: int in range(_base_local.size()):
		skeleton.set_bone_pose(i, _base_local[i])

func _swing(bone_name: String, angle: float, axis: Vector3 = Vector3.RIGHT) -> void:
	var bone: int = skeleton.find_bone(bone_name)
	var current: Transform3D = skeleton.get_bone_global_pose(bone)
	current.basis = Basis(axis, angle) * current.basis
	skeleton.set_bone_global_pose(bone, current)

func _follow(bone_name: String, driver_name: String) -> void:
	# 原始骨架的脚和手不在小腿/前臂下面，需保留它们相对驱动骨骼的变换。
	var bone: int = skeleton.find_bone(bone_name)
	var driver: int = skeleton.find_bone(driver_name)
	skeleton.set_bone_global_pose(bone, skeleton.get_bone_global_pose(driver) * _base_global[driver].affine_inverse() * _base_global[bone])

func _carry_sword(phase: float) -> void:
	# 局部 Z 向上、-Y 向前。先把肘与手放低，再用前臂旋转调整剑面。
	# 不能只靠屈肘翻转剑尖，否则手会举到肩膀旁。
	var upper: int = skeleton.find_bone("RBicep")
	var elbow: int = skeleton.find_bone("RForearm")
	var hand: int = skeleton.find_bone("RHand")
	# 与同侧腿反向摆臂；大剑侧幅度略小，握持关系随整条手臂移动。
	var upper_direction: Vector3 = Vector3(-0.25, -0.06, -0.966).normalized()
	var upper_rest: Vector3 = (_base_global[elbow].origin - _base_global[upper].origin).normalized()
	var upper_pose: Transform3D = skeleton.get_bone_global_pose(upper)
	upper_pose.basis = Basis(Quaternion(upper_rest, upper_direction)) * _base_global[upper].basis
	skeleton.set_bone_global_pose(upper, upper_pose)
	var forearm_direction: Vector3 = Vector3(-0.10, -0.60, -0.79).normalized()
	var forearm_rest: Vector3 = (_base_global[hand].origin - _base_global[elbow].origin).normalized()
	var forearm_pose: Transform3D = skeleton.get_bone_global_pose(elbow)
	forearm_pose.basis = Basis(forearm_direction, PI) * Basis(Quaternion(forearm_rest, forearm_direction)) * _base_global[elbow].basis
	skeleton.set_bone_global_pose(elbow, forearm_pose)
	_swing("RBicep", sin(phase) * 0.28)
	_follow("RHand", "RForearm")
	_follow("bone", "RHand")

func _flutter_cape(phase: float) -> void:
	# 原模型披风自带蒙皮链：肩部固定，波动向下传递；Z 为骨架的上方。
	# 后扬的偏置避免下摆贴腿，周期相位差模拟重布料的滞后。
	_swing("bone4", 0.06)
	_swing("bone5", 0.16 + sin(phase * 2.0) * 0.05)
	_swing("bone5", sin(phase) * 0.035, Vector3.UP)
	_swing("bone6", 0.14 + sin(phase * 2.0 - 0.65) * 0.07)
	_swing("bone7", 0.12 + sin(phase * 2.0 - 1.3) * 0.10)
	_swing("bone10", sin(phase * 2.0 - 1.8) * 0.07, Vector3.UP)
	_swing("bone8", sin(phase * 2.0 - 2.2) * 0.07, Vector3.UP)

func _make_run() -> Animation:
	var clip: Animation = Animation.new()
	clip.length = 0.72
	clip.loop_mode = Animation.LOOP_LINEAR
	var root_node: Node = animation_player.get_node(animation_player.root_node)
	var path: String = str(root_node.get_path_to(skeleton)) + ":"
	var left_toe: int = skeleton.find_bone("LFootBone3_end")
	var right_toe: int = skeleton.find_bone("RFootBone3_end")
	var floor_height: float = minf(_base_global[left_toe].origin.z, _base_global[right_toe].origin.z)
	for bone: int in range(skeleton.get_bone_count()):
		var position_track: int = clip.add_track(Animation.TYPE_POSITION_3D)
		clip.track_set_path(position_track, NodePath(path + skeleton.get_bone_name(bone)))
		var rotation_track: int = clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(rotation_track, NodePath(path + skeleton.get_bone_name(bone)))
	for frame: int in range(25):
		_restore_pose()
		var phase: float = TAU * float(frame) / 24.0
		for side: String in ["L", "R"]:
			var wave: float = sin(phase + (PI if side == "R" else 0.0))
			_swing(side + "Thigh", wave * 0.55)
			_swing(side + "Shin", 0.12 + maxf(0.0, -wave) * 0.8)
			_follow(side + "FootBone1", side + "Shin")
		# FBX 骨架局部 Z 向上；调整髋部高度，让每帧较低的脚保持落地。
		var foot_height: float = minf(skeleton.get_bone_global_pose(left_toe).origin.z, skeleton.get_bone_global_pose(right_toe).origin.z)
		var hip: int = skeleton.find_bone("HipPlate")
		var hip_position: Vector3 = skeleton.get_bone_pose_position(hip)
		hip_position.z += floor_height - foot_height
		skeleton.set_bone_pose_position(hip, hip_position)
		_carry_sword(phase)
		_swing("LBicep", -sin(phase) * 0.32)
		_follow("LHand", "LBicep")
		_flutter_cape(phase)
		for bone: int in range(skeleton.get_bone_count()):
			var time: float = clip.length * float(frame) / 24.0
			clip.position_track_insert_key(bone * 2, time, skeleton.get_bone_pose_position(bone))
			clip.rotation_track_insert_key(bone * 2 + 1, time, skeleton.get_bone_pose_rotation(bone))
	return clip

func locomote(speed: float, delta: float) -> void:
	var clip: String = "run" if speed > 0.1 else "idle"
	if animation_player.current_animation != clip:
		animation_player.play(clip, 0.16)
	animation_player.advance(delta * clampf(speed / 5.0, 0.65, 1.5) if speed > 0.1 else delta)

func reset_pose() -> void:
	animation_player.play("idle", 0.0)
	animation_player.seek(0.0, true)
