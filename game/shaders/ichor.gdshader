shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

uniform vec3 heart;
uniform float reach = 60.0;
uniform float power : hint_range(0.0, 1.0) = 0.0;
varying vec3 spot;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float far = distance(spot, heart);
	float lit = power * (1.0 - smoothstep(reach - 1.5, reach, far));
	float beat = 0.55 + 0.45 * pow(0.5 + 0.5 * sin(far * 0.9 - TIME * 8.0), 2.0);
	ALBEDO = mix(vec3(0.045, 0.016, 0.008), vec3(3.0, 1.9, 0.5) * beat, lit);
}
