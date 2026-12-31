shader_type canvas_item;

uniform float power : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 off = (SCREEN_UV - 0.5) * vec2(1.0, 0.9);
	float edge = smoothstep(0.02, 0.4, dot(off, off) * 1.35);
	COLOR = vec4(vec3(0.86, 0.02, 0.06) * mix(1.0, 0.7, edge), power * mix(0.1, 0.7, edge));
}
