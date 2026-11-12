extends RefCounted
## Diagnostic only. Parent and child timings overlap; never sum them.
static var enabled: bool = false
static var skip_vfx: bool = false
static var skip_audio: bool = false
static var totals: Dictionary = {}
static var calls: Dictionary = {}
static var maxima: Dictionary = {}
static var peak_context: Dictionary = {}
static var frame: Dictionary = {}
static var counters: Dictionary = {}

static func begin() -> int:
	return Time.get_ticks_usec() if enabled else 0

static func end(bucket: String, started: int, context: String = "") -> void:
	if started == 0 or not enabled:
		return
	var elapsed: int = Time.get_ticks_usec() - started
	totals[bucket] = int(totals.get(bucket, 0)) + elapsed
	frame[bucket] = int(frame.get(bucket, 0)) + elapsed
	calls[bucket] = int(calls.get(bucket, 0)) + 1
	if elapsed > int(maxima.get(bucket, -1)):
		maxima[bucket] = elapsed
		peak_context[bucket] = context

static func count(bucket: String) -> void:
	if enabled:
		counters[bucket] = int(counters.get(bucket, 0)) + 1

static func reset() -> void:
	totals.clear()
	calls.clear()
	maxima.clear()
	peak_context.clear()
	frame.clear()
	counters.clear()

static func take_frame() -> Dictionary:
	var result: Dictionary = {}
	for key: String in frame:
		result[key] = float(frame[key]) / 1000.0
	frame.clear()
	return result

static func report(frames: int) -> Dictionary:
	var means: Dictionary = {}
	var peaks: Dictionary = {}
	for key: String in totals:
		means[key] = float(totals[key]) / 1000.0 / maxi(1, frames)
		peaks[key] = float(maxima[key]) / 1000.0
	return {"inclusive_ms_per_frame": means, "max_call_ms": peaks, "peak_context": peak_context.duplicate(),
		"calls": calls.duplicate(), "allocations": counters.duplicate()}
