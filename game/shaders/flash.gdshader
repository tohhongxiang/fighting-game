shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "hero.gdshaderinc"

uniform sampler2D picture : source_color, filter_linear_mipmap;
uniform vec4 tint = vec4(1.0);

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * length(MODEL_MATRIX[0].xyz), INV_VIEW_MATRIX[1] * length(MODEL_MATRIX[1].xyz), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec4 glow = texture(picture, UV);
	ALBEDO = glow.rgb * tint.rgb;
	ALPHA = glow.a * tint.a * around_hero(VERTEX, VIEW_MATRIX);
}
