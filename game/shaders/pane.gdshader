shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

#include "noise.gdshaderinc"

uniform vec3 sky : source_color = vec3(0.9, 0.93, 1.0);
uniform float power = 1.5;
varying vec3 at;
varying vec3 world;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float town(float turn, float deep, float high) {
	float spot = turn * deep;
	float house = floor(spot);
	float tall = high * (0.35 + 0.65 * hash3(vec3(house, deep, 2.0)));
	return tall + (abs(fract(spot) - 0.5) < 0.14 ? 0.03 * hash3(vec3(house, deep, 8.0)) : 0.0);
}

void fragment() {
	vec3 way = normalize(world - CAMERA_POSITION_WORLD);
	vec2 flat_at = abs(NODE_POSITION_WORLD.y) > 5.0 ? at.xz : at.xy;
	vec2 pane = floor(flat_at / vec2(1.44, 1.67));
	vec3 tilt = vec3(hash3(vec3(pane, 1.0)), hash3(vec3(pane, 2.0)), hash3(vec3(pane, 3.0))) - 0.5;
	way = normalize(way + tilt * 0.035 + (vec3(noise3(at * 1.3), noise3(at * 1.3 + 4.0), noise3(at * 1.3 + 9.0)) - 0.5) * 0.03);
	float up = way.y;
	float turn = atan(way.x, -way.z);
	vec3 far = way / max(abs(up), 0.12);
	float cloud = layers(vec3(far.xz * 0.9, 2.0) + vec3(TIME * 0.006, 0.0, 0.0));
	vec3 air = mix(sky, sky * vec3(0.6, 0.72, 0.95), smoothstep(0.0, 0.7, up));
	air = mix(air, vec3(1.1, 1.08, 1.05) * max(sky.r, sky.b), smoothstep(0.42, 0.72, cloud) * 0.6);
	for (float i = 0.0; i < 2.0; i++) {
		float top = town(turn, 9.0 - 3.0 * i, 0.16 - 0.05 * i) + 0.02;
		air = mix(air, sky * mix(vec3(0.6, 0.65, 0.74), vec3(0.4, 0.44, 0.54), i), smoothstep(0.012, -0.012, up - top));
	}
	float haze = 0.3 + 0.35 * layers(at * 0.8 + 5.0);
	air = mix(air, sky * 0.92, haze);
	float grime = smoothstep(0.35, 0.8, layers(at * vec3(1.7, 0.6, 1.7)));
	air *= 1.0 - 0.28 * grime;
	air *= 0.93 + 0.14 * hash3(vec3(pane, 5.0));
	ALBEDO = air * power;
}
