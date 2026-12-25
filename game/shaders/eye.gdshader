shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"
#include "petrify.gdshaderinc"

global uniform float boss_dire;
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
	float fibre = noise3(vec3(out_way.xy * 13.0, COLOR.r * 2.0)) * 0.6 + noise3(vec3(out_way.xy * 31.0, COLOR.r * 3.0)) * 0.4;
	float ring = smoothstep(0.06, 0.0, abs(COLOR.r - 0.36 - 0.1 * (fibre - 0.5)));
	vec3 iris = mix(glow, vec3(1.0, 0.95, 0.8), 0.35 * (1.0 - smoothstep(0.15, 0.5, COLOR.r)) + 0.3 * heat);
	iris *= 0.55 + 0.9 * fibre + 0.5 * ring;
	iris = mix(iris, iris * glow, smoothstep(0.4, 0.8, COLOR.r) * 0.8);
	ALBEDO = vec3(0.02);
	ROUGHNESS = 0.05;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
	float blaze = heat + boss_dire * (0.9 + 0.25 * sin(TIME * 11.0));
	EMISSION = iris * slit * (0.12 + 0.88 * rim) * (3.4 + 2.6 * blaze) * gleam * (1.0 - smoothstep(0.5, 0.68, out_way.y + 0.1 * out_way.z)) * (1.0 - smoothstep(0.55, 0.75, -out_way.y));
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.32) * (0.7 + 0.5 * fibre), rock);
	ROUGHNESS = mix(ROUGHNESS, 0.95, rock);
	CLEARCOAT *= 1.0 - rock;
	EMISSION *= 1.0 - rock;
}
