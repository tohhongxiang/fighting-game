shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform float age = 0.0;
uniform float seed = 0.0;

void fragment() {
	float turn = UV.x * TAU;
	float high = 1.0 - UV.y * 2.0;
	vec3 flow = vec3(cos(turn) * 2.4, high * 1.6 - age * 3.0, sin(turn) * 2.4) + seed;
	float body = noise3(flow) * 0.6 + noise3(flow * 2.7) * 0.4;
	float crown = 0.45 + 0.75 * noise3(vec3(cos(turn) * 3.2, seed, sin(turn) * 3.2));
	float sheet = smoothstep(crown, crown - 0.3, high) * smoothstep(0.28 + 0.4 * age, 0.55 + 0.35 * age, body + 0.35 * (1.0 - high));
	ALBEDO = mix(vec3(0.2, 0.36, 0.38), vec3(0.92, 0.97, 0.98), smoothstep(0.42, 0.7, body) + 0.35 * high);
	ROUGHNESS = 0.2;
	ALPHA = clamp(sheet, 0.0, 1.0) * (1.0 - smoothstep(0.65, 1.0, age)) * 0.92;
}
