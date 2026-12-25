const int MOST = 108;

uniform vec3 points[MOST];
uniform int cols = 9;
uniform int rows = 8;
uniform bool loop = false;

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

vec3 drape(vec2 uv) {
	float down = clamp(uv.y, 0.0, float(rows - 1));
	int c = int(floor(uv.x));
	int r = min(int(floor(down)), rows - 2);
	float x = uv.x - float(c);
	vec3 low = across(c, r + 1, x);
	return bend(across(c, r - 1, x), across(c, r, x), low, across(c, r + 2, x), down - float(r)) + (across(c, rows - 1, x) - across(c, rows - 2, x)) * (uv.y - down);
}
