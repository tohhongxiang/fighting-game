shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

global uniform float cue;
uniform vec3 tint : source_color = vec3(0.0, 0.64, 0.74);
uniform float width = 0.0;

void vertex() {
	VERTEX += NORMAL * width;
}

void fragment() {
	float luck = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	if (FRONT_FACING == width > 0.0 || luck >= cue) {
		discard;
	}
	ALBEDO = tint;
}
