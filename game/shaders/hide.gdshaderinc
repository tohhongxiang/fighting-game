#include "noise.gdshaderinc"
#include "petrify.gdshaderinc"

#ifndef ROOT
#define ROOT
uniform float root = 40.0;
#endif
uniform vec3 deep : source_color = vec3(0.04);
uniform vec3 skin : source_color = vec3(0.3);
uniform vec3 armour : source_color = vec3(0.5);
uniform vec3 belly : source_color = vec3(0.6);
uniform vec3 horn : source_color = vec3(0.7);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform vec3 trunk_deep : source_color = vec3(0.02);
uniform vec3 trunk_skin : source_color = vec3(0.2);
uniform vec3 trunk_armour : source_color = vec3(0.2);
uniform vec3 trunk_belly : source_color = vec3(0.6);
uniform float heat = 0.0;
uniform float fury = 0.0;
uniform float gleam = 1.0;
uniform float lit = 0.0;
uniform float burnt = 0.0;
varying float along;
varying vec3 at;

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	float shade = COLOR.r;
	int kind = int(round(COLOR.g * 3.0));
	float merge = smoothstep(root - 5.0, root + 1.0, along);
	vec3 low = mix(deep, trunk_deep, merge);
	vec3 high = kind == 0 ? mix(skin, trunk_skin, merge) : kind == 1 ? mix(belly, trunk_belly, merge) : kind == 2 ? mix(armour, trunk_armour, merge) : horn;
	vec3 color = mix(low, high, clamp(shade * 1.25, 0.0, 1.0));
	float wet = 1.0 - smoothstep(0.1, 1.8, at.y);
	color *= 1.0 - 0.4 * wet;
	float patch_ = layers(at * 0.55);
	float ash = burnt * (1.0 - smoothstep(1.5, 5.5, along + 2.0 * patch_));
	color = mix(color, vec3(0.012, 0.01, 0.012), ash * 0.94);
	float flash = lit * (1.0 - smoothstep(3.0, 8.0, along));
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), flash * 0.12);
	ROUGHNESS = mix(kind == 0 ? 0.7 : 0.5, 0.25, wet);
	SPECULAR = 0.5;
	METALLIC = kind == 2 ? 0.25 : 0.0;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 ember = mix(glow, vec3(1.0, 0.42, 0.03), heat * 0.2);
	float beat = 0.75 + 0.25 * sin(TIME * 2.1 - along * 0.35);
	float surge = heat * pow(0.5 + 0.5 * sin(along * 0.7 + TIME * 16.0), 3.0);
	EMISSION = ember * COLOR.b * (0.9 * beat + 1.4 * fury + 2.6 * heat + 3.0 * surge) * gleam * (1.0 - ash) * (1.0 - 0.6 * merge);
	EMISSION += rim * mix(color * 1.2 + vec3(0.05, 0.06, 0.08), ember, 0.15 + 0.35 * fury) * 0.45 * (0.4 + 0.6 * gleam);
	float grain = stone > 0.0 ? layers(at * 1.1) : 0.0;
	float front = along > 0.0 ? along / 40.0 : at.y / 17.0;
	float rock = petrified(front, grain);
	ALBEDO = mix(ALBEDO, rocky(color, grain), rock);
	ROUGHNESS = mix(ROUGHNESS, 1.0, rock);
	METALLIC *= 1.0 - rock;
	EMISSION = EMISSION * (1.0 - rock) + vec3(1.0, 0.8, 0.35) * petrify_edge(front, grain) * 1.6;
	EMISSION += vec3(1.0, 0.25, 0.02) * ash * smoothstep(0.62, 0.7, patch_) * 0.5 * gleam;
}
