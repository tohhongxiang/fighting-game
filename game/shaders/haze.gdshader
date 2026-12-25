shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float power = 1.0;
uniform bool ring = false;
varying flat vec3 seed;

void vertex() {
	seed = MODEL_MATRIX[3].xyz;
	if (!ring) {
		vec3 up = vec3(0.0, 1.0, 0.0);
		vec3 right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz));
		vec3 at = MODEL_MATRIX[3].xyz + (right * VERTEX.x + mix(up, INV_VIEW_MATRIX[1].xyz, 0.5) * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
		VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	vec2 push;
	float mask;
	if (ring) {
		mask = smoothstep(0.62, 0.86, far) * (1.0 - smoothstep(0.86, 0.99, far));
		vec3 way = VIEW_MATRIX[0].xyz * p.x + VIEW_MATRIX[2].xyz * p.y;
		push = way.xy * vec2(1.0, -1.0) * 0.045;
	} else {
		mask = (1.0 - smoothstep(0.35, 1.0, far)) * smoothstep(-1.0, -0.5, -p.y);
		vec3 at = vec3(p.x * 3.2, p.y * 2.4 + TIME * 2.4, TIME * 0.7) + seed;
		push = vec2(noise3(at) + 0.5 * noise3(at * 2.3) - 0.75, noise3(at + 9.0) + 0.5 * noise3(at * 2.3 + 9.0) - 0.75) * 0.02;
	}
	push *= mask * power * clamp(24.0 / max(-VERTEX.z, 6.0), 0.5, 1.6);
	vec2 bent = SCREEN_UV + push;
	if (textureLod(depths, bent, 0.0).r > FRAGCOORD.z) {
		bent = SCREEN_UV;
	}
	ALBEDO = textureLod(screen, bent, 0.0).rgb;
	ALPHA = clamp(mask * 3.0, 0.0, 1.0);
}
