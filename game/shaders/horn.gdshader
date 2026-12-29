shader_type spatial;
render_mode fog_disabled;

#include "relief.gdshaderinc"
#include "petrify.gdshaderinc"
#ifdef VEIL
#include "veil.gdshaderinc"
#endif

global uniform float boss_dire;
uniform vec3 deep : source_color = vec3(0.1);
uniform vec3 horn : source_color = vec3(0.75, 0.7, 0.6);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform float heat = 0.0;
uniform float gleam = 1.0;
uniform float lit = 0.0;
varying vec3 rest;
varying vec3 ridge;

void vertex() {
	rest = CUSTOM0.xyz;
	ridge = CUSTOM1.xyz;
}

void fragment() {
#ifdef VEIL
	if (veiled(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
#endif
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(rest);
	vec3 ry = dFdy(rest);
	vec3 face = normalize(cross(px, py));
	face *= sign(dot(face, VIEW));
	float pixel = max(length(rx), length(ry));
	float blown = length(px) / max(length(rx), 1e-6);
	float tip = COLOR.r;
	vec2 climb = vec2(dFdx(tip), dFdy(tip));
	float see = fine(34.0, max(abs(climb.x), abs(climb.y)));
	float line = tip * 34.0 + 3.0 * noise3(rest * 1.6);
	float groove = pow(0.5 + 0.5 * sin(line), 5.0) * see * (1.0 - smoothstep(0.55, 0.9, tip));
	vec4 grain = rough_at(rest, 11.0, pixel);
	vec4 chip = rough_at(rest, 2.6, pixel);
	float rag = layers(rest * 3.1);
	float worn = smoothstep(0.0, 0.05, 0.02 + 0.3 * (rag - 0.42) - least(ridge));
	float bevel = 1.0 - smoothstep(0.0, 0.07, least(ridge));
	vec2 rise = (vec2(dot(grain.yzw, rx), dot(grain.yzw, ry)) * 0.04 + vec2(dot(chip.yzw, rx), dot(chip.yzw, ry)) * 0.08) * blown;
	rise -= climb * cos(line) * 0.14 * see * (1.0 - tip) * blown;
	NORMAL = bump(normalize(mix(face, NORMAL, bevel * 0.7)), px, py, rise);

	vec3 color = mix(deep * 1.5, horn, smoothstep(-0.12, 0.55, tip)) * (0.62 + 0.5 * rag);
	color = mix(color, color * color * 0.7 + deep * 0.3, clamp(groove * 0.75 + max(-grain.x, 0.0) * 0.7 + smoothstep(0.55, 0.75, layers(rest * 0.9)) * 0.45, 0.0, 1.0));
	color = mix(color, horn * 1.12 + 0.04, worn * 0.7);
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), lit * 0.12);
	ROUGHNESS = clamp(mix(0.62, 0.32, tip) + 0.25 * groove - 0.3 * grain.x, 0.12, 1.0);
	SPECULAR = 0.55;
	AO = 1.0 - 0.45 * groove;
#if CURRENT_RENDERER != RENDERER_MOBILE
	SSS_STRENGTH = 0.12;
#endif
	vec3 light_ = mix(glow, vec3(1.0, 0.9, 0.75), 0.3);
	EMISSION = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0) * color * 0.4 + glow * heat * heat * tip * gleam * 0.7;
	EMISSION += light_ * boss_dire * gleam * groove * 0.25 * (0.7 + 0.3 * sin(TIME * 6.0 - tip * 9.0));
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, rocky(color * 0.4, 0.5 * tip + 0.5 * rag) * (1.0 - 0.4 * groove), rock);
	ROUGHNESS = mix(ROUGHNESS, 0.95, rock);
	EMISSION *= 1.0 - rock;
}
