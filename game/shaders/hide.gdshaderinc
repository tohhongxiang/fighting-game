#include "noise.gdshaderinc"

uniform sampler2D normal_map : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mask_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 deep : source_color = vec3(0.04);
uniform vec3 skin : source_color = vec3(0.3);
uniform vec3 armour : source_color = vec3(0.5);
uniform vec3 horn : source_color = vec3(0.7);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform vec3 trunk_deep : source_color = vec3(0.02);
uniform vec3 trunk_skin : source_color = vec3(0.2);
uniform float heat = 0.0;
uniform float fury = 0.0;
uniform float gleam = 1.0;
uniform float lit = 0.0;
uniform float burnt = 0.0;
uniform float depth = 1.0;
uniform float gold = 0.0;
varying float along;
varying vec3 at;

void fragment() {
	vec3 mask = texture(mask_map, UV).rgb;
	float bone = COLOR.r;
	float tip = COLOR.g;
	float shade = mix(mask.r, 0.35 + 0.65 * tip, bone);
	float merge = smoothstep(9.0, 26.0, along) * 0.8;
	float patch_ = layers(at * 0.55);
	vec3 low = mix(deep, trunk_deep, merge);
	vec3 high = mix(skin, trunk_skin, merge) * mix(0.72, 1.3, patch_);
	vec3 color = mix(low, high, smoothstep(0.12, 0.95, shade));
	color = mix(color, armour * mix(0.35, 1.15, shade), mask.g * (1.0 - bone));
	color = mix(color, mix(low * 1.6, horn, smoothstep(0.0, 0.85, tip)), bone);
	float wet = 1.0 - smoothstep(0.2, 3.4, at.y + 0.8 * patch_);
	color *= 1.0 - 0.45 * wet;
	float ash = burnt * (1.0 - smoothstep(1.5, 5.5, along + 2.0 * patch_));
	color = mix(color, vec3(0.012, 0.01, 0.012), ash * 0.94);
	float flash = lit * (1.0 - smoothstep(3.0, 8.0, along));
	ALBEDO = mix(color, vec3(1.0, 0.95, 0.85), flash * 0.22);
	NORMAL_MAP = mix(texture(normal_map, UV).rgb, vec3(0.5, 0.5, 1.0), bone);
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = mix(mix(0.72, 0.4, shade), 0.18, wet * 0.8);
	SPECULAR = 0.55;
	METALLIC = gold * (1.0 - merge) * mix(0.35, 0.75, max(mask.g, bone));
	ROUGHNESS = mix(ROUGHNESS, 0.3, gold * 0.6);
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.5);
	vec3 ember = mix(glow, vec3(1.0, 0.42, 0.03), heat * 0.75);
	float beat = 0.75 + 0.25 * sin(TIME * 2.1 - along * 0.35);
	float surge = heat * pow(0.5 + 0.5 * sin(along * 0.7 + TIME * 16.0), 3.0);
	float power = (0.75 * beat + 1.4 * fury + 2.6 * heat + 3.0 * surge) * gleam * (1.0 - bone);
	EMISSION = ember * mask.b * power * (1.0 - ash) + rim * mix(vec3(0.16, 0.2, 0.26), ember, 0.25 + 0.4 * fury) * 0.55 * (0.4 + 0.6 * gleam);
	EMISSION += vec3(1.0, 0.25, 0.02) * ash * smoothstep(0.62, 0.7, patch_) * 0.5 * gleam + flash * 0.05;
}
