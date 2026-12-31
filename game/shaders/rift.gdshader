shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "floor.gdshaderinc"
#include "noise.gdshaderinc"

global uniform vec3 hero_at;
uniform float radius = 3.0;
uniform float calm = 0.0;
uniform float past = 0.0;
uniform vec3 hue : source_color = vec3(1.0, 0.45, 0.03);

void fragment() {
	vec4 spot = floor_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, CAMERA_POSITION_WORLD);
	vec2 at = spot.xz;
	float off = length(at) - radius;
	if (off > 1.1 || spot.w <= 0.0) {
		discard;
	}
	float jag = (noise3(vec3(at * 1.3, 3.0)) - 0.5) * 0.5 + (noise3(vec3(at * 4.1, 5.0)) - 0.5) * 0.25;
	float line = 1.0 - smoothstep(0.16, 0.34, abs(off + jag * 0.5));
	float behind = -(off + 0.2);
	float tail = step(0.0, behind) * exp(-behind * 0.85);
	float ridge = abs(noise3(vec3(at * 1.15, 9.0)) - 0.5) + 0.4 * abs(noise3(vec3(at * 3.0, 2.0)) - 0.5);
	float vein = (1.0 - smoothstep(0.02, 0.1, ridge)) * tail;
	float ahead = smoothstep(0.0, 0.25, off) * (1.0 - smoothstep(0.25, 1.1, off)) * 0.6;
	float near = 1.0 - smoothstep(5.0, 11.0, length((MODEL_MATRIX * vec4(at.x, 0.0, at.y, 1.0)).xz - hero_at.xz));
	float edge = mix(1.0, mix(0.12, 1.0, near * (1.0 - past)), calm);
	vec3 white = mix(hue, vec3(1.0, 0.9, 0.7), 0.75);
	ALBEDO = (white * line * 3.6 * edge + mix(hue, white, 0.4) * vein * 2.6 + hue * hue * tail * 0.5) * spot.w;
	ALPHA = clamp(max(line * mix(0.4, 1.0, edge), max(ahead, tail * 0.55)), 0.0, 1.0) * spot.w;
}
