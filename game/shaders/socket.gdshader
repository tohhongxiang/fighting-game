shader_type spatial;
render_mode cull_disabled, fog_disabled;

#include "noise.gdshaderinc"
#include "petrify.gdshaderinc"

uniform vec3 glow : source_color = vec3(1.0, 0.74, 0.18);
uniform float heat = 0.0;
uniform float run = 1.0;
uniform bool pit = false;
varying vec3 own;

void vertex() {
	own = VERTEX;
}

void fragment() {
	float tone = clamp(COLOR.r, 0.0, 1.0);
	if (pit) {
		vec3 look = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz * mat3(MODEL_MATRIX));
		vec3 deep = own + look * 0.35;
		float crack = 1.0 - smoothstep(0.0, 0.045, abs(noise3(deep * 4.6 + 3.0) - 0.5));
		float far = smoothstep(0.85, 0.1, tone);
		float flicker = 0.65 + 0.35 * noise3(vec3(TIME * 9.0, own.x * 0.5, 2.0));
		ALBEDO = mix(vec3(0.004, 0.002, 0.003), vec3(0.09, 0.012, 0.016), smoothstep(0.6, 1.0, tone));
		ROUGHNESS = 0.35;
		SPECULAR = 0.3 * tone;
		EMISSION = glow * (crack * far * (0.5 + 5.0 * heat) + heat * heat * 5.0 * far) * flicker;
	} else {
		if (own.y < mix(1.85, 0.6, run) + 0.1 * noise3(vec3(own.x * 14.0, 0.0, 1.0))) {
			discard;
		}
		float flow = noise3(vec3(own.x * 7.0, own.y * 4.5 + TIME * 0.9, own.z * 3.0));
		ALBEDO = glow * mix(0.35, 0.85, tone);
		METALLIC = 0.55;
		ROUGHNESS = 0.16 + 0.2 * flow;
		EMISSION = glow * glow * (0.25 + 0.9 * smoothstep(0.45, 0.8, flow) * tone + 0.8 * heat);
	}
	float rock = petrified((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y / 17.0, 0.5);
	ALBEDO = mix(ALBEDO, vec3(pit ? 0.03 : 0.3), rock);
	METALLIC *= 1.0 - rock;
	ROUGHNESS = mix(ROUGHNESS, 0.95, rock);
	EMISSION *= 1.0 - rock;
}
