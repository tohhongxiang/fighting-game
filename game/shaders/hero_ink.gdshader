shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform bool sheet = false;
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.1);
uniform vec3 pale : source_color = vec3(0.98, 0.93, 0.9);
varying float far;

void vertex() {
	far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * clamp(far * 0.00075, 0.008, 0.03) * COLOR.a;
}

void fragment() {
	if (sheet) {
		discard;
	}
	ALBEDO = mix(ink, pale, smoothstep(12.0, 20.0, far));
}
