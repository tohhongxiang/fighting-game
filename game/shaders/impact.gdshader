shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5);
uniform float aspect = 1.78;
uniform float seed = 0.0;
uniform bool inverted = false;

void fragment() {
	vec3 shot = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec2 away = (SCREEN_UV - center) * vec2(aspect, 1.0);
	float slice = floor((atan(away.y, away.x) / TAU + 0.5) * 110.0);
	float pick = fract(sin(slice * 78.233 + seed * 37.7) * 43758.5453);
	float streak = step(0.62, pick) * smoothstep(0.22 + pick * 0.25, 0.42 + pick * 0.3, length(away));
	float ink = max(step(dot(shot, vec3(0.3, 0.59, 0.11)), 0.46), streak);
	vec3 paper = vec3(0.94, 0.94, 0.9);
	vec3 dark = vec3(0.07, 0.06, 0.12);
	vec3 color = mix(paper, dark, inverted ? 1.0 - ink : ink);
	if (shot.r > 0.3 && shot.r > shot.g * 1.45 && shot.r > shot.b * 1.3 && shot.b > shot.g * 0.85) {
		color = vec3(0.85, 0.07, 0.18);
	}
	COLOR = vec4(color, 1.0);
}
