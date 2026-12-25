shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform vec3 sky : source_color = vec3(0.9, 0.93, 1.0);
uniform float power = 1.5;
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float up = clamp((at.y - 5.0) / 14.0, 0.0, 1.0);
	ALBEDO = mix(sky * vec3(0.72, 0.74, 0.8), sky, up) * power;
}
