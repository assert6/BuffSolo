shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	float radius = length((UV - 0.5) * 2.0);
	ALBEDO = vec3(0.08, 0.12, 0.04);
	ALPHA = (1.0 - smoothstep(0.30, 0.95, radius)) * 0.32;
}
