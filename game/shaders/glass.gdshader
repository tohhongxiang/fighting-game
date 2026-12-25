shader_type spatial;
render_mode cull_disabled, fog_disabled;

#include "noise.gdshaderinc"

uniform float wear = 0.0;
uniform float shine = 0.0;
varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	vec3 ray = reflect(-VIEW, normalize(NORMAL));
	vec3 way = (INV_VIEW_MATRIX * vec4(ray, 0.0)).xyz;
	float streak = smoothstep(0.48, 0.5, fract((own.x + own.y * 0.8) * 0.16 + way.x * 0.7)) * smoothstep(0.78, 0.74, fract((own.x + own.y * 0.8) * 0.16 + way.x * 0.7));
	float fine = step(0.93, fract((own.x + own.y * 0.8) * 0.16 + way.x * 0.7 + 0.04));
	vec3 color = mix(vec3(0.3, 0.42, 0.52), vec3(0.8, 0.9, 0.97), smoothstep(-0.5, 0.8, way.y));
	color += 0.3 * streak + 0.25 * fine;
	vec2 spot = own.xy - vec2(0.3, 2.4);
	float a = atan(spot.y, spot.x);
	float r = length(spot);
	float web = min(abs(fract(a * 2.07 + 0.35 * noise3(vec3(own.xy, 1.0))) - 0.5), 1.0) * r;
	float hoop = abs(fract(r * 0.8 + 0.4 * noise3(vec3(own.xy * 1.4, 3.0))) - 0.5);
	float crack = max(smoothstep(0.05, 0.0, web * 0.5), smoothstep(0.05, 0.0, hoop)) * step(r, wear * 4.4);
	color = mix(color, vec3(1.0), crack);
	ALBEDO = color * 0.75;
	EMISSION = color * 0.18 + vec3(1.0, 0.85, 0.45) * shine * (0.6 + streak);
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
	ALPHA = clamp(0.4 + 0.3 * crack + 0.2 * streak + 0.3 * shine, 0.0, 1.0);
}
