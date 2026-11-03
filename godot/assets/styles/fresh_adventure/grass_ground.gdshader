shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// The CC0 lawn supplies fine blades; the tint keeps it in the cover art palette.
	vec2 p = world_point.xz;
	vec3 lawn = texture(grass_texture, p / 2.5).rgb;
	float patch = sin(p.x * 0.34) * sin(p.y * 0.27 + 0.8);
	ALBEDO = mix(vec3(0.33, 0.45, 0.24), lawn * vec3(0.72, 0.82, 0.62), 0.34) * (0.98 + patch * 0.035);
	ROUGHNESS = 0.98;
}
