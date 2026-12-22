shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

void vertex() {
	VERTEX += NORMAL * 0.45 * (noise3(VERTEX * 2.4 + vec3(0.0, TIME * 5.0, 0.0)) - 0.5);
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(vec3(0.01, 0.05, 0.01), vec3(0.1, 0.4, 0.04), rim);
	ROUGHNESS = 0.1;
	EMISSION = vec3(0.22, 1.0, 0.05) * (0.12 + 2.2 * rim);
}
