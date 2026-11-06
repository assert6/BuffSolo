extends SceneTree
## Authoritative room server. No client scenes, input devices, or rendering are used.

const Battle = preload("res://scripts/combat/pvp_battle.gd")
const Catalog = preload("res://scripts/combat/battle_catalog.gd")
const Professions = preload("res://scripts/combat/profession_catalog.gd")
const TICK_HZ: int = 60
const SNAPSHOT_EVERY: int = 3
const INPUT_TIMEOUT: float = 0.35
const MAX_PACKET_BYTES: int = 4096
const MAX_PEERS: int = 256
const MAX_ROOMS: int = 100
const MAX_COMMANDS: int = 64
const MAX_MESSAGES_PER_SECOND: int = 120
const FINISHED_TTL: float = 30.0
const WAITING_TTL: float = 300.0

var port: int = 9080
var bind_address: String = "0.0.0.0"
var reconnect_seconds: float = 20.0
var _listener := TCPServer.new()
var _peers: Dictionary = {}
var _rooms: Dictionary = {}
var _tokens: Dictionary = {}
var _next_peer_id: int = 1
var _crypto := Crypto.new()
var _started: bool = false


func _initialize() -> void:
	# The project's autoloads are client presentation services, never server services.
	for child: Node in root.get_children():
		if child.name in ["AudioManager", "GraphicsManager"]:
			child.free()
	var arguments: PackedStringArray = OS.get_cmdline_user_args()
	for argument: String in arguments:
		if argument.begins_with("--port="):
			port = argument.get_slice("=", 1).to_int()
		elif argument.begins_with("--bind="):
			bind_address = argument.get_slice("=", 1)
		elif argument.begins_with("--reconnect-seconds="):
			reconnect_seconds = argument.get_slice("=", 1).to_float()
	if port < 1 or port > 65535 or reconnect_seconds <= 0.0:
		push_error("Invalid server port or reconnect timeout")
		quit(2)
		return
	if _crypto == null:
		push_error("Secure random provider is unavailable; server cannot issue reconnect credentials")
		quit(1)
		return
	if _crypto.generate_random_bytes(32).size() != 32:
		push_error("Secure random initialization failed")
		quit(1)
		return
	Engine.physics_ticks_per_second = TICK_HZ
	Engine.max_fps = 120
	var error: Error = _listener.listen(port, bind_address)
	if error != OK:
		push_error("Cannot listen on %s:%d: %s" % [bind_address, port, error_string(error)])
		quit(1)
		return
	_started = true
	print("BUFFSOLO_SERVER_READY ws://%s:%d tick=%d snapshot=20 reconnect=%.2f" % [bind_address, port, TICK_HZ, reconnect_seconds])


func _process(_delta: float) -> bool:
	if not _started:
		return false
	var now: float = _now()
	while _listener.is_connection_available():
		var stream: StreamPeerTCP = _listener.take_connection()
		if _peers.size() >= MAX_PEERS:
			stream.disconnect_from_host()
			continue
		stream.set_no_delay(true)
		var socket := WebSocketPeer.new()
		socket.inbound_buffer_size = 16384
		socket.outbound_buffer_size = 1048576
		socket.max_queued_packets = 128
		if socket.accept_stream(stream) != OK:
			stream.disconnect_from_host()
			continue
		_peers[_next_peer_id] = {"socket": socket, "code": "", "player_id": 0, "created": now, "seen": now, "window": now, "count": 0, "closing_since": -1.0}
		_next_peer_id += 1
	for peer_id: int in _peers.keys():
		var peer: Dictionary = _peers[peer_id]
		var socket: WebSocketPeer = peer.socket
		socket.poll()
		# poll() may receive the final data frame and close frame together. The
		# queued leave must still be handled even if the state is no longer OPEN.
		_receive_packets(peer_id, peer, socket, now)
		if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
			if now - float(peer.seen) > 15.0:
				_close(peer_id, "heartbeat_timeout")
		elif socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING and now - float(peer.created) > 5.0:
			socket.close(-1)
		if socket.get_ready_state() == WebSocketPeer.STATE_CLOSING:
			if float(peer.closing_since) < 0.0:
				peer.closing_since = now
			elif now - float(peer.closing_since) > 1.0:
				socket.close(-1)
		if socket.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			# Godot close() can discard an unsent application frame. The explicit
			# close reason preserves the player's leave intent in that case.
			var voluntary: bool = socket.get_close_code() == 1000 and socket.get_close_reason() == "leave"
			_detach(peer_id, voluntary, now)
			_peers.erase(peer_id)
	_housekeeping(now)
	return false


