extends RefCounted
## Timings are inclusive. Do not sum parent and child buckets.
static var enabled: bool = false
static var skip_hud: bool = false
static var skip_animation: bool = false
static var microseconds: Dictionary = {}
static var calls: Dictionary = {}

static func begin() -> int:
	return Time.get_ticks_usec() if enabled else 0

static func end(bucket: String, started: int) -> void:
	if started == 0 or not enabled:
		return
	microseconds[bucket] = int(microseconds.get(bucket, 0)) + Time.get_ticks_usec() - started
	calls[bucket] = int(calls.get(bucket, 0)) + 1

static func reset() -> void:
	microseconds.clear()
	calls.clear()

static func snapshot(frames: int) -> Dictionary:
	var times: Dictionary = {}
	var rates: Dictionary = {}
	for bucket: String in calls:
		times[bucket] = float(microseconds[bucket]) / 1000.0 / maxi(1, frames)
		rates[bucket] = float(calls[bucket]) / maxi(1, frames)
	return {"inclusive_ms_per_frame": times, "calls_per_frame": rates, "raw_calls": calls.duplicate()}
