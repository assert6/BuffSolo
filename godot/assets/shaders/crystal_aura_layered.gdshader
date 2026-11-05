shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.09, 0.28, 0.71, 1.0);
uniform float strength = 0.18;
uniform float phase = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

float glare(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	return exp(-abs(q.y) * 28.0 - abs(q.x) * 4.0)
		+ exp(-abs(q.x) * 32.0 - abs(q.y) * 6.0) * 0.28;
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float envelope = pow(max(0.0, 1.0 - r), 2.1);
	float core = exp(-r * 9.0) * envelope;
	// Two counter-rotating glare layers share one quad and retain depth testing.
	float detail = glare(p, phase * 0.2 + 0.35) + glare(p, -phase * 0.3 + 1.8) * 0.65;
	ALBEDO = mix(tint.rgb, vec3(1.0), core * 0.12);
	ALPHA = (envelope * 0.55 + core * 0.6 + detail * envelope * 0.17) * strength;
}
