shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

#include "water.gdshaderinc"

uniform sampler2D ripples : repeat_disable, filter_linear, hint_default_black;
uniform vec4 pool = vec4(-40.0, -30.0, 80.0, 50.0);
uniform int kind = 0;
uniform float spread : hint_range(0.0, 1.0) = 1.0;
uniform float charge : hint_range(0.0, 1.0) = 0.0;
uniform float seed = 0.0;
uniform float faint : hint_range(0.0, 1.0) = 0.0;
varying vec2 local;
varying vec2 rest;

const int ACID = 0;
const int WATER = 1;
const int ICE = 2;
const int GAS = 3;

vec3 facet(vec2 p) {
	vec2 cell = floor(p);
	float near = 9.0;
	float next = 9.0;
	vec2 tone = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = cell + vec2(float(x), float(y));
			vec2 spot = g + vec2(hash3(vec3(g, seed)), hash3(vec3(g, seed + 4.0)));
			float d = distance(spot, p);
			if (d < near) {
				next = near;
				near = d;
				tone = vec2(hash3(vec3(g, seed + 9.0)), hash3(vec3(g, seed + 13.0)));
			} else {
				next = min(next, d);
			}
		}
	}
	return vec3(tone, next - near);
}

vec2 drip(vec2 p) {
	vec2 cell = floor(p / 1.7);
	float when = clock * 0.8 + 9.0 * hash3(vec3(cell, 3.0));
	vec2 spot = (cell + 0.5 + 0.3 * vec2(hash3(vec3(cell, floor(when))) - 0.5, hash3(vec3(cell, floor(when) + 7.0)) - 0.5)) * 1.7;
	vec2 gap = p - spot;
	float far = length(gap);
	float age = fract(when);
	float band = far - 0.75 * age;
	return gap / max(far, 0.01) * sin(band * 34.0) * exp(-band * band * 130.0) * (1.0 - age) * smoothstep(0.0, 0.08, age);
}

vec2 climb_at(vec2 p) {
	vec2 cell = pool.zw / vec2(textureSize(ripples, 0));
	vec2 uv = (p - pool.xy) / pool.zw;
	vec2 e = cell / pool.zw;
	return vec2(texture(ripples, uv + vec2(e.x, 0.0)).r - texture(ripples, uv - vec2(e.x, 0.0)).r, texture(ripples, uv + vec2(0.0, e.y)).r - texture(ripples, uv - vec2(0.0, e.y)).r) / (2.0 * cell);
}

