shader_type spatial;
render_mode diffuse_burley, specular_disabled;

#include "noise.gdshaderinc"

varying vec2 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	float wear = noise(at * 0.16) * 0.6 + noise(at * 0.7) * 0.4;
	vec3 color = mix(vec3(0.455, 0.475, 0.55), vec3(0.545, 0.565, 0.64), wear);
	vec3 deep = vec3(at.x, 0.0, at.y);
	float grit = layers(deep * 3.4);
	color *= mix(0.78, 1.16, grit) * (0.95 + 0.1 * hash(floor(at * 14.0)));
	color *= 1.0 - 0.3 * smoothstep(0.55, 0.8, layers(deep * 0.23 + 5.0));
	float track = exp(-pow((abs(abs(at.x) - 5.6) - 1.3) * 1.5, 2.0));
	color *= 1.0 - 0.16 * track * noise(at * vec2(2.0, 0.12));
	float seam_line = abs(noise(at * 0.42 + 0.35 * noise(at * 2.6)) - 0.5);
	color *= 1.0 - 0.5 * (1.0 - smoothstep(0.004, 0.018, seam_line));
	float line = step(abs(at.x), 0.17) * step(fract(at.y / 5.0), 0.5);
	line = max(line, step(abs(abs(at.x) - 17.2), 0.13));
	float cross_walk = step(abs(at.y - 1.5), 2.0) * step(fract(at.x / 1.9), 0.52) * step(abs(at.x), 16.4);
	float paint = max(line * step(2.6, abs(at.y - 1.5)), cross_walk) * smoothstep(0.18, 0.42, noise(at * 2.3));
	color = mix(color, vec3(0.8, 0.82, 0.88), paint * 0.8);
	float walk = step(18.6, abs(at.x));
	vec2 tile = fract(at / 2.1);
	float seam = step(tile.x, 0.03) + step(tile.y, 0.03);
	vec3 slab = mix(vec3(0.66, 0.68, 0.74), vec3(0.72, 0.74, 0.8), hash(floor(at / 2.1))) * (1.0 - 0.16 * min(seam, 1.0));
	ALBEDO = pow(mix(color, slab, walk), vec3(2.2));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * slope(deep * 3.0) * vec3(0.5, 0.0, 0.5));
	ROUGHNESS = 1.0;
}
