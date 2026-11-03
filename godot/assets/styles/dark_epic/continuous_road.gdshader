shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal_texture : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_arm_texture : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D earth_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float stone_brightness : hint_range(0.3, 1.0) = 0.44;
uniform float stone_tile_meters : hint_range(0.5, 4.0) = 2.0;
uniform bool use_stone_detail = false;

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
	TANGENT = vec3(1.0, 0.0, 0.0);
	BINORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec2 p = road_position.xz;
	float broad = noise21(p * 0.12);
	float detail = noise21(p * 0.63);
	float coverage = smoothstep(0.42, 0.90, stone_weight * 0.60 + broad * 0.34 + detail * 0.12);
	// 每块区域从同一套石板取不同位置，边缘渐变回连续采样以避免接缝。
	vec2 stone_uv = p / stone_tile_meters + vec2(broad - 0.5, sin(p.x * 0.23 + p.y * 0.11) * 0.5) * 0.16;
	vec2 cell = floor(stone_uv);
	vec2 local_uv = fract(stone_uv);
	vec2 offset = vec2(0.25 + hash21(cell + vec2(37.0, 11.0)) * 0.5,
		0.25 + hash21(cell + vec2(71.0, 53.0)) * 0.5);
	float edge = min(min(local_uv.x, 1.0 - local_uv.x), min(local_uv.y, 1.0 - local_uv.y));
	float variation = smoothstep(0.02, 0.20, edge) * 0.92;
	vec2 alternate_uv = stone_uv + offset;
	vec3 stone = mix(texture(stone_texture, stone_uv).rgb,
		texture(stone_texture, alternate_uv).rgb, variation) * stone_brightness;
	vec3 earth = texture(earth_texture, p / 2.7).rgb * 1.05 + vec3(0.025, 0.028, 0.026);
	ALBEDO = mix(earth, stone, coverage) * (0.94 + broad * 0.13);
	ROUGHNESS = mix(0.98, 0.88, coverage);
	NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.0;
	AO = 1.0;
	if (use_stone_detail) {
		vec3 arm = mix(texture(stone_arm_texture, stone_uv).rgb,
			texture(stone_arm_texture, alternate_uv).rgb, variation);
		NORMAL_MAP = mix(texture(stone_normal_texture, stone_uv).rgb,
			texture(stone_normal_texture, alternate_uv).rgb, variation);
		NORMAL_MAP_DEPTH = coverage * 0.45;
		ROUGHNESS = mix(0.98, max(arm.g, 0.82), coverage);
		AO = mix(1.0, arm.r, coverage);
	}
}
