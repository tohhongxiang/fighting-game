shader_type spatial;
render_mode cull_front, depth_draw_never, depth_test_disabled, specular_disabled, diffuse_lambert_wrap;

#include "floor.gdshaderinc"
#include "noise.gdshaderinc"

const int STEPS = 14;
const int CLOSE = 40;

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform float radius = 3.0;
uniform float deep = 0.5;
uniform vec3 tint : source_color = vec3(0.6);
uniform vec3 ember = vec3(1.0, 0.45, 0.05);
uniform float heat = 0.0;
uniform float seed = 0.0;
uniform float left = 1.0;

void fragment() {
	vec4 spot = floor_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, CAMERA_POSITION_WORLD);
	mat3 turn = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	vec3 ground = MODEL_MATRIX[3].xyz + turn * vec3(spot.x, max(spot.y, 0.0), spot.z);
	vec3 look = transpose(turn) * normalize(ground - CAMERA_POSITION_WORLD);
	vec2 uv = spot.xz / radius * 0.5 + 0.5;
	float open = textureLod(sheet, uv, 0.0).a * step(abs(uv.x - 0.5), 0.5) * step(abs(uv.y - 0.5), 0.5);
	if (open * spot.w * left <= 0.0) {
		discard;
	}
	int steps = distance(ground, CAMERA_POSITION_WORLD) < 16.0 ? CLOSE : STEPS;
	float rung = 1.0 / float(steps);
	vec2 slide = look.xz / max(-look.y, 0.2) * deep * rung / radius * 0.5;
	float start = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	float layer = -rung * start;
	uv -= slide * start;
	float here = textureLod(sheet, uv, 0.0).r;
	float before = here;
	for (int i = 0; i < steps && here > layer; i++) {
		uv += slide;
		layer += rung;
		before = here;
		here = textureLod(sheet, uv, 0.0).r;
	}
	float after = layer - here;
	uv -= slide * clamp(after / max(after + before - layer + rung, 0.001), 0.0, 1.0);
	vec4 stone = textureLod(sheet, uv, 0.0);
	float pixel = 2.0 / 512.0;
	vec2 rise = vec2(textureLod(sheet, uv + vec2(pixel, 0.0), 1.0).r - textureLod(sheet, uv - vec2(pixel, 0.0), 1.0).r, textureLod(sheet, uv + vec2(0.0, pixel), 1.0).r - textureLod(sheet, uv - vec2(0.0, pixel), 1.0).r);
	vec3 up = normalize(vec3(rise.x * deep, 2.0 * pixel * radius * 2.0, rise.y * deep) * vec3(1.4, 1.0, 1.4));
	float hollow = clamp(1.0 - (stone.r - textureLod(sheet, uv, 4.5).r) * 3.0, 0.15, 1.15);
	hollow *= mix(0.4, 1.0, smoothstep(0.25, 0.75, up.y));
	float grit = noise3(vec3(spot.xz * 9.0, 1.0) + ground);
	ALBEDO = tint * mix(0.45, 1.15, stone.g) * mix(0.75, 1.2, grit) * hollow * mix(1.0, 0.16, smoothstep(0.1, 0.95, stone.r));
	NORMAL = normalize(mat3(VIEW_MATRIX) * turn * up);
	LIGHT_VERTEX = (VIEW_MATRIX * vec4(ground, 1.0)).xyz;
	ROUGHNESS = 1.0;
	vec2 way = uv * 2.0 - 1.0;
	float far = length(way);
	float vein = 0.0;
	for (int i = 0; i < 5; i++) {
		float side = TAU * (float(i) + 0.8 * fract(sin(seed * 7.1 + float(i) * 3.7) * 437.5)) / 5.0 + 0.7 * (noise3(vec3(far * 3.0, float(i), seed)) - 0.5);
		float reach = 0.45 + 0.5 * fract(sin(seed * 3.3 + float(i) * 9.1) * 437.5);
		float gap = length(way - vec2(cos(side), sin(side)) * far);
		vein = max(vein, (1.0 - smoothstep(0.04, 0.12, gap)) * (1.0 - smoothstep(reach * 0.5, reach, far)));
	}
	vein = max(vein, 1.0 - smoothstep(0.06, 0.24, far + 0.2 * (noise3(vec3(way * 4.0, seed)) - 0.5)));
	vec3 coal = pow(ember, vec3(mix(3.6, 2.1, smoothstep(0.2, 1.8, heat * vein))));
	float torn = noise3(vec3(way * 7.0, seed + 3.0)) * 0.6 + noise3(vec3(way * 17.0, seed)) * 0.4;
	EMISSION = coal * vein * smoothstep(0.35, 0.75, torn + 0.3 * vein) * heat * mix(0.35, 1.0, stone.r) * 0.8;
	ALPHA = open * spot.w * left;
}
