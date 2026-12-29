shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "bank.gdshaderinc"
#if defined(BAKE) || defined(BAKED)
#include "bake.gdshaderinc"
#endif

varying vec2 at;

const vec2 ROAD = vec2(5.0, 15.4);
const vec2 SLAB = vec2(1.9, 1.25);

float swell(vec2 p) {
	return flat_noise(p * 0.13) * 0.65 + flat_noise(p * 0.41 + 4.0) * 0.35;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float far = min(smoothstep(1.0, 1.15, length((at - HUB) / OVAL)), 1.0);
	VERTEX.y += clamp((swell(at) - 0.6) * 0.12, -0.045, 0.012) * (1.0 - far) + far * 0.02 - 2.2 * smoothstep(TIPS, TIPS - 8.0, at.y + 5.0 * (flat_noise(at * 0.22) - 0.5));
#ifdef BAKE
	POSITION = vec4(folded(at) * 2.0 - 1.0, 0.5, 1.0);
#endif
}

vec2 split(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 best = cell;
	float near = 8.0;
	float next = 8.0;
	for (int i = 0; i < 9; i++) {
		vec2 g = vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 r = g + 0.15 + 0.7 * vec2(hash3(vec3(cell + g, 2.0)), hash3(vec3(cell + g, 6.0))) - f;
		float d = length(r);
		if (d < near) {
			next = near;
			near = d;
			best = cell + g;
		} else {
			next = min(next, d);
		}
	}
	return vec2(next - near, hash3(vec3(best, 4.0)));
}

float road(vec2 p) {
	float away = coast(p);
	return step(ROAD.x, away) * step(away, ROAD.y);
}

vec4 slab(vec2 p) {
	vec2 grid = p / SLAB;
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 id = floor(grid);
	vec2 part = (fract(grid) - 0.5) * SLAB;
	vec2 rim = SLAB * 0.5 - abs(part);
	float tone = hash3(vec3(id, 2.0));
	vec2 tilt = vec2(tone, hash3(vec3(id, 5.0))) - 0.5;
	return vec4(0.84 - 0.3 * step(0.84, tone) + dot(part, tilt) * 0.42, min(rim.x, rim.y), tone, 0.0);
}

float hard(vec2 p) {
	if (road(p) > 0.5) {
		float worn = flat_noise(p * 0.27 + 31.0) * 0.8 + flat_noise(p * 1.5) * 0.2;
		return 0.8 - 0.62 * smoothstep(0.66, 0.78, worn) + 0.05 * flat_noise(p * 0.8);
	}
	vec4 stone = slab(p);
	return mix(0.25, stone.x, smoothstep(0.02, 0.09, stone.y));
}

float soil(vec2 p, float cover) {
	return 0.2 + 0.72 * cover + 0.34 * (flat_noise(p * 0.7 + 8.0) - 0.4) + 0.12 * flat_noise(p * 3.1);
}

float level(vec2 p, float cover) {
	return max(hard(p), soil(p, cover));
}

void fragment() {
	if (coast(at) < -0.45 && at.y > HUB.y || abs(at.x) < RADIUS - 0.45 && at.y <= HUB.y) {
		discard;
	}
#ifdef BAKED
	vec2 uv = folded(at);
	vec3 bent = texture(pages[1], uv).rgb;
	vec2 bend = bent.xy * 2.0 - 1.0;
	ALBEDO = texture(pages[0], uv).rgb;
	ROUGHNESS = bent.z;
	SPECULAR = mix(0.55, 0.3, smoothstep(0.1, 0.9, bent.z));
	AO = texture(pages[2], uv).g;
	AO_LIGHT_AFFECT = 0.25;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(bend.x, sqrt(max(1.0 - dot(bend, bend), 0.0)), bend.y));