func _receive_packets(peer_id: int, peer: Dictionary, socket: WebSocketPeer, now: float) -> void:
	var processed: int = 0
	while socket.get_available_packet_count() > 0 and processed < MAX_COMMANDS:
		var packet: PackedByteArray = socket.get_packet()
		processed += 1
		if packet.size() > MAX_PACKET_BYTES or not socket.was_string_packet():
			_close(peer_id, "invalid_packet")
			break
		if now - float(peer.window) >= 1.0:
			peer.window = now
			peer.count = 0
		peer.count += 1
		if int(peer.count) > MAX_MESSAGES_PER_SECOND:
			_close(peer_id, "rate_limited")
			break
		var json := JSON.new()
		if json.parse(packet.get_string_from_utf8()) != OK or not json.data is Dictionary:
			_error(peer_id, "invalid_json", "消息必须是 JSON 对象")
			continue
		peer.seen = now
		_handle(peer_id, json.data, now)


func _physics_process(delta: float) -> bool:
	if not _started:
		return false
	var now: float = _now()
	for code: String in _rooms.keys():
		var room: Dictionary = _rooms[code]
		if room.battle == null or int(room.battle.winner_id) != 0:
			continue
		var inputs: Dictionary = {}
		for player: Dictionary in room.players:
			var attack_pressed: bool = false
			for command: Dictionary in player.commands:
				match command.type:
					"input":
						# A quick tap can send press+release between two server ticks.
						# Preserve its rising edge without changing the final held state.
						attack_pressed = attack_pressed or (bool(command.attack) and not bool(player.input.attack))
						player.input = {"move": command.move, "attack": command.attack, "aiming": command.aiming}
						player.input_at = command.received_at
					"cast":
						room.battle.cast(player.id, command.slot, command.direction)
					"choose_card":
						room.battle.choose_card(player.id, command.card_id, command.draft_id)
				player.ack = command.seq
			player.commands.clear()
			if now - float(player.input_at) > INPUT_TIMEOUT or int(player.peer_id) == 0:
				player.input = _empty_input()
				attack_pressed = false
			var tick_input: Dictionary = player.input.duplicate()
			if attack_pressed:
				tick_input.attack = true
			inputs[player.id] = tick_input
		room.battle.step(delta, inputs)
		# Consume once per room, not once per viewer; retain events until broadcast.
		room.events.append_array(room.battle.consume_events())
		room.tick += 1
		if int(room.tick) % SNAPSHOT_EVERY == 0 or int(room.battle.winner_id) != 0:
			_broadcast_snapshot(room)
		if int(room.battle.winner_id) != 0:
			room.finished_at = now
	return false


func _handle(peer_id: int, message: Dictionary, now: float) -> void:
	if message.get("v") != 1 or not message.get("type") is String:
		_error(peer_id, "protocol_version", "需要协议版本 v:1")
		return
	var kind: String = message.type
	if kind == "ping":
		_send(peer_id, {"type": "pong", "time": message.get("time"), "server_time": now})
		return
	if kind == "join":
		_join(peer_id, message, now)
		return
	if kind == "resume":
		_resume(peer_id, message, now)
		return
	if kind in ["leave", "cancel"]:
		_detach(peer_id, true, now)
		return
	var peer: Dictionary = _peers[peer_id]
	if str(peer.code).is_empty() or not _rooms.has(peer.code):
		_error(peer_id, "not_in_room", "请先输入房间号")
		return
	var room: Dictionary = _rooms[peer.code]
	if room.battle == null or int(room.battle.winner_id) != 0:
		_error(peer_id, "not_playing", "对局尚未开始或已经结束")
		return
	var player: Dictionary = room.players[int(peer.player_id) - 1]
	if not _integer(message.get("seq")) or int(message.seq) <= int(player.last_seq) or float(message.seq) > 2147483647.0:
		_error(peer_id, "invalid_sequence", "输入序号必须递增")
		return
	if player.commands.size() >= MAX_COMMANDS:
		_close(peer_id, "command_queue_full")
		return
	var command: Dictionary = {"type": kind, "seq": int(message.seq), "received_at": now}
	match kind:
		"input":
			if not _vector(message.get("move")) or not message.get("attack", false) is bool or not message.get("aiming", false) is bool:
				_error(peer_id, "invalid_input", "移动和攻击参数无效")
				return
			command.move = Vector2(float(message.move[0]), float(message.move[1])).limit_length(1.0)
			command.attack = message.get("attack", false)
			command.aiming = message.get("aiming", false)
		"cast":
			if not message.get("slot") is String or not message.slot in ["damage", "buff", "mobility"] or not _vector(message.get("direction")):
				_error(peer_id, "invalid_cast", "技能槽或方向无效")
				return
			command.slot = message.slot
			command.direction = Vector2(float(message.direction[0]), float(message.direction[1])).limit_length(1.0)
		"choose_card":
			if not message.get("card_id") is String or str(message.card_id).length() > 80 or not _integer(message.get("draft_id")):
				_error(peer_id, "invalid_card", "强化选择参数无效")
				return
			command.card_id = message.card_id
			command.draft_id = int(message.draft_id)
		_:
			_error(peer_id, "unknown_message", "未知消息类型")
			return
	player.last_seq = command.seq
	player.commands.append(command)


