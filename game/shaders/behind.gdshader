shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint = vec3(0.68, 0.006, 0.028);
uniform float grow = 0.0;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;

float away(vec2 uv, float depth, mat4 inverse) {
	vec4 spot = inverse * vec4(uv * 2.0 - 1.0, depth, 1.0);
	return -spot.z / spot.w;
}

void vertex() {
	VERTEX += NORMAL * grow;
}

void fragment() {
	float wall = away(SCREEN_UV, texture(depth_map, SCREEN_UV).r, INV_PROJECTION_MATRIX);
	if (-VERTEX.z - wall < 2.0) {
		discard;
	}
	ALBEDO = tint;
	ALPHA = 0.85;
}
