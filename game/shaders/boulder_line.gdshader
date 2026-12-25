shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "boulder.gdshaderinc"

global uniform float cue;
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.09);
uniform vec3 tint : source_color = vec3(0.5, 0.96, 1.0);
uniform float width = 0.03;
uniform float react = 0.0;

void vertex() {
	vec3 rest = hewn_at(VERTEX);
	NORMAL = across(rest);
	VERTEX = (rest - middle()) / METRES + NORMAL * width;
}

void fragment() {
	float luck = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	ALBEDO = luck < cue * react ? tint : ink;
}
