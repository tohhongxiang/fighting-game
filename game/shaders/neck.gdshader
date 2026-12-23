shader_type spatial;
render_mode fog_disabled;

#include "hide.gdshaderinc"
#include "bend.gdshaderinc"

void vertex() {
	along = VERTEX.y;
	VERTEX = bend(VERTEX, NORMAL);
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
