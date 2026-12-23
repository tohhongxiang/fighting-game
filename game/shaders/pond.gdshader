shader_type spatial;
render_mode diffuse_burley, cull_disabled;

#include "water.gdshaderinc"

const int RIPPLES = 12;
const float SHORE = -5.9;

uniform vec4 ripples[RIPPLES];
uniform vec3 beast = vec3(0.0, 0.0, -15.0);
varying vec2 rest;

vec3 swell(vec2 p) {
	vec3 sum = chop(p);
	for (int i = 0; i < RIPPLES; i++) {
		vec4 r = ripples[i];
		float age = clock - r.z;
		if (r.w <= 0.0 || age < 0.0 || age > 6.0) {
			continue;
		}
		vec2 gap = p - r.xy;
		float far = max(length(gap), 0.01);
		float front = 5.4 * age;
		float band = (far - front) / (2.2 + 1.3 * age);
		float tall = r.w * exp(-band * band) * exp(-0.75 * age) * smoothstep(0.0, 0.12, age);
		float turn = TAU / 3.9 * (far - front);
		sum += vec3(gap.x / far * tall * 0.75 * cos(turn), tall * sin(turn), gap.y / far * tall * 0.75 * cos(turn));
	}
	return sum * mix(0.25, 1.0, smoothstep(SHORE, SHORE - 3.5, p.y));
}

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX += swell(rest);
}

void fragment() {
	vec3 here = swell(rest);
	vec3 right = vec3(0.12, 0.0, 0.0) + swell(rest + vec2(0.12, 0.0)) - here;
	vec3 back = vec3(0.0, 0.0, 0.12) + swell(rest + vec2(0.0, 0.12)) - here;
	float moved = beast.y * exp(-0.16 * max(distance(rest, beast.xz) - 7.0, 0.0));
	vec3 fine = slope(vec3(rest.x * 1.3, clock * 0.5, rest.y * 1.9)) * (0.9 + 0.9 * moved);
	vec3 up = normalize(cross(back, right) + vec3(fine.x, 0.0, fine.z) * 0.03);
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	vec2 tilt = NORMAL.xy - (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;

	float path;
	float deep;
	vec3 under;
	vec3 scene = beneath(SCREEN_UV, VERTEX, tilt, 0.07 + 0.05 * moved, 1.6 * moved, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, path, deep, under);
	vec3 clear = exp(-path * EXTINCTION);
	float froth = noise3(vec3(rest * 1.5, clock * 0.8));
	float bubbles = smoothstep(0.72, 0.8, noise3(vec3(under.x * 2.2, under.y * 1.4 - clock * 4.0, under.z * 2.2))) * moved;

	float thick = 1.0 - smoothstep(0.0, 1.5 + 0.7 * moved, deep + 0.4 * froth);
	thick = max(thick, smoothstep(0.16, 0.5, here.y));
	thick = max(thick, 0.72 * beast.y * (1.0 - smoothstep(6.0, 13.0, distance(rest, beast.xz) + 3.0 * froth)));
	thick = max(thick, 0.9 - smoothstep(0.0, 1.4 + 0.5 * sin(clock * 0.9 + rest.x * 0.4), SHORE - rest.y));
	float foam = lace(rest + here.xz, thick) * step(0.05, thick);

	float fresnel = 0.03 + 0.97 * pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 5.0);
	vec3 murk = mix(vec3(0.018, 0.07, 0.08), vec3(0.06, 0.18, 0.18), clamp(here.y * 1.4 + 0.45, 0.0, 1.0)) + bubbles * 0.35;
	ALBEDO = mix(murk * (1.0 - clear.g), vec3(0.86, 0.93, 0.93), foam);
	EMISSION = (scene * clear * (1.0 - fresnel) + murk * 0.18 * (1.0 - clear.g)) * (1.0 - foam);
	ROUGHNESS = mix(0.07, 0.8, foam);
	SPECULAR = mix(0.6, 0.2, foam);
}
