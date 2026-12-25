shader_type spatial;
render_mode specular_disabled;

#include "relief.gdshaderinc"
#include "hero.gdshaderinc"

varying vec3 at;
varying float top;
varying float high;
varying float who;

void vertex() {
	at = VERTEX * 2.6 + vec3(float(INSTANCE_ID) * 3.7);
	who = hash3(vec3(float(INSTANCE_ID), 3.0, 7.0));
	top = NORMAL.y;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float grain = layers(at);
	float pixel = length(fwidth(at));
	Cell flake = cells(at * 0.85, 1.0, 0.0);
	vec3 tilt = vec3(flake.id, fract(flake.id * 57.3), fract(flake.id * 113.9)) - 0.5;
	float notch = (1.0 - smoothstep(0.0, 0.09, flake.edge)) * fine(1.4, pixel);
	vec3 color = COLOR.rgb * mix(0.62, 1.32, grain) * mix(0.78, 1.26, flake.id) * mix(1.12, 0.86, smoothstep(0.6, 0.9, top));
	color = mix(color, color * vec3(0.66, 0.53, 0.4), smoothstep(0.62, 0.8, who + 0.5 * (grain - 0.5)));
	ALBEDO = color * (1.0 - 0.45 * notch) * (1.0 - 0.55 * rift(at * 1.3, 0.05) * fine(1.4, pixel));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * (tilt * 0.9 + slope(at * 2.2) * 0.8 * fine(2.2, pixel)));
	ROUGHNESS = 1.0;
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > smoothstep(2.5, 6.5, -VERTEX.z) * mix(1.0, clear_of_hero(VERTEX, VIEW_MATRIX), smoothstep(0.4, 1.0, high))) {
		discard;
	}
}
