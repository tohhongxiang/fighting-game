shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float age = 0.0;
uniform float seed = 0.0;
uniform float girth = 1.0;

vec3 around(float turn, float grain, float high) {
	return vec3(cos(turn) * grain * girth, high, sin(turn) * grain * girth) + seed;
}

float torrent(float turn, float high) {
	float fall = high * 1.6 - age * 4.2;
	return noise3(around(turn, 3.4, fall)) * 0.4 + noise3(around(turn, 11.0, fall * 1.4)) * 0.38 + noise3(around(turn, 27.0, fall * 4.0)) * 0.22;
}

void vertex() {
	float turn = UV.x * TAU;
	float high = 1.0 - UV.y;
	VERTEX.xz *= 1.0 + 0.3 * (noise3(around(turn, 3.4, high * 1.6 - age * 4.2)) - 0.5) * (0.4 + high) + 0.5 * high * high * age;
}

void fragment() {
	float turn = UV.x * TAU;
	float high = 1.0 - UV.y;
	float body = torrent(turn, high);
	float crown = 0.35 + 0.35 * noise3(around(turn, 3.2, 0.0)) + 0.5 * noise3(around(turn, 9.0, 4.0));
	float ragged = smoothstep(crown, crown - 0.16, high + 0.5 * (body - 0.5));
	float torn = smoothstep(0.4 * age + 0.2 * high * high, 0.16 + 0.42 * age + 0.2 * high * high, body - 0.08);
	float edge = 0.05;
	vec2 push = vec2(torrent(turn + edge, high) - body, torrent(turn, high + edge) - body) / edge;
	float face = abs(dot(normalize(cross(dFdx(VERTEX), dFdy(VERTEX))), VIEW));
	NORMAL = normalize(NORMAL + vec3(push * 0.25, 0.0));
	float foam = smoothstep(0.33, 0.54, body + 0.35 * high * high + 0.12 * age);
	vec3 scene = textureLod(screen, SCREEN_UV + push * vec2(0.012, -0.01), 1.5).rgb;
	ALBEDO = vec3(0.72, 0.79, 0.8) * foam;
	EMISSION = mix(scene * vec3(0.3, 0.62, 0.62) + vec3(0.01, 0.09, 0.09), vec3(0.1, 0.13, 0.13), foam);
	ROUGHNESS = mix(0.08, 0.9, foam);
	SPECULAR = 0.35;
	ALPHA = smoothstep(0.0, 0.08, high) * ragged * torn * smoothstep(0.05, 0.4, face) * (1.0 - smoothstep(0.7, 1.0, age));
}
