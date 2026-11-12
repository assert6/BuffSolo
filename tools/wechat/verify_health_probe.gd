extends SceneTree
const Probe = preload("res://diagnostics/health_probe_v10.gd")
const Bars = preload("res://diagnostics/health_probe_bars.gd")

func _initialize() -> void:
	assert(Probe.RATES == [60, 60, 60, 60, 60])
	assert(Probe.PHASES.size() == 5)
	var old: HeroHealthBar = Bars.LegacyBar.new()
	var fixed: HeroHealthBar = Bars.CachedBar.new()
	assert(old.get_script() != fixed.get_script())
	old.set_health(999900, 1000000)
	fixed.set_health(999900, 1000000)
	assert(old.current_health == fixed.current_health and old.max_health == fixed.max_health)
	assert(HeroHealthBar.health_tick_lines(1000000).size() == 226)
	assert(HeroHealthBar.health_tick_lines(1100).size() == 20)
	old.free()
	fixed.free()
	print("Health probe setup: PASS")
	quit()
