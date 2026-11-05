shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform float phase = 0.0;
uniform float wind_strength = 0.055;
varying vec4 instance_tint;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = pow(clamp(VERTEX.y, 0.0, 1.1), 1.4);
	float wave = sin(phase * 1.4 + world.x * 0.52 + world.z * 0.31);
	wave += sin(phase * 2.1 + world.z * 0.7) * 0.35;
	VERTEX.x += wave * wind_strength * bend;
	VERTEX.z += wave * wind_strength * bend * 0.3;
	instance_tint = COLOR;
}

void fragment() {
	vec3 leaf = texture(atlas, UV).rgb;
	float value = dot(leaf, vec3(0.299, 0.587, 0.114));
	// Preserve the authored volume and sunny yellow-green tips instead of graying it.
	ALBEDO = mix(vec3(value), leaf, 0.82) * vec3(0.90, 0.93, 0.78) * mix(vec3(1.0), instance_tint.rgb, 0.75);
	ROUGHNESS = 0.95;
}
