shader_type spatial;

#include "noise.gdshaderinc"

uniform float fury = 0.0;
uniform vec2 low;
uniform vec2 high;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 tile = at.xz / 3.2;
	vec2 cell = floor(tile);
	vec2 part = fract(tile);
	float odd = mod(cell.x + cell.y, 2.0);
	float own = hash3(vec3(cell, 4.0));
	vec3 pale = mix(vec3(0.56, 0.55, 0.53), vec3(0.64, 0.63, 0.6), own);
	vec3 deep = mix(vec3(0.3, 0.31, 0.34), vec3(0.36, 0.37, 0.4), own);
	vec3 color = mix(pale, deep, odd);
	float vein = abs(noise3(at * 0.55 + vec3(own * 9.0) + 1.6 * noise3(at * 1.1)) - 0.5);
	color *= 1.0 + (odd > 0.5 ? 0.35 : -0.16) * (1.0 - smoothstep(0.0, 0.03, vein));
	vec2 rim = min(part, 1.0 - part);
	float seam = 1.0 - smoothstep(0.008, 0.022, min(rim.x, rim.y));
	float chip = smoothstep(0.7, 0.8, noise3(at * 2.4)) * (1.0 - smoothstep(0.03, 0.14, min(rim.x, rim.y)));
	color *= 1.0 - 0.45 * max(seam, chip * 0.7);
	vec2 inside = min(at.xz - low, high - at.xz);
	float edge = min(inside.x, inside.y);
	float band = step(0.0, edge) * (1.0 - step(1.7, edge));
	float line = step(abs(edge - 0.2), 0.12) + step(abs(edge - 1.5), 0.12);
	color = mix(color, vec3(0.24, 0.245, 0.28), band);
	color = mix(color, vec3(0.56, 0.5, 0.4), min(line, 1.0) * step(0.0, edge) * 0.8);
	float dust = layers(vec3(at.x, 0.0, at.z) * 0.3);
	color *= mix(1.08, 0.8, dust);
	ALBEDO = pow(color, vec3(1.9));
	ROUGHNESS = mix(0.32, 0.75, dust);
	SPECULAR = 0.4;
}
