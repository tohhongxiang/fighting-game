shader_type spatial;
render_mode cull_disabled;

#include "noise.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.4);
uniform float seed = 0.0;
varying float fold;

void vertex() {
	float down = UV.y;
	float gust = noise3(vec3(TIME * 0.55 + seed, UV.x * 1.4, seed)) - 0.45;
	fold = sin(down * 7.0 - TIME * 2.1 + seed + UV.x * 2.5) * 0.16 * down + gust * 0.9 * down * down;
	VERTEX.z += fold + 0.03 * sin(UV.x * 22.0);
	NORMAL = normalize(vec3(0.12 * cos(UV.x * 22.0), -0.5 * cos(down * 7.0 - TIME * 2.1 + seed) * down * 0.3, 1.0));
}

void fragment() {
	vec2 p = UV * vec2(1.5, 5.0);
	vec2 rim = min(p, vec2(1.5, 5.0) - p);
	float border = step(0.1, min(rim.x, rim.y)) - step(0.15, min(rim.x, rim.y));
	vec2 key = vec2(fract(p.x / 0.3), (p.y - 4.1) / 0.42);
	float meander = step(0.0, key.y) * step(key.y, 1.0) * max(max(step(abs(key.y - 0.9), 0.1), step(abs(key.x - 0.12), 0.11)), max(step(abs(key.y - 0.12), 0.1) * step(key.x, 0.75), step(abs(key.x - 0.7), 0.1) * step(key.y, 0.65)));
	float ring = abs(length(p - vec2(0.75, 1.7)) - 0.36);
	float spoke = step(length(p - vec2(0.75, 1.7)), 0.3) * step(0.72, cos(8.0 * atan(p.x - 0.75, p.y - 1.7)));
	float ink = max(max(border, meander * step(0.2, rim.x)), max(step(ring, 0.045), spoke));
	float worn = layers(vec3(p * 2.3, seed));
	float torn = noise3(vec3(p.x * 7.0, seed, 1.0)) * 0.35;
	if (p.y > 4.95 - torn || noise3(vec3(p * 1.9, seed + 4.0)) > 0.9) {
		discard;
	}
	vec3 cloth = mix(tint, vec3(0.62, 0.57, 0.46), ink * 0.8) * mix(0.68, 1.1, worn);
	cloth *= 0.94 + 0.06 * sin(p.x * 190.0) * sin(p.y * 190.0);
	ALBEDO = cloth;
	BACKLIGHT = cloth * 0.9;
	ROUGHNESS = 0.95;
}
