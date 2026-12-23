shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform int kind = 0;
uniform float spread : hint_range(0.0, 1.0) = 1.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
varying vec2 local;

const int ACID = 0;
const int WATER = 1;
const int ICE = 2;
const int GAS = 3;

vec2 facet(vec2 p) {
	vec2 cell = floor(p);
	float near = 9.0;
	float next = 9.0;
	float tone = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = cell + vec2(float(x), float(y));
			vec2 spot = g + vec2(hash3(vec3(g, seed)), hash3(vec3(g, seed + 4.0)));
			float d = distance(spot, p);
			if (d < near) {
				next = near;
				near = d;
				tone = hash3(vec3(g, seed + 9.0));
			} else {
				next = min(next, d);
			}
		}
	}
	return vec2(tone, next - near);
}

void vertex() {
	local = UV * 2.0 - 1.0;
}

void fragment() {
	float edge = length(local) * 1.1 + 0.28 * (noise3(vec3(local * 2.6, seed)) - 0.5);
	float inside = 1.0 - smoothstep(spread - 0.02, spread, edge);
	float rim = smoothstep(spread - 0.11, spread - 0.05, edge) * inside;
	vec3 color;
	vec3 light = vec3(0.0);
	float alpha = 0.93;
	ROUGHNESS = 0.1;
	if (kind == ACID) {
		float bubble = smoothstep(0.68, 0.72, noise3(vec3(local * 7.0, TIME * 0.7 + seed)));
		float swirl = smoothstep(0.48, 0.52, noise3(vec3(local * 3.0, TIME * 0.25 + seed)));
		color = mix(vec3(0.2, 0.27, 0.02), vec3(0.5, 0.66, 0.04), swirl);
		color = mix(color, vec3(0.88, 1.0, 0.45), max(rim, bubble));
		light = vec3(0.55, 0.95, 0.02) * (0.16 + rim * 0.7 + bubble);
	} else if (kind == WATER) {
		float wave = smoothstep(0.6, 0.64, noise3(vec3(local * vec2(3.0, 7.0), TIME * 0.35 + seed)));
		color = mix(vec3(0.12, 0.25, 0.34), vec3(0.42, 0.6, 0.66), max(wave * 0.6, rim * 0.5));
		alpha = 0.82;
		float arc = abs(noise3(vec3(local * 5.0, TIME * 7.0 + seed)) - 0.5);
		float vein = 1.0 - smoothstep(0.0, 0.05 * charge + 0.001, arc);
		light = (vec3(0.2, 0.45, 1.0) * 0.35 + vec3(1.0, 0.85, 0.3) * rim * 2.4 + vec3(0.8, 0.92, 1.0) * vein * 2.6) * charge;
	} else if (kind == GAS) {
		float swirl = smoothstep(0.42, 0.6, noise3(vec3(local * 2.6 + vec2(sin(TIME * 0.3), cos(TIME * 0.3)), TIME * 0.4 + seed)));
		color = mix(vec3(0.3, 0.1, 0.42), vec3(0.72, 0.38, 0.92), max(swirl, rim));
		light = vec3(0.45, 0.1, 0.7) * (0.12 + rim * 0.8);
		alpha = 0.3 + 0.25 * swirl + 0.4 * rim;
		ROUGHNESS = 1.0;
	} else {
		vec2 cell = facet(local * 4.5);
		color = mix(vec3(0.5, 0.72, 0.86), vec3(0.88, 0.96, 1.0), cell.x);
		color = mix(vec3(0.97, 1.0, 1.0), color, smoothstep(0.02, 0.07, cell.y));
		color = mix(color, vec3(1.0), rim);
		light = vec3(0.2, 0.32, 0.4) * (0.25 + rim * 0.5);
		alpha = 0.95;
	}
	ALBEDO = pow(color, vec3(2.2));
	EMISSION = light;
	SPECULAR = 0.6;
	ALPHA = inside * alpha;
}
