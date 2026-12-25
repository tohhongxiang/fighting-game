shader_type spatial;
render_mode specular_disabled;

#include "noise.gdshaderinc"
#include "hero.gdshaderinc"

varying vec3 at;
varying float top;
varying float high;

void vertex() {
	at = VERTEX * 2.6 + vec3(float(INSTANCE_ID) * 3.7);
	top = NORMAL.y;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float grain = layers(at);
	ALBEDO = COLOR.rgb * mix(0.55, 1.3, grain) * mix(1.12, 0.8, smoothstep(0.6, 0.9, top));
	ROUGHNESS = 1.0;
	if (fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) > smoothstep(2.5, 6.5, -VERTEX.z) * mix(1.0, clear_of_hero(VERTEX, VIEW_MATRIX), smoothstep(0.4, 1.0, high))) {
		discard;
	}
}
