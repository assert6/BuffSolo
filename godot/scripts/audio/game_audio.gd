extends Node
## Persistent audio presentation. Combat events remain the only source of battle cues.

signal settings_changed
signal cue_played(cue: String)

const MUSIC_PATHS: Dictionary = {"lobby": "res://assets/audio/music/lobby.mp3", "battle": "res://assets/audio/music/battle.ogg"}
const CUES: Array[String] = ["ui_click", "swing", "swing_alt", "hit", "cast_magic", "dash", "heal", "level_up", "boss_spawn", "victory", "defeat", "bow"]
const VOICE_LIMIT: int = 12
const SETTINGS_PATH: String = "user://audio_settings.cfg"

var music_volume: float = 0.35
var sfx_volume: float = 0.75
var muted: bool = false
var _music: Array[AudioStreamPlayer] = []
var _voices: Array[AudioStreamPlayer] = []
var _streams: Dictionary = {}
var _music_streams: Dictionary = {}
var _context: String = ""
var _active_music: int = 0
var _music_name: String = ""
var _fade: Tween
var _save_timer: Timer
var _next_allowed: Dictionary = {}
var _last_event_id: int = 0
var _alternate_basic_attack: bool = false
var _battle_paused: bool = false
var _battle_ended: bool = false
var _focused: bool = true
var _unlocked: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 48621
	_unlocked = not OS.has_feature("web")
	_ensure_bus("Music")
	_ensure_bus("SFX")
	_load_settings()
	for cue: String in CUES:
		_streams[cue] = load("res://assets/audio/sfx/%s.wav" % cue) as AudioStream
	for key: String in MUSIC_PATHS:
		var stream: AudioStream = load(MUSIC_PATHS[key]) as AudioStream
		if stream is AudioStreamOggVorbis:
			stream = stream.duplicate() as AudioStreamOggVorbis
			(stream as AudioStreamOggVorbis).loop = true
		elif stream is AudioStreamMP3:
			stream = stream.duplicate() as AudioStreamMP3
			(stream as AudioStreamMP3).loop = true
		_music_streams[key] = stream
	for index: int in range(2):
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.name = "Music%d" % index
		player.bus = "Music"
		player.volume_db = -60.0
		add_child(player)
		_music.append(player)
	for index: int in range(VOICE_LIMIT):
		var voice: AudioStreamPlayer = AudioStreamPlayer.new()
		voice.name = "Sound%d" % index
		voice.bus = "SFX"
		add_child(voice)
		_voices.append(voice)
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.25
	_save_timer.timeout.connect(_save_settings)
	add_child(_save_timer)
	_apply_volumes()
	get_tree().node_added.connect(_on_node_added)


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	# Growing the layout preserves Web sample-bus ordering in Godot 4.7.
	AudioServer.bus_count += 1
	var index: int = AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	AudioServer.set_bus_send(index, "Master")


func _on_node_added(node: Node) -> void:
	if not node is BaseButton:
		return
	var button: BaseButton = node as BaseButton
	if button.mouse_filter == Control.MOUSE_FILTER_IGNORE and button.focus_mode == Control.FOCUS_NONE:
		return
	if not button.pressed.is_connected(_on_ui_pressed):
		button.pressed.connect(_on_ui_pressed)


func _on_ui_pressed() -> void:
	play_cue("ui_click", 0.38, 1.0, 3, "ui", 45, true)


func _input(event: InputEvent) -> void:
	if not _unlocked and ((event is InputEventScreenTouch and event.pressed) or (event is InputEventMouseButton and event.pressed) or (event is InputEventKey and event.pressed)):
		_unlocked = true
		_switch_music(_context)


func set_context(value: String) -> void:
	if _context != value:
		stop_effects()
		_last_event_id = 0
	_context = value
	_battle_paused = false
	_battle_ended = false
	_apply_volumes()
	_switch_music(value)


func begin_battle() -> void:
	stop_effects()
	_last_event_id = 0
	_alternate_basic_attack = false
	set_context("battle")


func leave_battle() -> void:
	if _context == "battle":
		set_context("")


func _switch_music(value: String) -> void:
	if not _unlocked or not _focused or _music.is_empty():
		return
	if value == _music_name and _music[_active_music].playing:
		return
	if _fade != null and _fade.is_valid():
		_fade.kill()
	# A rapid scene change can interrupt a crossfade; discard its older voice.
	_music[1 - _active_music].stop()
	var previous: AudioStreamPlayer = _music[_active_music]
	_fade = create_tween().set_parallel(true)
	_fade.tween_property(previous, "volume_db", -60.0, 0.45)
	_music_name = value
	if not _music_streams.has(value) or _music_streams[value] == null:
		_fade.chain().tween_callback(previous.stop)
		return
	_active_music = 1 - _active_music
	var next: AudioStreamPlayer = _music[_active_music]
	next.stop()
	next.stream = _music_streams[value]
	next.volume_db = -60.0
	next.stream_paused = false
	next.play()
	_fade.tween_property(next, "volume_db", -8.0, 0.6)
	_fade.chain().tween_callback(previous.stop)


func set_battle_paused(value: bool) -> void:
	if _battle_paused == value:
		return
	_battle_paused = value
	if value:
		stop_effects()
	_apply_volumes()


func play_result(won: bool) -> void:
	if _battle_ended:
		return
	_battle_ended = true
	stop_effects()
	play_cue("victory" if won else "defeat", 0.75, 1.0, 4, "result", 0, true)


