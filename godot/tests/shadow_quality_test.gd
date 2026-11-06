extends SceneTree

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var original: String = ShadowQuality.choice()
	var sun := DirectionalLight3D.new()
	ShadowQuality.apply(sun, "low")
	check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, "light quality uses one shadow pass")
	check(sun.directional_shadow_max_distance == 32.0, "light shadows cover the near battlefield")
	ShadowQuality.apply(sun, "high")
	check(sun.shadow_enabled and sun.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS and sun.directional_shadow_max_distance == 65.0, "high quality restores original cascades and distance")
	ShadowQuality.apply(sun, "off")
	check(not sun.shadow_enabled, "off removes shadows without removing the sun")
	sun.free()
	for style: String in BuildConfig.VISUAL_STYLES:
		for mode: String in ["low", "off"]:
			ShadowQuality.set_choice(mode, false)
			var map := LaneMap.new()
			root.add_child(map)
			map.build(LaneDefinition.new(), style)
			var lights: Array[Node] = map.find_children("*", "DirectionalLight3D", true, false)
			var shadow_count: int = 0
			for light: DirectionalLight3D in lights:
				if light.shadow_enabled:
					shadow_count += 1
					check(light.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL, style + " uses single-pass shadows")
			check(shadow_count == (1 if mode == "low" else 0), style + " keeps fill lights shadowless")
			map.queue_free()
			await process_frame
	ShadowQuality.set_choice(original, false)
	print("Shadow quality failures: ", failures)
	quit(1 if failures else 0)


func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
