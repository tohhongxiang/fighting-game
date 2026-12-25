uniform float stone = 0.0;

float petrified(float front, float grain) {
	return stone <= 0.0 ? 0.0 : smoothstep(-0.02, 0.02, stone * 1.25 - 0.12 - front - 0.1 * (grain - 0.5));
}

float petrify_edge(float front, float grain) {
	return stone <= 0.0 ? 0.0 : smoothstep(0.04, 0.0, abs(stone * 1.25 - 0.12 - front - 0.1 * (grain - 0.5)));
}

vec3 rocky(vec3 color, float grain) {
	return mix(vec3(0.13, 0.135, 0.15), vec3(0.38, 0.38, 0.37), clamp(grain * 0.9 + 0.25 * dot(color, vec3(0.33)), 0.0, 1.0));
}
