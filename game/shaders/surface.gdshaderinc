#include "noise.gdshaderinc"

const float PAINT = 0.0;
const float STEEL = 1.0;
const float RUBBER = 2.0;
const float GLASS = 3.0;
const float LAMP = 4.0;
const float TAIL = 5.0;
const float WOOD = 6.0;
const float STONE = 7.0;
const float CONCRETE = 8.0;

struct Surface {
	vec3 color;
	float rough;
	float metal;
	vec3 glow;
	vec3 bend;
	float shade;
};

Surface surface(float kind, vec3 paint, vec3 p, vec3 face, float edge, float foot, float px) {
	Surface s = Surface(paint, 0.8, 0.0, vec3(0.0), vec3(0.0), 1.0);
	float close = 1.0 - smoothstep(0.03, 0.12, px);
	float broad = layers(p * 0.55 + 3.0);
	float grain = layers(p * 3.1);
	float fine = noise3(p * 13.0);
	float upright = 1.0 - smoothstep(0.35, 0.8, abs(face.y));
	float run = smoothstep(0.5, 0.78, noise3(vec3(p.x * 5.0 + p.z * 5.0, p.y * 0.35, 2.0))) * upright;
	float grime = 1.0 - smoothstep(0.0, 1.3, foot + (broad - 0.5) * 1.6);
	float dust = smoothstep(0.6, 0.95, face.y) * mix(0.35, 1.0, grain);
	vec3 rust = mix(vec3(0.17, 0.062, 0.028), vec3(0.34, 0.14, 0.05), grain) * mix(0.75, 1.2, fine);
	if (kind < 1.5) {
		bool steel = kind > 0.5;
		float worn = edge * 0.42 + grain * 0.62 + broad * 0.3;
		float bare = smoothstep(0.78, 0.84, worn) * (steel ? 0.35 : 1.0);
		float eaten = smoothstep(0.7, 0.86, worn * 0.55 + 0.52 * layers(p * 1.3 + 17.0)) * (steel ? 0.95 : 0.85);
		float weep = run * smoothstep(0.42, 0.62, broad) * 0.55;
		float shift = noise3(p * 0.35 + 8.0);
		s.color = paint * mix(0.78, 1.14, broad) * mix(0.94, 1.05, fine) * mix(0.92, 1.06, shift);
		s.color = mix(s.color, vec3(dot(s.color, vec3(0.33))) * 1.15, 0.25 * shift);
		s.color = mix(s.color, vec3(0.36, 0.37, 0.38), bare);
		s.color = mix(s.color, rust, clamp(eaten + weep * (1.0 - eaten), 0.0, 1.0));
		s.metal = mix(steel ? 0.75 : 0.0, steel ? 0.75 : 0.85, bare) * (1.0 - max(eaten, weep));
		s.rough = mix(steel ? 0.46 : mix(0.26, 0.5, broad), 0.93, max(eaten, weep * 0.7));
		s.rough = mix(s.rough, 0.42, bare * (1.0 - eaten));
		s.bend = slope(p * 1.1) * (steel ? 0.15 : 0.3) + (slope(p * 7.0) * 0.55 * eaten) * close;
	} else if (kind < 2.5) {
		s.color = vec3(0.028, 0.029, 0.032) * mix(0.8, 1.5, grain);
		s.color = mix(s.color, vec3(0.2, 0.175, 0.14), 0.45 * smoothstep(0.45, 0.7, broad));
		s.rough = 0.9;
		s.bend = slope(p * 9.0) * 0.3 * close;
	} else if (kind < 3.5) {
		float film = smoothstep(0.42, 0.75, layers(p * 1.7));
		s.color = mix(vec3(0.012, 0.018, 0.022), vec3(0.16, 0.15, 0.13), film * 0.35);
		s.rough = mix(0.04, 0.5, film);
		s.glow = vec3(0.02, 0.03, 0.036);
	} else if (kind < 4.5) {
		s.color = paint;
		s.rough = 0.2;
		s.glow = paint * 2.6;
	} else if (kind < 5.5) {
		s.color = paint;
		s.rough = 0.25;
		s.glow = paint * 1.5;
	} else if (kind < 6.5) {
		float board = floor((p.x + p.z) * 4.0);
		float ring = layers(vec3(p.x * 9.0 + p.z * 9.0, p.y * 0.8, board));
		s.color = paint * mix(0.5, 1.15, ring) * mix(0.8, 1.15, hash3(vec3(board, 1.0, 4.0)));
		s.rough = 0.8;
		s.bend = slope(vec3(p.x * 9.0, p.y, p.z * 9.0)) * 0.3 * close;
	} else {
		bool stone = kind < 7.5;
		float pit = smoothstep(0.66, 0.78, noise3(p * 6.7)) * smoothstep(0.5, 0.7, broad) * close;
		float hair = rift(p * 0.8, 0.007 + 0.1 * px);
		s.color = paint * mix(0.8, 1.14, grain) * mix(0.9, 1.1, broad);
		if (stone) {
			float vein = smoothstep(0.0, 0.1, abs(noise3(p * vec3(1.1, 0.7, 1.1) + 1.6 * broad) - 0.5));
			s.color = mix(s.color * vec3(0.78, 0.76, 0.74), s.color, vein);
			s.color = mix(s.color, s.color * vec3(1.0, 0.86, 0.68), smoothstep(0.5, 0.75, noise3(p * 0.6 + 9.0)));
		}
		s.color = mix(s.color, paint * 1.18, edge * smoothstep(0.3, 0.55, grain) * 0.75);
		s.color *= 1.0 - 0.35 * pit;
		s.color *= 1.0 - 0.6 * hair * close;
		s.color *= mix(vec3(1.0), vec3(0.4, 0.4, 0.42), run * smoothstep(0.4, 0.65, broad) * 0.6);
		s.rough = mix(0.9, 0.68, edge);
		s.bend = slope(p * 2.1) * 0.45 + slope(p * 6.0) * 0.5 * close;
		s.shade = 1.0 - 0.4 * max(pit, hair * close);
	}
	if (kind < 3.5 || kind > 5.5) {
		s.color = mix(s.color, vec3(0.105, 0.088, 0.07) * mix(0.7, 1.3, grain), clamp(grime, 0.0, 1.0) * 0.75);
		s.color = mix(s.color, vec3(0.32, 0.285, 0.235), dust * 0.32);
		s.rough = mix(s.rough, 0.92, max(clamp(grime, 0.0, 1.0) * 0.7, dust * 0.5));
		s.metal *= 1.0 - max(clamp(grime, 0.0, 1.0) * 0.8, dust * 0.4);
	}
	return s;
}
