shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.09, 0.28, 0.71, 1.0);
uniform float strength = 0.14;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	float r = length((UV - 0.5) * 2.0);
	float glow = pow(max(0.0, 1.0 - r), 2.8);
	ALBEDO = tint.rgb;
	ALPHA = glow * strength;
}
