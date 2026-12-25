#include "noise.gdshaderinc"

float vein(vec3 p) {
	return 1.0 - smoothstep(0.0, 0.06, abs(layers(p) - 0.5));
}

float fracture(vec3 p, float px) {
	float warp = 0.5 * noise3(p * 2.1 + 5.0);
	return (1.0 - smoothstep(0.006, 0.022 + px, abs(noise3(p * 0.8 + warp) - 0.5))) * smoothstep(0.46, 0.6, noise3(p * 0.5 + 11.0));
}

vec3 weathered(vec3 p, vec3 n, float edge, vec3 tint, float px, out float rough, out vec3 bend) {
	float close = 1.0 - smoothstep(0.03, 0.12, px);
	float broad = layers(p * 0.7);
	float grain = layers(p * 4.5);
	float pit = smoothstep(0.7, 0.8, noise3(p * 11.0)) * close * smoothstep(0.45, 0.65, broad);
	float crack = fracture(p, px);
	vec3 color = tint * mix(0.72, 1.16, broad) * mix(0.88, 1.1, grain);
	color = mix(color, tint * vec3(0.62, 0.66, 0.74), 0.45 * vein(p * 0.55 + 3.0));
	float soot = smoothstep(0.35, 0.75, layers(vec3(p.x * 1.6, p.y * 0.35, p.z * 1.6) + 8.0)) * (1.0 - 0.7 * clamp(n.y, 0.0, 1.0));
	color *= mix(1.0, 0.52, soot * 0.75);
	color = mix(color, tint * 1.25, edge * smoothstep(0.3, 0.6, noise3(p * 3.1)));
	float colony = layers(p * 1.35 + 21.0) + 0.09 * clamp(n.y, -0.3, 1.0);
	float ring = noise3(p * 13.0);
	float gold = smoothstep(0.665, 0.69, colony + 0.07 * (ring - 0.5));
	float mint = smoothstep(0.66, 0.69, layers(p * 1.9 + 47.0) + 0.1 * clamp(n.y, -0.3, 1.0) + 0.07 * (ring - 0.5));
	color = mix(color, vec3(0.42, 0.46, 0.38) * mix(0.75, 1.2, ring), mint * 0.6);
	color = mix(color, vec3(0.5, 0.36, 0.13) * mix(0.7, 1.25, ring), gold * 0.7);
	color *= (1.0 - 0.4 * pit) * (1.0 - 0.72 * crack);
	rough = mix(0.62, 0.95, max(max(gold, mint), max(soot, pit)));
	bend = (slope(p * 5.0) * 0.9 + slope(p * 1.7) * 0.7 + slope(p * 14.0) * 0.5 * max(gold, mint)) * close;
	return color;
}
