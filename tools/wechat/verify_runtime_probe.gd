extends SceneTree
const Battle = preload("res://scripts/combat/pve_battle.gd")
const Profiled = preload("res://diagnostics/runtime_profile_battle.gd")
const Probe = preload("res://diagnostics/runtime_probe_v9.gd")
var checks: int = 0
var failures: int = 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	check(Probe.RATES == [60, 60, 30, 30, 60, 60], "Raw 60 / 30 / return-to-60 phase order")
	for hz: int in [60, 30]:
		var raw = Battle.new()
		var profiled = Profiled.new()
		for battle in [raw, profiled]:
			battle.hero_hp = 1000000.0
			battle.max_hp = 1000000.0
			battle.hero_position = Vector2(-0.5, 0)
			battle._wave_left = 10000.0
			for unit: Dictionary in battle.units:
				unit.hp = 1000000.0
				unit.max_hp = 1000000.0
				if unit.kind in ["melee", "ranged"]:
					unit.position.x = (-1.0 if int(unit.team) == 0 else 1.0) * (0.9 if unit.kind == "melee" else 2.8)
		profiled.profiling = true
		var same: bool = true
		var accepted: int = 0
		var damaged: bool = false
		var tick_events: int = 0
		for tick: int in range(hz * 6):
			if tick in [hz / 2, hz, hz * 2]:
				var slot: String = "buff" if tick == hz / 2 else ("damage" if tick == hz else "mobility")
				accepted += int(raw.cast(slot, Vector2.RIGHT))
				check(profiled.cast(slot, Vector2.RIGHT), "Profiled skill accepted")
			for battle in [raw, profiled]:
				battle.step(1.0 / hz, battle.hero_position, Vector2.RIGHT, false, false)
			same = same and raw.snapshot() == profiled.snapshot() and raw.units == profiled.units and raw._rng.state == profiled._rng.state
			tick_events += raw.events.size()
			raw.consume_events()
			profiled.consume_events()
		for unit: Dictionary in raw.units:
			damaged = damaged or float(unit.hp) < 1000000.0
		check(same, "Profile wrappers preserve every state and event at %d Hz" % hz)
		check(accepted == 3 and damaged and tick_events > 0, "Real skill/attack/damage behavior remains active")
		check(absf(raw.elapsed - 6.0) < 0.0001, "6 simulated seconds at both rates; no time scaling")
		var report: Dictionary = profiled.profile_report()
		check(report.Sim.calls == hz * 6 and report.Units.calls == hz * 6 and report.Separate.calls == hz * 6, "Profile counts every simulation step")
		check(report.Target.calls > report.Sim.calls and report.Pairs.calls > 0 and report.Buildings.calls > 0, "Focused buckets actually measured")
		check(raw.units.size() == 11 and raw.result.is_empty() and raw.draft_options.is_empty(), "Fixed fixture does not end or open a draft")
	print("Runtime V9 regression: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
