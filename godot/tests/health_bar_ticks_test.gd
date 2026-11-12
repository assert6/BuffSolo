extends SceneTree
## Compare raster columns/heights with the previous per-100-HP implementation.
const Bar = preload("res://scripts/ui/hero_health_bar.gd")
var checks: int = 0
var failures: int = 0

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func reference(maximum: float) -> Dictionary:
	var pixels: Dictionary = {}
	for index: int in range(1, ceili(maximum / Bar.HEALTH_PER_SEGMENT)):
		var x: float = roundf(Bar.BAR.position.x + Bar.BAR.size.x * float(index) * Bar.HEALTH_PER_SEGMENT / maximum)
		var bottom: float = Bar.BAR.end.y if index % 5 == 0 else Bar.BAR.position.y + Bar.BAR.size.y * 2.0 / 3.0
		pixels[x] = maxf(float(pixels.get(x, 0)), bottom)
	return pixels

func _initialize() -> void:
	var values: Array[float] = [1, 99, 100, 101, 499, 500, 550, 1100, 1150, 1199.9, 11200, 11201, 11300, 15000, 1000000]
	var rng := RandomNumberGenerator.new()
	rng.seed = 9231
	for index: int in range(100):
		values.append(rng.randf_range(100, 1000000))
	for maximum: float in values:
		var points: PackedVector2Array = Bar.health_tick_lines(maximum)
		var pixels: Dictionary = {}
		for index: int in range(0, points.size(), 2):
			pixels[points[index].x] = maxf(float(pixels.get(points[index].x, 0)), points[index + 1].y)
		var expected: Dictionary = reference(maximum)
		var same: bool = pixels.size() == expected.size()
		for x: float in expected:
			same = same and is_equal_approx(float(pixels.get(x, -1)), float(expected[x]))
		check(same, "Health tick columns and major heights preserved at HP %.3f" % maximum)
		check(points.size() <= 2 * (roundi(Bar.BAR.size.x) + 1), "Tick geometry bounded by display width")
	check(Bar.health_tick_lines(1100).size() == 20, "Normal 1100 HP retains ten ticks")
	check(Bar.health_tick_lines(1000000).size() == 226, "Million HP collapses 9999 ticks to 113 columns")
	check(Bar.health_tick_lines(1e9).size() <= 226, "Extreme HP cannot create millions of draw commands")
	check(Bar.health_tick_lines(INF).is_empty(), "Non-finite geometry request is rejected")
	print("Health bar ticks: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
