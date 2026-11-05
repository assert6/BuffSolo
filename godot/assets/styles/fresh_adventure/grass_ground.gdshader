shader_type spatial;
render_mode diffuse_burley, specular_disabled;
#include "res://assets/styles/fresh_adventure/fresh_palette.gdshaderinc"

uniform sampler2D grass_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Keep fine blades subordinate to units and telegraphs at the gameplay camera.
	vec2 p = world_point.xz;
	vec3 lawn = texture(grass_texture, p / 2.5).rgb;
	ALBEDO = fresh_lawn_color(lawn, p);
	ROUGHNESS = 0.98;
}
