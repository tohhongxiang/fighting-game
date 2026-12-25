shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled;

#include "noise.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.55, 0.86, 0.8);
uniform float frost = 0.0;
uniform float glint = 0.0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	way = NORMAL;
}

void fragment() {
	float rim = 1.0 - step(0.6, abs(way.z));
	float cosine = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float film = layers(at * vec3(0.9, 0.4, 0.9));
	float glance = 0.1 + 0.9 * pow(1.0 - cosine, 5.0);
	ALBEDO = tint * mix(0.05, 0.3, frost) * (0.5 + film);
	EMISSION = tint * tint * rim * (0.12 + 0.5 * film);
	ROUGHNESS = mix(0.04, 0.4, frost) + 0.12 * film;
	SPECULAR = max(1.0 - 1.6 * frost, 0.0);
	BACKLIGHT = tint * frost * 0.1;
	ALPHA = clamp(max(0.08 + 0.1 * frost * film + 0.5 * glance, rim * 0.6), 0.0, 1.0);
}

void light() {
	float hit = clamp(abs(dot(NORMAL, normalize(LIGHT + VIEW))), 0.0, 1.0);
	DIFFUSE_LIGHT += (0.3 + 0.7 * abs(dot(NORMAL, LIGHT))) * ATTENUATION * LIGHT_COLOR / PI;
	SPECULAR_LIGHT += (max(1.2 - 1.9 * frost, 0.0) * pow(hit, 700.0) + glint * pow(hit, 26.0)) * ATTENUATION * LIGHT_COLOR;
}
