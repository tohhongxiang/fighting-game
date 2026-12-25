shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "noise.gdshaderinc"
#include "hero.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0, 0.95, 0.6);
uniform vec3 body : source_color = vec3(1.0, 0.55, 0.06);
uniform vec3 edge : source_color = vec3(0.85, 0.14, 0.02);
uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
uniform float power : hint_range(0.0, 1.0) = 1.0;
varying float seed;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(at.xz, vec2(12.98, 78.23))) * 437.5) * 40.0;
	vec3 out_ = normalize((CAMERA_POSITION_WORLD - at) * vec3(1.0, 0.45, 1.0));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), out_));
	vec3 up = cross(out_, right);
	float grow = power * (0.9 + 0.2 * sin(TIME * 7.0 + seed)) * mix(0.5, 1.0, smoothstep(3.5, 5.0, distance(at.xz, hero_at.xz)));
	vec3 place = at + right * VERTEX.x * length(MODEL_MATRIX[0].xyz) + up * (VERTEX.y + 0.42) * length(MODEL_MATRIX[1].xyz) * grow;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(place, 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float flow = TIME * 1.7 + seed;
	x += (noise3(vec3(x * 0.8 + seed, y * 2.0 - flow * 1.3, seed)) - 0.5) * 1.7 * y;
	float lick = noise3(vec3(x * 2.2 + seed, y * 2.2 - flow * 1.7, flow * 0.3)) * 0.55 + noise3(vec3(x * 5.0, y * 4.4 - flow * 2.8, seed)) * 0.3 + noise3(vec3(x * 11.0, y * 8.0 - flow * 4.6, seed)) * 0.15;
	float wide = pow(max(1.0 - y, 0.0), 0.8) * smoothstep(-0.12, 0.22, y) * 0.95;
	float heat = (1.0 - abs(x) / max(wide, 0.01)) * 0.85 + (lick - 0.5) * 2.1 - 0.45 * y;
	float body_ = smoothstep(-0.05, 0.6, heat);
	heat += 0.3 - 0.75 * y;
	vec3 color = mix(edge * edge * vec3(0.5, 0.6, 1.0), body * body * vec3(1.5, 1.5, 0.6), smoothstep(0.0, 0.5, heat));
	color = mix(color, core * core * vec3(3.2, 2.6, 1.4), smoothstep(0.55, 1.15, heat));
	vec4 seen = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, textureLod(depths, SCREEN_UV, 0.0).r, 1.0);
	float shown = body_ * smoothstep(0.0, 0.25, power) * smoothstep(-0.1, 0.5, VERTEX.z - seen.z / seen.w);
	ALBEDO = color * shown;
	ALPHA = shown * mix(0.92, 0.5, smoothstep(0.2, 1.0, heat));
}
