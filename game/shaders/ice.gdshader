shader_type spatial;
render_mode depth_draw_always;

#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	vec3 flat_ = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL = flat_ * sign(dot(flat_, VIEW));
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rim = pow(1.0 - face, 2.0);
	float high = rest.y / 2.2 + 0.5;
	float flaw = smoothstep(0.55, 0.75, noise3(rest * vec3(5.0, 1.6, 5.0)));
	vec3 scene = textureLod(screen, SCREEN_UV - NORMAL.xy * 0.03, 1.5).rgb;
	ALBEDO = mix(vec3(0.03, 0.16, 0.36), vec3(0.4, 0.68, 0.85), flaw * 0.4 + 0.5 * rim);
	EMISSION = scene * vec3(0.25, 0.6, 0.95) * (0.75 - 0.4 * flaw) + vec3(0.03, 0.2, 0.42) * (0.25 + 0.5 * high + rim);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	ALPHA = 1.0;
}
