shader_type spatial;
render_mode cull_disabled;

#include "relief.gdshaderinc"

uniform vec3 dye : source_color = vec3(0.12, 0.1, 0.18);
uniform float hem = -9.0;
varying vec3 rest;

void vertex() {
	rest = VERTEX;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(rest);
	vec3 ry = dFdy(rest);
	float pixel = max(length(rx), length(ry));
	float fray = noise3(rest * vec3(9.0, 1.2, 9.0)) + 0.3 * noise3(rest * vec3(30.0, 6.0, 30.0));
	if (rest.y - hem < 0.75 * fray - 0.3) {
		discard;
	}
	vec4 fold = rough(rest * vec3(9.0, 1.6, 9.0));
	fold.yzw *= vec3(9.0, 1.6, 9.0);
	float worn = layers(rest * 6.0 + 4.0);
	float knit = sin(rest.x * 340.0 + rest.z * 340.0) * sin(rest.y * 340.0) * fine(50.0, pixel);
	NORMAL *= FRONT_FACING ? 1.0 : -1.0;
	NORMAL = bump(NORMAL, px, py, vec2(dot(fold.yzw, rx), dot(fold.yzw, ry)) * 0.2);
	ALBEDO = dye * (0.35 + 0.9 * fold.x) * (0.6 + 0.8 * worn) * (1.0 + 0.2 * knit) * (FRONT_FACING ? 1.0 : 0.35);
	ROUGHNESS = 0.95;
	SPECULAR = 0.15;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = vec3(0.17, 0.1, 0.4) * rim * (0.4 + 0.6 * fold.x);
}
