shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 tint = vec3(1.0);
uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform float radius = 6.0;
uniform float thick = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float far = length(p);
	if (far > 1.0 || (0.89 - far) * mix(7.0, 16.0, age) > 6.0) {
		discard;
	}
	vec2 way = p / max(far, 0.001);
	float ragged = noise3(vec3(way * 5.0, age * 2.0)) * 0.6 + noise3(vec3(way * 17.0, age * 4.0)) * 0.4;
	float front = 0.94 - min(0.05, 0.35 / radius) * ragged - (thick - 1.0) * 0.012;
	float behind = front - far;
	float off = behind * radius / (mix(0.24, 0.1, age) * thick);
	float line = exp(-off * off);
	float trail = exp(-max(behind, 0.0) * mix(7.0, 16.0, age)) * step(0.0, behind) * smoothstep(0.25, 0.85, ragged);
	float left = pow(1.0 - age, 1.4);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depths, SCREEN_UV, 0.0).r, 1.0);
	ALBEDO = tint * (1.0 + 0.8 * line);
	ALPHA = clamp((line * 0.95 + trail * 0.5) * left, 0.0, 1.0) * smoothstep(0.0, 0.5, VERTEX.z - seen.z / seen.w + 0.15);
}
