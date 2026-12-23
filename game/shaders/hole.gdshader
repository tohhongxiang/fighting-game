shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform float left = 1.0;
uniform float seed = 0.0;
varying vec3 ground;

const float PIT = 1.3;
const int STEPS = 14;

float edge_at(vec2 p) {
	vec2 way = normalize(p + 0.0001);
	return 0.6 + 0.2 * (noise3(vec3(way * 2.4, seed)) - 0.5) + 0.1 * (noise3(vec3(way * 6.0, seed + 4.0)) - 0.5);
}

float bowl(vec2 p) {
	float u = clamp(1.0 - length(p) / edge_at(p), 0.0, 1.0);
	return PIT * left * pow(u, 0.42) * (0.9 + 0.2 * noise3(vec3(p * 5.0, seed)));
}

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = edge_at(p);
	float far = length(p) / edge;
	vec3 look = normalize(ground - CAMERA_POSITION_WORLD);
	vec3 at = vec3(p.x, 0.0, p.y);
	vec3 pace = look / max(-look.y, 0.2) * PIT / float(STEPS);
	for (int i = 0; i < STEPS; i++) {
		if (-at.y >= bowl(at.xz)) {
			break;
		}
		at += pace;
	}
	float deep = -at.y / PIT;
	float layer = noise3(vec3(at.x * 2.0, at.y * 9.0, at.z * 2.0) + seed);
	float grit = noise3(at * 14.0 + seed);
	vec3 soil = mix(vec3(0.13, 0.095, 0.065), vec3(0.06, 0.045, 0.035), smoothstep(0.3, 0.7, layer)) * mix(0.7, 1.25, grit);
	soil = mix(soil, vec3(0.2, 0.2, 0.19) * mix(0.7, 1.2, grit), smoothstep(0.16, 0.08, deep));
	float lit = 0.55 + 0.6 * dot(normalize(at.xz + 0.001), normalize(vec2(-0.5, -0.8)));
	soil *= mix(1.0, 0.03, smoothstep(0.0, 0.8, deep)) * clamp(lit, 0.3, 1.1);
	float crumbs = smoothstep(1.0, 1.35, far);
	vec3 rim = vec3(0.11, 0.095, 0.075) * mix(0.55, 1.2, noise3(vec3(p * 9.0, seed)));
	float inside = step(far, 1.0);
	ALBEDO = mix(rim, soil, inside);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = max(inside, (1.0 - crumbs) * step(0.42, noise3(vec3(p * 7.0, seed + 2.0)))) * smoothstep(0.0, 0.3, left);
}
