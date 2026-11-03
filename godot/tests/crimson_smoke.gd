extends SceneTree
## 导入资源、动作衔接与独立武器骨骼的回归检查。

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, message: String) -> void:
	if condition:
		print("PASS  ", message)
	else:
		failures += 1
		push_error(message)

func _run() -> void:
	var hero: HeroView = HeroView.new()
	root.add_child(hero)
	hero.set_style("dark_epic")
	hero.set_process(false)
	var actor: CrimsonCharacter = hero.find_child("CrimsonKnight", true, false) as CrimsonCharacter
	var rig: Skeleton3D = actor.skeleton
	var player: AnimationPlayer = actor.animation_player
	_check(rig.get_bone_count() == 106, "FBX 完整导入 106 个骨骼")
	_check(is_equal_approx(player.get_animation("idle").length, 8.375), "保留作者 8.375 秒待机")
	var mesh_count: int = 0
	for node: Node in rig.get_children():
		if node is MeshInstance3D:
			mesh_count += 1
			var material: StandardMaterial3D = node.material_override as StandardMaterial3D
			_check(node.skin != null and material.albedo_texture != null and material.normal_texture != null, "蒙皮和颜色/法线贴图齐全：" + node.name)
	_check(mesh_count == 3, "盔甲、披风、剑三个网格齐全")
	var foot: int = rig.find_bone("LFootBone1")
	var weapon: int = rig.find_bone("bone")
	var initial_foot: Transform3D = rig.get_bone_global_pose(foot)
	var initial_weapon: Transform3D = rig.get_bone_global_pose(weapon)
	var origin: Transform3D = actor.transform
	var initial_bones: Array[Transform3D] = []
	for bone: int in range(rig.get_bone_count()):
		initial_bones.append(rig.get_bone_pose(bone))
	for i: int in range(36):
		actor.locomote(5.0, 0.015)
	_check(player.current_animation == "run", "移动进入跑步")
	_check(not initial_foot.is_equal_approx(rig.get_bone_global_pose(foot)), "独立脚骨骼随腿移动")
	_check(not initial_weapon.is_equal_approx(rig.get_bone_global_pose(weapon)), "移动抬起武器，避免拄剑滑行")
	_check(actor.transform.is_equal_approx(origin), "动画不改变角色逻辑位置和朝向")
	var run_clip: Animation = player.get_animation("run")
	var seamless: bool = true
	for track: int in range(run_clip.get_track_count()):
		var first: Variant = run_clip.track_get_key_value(track, 0)
		var last: Variant = run_clip.track_get_key_value(track, run_clip.track_get_key_count(track) - 1)
		if not first.is_equal_approx(last):
			seamless = false
	_check(seamless, "原地跑步首尾姿势一致")
	# 检查实际骨骼结果：整段跑步中剑尖朝上，握持关系不漂移。
	var hand: int = rig.find_bone("RHand")
	var tip: int = rig.find_bone("bone1")
	var grip: Transform3D = initial_bones[hand]
	actor.reset_pose()
	grip = rig.get_bone_global_pose(hand).affine_inverse() * rig.get_bone_global_pose(weapon)
	player.play("run", 0.0)
	var blade_up: bool = true
	var grip_stable: bool = true
	var hand_low: bool = true
	var hip: int = rig.find_bone("HipPlate")
	var shoulder: int = rig.find_bone("RShoulder")
	var left_hand: int = rig.find_bone("LHand")
	var cape_hem: int = rig.find_bone("bone10")
	var chest: int = rig.find_bone("ChestBone")
	var right_range: Vector2 = Vector2(INF, -INF)
	var left_range: Vector2 = Vector2(INF, -INF)
	var cape_range: Vector2 = Vector2(INF, -INF)
	for frame: int in range(24):
		player.seek(run_clip.length * float(frame) / 24.0, true)
		var blade: Vector3 = rig.global_basis * (rig.get_bone_global_pose(tip).origin - rig.get_bone_global_pose(weapon).origin)
		blade_up = blade_up and blade.normalized().y > 0.35
		var current_grip: Transform3D = rig.get_bone_global_pose(hand).affine_inverse() * rig.get_bone_global_pose(weapon)
		grip_stable = grip_stable and current_grip.is_equal_approx(grip)
		var hand_world: Vector3 = rig.global_transform * rig.get_bone_global_pose(hand).origin
		var hip_world: Vector3 = rig.global_transform * rig.get_bone_global_pose(hip).origin
		var shoulder_world: Vector3 = rig.global_transform * rig.get_bone_global_pose(shoulder).origin
		hand_low = hand_low and hand_world.y < hip_world.y + 0.12 and shoulder_world.y - hand_world.y > 0.4
		# 局部 Y 是前后方向；相对胸部测量以排除髋部起伏。
		var scale_to_world: float = rig.global_basis.y.length()
		var chest_y: float = rig.get_bone_global_pose(chest).origin.y
		var right_y: float = (rig.get_bone_global_pose(hand).origin.y - chest_y) * scale_to_world
		var left_y: float = (rig.get_bone_global_pose(left_hand).origin.y - chest_y) * scale_to_world
		var cape_y: float = (rig.get_bone_global_pose(cape_hem).origin.y - chest_y) * scale_to_world
		right_range = Vector2(minf(right_range.x, right_y), maxf(right_range.y, right_y))
		left_range = Vector2(minf(left_range.x, left_y), maxf(left_range.y, left_y))
		cape_range = Vector2(minf(cape_range.x, cape_y), maxf(cape_range.y, cape_y))
	_check(blade_up, "整个跑步周期剑尖斜向上，不再指地")
	_check(grip_stable, "整个跑步周期剑柄与右手保持握持关系")
	_check(hand_low, "整个跑步周期持剑手在腰胯旁，低于肩部至少 40 厘米")
	_check(right_range.y - right_range.x > 0.2, "持剑手前后摆动幅度超过 20 厘米")
	_check(left_range.y - left_range.x > 0.2, "空手随步伐摆动")
	_check(cape_range.y - cape_range.x > 0.05, "披风下摆相对身体起伏超过 5 厘米")
	actor.locomote(0.0, 0.2)
	_check(player.current_animation == "idle", "停止后回到原始待机")
	var time: float = player.current_animation_position
	await create_timer(0.1).timeout
	_check(player.current_animation_position == time, "未推进时动画保持冻结")
	hero.reset_pose()
	_check(is_zero_approx(player.current_animation_position), "回到起点重置待机时间")
	var restored: bool = true
	for bone: int in range(rig.get_bone_count()):
		if not rig.get_bone_pose(bone).is_equal_approx(initial_bones[bone]):
			restored = false
	_check(restored, "跑步后重置完整恢复作者初始姿势")
	# 模型的本地 +Z 是正面；经包装层修正后与逻辑朝向一致。
	var front: Vector3 = actor.global_basis.z.normalized()
	_check(front.dot(Vector3.RIGHT) > 0.99, "初始人物正面朝向逻辑 +X")
	hero.queue_free()
	await process_frame
	print("Crimson 检查：失败 %d 项" % failures)
	quit(1 if failures else 0)