func handle_battle_event(event: Dictionary, listener: Vector2) -> void:
	var id: int = int(event.get("event_id", 0))
	if id > 0 and id <= _last_event_id:
		return
	_last_event_id = maxi(_last_event_id, id)
	if _context != "battle" or _battle_ended:
		return
	var kind: String = str(event.get("kind", ""))
	var source: int = int(event.get("source_id", -1))
	var target: int = int(event.get("target_id", -1))
	var visual: String = str(event.get("visual", ""))
	var point: Vector2 = event.get("position", listener)
	var distance: float = point.distance_to(listener)
	var personal: bool = source == 0 or target == 0
	var gain: float = 0.72 if personal else 0.28 / (1.0 + distance * 0.25)
	if distance > 16.0 and not personal and kind not in ["level", "boss_spawn"]:
		return
	match kind:
		"attack_start":
			if visual == "projectile":
				if source == 0:
					_play_basic_attack("bow", gain)
				else:
					play_cue("bow", gain, 1.0, 2 if personal else 0, "bow", 70)
		"attack":
			if visual != "projectile":
				if source == 0:
					_play_basic_attack("swing", gain)
				else:
					play_cue("swing", gain, 0.65 if visual == "boss" else 1.0, 2 if personal else 0, "unit_swing", 70)
		"hit":
			if float(event.get("amount", 0.0)) > 0.0 or float(event.get("absorbed", 0.0)) > 0.0:
				play_cue("hit", gain, 0.85 if target == 0 else 1.05, 2 if personal else 0, "hero_hit" if personal else "unit_hit", 65 if personal else 140)
		"cast":
			var cue: String = "dash" if visual in ["flash", "shadow_step", "shadow_veil", "flying_kick"] else ("swing" if visual in ["whirlwind", "earth_slash"] else "cast_magic")
			play_cue(cue, gain, 0.8 if visual == "boss" else 1.0, 2, "cast", 70)
		"mobility_start":
			play_cue("dash", gain, 1.0, 2, "cast", 70)
		"heal":
			if float(event.get("amount", 0.0)) > 0.0:
				play_cue("heal", 0.30, 1.0, 1, "heal", 180)
		"level":
			play_cue("level_up", 0.6, 1.0, 3, "level", 200, true)
		"boss_spawn":
			play_cue("boss_spawn", 0.65, 1.0, 3, "boss", 500, true)
		"death":
			if target == 0:
				play_cue("defeat", 0.45, 1.1, 3, "death", 500)
		"respawn":
			play_cue("heal", 0.5, 0.85, 2, "respawn", 500)


func _play_basic_attack(base_cue: String, gain: float) -> void:
	var cue: String = "swing_alt" if _alternate_basic_attack else base_cue
	# Only audible attacks advance the pair; skills and crowd sounds never do.
	if play_cue(cue, gain, 1.0, 2, "hero_swing", 70):
		_alternate_basic_attack = not _alternate_basic_attack


func play_cue(cue: String, gain: float = 1.0, pitch: float = 1.0, priority: int = 1, throttle_key: String = "", interval_ms: int = 60, allow_paused: bool = false) -> bool:
	if muted or sfx_volume <= 0.0 or not _focused or not _unlocked or (_battle_paused and not allow_paused) or _streams.get(cue) == null:
		return false
	var key: String = cue if throttle_key.is_empty() else throttle_key
	var now: int = Time.get_ticks_msec()
	if now < int(_next_allowed.get(key, 0)):
		return false
	var selected: AudioStreamPlayer
	for voice: AudioStreamPlayer in _voices:
		if not voice.playing:
			selected = voice
			break
		if int(voice.get_meta("priority", 0)) < priority and (selected == null or int(voice.get_meta("priority", 0)) < int(selected.get_meta("priority", 0))):
			selected = voice
	if selected == null:
		return false
	_next_allowed[key] = now + interval_ms
	selected.stop()
	selected.stream = _streams[cue]
	selected.volume_db = linear_to_db(clampf(gain, 0.0001, 1.0))
	selected.pitch_scale = pitch * _rng.randf_range(0.97, 1.03)
	selected.set_meta("priority", priority)
	selected.play()
	cue_played.emit(cue)
	return true


func stop_effects() -> void:
	for voice: AudioStreamPlayer in _voices:
		voice.stop()
	_next_allowed.clear()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_settings_updated()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_settings_updated()


func set_muted(value: bool) -> void:
	muted = value
	if muted:
		stop_effects()
	_settings_updated()


func _settings_updated() -> void:
	_apply_volumes()
	settings_changed.emit()
	_save_timer.start()


func _apply_volumes() -> void:
	for bus_name: String in ["Music", "SFX"]:
		var index: int = AudioServer.get_bus_index(bus_name)
		if index < 0:
			continue
		var volume: float = music_volume * (0.4 if _battle_paused else 1.0) if bus_name == "Music" else sfx_volume
		AudioServer.set_bus_mute(index, muted or volume <= 0.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(0.0001, volume)))


func set_focused(value: bool) -> void:
	_focused = value
	for player: AudioStreamPlayer in _music:
		player.stream_paused = not value
	if not value:
		stop_effects()
	else:
		_switch_music(_context)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_focused(false)
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		set_focused(true)


func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 1.0)
		sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 1.0)
		muted = bool(config.get_value("audio", "muted", muted))


func _save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)
	config.set_value("audio", "muted", muted)
	config.save(SETTINGS_PATH)


func _exit_tree() -> void:
	if _fade != null and _fade.is_valid():
		_fade.kill()
	stop_effects()
	for player: AudioStreamPlayer in _music:
		player.stop()
		player.stream = null
	for player: AudioStreamPlayer in _voices:
		player.stream = null
	_music_streams.clear()
	_streams.clear()
	if is_instance_valid(_save_timer) and not _save_timer.is_stopped():
		_save_settings()
