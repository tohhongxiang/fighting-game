shader_type spatial;
render_mode specular_schlick_ggx;

#include "relic.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.6, 0.62, 0.6);
uniform sampler2D print : source_color, hint_default_white;
uniform float printed = 0.0;
uniform float edged = 0.0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	way = NORMAL;
}

void fragment() {
	float px = length(fwidth(at));
	float rough;
	vec3 bend;
	vec3 old = texture(print, UV).rgb;
	float tone = mix(1.0, 0.45 + 0.8 * dot(old, vec3(0.3, 0.5, 0.2)), printed);
	ALBEDO = weathered(at, normalize(way), UV.x * edged, tint * tone, px, rough, bend);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * bend);
	ROUGHNESS = mix(rough, 0.3, printed * step(dot(old, vec3(0.33)), 0.3));
	SPECULAR = 0.45;
	BACKLIGHT = vec3(0.05, 0.045, 0.04);
}
