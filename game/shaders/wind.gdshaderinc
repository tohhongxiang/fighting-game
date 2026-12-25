global uniform float boss_dire;

vec3 breeze(vec2 p, float t) {
	float gust = 0.5 + 0.32 * sin(dot(p, vec2(0.13, 0.09)) - t * 1.15) + 0.18 * sin(dot(p, vec2(-0.07, 0.21)) - t * 1.9 + 1.7);
	return vec3(0.8, 0.0, 0.35) * gust * (1.0 + 1.3 * boss_dire);
}

vec3 lean(vec3 p, float t) {
	float high = max(p.y, 0.0) / 14.0;
	return breeze(p.xz, t) * high * high * 0.5;
}
