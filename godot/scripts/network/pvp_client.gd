class_name PvpClient
extends Node
## Persistent transport. The server owns the clock, identities and battle results.

signal status_changed(status: String, message: String)
signal matched(data: Dictionary)
signal snapshot_received(state: Dictionary, events: Array)

const PROTOCOL: int = 1
const PORT: int = 9080
const DEFAULT_ENDPOINT: String = "wss://assert6.com/pvp"
const SETTINGS_VERSION: int = 2
var endpoint: String = ""
var room_code: String = ""
var player_id: int = 0
var resume_token: String = ""
var sequence: int = 0
var latest_state: Dictionary = {}
var connected: bool = false
var in_match: bool = false
var latency_ms: int = 0
var _socket: WebSocketPeer
var _request: Dictionary = {}
var _sent_request: bool = false
var _connecting_at: int = 0
var _retry_at: int = 0
var _reconnect_until: int = 0
var _last_ping: int = 0
var _last_packet: int = 0
var _active: bool = false
var _closing_sockets: Array[Dictionary] = []

static func endpoint_override() -> String:
	var configured: String = OS.get_environment("BUFFSOLO_SERVER").strip_edges()
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--server-url="):
			configured = argument.trim_prefix("--server-url=").strip_edges()
	if not configured.is_empty():
		return configured
	if OS.has_feature("web"):
		var address = JavaScriptBridge.eval("new URLSearchParams(location.search).get('server') || ''")
		if address is String and not address.is_empty():
			return address.strip_edges()
	return ""

static func default_endpoint() -> String:
	var configured: String = endpoint_override()
	return DEFAULT_ENDPOINT if configured.is_empty() else configured

static func endpoint_from_settings(settings: ConfigFile) -> String:
	var configured: String = endpoint_override()
	if not configured.is_empty():
		return configured
	if OS.has_feature("web"):
		return DEFAULT_ENDPOINT
	var saved: String = str(settings.get_value("connection", "server", DEFAULT_ENDPOINT)).strip_edges()
	# Old clients could save the pre-filled loopback address. New explicit
	# selections carry a version so local development remains possible.
	if saved == "ws://127.0.0.1:9080" and int(settings.get_value("connection", "version", 1)) < SETTINGS_VERSION:
		return DEFAULT_ENDPOINT
	return saved if saved.begins_with("ws://") or saved.begins_with("wss://") else DEFAULT_ENDPOINT

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if endpoint.is_empty():
		endpoint = default_endpoint()

func join(code: String, profession: String, loadout: Dictionary) -> void:
	leave()
	if code.length() != 4 or not code.is_valid_int() or code.contains("-") or code.contains("+"):
		status_changed.emit("error", "请输入四位数字")
		return
	if not endpoint.begins_with("ws://") and not endpoint.begins_with("wss://"):
		status_changed.emit("error", "连接地址需要以 ws:// 或 wss:// 开头")
		return
	room_code = code
	_request = {"type": "join", "code": code, "profession_id": profession, "loadout": loadout}
	_active = true
	status_changed.emit("connecting", "正在连接对战服务器…")
	_connect()

func _connect() -> void:
	_socket = WebSocketPeer.new()
	_socket.inbound_buffer_size = 1048576
	_socket.outbound_buffer_size = 262144
	_socket.max_queued_packets = 512
	_sent_request = false
	connected = false
	_connecting_at = Time.get_ticks_msec()
	_last_packet = _connecting_at
	var error: Error = _socket.connect_to_url(endpoint)
	if error != OK:
		_connection_lost()

func _process(_delta: float) -> void:
	for index: int in range(_closing_sockets.size() - 1, -1, -1):
		var closing: Dictionary = _closing_sockets[index]
		closing.socket.poll()
		if closing.socket.get_ready_state() == WebSocketPeer.STATE_CLOSED or Time.get_ticks_msec() >= int(closing.deadline):
			_closing_sockets.remove_at(index)
	if not _active:
		return
	var now: int = Time.get_ticks_msec()
	if _reconnect_until > 0 and now >= _reconnect_until:
		_fail("重连超时，请返回首页重新匹配")
		return
	if _retry_at > 0:
		if now >= _retry_at:
			_retry_at = 0
			_connect()
		return
	if _socket == null:
		return
	_socket.poll()
	var state: int = _socket.get_ready_state()
	if state == WebSocketPeer.STATE_OPEN:
		connected = true
		if not _sent_request:
			if not OS.has_feature("web"):
				_socket.set_no_delay(true)
			_sent_request = true
			_send({"type": "resume", "token": resume_token} if not resume_token.is_empty() else _request)
		while _socket.get_available_packet_count() > 0:
			var bytes: PackedByteArray = _socket.get_packet()
			if bytes.size() > 1048576:
				_fail("服务器消息超过限制")
				return
			var value = JSON.parse_string(bytes.get_string_from_utf8())
			if value is Dictionary:
				_last_packet = now
				_receive(value)
		if not _active:
			return
		if now - _last_ping >= 3000:
			_last_ping = now
			_send({"type": "ping", "time": now})
		if now - _last_packet > 8000:
			_socket.close()
			_connection_lost()
	elif state == WebSocketPeer.STATE_CLOSED:
		_connection_lost()
	elif now - _connecting_at > 8000:
		_socket.close()
		_connection_lost()

