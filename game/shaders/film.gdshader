shader_type canvas_item;
render_mode blend_premul_alpha;

void fragment() {
	vec2 off = (SCREEN_UV - 0.5) * vec2(1.0, 0.86);
	float dim = 0.42 * smoothstep(0.08, 0.5, dot(off, off));
	vec2 p = FRAGCOORD.xy + 17.0 * floor(mod(TIME * 24.0, 64.0));
	float grain = (fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))) - 0.5) * 0.018;
	COLOR = vec4(vec3(max(grain, 0.0)), dim + max(-grain, 0.0) * 2.0);
}
