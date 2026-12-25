shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
stencil_mode read, compare_not_equal, 7;

uniform vec3 tint = vec3(0.68, 0.006, 0.028);
uniform vec2 shift = vec2(0.0);
global uniform float cue;

void vertex() {
	POSITION = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0) + vec4(shift, 0.0, 0.0));
}

void fragment() {
	ALBEDO = tint;
	ALPHA = 0.9 * cue * smoothstep(12.0, 20.0, -VERTEX.z);
}
