shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, specular_schlick_ggx;

#include "noise.gdshaderinc"

uniform float wear = 0.0;
varying vec3 own;

vec2 spread(vec2 p) {
	return vec2(hash3(vec3(p, 1.0)), hash3(vec3(p, 2.0)));
}

float split(vec2 p, float px) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + spread(cell + g) - part);
			next = d < near ? near : min(next, d);
			near = min(near, d);
		}
	}
	return 1.0 - smoothstep(0.02, 0.05 + px, next - near);
}

void vertex() {
	own = VERTEX;
}

void fragment() {
	vec2 p = own.xz;
	float far = length(p);
	float px = length(fwidth(p));
	float seam = 1.0 - smoothstep(0.03, 0.06 + px, min(abs(fract(p.x / 2.6) - 0.5), abs(fract(p.y / 2.6) - 0.5)) * 2.6);
	float web = max(split(p * 0.42, px * 0.42) * step(0.5, wear), split(p * 1.3, px * 1.3) * step(1.5, wear));
	float cosine = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float glance = 0.06 + 0.94 * pow(1.0 - cosine, 5.0);
	float film = layers(vec3(p * 0.5, 3.0));
	vec3 tint = vec3(0.32, 0.62, 0.58);
	float solid = 0.36 + 0.12 * film + 0.4 * glance + 0.12 * step(0.5, wear);
	ALBEDO = mix(tint * 0.55, vec3(0.82, 0.95, 0.92), max(web, 0.35 * seam)) * max(solid, web);
	EMISSION = vec3(0.5, 0.85, 0.8) * web * 0.35;
	ROUGHNESS = 0.06 + 0.5 * web;
	SPECULAR = 0.7;
	ALPHA = clamp(max(max(solid, web * 0.9), seam * 0.8), 0.0, 1.0);
}
