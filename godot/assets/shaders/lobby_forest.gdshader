shader_type canvas_item;
// Phase is driven by the lobby so reduced-motion and modal pauses stop the shader.
uniform float phase = 0.0;

void fragment() {
	vec2 uv = UV;
	float canopy = (1.0 - smoothstep(0.10, 0.38, uv.y)) * (1.0 - smoothstep(0.32, 0.56, uv.x));
	uv.x += sin(phase * 0.85 + uv.y * 15.0) * 0.0022 * canopy;
	uv.y += cos(phase * 0.65 + uv.x * 18.0) * 0.0015 * canopy;
	vec2 portal = uv - vec2(0.888, 0.105);
	float gate = 1.0 - smoothstep(0.017, 0.035, length(portal));
	float a = phase * 0.7 * gate;
	uv = mix(uv, vec2(0.888, 0.105) + mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * portal, gate);
	COLOR = texture(TEXTURE, uv);
	COLOR.rgb += vec3(0.015, 0.06, 0.07) * gate * (0.5 + sin(phase * 1.8) * 0.5);
}
