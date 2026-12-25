shader_type spatial;
render_mode fog_disabled;

#include "hide.gdshaderinc"

void vertex() {
	along = 0.0;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	born = CUSTOM0.xyz;
	ridge = CUSTOM1.xyz;
	dent = CUSTOM2.xyz;
}
