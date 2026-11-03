shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 road_position;
varying float stone_weight;

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise21(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(cell), hash21(cell + vec2(1.0, 0.0)), f.x),
		mix(hash21(cell + vec2(0.0, 1.0)), hash21(cell + vec2(1.0)), f.x), f.y);
}

void vertex() {
	road_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	stone_weight = COLOR.r;
}

void fragment() {
	vec2 p = road_position.xz;
	float broad = noise21(p * 0.12);
	float detail = noise21(p * 0.63);
	float coverage = smoothstep(0.42, 0.90, stone_weight * 0.60 + broad * 0.34 + detail * 0.12);
	vec3 stone = texture(stone_texture, p / 2.0).rgb;
	vec3 earth = texture(earth_texture, p / 2.7).rgb * 1.7 + vec3(0.09, 0.095, 0.09);
	ALBEDO = mix(earth, stone, coverage) * (0.94 + broad * 0.13);
	ROUGHNESS = mix(0.98, 0.88, coverage);
}
