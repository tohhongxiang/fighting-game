#include "relief.gdshaderinc"

const float METRES = 4.0;
const float LEDGE = 0.2;

uniform vec4 cuts[11];
uniform vec3 cores[8];
uniform vec3 bulk = vec3(2.6, 1.75, 1.95);
uniform float seed = 0.0;
instance uniform float piece = -1.0;
instance uniform float strain = 0.0;

struct Form {
	float gap;
	float edge;
	float face;
	float torn;
};

vec3 wander(vec3 p) {
	vec3 r = p + seed;
	return (vec3(noise3(r * 0.9), noise3(r * 0.9 + 17.0), noise3(r * 0.9 + 31.0)) - 0.5) * 0.85 + (vec3(noise3(r * 3.4), noise3(r * 3.4 + 17.0), noise3(r * 3.4 + 31.0)) - 0.5) * 0.2;
}

float cleft(vec3 q) {
	float near = 99.0;
	vec3 home = cores[0];
	for (int i = 0; i < 8; i++) {
		vec3 to = cores[i] - q;
		if (dot(to, to) < near) {
			near = dot(to, to);
			home = cores[i];
		}
	}
	float gap = 9.0;
	for (int i = 0; i < 8; i++) {
		vec3 way = cores[i] - home;
		if (dot(way, way) > 0.001) {
			gap = min(gap, dot((home + cores[i]) * 0.5 - q, normalize(way)));
		}
	}
	return gap;
}

float parted(vec3 q) {
	vec3 home = cores[int(piece)];
	float out_ = -9.0;
	for (int i = 0; i < 8; i++) {
		if (i != int(piece)) {
			out_ = max(out_, dot(q - (home + cores[i]) * 0.5, normalize(cores[i] - home)));
		}
	}
	return out_;
}

Form form(vec3 p) {
	vec3 r = p + seed;
	float a = -9.0;
	float b = -9.0;
	float face = 0.0;
	for (int i = 0; i < 11; i++) {
		float far = dot(p, cuts[i].xyz) - cuts[i].w;
		if (far > a) {
			b = a;
			a = far;
			face = float(i);
		} else {
			b = max(b, far);
		}
	}
	float broken = smoothstep(0.5, 0.75, noise3(r * 1.1 + 5.0));
	float soft = mix(0.05, 0.55, broken);
	float bite = max(soft - a + b, 0.0) / soft;
	float body = a + bite * bite * soft * 0.25;
	body = max(body, (length(p / bulk) - 1.0) * 1.8);
	Cell chip = cells(r * 1.25, 0.9, 0.0);
	float hewn = mix(0.25, 1.0, smoothstep(0.35, 0.6, noise3(r * 0.55 + 9.0))) * step(0.5, face);
	body -= (0.2 * dot(chip.to, chip.to) - 0.05) * hewn;
	body -= (noise3(r * 1.9) - 0.5) * 0.13 * mix(0.3, 1.0, hewn) + (noise3(r * 5.2) - 0.5) * 0.045;
	float under = cuts[0].w - dot(p, cuts[0].xyz);
	body += 0.08 * smoothstep(LEDGE - 0.02, LEDGE + 0.14, under) * smoothstep(LEDGE + 0.55, LEDGE + 0.1, under);
	if (piece >= 0.0) {
		float split = parted(p + wander(p)) - (noise3(r * 2.6 + 40.0) - 0.5) * 0.16;
		float join = max(0.2 - abs(body - split), 0.0) / 0.2;
		return Form(max(body, split) + join * join * 0.05, min(a - b, abs(body - split)), face, smoothstep(-0.02, 0.02, split - body));
	}
	return Form(body, a - b, face, 0.0);
}

vec3 across(vec3 p) {
	const vec2 e = vec2(1.0, -1.0) * 0.0221;
	return normalize(e.xyy * form(p + e.xyy).gap + e.yyx * form(p + e.yyx).gap + e.yxy * form(p + e.yxy).gap + e.xxx * form(p + e.xxx).gap);
}

vec3 middle() {
	return piece < 0.0 ? vec3(0.0) : cores[int(piece)];
}

vec3 hewn_at(vec3 cube) {
	vec3 way = normalize(tan(cube * 1.5708));
	vec3 home = middle();
	float far = 2.6;
	for (int i = 0; i < 14; i++) {
		far = max(far - form(home + way * far).gap * 0.7, 0.05);
	}
	return home + way * far;
}