void vertex() {
	local = UV * 2.0 - 1.0;
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float ragged = 0.28 * (noise3(vec3(local * 2.6, seed)) - 0.5) + 0.09 * (noise3(vec3(rest * 1.9, seed)) - 0.5);
	float edge = length(local) * 1.1 + ragged;
	if (edge > spread + 0.07) {
		discard;
	}
	float inside = 1.0 - smoothstep(spread - 0.02, spread, edge);
	float rim = smoothstep(spread - 0.11, spread - 0.05, edge) * inside;
	float deep = smoothstep(0.0, 0.3, spread - edge);
	vec3 color = vec3(0.0);
	vec3 light = vec3(0.0);
	float alpha = 1.0;
	float shine = 0.0;
	float gloss = 0.08;
	vec2 bend = vec2(0.0);
	float froth = texture(ripples, (rest - pool.xy) / pool.zw).b;

	bend = -climb_at(rest) * 1.4 + grain(rest * 1.6, vec2(0.12, 0.05)) * 0.035;
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	if (kind == ACID || kind == GAS) {
		bool venom = kind == GAS;
		vec3 abyss = venom ? vec3(0.022, 0.012, 0.036) : vec3(0.016, 0.028, 0.006);
		vec3 body = venom ? vec3(0.07, 0.045, 0.095) : vec3(0.07, 0.11, 0.02);
		vec3 glow = venom ? vec3(0.34, 0.19, 0.44) : vec3(0.4, 0.62, 0.06);
		float boil = TIME * (venom ? 0.35 : 0.7) + seed;
		vec2 lump = vec2(noise3(vec3(rest * 2.2 + 0.1, boil)), noise3(vec3(rest * 2.2 + 4.1, boil))) - 0.5;
		bend += lump * 0.45;
		vec2 low = rest - view.xz / max(view.y, 0.3) * 0.5 * deep + lump * 0.5;
		float swirl = smoothstep(0.38, 0.68, noise3(vec3(rest * 0.9 + lump * 0.8, boil * 0.4)));
		float gleam = pow(1.0 - abs(noise3(vec3(low * 1.1, boil * 0.3 + 5.0)) - 0.5) * 2.0, 7.0);
		float bubble = venom ? 0.0 : smoothstep(0.7, 0.76, noise3(vec3(rest * 2.6, boil)));
		vec3 ground = textureLod(screen, SCREEN_UV + bend * 0.05, 1.0).rgb;
		float gulf = 1.0 - 0.8 * smoothstep(0.0, 0.7, spread - edge);
		color = mix(abyss, body, swirl) * gulf;
		color = mix(color, glow * 0.45, max(rim, bubble));
		light = ground * glow * (1.0 - 0.94 * deep) + glow * (0.07 * gulf + 0.3 * gleam * deep + rim * 0.5 + bubble * 0.35);
		shine = 0.55;
		alpha = inside * 0.97;
	} else if (kind == ICE) {
		vec3 cell = facet(rest * 0.75);
		vec3 low = facet((rest - view.xz / max(view.y, 0.3) * 0.35) * 1.1 + 7.0);
		bend = (cell.xy - 0.5) * 0.1;
		float crack = 1.0 - smoothstep(0.01, 0.05, cell.z);
		float under = 1.0 - smoothstep(0.0, 0.12, low.z);
		vec3 ground = textureLod(screen, SCREEN_UV + bend * 0.12, 2.0).rgb;
		float frost = smoothstep(0.35, 0.75, noise3(vec3(rest * 1.3, seed)) + 0.6 * (1.0 - deep));
		color = mix(vec3(0.01, 0.07, 0.17), vec3(0.04, 0.2, 0.36), cell.x * 0.7 + under * 0.3);
		color = mix(color, vec3(0.26, 0.46, 0.6), max(crack * 0.8, frost * 0.3));
		light = ground * vec3(0.25, 0.62, 0.95) * 0.6 * (1.0 - frost * 0.6) + vec3(0.02, 0.12, 0.24) * (0.2 + rim * 0.6 + under * 0.6 + crack * 0.8);
		shine = 0.85 * (1.0 - frost * 0.6);
		gloss = mix(0.12, 0.5, frost);
		alpha = inside * 0.97;
	} else {
		bend += drip(rest) * 0.045;
		float wet = 1.0 - smoothstep(spread - 0.02, spread + 0.07, edge);
		vec3 ground = textureLod(screen, SCREEN_UV + bend * 0.1 * deep, deep).rgb;
		float lit = caustic(rest * 1.8) * deep;
		light = ground * mix(vec3(0.3, 0.29, 0.28), vec3(0.34, 0.46, 0.5), deep) * (1.0 + lit * 0.3) + vec3(0.0, 0.012, 0.018) * deep;
		shine = 2.0 * smoothstep(0.02, 0.2, spread - edge);
		float foam = lather(rest * 1.7, vec2(0.1), clamp(froth * 0.6, 0.0, 0.4)) * inside;
		color = vec3(0.75, 0.85, 0.87) * foam;
		light *= 1.0 - foam;
		alpha = wet * smoothstep(0.0, 0.05, spread);
		float arc = abs(noise3(vec3(local * 5.0, TIME * 7.0 + seed)) - 0.5);
		float vein = 1.0 - smoothstep(0.0, 0.05 * charge + 0.001, arc);
		light += (vec3(0.05, 0.14, 0.4) + vec3(1.0, 0.85, 0.3) * rim * 2.4 + vec3(0.8, 0.92, 1.0) * vein * 2.6) * charge * inside;
	}
	vec3 up = normalize(vec3(bend.x, 1.0, bend.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	float glance = 0.13 + 0.87 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	shine = clamp(shine * glance, 0.0, 1.0);
	vec3 back = mirrored(rest, bend * 1.6);
	back *= mix(1.0, 0.4 / (0.4 + dot(back, vec3(0.3, 0.6, 0.1))), float(kind != ICE));
	light = mix(light, min(back, vec3(1.5)), shine);
	color *= 1.0 - shine;
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	ALBEDO = color;
	EMISSION = light;
	ROUGHNESS = max(gloss, 0.26);
	SPECULAR = kind == WATER ? 0.02 : (kind == ICE ? 0.16 : 0.3);
	ALPHA = alpha * (1.0 - faint);
}