func _receive(message: Dictionary) -> void:
	if int(message.get("v", PROTOCOL)) != PROTOCOL:
		_fail("对战版本不一致，请更新客户端")
		return
	match str(message.get("type", "")):
		"waiting":
			status_changed.emit("waiting", "等待对方输入相同号码…")
		"matched":
			player_id = int(message.get("player_id", 0))
			room_code = str(message.get("code", room_code))
			resume_token = str(message.get("resume_token", ""))
			sequence = maxi(sequence, int(message.get("last_seq", message.get("ack", 0))))
			in_match = true
			_reconnect_until = 0
			matched.emit(message)
			status_changed.emit("matched", "对手已就位")
		"snapshot":
			var decoded: Dictionary = _decode(message.get("state", {}))
			if not latest_state.is_empty() and int(decoded.get("tick", 0)) < int(latest_state.get("tick", 0)):
				return
			latest_state = decoded
			snapshot_received.emit(decoded, _decode(message.get("events", [])))
		"pong":
			latency_ms = maxi(0, Time.get_ticks_msec() - int(message.get("time", _last_ping)))
		"error":
			var detail: String = str(message.get("message", "连接失败，请重试"))
			if not in_match or _reconnect_until > 0:
				_fail(detail)
			else:
				status_changed.emit("notice", detail)

func send_input(move: Vector2, attack: bool, aiming: bool) -> void:
	_command({"type": "input", "move": [move.x, move.y], "attack": attack, "aiming": aiming})

func cast(slot: String, direction: Vector2) -> void:
	_command({"type": "cast", "slot": slot, "direction": [direction.x, direction.y]})

func choose_card(card_id: String, draft_id: int) -> void:
	_command({"type": "choose_card", "card_id": card_id, "draft_id": draft_id})

func _command(message: Dictionary) -> void:
	if not connected or not in_match or _reconnect_until > 0 or int(latest_state.get("winner_id", 0)) != 0:
		return
	sequence += 1
	message["seq"] = sequence
	_send(message)

func _send(message: Dictionary) -> void:
	if _socket == null or _socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	message["v"] = PROTOCOL
	_socket.send_text(JSON.stringify(message))

func _connection_lost() -> void:
	connected = false
	if not in_match or resume_token.is_empty():
		_fail("无法连接对战服务器，请检查连接设置")
		return
	if _reconnect_until == 0:
		_reconnect_until = Time.get_ticks_msec() + 20000
		status_changed.emit("reconnecting", "连接中断，正在重连…战斗仍在继续")
	_retry_at = Time.get_ticks_msec() + 1000
	_socket = null

func _fail(message: String) -> void:
	_active = false
	connected = false
	if _socket != null:
		_socket.close()
	status_changed.emit("error", message)

func leave() -> void:
	_send({"type": "leave"})
	if _socket != null:
		_socket.poll()
		_socket.close(1000, "leave")
		_closing_sockets.append({"socket": _socket, "deadline": Time.get_ticks_msec() + 2000})
	_socket = null
	_active = false
	connected = false
	in_match = false
	player_id = 0
	resume_token = ""
	sequence = 0
	latest_state = {}
	_retry_at = 0
	_reconnect_until = 0

static func _decode(value: Variant, key: String = "") -> Variant:
	if value is Dictionary:
		var result: Dictionary = {}
		for field in value:
			result[field] = _decode(value[field], str(field))
		return result
	if value is Array:
		if key in ["position", "hero_position", "hero_facing", "facing", "direction", "origin", "endpoint", "target", "target_position", "start_position", "impact_position", "velocity", "from", "to"] and value.size() == 2 and (value[0] is float or value[0] is int):
			return Vector2(float(value[0]), float(value[1]))
		var result: Array = []
		for item in value:
			result.append(_decode(item))
		return result
	return value

func _exit_tree() -> void:
	leave()
