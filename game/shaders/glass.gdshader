shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, fog_disabled, shadows_disabled;

#include "noise.gdshaderinc"
#include "crack.gdshaderinc"

const vec3 BODY = vec3(0.86, 0.96, 0.93);
const vec3 EDGE = vec3(0.16, 0.86, 0.62);
const vec3 GOLD = vec3(1.0, 0.72, 0.24);

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D mirror : repeat_disable, filter_linear;
uniform float seen = 0.0;
uniform float shine = 0.0;
uniform float silver = 0.0;
varying vec3 own;
varying vec3 face;

void vertex() {
	own = VERTEX;
	face = NORMAL;
}

void fragment() {
	vec2 p = own.xy;
	vec2 rim = HALF - abs(p);
	float border = min(rim.x, rim.y);
	float px = max(length(fwidth(p)) * 0.7, 0.0005);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	if (abs(face.z) < 0.5) {
		float ripple = noise3(vec3(own.x * 2.3 + own.y * 1.9, own.z * 30.0, seed));
		ALBEDO = EDGE * 0.12;
		ROUGHNESS = 0.18;
		EMISSION = mix(EDGE * (0.35 + 0.65 * ripple), GOLD * 2.6, shine);
		ALPHA = 0.92;
	} else {
		vec3 web = wear > 0.0 ? broken(p, px) : vec3(0.0);
		vec2 wave = (vec2(noise3(vec3(p * 0.55, 2.0 + seed)), noise3(vec3(p * 0.55, 6.0 + seed))) - 0.5);
		vec2 roll = sign(p) * (1.0 - smoothstep(0.0, 0.09, rim));
		vec2 tilt = wave * 0.022 + web.xy * 0.16 + roll * 0.35;
		vec3 plain = normalize(NORMAL);
		vec3 n = normalize(NORMAL + TANGENT * tilt.x * sign(face.z) + BINORMAL * tilt.y);
		float cosine = clamp(dot(n, VIEW), 0.0, 1.0);

		vec2 streak = vec2(p.x * 3.1, p.y * 0.35);
		float dust = smoothstep(0.5, 0.9, layers(vec3(streak, seed + 3.0))) * 0.3;
		dust += 0.45 * smoothstep(0.4, 0.0, border) * layers(vec3(p * 2.6, seed));
		dust += 0.45 * smoothstep(0.8, 0.0, p.y + HALF.y) * layers(vec3(p * vec2(1.3, 3.0), 4.0));
		vec2 palm = p * 1.15 + vec2(seed, 0.0);
		vec2 home = floor(palm) + 0.5 + 0.5 * (vec2(hash3(vec3(floor(palm), 1.0)), hash3(vec3(floor(palm), 2.0))) - 0.5);
		float touch = 0.0;
		if (px < 0.006) {
			for (int i = 0; i < 4; i++) {
				vec2 tip = (palm - home) / 1.15 - vec2(0.045 * float(i) - 0.07, 0.03 * sin(float(i) * 1.6 + 0.4));
				float d = length(tip * vec2(1.35, 1.0));
				touch = max(touch, smoothstep(0.034, 0.012, d) * (0.6 + 0.4 * sin(d * 700.0 + noise3(vec3(tip * 90.0, 1.0)) * 5.0)));
			}
			touch *= step(0.62, hash3(vec3(floor(palm), 5.0))) * step(abs(p.y + 0.7), 1.0);
		}
		float hair = 0.0;
		for (int i = 0; i < 2; i++) {
			float turn = 0.5 + 1.7 * float(i) + seed;
			vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p * vec2(0.55, 7.0);
			q.y += 0.7 * sin(q.x * 1.3);
			hair = max(hair, step(0.86, hash3(vec3(floor(q), 3.0))) * line(abs(fract(q.y) - 0.5) / 7.0, 0.0012, max(fwidth(q.y) / 7.0, 0.001)) * smoothstep(0.5, 0.2, abs(fract(q.x) - 0.5)));
		}

		float glance = 0.05 + 0.95 * pow(1.0 - cosine, 5.0);
		float turned = mix(clamp(0.12 + glance, 0.0, 1.0) * (1.0 - 0.5 * dust), 0.9, silver);
		vec2 bend = (n.xy - plain.xy) * vec2(1.0, -1.0) * 0.2;
		vec2 bent = clamp(SCREEN_UV - bend, vec2(0.001), vec2(0.999));
		if (textureLod(depths, bent, 0.0).r > FRAGCOORD.z + 0.00001) {
			bent = SCREEN_UV;
		}
		vec3 straight = textureLod(screen, SCREEN_UV, 0.0).rgb;
		vec2 fan = bend * 0.16;
		float blur = 1.6 * dust;
		vec3 through = vec3(textureLod(screen, bent + fan, blur).r, textureLod(screen, bent, blur).g, textureLod(screen, bent - fan, blur).b);
		vec3 tint = pow(BODY, vec3(1.0 / max(cosine, 0.45)));
		float keep = 0.94 * (1.0 - turned) * (1.0 - 0.45 * dust) * (1.0 - 0.7 * web.z) * tint.r;

		vec2 glass_uv = vec2(0.5 - sign(face.z) * p.x / HALF.x * 0.5, 0.5 - p.y / HALF.y * 0.5);
		vec2 off = vec2(tilt.x * sign(face.z), tilt.y) * vec2(-0.55, -0.7);
		vec3 image = textureLod(mirror, clamp(glass_uv + off, vec2(0.002), vec2(0.998)), 0.0).rgb;

		float glow = shine * (exp(-dot(p - mark, p - mark) * 0.55) * 1.3 + exp(-border * 7.0) * 1.1 + 0.9 * web.z);
		EMISSION = (max(through - straight, -0.97 * straight) + through * (tint / tint.r - 1.0)) * keep;
		EMISSION += image * vec3(0.94, 1.0, 0.98) * turned * seen * mix(0.75, 1.5, clamp((max(image.r, max(image.g, image.b)) - min(image.r, min(image.g, image.b))) * 1.5, 0.0, 1.0));
		EMISSION += EDGE * (0.28 * exp(-border * 16.0) + 0.05 * exp(-border * 2.2));
		EMISSION += vec3(0.75, 0.95, 0.92) * web.z * 0.55 + vec3(0.4, 0.5, 0.5) * hair * 0.35;
		EMISSION += GOLD * glow;
		ALBEDO = vec3(0.62, 0.62, 0.58) * clamp(0.13 * dust + 0.12 * touch + 0.6 * web.z + 0.25 * hair, 0.0, 1.0);
		ROUGHNESS = 0.04 + 0.35 * dust;
		SPECULAR = mix(0.95, 0.0, seen);
		NORMAL = n;
		ALPHA = clamp(1.0 - keep, 0.0, 1.0);
	}
}

void light() {
	vec3 h = normalize(LIGHT + VIEW);
	DIFFUSE_LIGHT += (0.35 + 0.65 * clamp(dot(NORMAL, LIGHT), 0.0, 1.0)) * ATTENUATION * LIGHT_COLOR / PI;
	float hit = clamp(dot(NORMAL, h), 0.0, 1.0);
	SPECULAR_LIGHT += (3.0 * pow(hit, 900.0) + 0.05 * pow(hit, 60.0)) * ATTENUATION * LIGHT_COLOR;
}
