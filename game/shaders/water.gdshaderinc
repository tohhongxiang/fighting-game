#include "noise.gdshaderinc"

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D mirror : repeat_disable, filter_linear, hint_default_black;
uniform sampler2D chop_map : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
uniform sampler2D web_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float clock = 0.0;
global uniform vec4 mirror_rect;

const vec3 EXTINCTION = vec3(0.13, 0.034, 0.03);
const vec3 SHALLOW = vec3(0.06, 0.18, 0.17);
const vec3 DEEP = vec3(0.015, 0.062, 0.078);
const vec4 WAVES[6] = {vec4(0.8, 0.6, 0.055, 8.5), vec4(-0.5, 0.87, 0.045, 5.6), vec4(0.96, -0.28, 0.035, 3.7), vec4(-0.9, -0.44, 0.022, 2.4), vec4(0.2, 0.98, 0.016, 1.65), vec4(0.6, -0.8, 0.011, 1.1)};

vec3 chop(vec2 p, out vec3 right, out vec3 back) {
	vec3 sum = vec3(0.0);
	right = vec3(1.0, 0.0, 0.0);
	back = vec3(0.0, 0.0, 1.0);
	for (int i = 0; i < 6; i++) {
		vec2 way = WAVES[i].xy;
		float k = TAU / WAVES[i].w;
		float turn = k * dot(way, p) - sqrt(9.8 * k) * 0.55 * clock;
		float lift = WAVES[i].z;
		float s = sin(turn);
		float c = cos(turn);
		sum += lift * vec3(way.x * c, s, way.y * c);
		right += lift * k * vec3(-way.x * way.x * s, way.x * c, -way.x * way.y * s);
		back += lift * k * vec3(-way.x * way.y * s, way.y * c, -way.y * way.y * s);
	}
	return sum;
}

vec2 grain(vec2 p, vec2 flow) {
	float a = fract(clock * 0.45);
	float b = fract(clock * 0.45 + 0.5);
	vec2 one = texture(chop_map, (p - flow * a) * 0.11).xy + texture(chop_map, (p - flow * a) * 0.27 + 0.3 + clock * 0.013).xy + texture(chop_map, p * 0.83 - clock * 0.05).xy;
	vec2 two = texture(chop_map, (p - flow * b) * 0.11 + 0.43).xy + texture(chop_map, (p - flow * b) * 0.27 + 0.8 + clock * 0.013).xy + texture(chop_map, p * 0.83 - clock * 0.05).xy;
	return mix(one, two, abs(1.0 - 2.0 * a)) - 1.5;
}

float web(vec2 p) {
	return texture(web_map, p).r;
}

float caustic(vec2 p) {
	vec2 bent = p + 0.25 * vec2(sin(p.y * 0.9 + clock * 1.1), cos(p.x * 0.8 - clock * 0.9));
	float one = 1.0 - web(bent * 0.095 + clock * vec2(0.011, 0.007));
	float two = 1.0 - web(bent * vec2(-0.081, 0.081) + 0.37 - clock * vec2(0.009, -0.012));
	float line = min(one, two);
	return smoothstep(0.55, 1.0, line) * 0.8 + pow(line, 14.0) * 3.0;
}

float lather(vec2 p, vec2 flow, float thick) {
	float a = fract(clock * 0.3);
	float b = fract(clock * 0.3 + 0.5);
	float one = web((p - flow * a) * 0.13) * 0.62 + web((p - flow * a) * 0.41 + 0.2) * 0.38;
	float two = web((p - flow * b) * 0.13 + 0.61) * 0.62 + web((p - flow * b) * 0.41 + 0.7) * 0.38;
	float lace = 1.0 - min(1.7 * mix(one, two, abs(1.0 - 2.0 * a)), 1.0);
	return smoothstep(1.0 - thick * 0.85, 1.1 - thick * 0.6, lace) * (0.62 + 0.5 * lace) * smoothstep(0.0, 0.12, thick);
}

vec3 mirrored(vec2 at, vec2 tilt) {
	vec2 uv = (at - mirror_rect.xy) / mirror_rect.zw + 0.5;
	vec2 bent = clamp(uv + tilt * 6.0 / mirror_rect.zw, vec2(0.004), vec2(0.996));
	vec2 at_ = vec2(1.0 - bent.x, bent.y);
	vec4 e = vec4(1.0, 1.0, -1.0, 0.0) / vec2(textureSize(mirror, 0)).xyxy;
	vec3 soft = texture(mirror, at_ + e.xy).rgb + texture(mirror, at_ - e.xy).rgb + texture(mirror, at_ + e.zy).rgb + texture(mirror, at_ - e.zy).rgb;
	return min(soft * 0.25, vec3(3.0));
}

float fresnel(vec3 normal, vec3 view) {
	return 0.06 + 0.94 * pow(1.0 - clamp(dot(normal, view), 0.0, 1.0), 3.6);
}

vec3 view_at(vec2 uv, mat4 unproject) {
	vec4 at = unproject * vec4(uv * 2.0 - 1.0, texture(depth_map, uv).r, 1.0);
	return at.xyz / at.w;
}

vec3 beneath(vec2 uv, vec3 surface, vec2 tilt, float bend, float blur, mat4 unproject, mat4 to_world, out float path, out float deep, out vec3 under) {
	vec3 straight = view_at(uv, unproject);
	vec2 bent = uv + tilt * bend * clamp((surface.z - straight.z) * 0.35, 0.0, 1.0);
	vec3 low = view_at(bent, unproject);
	if (low.z > surface.z) {
		bent = uv;
		low = straight;
	}
	under = (to_world * vec4(low, 1.0)).xyz;
	path = max(surface.z - low.z, 0.0) * length(surface) / max(-surface.z, 0.01);
	deep = max((to_world * vec4(surface, 1.0)).y - under.y, 0.0);
	return textureLod(screen, bent, clamp(path * 0.12 + blur, 0.0, 3.0)).rgb;
}
