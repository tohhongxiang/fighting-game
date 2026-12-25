shader_type spatial;
render_mode fog_disabled;

#include "petrify.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.1);
uniform vec3 horn : source_color = vec3(0.75, 0.7, 0.6);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform float heat = 0.0;
uniform float gleam = 1.0;
uniform float lit = 0.0;

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	float tip = COLOR.r;
	vec3 color = mix(deep * 1.5, horn, smoothstep(-0.12, 0.55, tip));
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), lit * 0.12);
	ROUGHNESS = mix(0.6, 0.35, tip);
	SPECULAR = 0.5;
	EMISSION = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * color * 0.4 + glow * heat * heat * tip * gleam * 0.7;
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, rocky(color * 0.4, tip), rock);
	ROUGHNESS = mix(ROUGHNESS, 1.0, rock);
	EMISSION *= 1.0 - rock;
}
