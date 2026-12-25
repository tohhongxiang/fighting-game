float line(vec2 p, vec2 a, vec2 b, float wide) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)) - wide;
}

float key(vec2 p, float wide) {
	p.x = fract(p.x) * 1.2;
	float d = min(line(p, vec2(0.1, 0.1), vec2(0.1, 0.9), wide), line(p, vec2(0.1, 0.9), vec2(0.88, 0.9), wide));
	d = min(d, min(line(p, vec2(0.88, 0.9), vec2(0.88, 0.36), wide), line(p, vec2(0.88, 0.36), vec2(0.48, 0.36), wide)));
	d = min(d, min(line(p, vec2(0.48, 0.36), vec2(0.48, 0.64), wide), line(p, vec2(0.0, 0.1), vec2(1.2, 0.1), wide)));
	return d;
}
