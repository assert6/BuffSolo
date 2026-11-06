extends "main.gd"
## Exercise the production command queue/tick driver with a recording simulation.
## This controls tick boundaries precisely; no extra network protocol is exposed.

class RecordingBattle:
	extends RefCounted
	var winner_id: int = 0
	var frames: Array[Dictionary] = []
	func step(_delta: float, inputs: Dictionary) -> void:
		frames.append(inputs.duplicate(true))
	func consume_events() -> Array:
		return []
	func snapshot(_viewer_id: int) -> Dictionary:
		return {}

var _failures: int = 0
var _checks: int = 0


func _initialize() -> void:
	for child: Node in root.get_children():
		if child.name in ["AudioManager", "GraphicsManager"]:
			child.free()
	_test_short_tap()
	_test_held_and_release()
	_test_multiple_edges()
	_test_stale_and_disconnected()
	print("Server input edges: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures else 0)


func _fixture() -> RecordingBattle:
	_started = true
	_peers = {1: {"socket": WebSocketPeer.new(), "code": "1234", "player_id": 1}}
	var battle := RecordingBattle.new()
	var participants: Array = []
	for player_id: int in [1, 2]:
		participants.append({"id": player_id, "peer_id": 1 if player_id == 1 else 0,
			"input": _empty_input(), "input_at": _now(), "commands": [], "last_seq": 0,
			"ack": 0, "deadline": -1.0, "left": false, "token": "test-%d" % player_id})
	_rooms = {"1234": {"code": "1234", "battle": battle, "players": participants,
		"events": [], "tick": 0, "finished_at": -1.0}}
	return battle


func _input_message(seq: int, attack: bool, received_at: float = -1.0) -> void:
	_handle(1, {"v": 1, "type": "input", "seq": seq, "move": [0, 0],
		"attack": attack, "aiming": true}, _now() if received_at < 0.0 else received_at)


func _tick() -> void:
	_physics_process(1.0 / 60.0)


func _test_short_tap() -> void:
	var battle: RecordingBattle = _fixture()
	_input_message(1, true)
	_input_message(2, false)
	_tick()
	_check(bool(battle.frames[0][1].attack), "press then release in one tick preserves one attack")
	_check(not bool(_rooms["1234"].players[0].input.attack), "stored held state remains released")
	_check(int(_rooms["1234"].players[0].ack) == 2, "both input messages are acknowledged")
	_tick()
	_check(not bool(battle.frames[1][1].attack), "short tap does not repeat on following tick")


func _test_held_and_release() -> void:
	var battle: RecordingBattle = _fixture()
	_input_message(1, true)
	_tick()
	_tick()
	_check(bool(battle.frames[0][1].attack) and bool(battle.frames[1][1].attack), "held input remains active across ticks")
	_input_message(2, false)
	_tick()
	_check(not bool(battle.frames[2][1].attack), "release in a later tick stops held input")


func _test_multiple_edges() -> void:
	var battle: RecordingBattle = _fixture()
	_input_message(1, false)
	_tick()
	_check(not bool(battle.frames[0][1].attack), "release without press does not manufacture an attack")
	_input_message(2, true)
	_input_message(3, false)
	_input_message(4, true)
	_input_message(5, false)
	_tick()
	_tick()
	_check(bool(battle.frames[1][1].attack) and not bool(battle.frames[2][1].attack), "multiple sub-tick taps produce a single tick intent, not a replay queue")


func _test_stale_and_disconnected() -> void:
	var battle: RecordingBattle = _fixture()
	_input_message(1, true)
	_input_message(2, false)
	# Age accepted input before dispatch; the timeout still overrides the edge.
	for command: Dictionary in _rooms["1234"].players[0].commands:
		command.received_at = _now() - 1.0
	_tick()
	_check(not bool(battle.frames[0][1].attack), "expired input does not replay a press edge")
	battle = _fixture()
	_input_message(1, true)
	_input_message(2, false)
	_detach(1, false, _now())
	_tick()
	_check(not bool(battle.frames[0][1].attack) and bool(battle.frames[0][1].aiming), "disconnect clears queued edge and suppresses auto attack")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error(message)
