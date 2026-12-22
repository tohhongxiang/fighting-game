shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

uniform float fury : hint_range(0.0, 1.0) = 0.0;
uniform float weak : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float grain = layers(at * 1.5);
	float grime = smoothstep(0.46, 0.76, layers(at * 0.5 + 11.0));
	float wear = smoothstep(0.66, 0.8, noise3(at * 3.6 + 2.0));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * slope(at * 1.9) * 1.1);
	vec3 metal = COLOR.rgb * mix(0.72, 1.2, grain);
	metal = mix(metal, metal * vec3(0.4, 0.26, 0.24), grime * 0.7);
	metal = mix(metal, COLOR.rgb * vec3(1.6, 1.45, 1.2), wear * 0.5);
	metal = mix(metal, vec3(dot(metal, vec3(0.3, 0.59, 0.11))) * vec3(0.62, 0.74, 0.95), weak * 0.82);
	vec3 bounce = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float sheen = smoothstep(0.15, 0.95, bounce.y) + 0.5 * smoothstep(0.9, 0.98, bounce.y);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = metal;
	METALLIC = 0.45;
	ROUGHNESS = mix(0.28, 0.6, grime);
	EMISSION = metal * sheen * 0.55 * (1.0 - 0.6 * grime);
	EMISSION += rim * mix(vec3(0.12, 0.08, 0.04), vec3(1.5, 0.42, 0.06), fury) + fury * vec3(0.34, 0.07, 0.01) * (1.0 - grime);
}
