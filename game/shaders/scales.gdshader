shader_type spatial;
render_mode fog_disabled;

#include "noise.gdshaderinc"

uniform float fury : hint_range(0.0, 1.0) = 0.0;
uniform float heat : hint_range(0.0, 1.0) = 0.0;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float turn = atan(at.x, at.z) * 3.2;
	vec2 cell = vec2(turn, at.y * 2.6 + at.z * 0.6);
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 part = fract(cell) - vec2(0.5, 0.0);
	float scale_edge = smoothstep(0.42, 0.56, length(part * vec2(1.0, 0.62)));
	float grain = layers(at * 1.6);
	float grime = smoothstep(0.45, 0.8, layers(at * 0.55 + 4.0));
	vec3 skin = COLOR.rgb * mix(0.8, 1.22, grain);
	skin *= 1.0 - 0.34 * scale_edge;
	skin = mix(skin, skin * vec3(0.5, 0.42, 0.72), grime * 0.6);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * slope(at * 2.2) * 0.7);
	vec3 bounce = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
	float sheen = smoothstep(0.3, 0.95, bounce.y);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float hot = smoothstep(0.45, 1.0, heat);
	ALBEDO = mix(skin, vec3(1.0, 0.36, 0.02), hot * 0.35);
	ROUGHNESS = mix(0.5, 0.85, grime);
	SPECULAR = 0.35;
	EMISSION = skin * sheen * 0.24 + rim * mix(vec3(0.16, 0.1, 0.28), vec3(1.1, 0.45, 1.5), fury) + skin * fury * 0.22;
	float seam = heat * smoothstep(0.1, 0.9, scale_edge + 0.35 * grain);
	EMISSION = mix(EMISSION, vec3(1.3, 0.34, 0.0), hot * 0.35) + vec3(2.4, 0.8, 0.05) * seam * heat;
}
