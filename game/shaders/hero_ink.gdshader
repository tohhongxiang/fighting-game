shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;

uniform bool sheet = false;
uniform vec3 ink : source_color = vec3(0.05, 0.04, 0.1);

void vertex() {
	float far = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * clamp(far * 0.0008, 0.008, 0.03) * COLOR.a;
}

void fragment() {
	if (sheet) {
		discard;
	}
	ALBEDO = ink;
}
