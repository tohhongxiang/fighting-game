shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5);
uniform vec2 way = vec2(0.0);
uniform vec2 hero = vec2(0.5);
uniform float aspect = 1.78;
uniform float seed = 0.0;
uniform float blood = 0.0;
uniform float power : hint_range(0.0, 1.0) = 1.0;

float luma(vec2 uv) {
	return dot(textureLod(screen, uv, 0.0).rgb, vec3(0.3, 0.59, 0.11));
}

float wedges(vec2 away, float count, float share, float start) {
	float slice = (atan(away.y, away.x) / TAU + 0.5) * count;
	float pick = fract(sin(floor(slice) * 78.233 + seed * 37.7) * 43758.5453);
	float far = length(away) - start - pick * 0.22;
	float side = abs(fract(slice) - 0.5) * 2.0;
	return step(1.0 - share, pick) * smoothstep(0.0, 0.03, far) * (1.0 - smoothstep(far * 1.5, far * 1.5 + 0.18, side));
}

void fragment() {
	vec3 shot = textureLod(screen, SCREEN_UV, 0.0).rgb;
	vec2 away = (SCREEN_UV - center) * vec2(aspect, 1.0);
	float far = length(away);
	float along = length(way) > 0.01 ? abs(dot(normalize(away + 0.0001), normalize(way))) : 0.75;
	float streak = max(wedges(away, 96.0, 0.34, 0.24), wedges(away, 210.0, 0.24, 0.36)) * smoothstep(0.35, 0.95, along);
	vec2 step_ = SCREEN_PIXEL_SIZE * 1.6;
	vec2 slope = vec2(luma(SCREEN_UV + vec2(step_.x, 0.0)) - luma(SCREEN_UV - vec2(step_.x, 0.0)), luma(SCREEN_UV + vec2(0.0, step_.y)) - luma(SCREEN_UV - vec2(0.0, step_.y)));
	float edge = smoothstep(0.1, 0.34, length(slope));
	float grey = dot(shot, vec3(0.3, 0.59, 0.11));
	float red = smoothstep(0.05, 0.2, shot.r - max(shot.g * 1.95, shot.b * 1.05));
	vec3 paper = mix(vec3(grey), shot, 0.5 + 0.5 * red) * mix(1.12, 0.92, smoothstep(0.15, 0.9, far));
	paper = mix(paper, paper * paper * (3.0 - 2.0 * paper), 0.7);
	vec3 ink = vec3(0.07, 0.06, 0.11);
	vec3 color = mix(paper, ink, max(edge * 0.6 * (1.0 - red), streak * 0.6));
	color = mix(color, mix(vec3(0.16, 0.0, 0.03), vec3(1.0, 0.24, 0.2), smoothstep(0.08, 0.75, dot(color, vec3(0.3, 0.59, 0.11)))), 0.5 * blood);
	float clear = smoothstep(0.07, 0.16, length((SCREEN_UV - hero) * vec2(aspect, 1.0)));
	COLOR = vec4(mix(shot, color, power * clear), 1.0);
}
