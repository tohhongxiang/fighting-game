shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform float age : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.92, 0.07, 0.2);

void fragment() {
	float along = UV.x;
	float across = UV.y;
	float head = smoothstep(0.0, 0.32, age) * 1.25;
	float tail = smoothstep(0.25, 1.0, age) * 1.1;
	float shown = step(along, head) * smoothstep(tail - 0.18, tail + 0.12, along);
	float grain = fract(sin(dot(floor(vec2(along * 9.0, across * 14.0)), vec2(12.9, 78.2))) * 43758.5);
	float body = smoothstep(0.0, 0.5, across) * (1.0 - smoothstep(0.985, 1.0, across));
	float core = smoothstep(0.78, 0.94, across);
	ALBEDO = mix(tint * 1.4, vec3(1.6), core);
	ALPHA = shown * body * mix(0.55 + 0.45 * grain, 1.0, core);
}
