shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform vec3 glow : source_color = vec3(0.4, 1.0, 0.1);
varying vec3 rest;

float wobble(vec3 p) {
	return noise3(p * 2.4 + vec3(0.0, TIME * 5.0, 0.0)) - 0.5;
}

void vertex() {
	rest = VERTEX;
	VERTEX += NORMAL * 0.45 * wobble(VERTEX);
}

void fragment() {
	vec3 flat_ = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	flat_ *= sign(dot(flat_, VIEW));
	vec3 grain = slope(rest * 4.0 + vec3(0.0, TIME * 3.0, 0.0));
	NORMAL = normalize(mix(NORMAL, flat_, 0.35) + (VIEW_MATRIX * vec4(grain, 0.0)).xyz * 1.2);
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 2.2);
	float core = noise3(rest * 2.2 - vec3(0.0, TIME * 2.2, 0.0));
	float bubble = smoothstep(0.7, 0.76, noise3(rest * 5.5 + vec3(3.0, -TIME * 2.6, 0.0)));
	vec3 scene = textureLod(screen, SCREEN_UV - NORMAL.xy * 0.045, 1.2).rgb;
	ALBEDO = glow * 0.12;
	ROUGHNESS = 0.06;
	SPECULAR = 0.7;
	EMISSION = scene * mix(vec3(1.0), glow, 0.75) * 0.7 * face + glow * (0.12 + 0.5 * core * core + 1.5 * rim + 0.8 * bubble);
}
