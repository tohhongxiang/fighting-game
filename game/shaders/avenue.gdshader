shader_type spatial;

#include "noise.gdshaderinc"

uniform float dusk = 0.0;
uniform float pitch = 17.0;
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float traffic(float across, float along, float row) {
	float lane = across < 0.0 ? -1.0 : 1.0;
	float p = along * lane / 9.0 + TIME * (0.35 + 0.2 * hash3(vec3(row, lane, 1.0)));
	float car = step(0.45, hash3(vec3(floor(p), row, lane)));
	return car * smoothstep(0.16, 0.0, abs(fract(p) - 0.5)) * smoothstep(0.9, 0.0, abs(abs(across) - 0.95));
}

void fragment() {
	vec2 cell = at.xz / pitch;
	vec2 across = (fract(cell) - 0.5) * pitch;
	float a = traffic(across.x, at.z, floor(cell.x));
	float b = traffic(across.y, at.x, floor(cell.y) + 40.0);
	vec3 lamps = (a * (across.x < 0.0 ? vec3(1.0, 0.16, 0.06) : vec3(1.0, 0.92, 0.75)) + b * (across.y < 0.0 ? vec3(1.0, 0.16, 0.06) : vec3(1.0, 0.92, 0.75)));
	vec2 post = fract(at.xz / (pitch * 0.5)) - 0.5;
	float pool = smoothstep(0.32, 0.0, length(post)) * step(min(abs(across.x), abs(across.y)), 3.4);
	ALBEDO = vec3(0.12, 0.125, 0.14) * mix(0.7, 1.3, layers(vec3(at.xz * 0.3, 1.0)));
	ROUGHNESS = 0.7;
	EMISSION = lamps * mix(1.4, 3.0, dusk) + vec3(1.0, 0.62, 0.28) * pool * mix(0.12, 0.6, dusk);
}
