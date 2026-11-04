shader_type canvas_item;

uniform bool cooling_down = false;

void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	if (cooling_down) {
		float gray = dot(color.rgb, vec3(0.299, 0.587, 0.114));
		color.rgb = vec3(gray);
	}
	COLOR = color;
}
