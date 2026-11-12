extends SceneTree
## Run unchanged against the old and optimized PCK; compare every tick's digest.
const Battle = preload("res://scripts/combat/pve_battle.gd")

func _initialize() -> void:
	var reports: Array = []
	for count: int in [8, 20, 32, 60]:
		for skills: bool in [false, true]:
			var battle = Battle.new()
			battle.units = battle.units.filter(func(unit): return unit.kind in ["tower", "core"])
			battle.hero_position = Vector2(-0.5, 0)
			battle.hero_hp = 100000.0
			battle.max_hp = 100000.0
			battle._wave_left = 10000.0
			for index: int in range(count):
				var team: int = index % 2
				var ranged: bool = index % 4 >= 2
				var point: Vector2 = Vector2((-1 if team == 0 else 1) * (0.65 + index / 12 * 0.4), -1.2 + (index / 2) % 6 * 0.48)
				battle._spawn("ranged" if ranged else "melee", team, point, 90 if index % 5 == 0 else 100000, 22 if ranged else 28, 0.32, 5 if ranged else 0.9)
			var digest: HashingContext = HashingContext.new()
			digest.start(HashingContext.HASH_SHA256)
			var accepted: int = 0
			var events: int = 0
			for tick: int in range(360):
				if skills and tick in [30, 72, 144]:
					accepted += int(battle.cast("buff" if tick == 30 else ("damage" if tick == 72 else "mobility"), Vector2.RIGHT))
				if not battle.draft_options.is_empty():
					battle.choose_card(str(battle.draft_options[0].id))
				battle.step(1.0 / 60.0, battle.hero_position, Vector2.RIGHT, false, false)
				var emitted: Array = battle.consume_events()
				events += emitted.size()
				digest.update(var_to_bytes([battle.snapshot(), battle.units, emitted, battle._rng.state]))
			reports.append({"minions": count, "skills": skills, "accepted": accepted, "events": events, "ticks": 360, "sha256": digest.finish().hex_encode()})
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(reports, "  "))
	print("Combat replay: ", JSON.stringify(reports))
	quit()
