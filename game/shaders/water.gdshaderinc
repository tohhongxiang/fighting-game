#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform float clock = 0.0;

const vec3 EXTINCTION = vec3(0.36, 0.2, 0.18);

vec3 gerstner(vec2 way, float far, float tall, float long, float pace, float steep) {
	float k = TAU / long;
	float turn = k * (far - pace * clock);
	return vec3(way.x * steep * tall * cos(turn), tall * sin(turn), way.y * steep * tall * cos(turn));
}

vec3 chop(vec2 p) {
	vec3 sum = gerstner(vec2(0.8, 0.6), dot(p, vec2(0.8, 0.6)), 0.07, 7.0, 1.5, 0.8);
	sum += gerstner(vec2(-0.5, 0.87), dot(p, vec2(-0.5, 0.87)), 0.05, 4.3, 1.2, 0.8);
	return sum + gerstner(vec2(0.96, -0.28), dot(p, vec2(0.96, -0.28)), 0.03, 2.6, 0.9, 0.7);
}

vec2 cells(vec2 p, float t) {
	vec2 cell = floor(p);
	float near = 9.0;
	float next = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = cell + vec2(float(x), float(y));
			vec2 spot = vec2(hash3(vec3(g, 1.0)), hash3(vec3(g, 5.0)));
			float d = distance(g + 0.5 + 0.42 * sin(t + TAU * spot), p);
			next = min(next, max(d, near));
			near = min(near, d);
		}
	}
	return vec2(near, next - near);
}

float caustic(vec2 p) {
	vec2 bent = p + 0.35 * vec2(sin(p.y * 1.3 + clock), cos(p.x * 1.1 - clock * 0.8));
	float one = 1.0 - smoothstep(0.0, 0.2, cells(bent * 0.62, clock * 1.4).y);
	float two = 1.0 - smoothstep(0.0, 0.26, cells(bent * 0.85 + 4.0, 7.0 - clock * 1.1).y);
	return one * 0.75 + two * 0.45 + one * two * 0.9;
}

float lace(vec2 p, float thick) {
	float torn = noise3(vec3(p * 0.9, clock * 0.35)) * 0.6 + noise3(vec3(p * 2.7, clock * 0.5 + 3.0)) * 0.4;
	vec2 bent = p + 0.5 * vec2(torn, noise3(vec3(p.yx * 1.1, clock * 0.3)));
	float web = 1.0 - smoothstep(0.02, 0.08 + 0.6 * thick * torn, cells(bent * 1.1, clock * 0.5).y);
	float fine = 1.0 - smoothstep(0.02, 0.08 + 0.7 * thick * torn, cells(bent * 2.6 + 7.0, clock * 0.7).y);
	return clamp(max(web, fine * 0.75) * smoothstep(1.0 - thick * 1.25, 1.12 - thick * 0.9, torn + 0.35) + smoothstep(0.75, 1.1, thick + torn * 0.5), 0.0, 1.0);
}

vec3 view_at(vec2 uv, mat4 unproject) {
	vec4 at = unproject * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).r, 1.0);
	return at.xyz / at.w;
}

vec3 beneath(vec2 uv, vec3 surface, vec2 tilt, float bend, float murk_, mat4 unproject, mat4 to_world, out float path, out float deep, out vec3 under) {
	vec3 straight = view_at(uv, unproject);
	vec2 bent = uv + tilt * bend * clamp((surface.z - straight.z) * 0.4, 0.0, 1.0);
	vec3 low = view_at(bent, unproject);
	if (low.z > surface.z) {
		bent = uv;
		low = straight;
	}
	under = (to_world * vec4(low, 1.0)).xyz;
	path = max(surface.z - low.z, 0.0) * length(surface) / max(-surface.z, 0.01);
	deep = max((to_world * vec4(surface, 1.0)).y - under.y, 0.0);
	vec3 scene = textureLod(screen, bent, clamp(path * 0.3 + murk_, 0.0, 3.2)).rgb;
	float light = caustic(under.xz + under.y * vec2(0.35, 0.2)) * exp(-deep * 0.22) * smoothstep(0.02, 0.3, deep);
	return scene * (1.0 - 0.25 * smoothstep(0.0, 0.2, deep) + light * 1.1);
}
