float caustic(vec2 p, float t) {
	mat2 turn = mat2(vec2(-0.6, 0.8), vec2(-0.8, -0.6));
	float c = 1.0;
	for (int i = 0; i < 3; i++) {
		p = turn * p * 1.3 + t * 0.15;
		vec2 f = fract(p + 0.35 * sin(p.yx * 2.1 + t)) - 0.5;
		c = min(c, length(f));
	}
	return pow(1.0 - c, 7.0);
}
