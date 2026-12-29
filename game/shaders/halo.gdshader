shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(1.0, 0.12, 0.08);
uniform float power = 0.4;

void fragment() {
	float face = clamp(normalize(NORMAL).z, 0.0, 1.0);
	float end = smoothstep(0.0, 0.06, UV.y * 2.0) * smoothstep(1.0, 0.94, UV.y * 2.0);
	ALBEDO = tint * power * face * face * face * end;
}
