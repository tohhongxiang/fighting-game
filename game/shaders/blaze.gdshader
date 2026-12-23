shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform vec3 core : source_color = vec3(1.0, 0.95, 0.6);
uniform vec3 body : source_color = vec3(1.0, 0.55, 0.06);
uniform vec3 edge : source_color = vec3(0.85, 0.14, 0.02);
uniform float power : hint_range(0.0, 1.0) = 1.0;
varying float seed;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	seed = fract(sin(dot(at.xz, vec2(12.98, 78.23))) * 437.5) * 40.0;
	vec3 out_ = normalize((CAMERA_POSITION_WORLD - at) * vec3(1.0, 0.45, 1.0));
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), out_));
	vec3 up = cross(out_, right);
	float grow = power * (0.9 + 0.2 * sin(TIME * 7.0 + seed));
	vec3 place = at + right * VERTEX.x * length(MODEL_MATRIX[0].xyz) + up * (VERTEX.y + 0.42) * length(MODEL_MATRIX[1].xyz) * grow;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(place, 1.0)).xyz;
}

void fragment() {
	float y = 1.0 - UV.y;
	float x = UV.x * 2.0 - 1.0;
	float flow = TIME * 1.9 + seed;
	x += (noise3(vec3(x * 0.8 + seed, y * 2.2 - flow * 1.3, seed)) - 0.5) * 1.5 * y;
	float lick = noise3(vec3(x * 2.4 + seed, y * 2.6 - flow * 1.7, flow * 0.3)) * 0.7 + noise3(vec3(x * 5.5, y * 5.0 - flow * 3.0, seed)) * 0.3;
	float wide = pow(max(1.0 - y, 0.0), 0.75) * smoothstep(-0.12, 0.2, y) * 0.95;
	float heat = (1.0 - abs(x) / max(wide, 0.01)) * 0.9 + (lick - 0.5) * 1.5 - 0.35 * y;
	if (heat < 0.1) {
		discard;
	}
	vec3 color = mix(edge, body, step(0.3, heat));
	color = mix(color, core, step(0.72, heat));
	ALBEDO = color * (1.5 + 0.9 * step(0.72, heat));
	ALPHA = 0.94 * smoothstep(0.0, 0.25, power);
}
