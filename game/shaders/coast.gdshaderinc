const vec2 HUB = vec2(0.0, -21.0);
const float RADIUS = 22.0;
const vec2 OVAL = vec2(37.0, 47.0);
const float TIPS = -14.0;

float coast(vec2 p) {
	return length(vec2(p.x, max(p.y - HUB.y, 0.0))) - RADIUS;
}

vec2 outward(vec2 p) {
	return normalize(vec2(p.x, max(p.y - HUB.y, 0.0)) + 0.0001);
}