func _join(peer_id: int, message: Dictionary, now: float) -> void:
	var peer: Dictionary = _peers[peer_id]
	if not str(peer.code).is_empty():
		_error(peer_id, "already_joined", "已经在房间中")
		return
	var code_value: Variant = message.get("code")
	if not code_value is String or not _valid_code(code_value):
		_error(peer_id, "invalid_code", "房间号必须是四位数字")
		return
	var code: String = code_value
	var profession_value: Variant = message.get("profession_id", "warrior")
	var loadout_value: Variant = message.get("loadout", {})
	if not profession_value is String or not Professions.supports(profession_value) or not loadout_value is Dictionary:
		_error(peer_id, "invalid_profile", "职业或技能配置无效")
		return
	for slot: Variant in loadout_value:
		if not slot in ["damage", "buff", "mobility"] or not loadout_value[slot] is String or Catalog.skill(loadout_value[slot]).get("slot", "") != slot:
			_error(peer_id, "invalid_profile", "职业或技能配置无效")
			return
	if _rooms.has(code) and (_rooms[code].battle != null or _rooms[code].players.size() >= 2):
		_error(peer_id, "room_full", "该房间已在对战，请使用其他号码")
		return
	if not _rooms.has(code):
		if _rooms.size() >= MAX_ROOMS:
			_error(peer_id, "server_full", "当前服务器房间已满")
			return
		_rooms[code] = {"code": code, "created": now, "players": [], "battle": null, "events": [], "tick": 0, "finished_at": -1.0}
	var room: Dictionary = _rooms[code]
	var player_id: int = room.players.size() + 1
	var token: String = _crypto.generate_random_bytes(32).hex_encode()
	var player: Dictionary = {"id": player_id, "peer_id": peer_id, "token": token, "profile": {"profession_id": profession_value, "loadout": Catalog.sanitize_loadout(loadout_value)}, "last_seq": 0, "ack": 0, "input": _empty_input(), "input_at": now, "commands": [], "deadline": -1.0, "left": false}
	room.players.append(player)
	_tokens[token] = {"code": code, "player_id": player_id}
	peer.code = code
	peer.player_id = player_id
	if room.players.size() == 1:
		_send(peer_id, {"type": "waiting", "code": code})
		return
	var profiles: Array[Dictionary] = []
	for participant: Dictionary in room.players:
		profiles.append(participant.profile)
	room.battle = Battle.new(profiles)
	for participant: Dictionary in room.players:
		_send_matched(room, participant, false)
	room.events.append_array(room.battle.consume_events())
	_broadcast_snapshot(room)
	print("MATCH_STARTED code=%s" % code)


func _resume(peer_id: int, message: Dictionary, now: float) -> void:
	var peer: Dictionary = _peers[peer_id]
	var token: Variant = message.get("token")
	if not str(peer.code).is_empty() or not token is String or not _tokens.has(token):
		_error(peer_id, "invalid_resume", "重连凭证无效")
		return
	var reference: Dictionary = _tokens[token]
	if not _rooms.has(reference.code):
		_error(peer_id, "invalid_resume", "对局已结束")
		return
	var room: Dictionary = _rooms[reference.code]
	var player: Dictionary = room.players[int(reference.player_id) - 1]
	if room.battle == null or int(player.peer_id) != 0 or bool(player.left) or (float(player.deadline) >= 0.0 and now >= float(player.deadline)):
		_error(peer_id, "invalid_resume", "无法恢复该连接")
		return
	player.peer_id = peer_id
	player.deadline = -1.0
	player.input_at = now
	player.input = _empty_input()
	peer.code = reference.code
	peer.player_id = player.id
	_send_matched(room, player, true)
	_send_snapshot(room, player, [])


func _send_matched(room: Dictionary, player: Dictionary, resumed: bool) -> void:
	var profiles: Array = []
	for participant: Dictionary in room.players:
		profiles.append(participant.profile)
	_send(player.peer_id, {"type": "matched", "code": room.code, "player_id": player.id, "resume_token": player.token, "profiles": profiles, "resumed": resumed, "ack": player.ack, "last_seq": player.last_seq})


