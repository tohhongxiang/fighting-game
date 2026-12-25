shader_type spatial;
render_mode depth_draw_never, cull_disabled, specular_disabled, diffuse_lambert_wrap, vertex_lighting;

#include "hero.gdshaderinc"

uniform float tear = 0.6;
uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
varying flat vec2 cell;
varying flat vec2 turn;

void vertex() {
	float luck = fract(float(INSTANCE_ID) * 0.618);
	cell = vec2(step(0.5, luck), step(0.5, fract(luck * 2.0))) * 0.5;
	turn = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	vec2 flat_ = mat2(vec2(turn.x, -turn.y), vec2(turn.y, turn.x)) * VERTEX.xy * length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz + INV_VIEW_MATRIX[0].xyz * flat_.x + INV_VIEW_MATRIX[1].xyz * flat_.y;
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	vec4 puff = texture(sheet, UV * 0.5 + cell);
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depths, SCREEN_UV, 0.0).r, 1.0);
	float gap = VERTEX.z - seen.z / seen.w;
	float worn = (1.0 - COLOR.a) * tear;
	float body = tear > 0.0 ? smoothstep(worn, worn + 0.5, puff.a) : puff.a * (1.0 - smoothstep(0.08, 0.48, distance(UV, vec2(0.5))));
	ALPHA = body * min(COLOR.a * 1.25, 1.0) * smoothstep(0.0, 1.1, gap) * smoothstep(1.5, 5.0, -VERTEX.z) * clear_of_hero(VERTEX, VIEW_MATRIX);
	if (ALPHA < 0.02) {
		discard;
	}
	vec2 bump = puff.rg * 2.0 - 1.0;
	bump = vec2(turn.x * bump.x + turn.y * bump.y, -turn.y * bump.x + turn.x * bump.y);
	NORMAL = normalize(vec3(bump * mix(0.3, 1.15, tear / 0.6), 0.55));
	ALBEDO = COLOR.rgb * mix(0.5, 1.1, puff.b);
	BACKLIGHT = COLOR.rgb * 0.3 * (1.0 - 0.6 * puff.b);
	ROUGHNESS = 1.0;
}
