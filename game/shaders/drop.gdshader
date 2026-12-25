shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 scene = textureLod(screen, SCREEN_UV - NORMAL.xy * 0.05, 1.0).rgb;
	ALBEDO = COLOR.rgb * 0.45 * rim;
	EMISSION = scene * COLOR.rgb * mix(1.2, 0.8, rim);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
	ALPHA = COLOR.a * mix(0.6, 1.0, rim) * smoothstep(1.5, 4.5, -VERTEX.z);
}
