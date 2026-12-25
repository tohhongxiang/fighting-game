shader_type spatial;
render_mode fog_disabled, cull_disabled;
stencil_mode write, compare_always, 7;

#include "noise.gdshaderinc"
#include "soft.gdshaderinc"

const int MOST = 96;

uniform vec3 points[MOST];
uniform int cols = 9;
uniform int rows = 8;
uniform bool loop = false;
uniform vec3 tint = vec3(1.0);

vec3 knot(int c, int r) {
	c = loop ? (c + cols) % cols : clamp(c, 0, cols - 1);
	return points[clamp(r, 0, rows - 1) * cols + c];
}

vec3 bend(vec3 a, vec3 b, vec3 c, vec3 d, float t) {
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t + (3.0 * b - a - 3.0 * c + d) * t * t * t);
}

vec3 across(int c, int r, float t) {
	return bend(knot(c - 1, r), knot(c, r), knot(c + 1, r), knot(c + 2, r), t);
}

void vertex() {
	float down = min(UV.y, float(rows - 1));
	int c = int(floor(UV.x));
	int r = min(int(floor(down)), rows - 2);
	float x = UV.x - float(c);
	vec3 low = across(c, r + 1, x);
	VERTEX = bend(across(c, r - 1, x), across(c, r, x), low, across(c, r + 2, x), down - float(r));
	VERTEX += (across(c, rows - 1, x) - across(c, rows - 2, x)) * (UV.y - down);
}

void fragment() {
	vec3 across_ = normalize(dFdx(VERTEX));
	vec3 along_ = normalize(dFdy(VERTEX));
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	vec2 thread = UV * vec2(46.0, 30.0);
	vec2 wide = fwidth(thread);
	float see = 1.0 - smoothstep(0.8, 2.6, max(wide.x, wide.y));
	float knit = sin(thread.x) * sin(thread.y) * see;
	float fold = layers(vec3(UV * vec2(2.4, 0.7), 3.0));
	float hem = float(rows - 1) - UV.y;
	float braid = loop ? 0.0 : smoothstep(0.02, 0.0, abs(hem - 0.3) - 0.045);
	float band = loop ? 0.0 : smoothstep(0.34, 0.3, hem);
	NORMAL = normalize(NORMAL + (cos(thread.x) * sin(thread.y) * across_ + sin(thread.x) * cos(thread.y) * along_) * see * 0.12);
	vec3 dye = COLOR.rgb * mix(vec3(1.0), vec3(0.75, 0.45, 1.1), step(COLOR.g, COLOR.r * 0.2)) * (0.78 + 0.44 * fold) * (1.0 + 0.2 * knit);
	dye = mix(dye, dye * vec3(0.5, 0.35, 0.4), band * 0.7);
	dye = mix(dye, vec3(0.7, 0.36, 0.06), braid * 0.85) * tint * (FRONT_FACING ? 1.0 : 0.42);
	ALBEDO = dye;
	ROUGHNESS = mix(0.88, 0.4, braid);
	METALLIC = braid * 0.7;
	SPECULAR = 0.12;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = dye * 0.2 + rim * (dye + vec3(0.02, 0.01, 0.02)) * 0.5;
}
