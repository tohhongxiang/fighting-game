shader_type sky;
render_mode use_half_res_pass;

#include "sky.gdshaderinc"

void sky() {
	vec3 way = EYEDIR;
	if (AT_CUBEMAP_PASS) {
		vec4 mass = clouds(way, 8, false, 0.5);
		COLOR = air(way) * (1.0 - mass.a) + mass.rgb;
	} else if (AT_HALF_RES_PASS) {
		float luck = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec4 mass = clouds(way, 28, true, luck);
		mass += bank(way) * (1.0 - mass.a);
		COLOR = mass.rgb;
		ALPHA = mass.a;
	} else {
		float mu = dot(way, sun);
		vec3 disc = warm() * power * (smoothstep(0.99955, 0.99985, mu) * 14.0 + 0.6 * exp((mu - 1.0) * 900.0));
		float dusk = 1.0 - 0.25 * low * smoothstep(0.12, -0.1, way.y);
		COLOR = ((air(way) + disc) * (1.0 - HALF_RES_COLOR.a) + HALF_RES_COLOR.rgb) * dusk;
		COLOR = mix(COLOR, veil, 0.92 * low * smoothstep(-0.03, -0.17, way.y));
	}
}
