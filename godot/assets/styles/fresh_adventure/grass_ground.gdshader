shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Keep fine blades subordinate to units and telegraphs at the gameplay camera.
	vec2 p = world_point.xz;
	vec3 lawn = texture(grass_texture, p / 2.5).rgb;
	float value = dot(lawn, vec3(0.299, 0.587, 0.114));
	lawn = mix(vec3(value), lawn, 0.45);
	float patch = sin(p.x * 0.34) * sin(p.y * 0.27 + 0.8);
	ALBEDO = mix(vec3(0.29, 0.37, 0.27), lawn * vec3(0.68, 0.75, 0.62), 0.16) * (0.98 + patch * 0.035);
	ROUGHNESS = 0.98;
}
