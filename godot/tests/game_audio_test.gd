extends SceneTree
## Exercise real audio resources and accepted combat events without writing user settings.

class Arena extends PveBattle:
	func _step_units(_delta: float) -> void:
		pass
	func _spawn_wave(_first: bool) -> void:
		pass
	func _step_boss_spawn(_delta: float) -> void:
		pass
	func _separate_units() -> void:
		pass

var checks: int = 0
var failures: int = 0
var audio: Node
var cues: Array[String] = []
var original_settings: Dictionary


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(message)


func _run() -> void:
	audio = root.get_node_or_null("AudioManager")
	check(audio != null, "The main project loads its persistent audio manager")
	if audio == null:
		quit(1)
		return
	original_settings = {"music": audio.music_volume, "sfx": audio.sfx_volume, "muted": audio.muted}
	# Keep all preferences in memory, including on _exit_tree; no save setter is used.
	audio.music_volume = 0.35
	audio.sfx_volume = 0.75
	audio.muted = false
	audio._unlocked = true
	audio.set_focused(true)
	audio._apply_volumes()
	audio.cue_played.connect(func(cue: String) -> void: cues.append(cue))
	_test_resources()
	_test_real_battle_events()
	await _test_basic_attack_alternation()
	_test_event_filtering()
	_test_voice_budget()
	_test_pause_and_results()
	await _test_music_lifecycle()
	_test_ui_click_and_unlock()
	audio.stop_effects()
	audio.set_context("")
	audio.music_volume = original_settings.music
	audio.sfx_volume = original_settings.sfx
	audio.muted = original_settings.muted
	audio._apply_volumes()
	audio._save_timer.stop()
	# Let crossfade callbacks and the audio mixer release their playback references.
	await create_timer(0.7).timeout
	print("Game audio: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)


func _test_resources() -> void:
	check(audio._voices.size() == 12, "The sound pool is bounded at twelve voices")
	check(audio._music.size() == 2, "Two persistent music voices support crossfades")
	for cue: String in audio.CUES:
		var stream: AudioStream = audio._streams.get(cue)
		check(stream != null and stream.get_length() > 0.02, cue + " imports as a nonempty playable stream")
	for key: String in audio.MUSIC_PATHS:
		var stream: AudioStream = audio._music_streams.get(key)
		check(stream != null and stream.get_length() > 30.0 and bool(stream.get("loop")), key + " imports as a looping music track")


func _arena(loadout: Dictionary = {}) -> Arena:
	var battle := Arena.new(1, "warrior", loadout)
	battle.auto_attack_enabled = false
	battle.stats.crit = 0.0
	battle.consume_events()
	audio.begin_battle()
	cues.clear()
	return battle


func _route(battle: Arena) -> Array[Dictionary]:
	var events: Array[Dictionary] = battle.consume_events()
	for event: Dictionary in events:
		audio.handle_battle_event(event, battle.hero_position)
	return events


func _test_real_battle_events() -> void:
	var battle: Arena = _arena()
	var enemy: Dictionary = battle._spawn("melee", 1, battle.hero_position + Vector2(1.2, 0), 10000.0, 0.0, 0.32, 0.0)
	check(battle.request_basic_attack(), "A real basic attack is accepted with a target in range")
	_route(battle)
	check(cues.is_empty(), "Melee windup does not play the weapon impact early")
	check(not battle.request_basic_attack(), "Another attack is rejected during its active windup")
	_route(battle)
	check(cues.is_empty(), "Rejected attack input creates no extra audio")
	battle.step(0.31, battle.hero_position, Vector2.RIGHT, false, false)
	var impact: Array[Dictionary] = _route(battle)
	check(cues.has("swing") and cues.has("hit") and float(enemy.hp) < 10000.0, "Actual attack contact emits swing and hit with actual damage")
	var emitted: int = cues.size()
	audio.stop_effects()
	for event: Dictionary in impact:
		audio.handle_battle_event(event, battle.hero_position)
	check(cues.size() == emitted, "Re-delivering accepted combat events cannot replay audio")

	battle = _arena()
	check(battle.cast("damage"), "A real whirlwind cast is accepted")
	_route(battle)
	check(cues.is_empty(), "A skill windup stays silent until the skill resolves")
	check(not battle.cast("damage"), "The same skill is rejected on cooldown")
	_route(battle)
	check(cues.is_empty(), "Rejected skill input remains silent")
	battle.step(0.16, battle.hero_position, Vector2.RIGHT, false, false)
	_route(battle)
	check(cues == ["swing"], "Resolved whirlwind emits one physical skill sound")

	battle = _arena({"buff": "shield"})
	check(battle.cast("buff"), "An instant buff is accepted")
	_route(battle)
	check(cues == ["cast_magic"], "An instant buff emits its magic sound immediately")

	battle = _arena({"mobility": "flying_kick"})
	check(battle.cast("mobility", Vector2.RIGHT), "A mobility skill is accepted")
	_route(battle)
	check(cues.count("dash") == 1, "Mobility presentation does not double the cast sound")

	battle = _arena({"buff": "regeneration"})
	battle.hero_hp -= 100.0
	battle.cast("buff")
	_route(battle)
	cues.clear()
	battle.step(1.01, battle.hero_position, Vector2.RIGHT, false, false)
	_route(battle)
	check(cues == ["heal"], "Actual regeneration healing emits a recovery sound")


func _test_basic_attack_alternation() -> void:
	var battle: Arena = _arena()
	battle._spawn("melee", 1, battle.hero_position + Vector2(1.2, 0), 10000.0, 0.0, 0.32, 0.0)
	var sequence: Array[String] = []
	for index: int in range(4):
		cues.clear()
		check(battle.request_basic_attack(), "Repeated real basic attack is accepted after its cooldown")
		_route(battle)
		battle.step(0.31, battle.hero_position, Vector2.RIGHT, false, false)
		var events: Array[Dictionary] = _route(battle)
		for cue: String in cues:
			if cue in ["swing", "swing_alt"]:
				sequence.append(cue)
		# Interleaved skill/enemy sounds and duplicate delivery must not consume a turn.
		audio.handle_battle_event({"kind": "cast", "source_id": 0, "visual": "whirlwind"}, battle.hero_position)
		audio.handle_battle_event({"kind": "attack", "source_id": 7, "visual": "melee"}, battle.hero_position)
		for event: Dictionary in events:
			audio.handle_battle_event(event, battle.hero_position)
		battle.step(1.0, battle.hero_position, Vector2.RIGHT, false, false)
		_route(battle)
		await create_timer(0.35).timeout
	check(sequence == ["swing", "swing_alt", "swing", "swing_alt"], "Only hero basic attacks alternate A/B through skills, enemies and duplicate events: %s" % [sequence])

	audio.begin_battle()
	cues.clear()
	var attack: Dictionary = {"kind": "attack", "source_id": 0, "visual": "sword"}
	audio.handle_battle_event(attack, Vector2.ZERO)
	audio.handle_battle_event(attack, Vector2.ZERO)
	check(cues == ["swing"], "Retry starts with A and both variants share one rate limit")
	await create_timer(0.08).timeout
	audio.muted = true
	audio.handle_battle_event(attack, Vector2.ZERO)
	audio.muted = false
	audio.set_battle_paused(true)
	audio.handle_battle_event(attack, Vector2.ZERO)
	audio.set_battle_paused(false)
	audio.handle_battle_event(attack, Vector2.ZERO)
	check(cues == ["swing", "swing_alt"], "Muted, paused and rate-limited attacks do not advance the audible pair")

	audio.begin_battle()
	cues.clear()
	var projectile: Dictionary = {"kind": "attack_start", "source_id": 0, "visual": "projectile"}
	audio.handle_battle_event(projectile, Vector2.ZERO)
	await create_timer(0.08).timeout
	audio.handle_battle_event(projectile, Vector2.ZERO)
	check(cues == ["bow", "swing_alt"], "Ranged basic attacks alternate while retaining their original release sound")


func _test_event_filtering() -> void:
	audio.begin_battle()
	cues.clear()
	audio.handle_battle_event({"kind": "hit", "source_id": 7, "target_id": 8, "position": Vector2(100, 0), "amount": 10.0}, Vector2.ZERO)
	check(cues.is_empty(), "Distant minion damage is culled before taking a voice")
	audio.handle_battle_event({"kind": "hit", "source_id": 7, "target_id": 8, "position": Vector2.ZERO, "amount": 0.0}, Vector2.ZERO)
	check(cues.is_empty(), "Zero damage with no absorption does not create a hit sound")
	audio.handle_battle_event({"kind": "hit", "source_id": 7, "target_id": 0, "position": Vector2.ZERO, "amount": 0.0, "absorbed": 10.0}, Vector2.ZERO)
	check(cues == ["hit"], "A fully shielded impact remains audible")
	audio.handle_battle_event({"kind": "boss_spawn", "position": Vector2(100, 0)}, Vector2.ZERO)
	check(cues.has("boss_spawn"), "Boss arrival remains audible independent of distance")
	audio.stop_effects()
	cues.clear()
	for index: int in range(100):
		audio.handle_battle_event({"kind": "hit", "source_id": 7, "target_id": 8, "position": Vector2.ZERO, "amount": 10.0}, Vector2.ZERO)
	check(cues == ["hit"], "A simultaneous crowd of minion hits is rate limited")


func _active_voices() -> int:
	var count: int = 0
	for voice: AudioStreamPlayer in audio._voices:
		if voice.playing:
			count += 1
	return count


func _test_voice_budget() -> void:
	audio.begin_battle()
	cues.clear()
	for index: int in range(30):
		audio.play_cue("victory", 0.2, 1.0, 0, "crowd_%d" % index, 0)
	check(cues.size() == 12 and _active_voices() == 12, "Crowd cues cannot grow the pool beyond twelve active voices")
	audio.play_cue("hit", 0.5, 1.0, 2, "hero", 0)
	check(cues.size() == 13 and cues.back() == "hit" and _active_voices() == 12, "A hero impact can replace a lower-priority crowded voice")
	audio.stop_effects()
	check(_active_voices() == 0, "Stopping effects releases every pooled voice")


func _test_pause_and_results() -> void:
	audio.begin_battle()
	cues.clear()
	audio.play_cue("swing")
	audio.set_battle_paused(true)
	check(_active_voices() == 0, "Opening a modal stops residual combat sounds")
	var music_bus: int = AudioServer.get_bus_index("Music")
	check(is_equal_approx(db_to_linear(AudioServer.get_bus_volume_db(music_bus)), 0.35 * 0.4), "A modal ducks music without stopping its playback")
	cues.clear()
	audio.play_cue("hit")
	check(cues.is_empty(), "Paused combat cannot create new sound effects")
	audio.handle_battle_event({"kind": "level"}, Vector2.ZERO)
	check(cues == ["level_up"], "A level-up cue survives its immediately opened card modal")
	audio.play_result(true)
	audio.play_result(true)
	check(cues.count("victory") == 1, "The result fanfare plays once while its modal is open")
	audio.handle_battle_event({"kind": "cast", "visual": "rage", "source_id": 0}, Vector2.ZERO)
	check(not cues.has("cast_magic"), "Late battle events cannot sound after the result")
	audio.begin_battle()
	cues.clear()
	audio.handle_battle_event({"event_id": 1, "kind": "cast", "visual": "rage", "source_id": 0}, Vector2.ZERO)
	check(cues == ["cast_magic"] and not audio._battle_paused, "Retry resets result, pause and event history")
	audio.muted = true
	audio._apply_volumes()
	audio.stop_effects()
	cues.clear()
	audio.play_cue("hit")
	check(cues.is_empty() and AudioServer.is_bus_mute(music_bus) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "Global mute silences both buses and rejects sound cues")
	audio.muted = false
	audio._apply_volumes()


func _test_music_lifecycle() -> void:
	audio.set_context("lobby")
	await create_timer(0.7).timeout
	var lobby: AudioStreamPlayer = audio._music[audio._active_music]
	check(lobby.playing and lobby.stream == audio._music_streams.lobby and is_equal_approx(lobby.volume_db, -8.0), "Lobby music plays after its fade-in")
	var position: float = lobby.get_playback_position()
	audio.set_context("lobby")
	check(lobby.get_playback_position() >= position, "Reapplying the same scene does not restart its music")
	audio.begin_battle()
	await create_timer(0.7).timeout
	var battle_music: AudioStreamPlayer = audio._music[audio._active_music]
	check(battle_music.playing and battle_music.stream == audio._music_streams.battle and not lobby.playing, "Entering battle crossfades and stops the old track")
	audio.set_focused(false)
	position = battle_music.get_playback_position()
	cues.clear()
	audio.play_cue("hit")
	await create_timer(0.1).timeout
	check(battle_music.stream_paused and cues.is_empty() and absf(battle_music.get_playback_position() - position) < 0.02, "Losing focus suspends music and effects")
	audio.set_focused(true)
	check(not battle_music.stream_paused and battle_music.playing, "Returning focus resumes the existing music")
	audio.set_context("lobby")
	await create_timer(0.7).timeout
	audio.begin_battle()
	await create_timer(0.1).timeout
	audio.leave_battle()
	await create_timer(0.7).timeout
	check(not audio._music[0].playing and not audio._music[1].playing, "Leaving during a crossfade cannot strand the outgoing music")


func _test_ui_click_and_unlock() -> void:
	audio.set_context("lobby")
	audio.stop_effects()
	cues.clear()
	var button := Button.new()
	root.add_child(button)
	button.pressed.emit()
	check(cues == ["ui_click"], "New scene buttons receive the shared interface click sound")
	button.queue_free()
	var decoration := Button.new()
	decoration.disabled = true
	decoration.mouse_filter = Control.MOUSE_FILTER_IGNORE
	decoration.focus_mode = Control.FOCUS_NONE
	root.add_child(decoration)
	check(decoration.get_signal_connection_list("pressed").is_empty(), "Read-only catalog artwork keeps no click handlers")
	decoration.queue_free()
	audio._unlocked = false
	audio.stop_effects()
	cues.clear()
	audio.play_cue("hit")
	check(cues.is_empty(), "Browser audio remains gated before the first gesture")
	var event := InputEventMouseButton.new()
	event.pressed = true
	event.button_index = MOUSE_BUTTON_LEFT
	audio._input(event)
	check(audio._unlocked, "The first pressed pointer gesture unlocks audio")
