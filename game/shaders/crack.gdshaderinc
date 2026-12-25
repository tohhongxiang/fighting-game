#include "line.gdshaderinc"

const vec2 HALF = vec2(2.85, 2.25);

uniform float wear = 0.0;
uniform float seed = 0.0;
uniform vec2 mark = vec2(0.3, 0.2);

vec3 broken(vec2 p, float px) {
	float reach = wear * 6.4;
	vec2 q = p - mark;
	q += 0.16 * (vec2(noise3(vec3(p * 1.7, 1.0 + seed)), noise3(vec3(p * 1.7, 9.0 + seed))) - 0.5);
	float r = length(q);
	float a = atan(q.y, q.x) / TAU + 0.5;
	float many = r < 0.5 ? 9.0 : 15.0;
	float spoke = a * many + 0.3 * noise3(vec3(floor(a * many), 3.0, seed));
	float who = floor(spoke);
	float across = abs(fract(spoke + 0.5) - 0.5) / many * TAU * r;
	float hoops = r * 1.35 + 0.7 * hash3(vec3(who, 7.0, seed));
	float ring = floor(hoops);
	float along = abs(fract(hoops + 0.5) - 0.5) / 1.35;
	float grown = smoothstep(reach, reach - 0.35, r + 0.9 * hash3(vec3(who, 5.0, seed)));
	float hoop = step(0.42, hash3(vec3(who, ring, 2.0 + seed)));
	float crack = max(line(across, 0.009, px), line(along, 0.007, px) * hoop) * grown;
	crack = max(crack, line(r, 0.05, px) * step(0.01, reach));
	vec2 tilt = (vec2(hash3(vec3(who, ring, 11.0)), hash3(vec3(who, ring, 13.0))) - 0.5) * grown;
	return vec3(tilt, crack);
}
