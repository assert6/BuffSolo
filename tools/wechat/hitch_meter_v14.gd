extends Node
## Diagnostic-only: wall gaps between frame_post_draw callbacks. CPU buckets
## overlap (inclusive). Submit is CPU time around rendering, NOT GPU timing.
const PHYSICS := 0
const IDLE := 1
const SYNC := 2
const EVENTS := 3
const INPUT := 4
const BODY := 5
const VFX := 6
const VFX_TICK := 7
const AUDIO := 8
const BUCKETS := 9
const THRESHOLD_US := 150000
const CAPACITY := 12

static var active: bool = false
static var totals := PackedInt64Array([0, 0, 0, 0, 0, 0, 0, 0, 0])
static var steps: int = 0
static var new_bodies: int = 0
static var new_parts: int = 0
static var parts_by_pool: Dictionary = {}
static var deaths: int = 0
static var last_cast: String = "none"
static var last_cast_us: int = 0
static var records: Array[Dictionary] = []
static var worst: Dictionary = {}
static var count: int = 0
static var _last_us: int = 0
var _submit_us: int = 0
var _gl_bridge: JavaScriptObject
static var bridge_status: String = "not Web"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		_gl_bridge = JavaScriptBridge.get_interface("buffsoloGLTrace")
		bridge_status = "connected" if _gl_bridge != null else "missing"
	RenderingServer.frame_pre_draw.connect(_before_draw)
	RenderingServer.frame_post_draw.connect(_after_draw)

func _before_draw() -> void:
	if _gl_bridge != null:
		_gl_bridge.begin_render(active)
	_submit_us = Time.get_ticks_usec() if active else 0

func _after_draw() -> void:
	var now: int = Time.get_ticks_usec()
	var gl_report: Dictionary = {}
	if _gl_bridge != null:
		var capture: bool = active and _last_us > 0 and now - _last_us >= THRESHOLD_US
		var result: String = str(_gl_bridge.end_render(capture))
		if capture and not result.is_empty():
			var parsed: Variant = JSON.parse_string(result)
			if parsed is Dictionary:
				gl_report = parsed
	finish_frame(now, now - _submit_us if _submit_us > 0 else 0, gl_report)

static func set_active(value: bool) -> void:
	if active == value:
		return
	active = value
	_last_us = 0
	last_cast = "none"
	last_cast_us = 0
	_clear_frame()

static func begin() -> int:
	return Time.get_ticks_usec() if active else 0

static func end(bucket: int, started: int) -> void:
	if started > 0 and active:
		totals[bucket] += Time.get_ticks_usec() - started
		if bucket == PHYSICS:
			steps += 1
		elif bucket == BODY:
			new_bodies += 1

static func event_seen(event: Dictionary) -> void:
	if not active:
		return
	if event.get("kind", "") == "cast" and int(event.get("source_id", -1)) == 0:
		last_cast = str(event.get("visual", "unknown"))
		last_cast_us = Time.get_ticks_usec()
	elif event.get("kind", "") == "death":
		deaths += 1

static func part_created(pool_key: String = "unpooled") -> void:
	if active:
		new_parts += 1
		var key: String = pool_key if not pool_key.is_empty() else "unpooled"
		parts_by_pool[key] = int(parts_by_pool.get(key, 0)) + 1

static func _clear_frame() -> void:
	totals.fill(0)
	steps = 0
	new_bodies = 0
	new_parts = 0
	parts_by_pool.clear()
	deaths = 0

static func finish_frame(now: int, submit: int, gl_report: Dictionary = {}) -> void:
	if active and _last_us > 0 and now - _last_us >= THRESHOLD_US:
		count += 1
		var cast_age: int = (now - last_cast_us) / 1000 if last_cast_us > 0 else -1
		var record: Dictionary = {"number": count, "wall_ms": float(now - _last_us) / 1000.0,
			"submit_ms": float(submit) / 1000.0, "cpu_us": totals.duplicate(),
			"physics_steps": steps, "new_bodies": new_bodies, "new_parts": new_parts, "deaths": deaths, "parts_by_pool": parts_by_pool.duplicate(),
			"cast": last_cast if cast_age >= 0 and cast_age <= 1500 else "none", "cast_age_ms": cast_age, "gl": gl_report}
		records.append(record)
		if records.size() > CAPACITY:
			records.pop_front()
		if worst.is_empty() or record.wall_ms > worst.wall_ms:
			worst = record
	_last_us = now if active else 0
	_clear_frame()

static func overlay() -> String:
	if worst.is_empty():
		return "\nHITCH V14: no gap >=150ms yet | GL " + bridge_status
	var t: PackedInt64Array = worst.cpu_us
	return ("\nHITCH V14: %d gaps | worst #%d %.0fms | Submit %.0fms" % [count, worst.number, worst.wall_ms, worst.submit_ms]
		+ "\nCPU inclusive ms (nested): Phys %.0f Idle %.0f Sync %.0f" % [t[PHYSICS] / 1000.0, t[IDLE] / 1000.0, t[SYNC] / 1000.0]
		+ "\nEvents %.0f Input %.0f Body %.0f FX %.0f Tick %.0f Audio %.0f" % [t[EVENTS] / 1000.0, t[INPUT] / 1000.0, t[BODY] / 1000.0, t[VFX] / 1000.0, t[VFX_TICK] / 1000.0, t[AUDIO] / 1000.0]
		+ "\nSteps %d | New bodies %d parts %d | Deaths %d" % [worst.physics_steps, worst.new_bodies, worst.new_parts, worst.deaths]
		+ "\nNearby cast: %s (%dms ago) | New FX: %s" % [worst.cast, worst.cast_age_ms, str(worst.parts_by_pool)]
		+ gl_text(worst.get("gl", {})))

static func gl_text(report: Dictionary) -> String:
	if report.is_empty():
		return "\nGL trace: " + bridge_status + " (no capture)"
	var lines: String = "\nGL %d calls %.0fms | max %s %.0fms | hooks %d/%d" % [report.measured_calls, report.gl_ms, report.slowest, report.slowest_ms, report.hooks, report.failed_hooks]
	for row: Dictionary in report.top:
		lines += "\n  %s: %.0fms / %d calls / max %.0fms" % [row.name, row.ms, row.calls, row.max_ms]
	lines += "\nCompile %d Link %d Tex %d | Buf %d %.0fKB (max %.0fKB)" % [report.compile, report.link, report.texture_calls, report.buffer_calls, report.buffer_bytes / 1024.0, report.largest_buffer / 1024.0]
	return lines
