shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"

uniform vec3 stone : source_color = vec3(0.68, 0.67, 0.65);
uniform vec3 dark : source_color = vec3(0.3, 0.31, 0.36);
uniform vec3 metal : source_color = vec3(0.6, 0.5, 0.34);
uniform vec3 clay : source_color = vec3(0.5, 0.38, 0.33);
uniform float hot = 0.0;
varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	int kind = int(round(COLOR.g * 3.0));
	vec3 base = kind == 0 ? stone : kind == 1 ? dark : kind == 2 ? metal : clay;
	float vein = abs(noise3(at * vec3(0.7, 0.45, 0.7) + 2.0 * noise3(at * 0.9)) - 0.5);
	float streak = kind < 2 ? 1.0 - 0.22 * (1.0 - smoothstep(0.0, 0.035, vein)) : 1.0;
	float dirt = layers(world * 0.5);
	vec3 color = base * COLOR.r * 1.15 * streak * mix(1.06, 0.8, dirt);
	color *= mix(0.72, 1.0, smoothstep(0.0, 2.6, world.y));
	ALBEDO = color;
	ROUGHNESS = kind == 2 ? 0.4 : 0.62;
	METALLIC = kind == 2 ? 0.4 : 0.0;
	SPECULAR = 0.35;
	EMISSION = color * hot;
}
