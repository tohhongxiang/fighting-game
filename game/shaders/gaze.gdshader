shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform float power = 1.0;
uniform float long_ = 20.0;

void fragment() {
	float along = (1.0 - UV.y * 2.0) * long_;
	float angle = UV.x * 6.2832;
	float streak = noise3(vec3(cos(angle) * 2.6, sin(angle) * 2.6, along * 0.16 + TIME * 9.0));
	float pulse = 0.75 + 0.25 * sin(along * 0.9 + TIME * 34.0);
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), VIEW)), 1.4);
	vec3 gold = mix(vec3(1.0, 0.72, 0.16), vec3(0.86, 1.0, 0.72), streak);
	ALBEDO = gold * (0.45 + 0.9 * smoothstep(0.35, 0.8, streak)) * pulse;
	ALPHA = clamp((1.0 - 0.6 * smoothstep(0.45, 0.0, UV.y)) * power * (0.1 + 0.16 * (1.0 - rim) + 0.3 * smoothstep(0.45, 0.8, streak)), 0.0, 1.0);
}
