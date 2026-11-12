shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, skip_vertex_transform;

uniform float health_ratio : hint_range(0.0, 1.0) = 1.0;
// Zero disables the gaps for a continuous health bar.
uniform int segment_count : hint_range(0, 16) = 8;
uniform vec4 fill_color : source_color = vec4(0.36, 0.85, 0.25, 1.0);

void vertex() {
	vec3 center = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	VERTEX = center + VERTEX;
}

void fragment() {
	float inside = step(0.035, UV.x) * step(UV.x, 0.965)
		* step(0.16, UV.y) * step(UV.y, 0.84);
	float progress = clamp((UV.x - 0.035) / 0.93, 0.0, 1.0);
	float cell_face = 1.0;
	if (segment_count > 1) {
		float cell_x = fract(progress * float(segment_count));
		cell_face = step(0.075, cell_x) * step(cell_x, 0.94);
	}
	float filled = step(progress, health_ratio);
	vec3 track = mix(vec3(0.06, 0.10, 0.11), vec3(0.19, 0.24, 0.23), inside * cell_face);
	ALBEDO = mix(track, fill_color.rgb, inside * cell_face * filled);
	ALPHA = 0.98;
}
