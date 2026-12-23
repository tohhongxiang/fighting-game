shader_type spatial;
render_mode diffuse_burley, cull_disabled;

#include "water.gdshaderinc"

uniform float front = 0.0;
uniform float tall = 3.0;
uniform float broken : hint_range(0.0, 1.0) = 0.0;
uniform float drain : hint_range(0.0, 1.0) = 0.0;
varying vec2 rest;

const float CREST = 2.4;

float edge_at(float x) {
	return front + 1.5 * sin(x * 0.21) + 0.8 * sin(x * 0.47 + 1.7) + 0.9 * (noise3(vec3(x * 0.16, 3.0, clock * 0.25)) - 0.5) + 0.7 * (noise3(vec3(x * 0.55, 8.0, clock * 0.6)) - 0.5);
}

vec4 surge(vec2 p) {
	float behind = edge_at(p.x) - p.y;
	float ragged = 0.5 + 0.28 * (1.0 + sin(p.x * 0.42 + 0.6)) + 0.75 * noise3(vec3(p.x * 0.3, clock * 0.5, 2.0));
	float ends = smoothstep(23.0, 20.0, abs(p.x));
	ragged *= ends;
	float peak = tall * ragged;
	float away = behind - CREST;
	float wide = away < 0.0 ? mix(1.15, 1.5, broken) : 3.4;
	float hump = exp(-away * away / (wide * wide));
	float turn = clamp(away / 5.5, -1.0, 1.0) * PI;
	float sheet = 0.34 * smoothstep(0.0, 1.6, behind) * (1.0 - drain) * ends;
	vec3 small = chop(p) * smoothstep(0.6, 3.0, behind) * (1.0 - drain);
	float y = peak * hump + sheet;
	float lean = peak * (0.85 * hump * hump * (1.0 - 0.6 * broken) + 0.3 * hump * cos(turn));
	return vec4(small.x, y + small.y * 0.8, lean + small.z, behind);
}

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec4 at = surge(rest);
	VERTEX += vec3(at.x, at.y - 0.06, at.z);
}

void fragment() {
	vec4 here = surge(rest);
	if (here.w < 0.0) {
		discard;
	}
	vec3 right = vec3(0.15, 0.0, 0.0) + surge(rest + vec2(0.15, 0.0)).xyz - here.xyz;
	vec3 back = vec3(0.0, 0.0, 0.15) + surge(rest + vec2(0.0, 0.15)).xyz - here.xyz;
	vec3 fine = slope(vec3(rest.x * 1.5, clock * 0.9, rest.y * 1.2 - clock * 1.5));
	vec3 up = normalize(cross(back, right) + vec3(fine.x, 0.0, fine.z) * 0.05);
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	NORMAL *= sign(dot(NORMAL, VIEW));
	vec2 tilt = NORMAL.xy - (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;

	float path;
	float deep;
	vec3 under;
	vec3 scene = beneath(SCREEN_UV, VERTEX, tilt, 0.045, 0.0, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, path, deep, under);
	vec3 clear = exp(-path * EXTINCTION * 1.5);
	float lit = clamp(here.y / max(tall, 0.5), 0.0, 1.0);

	float top = smoothstep(CREST - 0.4, CREST + 1.6, here.w);
	vec2 flow = vec2(rest.x * mix(0.45, 1.0, top), (rest.y - front * 0.55) * mix(1.5, 1.0, top));
	float lip = smoothstep(0.62, 0.95, lit) * smoothstep(1.0, 0.0, abs(here.w - CREST + 0.5) / 2.2);
	float face = (1.0 - smoothstep(0.2, CREST, here.w)) * mix(0.0, 0.95, broken);
	float trail = 0.72 * exp(-max(here.w - CREST, 0.0) * mix(0.34, 0.16, broken)) * smoothstep(CREST - 0.6, CREST + 0.8, here.w);
	float rim = 1.0 - smoothstep(0.0, 0.75, here.w);
	float touch_ = (1.0 - smoothstep(0.0, 0.3, deep)) * smoothstep(1.4, 2.4, here.w) * 0.55;
	float thick = max(max(max(lip, face), max(trail, touch_)), rim * 0.95) * (1.0 - 0.55 * drain);
	thick = max(thick, broken * (1.0 - smoothstep(0.7, 1.5, here.w)));
	float foam = lace(flow, thick) * step(0.04, thick);

	float gone = smoothstep(drain * 1.25 - 0.18, drain * 1.25, noise3(vec3(rest * 0.6, 4.0)) * 0.7 + noise3(vec3(rest * 2.1, 9.0)) * 0.3 + 0.001);
	float wet = smoothstep(0.0, 0.5, here.w) * mix(1.0, gone, step(0.001, drain));
	float fresnel = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 murk = mix(vec3(0.015, 0.1, 0.12), vec3(0.1, 0.42, 0.38), lit * lit);
	murk *= 1.0 - 0.6 * smoothstep(0.75, 0.6, lit) * smoothstep(0.3, 0.5, lit) * step(here.w, CREST);
	murk += vec3(0.05, 0.17, 0.15) * caustic(rest * 0.9 + here.y * 0.4) * smoothstep(0.25, 0.8, lit) * 0.5;
	ALBEDO = mix(murk * (1.0 - clear.g), vec3(0.88, 0.95, 0.95), foam);
	EMISSION = (scene * clear * (1.0 - fresnel) + murk * 0.3 * (1.0 - clear.g)) * (1.0 - foam);
	ROUGHNESS = mix(0.07, 0.85, foam);
	SPECULAR = mix(0.6, 0.2, foam);
	ALPHA = wet * mix(1.0, 0.9, foam);
}
