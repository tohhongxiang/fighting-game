shader_type spatial;
render_mode specular_schlick_ggx, fog_disabled;

#include "boulder.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.6, 0.57, 0.53);
uniform vec3 paving : source_color = vec3(0.3, 0.3, 0.32);
uniform vec3 earth : source_color = vec3(0.23, 0.17, 0.12);
uniform float marble = 0.0;
varying vec3 rest;
varying vec3 eye;
varying float up;

void vertex() {
	rest = hewn_at(VERTEX);
	NORMAL = across(rest);
	VERTEX = (rest - middle()) / METRES;
	up = normalize(MODEL_NORMAL_MATRIX * NORMAL).y;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * METRES + middle();
}

void fragment() {
	float pixel = max(length(dFdx(rest)), length(dFdy(rest)));
	vec3 r = rest + seed;
	Form f = form(rest);
	vec3 n = across(rest);
	float grain = layers(r * 1.7);
	float rag = layers(r * 3.1 + 3.0);
	float grit = mix(0.5, noise3(r * 21.0), fine(21.0, pixel));
	float who = hash3(vec3(f.face, 5.0, seed));
	float fresh = max(max(step(0.55, who) * step(1.5, f.face), f.torn), 0.85 * marble);

	float under = cuts[0].w - dot(rest, cuts[0].xyz) + 0.05 * (rag - 0.5);
	float slab = (1.0 - smoothstep(LEDGE, LEDGE + 0.02, under)) * (1.0 - f.torn * 0.3);
	float bed = smoothstep(LEDGE + 0.34, LEDGE + 0.2, under + 0.2 * (rag - 0.5)) * (1.0 - slab);
	float soil = smoothstep(0.62, 0.3, cuts[1].w - dot(rest, cuts[1].xyz) + 1.1 * (grain - 0.42)) * (1.0 - f.torn) * (1.0 - 0.5 * marble);

	float raw = max(fresh, soil);
	Cell flake = cells(r * vec3(2.9, 3.6, 2.9) + 7.0, 1.0, 0.0);
	vec3 tilt = vec3(flake.id, fract(flake.id * 57.3), fract(flake.id * 113.9)) - 0.5;
	float hewn = mix(0.45, 1.0, raw) * (1.0 - 0.85 * slab) * smoothstep(0.3, 0.5, noise3(r * 0.9 + 33.0)) * fine(2.9, pixel);
	float notch = (1.0 - smoothstep(0.0, 0.07, flake.edge)) * hewn;
	vec4 h = rough_at(r, 3.3, pixel) * 0.09 * (1.0 - 0.7 * slab);
	h += rough_at(r, 8.5, pixel) * mix(0.06, 0.085, raw);
	h += rough_at(r, 23.0, pixel) * mix(0.02, 0.032, raw);
	float pit = smoothstep(0.68, 0.8, noise3(r * 6.3)) * smoothstep(0.45, 0.65, grain) * (1.0 - marble);

	vec3 drift = wander(rest);
	float mask = smoothstep(0.32, 0.5, noise3(r * 0.62 + 50.0));
	float wide = (0.05 * mask + 0.07 * strain) * step(piece, -0.5);
	wide *= mix(0.3, 1.4, noise3(r * 4.6 + 12.0)) + 0.7 * (noise3(r * 13.0) - 0.5);
	float gap = cleft(rest + drift);
	float deep = 0.0;
	if (pixel < 0.04 && gap < 0.4 && wide > 0.004) {
		vec3 ray = normalize(rest - eye);
		ray /= max(-dot(ray, n), 0.3);
		for (int i = 1; i <= 7; i++) {
			float z = float(i) / 7.0;
			if (cleft(rest + drift + ray * z * 0.34) > wide * (1.0 - 0.75 * z)) {
				break;
			}
			deep = z;
		}
	}
	float crack = max(1.0 - smoothstep(wide * 0.7, wide + max(pixel, 0.006), gap), step(0.01, deep)) * step(0.004, wide);
	float lip = exp(-max(gap - wide, 0.0) * 14.0) * smoothstep(0.004, 0.04, wide) * smoothstep(0.35, 0.6, rag) * (1.0 - crack);

	vec3 bent = r * 1.35 + (vec3(noise3(r * 2.1), noise3(r * 2.1 + 17.0), noise3(r * 2.1 + 31.0)) - 0.5) * 0.35;
	float net = cells(bent, 1.0, 0.0).edge / 1.35;
	float hair = 1.0 - smoothstep(0.0, 0.007 * (0.3 + noise3(r * 2.9 + 44.0)) + pixel, net);
	hair *= smoothstep(0.5, 0.7, noise3(r * 1.3 + 23.0)) * (1.0 - soil) * (1.0 - 0.6 * smoothstep(0.01, 0.06, pixel));

	float edge = (1.0 - smoothstep(0.0, 0.1, f.edge + 0.22 * (rag - 0.42))) * (1.0 - soil);
	float hollow = clamp(smoothstep(0.5, 0.3, grain) + smoothstep(0.02, 0.1, -h.x) * 0.6, 0.0, 1.0);

	vec3 color = tint * mix(0.92, 1.3, hash3(vec3(f.face, 9.0, seed))) * mix(0.75, 1.2, grain) * mix(0.9, 1.1, grit);
	vec3 old = mix(color * vec3(0.86, 0.82, 0.76), color * vec3(1.02, 0.86, 0.68), smoothstep(0.42, 0.7, noise3(r * 0.7 + 14.0)));
	vec3 clean = tint * mix(1.3, 1.75, rag) * mix(0.86, 1.12, grit);
	color = mix(old, clean, fresh * mix(0.55, 0.9, f.torn));
	float wave = abs(noise3(r * 0.8 + 1.4 * vec3(noise3(r * 1.7)) + 60.0) - 0.5);
	wave = min(wave, mix(1.0, 2.0 * abs(noise3(r * 1.6 + 0.9 * vec3(noise3(r * 3.1)) + 90.0) - 0.5), marble));
	float vein = (1.0 - smoothstep(0.01, 0.045 + 0.05 * marble, wave)) * smoothstep(0.5, 0.65, noise3(r * 0.5 + 80.0) + 0.25 * marble);
	color = mix(color, mix(tint * 1.5 + 0.05, tint * vec3(0.42, 0.44, 0.5), marble), vein * mix(0.6, 0.75, marble));
	color *= (1.0 - 0.4 * pit) * (1.0 + 0.45 * (flake.id - 0.5) * hewn) * (1.0 - 0.3 * notch);

	vec3 side = normalize(cross(cuts[0].xyz, vec3(0.31, 0.2, 0.93)));
	vec2 plan = vec2(dot(rest, side), dot(rest, cross(cuts[0].xyz, side))) + seed;
	plan.x += 0.62 * mod(floor(plan.y / 0.95), 2.0);
	vec2 rim = min(fract(plan / vec2(1.24, 0.95)), 1.0 - fract(plan / vec2(1.24, 0.95))) * vec2(1.24, 0.95);
	float joint = (1.0 - smoothstep(0.02, 0.045 + pixel, min(rim.x, rim.y))) * slab;
	float tile = hash3(vec3(floor(plan / vec2(1.24, 0.95)), 3.0));
	color = mix(color, paving * mix(0.75, 1.15, tile) * mix(0.75, 1.2, grain) * mix(0.85, 1.15, grit), slab * (1.0 - 0.5 * f.torn));
	color = mix(color, mix(tint * vec3(0.5, 0.45, 0.4), tint, smoothstep(0.45, 0.6, noise3(r * 9.0))), bed * 0.9);
	color = mix(color, earth * mix(0.55, 1.3, rag) * mix(0.8, 1.2, grit), soil);
	color = mix(color, earth * 0.5, joint * 0.8);
	color = mix(color, tint * 1.75 + 0.04, edge * 0.75 * (1.0 - 0.5 * slab));
	color = mix(color, tint * 1.7, lip * 0.85);
	color = mix(color, color * vec3(0.55, 0.5, 0.46), hollow * 0.55 * (1.0 - fresh));
	color = mix(color, earth * 1.7, smoothstep(0.45, 0.9, up) * smoothstep(0.4, 0.65, grain) * 0.4 * (1.0 - fresh));
	color *= 1.0 - 0.6 * smoothstep(LEDGE + 0.1, LEDGE + 0.02, under) * smoothstep(LEDGE - 0.02, LEDGE + 0.01, under);
	color *= 1.0 - 0.6 * hair;
	color = mix(color, mix(tint * 0.62, earth * 0.08, smoothstep(0.0, 0.9, deep)), crack);

	vec3 slope_ = (h.yzw + tilt * 0.75 * hewn) * (1.0 - 0.5 * edge);
	n = normalize(n - (slope_ - n * dot(slope_, n)));
	ALBEDO = color;
	NORMAL = normalize(mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * n);
	ROUGHNESS = mix(mix(0.9, 0.62 - 0.25 * marble * slab, max(edge, slab * 0.7)), 0.97, max(max(fresh, soil), crack));
	SPECULAR = 0.35;
	AO = 1.0 - max(max(mix(0.3, 0.95, deep) * crack, 0.5 * hair), 0.4 * hollow * (1.0 - fresh));
	EMISSION = vec3(0.9, 0.2, 0.025) * crack * smoothstep(0.3, 1.0, deep) * smoothstep(0.35, 1.0, strain);
	EMISSION += color * vec3(0.18, 0.145, 0.1) * marble * (1.0 - 0.8 * crack) * (0.75 - 0.35 * up);
}
