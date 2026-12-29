shader_type canvas_item;
render_mode unshaded, blend_disabled;

#include "sky.gdshaderinc"

uniform float wide = 1024.0;

void fragment() {
	vec2 at = FRAGCOORD.xy / wide * 2.0 - 1.0;
	float far = dot(at, at);
	float luck = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	COLOR = far < 1.0 ? clouds(vec3(2.0 * at.x, 1.0 - far, 2.0 * at.y) / (1.0 + far), 48, true, luck) : vec4(0.0);
}
