shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;

#include "noise.gdshaderinc"

varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float bare = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float slant = fract((at.x + at.z) * 0.42 + at.y * 0.36);
	float streak = smoothstep(0.0, 0.03, slant) * (1.0 - smoothstep(0.14, 0.17, slant)) + 0.5 * smoothstep(0.21, 0.22, slant) * (1.0 - smoothstep(0.24, 0.25, slant));
	float dust = layers(at * 1.6) * 0.06;
	vec2 rim = min(UV, UV2 - UV);
	float edge = 1.0 - smoothstep(0.0, 0.05, min(rim.x, rim.y));
	ALBEDO = vec3(0.45, 0.55, 0.53);
	ALPHA = clamp(0.05 + 0.5 * bare + 0.05 * streak + dust + 0.3 * edge, 0.0, 1.0);
	ROUGHNESS = 0.05 + dust * 2.0;
	SPECULAR = 0.7;
}
