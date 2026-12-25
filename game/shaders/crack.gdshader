shader_type spatial;
render_mode fog_disabled, shadows_disabled;

#include "noise.gdshaderinc"
#include "crack.gdshaderinc"

varying vec3 own;
varying vec3 face;

void vertex() {
	own = VERTEX * vec3(1.0, 1.0, 1.04);
	VERTEX = own;
	face = NORMAL;
}

void fragment() {
	float px = max(length(fwidth(own.xy)) * 0.7, 0.0005);
	if (abs(face.z) < 0.5 || wear <= 0.0 || px > 0.012) {
		discard;
	}
	vec3 web = broken(own.xy, px);
	ALBEDO = vec3(0.7, 0.86, 0.84);
	EMISSION = vec3(0.12, 0.2, 0.19);
	NORMAL = normalize(NORMAL + TANGENT * web.x * 1.6 + BINORMAL * web.y * 1.6);
	ROUGHNESS = 0.12;
	SPECULAR = 1.0;
	ALPHA = web.z;
	ALPHA_SCISSOR_THRESHOLD = 0.55;
}
