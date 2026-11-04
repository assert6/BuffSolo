extends SceneTree
## Authored skeleton clips, attachment transforms, freeze behavior and shared map materials.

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
	var shell: GameShell = load("res://scenes/app/game.tscn").instantiate() as GameShell
	root.add_child(shell)
	await process_frame
	var home: HomeLobby = shell.screen as HomeLobby
	home.set_process(false)
	var knight: LobbyKnight = home.presentation.knight
	var actor: KayKitCharacter = knight.actor
	_check(actor.skeleton.get_bone_count() == 23, "大厅使用 KayKit 23 骨骼模型")
	var arm: int = actor.skeleton.find_bone("upperarm.r")
	var pose: Quaternion = actor.skeleton.get_bone_pose_rotation(arm)
	var sword: BoneAttachment3D = actor.skeleton.get_node("SwordAttachment") as BoneAttachment3D
	_check(sword.bone_idx == actor.skeleton.find_bone("handslot.r"), "剑绑定到右手插槽")
	knight.react()
	knight.advance(0.4, true)
	_check(not pose.is_equal_approx(actor.skeleton.get_bone_pose_rotation(arm)), "回应动作实际改变手臂骨骼")
	_check(actor.animation_player.current_animation == "Interact", "回应使用作者动画片段")
	knight.advance(1.1, true)
	_check(actor.animation_player.current_animation == "Idle_B", "回应结束后恢复待机")
	var time: float = actor.animation_player.current_animation_position
	knight.advance(0.3, false)
	await create_timer(0.12).timeout
	_check(actor.animation_player.current_animation_position == time, "停止推进时 AnimationPlayer 不偷偷播放")
	knight.departing = true
	knight.advance(0.15, true)
	_check(actor.animation_player.current_animation == "Walking_A", "出发切换步行动画")
	shell.enter_training()
	await process_frame
	await process_frame
	var app: TrainingApp = shell.screen as TrainingApp
	app.set_physics_process(false)
	_check(app.visual_style == "fresh_adventure", "森林大厅进入匹配的清新爬层场景")
	var hero: KayKitCharacter = app.hero.find_child("KayKitKnight", true, false) as KayKitCharacter
	_check(hero != null, "爬层复用当前 KayKit 战士")
	app.hero.movement_speed = 5.0
	app.hero._process(0.1)
	_check(hero.animation_player.current_animation == "Running_B", "移动播放跑步动画")
	app.hero.movement_speed = 0.0
	app.hero._process(0.1)
	_check(hero.animation_player.current_animation == "Idle_B", "松手返回待机")
	for pair: Array in [["FreshStonePath0", FreshTerrain.ROAD], ["FreshStonePath1", FreshTerrain.ROAD], ["FreshBridgeBoard0", FreshTerrain.WOOD], ["FreshRiverBank", FreshTerrain.ROCK]]:
		var mesh: GeometryInstance3D = app.map_view.get_node(pair[0]) as GeometryInstance3D
		_check(mesh.material_override == pair[1], "地图材质绑定：" + pair[0])
	_check((app.map_view.get_node("FreshGrassGround") as MeshInstance3D).material_override == FreshTerrain.GRASS, "清新草地使用免费草坪材质")
	_check((FreshTerrain.ROAD as ShaderMaterial).get_shader_parameter("grass_texture") != null, "清新道路混入草坪纹理")
	for road_name: String in ["FreshStonePath0", "FreshStonePath1"]:
		var road_mesh: ArrayMesh = (app.map_view.get_node(road_name) as MeshInstance3D).mesh as ArrayMesh
		var vertices: PackedVector3Array = road_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var level: bool = true
		for vertex: Vector3 in vertices:
			if not is_equal_approx(vertex.y, 0.0):
				level = false
				break
		_check(level, "清新路面平整：" + road_name)
	_check(app.lane_definition.river_x == 0.0, "河流仍在地图中点")
	shell.queue_free()
	await process_frame
	print("KayKit 检查：失败 %d 项" % failures)
	quit(1 if failures else 0)
