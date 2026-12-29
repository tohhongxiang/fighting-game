global uniform sampler3D noise_lattice : filter_linear, repeat_enable;
global uniform sampler3D noise_corners : filter_nearest, repeat_enable;
const float LATTICE = 1.0 / 64.0;

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

#if CURRENT_RENDERER == RENDERER_MOBILE
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	return textureLod(noise_lattice, (i + f * f * (3.0 - 2.0 * f) + 0.5) * LATTICE, 0.0).r;
}
#else
float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
#endif

float layers(vec3 p) {
	return noise3(p) * 0.55 + noise3(p * 2.3 + 7.1) * 0.3 + noise3(p * 5.1 + 3.7) * 0.15;
}

vec3 slope(vec3 p) {
	float here = noise3(p);
	return vec3(noise3(p + vec3(0.12, 0, 0)), noise3(p + vec3(0, 0.12, 0)), noise3(p + vec3(0, 0, 0.12))) - here;
}

float rift(vec3 p, float wide) {
	float bent = 0.5 * noise3(p * 0.9 + 3.0) + 0.13 * noise3(p * 3.7);
	vec2 way = abs(fract(vec2(dot(p, vec3(0.19, 0.11, 0.23)), dot(p, vec3(-0.17, 0.24, 0.08))) + bent) - 0.5);
	float held = smoothstep(0.5, 0.68, noise3(p * 0.37 + 21.0));
	return (1.0 - smoothstep(0.0, wide, min(way.x, way.y + 0.02))) * held;
}

#if CURRENT_RENDERER == RENDERER_MOBILE
float flat_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	return textureLod(noise_lattice, vec3(i + f * f * (3.0 - 2.0 * f) + 0.5, 1.5) * LATTICE, 0.0).r;
}
#else
float flat_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash3(vec3(i, 1.0)), hash3(vec3(i + vec2(1.0, 0.0), 1.0)), f.x), mix(hash3(vec3(i + vec2(0.0, 1.0), 1.0)), hash3(vec3(i + vec2(1.0, 1.0), 1.0)), f.x), f.y);
}
#endif
