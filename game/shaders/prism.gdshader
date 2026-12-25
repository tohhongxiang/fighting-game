shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "caustic.gdshaderinc"

uniform float power = 0.0;

void fragment() {
	vec2 p = vec2(UV.x - 0.5, UV.y) * 9.0;
	float r = length(p);
	float a = atan(p.x, p.y);
	float fan = smoothstep(0.62, 0.3, abs(a)) * smoothstep(9.0, 3.0, r) * smoothstep(0.1, 0.8, r);
	float ray = 0.35 + 0.65 * smoothstep(0.35, 0.9, sin(a * 21.0 + 1.7 * sin(a * 9.0 + TIME * 1.3) + TIME * 0.6) * 0.5 + 0.5);
	float shift = a * 2.6;
	vec3 hue = clamp(vec3(1.4 - abs(shift + 0.9) * 1.7, 1.25 - abs(shift) * 1.7, 1.4 - abs(shift - 0.9) * 1.7), 0.0, 1.0);
	vec3 gold = vec3(1.0, 0.78, 0.34);
	float web = 0.3 + 1.6 * caustic(p * 0.5, TIME * 2.0);
	ALBEDO = mix(gold, hue, 0.75) * fan * ray * web * power * 2.6;
}
