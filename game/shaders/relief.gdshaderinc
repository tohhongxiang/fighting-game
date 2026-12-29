#include "noise.gdshaderinc"

vec4 rough(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
#if CURRENT_RENDERER == RENDERER_MOBILE
	vec4 low = textureLod(noise_corners, (i + 0.5) * LATTICE, 0.0);
	vec4 high = textureLod(noise_corners, (i + vec3(0.5, 0.5, 1.5)) * LATTICE, 0.0);
	float a = low.r;
	float b = low.g;
	float c = low.b;
	float d = low.a;
	float e = high.r;
	float g = high.g;
	float h = high.b;
	float k = high.a;
#else
	float a = hash3(i);
	float b = hash3(i + vec3(1, 0, 0));
	float c = hash3(i + vec3(0, 1, 0));
	float d = hash3(i + vec3(1, 1, 0));
	float e = hash3(i + vec3(0, 0, 1));
	float g = hash3(i + vec3(1, 0, 1));
	float h = hash3(i + vec3(0, 1, 1));
	float k = hash3(i + vec3(1, 1, 1));
#endif
	vec3 one = vec3(b - a, c - a, e - a);
	vec3 two = vec3(a - b - c + d, a - c - e + h, a - b - e + g);
	float three = b + c - a - d + e - g - h + k;
	return vec4(a + dot(one, u) + two.x * u.x * u.y + two.y * u.y * u.z + two.z * u.z * u.x + three * u.x * u.y * u.z,
		6.0 * f * (1.0 - f) * (one + vec3(two.x * u.y + two.z * u.z, two.y * u.z + two.x * u.x, two.z * u.x + two.y * u.y) + three * u.yzx * u.zxy));
}

vec4 rough_at(vec3 p, float scale, float pixel) {
	if (pixel * scale > 0.7) {
		return vec4(0.0);
	}
	vec4 n = rough(p * scale);
	return vec4(n.x - 0.5, n.yzw * scale) * (1.0 - smoothstep(0.25, 0.7, pixel * scale));
}

float fine(float scale, float pixel) {
	return 1.0 - smoothstep(0.2, 0.6, pixel * scale);
}

struct Cell {
	vec3 to;
	float id;
	float edge;
	vec3 away;
};

Cell cells(vec3 p, float loose, float brick) {
	vec3 base = floor(p - 0.5);
	vec3 one = vec3(9.0);
	vec3 two = vec3(9.0);
	vec3 home = base;
#if CURRENT_RENDERER == RENDERER_MOBILE
	vec4 low = textureLod(noise_corners, (base + 0.5) * LATTICE, 0.0);
	vec4 high = textureLod(noise_corners, (base + vec3(0.5, 0.5, 1.5)) * LATTICE, 0.0);
#endif
	for (int i = 0; i < 8; i++) {
		vec3 at = base + vec3(float(i & 1), float((i >> 1) & 1), float(i >> 2));
#if CURRENT_RENDERER == RENDERER_MOBILE
		float h = i < 4 ? low[i] : high[i - 4];
#else
		float h = hash3(at);
#endif
		float row = (fract(at.y * 0.5) * 4.0 - 1.0) * 0.25 * brick;
		vec3 to = at + 0.5 + vec3(row, 0.0, row) + (vec3(h, fract(h * 57.31), fract(h * 113.7)) - 0.5) * loose - p;
		if (dot(to, to) < dot(one, one)) {
			two = one;
			one = to;
			home = at;
		} else if (dot(to, to) < dot(two, two)) {
			two = to;
		}
	}
	vec3 gap = two - one;
	float wide = max(length(gap), 0.001);
	return Cell(one, hash3(home + 31.7), (dot(two, two) - dot(one, one)) / (2.0 * wide), -gap / wide);
}

vec3 bump(vec3 n, vec3 px, vec3 py, vec2 rise) {
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	return normalize(abs(det) * n - sign(det) * (rise.x * a + rise.y * b));
}

vec3 slant(vec3 n, vec3 view, vec3 px, vec3 py, vec3 rx, vec3 ry) {
	vec3 a = cross(py, n);
	vec3 b = cross(n, px);
	float det = dot(px, a);
	vec3 way = n - view / max(dot(n, view), 0.25);
	return (dot(way, a) * rx + dot(way, b) * ry) / (abs(det) < 1e-12 ? 1e-12 : det);
}

float reach(vec3 at, vec4 core, float rag) {
	return core.w > 0.0 ? 1.0 - smoothstep(0.45, 1.0, distance(at, core.xyz) / core.w + 0.5 * (rag - 0.5)) : 0.0;
}

vec2 torn(vec3 at, float size, float wide, float much) {
	if (much <= 0.0) {
		return vec2(0.0);
	}
	vec3 bent = at / size + (vec3(noise3(at * 1.3), noise3(at * 1.3 + 17.0), noise3(at * 1.3 + 31.0)) - 0.5) * 0.55;
	float gap = cells(bent, 1.0, 0.0).edge * size;
	wide *= much * smoothstep(0.3, 0.6, noise3(at * 0.8 / size + 5.0));
	return vec2(1.0 - smoothstep(wide * 0.5, wide + 0.001, gap), exp(-gap * 11.0) * smoothstep(0.0, 0.03, wide));
}

float least(vec3 v) {
	return min(v.x, min(v.y, v.z));
}
