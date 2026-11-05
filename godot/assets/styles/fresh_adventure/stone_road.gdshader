shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://assets/styles/fresh_adventure/fresh_palette.gdshaderinc"

uniform sampler2D stone_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_size : hint_range(1.0, 12.0) = 9.0;
uniform float normal_strength : hint_range(0.0, 1.0) = 0.18;
varying vec3 world_point;
varying float road_coverage;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	road_coverage = COLOR.r;
}

void fragment() {
	vec2 p = world_point.xz;
	vec2 stone_uv = vec2(p.x, -p.y) / tile_size;
	vec3 stone = texture(stone_texture, stone_uv).rgb;
	float stone_value = dot(stone, vec3(0.299, 0.587, 0.114));
	// Keep the stone shapes and moss, while softening purple tones and scratches.
	stone = mix(vec3(stone_value), stone, 0.55);
	stone = mix(vec3(0.38, 0.40, 0.36), stone, 0.58);

	vec3 lawn = texture(grass_texture, p / 2.5).rgb;
	lawn = fresh_lawn_color(lawn, p);
	// The painted vertex mask confines the transition to the road shoulders.
	float edge_variation = sin(p.x * 3.2 + sin(p.y * 2.1)) * 0.045;
	float paving = smoothstep(0.08, 0.68, road_coverage + edge_variation);
	ALBEDO = mix(lawn, stone, paving);

	// This level world-XZ mesh has no UVs/tangents. Construct the mapped normal
	// in world space, reconstructing Z so RG-compressed normal maps also work.
	vec2 detail = (texture(stone_normal, stone_uv).rg * 2.0 - 1.0) * normal_strength * paving;
	vec3 normal_world = vec3(detail.x, sqrt(max(0.001, 1.0 - dot(detail, detail))), -detail.y);
	NORMAL = normalize(mat3(VIEW_MATRIX) * normal_world);
	ROUGHNESS = 0.94;
}
