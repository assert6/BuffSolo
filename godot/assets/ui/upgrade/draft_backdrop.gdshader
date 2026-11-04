shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	vec3 scene = textureLod(screen_texture, SCREEN_UV, 2.2).rgb;
	COLOR = vec4(mix(scene, vec3(0.025, 0.055, 0.045), 0.64), 1.0);
}
