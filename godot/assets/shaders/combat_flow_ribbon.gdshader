shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.4, 0.9, 1.0, 1.0);
uniform float phase = 0.0;
uniform float offset = 0.0;
varying float vertex_alpha;

void vertex() {
	vertex_alpha = COLOR.a;
	// The endpoints stay attached; only the middle of the curved sheet breathes.
	float anchored = sin(UV.x * 3.14159265);
	vec3 radial = vec3(VERTEX.x, 0.0, VERTEX.z);
	radial /= max(length(radial), 0.001);
	VERTEX += radial * sin(UV.x * 9.0 - phase * 5.0 + offset) * anchored * 0.025;
}

void fragment() {
	// Scroll a procedural ribbon pattern separately from the stationary end mask.
	float u = UV.x * 3.0 - phase * 2.2 + offset;
	float bend = sin(u * 6.2831853) * 0.10 + sin(u * 12.5663706 + 1.4) * 0.035;
	float center = exp(-pow((UV.y - 0.5 - bend) * 5.0, 2.0));
	float threads = pow(0.5 + 0.5 * sin(u * 10.0 + UV.y * 7.0), 4.0);
	float sides = smoothstep(0.0, 0.18, UV.y) * (1.0 - smoothstep(0.78, 1.0, UV.y));
	float ends = smoothstep(0.0, 0.10, UV.x) * (1.0 - smoothstep(0.72, 1.0, UV.x));
	ALBEDO = mix(tint.rgb, vec3(1.0), center * 0.10);
	ALPHA = tint.a * vertex_alpha * sides * ends * (0.32 + center * 0.48 + threads * 0.20);
}
