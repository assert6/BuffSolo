@tool
extends EditorScenePostImport
const Merger = preload("res://tools/import/kaykit_mesh_merger.gd")

func _post_import(scene: Node) -> Object:
	return Merger.merge_scene(scene)
