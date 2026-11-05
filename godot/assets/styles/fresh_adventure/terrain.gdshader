shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// Original lightweight materials; deliberately broad marks, no photographic noise.
uniform int surface_kind : hint_range(0, 3) = 0;
uniform vec4 base_color : source_color = vec4(0.65, 0.69, 0.60, 1.0);
uniform vec4 shade_color : source_color = vec4(0.48, 0.54, 0.46, 1.0);
uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_point;
varying vec3 world_normal;
varying float stone_tone;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}
void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	stone_tone = COLOR.r;
}
void fragment() {
	vec2 p = world_point.xz;
	float cloud = soft_noise(p * 1.7);
	vec3 color = mix(shade_color.rgb, base_color.rgb, 0.85 + cloud * 0.10);
	if (surface_kind == 1) {
		// Long, sparse grain follows the bridge boards along world Z.
		float plank = floor((p.x + 0.2) / 0.45);
		float bend = sin(p.y * 0.85 + plank * 2.0) * 0.6;
		float angle = p.x * 36.0 + bend + soft_noise(p * vec2(8.0, 0.5)) * 1.8;
		float grain = sin(angle);
		float aa = max(fwidth(angle) * 0.4, 0.04);
		float lines = smoothstep(0.76 - aa, 0.98 + aa, grain);
		color = mix(shade_color.rgb, base_color.rgb, 0.73 + hash(vec2(plank, 4.0)) * 0.22);
		color *= 1.0 - lines * 0.08;
		float knot = length(vec2((fract(p.x / 0.45) - 0.52) * 3.3,
			(mod(p.y + plank * 1.71, 4.8) - 2.4) * 1.5));
		color *= 1.0 - (1.0 - smoothstep(0.08, 0.21, knot)) * 0.17;
	} else if (surface_kind == 2) {
		// Moss on the upward faces and a cooler dark edge near the water.
		float top = smoothstep(0.35, 0.85, world_normal.y);
		float moss = top * smoothstep(0.45, 0.70, cloud);
		color = mix(color, vec3(0.34, 0.46, 0.27), moss * 0.44);
		color *= mix(0.74, 1.0, smoothstep(0.04, 0.42, world_point.y));
	} else if (surface_kind == 3) {
		// Continuous, level paving with a soft grassy edge.
		float broad = soft_noise(p * 0.24);
		float coverage = smoothstep(0.25, 0.78, stone_tone * 0.72 + broad * 0.22);
		color = mix(vec3(0.30, 0.40, 0.32), color * (0.94 + broad * 0.12), coverage);
		vec3 lawn = texture(grass_texture, p / 2.5).rgb;
		float value = dot(lawn, vec3(0.299, 0.587, 0.114));
		lawn = mix(vec3(0.29, 0.37, 0.27), mix(vec3(value), lawn, 0.45) * vec3(0.68, 0.75, 0.62), 0.16);
		color = mix(lawn, color * 0.93, mix(0.15, 0.88, coverage));
	} else {
		// Broad tonal patches keep individual beveled stones readable at game scale.
		color *= 0.94 + stone_tone * 0.12;
	}
	ALBEDO = color;
	ROUGHNESS = 0.94;
}
