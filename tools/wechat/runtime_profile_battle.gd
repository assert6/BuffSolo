extends "res://scripts/combat/pve_battle.gd"
## Used only in the final diagnostic phase. Raw phases instantiate PveBattle.
const LABELS: Array[String] = ["Sim", "Units", "Target", "Move", "Queries", "Separate", "Pairs", "Buildings", "HeroYield"]
var profile_usec: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
var profile_calls: Array[int] = [0, 0, 0, 0, 0, 0, 0, 0, 0]
var profiling: bool = false

func _record(index: int, started: int) -> void:
	if started == 0:
		return
	profile_usec[index] += Time.get_ticks_usec() - started
	profile_calls[index] += 1

func profile_report() -> Dictionary:
	var result: Dictionary = {}
	for index: int in range(LABELS.size()):
		result[LABELS[index]] = {"usec": profile_usec[index], "calls": profile_calls[index],
			"ms_per_step": float(profile_usec[index]) / 1000.0 / maxi(1, profile_calls[0])}
	return result

func step(delta: float, player_position: Vector2, facing: Vector2, moving: bool, attack_held: bool) -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super.step(delta, player_position, facing, moving, attack_held)
	_record(0, started)

func _step_units(delta: float) -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super._step_units(delta)
	_record(1, started)

func _unit_target(unit: Dictionary) -> Dictionary:
	var started: int = Time.get_ticks_usec() if profiling else 0
	var result: Dictionary = super._unit_target(unit)
	_record(2, started)
	return result

func _move_unit(unit: Dictionary, goal: Vector2, delta: float) -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super._move_unit(unit, goal, delta)
	_record(3, started)

func _begin_unit_queries() -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super._begin_unit_queries()
	_record(4, started)

func _separate_units() -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super._separate_units()
	_record(5, started)

func _separate_small_wave() -> void:
	var started: int = Time.get_ticks_usec() if profiling else 0
	super._separate_small_wave()
	_record(6, started)

func _project_out_of_buildings(point: Vector2, radius: float) -> Vector2:
	var started: int = Time.get_ticks_usec() if profiling else 0
	var result: Vector2 = super._project_out_of_buildings(point, radius)
	_record(7, started)
	return result

func _project_minion_from_hero(point: Vector2, radius: float, id: int) -> Vector2:
	var started: int = Time.get_ticks_usec() if profiling else 0
	var result: Vector2 = super._project_minion_from_hero(point, radius, id)
	_record(8, started)
	return result
