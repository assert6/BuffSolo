extends RefCounted
## Independent synthetic CPU microbenchmarks. No production settings are changed.

const Battle = preload("res://scripts/combat/pve_battle.gd")
const WARMUP: int = 24
const SAMPLES: int = 96
const REPEATS: int = 3
const DT: float = 1.0 / 60.0


static func run() -> Dictionary:
	var output: Dictionary = {
		"schema": 1,
		"engine": Engine.get_version_info().string,
		"platform": OS.get_name(),
		"web": OS.has_feature("web"),
		"debug_build": OS.is_debug_build(),
		"processor": OS.get_processor_name(),
		"warmup_calls_per_repeat": WARMUP,
		"measured_calls_per_repeat": SAMPLES,
		"repeats": REPEATS,
		"timer": "Time.get_ticks_usec, per-call duration",
		"fixture": "One core, two towers, and 8/32/60 minions. Half melee, half ranged. Central opposing ranks; HP=1e9; hero at x=-18, autoattack disabled. Wave timer delayed, no boss before 60 simulated seconds. Independent fixtures per metric/repeat.",
		"limitations": "Synthetic CPU microbenchmarks, not live frame times. Excludes nodes, animation, rendering, audio, input and VFX. Independent target/separation timings are already included inside step and must not be added to step. No player skill/projectile/Boss load in step fixture. Snapshot-with-events and consume-events explicitly use synthetic 12/60-event bursts. Native headless results cannot predict phone FPS.",
		"scenarios": [],
	}
	for mobile_count: int in [8, 32, 60]:
		var scenario: Dictionary = {"minions": mobile_count, "total_units": mobile_count + 3, "metrics": {}, "fixture_valid": true}
		for metric: String in ["step", "snapshot_empty_events", "snapshot_12_events", "target_scan_all", "separate_units", "consume_12_events", "consume_60_events"]:
			var durations: Array[float] = []
			var event_total: int = 0
			for repeat: int in range(REPEATS):
				var battle = _fixture(mobile_count)
				var positions: Array[Vector2] = []
				for unit: Dictionary in battle.units:
					positions.append(unit.position)
				var event_count: int = 60 if metric == "consume_60_events" else 12
				var event_fixture: Array[Dictionary] = _events(event_count)
				for sample: int in range(WARMUP + SAMPLES):
					if metric in ["consume_12_events", "consume_60_events", "snapshot_12_events"]:
						# Input construction is deliberately outside the timed section.
						battle.events = event_fixture.duplicate(true)
					elif metric == "separate_units":
						for index: int in range(battle.units.size()):
							battle.units[index].position = positions[index]
					var start: int = Time.get_ticks_usec()
					match metric:
						"step":
							battle.step(DT, battle.hero_position, Vector2.RIGHT, false, false)
						"snapshot_empty_events", "snapshot_12_events":
							battle.snapshot()
						"target_scan_all":
							for unit: Dictionary in battle.units:
								if unit.kind != "core":
									battle._unit_target(unit)
						"separate_units":
							battle._separate_units()
						"consume_12_events", "consume_60_events":
							battle.consume_events()
					var duration: float = float(Time.get_ticks_usec() - start) / 1000.0
					if sample >= WARMUP:
						durations.append(duration)
						if metric == "step":
							event_total += battle.events.size()
					battle.events.clear()
				if battle.units.size() != mobile_count + 3 or not battle.result.is_empty() or not battle.draft_options.is_empty() or battle.hero_hp <= 0.0 or battle.boss_state != "waiting":
					scenario.fixture_valid = false
			var stats: Dictionary = _statistics(durations)
			if metric == "step":
				stats["events_generated_during_samples"] = event_total
			scenario.metrics[metric] = stats
		output.scenarios.append(scenario)
	return output


static func _fixture(mobile_count: int):
	var battle = Battle.new()
	for index: int in range(battle.units.size() - 1, -1, -1):
		if battle.units[index].kind in ["melee", "ranged"]:
			battle.units.remove_at(index)
	for unit: Dictionary in battle.units:
		unit.hp = 1e9
		unit.max_hp = 1e9
	battle.hero_hp = 1e9
	battle.max_hp = 1e9
	battle.hero_position = Vector2(-18.0, 0.0)
	battle.auto_attack_enabled = false
	battle._wave_left = 10000.0
	battle.events.clear()
	var per_team: int = mobile_count / 2
	for team: int in [0, 1]:
		for index: int in range(per_team):
			var side: float = -1.0 if team == 0 else 1.0
			var ranged: bool = index % 2 == 1
			var position: Vector2 = Vector2(side * (0.6 + float(index / 6) * 0.7), -1.75 + float(index % 6) * 0.7)
			battle._spawn("ranged" if ranged else "melee", team, position, 1e9, 22.0 if ranged else 28.0, 0.32, 5.0 if ranged else 0.9)
	return battle


static func _events(count: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in range(count):
		result.append({"event_id": index + 1, "kind": "hit", "position": Vector2(1, 0), "team": 1,
			"amount": 28.0, "source_id": 4, "target_id": 5, "visual": "impact",
			"direction": Vector2.RIGHT, "radius": 0.32, "impact_position": Vector2(1, 0), "absorbed": 0.0})
	return result


static func _statistics(durations: Array[float]) -> Dictionary:
	durations.sort()
	var total: float = 0.0
	for duration: float in durations:
		total += duration
	return {"samples": durations.size(), "p50_ms": durations[int(durations.size() * 0.5)],
		"p95_ms": durations[mini(durations.size() - 1, int(ceil(durations.size() * 0.95)) - 1)],
		"mean_ms": total / durations.size(), "min_ms": durations[0], "max_ms": durations[-1]}
