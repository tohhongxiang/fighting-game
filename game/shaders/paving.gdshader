shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 cell = at.xz / vec2(3.4, 2.2);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 id = floor(cell);
	vec2 part = fract(cell);
	float own = hash3(vec3(id, 2.0));
	vec2 edge = min(part, 1.0 - part) * vec2(3.4, 2.2);
	float joint = 1.0 - smoothstep(0.03, 0.08, min(edge.x, edge.y) + 0.05 * (noise3(at * 1.7) - 0.5));
	float grime = layers(vec3(at.x, 0.0, at.z) * 0.16);
	float grain = layers(at * 2.4);
	float crack = smoothstep(0.035, 0.0, abs(noise3(vec3(at.xz * 0.42, 4.0)) - 0.5)) * smoothstep(0.52, 0.66, noise3(vec3(at.xz * 0.12, 8.0)));
	vec3 slab = mix(vec3(0.47, 0.5, 0.54), vec3(0.6, 0.62, 0.64), own * 0.6 + grain * 0.4);
	slab *= mix(0.72, 1.1, grime);
	float band = step(abs(abs(at.x) - 21.0), 0.6);
	slab = mix(slab, vec3(0.27, 0.3, 0.35), band * 0.7);
	ALBEDO = slab * (1.0 - 0.55 * max(joint, crack));
	float damp = smoothstep(0.55, 0.68, noise3(vec3(at.xz * 0.09, 1.0)));
	ALBEDO *= 1.0 - 0.3 * damp;
	ROUGHNESS = mix(0.85, 0.28, damp * (1.0 - joint));
	SPECULAR = 0.4;
}
