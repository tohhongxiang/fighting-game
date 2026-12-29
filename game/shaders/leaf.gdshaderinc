#include "wind.gdshaderinc"

uniform sampler2D atlas : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 dark : source_color = vec3(0.12, 0.18, 0.1);
uniform vec3 pale : source_color = vec3(0.5, 0.6, 0.35);
uniform vec3 aged : source_color = vec3(0.6, 0.55, 0.25);
uniform vec3 wood : source_color = vec3(0.3, 0.24, 0.18);
uniform float soft = 0.75;
uniform float flex = 0.3;
uniform float gloss = 0.35;
uniform bool upright = true;
instance uniform float burn = 0.0;
varying vec4 own;
varying vec3 out_way;
varying float ember;

void vertex() {
	own = INSTANCE_CUSTOM;
	out_way = normalize(upright ? MODEL_MATRIX[1].xyz : MODEL_MATRIX[2].xyz);
	vec3 root = MODEL_MATRIX[3].xyz;
	float size = 1.0;
#ifdef BANK
	size = smoothstep(0.25, 0.8, grown(root.xz)) * mix(0.5, 1.0, smoothstep(9.0, 24.0, abs(root.x)));
	vec2 gap = root.xz - foot.xz;
	VERTEX.xz += normalize(gap + 0.001) * COLOR.r * (VERTEX.y - root.y) * 1.3 * exp(-dot(gap, gap) * 1.2);
	VERTEX.y = mix(VERTEX.y, root.y, 0.7 * exp(-dot(gap, gap) * 1.2));
#endif
	float turn = 0.14 + own.z * 0.6;
	ember = smoothstep(turn - 0.12, turn + 0.06, burn);
	size *= 1.0 - smoothstep(turn + 0.04, turn + 0.25, burn);
	VERTEX = mix(root, VERTEX, size);
	vec3 wind = breeze(VERTEX.xz, TIME);
	float shiver = sin(TIME * (3.1 + own.x * 2.0) + own.x * 40.0 + VERTEX.y * 1.7) * 0.35 + sin(TIME * 7.3 + own.x * 90.0) * 0.12;
	VERTEX += lean(root, TIME) + (wind + (out_way + vec3(0.0, 0.4, 0.0)) * shiver * length(wind)) * COLOR.r * COLOR.r * flex;
#if CURRENT_RENDERER == RENDERER_MOBILE
	NORMAL = normalize(mix(NORMAL * sign(dot(NORMAL, CAMERA_POSITION_WORLD - VERTEX)), out_way, soft));
#endif
}

void fragment() {
	vec4 leaf = texture(atlas, UV);
	ALPHA = leaf.a * (1.0 + 0.25 * textureQueryLod(atlas, UV).x);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	float tone = fract(leaf.g + own.x);
	vec3 color = mix(dark, pale, clamp(leaf.r * 1.25 - 0.2 + 0.25 * (tone - 0.5), 0.0, 1.0));
	color = mix(color, aged * (0.4 + 0.75 * leaf.r), smoothstep(0.72, 1.0, tone) * 0.6);
	color = mix(color, wood * (0.35 + 0.9 * leaf.r), leaf.b);
	color = mix(color, vec3(0.015, 0.012, 0.01), ember * 0.95);
	ALBEDO = color * mix(0.42, 1.0, own.y);
	vec3 round_ = normalize((VIEW_MATRIX * vec4(out_way, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, round_, soft));
	BACKLIGHT = color * (1.0 - leaf.b) * 0.5 * own.y;
	AO = mix(0.5, 1.0, own.y);
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(0.85, 0.42, gloss * leaf.r);
	SPECULAR = 0.6 * gloss * own.y;
	EMISSION = vec3(1.0, 0.27, 0.03) * ember * (1.0 - ember) * 14.0 * leaf.r;
}
