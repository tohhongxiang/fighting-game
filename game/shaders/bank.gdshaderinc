#include "noise.gdshaderinc"

#include "coast.gdshaderinc"

float shore(vec2 p) {
	return 1.0 - smoothstep(-0.5, 2.5, coast(p) + 1.4 * (noise3(vec3(p.x, 0.0, p.y) * 0.6) - 0.5));
}

float grown(vec2 p) {
	float edge = smoothstep(0.5, 0.97, length((p - HUB) / vec2(37.0, 47.0)));
	return smoothstep(0.47, 0.6, layers(vec3(p.x, 0.0, p.y) * 0.22 + 3.0) + 0.24 * edge - 0.03) * (1.0 - 0.8 * shore(p));
}
