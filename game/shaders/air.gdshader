shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

const vec2 RING[6] = vec2[](vec2(1.0, 0.0), vec2(0.31, 0.95), vec2(-0.81, 0.59), vec2(-0.81, -0.59), vec2(0.31, -0.95), vec2(0.0, 0.0));

uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 mist : source_color = vec3(1.0);
uniform float thick = 0.0;
uniform float thin = 0.0;
uniform vec3 low = vec3(-70.0, -6.0, -92.0);
uniform vec3 high = vec3(70.0, 42.0, -16.0);
uniform float shade = 1.0;
uniform float reach = 1.4;

void vertex() {
	POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0);
}

vec3 seen(vec2 uv, mat4 unproject) {
	vec4 at = unproject * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	return at.xyz / at.w;
}

void fragment() {
	vec3 at = seen(SCREEN_UV, INV_PROJECTION_MATRIX);
	vec3 up = normalize(cross(dFdy(at), dFdx(at)));
	up *= sign(dot(up, -at));
	float turn = 6.2832 * fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	mat2 spin = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn)));
	vec2 wide = min(reach / -at.z, 0.12) * vec2(PROJECTION_MATRIX[0].x, PROJECTION_MATRIX[1].y) * 0.5;
	float hidden = 0.0;
	for (int i = 0; i < 5; i++) {
		vec3 gap = seen(SCREEN_UV + spin * RING[i] * wide * (0.3 + 0.17 * float(i)), INV_PROJECTION_MATRIX) - at;
		float far = length(gap);
		hidden += max(dot(gap, up) / (far + 0.001) - 0.12, 0.0) * (1.0 - smoothstep(reach * 0.6, reach * 1.6, far));
	}
	float dark = clamp(hidden * 0.2 * shade, 0.0, 0.75);
	vec3 way = mat3(INV_VIEW_MATRIX) * at;
	float far = length(way);
	way /= far;
	vec3 one = (low - CAMERA_POSITION_WORLD) / way;
	vec3 two = (high - CAMERA_POSITION_WORLD) / way;
	vec3 near_ = min(one, two);
	vec3 far_ = max(one, two);
	float enter = max(max(near_.x, near_.y), max(near_.z, 0.0));
	float leave = min(min(far_.x, far_.y), min(far_.z, min(far, 125.0)));
	float span = max(leave - enter, 0.0);
	float veil = 1.0 - exp(-thick * span - thin * min(far, 125.0));
	ALBEDO = mist * veil;
	ALPHA = 1.0 - (1.0 - veil) * (1.0 - dark);
}
