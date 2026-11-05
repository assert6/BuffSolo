// Shared lawn palette: ground and paving shoulders must meet without a color seam.
vec3 fresh_lawn_color(vec3 lawn, vec2 world_xz) {
	float value = dot(lawn, vec3(0.299, 0.587, 0.114));
	lawn = mix(vec3(value), lawn, 0.88);
	float patch = sin(world_xz.x * 0.34) * sin(world_xz.y * 0.27 + 0.8);
	// Broad sunny yellow-greens carry the color; fine blades remain low contrast.
	return mix(vec3(0.29, 0.42, 0.14), lawn * vec3(0.88, 0.98, 0.72), 0.18) * (0.99 + patch * 0.025);
}
