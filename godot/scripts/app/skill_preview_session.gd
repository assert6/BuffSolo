class_name SkillPreviewSession
extends RefCounted
## Debug-only trial state. The live battle object is held untouched until return.

class PreviewBattle extends PveBattle:
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass
	func _resolve_result() -> void:
		pass
	func award_xp(_amount: int) -> void:
		pass

var active: bool = false
var selected_id: String = "whirlwind"
var repeating: bool = false
var _app: Node
var _saved_battle: PveBattle
var _saved_position: Vector2
var _saved_facing: Vector2
var _saved_camera: Vector3
var _age: float = 0.0
var _followup_done: bool = false
var _playing: bool = false

func begin(app: Node) -> bool:
	if not BuildConfig.DEBUG_TOOLS_ENABLED or active or app.battle == null or app.hud.is_modal_open() or not app._focused:
		return false
	_app = app
	_saved_battle = app.battle
	_saved_position = app.movement.position
	_saved_facing = app.movement.facing
	_saved_camera = app.camera_rig.position
	selected_id = str(app.selected_loadout.damage)
	active = true
	play(selected_id)
	return true

func reset_trial() -> void:
	if not active:
		return
	_app._clear_input()
	var definition: Dictionary = BattleCatalog.skill(selected_id)
	var loadout: Dictionary = _app.selected_loadout.duplicate(true)
	loadout[str(definition.slot)] = selected_id
	var trial: PreviewBattle = PreviewBattle.new(_saved_battle.floor_number, _saved_battle.profession_id, loadout)
	trial.walk_bounds = _app.lane_definition.walk_bounds
	trial.units.clear()
	trial.events.clear()
	trial.auto_attack_enabled = false
	trial.stats.crit = 0.0
	trial.hero_position = _app.lane_definition.spawn
	trial.hero_facing = Vector2.RIGHT
	trial.hero_hp = trial.max_hp * 0.55
	for offset: Vector2 in [Vector2(1.6, 0), Vector2(3.3, 0), Vector2(5.0, 0), Vector2(6.7, 0), Vector2(2.0, 1.4), Vector2(2.0, -1.4)]:
		var unit: Dictionary = trial._spawn("melee", 1, trial.hero_position + offset, 5000.0, 0.0, 0.32, 100.0)
		unit.cooldown = 100000.0
	_app.battle = trial
	_app.movement.position = trial.hero_position
	_app.movement.facing = trial.hero_facing
	_app.movement.stop()
	_app.hero.reset_pose()
	_app.hero.position = Vector3(trial.hero_position.x, 0, trial.hero_position.y)
	_app.battle_view.clear()
	_app.camera_rig.position = _app._camera_target()
	_app._update_visual_surface()
	_app._update_battle()
	_age = 0.0
	_followup_done = false
	_playing = false

func play(id: String = "") -> void:
	if not active or _app.get_tree().paused:
		return
	if not id.is_empty():
		if not BattleCatalog.SKILLS.has(id):
			return
		selected_id = id
	reset_trial()
	var slot: String = str(BattleCatalog.skill(selected_id).slot)
	_app._cast_skill(slot, Vector2.ZERO)
	_app.battle.auto_attack_enabled = selected_id in ["rapid_strikes", "bloodlust"]
	_playing = true

func advance(delta: float) -> void:
	if not active or delta <= 0.0:
		return
	# An unattended preview never reaches the live battle's five-minute result.
	if _app.battle.elapsed >= 240.0:
		reset_trial()
	if not _playing:
		return
	_age += delta
	if not _followup_done and _age >= 1.0:
		_followup_done = true
		if selected_id == "shadow_step":
			_app._cast_skill("mobility", Vector2.ZERO)
		elif selected_id == "empower":
			_app._cast_skill("damage", Vector2.ZERO)
	if repeating and _age >= replay_interval():
		play()

func replay_interval() -> float:
	return float({"rage": 5.8, "shield": 6.8, "regeneration": 5.8, "rapid_strikes": 4.8, "bloodlust": 3.8, "plague": 4.0, "shadow_step": 3.0, "shadow_veil": 2.5}.get(selected_id, 2.4))

func finish() -> void:
	if not active:
		return
	_app._clear_input()
	active = false
	repeating = false
	_playing = false
	_app.battle = _saved_battle
	_app.movement.position = _saved_position
	_app.movement.facing = _saved_facing
	_app.movement.stop()
	_app.hero.reset_pose()
	_app.hero.position = Vector3(_saved_position.x, 0, _saved_position.y)
	_app.battle_view.clear()
	_app.camera_rig.position = _saved_camera
	_app._update_visual_surface()
	_app._update_battle()
	# Resume an interrupted visual windup without accepting or damaging twice.
	if not _saved_battle._pending_cast.is_empty():
		var cast: Dictionary = _saved_battle._pending_cast
		_app.hero.play_combat({"kind": "attack_start", "visual": cast.definition.visual, "direction": cast.direction, "duration": cast.remaining})
	elif _saved_battle._basic_target >= 0:
		_app.hero.play_combat({"kind": "attack_start", "visual": _saved_battle.profession.basic_visual, "direction": _saved_battle.hero_facing, "duration": _saved_battle._basic_windup})
	_saved_battle = null
	_app = null
