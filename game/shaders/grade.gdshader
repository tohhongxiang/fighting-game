shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float drain : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec3 shot = textureLod(screen, SCREEN_UV, 0.0).rgb;
	float grey = dot(shot, vec3(0.3, 0.59, 0.11));
	float red = smoothstep(0.05, 0.2, shot.r - max(shot.g * 1.95, shot.b * 1.05));
	vec3 cold = vec3(grey) * vec3(0.62, 0.66, 0.8);
	vec3 pale = mix(cold, shot, red);
	float edge = smoothstep(0.35, 0.95, length((SCREEN_UV - 0.5) * vec2(1.3, 1.0)) * 1.25);
	COLOR = vec4(mix(shot, pale * (1.0 - 0.75 * edge), drain), 1.0);
}
