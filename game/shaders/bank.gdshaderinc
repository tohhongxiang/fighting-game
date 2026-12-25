#include "noise.gdshaderinc"

const float SHORE = -5.9;

float shore(vec2 p) {
	return 1.0 - smoothstep(-6.0, -3.0, p.y + 1.4 * (noise3(vec3(p.x, 0.0, p.y) * 0.6) - 0.5));
}

float grown(vec2 p) {
	float edge = max(smoothstep(12.0, 27.0, abs(p.x)), smoothstep(12.5, 18.0, p.y));
	return smoothstep(0.47, 0.6, layers(vec3(p.x, 0.0, p.y) * 0.22 + 3.0) + 0.24 * edge - 0.03) * (1.0 - 0.8 * shore(p));
}
