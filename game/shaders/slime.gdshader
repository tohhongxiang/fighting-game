shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform float spread : hint_range(0.0, 1.0) = 1.0;
uniform float seed = 0.0;
varying vec2 local;

void vertex() {
	local = UV * 2.0 - 1.0;
}

void fragment() {
	float edge = length(local) * 1.1 + 0.28 * (noise3(vec3(local * 2.6, seed)) - 0.5);
	float inside = 1.0 - smoothstep(spread - 0.03, spread, edge);
	float rim = smoothstep(spread - 0.13, spread - 0.03, edge) * inside;
	float bubble = smoothstep(0.7, 0.78, noise3(vec3(local * 7.0, TIME * 0.5 + seed)));
	vec3 color = mix(vec3(0.05, 0.1, 0.05), vec3(0.14, 0.27, 0.1), noise3(vec3(local * 3.0, TIME * 0.2 + seed)));
	color = mix(color, vec3(0.62, 0.78, 0.45), max(rim * 0.8, bubble * 0.6));
	ALBEDO = pow(color, vec3(2.2));
	EMISSION = vec3(0.2, 1.0, 0.04) * (rim * 0.75 + bubble * 1.1 + 0.05) * (0.8 + 0.2 * sin(TIME * 3.0 + seed));
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
	ALPHA = inside * 0.93;
}
