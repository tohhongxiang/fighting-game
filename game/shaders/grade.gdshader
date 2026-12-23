shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap;
uniform float drain : hint_range(0.0, 1.0) = 0.0;
uniform float wet : hint_range(0.0, 1.0) = 0.0;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

vec3 drops(vec2 uv, float count) {
	vec2 p = uv * vec2(count * 1.78, count);
	vec2 cell = floor(p);
	vec2 luck = hash(cell + count);
	float size = 0.26 * luck.y * step(0.7, luck.x) * smoothstep(0.0, 0.6, wet);
	vec2 gap = fract(p) - 0.5 - vec2(luck.x - 0.85, 0.5 * wet - 0.25) * 2.0 * (0.48 - size * 1.25);
	float inside = 1.0 - smoothstep(size * 0.55, size + 0.001, length(gap * vec2(1.0, 0.8)));
	return vec3(gap * inside, inside);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 big = drops(uv, 7.0);
	vec3 small = drops(uv + 0.37, 17.0);
	vec2 bend = -(big.xy * 0.05 + small.xy * 0.03);
	uv += bend + vec2(sin(uv.y * 26.0 + wet * 19.0), cos(uv.x * 21.0 + wet * 15.0)) * 0.0035 * wet * wet;
	vec3 shot = textureLod(screen, uv, 0.9 * wet * wet * (1.0 - max(big.z, small.z))).rgb;
	shot += (big.z * smoothstep(0.02, 0.2, -big.x - big.y) + small.z * 0.08) * 0.1 * wet;
	float grey = dot(shot, vec3(0.3, 0.59, 0.11));
	float red = smoothstep(0.05, 0.2, shot.r - max(shot.g * 1.95, shot.b * 1.05));
	vec3 cold = vec3(grey) * vec3(0.62, 0.66, 0.8);
	vec3 pale = mix(cold, shot, red);
	float edge = smoothstep(0.35, 0.95, length((SCREEN_UV - 0.5) * vec2(1.3, 1.0)) * 1.25);
	COLOR = vec4(mix(shot, pale * (1.0 - 0.75 * edge), drain), 1.0);
}
