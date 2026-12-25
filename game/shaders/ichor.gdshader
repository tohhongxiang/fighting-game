shader_type spatial;
render_mode shadows_disabled, fog_disabled;

#include "noise.gdshaderinc"

global uniform float boss_dire;
uniform vec3 heart;
uniform float reach = 60.0;
uniform float span = 4.0;
uniform float power : hint_range(0.0, 1.0) = 0.0;
varying vec3 spot;
varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX -= NORMAL * 0.05;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = distance(spot, heart);
	float lit = power * (1.0 - smoothstep(reach - 1.5, reach, far)) * (1.0 - 0.85 * smoothstep(span, span * 2.75, far));
	float flow = layers(vec3(at.x, at.y - TIME * 0.9, at.z) * 2.4 + noise3(at * 3.0 + TIME * 0.4));
	float beat = 0.6 + 0.4 * pow(0.5 + 0.5 * sin(far * 0.9 - TIME * mix(8.0, 13.0, boss_dire)), 2.0);
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float seam = 1.0 - smoothstep(0.0, 0.035, abs(flow - 0.5));
	vec3 molten = mix(vec3(0.8, 0.09, 0.01), vec3(2.2, 0.95, 0.14), smoothstep(0.25, 0.75, flow + 0.7 * (core - 0.6)) * beat);
	molten = mix(molten, mix(vec3(0.42, 0.04, 0.004), vec3(2.2, 0.8, 0.12), smoothstep(0.55, 0.95, core * 0.8 + 0.6 * (flow - 0.35))), boss_dire);
	ALBEDO = vec3(0.03, 0.014, 0.01) * (0.6 + 0.8 * flow);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	EMISSION = molten * lit * mix(0.55, 1.0, boss_dire) + vec3(0.7, 0.13, 0.01) * seam * core * (1.0 - lit) * step(far, reach) * (0.4 + 0.6 * beat);
}
