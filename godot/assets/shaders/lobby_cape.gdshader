shader_type spatial;
render_mode cull_disabled;
uniform float phase = 0.0;

void vertex() {
	float weight = clamp((1.62 - VERTEX.y) / 1.1, 0.0, 1.0);
	VERTEX.z += sin(phase * 2.2 + VERTEX.y * 4.0) * 0.09 * weight;
	VERTEX.x += sin(phase * 1.2 + VERTEX.y * 3.0) * 0.055 * weight;
}

void fragment() {
	ALBEDO = vec3(0.04, 0.31, 0.32);
	ROUGHNESS = 0.9;
}