#else
	float px = max(length(dFdx(at)), length(dFdy(at)));
	float close = 1.0 - smoothstep(0.045, 0.12, px);
	float cover = grown(at);
	float edge = shore(at);
	cover = max(cover, edge * 0.75);
	vec2 p = at;
	if (close > 0.0) {
		vec3 ray = normalize(vec3(at.x, 0.0, at.y) - CAMERA_POSITION_WORLD);
		vec2 slide = ray.xz / max(-ray.y, 0.25) * 0.15 * close / 8.0;
		for (int i = 0; i < 8; i++) {
			if (level(p, cover) >= 1.0 - float(i) / 8.0) {
				break;
			}
			p += slide;
		}
	}
	float stone = hard(p);
	float dirt = soil(p, cover);
	float high = max(stone, dirt);
	float step_ = max(0.06, px);
	vec2 bend = vec2(level(p + vec2(step_, 0.0), cover) - high, level(p + vec2(0.0, step_), cover) - high) / step_ * -0.16;
	float grain = layers(vec3(p, 0.0) * 3.4);
	float fine = mix(0.5, noise3(vec3(p * 21.0, 3.0)), 1.0 - smoothstep(0.02, 0.05, px));
	float broad = swell(p);
	vec3 color;
	float shade = 1.0;
	vec2 warp = p + 0.3 * vec2(flat_noise(p * 2.7), flat_noise(p * 2.7 + 8.0));
	vec2 crack = split(warp * 0.45);
	float vein = (1.0 - smoothstep(0.02, 0.05 + px, crack.x)) * smoothstep(0.42, 0.56, flat_noise(p * 0.55 + 23.0));
	if (road(p) > 0.5) {
		color = mix(vec3(0.17, 0.18, 0.2), vec3(0.26, 0.27, 0.28), broad) * mix(0.72, 1.22, grain) * mix(0.75, 1.25, fine);
		float dash = step(abs(coast(p) - 10.2), 0.17) * step(fract(atan(p.x, p.y - HUB.y) * 6.4), 0.5);
		color = mix(color, vec3(0.62, 0.62, 0.58), dash * smoothstep(0.3, 0.52, flat_noise(p * 2.3) * 0.6 + grain * 0.4) * 0.8);
		color = mix(vec3(0.2, 0.165, 0.13) * mix(0.6, 1.2, grain), color, smoothstep(0.35, 0.6, stone));
	} else {
		vec4 tile = slab(p);
		color = mix(vec3(0.3, 0.31, 0.3), vec3(0.43, 0.42, 0.38), tile.z) * mix(0.72, 1.16, grain) * mix(0.88, 1.12, fine);
		vein *= step(0.6, fract(tile.z * 7.0));
		color *= mix(0.45, 1.0, smoothstep(0.0, 0.07, tile.y));
		color *= 1.0 + 0.25 * (1.0 - smoothstep(0.06, 0.14, tile.y)) * smoothstep(0.05, 0.08, tile.y);
	}
	color *= 1.0 - 0.6 * vein;
	shade -= 0.45 * vein;
	vec2 pebble = split(p * 3.6);
	float round_ = smoothstep(0.04, 0.3, pebble.x);
	float gravel = smoothstep(0.42, 0.62, flat_noise(p * 0.5 + 60.0)) * (1.0 - smoothstep(0.03, 0.09, px));
	vec3 earth = mix(vec3(0.12, 0.093, 0.066), vec3(0.24, 0.195, 0.14), grain) * mix(0.8, 1.2, fine);
	earth = mix(earth, mix(vec3(0.2, 0.19, 0.17), vec3(0.42, 0.39, 0.34), pebble.y) * mix(0.35, 1.05, round_), gravel * step(0.3, pebble.y));
	float lush = smoothstep(0.35, 0.75, cover - edge * 0.7 + 0.25 * (grain - 0.5));
	vec3 grass = mix(vec3(0.075, 0.1, 0.045), vec3(0.235, 0.265, 0.115), clamp(grain * 0.8 + 0.4 * (fine - 0.3), 0.0, 1.0));
	grass = mix(grass, vec3(0.29, 0.26, 0.14), smoothstep(0.55, 0.8, flat_noise(p * 0.33 + 12.0)) * 0.5);
	earth = mix(earth, grass, lush);
	float buried = smoothstep(-0.07, 0.07, dirt - stone + 0.12 * (grain - 0.5));
	color = mix(color, earth, buried);
	bend += slope(vec3(p, 0.0) * mix(3.0, 6.0, buried)).xy * -0.45 * mix(0.7, 1.4, buried) * close;
	float film = smoothstep(0.35, 0.6, layers(vec3(p, 5.0) * 0.21)) * (1.0 - buried);
	color = mix(color, color * vec3(0.72, 0.78, 0.6), film * 0.7);
	float pool = smoothstep(0.06, -0.04, high - 0.3 - 0.45 * smoothstep(0.42, 0.62, flat_noise(p * 0.17 + 40.0)) - 0.25 * edge) * (1.0 - 0.7 * lush);
	float damp = max(max(edge, pool), 0.6 * smoothstep(0.5, 0.75, flat_noise(p * 0.2 + 70.0)));
	color *= mix(1.0, 0.5, damp);
	bend *= 1.0 - smoothstep(0.2, 0.8, pool);
	color = mix(color, vec3(0.05, 0.065, 0.06), pool * 0.55);
	ALBEDO = color;
	AO = shade * mix(0.55, 1.0, smoothstep(0.2, 0.75, high));
	AO_LIGHT_AFFECT = 0.25;
	ROUGHNESS = mix(mix(0.95, 0.5, damp * (1.0 - 0.6 * lush)), 0.08, smoothstep(0.2, 0.9, pool));
	SPECULAR = mix(0.3, 0.55, damp);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(bend.x, 0.0, bend.y));
#ifdef BAKE
	EMISSION = paged(ALBEDO, normalize(vec3(bend.x, 1.0, bend.y)), ROUGHNESS, METALLIC, AO);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
#endif
#endif
}
