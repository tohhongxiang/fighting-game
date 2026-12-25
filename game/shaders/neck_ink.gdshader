shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

#include "bend.gdshaderinc"
#ifdef VEIL
#include "veil.gdshaderinc"
#endif

uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.1);
uniform float width = 0.04;
uniform float bare = 1000.0;
varying float along;

void vertex() {
	along = VERTEX.y;
	VERTEX = bend(VERTEX, NORMAL);
	VERTEX += NORMAL * width;
}

void fragment() {
#ifdef VEIL
	if (veiled(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
#endif
	if (along > bare) {
		discard;
	}
	ALBEDO = ink;
}
