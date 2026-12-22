shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.87, 0.69);
uniform float strength = 0.2;

void fragment() {
	float across = abs(UV.x - 0.5) * 2.0;
	float drift = 0.75 + 0.25 * sin(UV.x * 17.0 + TIME * 0.35) * sin(UV.x * 7.0 - TIME * 0.2);
	ALBEDO = tint;
	ALPHA = strength * drift * (1.0 - smoothstep(0.25, 1.0, across)) * smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y));
}
