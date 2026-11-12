extends Node
## V15 graphics presets without a diagnostic overlay or frame sampling.

var stats_visible: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GraphicsQuality.set_choice("smooth", false)
	ShadowQuality.set_choice("off", false)
	get_viewport().size_changed.connect(refresh)
	refresh()

func refresh() -> void:
	GraphicsQuality.apply(get_viewport())
	for viewport: SubViewport in get_tree().get_nodes_in_group("quality_viewports"):
		GraphicsQuality.apply(viewport)
	for light: DirectionalLight3D in get_tree().get_nodes_in_group("quality_shadow_lights"):
		ShadowQuality.apply(light)
	for light: DirectionalLight3D in get_tree().get_nodes_in_group("quality_preview_lights"):
		light.shadow_enabled = ShadowQuality.resolved() != "off"

func set_stats_visible(_value: bool, _persist: bool = true) -> void:
	stats_visible = false