func _detach(peer_id: int, voluntary: bool, now: float) -> void:
	if not _peers.has(peer_id):
		return
	var peer: Dictionary = _peers[peer_id]
	var code: String = peer.code
	if code.is_empty() or not _rooms.has(code):
		return
	var room: Dictionary = _rooms[code]
	var player: Dictionary = room.players[int(peer.player_id) - 1]
	peer.code = ""
	peer.player_id = 0
	player.peer_id = 0
	player.input = _empty_input()
	player.commands.clear()
	player.deadline = now + reconnect_seconds
	if room.battle == null:
		_remove_room(code)
		return
	if voluntary:
		player.left = true
		_tokens.erase(player.token)
		if int(room.battle.winner_id) == 0:
			_finish_forfeit(room, player.id, "leave", now)
	if bool(room.players[0].left) and bool(room.players[1].left):
		_remove_room(code)


func _housekeeping(now: float) -> void:
	for code: String in _rooms.keys():
		var room: Dictionary = _rooms[code]
		if room.battle == null:
			if now - float(room.created) >= WAITING_TTL:
				_error(room.players[0].peer_id, "waiting_timeout", "等待超时，请重新输入房间号")
				_remove_room(code)
			continue
		if int(room.battle.winner_id) == 0:
			for player: Dictionary in room.players:
				if int(player.peer_id) == 0 and float(player.deadline) >= 0.0 and now >= float(player.deadline):
					_finish_forfeit(room, player.id, "disconnect_timeout", now)
					break
		if float(room.finished_at) >= 0.0 and now - float(room.finished_at) >= FINISHED_TTL:
			_remove_room(code)


func _finish_forfeit(room: Dictionary, player_id: int, reason: String, now: float) -> void:
	room.battle.forfeit(player_id, reason)
	room.events.append_array(room.battle.consume_events())
	room.finished_at = now
	_broadcast_snapshot(room)


func _broadcast_snapshot(room: Dictionary) -> void:
	var events: Array = room.events.duplicate(true)
	room.events.clear()
	for player: Dictionary in room.players:
		_send_snapshot(room, player, events)


func _send_snapshot(room: Dictionary, player: Dictionary, events: Array) -> void:
	if int(player.peer_id) == 0:
		return
	var state: Dictionary = room.battle.snapshot(player.id)
	state["server_tick"] = room.tick
	state["connections"] = room.players.map(func(p: Dictionary): return {"player_id": p.id, "connected": int(p.peer_id) != 0})
	_send(player.peer_id, {"type": "snapshot", "state": state, "events": events, "ack": player.ack})


func _remove_room(code: String) -> void:
	if not _rooms.has(code):
		return
	for player: Dictionary in _rooms[code].players:
		_tokens.erase(player.token)
		if _peers.has(player.peer_id):
			_peers[player.peer_id].code = ""
			_peers[player.peer_id].player_id = 0
	_rooms.erase(code)


func _send(peer_id: int, message: Dictionary) -> void:
	if not _peers.has(peer_id):
		return
	var socket: WebSocketPeer = _peers[peer_id].socket
	if socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	if socket.get_current_outbound_buffered_amount() > 524288:
		_close(peer_id, "slow_receiver")
		return
	message["v"] = 1
	if socket.send_text(JSON.stringify(_wire(message))) != OK:
		_close(peer_id, "send_failed")


func _error(peer_id: int, code: String, message: String) -> void:
	_send(peer_id, {"type": "error", "code": code, "message": message})


func _close(peer_id: int, reason: String) -> void:
	var socket: WebSocketPeer = _peers[peer_id].socket
	socket.close(1008, reason)
	# Stop movement immediately; don't wait for the close handshake to finish.
	_detach(peer_id, false, _now())


static func _wire(value: Variant) -> Variant:
	if value is Vector2:
		return [value.x, value.y]
	if value is Dictionary:
		var output: Dictionary = {}
		for key: Variant in value:
			output[str(key)] = _wire(value[key])
		return output
	if value is Array:
		var output: Array = []
		for item: Variant in value:
			output.append(_wire(item))
		return output
	return value


static func _integer(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) == floorf(float(value))


static func _vector(value: Variant) -> bool:
	if not value is Array or value.size() != 2:
		return false
	for coordinate: Variant in value:
		if not (coordinate is int or coordinate is float) or not is_finite(float(coordinate)) or absf(float(coordinate)) > 1.001:
			return false
	return true


static func _valid_code(code: String) -> bool:
	if code.length() != 4:
		return false
	for index: int in range(4):
		if code.unicode_at(index) < 48 or code.unicode_at(index) > 57:
			return false
	return true


static func _empty_input() -> Dictionary:
	# The simulation's idle auto-attack is gated by aiming. A disconnected/stalled
	# client must not start new attacks while its existing actions keep resolving.
	return {"move": Vector2.ZERO, "attack": false, "aiming": true}


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0
