extends SceneTree
## Reproduce the actual Godot WebSocketPeer send-then-close behavior.

var _url: String = "ws://127.0.0.1:9080"
var _sockets: Array[WebSocketPeer] = []
var _joined: Array[bool] = [false, false]
var _matched: Array[bool] = [false, false]
var _case: int = 0
var _case_started: float = 0.0
var _closed_at: float = -1.0
var _checks: int = 0


func _initialize() -> void:
	for child: Node in root.get_children():
		if child.name in ["AudioManager", "GraphicsManager"]:
			child.free()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--url="):
			_url = argument.trim_prefix("--url=")
	Engine.max_fps = 120
	_start_case()


func _start_case() -> void:
	_sockets.clear()
	_joined = [false, false]
	_matched = [false, false]
	_closed_at = -1.0
	_case_started = Time.get_ticks_msec() / 1000.0
	for index: int in range(2):
		var socket := WebSocketPeer.new()
		if socket.connect_to_url(_url) != OK:
			_fail("Cannot connect Godot peer")
			return
		_sockets.append(socket)


func _process(_delta: float) -> bool:
	var now: float = Time.get_ticks_msec() / 1000.0
	if now - _case_started > 6.0:
		_fail("Godot close case %d startup/response timeout" % _case)
		return false
	for index: int in range(_sockets.size()):
		var socket: WebSocketPeer = _sockets[index]
		socket.poll()
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN and not _joined[index] and (index == 0 or _joined[0]):
			socket.send_text(JSON.stringify({"v": 1, "type": "join", "code": "66%02d" % _case}))
			_joined[index] = true
		while socket.get_available_packet_count() > 0:
			var message: Variant = JSON.parse_string(socket.get_packet().get_string_from_utf8())
			if not message is Dictionary:
				_fail("Invalid server message")
				return false
			if message.type == "matched":
				_matched[index] = true
			elif message.type == "error":
				_fail(str(message))
				return false
			elif index == 1 and message.type == "snapshot" and int(message.state.winner_id) != 0:
				if message.state.result != "leave" or int(message.state.winner_id) != 2 or _closed_at < 0.0 or now - _closed_at >= 0.8:
					_fail("Immediate close did not cause immediate leave: %s" % str(message.state.result))
					return false
				_checks += 1
				print("PASS native Godot close case %d resolved in %.3f seconds" % [_case, now - _closed_at])
				_sockets[1].close(1000, "leave")
				_sockets[1].poll()
				_case += 1
				if _case == 2:
					print("Godot close integration: %d checks passed" % _checks)
					quit(0)
				else:
					_start_case()
				return false
	if _matched[0] and _matched[1] and _closed_at < 0.0:
		if _case == 0:
			# Same sequence as the real client: close may overtake unsent leave.
			_sockets[0].send_text(JSON.stringify({"v": 1, "type": "leave"}))
		_sockets[0].close(1000, "leave")
		_closed_at = now
	if _closed_at >= 0.0 and now - _closed_at >= 0.8:
		_fail("Godot close waited for disconnect timeout instead of immediate leave")
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
