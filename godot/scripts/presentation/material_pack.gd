extends RefCounted
## 测试包只覆盖明确指定的材质槽，缺少或无效的贴图时保留模型原材质。

const DIRECTORY: String = "res://assets/styles/dark_epic/material_test/"
var _materials: Dictionary = {}

func _init() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DIRECTORY + "material_pack.json"))
	if not parsed is Dictionary or parsed.get("schema_version") != 1:
		push_error("材质测试包配置无效")
		return
	for slot: String in parsed.get("slots", {}):
		var entry: Dictionary = parsed.slots[slot]
		var folder: String = DIRECTORY + str(entry.directory) + "/"
		var albedo: Texture2D = load(folder + "albedo.jpg") as Texture2D
		var normal: Texture2D = load(folder + "normal_gl.png") as Texture2D
		var arm: Texture2D = load(folder + "arm.png") as Texture2D
		var meters: float = float(entry.tile_meters)
		if albedo == null or normal == null or arm == null or meters <= 0.0:
			push_error("材质槽缺少贴图或尺寸无效：" + slot)
			continue
		var material: StandardMaterial3D = StandardMaterial3D.new()
		material.resource_name = "material_test/" + slot
		material.albedo_texture = albedo
		material.albedo_color = Color(str(entry.get("tint", "ffffff")))
		material.normal_enabled = true
		material.normal_texture = normal
		material.normal_scale = float(entry.normal_scale)
		material.ao_enabled = true
		material.ao_texture = arm
		material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.roughness_texture = arm
		material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		material.roughness = 1.0
		material.metallic_texture = arm
		material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		material.metallic = 1.0
		# 原型模型没有适合平铺的 UV；世界坐标投射避免每块路砖随机缩放贴图。
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE / meters
		material.uv1_triplanar_sharpness = 32.0
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[slot] = material

func resolve(asset_name: String, original: StandardMaterial3D) -> StandardMaterial3D:
	return _materials.get(asset_name + "/" + original.resource_name, original)

func get_material(slot: String) -> StandardMaterial3D:
	return _materials.get(slot) as StandardMaterial3D
