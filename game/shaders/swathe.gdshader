shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "hero.gdshaderinc"

uniform vec3 hue : source_color = vec3(1.0, 0.58, 0.05);
uniform float way = 1.0;
uniform float middle = 0.0;
uniform float bright = 0.0;
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float drawn : hint_range(0.0, 1.0) = 1.0;
uniform float urgent : hint_range(0.0, 1.0) = 0.0;
uniform float last : hint_range(0.0, 1.0) = 0.0;
uniform float later : hint_range(0.0, 1.0) = 0.0;
varying vec3 own;

const float BAND = 5.0;

void vertex() {
	own = VERTEX;
}

void fragment() {
	vec3 pale = mix(hue, vec3(1.0, 0.9, 0.68), 0.7);
	float far = length(own.xz);
	float turn = atan(own.x, own.z) - middle;
	turn = (turn - TAU * round(turn / TAU)) * way;
	float band = floor(far / BAND);
	float off = abs(fract(far / BAND) - 0.5) * 2.0;
	float wave = fract(turn * (band + 0.5) * BAND / 4.6 + off * 0.42 - TIME * 1.3);
	float arrow = smoothstep(0.66, 0.7, wave) * smoothstep(0.96, 0.92, wave) * smoothstep(0.8, 0.72, off);
	float body = mix(0.2 + 0.16 * fill, 0.62 + 0.2 * urgent, bright);
	vec3 glow = mix(hue * hue, hue, 0.4) * body * mix(1.0, 1.5, bright);
	arrow *= mix(0.75, 0.0, bright);
	glow = mix(glow, pale * 1.1, arrow);
	body = max(body, arrow);
	glow *= mix(0.3, 1.0, smoothstep(0.7, 1.4, distance((MODEL_MATRIX * vec4(own, 1.0)).xz, hero_at.xz)));
	if (UV.x > 0.0) {
		body = 1.0;
		glow = pale * mix(1.7, 3.2, max(last, bright));
	}
	ALBEDO = glow * drawn * mix(1.0, 0.45, later);
	ALPHA = body * drawn * mix(1.0, 0.45, later);
}
