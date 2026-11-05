class_name KayKitBattleUnit
extends Node3D
## A visual-only KayKit character. Battle state remains owned by PveBattle.

const MINION: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Minion.glb")
const ROGUE: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Rogue.glb")
const WARRIOR: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Warrior.glb")
const BLADE: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Blade.gltf")
const CROSSBOW: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Crossbow.gltf")

var kind: String = "melee"
var visual_style: String = "dark_epic"
var character: Node3D
var animation_player: AnimationPlayer
var _moving: bool = false
var _dying: bool = false
var _action: bool = false

func _ready() -> void:
	var scene: PackedScene = WARRIOR if kind == "boss" else (ROGUE if kind == "ranged" else MINION)
	character = scene.instantiate() as Node3D
	add_child(character)
	character.scale = Vector3.ONE * _model_scale()
	# KayKit characters face +Z; BattleView treats -Z as forward.
	character.rotation.y = PI
	var skeleton: Skeleton3D = character.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = character.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if kind == "ranged":
		_attach(skeleton, "handslot.r", CROSSBOW)
	else:
		_attach(skeleton, "handslot.r", BLADE)
	animation_player.animation_finished.connect(_on_animation_finished)
	_play_locomotion()

func set_visual_style(value: String) -> void:
	visual_style = value
	if is_instance_valid(character):
		character.scale = Vector3.ONE * _model_scale()

func _model_scale() -> float:
	if kind == "boss":
		return 1.755 if visual_style == "fresh_adventure" else 1.35
	return 0.65

func _attach(skeleton: Skeleton3D, bone: String, scene: PackedScene) -> void:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	attachment.add_child(scene.instantiate())

func set_moving(moving: bool) -> void:
	if _moving == moving:
		return
	_moving = moving
	if not _action and not _dying:
		_play_locomotion()

func play_attack() -> void:
	if _dying:
		return
	_action = true
	var clip: String = "1H_Ranged_Shoot" if kind == "ranged" else ("2H_Melee_Attack_Chop" if kind == "boss" else "1H_Melee_Attack_Chop")
	animation_player.play(clip, 0.1)

func play_death() -> void:
	_dying = true
	_action = false
	animation_player.play("Death_A", 0.08)

func _play_locomotion() -> void:
	var clip: String = "Running_B" if _moving else "Idle_B"
	if animation_player.current_animation != clip or not animation_player.is_playing():
		animation_player.play(clip, 0.15)

func _on_animation_finished(_clip: StringName) -> void:
	if _dying:
		return
	_action = false
	_play_locomotion()
