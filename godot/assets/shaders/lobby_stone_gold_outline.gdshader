shader_type canvas_item;

void fragment() {
	vec2 step_size = TEXTURE_PIXEL_SIZE * vec2(6.0, 11.0);
	float alpha = texture(TEXTURE, UV).a;
	float nearby = 0.0;
	nearby = max(nearby, texture(TEXTURE, UV + vec2(step_size.x, 0.0)).a);
	nearby = max(nearby, texture(TEXTURE, UV - vec2(step_size.x, 0.0)).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(0.0, step_size.y)).a);
	nearby = max(nearby, texture(TEXTURE, UV - vec2(0.0, step_size.y)).a);
	nearby = max(nearby, texture(TEXTURE, UV + step_size).a);
	nearby = max(nearby, texture(TEXTURE, UV - step_size).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(step_size.x, -step_size.y)).a);
	nearby = max(nearby, texture(TEXTURE, UV + vec2(-step_size.x, step_size.y)).a);
	float outline = nearby * (1.0 - smoothstep(0.08, 0.82, alpha));
	COLOR = vec4(1.0, 0.79, 0.32, outline * 0.95);
}
