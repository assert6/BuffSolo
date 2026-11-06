@tool
extends EditorScenePostImport
## Copied into the temporary WeChat project, then excluded from the game pack.
## Keep in sync with KayKitBattleUnit; verify_wechat_pack.gd exercises each role.

const KEEP: Array[String] = [
	"RESET", "Idle_B", "Running_B", "Death_A",
	"1H_Ranged_Shoot", "2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop",
]


func _post_import(scene: Node) -> Object:
	return trim(scene)


static func trim(scene: Node) -> Node:
	for child: Node in scene.find_children("*", "AnimationPlayer", true, false):
		var player := child as AnimationPlayer
		for library_name: StringName in player.get_animation_library_list():
			var library := player.get_animation_library(library_name)
			for animation_name: StringName in library.get_animation_list():
				if not str(animation_name) in KEEP:
					library.remove_animation(animation_name)
	return scene
