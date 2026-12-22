shader_type spatial;
render_mode fog_disabled, cull_disabled;

#include "noise.gdshaderinc"

uniform vec3 meat : source_color = vec3(0.22, 0.05, 0.09);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform float heat = 0.0;
uniform float gleam = 1.0;
uniform float burnt = 0.0;
uniform float lit = 0.0;
uniform float base = 0.7;
uniform float wet = 1.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float grain = layers(at * 4.5);
	vec3 ember = mix(glow, vec3(1.0, 0.5, 0.05), heat * 0.75);
	float deep_ = clamp(COLOR.r, 0.0, 1.0);
	ALBEDO = mix(mix(meat * mix(0.5, 1.35, grain), vec3(0.01), burnt * 0.95), vec3(1.0), lit * 0.08);
	ROUGHNESS = mix(0.7, 0.16, wet) + 0.3 * burnt;
	SPECULAR = mix(0.25, 0.7, wet);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * slope(at * 7.0) * 0.5);
	float flare = pow(deep_, 1.3) * (base * (0.8 + 0.2 * sin(TIME * 3.0)) + 5.0 * heat);
	EMISSION = ember * (flare + 0.05) * mix(0.7, 1.4, grain) * gleam * (1.0 - burnt);
}
