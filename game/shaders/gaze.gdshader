shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform float power = 1.0;
uniform float long_ = 20.0;
uniform float core = 0.0;
uniform vec3 hue : source_color = vec3(1.0, 0.72, 0.2);

void fragment() {
	float along = (1.0 - UV.y * 2.0) * long_;
	float angle = UV.x * TAU;
	float facing = abs(dot(normalize(NORMAL), VIEW));
	vec2 round_ = vec2(cos(angle + along * 0.22), sin(angle + along * 0.22));
	float streak = noise3(vec3(round_ * 2.8, along * 0.2 + TIME * 11.0));
	float fine = noise3(vec3(round_ * 7.0, along * 0.55 + TIME * 23.0));
	float pulse = 0.82 + 0.18 * sin(along * 1.1 + TIME * 34.0);
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depths, SCREEN_UV, 0.0).r, 1.0);
	float touch = clamp((VERTEX.z - behind.z / behind.w) / 0.9, 0.0, 1.0);
	float soft = pow(facing, mix(1.6, 0.8, core)) * touch;
	float thread = smoothstep(0.5, 0.86, streak * 0.65 + fine * 0.45);
	vec3 color = mix(hue, mix(hue, vec3(0.8, 1.0, 0.62), 0.55), streak);
	color = mix(color * (0.5 + 1.9 * thread), mix(color, vec3(1.0, 0.98, 0.86), 0.75) * 2.6, core);
	float near = 1.0 - 0.6 * smoothstep(0.45, 0.0, UV.y);
	ALBEDO = color * pulse;
	ALPHA = clamp(near * power * soft * mix(0.2 + 0.55 * thread, 0.8, core) + 0.12 * power * (1.0 - touch) * step(0.001, touch), 0.0, 1.0);
}
