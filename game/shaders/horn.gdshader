shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.1);
uniform vec3 horn : source_color = vec3(0.75, 0.7, 0.6);
uniform float lit = 0.0;
uniform float ridges = 1.0;
uniform float gold = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float tip = COLOR.r;
	float grain = layers(at * vec3(5.0, 5.0, 5.0));
	float ring = 0.5 + 0.5 * sin(tip * 70.0 + 5.0 * grain);
	vec3 color = mix(deep, horn, smoothstep(0.02, mix(0.75, 0.32, gold), tip + 0.3 * (grain - 0.5)));
	color *= mix(0.62, 1.15, grain) * (1.0 - 0.3 * ridges * ring * (1.0 - tip));
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), lit * 0.2);
	ROUGHNESS = mix(0.62, 0.28, tip);
	SPECULAR = 0.5;
	METALLIC = 0.7 * gold;
	ROUGHNESS = mix(ROUGHNESS, 0.27, gold);
	EMISSION = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * vec3(0.14, 0.16, 0.2) + lit * 0.05;
}
