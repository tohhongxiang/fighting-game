shader_type spatial;
render_mode fog_disabled;

#include "relief.gdshaderinc"

global uniform float boss_dire;
uniform float fury : hint_range(0.0, 1.0) = 0.0;
uniform float weak : hint_range(0.0, 1.0) = 0.0;
uniform float still : hint_range(0.0, 1.0) = 0.0;
uniform vec3 heart;
uniform vec3 wound;
uniform float span = 4.0;
instance uniform vec3 hearth = vec3(0.0, -99.0, 0.0);
instance uniform vec4 core = vec4(0.0);
instance uniform float hurt = 0.0;
instance uniform float heat = 0.0;
varying vec4 rest;
varying vec3 ridge;
varying vec3 dent;
varying vec3 spot;

void vertex() {
	rest = CUSTOM0;
	ridge = CUSTOM1.xyz;
	dent = CUSTOM2.xyz;
	float blow = smoothstep(0.52, 0.85, noise3(rest.xyz * 0.55 + 4.0)) * 0.3 + smoothstep(0.55, 0.9, noise3(rest.xyz * 1.7)) * 0.1;
	VERTEX -= NORMAL * blow * smoothstep(0.1, 0.9, rest.w) * smoothstep(0.0, 0.7, least(ridge));
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 beaten(vec3 at, float pixel, float smith) {
	Cell mark = cells(at * 2.6, 0.8, 0.0);
	vec4 h = vec4(dot(mark.to, mark.to) - 0.25, -2.0 * mark.to * 2.6) * 0.055 * fine(2.6, pixel) * smith;
	h += rough_at(at + 5.0, 0.8, pixel) * 0.16;
	h += rough_at(at, 6.0, pixel) * 0.016;
	h += rough_at(at, 19.0, pixel) * 0.004;
	return h;
}

float scored(vec3 at, vec3 way, vec3 off, float pixel) {
	if (pixel > 0.066) {
		return 0.0;
	}
	vec3 side = normalize(cross(way, vec3(0.3, 0.2, 0.9)));
	vec3 deep = cross(way, side);
	float cut = rough(vec3(dot(at, way) * 0.45, dot(at, side) * 9.0, dot(at, deep) * 1.6) + off).x;
	return smoothstep(0.83, 0.9, cut) * fine(9.0, pixel);
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(rest.xyz);
	vec3 ry = dFdy(rest.xyz);
	vec3 face = normalize(cross(px, py));
	face *= sign(dot(face, VIEW));
	float pixel = max(length(rx), length(ry));
	float gold = smoothstep(0.42, 0.62, COLOR.g / max(COLOR.r, 0.01));
	float blue = step(COLOR.r, COLOR.b);
	float patch_ = noise3(rest.xyz * 0.33 + 9.0);
	float smith = mix(1.0, 0.22, gold) * mix(0.3, 1.0, smoothstep(0.3, 0.55, patch_)) * (1.0 - 0.8 * blue);

	vec3 lean = slant(face, VIEW, px, py, rx, ry);
	vec3 at = rest.xyz;
	vec4 h = beaten(at, pixel, smith);
	if (pixel < 0.035) {
		at += lean * clamp(-h.x, -0.05, 0.12);
		h = beaten(at, pixel, smith);
	}

	float line = max(scored(at, normalize(vec3(0.5, 0.8, 0.2)), vec3(0.0), pixel), scored(at, normalize(vec3(0.9, -0.35, 0.3)), vec3(7.0), pixel));
	float grain = layers(at * 1.5);
	float rag = layers(at * 2.7 + 3.0);
	float grit = noise3(at * 14.0) * fine(14.0, pixel);
	float rim = smoothstep(0.0, 0.05, 0.05 + 0.42 * (rag - 0.38) + 0.05 * grit - least(ridge));
	float bevel = 1.0 - smoothstep(0.0, 0.12, least(ridge));
	float nook = 1.0 - smoothstep(0.0, 0.8 * rag + 0.15, least(dent));
	float streak = smoothstep(0.52, 0.76, rough(at * vec3(3.1, 0.3, 3.1) + 13.0).x) * smoothstep(0.35, 0.65, noise3(at * 0.5 + 21.0));
	float grime = smoothstep(0.4, 0.68, layers(at * 0.42 + 11.0) + 0.16 * (grit - 0.5) + 0.12 * (rag - 0.5));
	grime = clamp(grime * mix(0.85, 0.5, gold) + nook + smoothstep(0.03, 0.12, -h.x) * 0.5, 0.0, 1.0) * (1.0 - rim);
	float soot = 1.0 - smoothstep(1.2, 4.2, distance(at, hearth) + 2.4 * (rag - 0.5));
	soot = max(soot, hurt * smoothstep(0.35, 0.6, rag));

	NORMAL = normalize(mix(face, NORMAL, bevel * 0.75));
	NORMAL = bump(NORMAL, px, py, vec2(dot(h.yzw, rx), dot(h.yzw, ry)) * (1.0 - 0.6 * bevel));

	vec3 tone = mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.59, 0.11))) * vec3(1.35, 0.92, 0.6), COLOR.rgb, 0.8);
	vec3 metal = tone * mix(0.4, 0.95, grain) * mix(0.86, 1.1, grit);
	metal = mix(metal, tone * vec3(0.2, 0.15, 0.16), grime * 0.85);
	metal = mix(metal, vec3(0.1, 0.19, 0.155) * mix(0.7, 1.3, grit), streak * (0.3 + 0.5 * nook) * (1.0 - 0.6 * gold) * (1.0 - blue));
	metal = mix(metal, tone * vec3(1.5, 1.5, 1.4) + 0.08, clamp(rim * 0.85 + line * 0.7, 0.0, 1.0));
	metal = mix(metal, vec3(0.012, 0.01, 0.01), soot * 0.85);
	float pale = smoothstep(0.0, 8.0, weak * 44.0 - distance(spot, wound) - 5.0 * rag);
	metal = mix(metal, vec3(dot(metal, vec3(0.3, 0.59, 0.11))) * vec3(0.62, 0.74, 0.95), pale * 0.6);

	float crust = still * smoothstep(0.25, 0.6, layers(at * 0.7 + 31.0) + 0.35 * nook + 0.25 * NORMAL.y);
	metal = mix(metal * (1.0 - 0.35 * still), mix(vec3(0.13, 0.235, 0.19), vec3(0.24, 0.31, 0.25), rag) * mix(0.7, 1.15, grit), crust * 0.8);

	float worn = max(boss_dire, 0.6 * fury);
	metal = mix(metal, vec3(dot(metal, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 0.98, 0.9), 0.35 * worn) * (1.0 - 0.22 * worn);
	vec2 split_ = torn(at, hurt > 0.0 ? 1.3 : 2.6, 0.1, max(boss_dire * reach(at, core, rag), hurt * 0.7));
	float crack = split_.x;
	float seam = split_.y;

	vec3 bounce = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float sheen = smoothstep(0.1, 0.95, bounce.y) + 0.8 * smoothstep(0.88, 0.98, bounce.y);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float near = exp(-rest.w * rest.w * 9.0) * fury * (1.0 - pale) * (1.0 - 0.85 * smoothstep(span, span * 2.75, distance(spot, heart)));
	vec3 ember = mix(vec3(1.0, 0.17, 0.015), vec3(1.0, 0.3, 0.05), boss_dire);
	ALBEDO = metal;
	METALLIC = mix(0.85, 0.15, max(max(max(grime * 0.6, soot), streak * 0.7), 0.4 * still + 0.6 * crust));
	ROUGHNESS = clamp(mix(mix(0.36, 0.26, gold), 0.8, max(max(grime * 0.85, soot), 0.6 * still + 0.4 * crust)) - 0.14 * rim + 0.2 * (grit - 0.5) * (1.0 - rim), 0.14, 1.0);
	AO = 1.0 - 0.6 * max(nook, crack);
	EMISSION = metal * sheen * 0.42 * (1.0 - 0.75 * still) * (1.0 - 0.5 * boss_dire) * (1.0 - 0.85 * grime) * (1.0 - soot);
	EMISSION += edge * mix(vec3(0.1, 0.07, 0.035), vec3(0.5, 0.12, 0.015), 0.3 * fury * (1.0 - 0.75 * boss_dire));
	EMISSION += (near * mix(0.08, 0.05, boss_dire) + fury * 0.015 * (1.0 - boss_dire) * (1.0 - grime) + seam * 0.4) * ember * mix(0.5, 1.0, grain);
	EMISSION = mix(EMISSION, mix(vec3(1.7, 0.4, 0.05), vec3(2.2, 1.15, 0.36), boss_dire) * (0.8 + 0.2 * sin(TIME * 5.0 + at.y * 2.0)), crack);
	float forge = clamp(heat * 1.4 - 0.35 * grime + 0.3 * rim - 0.25 * (1.0 - rag), 0.0, 1.0) * step(0.001, heat) * mix(0.06, 1.0, max(rim, bevel * bevel));
	EMISSION += mix(vec3(0.7, 0.06, 0.005), vec3(1.9, 0.42, 0.03), forge) * forge * (0.75 + 0.5 * grain);
}
