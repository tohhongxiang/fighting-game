shader_type spatial;
render_mode fog_disabled;

#include "petrify.gdshaderinc"

uniform vec3 glow : source_color = vec3(1.0, 0.8, 0.2);
uniform float heat = 0.0;
uniform float gleam = 1.0;
varying vec3 out_way;

void vertex() {
	out_way = NORMAL;
}

void fragment() {
	float slit = smoothstep(0.07, 0.15, COLOR.r);
	float rim = smoothstep(0.86, 0.45, COLOR.r);
	vec3 iris = mix(glow, vec3(1.0, 0.95, 0.8), 0.35 * (1.0 - smoothstep(0.15, 0.5, COLOR.r)) + 0.3 * heat);
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.08;
	EMISSION = iris * slit * (0.12 + 0.88 * rim) * (4.2 + 3.0 * heat) * gleam * (1.0 - smoothstep(0.5, 0.68, out_way.y + 0.1 * out_way.z)) * (1.0 - smoothstep(0.55, 0.75, -out_way.y));
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.4), rock);
	EMISSION *= 1.0 - rock;
}
