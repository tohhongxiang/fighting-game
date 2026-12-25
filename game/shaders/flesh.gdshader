shader_type spatial;
render_mode fog_disabled, cull_disabled;

#include "relief.gdshaderinc"
#include "petrify.gdshaderinc"

global uniform float boss_dire;
uniform vec3 meat : source_color = vec3(0.3, 0.06, 0.1);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform float heat = 0.0;
uniform float gleam = 1.0;
uniform float burnt = 0.0;
uniform float lit = 0.0;
uniform float base = 0.7;
uniform float web = 0.0;
varying vec3 rest;

void vertex() {
	rest = CUSTOM0.xyz;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(rest);
	vec3 ry = dFdy(rest);
	vec3 face = normalize(cross(px, py));
	face *= sign(dot(face, VIEW));
	float pixel = max(length(rx), length(ry));
	float blown = length(px) / max(length(rx), 1e-6);
	vec4 fold = rough_at(rest * vec3(1.0, 1.0, 1.0 + 1.6 * (1.0 - web)), 3.4, pixel);
	fold.w *= 1.0 + 1.6 * (1.0 - web);
	vec4 wart = rough_at(rest, 12.0, pixel);
	NORMAL = bump(face, px, py, (vec2(dot(fold.yzw, rx), dot(fold.yzw, ry)) * mix(0.09, 0.03, web) + vec2(dot(wart.yzw, rx), dot(wart.yzw, ry)) * 0.012) * blown);
	float vein = 1.0 - smoothstep(0.0, 0.05, abs(noise3(rest * mix(2.2, 3.0, web) + 4.0) - 0.5));
	float tone = clamp(COLOR.r, 0.0, 1.0);
	vec3 color = mix(meat * mix(0.5, 1.2, tone), glow * 0.55, web * smoothstep(0.1, 0.9, tone));
	color *= 0.8 + 0.5 * (fold.x + 0.5);
	color = mix(color, color * vec3(0.35, 0.25, 0.4), vein * mix(0.4, 0.6, web));
	ALBEDO = mix(mix(color, vec3(0.01), burnt * 0.95), vec3(1.0), lit * 0.1);
	ROUGHNESS = clamp(mix(0.2, 0.55, web) - 0.12 * wart.x, 0.08, 1.0) + 0.3 * burnt;
	CLEARCOAT = 0.8 * (1.0 - web) * (1.0 - burnt);
	CLEARCOAT_ROUGHNESS = 0.08;
	BACKLIGHT = color * web * 0.9;
	float force = heat + 0.35 * boss_dire;
	float flare = mix(pow(tone, 3.0), tone * 0.5, web) * (base * (0.8 + 0.2 * sin(TIME * 3.0)) + mix(5.0, 1.5, web) * force);
	flare *= mix(1.0 + 0.8 * fold.x, 1.0 - 0.45 * vein, web);
	EMISSION = glow * (flare + 0.05 + vein * (1.0 - web) * 0.2 * force * tone) * gleam * (1.0 - burnt);
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, rocky(color, 0.4 + fold.x) * 0.7, rock);
	ROUGHNESS = mix(ROUGHNESS, 0.95, rock);
	CLEARCOAT *= 1.0 - rock;
	EMISSION *= 1.0 - rock;
}
