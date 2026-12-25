shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "wind.gdshaderinc"

const float APART = 1.1;
const float CLOSE = 6.0;
const float NEAR = 3.4;

global uniform float cue;
global uniform vec3 hero_at;
uniform vec3 tint : source_color = vec3(0.0, 0.64, 0.74);
uniform float width = 0.07;
uniform float power = 0.3;
uniform float sway = 0.0;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest;

void vertex() {
	VERTEX += NORMAL * width + inverse(mat3(MODEL_MATRIX)) * lean((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, TIME) * sway;
}

void fragment() {
	if (FRONT_FACING == width > 0.0) {
		discard;
	}
	vec4 spot = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depth_map, SCREEN_UV).r, 1.0);
	if (VERTEX.z - spot.z / spot.w < APART) {
		discard;
	}
	ALBEDO = tint;
	ALPHA = cue * min(power * mix(NEAR, 1.0, smoothstep(CLOSE, CLOSE + 2.0, distance(NODE_POSITION_WORLD.xz, hero_at.xz))), 1.0);
}
