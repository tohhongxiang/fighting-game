shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "bend.gdshaderinc"

uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.1);
uniform float width = 0.04;

void vertex() {
	VERTEX = bend(VERTEX, NORMAL);
	VERTEX += NORMAL * width;
}

void fragment() {
	ALBEDO = ink;
}
