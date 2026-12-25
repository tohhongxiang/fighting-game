shader_type spatial;
render_mode fog_disabled, cull_disabled, diffuse_burley;

#include "noise.gdshaderinc"
#include "key.gdshaderinc"
#include "drape.gdshaderinc"

uniform vec2 size = vec2(4.0, 4.6);
uniform vec3 wool : source_color = vec3(0.52, 0.45, 0.35);
uniform vec3 band : source_color = vec3(0.16, 0.07, 0.1);
uniform vec3 gold : source_color = vec3(0.66, 0.46, 0.17);
uniform vec3 mud : source_color = vec3(0.2, 0.15, 0.11);
uniform float seed = 0.0;
const float KEY_LOW = 0.42;
const float KEY_TALL = 0.62;

varying float pit;

void vertex() {
	vec3 along_ = drape(UV + vec2(0.0, 0.5)) - drape(UV - vec2(0.0, 0.5));
	vec3 left = drape(UV - vec2(1.0, 0.0));
	vec3 right = drape(UV + vec2(1.0, 0.0));
	VERTEX = drape(UV);
	pit = dot((left + right) * 0.5 - VERTEX, normalize(cross(right - left, along_))) * 9.0;
}

float inside(float d, float soft) {
	return 1.0 - smoothstep(-soft, soft, d);
}

float torn(vec2 p) {
	float d = p.y - 0.12 - 0.16 * noise3(vec3(p.x * 11.0, 1.0, seed)) - 0.07 * noise3(vec3(p.x * 38.0, p.y * 3.0, seed));
	for (float i = 0.0; i < 3.0; i++) {
		float at = size.x * (0.2 + 0.31 * i + 0.13 * hash3(vec3(i, seed, 2.0)));
		float high = 0.5 + 1.1 * hash3(vec3(i, seed, 5.0));
		float open = 0.1 * (1.0 - p.y / high) - abs(p.x - at + 0.09 * (noise3(vec3(p.y * 5.0, i, seed)) - 0.5));
		d = min(d, p.y < high ? -open : 9.0);
	}
	return d;
}

void fragment() {
	vec2 p = vec2(UV.x / float(cols - 1), 1.0 - UV.y / float(rows - 1)) * size;
	float side = min(p.x, size.x - p.x);
	float rag = min(torn(p), side - 0.05 * noise3(vec3(p.y * 14.0, 4.0, seed)));
	ALPHA = step(0.0, rag);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 across_ = dFdx(VERTEX);
	vec3 along_ = dFdy(VERTEX);
	vec3 normal = normalize(cross(across_, along_));
	normal *= sign(dot(normal, VIEW));
	float soft = max(length(fwidth(p)) * 0.6, 0.008);
	float meander = key(vec2(p.x / 0.74, (p.y - KEY_LOW) / KEY_TALL), 0.075) * KEY_TALL;
	float lines = min(abs(p.y - KEY_LOW + 0.13), abs(p.y - KEY_LOW - KEY_TALL - 0.13)) - 0.03;
	float edge = abs(side - 0.17) - 0.035;
	float stitched = inside(min(min(meander, lines), max(edge, KEY_LOW - p.y)), soft);
	float rubbed = smoothstep(0.38, 0.6, layers(vec3(p * 2.6, 8.0 + seed)));
	float dark = max(inside(abs(p.y - KEY_LOW - KEY_TALL * 0.5) - KEY_TALL * 0.5 - 0.22, soft), inside(side - 0.3, soft));
	vec2 thread = vec2(p.x + p.y, p.x - p.y) * vec2(76.0, 38.0);
	vec2 wide = fwidth(thread);
	float see = 1.0 - smoothstep(0.8, 2.6, max(wide.x, wide.y));
	float knit = sin(thread.x) * (0.75 + 0.25 * sin(thread.y)) * see;
	float deep = clamp(FRONT_FACING ? -pit : pit, -1.0, 1.0);
	float blotch = layers(vec3(p * vec2(1.1, 0.6), 3.0 + seed));
	float streak = noise3(vec3(p * vec2(2.6, 1.3), 6.0 + seed));
	float hem = 1.0 - smoothstep(0.1, 0.34, rag);
	float dirt = clamp(smoothstep(2.3, 0.0, p.y) * (0.45 + 1.0 * streak) + smoothstep(0.52, 0.76, blotch) * 0.7, 0.0, 1.0);
	vec3 dye = mix(wool * (0.72 + 0.5 * blotch), band * (0.8 + 0.5 * blotch), dark);
	dye = mix(dye, gold * (0.8 + 0.5 * knit), stitched * mix(1.0, 0.35, rubbed));
	dye = mix(dye, mud * (0.6 + 0.8 * streak), dirt * 0.72);
	dye *= COLOR.rgb * (1.0 + 0.12 * knit) * (deep > 0.0 ? 1.0 - 0.6 * deep : 1.0 - 0.16 * deep) * mix(1.0, 0.62 + 0.3 * step(0.5, fract(p.x * 7.0 + noise3(vec3(p * 6.0, 2.0)))), hem);
	ALBEDO = dye;
	NORMAL = normalize(normal + normalize(across_) * (cos(thread.x) * see * 0.1 + 0.5 * stitched * (0.5 - fract(p.x * 9.0)) * see));
	BACKLIGHT = dye * mix(0.75, 0.12, max(dark, hem));
	ROUGHNESS = mix(0.95, 0.5, stitched * (1.0 - rubbed));
	METALLIC = 0.55 * stitched * (1.0 - rubbed);
	SPECULAR = 0.15;
	EMISSION = dye * 0.05;
}
