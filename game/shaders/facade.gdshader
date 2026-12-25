shader_type spatial;

#include "noise.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.5, 0.58, 0.66);
uniform vec3 sky : source_color = vec3(0.85, 0.9, 0.95);
uniform float dusk = 0.0;
uniform float seed = 0.0;
varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	float along = abs(out_way.x) > abs(out_way.z) ? at.z : at.x;
	float upright = 1.0 - step(0.5, abs(out_way.y));
	vec2 cell = vec2(along / 3.1, at.y / 4.4);
	vec2 id = floor(cell);
	vec2 part = fract(cell);
	float bar = max(step(part.x, 0.035), step(part.y, 0.05));
	float thin = step(abs(part.x - 0.52), 0.012);
	float own = hash3(vec3(id, 5.0 + seed));
	vec3 ray = reflect(normalize(at - CAMERA_POSITION_WORLD), out_way);
	ray += (vec3(own, fract(own * 7.0), fract(own * 13.0)) - 0.5) * 0.07;
	float high = smoothstep(-0.35, 0.45, ray.y + 0.02 * at.y);
	float cloud = smoothstep(0.44, 0.58, layers(vec3(along * 0.045 + ray.x * 1.6, at.y * 0.03 + ray.y * 2.0, seed)));
	float skyline = step(at.y + 26.0 * ray.y, 9.0 + 16.0 * hash3(vec3(floor((along + 30.0 * ray.x) / 7.0), 1.0, seed)));
	vec3 glass = mix(vec3(0.2, 0.31, 0.43), sky, 0.18 * high + 0.72 * cloud * high);
	glass = mix(glass, vec3(0.13, 0.2, 0.29), 0.7 * skyline);
	glass *= 0.95 + 0.08 * own;
	glass = mix(glass, sky * 0.8, 0.2 * step(0.82, own) + 0.08 * step(0.55, own));
	float lamp = step(0.86, hash3(vec3(id, 9.0 + seed))) * (0.12 + dusk);
	vec3 color = mix(glass, tint * 0.95, max(bar, thin * 0.6) * 0.85);
	color = mix(vec3(0.6, 0.62, 0.65) * (0.9 + 0.15 * layers(at)), color, upright);
	color *= mix(0.7, 1.0, smoothstep(0.0, 6.0, at.y));
	ALBEDO = color * 0.55;
	EMISSION = color * upright * mix(0.3, 0.2, dusk);
	EMISSION += vec3(1.0, 0.86, 0.62) * lamp * (1.0 - max(bar, thin)) * upright * 0.45 * smoothstep(0.0, 0.2, part.y - 0.1);
	ROUGHNESS = mix(0.16, 0.8, max(bar, 1.0 - upright));
	SPECULAR = 0.6;
}
