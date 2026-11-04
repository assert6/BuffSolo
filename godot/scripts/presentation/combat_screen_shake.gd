class_name CombatScreenShake
extends RefCounted
## Screen-space presentation impulse. Values are pixels, independent of combat RNG.

const BASIC_AMPLITUDE: float = 3.0
const BASIC_DURATION: float = 0.14
const SKILL_AMPLITUDE: float = 4.0
const SKILL_DURATION: float = 0.18

var _amplitude: Vector2 = Vector2.ZERO
var _age: float = 0.0
var _duration: float = 0.0

func handle_event(event: Dictionary) -> void:
	if int(event.get("source_id", -1)) != 0:
		return
	if event.get("kind", "") == "attack":
		_start(Vector2(0, BASIC_AMPLITUDE), BASIC_DURATION)
	elif event.get("kind", "") == "cast" and event.get("slot", "") == "damage":
		_start(Vector2(SKILL_AMPLITUDE, 0), SKILL_DURATION)
	elif event.get("kind", "") == "action_cancel":
		clear()

func _start(amplitude: Vector2, duration: float) -> void:
	# Refresh, never accumulate: fast attacks remain a small bounded impulse.
	_amplitude = amplitude
	_duration = duration
	_age = 0.0

func advance(delta: float) -> Vector2:
	if _duration <= 0.0:
		return Vector2.ZERO
	_age += maxf(0.0, delta)
	if _age >= _duration:
		clear()
		return Vector2.ZERO
	var phase: float = _age / _duration
	return _amplitude * sin(phase * TAU * 1.5) * pow(1.0 - phase, 2.0)

func clear() -> void:
	_amplitude = Vector2.ZERO
	_age = 0.0
	_duration = 0.0
