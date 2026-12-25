uniform float stone = 0.0;

float petrified(float front, float grain) {
	return stone <= 0.0 ? 0.0 : smoothstep(-0.02, 0.02, stone * 1.25 - 0.12 - front - 0.1 * (grain - 0.5));
}

float petrify_edge(float front, float grain) {
	return stone <= 0.0 ? 0.0 : smoothstep(0.07, 0.0, abs(stone * 1.25 - 0.12 - front - 0.1 * (grain - 0.5)));
}

vec3 rocky(vec3 color, float grain) {
	return mix(vec3(0.32, 0.33, 0.35), vec3(0.62, 0.62, 0.6), grain * 0.7 + 0.5 * dot(color, vec3(0.33)));
}
