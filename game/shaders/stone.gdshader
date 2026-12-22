shader_type spatial;
render_mode specular_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform float pits = 0.45;
uniform vec3 tint : source_color = vec3(0.6, 0.63, 0.7);
varying vec3 at;

void vertex() {
	at = VERTEX * 4.0;
}

void fragment() {
	float grain = layers(at * 1.6);
	float pit = smoothstep(0.62, 0.7, noise3(at * 4.5));
	ALBEDO = tint * mix(0.6, 1.3, grain) * (1.0 - pits * pit);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * slope(at * 2.5) * 1.6);
	ROUGHNESS = 1.0;
}
