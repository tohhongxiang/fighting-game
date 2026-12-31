shader_type sky;

#include "sky.gdshaderinc"

global uniform float cloud_slide;
uniform vec3 bounce;
uniform vec3 roof;
uniform vec2 brim = vec2(-0.4, -0.75);
uniform sampler2D dome : filter_linear, repeat_disable, hint_default_transparent;

vec4 baked(vec3 way) {
	if (way.y < 0.03) {
		return vec4(0.0);
	}
	vec3 from = normalize(way * 1300.0 / way.y + vec3(1.0, 0.0, 0.35) * cloud_slide / 0.00016);
	return textureLod(dome, from.xz / (1.0 + from.y) * 0.5 + 0.5, 0.0);
}

void sky() {
	vec3 way = EYEDIR;
	vec4 mass = baked(way);
	if (AT_CUBEMAP_PASS) {
		COLOR = mix(air(way) * (1.0 - mass.a) + mass.rgb + roof * smoothstep(0.5, 0.9, way.y), bounce, smoothstep(brim.x, brim.y, way.y));
	} else {
		mass += bank(way) * (1.0 - mass.a);
		float mu = dot(way, sun);
		vec3 disc = warm() * power * (smoothstep(0.99955, 0.99985, mu) * 14.0 + 0.6 * exp((mu - 1.0) * 900.0));
		float dusk = 1.0 - 0.25 * low * smoothstep(0.12, -0.1, way.y);
		COLOR = ((air(way) + disc) * (1.0 - mass.a) + mass.rgb) * dusk;
		COLOR = mix(COLOR, veil, 0.92 * low * smoothstep(-0.03, -0.17, way.y));
	}
}
