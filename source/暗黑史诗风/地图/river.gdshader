shader_type spatial;
render_mode cull_disabled;

void fragment() {
	float wave = sin(UV.y * 1200.0 + TIME * 0.9 + sin(UV.x * 73.0 + TIME * 0.3));
	float ripple = wave * sin(UV.y * 873.0 - UV.x * 91.0 - TIME * 0.65);
	ALBEDO = vec3(0.024, 0.048, 0.055) + vec3(0.004, 0.007, 0.008) * ripple;
	ROUGHNESS = 0.72;
	METALLIC = 0.0;
	NORMAL_MAP = vec3(0.5 + ripple * 0.009, 0.5 + wave * 0.012, 1.0);
}
