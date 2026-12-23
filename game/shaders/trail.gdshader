shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.92, 0.07, 0.2);
uniform float power = 0.0;

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float lip = smoothstep(0.86, 0.95, across) * (1.0 - smoothstep(0.2, 0.75, age));
	float fresh = 1.0 - smoothstep(0.0, 0.3, age);
	float streak = 0.75 + 0.25 * step(0.5, fract(across * 5.0 + 0.3));
	ALBEDO = mix(tint * (1.5 + power) * streak, vec3(2.4, 2.1, 2.2), clamp(lip + fresh * across * 0.9, 0.0, 1.0));
	ALPHA = (1.0 - smoothstep(0.35, 1.0, age)) * smoothstep(0.0, 0.35, across) * mix(0.8, 1.0, lip);
}
