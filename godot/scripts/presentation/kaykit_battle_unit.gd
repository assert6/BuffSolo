class_name KayKitBattleUnit
extends Node3D
## A visual-only KayKit character. Battle state remains owned by PveBattle.

const MINION: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Minion.glb")
const ROGUE: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Rogue.glb")
const WARRIOR: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Warrior.glb")
const BLADE: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Blade.gltf")
const CROSSBOW: PackedScene = preload("res://assets/characters/kaykit_skeletons/Skeleton_Crossbow.gltf")
const Bosses = preload("res://scripts/combat/battle_boss_catalog.gd")
# Authored strike/release frames in the 30 fps KayKit clips. Playback maps these
# markers to the simulation's windup; animation never schedules combat damage.
const ATTACK_IMPACT_TIMES: Dictionary = {"boss": 24.0 / 30.0, "melee": 18.0 / 30.0, "ranged": 8.0 / 30.0}

var kind: String = "melee"
var boss_id: String = Bosses.WARLORD
var visual_style: String = "dark_epic"
var character: Node3D
var animation_player: AnimationPlayer
var _moving: bool = false
var _dying: bool = false
var _action: bool = false

func _ready() -> void:
	var arbalist: bool = kind == "boss" and boss_id == Bosses.ARBALIST
	var scene: PackedScene = ROGUE if arbalist else (WARRIOR if kind == "boss" else (ROGUE if kind == "ranged" else MINION))
	character = scene.instantiate() as Node3D
	add_child(character)
	character.scale = Vector3.ONE * _model_scale()
	# KayKit characters face +Z; BattleView treats -Z as forward.
	character.rotation.y = PI
	var skeleton: Skeleton3D = character.find_child("Skeleton3D", true, false) as Skeleton3D
	animation_player = character.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if kind == "ranged" or arbalist:
		# Crossbow fires along mesh +Z; the ranged clip aims handslot +X.
		_attach(skeleton, "handslot.r", CROSSBOW, Vector3(0, PI * 0.5, 0))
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
		if boss_id == Bosses.ARBALIST:
			return 1.6 if visual_style == "fresh_adventure" else 1.23
		return 1.755 if visual_style == "fresh_adventure" else 1.35
	return 0.65

func _attach(skeleton: Skeleton3D, bone: String, scene: PackedScene, weapon_rotation: Vector3 = Vector3.ZERO) -> void:
	var attachment: BoneAttachment3D = BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var weapon: Node3D = scene.instantiate() as Node3D
	attachment.add_child(weapon)
	weapon.rotation = weapon_rotation

func set_moving(moving: bool) -> void:
	if _moving == moving:
		return
	_moving = moving
	if not _action and not _dying:
		_play_locomotion()

func play_attack(windup: float = 0.25) -> void:
	if _dying:
		return
	_action = true
	var speed: float = _attack_impact_time() / maxf(0.001, windup)
	animation_player.play(_attack_clip(), minf(0.05, windup * 0.2), speed)
	animation_player.seek(0.0, true)
	animation_player.advance(0.0)

func confirm_attack_impact() -> void:
	if _dying or not _action or animation_player.current_animation != _attack_clip():
		return
	# A slow render frame can deliver an impact before the visual clock catches up.
	# Catch up to the strike, without replaying the windup or rewinding recovery.
	if animation_player.current_animation_position < _attack_impact_time():
		animation_player.seek(_attack_impact_time(), true)

func cancel_attack() -> void:
	if _dying or not _action:
		return
	_action = false
	_play_locomotion()
	animation_player.advance(0.0)

func _attack_clip() -> String:
	return "1H_Ranged_Shoot" if kind == "ranged" or (kind == "boss" and boss_id == Bosses.ARBALIST) else ("2H_Melee_Attack_Chop" if kind == "boss" else "1H_Melee_Attack_Chop")

func _attack_impact_time() -> float:
	if kind == "boss" and boss_id == Bosses.ARBALIST:
		return float(ATTACK_IMPACT_TIMES.ranged)
	return float(ATTACK_IMPACT_TIMES.get(kind, ATTACK_IMPACT_TIMES.melee))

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
