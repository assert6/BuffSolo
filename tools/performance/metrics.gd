extends RefCounted

static var recording: bool = false
static var samples: Dictionary = {}

static func add(metric: String, start: int) -> void:
	if recording:
		if not samples.has(metric):
			samples[metric] = []
		samples[metric].append(float(Time.get_ticks_usec() - start) / 1000.0)

static func stats(values: Array) -> Dictionary:
	if values.is_empty():
		return {}
	var sorted: Array = values.duplicate()
	sorted.sort()
	var total: float = 0.0
	var slow: int = 0
	for value: float in sorted:
		total += value
		if value > 33.34:
			slow += 1
	return {"n": sorted.size(), "median": sorted[sorted.size() / 2], "p95": sorted[mini(sorted.size() - 1, int(ceil(sorted.size() * 0.95)) - 1)], "max": sorted[-1], "mean": total / sorted.size(), "over_33ms_percent": 100.0 * slow / sorted.size()}

static func report() -> Dictionary:
	var output: Dictionary = {}
	for key: String in samples:
		output[key] = stats(samples[key])
	return output
