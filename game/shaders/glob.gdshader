shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

uniform vec3 glow : source_color = vec3(0.4, 1.0, 0.1);

void vertex() {
	VERTEX += NORMAL * 0.45 * (noise3(VERTEX * 2.4 + vec3(0.0, TIME * 5.0, 0.0)) - 0.5);
}

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = glow * mix(0.08, 0.5, rim);
	ROUGHNESS = 0.1;
	EMISSION = glow * (0.14 + 1.5 * rim);
}
