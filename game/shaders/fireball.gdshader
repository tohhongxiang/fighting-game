shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"
#include "hero.gdshaderinc"

uniform float age : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX * 1.6 + MODEL_MATRIX[3].xyz * 0.7;
	VERTEX += NORMAL * (noise3(at * 1.5 - vec3(0.0, age * 2.0, 0.0)) - 0.5) * 0.6;
}

void fragment() {
	float rim = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float grain = noise3(at * 1.6 - vec3(0.0, age * 3.0, 0.0)) * 0.55 + noise3(at * 3.7 - vec3(0.0, age * 5.0, 0.0)) * 0.3 + noise3(at * 8.0) * 0.15;
	float heat = 0.55 + rim * 0.5 + (grain - 0.5) * 1.9 - age * 1.7 - smoothstep(0.0, 0.14, age) * 0.35;
	vec3 color = mix(vec3(0.035, 0.028, 0.026), vec3(0.42, 0.045, 0.004), smoothstep(-0.35, 0.05, heat));
	color = mix(color, vec3(1.7, 0.5, 0.03), smoothstep(0.05, 0.5, heat));
	color = mix(color, vec3(1.9, 1.35, 0.42), smoothstep(0.55, 1.05, heat));
	float shown = smoothstep(0.05, 0.5, rim) * smoothstep(age * 1.3 - 0.45, age * 1.3 - 0.15, grain) * (1.0 - smoothstep(0.75, 1.0, age));
	shown *= around_hero(VERTEX, VIEW_MATRIX);
	ALBEDO = color * shown;
	ALPHA = shown * 0.95;
}
