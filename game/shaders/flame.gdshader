shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform float core : hint_range(0.0, 1.0) = 0.0;
uniform float long = 10.0;

const float SAG = 1.4;

void vertex() {
	float down = 0.5 - VERTEX.y;
	float turn = UV.x * TAU;
	vec3 flow = vec3(cos(turn) * 1.4, down * long * 0.35 - TIME * 8.0, sin(turn) * 1.4);
	VERTEX.xz *= 1.0 + (0.5 - 0.25 * core) * down * (noise3(flow) - 0.4) * 2.0;
	VERTEX += inverse(mat3(MODEL_MATRIX)) * vec3(0.0, SAG * sin(PI * down), 0.0);
}

void fragment() {
	float turn = UV.x * TAU;
	vec3 flow = vec3(cos(turn) * 1.6, UV.y * 2.0 * long * 0.28 - TIME * 9.0, sin(turn) * 1.6);
	float lick = noise3(flow) * 0.6 + noise3(flow * 2.4 + 3.0) * 0.4;
	float rim = abs(dot(normalize(NORMAL), VIEW));
	float body = smoothstep(0.32, 0.5, lick * power + 0.28 * rim + 0.18 * core - 0.1);
	vec3 color = mix(vec3(1.0, 0.3, 0.02), vec3(1.0, 0.62, 0.08), smoothstep(0.35, 0.6, lick));
	color = mix(color, vec3(1.0, 0.93, 0.6), max(core * 0.85, smoothstep(0.62, 0.8, lick)));
	ALBEDO = pow(color, vec3(2.2)) * (1.9 + 1.2 * core);
	ALPHA = body * power * smoothstep(1.0, 0.85, UV.y * 2.0);
}
