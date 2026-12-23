shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5);
uniform float aspect = 1.78;
uniform float seed = 0.0;
uniform float power : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	vec3 shot = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec2 away = (SCREEN_UV - center) * vec2(aspect, 1.0);
	float slice = floor((atan(away.y, away.x) / TAU + 0.5) * 110.0);
	float pick = fract(sin(slice * 78.233 + seed * 37.7) * 43758.5453);
	float streak = step(0.7, pick) * smoothstep(0.3 + pick * 0.25, 0.75 + pick * 0.3, length(away));
	float grey = dot(shot, vec3(0.3, 0.59, 0.11));
	float red = smoothstep(0.05, 0.2, shot.r - max(shot.g * 1.95, shot.b * 1.05));
	vec3 ink = mix(vec3(0.09, 0.08, 0.15), vec3(0.8, 0.8, 0.82), smoothstep(0.12, 0.72, grey));
	vec3 color = mix(mix(ink, vec3(0.09, 0.08, 0.15), streak * 0.7), shot * 1.15, red);
	COLOR = vec4(mix(shot, color, 0.62 * power), 1.0);
}
