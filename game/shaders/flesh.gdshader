shader_type spatial;
render_mode fog_disabled, cull_disabled;

#include "petrify.gdshaderinc"

uniform vec3 meat : source_color = vec3(0.3, 0.06, 0.1);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform float heat = 0.0;
uniform float gleam = 1.0;
uniform float burnt = 0.0;
uniform float lit = 0.0;
uniform float base = 0.7;
uniform float web = 0.0;

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	float tone = clamp(COLOR.r, 0.0, 1.0);
	vec3 color = mix(meat * mix(0.6, 1.2, tone), glow * 0.55, web * smoothstep(0.1, 0.9, tone));
	ALBEDO = mix(mix(color, vec3(0.01), burnt * 0.95), vec3(1.0), lit * 0.1);
	ROUGHNESS = mix(0.3, 0.7, web) + 0.3 * burnt;
	float flare = mix(pow(tone, 1.3), tone * 0.5, web) * (base * (0.8 + 0.2 * sin(TIME * 3.0)) + mix(5.0, 1.5, web) * heat);
	EMISSION = glow * (flare + 0.05) * gleam * (1.0 - burnt);
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, vec3(0.3), rock);
	EMISSION *= 1.0 - rock;
}
