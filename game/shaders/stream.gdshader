shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "noise.gdshaderinc"
#include "hero.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0, 0.95, 0.6);
uniform vec3 body : source_color = vec3(1.0, 0.55, 0.06);
uniform vec3 edge : source_color = vec3(0.85, 0.14, 0.02);
uniform vec3 from = vec3(0.0);
uniform vec3 to = vec3(0.0, 0.0, 1.0);
uniform float half_ = 2.0;
uniform float power : hint_range(0.0, 1.0) = 1.0;
varying float age;
varying float seed;

void vertex() {
	float id = float(INSTANCE_ID);
	float clock = id * 0.618034 + TIME * 2.3;
	age = fract(clock);
	seed = fract(sin(id * 91.7 + floor(clock) * 7.3) * 437.5);
	float turn = seed * TAU;
	vec3 way = normalize(to - from);
	vec3 side = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	float splash = smoothstep(0.72, 1.0, age);
	vec3 place = mix(from, to, min(age * 1.18, 1.0));
	place += (side * cos(turn) + cross(side, way) * sin(turn)) * half_ * 0.3 * age * (seed > 0.86 ? 1.9 : 1.0) * (1.0 - 0.55 * smoothstep(0.7, 1.0, age));
	place += vec3(cos(turn), 0.55 + 0.4 * seed, sin(turn)) * splash * half_ * 1.1;
	float size = mix(0.35, half_ * 0.57, pow(age, 0.7)) * (0.75 + 0.5 * seed) * power * (seed > 0.86 ? 0.45 : 1.0) * (1.0 - 0.62 * smoothstep(0.66, 1.0, age));
	vec3 out_ = normalize(CAMERA_POSITION_WORLD - place);
	vec3 right = normalize(cross(way, out_));
	VERTEX = place + (right * VERTEX.x + cross(right, out_) * VERTEX.y * mix(2.6, 1.3, splash)) * 2.0 * size;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float puff = noise3(vec3(at * 1.7 + seed * 30.0, TIME * 3.0 + seed * 9.0)) * 0.65 + noise3(vec3(at * 4.0 + seed * 11.0, TIME * 5.0)) * 0.35;
	at.x *= 1.0 + 0.7 * max(-at.y, 0.0);
	float heat = 1.0 - length(at) + (puff - 0.5) * 1.25 - 0.42 * age;
	heat -= smoothstep(0.62, 0.98, max(abs(UV.x * 2.0 - 1.0), abs(at.y))) * 0.9;
	vec3 color = mix(edge * 0.45, edge, smoothstep(0.1, 0.22, heat));
	color = mix(color, body, smoothstep(0.22, 0.36, heat));
	color = mix(color, mix(edge, body, 0.45), smoothstep(0.52, 0.68, noise3(vec3(at.x * 3.6 + seed * 20.0, at.y * 0.9 + TIME * 4.0, seed * 7.0))) * smoothstep(0.22, 0.36, heat));
	float hot = 1.0 - length(at * vec2(2.8, 1.1)) + (puff - 0.5) * 0.5 - 0.9 * smoothstep(0.35, 0.75, age);
	color = mix(color, mix(body, core, 0.6), smoothstep(0.38, 0.54, hot));
	ALBEDO = color * (1.3 + 0.4 * smoothstep(0.38, 0.54, hot));
	ALPHA = 0.93 * power * smoothstep(0.04, 0.16, heat) * clear_of_hero(VERTEX, VIEW_MATRIX);
}
