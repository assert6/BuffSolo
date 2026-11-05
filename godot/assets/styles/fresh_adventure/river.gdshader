shader_type spatial;
render_mode diffuse_burley, specular_disabled;

// One opaque surface: no depth reads, screen refraction or extra textures.
// The map advances phase so pause/focus loss also freezes the current ripples.
uniform float phase = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), f.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	// Plane UVs keep the flow and banks aligned even when river_x changes.
	vec2 p = (UV - 0.5) * vec2(5.4, 67.5);
	vec2 flow = vec2(p.x, p.y - phase * 0.38);
	float current = soft_noise(flow * vec2(1.1, 0.65));
	float bend = sin(p.x * 2.8 + p.y * 0.6) * 0.7;
	float wave = sin(flow.y * 4.5 + bend + current * 2.0);
	float cross_wave = sin(flow.y * 7.0 - p.x * 2.1 + phase * 0.23);
	float aa = max(fwidth(flow.y * 4.5 + bend), 0.04);
	float streak = smoothstep(0.84 - aa, 0.98 + aa, wave);
	streak *= smoothstep(0.42, 0.76, current) * (0.65 + cross_wave * 0.35);

	float bank_distance = 2.7 - abs(p.x);
	float shallows = 1.0 - smoothstep(0.12, 0.95, bank_distance);
	vec3 water = mix(vec3(0.10, 0.43, 0.51), vec3(0.18, 0.54, 0.56), shallows);
	water += (current - 0.5) * vec3(0.025, 0.045, 0.04);
	water += streak * vec3(0.08, 0.19, 0.19);

	// A broken shoreline ribbon, visible between the overlapping bank stones.
	float bank_noise = soft_noise(vec2(p.y * 2.1, sign(p.x) * 3.7));
	float foam_center = 0.20 + bank_noise * 0.20 + sin(p.y * 2.0 - phase * 0.8) * 0.025;
	float edge = abs(bank_distance - foam_center);
	float foam = 1.0 - smoothstep(0.025, 0.095, edge);
	foam *= smoothstep(0.30, 0.65, soft_noise(flow * vec2(3.0, 2.4)));
	// Keep the bank detail outside the bridge opening and playable corridor.
	foam *= smoothstep(5.6, 6.2, abs(p.y));
	water = mix(water, vec3(0.54, 0.83, 0.77), foam * 0.55);
	float wet_edge = 1.0 - smoothstep(0.02, 0.16, bank_distance);
	water *= 1.0 - wet_edge * 0.16;
	ALBEDO = water;
	ROUGHNESS = 0.88;
}
