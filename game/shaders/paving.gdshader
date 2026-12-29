shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"
#include "grain.gdshaderinc"
#include "caustic.gdshaderinc"
#if defined(BAKE) || defined(BAKED)
#include "bake.gdshaderinc"
#endif

const vec2 SLAB = vec2(3.4, 2.2);
const vec3 GLASS_TINT = vec3(0.62, 0.9, 0.84);
const float WALL = 30.0;
const vec2 SNAKE[36] = {vec2(0.0, -6.0), vec2(3.9, -5.4), vec2(7.0, -3.9), vec2(9.1, -1.7), vec2(10.1, 1.0), vec2(10.1, 3.8), vec2(8.7, 6.6), vec2(6.0, 9.0), vec2(2.5, 10.2), vec2(-0.8, 10.4), vec2(-4.0, 9.7), vec2(-6.6, 8.3), vec2(-8.7, 6.3), vec2(-9.8, 3.9), vec2(-10.0, 1.0), vec2(-10.2, -1.6), vec2(-11.6, -3.3), vec2(-13.7, -4.1), vec2(-16.1, -4.0), vec2(-18.6, -2.9), vec2(-20.7, -0.9), vec2(-22.0, 2.0), vec2(-22.0, 6.2), vec2(-20.6, 10.1), vec2(-17.8, 13.6), vec2(-14.0, 16.5), vec2(-9.2, 18.6), vec2(-3.8, 19.8), vec2(2.0, 20.0), vec2(6.9, 19.2), vec2(11.3, 17.7), vec2(15.1, 15.6), vec2(18.3, 13.0), vec2(20.9, 9.8), vec2(22.8, 6.1), vec2(24.0, 2.0)};

uniform sampler2D web_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 panes[8];
varying vec3 at;
varying float inland;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	inland = COLOR.r * 8.0;
	float quiet = 1.0 - smoothstep(0.0, 2.0, inland);
	VERTEX.y -= mix(0.03, 0.09, min(quiet, 1.0)) * noise3(vec3(at.xz * 0.21, 3.0));
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef BAKE
	POSITION = vec4(folded(at.xz) * 2.0 - 1.0, 0.5, 1.0);
#endif
}

vec3 snake(vec2 p) {
	vec3 best = vec3(1e3, 0.0, 0.0);
	float gone = 0.0;
	for (int i = 0; i < 35; i++) {
		vec2 way = SNAKE[i + 1] - SNAKE[i];
		float size = length(way);
		way /= size;
		vec2 off = p - SNAKE[i];
		float u = clamp(dot(off, way), 0.0, size);
		float far = length(off - way * u);
		if (far < abs(best.x)) {
			best = vec3(far * sign(way.x * off.y - way.y * off.x), gone + u, 0.0);
		}
		gone += size;
	}
	best.z = best.y / gone;
	return best;
}

float joint(vec2 p, out vec2 id, out vec2 lean) {
	vec2 cell = p / SLAB;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	id = floor(cell);
	vec2 part = (fract(cell) - 0.5) * SLAB;
	vec2 edge = SLAB * 0.5 - abs(part);
	lean = sign(part) * (1.0 - smoothstep(0.03, 0.11, edge));
	return min(edge.x, edge.y);
}

void fragment() {
#ifdef BAKED
	vec2 uv = folded(at.xz);
	vec3 bent = texture(pages[1], uv).rgb;
	vec3 kind = texture(pages[2], uv).rgb;
	vec2 bend = bent.xy * 2.0 - 1.0;
	ALBEDO = texture(pages[0], uv).rgb;
	METALLIC = kind.r;
	ROUGHNESS = bent.z;
	SPECULAR = mix(0.7, 0.45, smoothstep(0.05, 0.3, bent.z));
	AO = kind.g;
	AO_LIGHT_AFFECT = 0.4;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(bend.x, sqrt(max(1.0 - dot(bend, bend), 0.0)), bend.y));
#else
	vec3 look = normalize(at - CAMERA_POSITION_WORLD);
	vec2 px = max(fwidth(at.xz), vec2(0.001));
	float far = length(px);
	float close = 1.0 - smoothstep(0.03, 0.12, far);
	vec2 id;
	vec2 low_id;
	vec2 lean;
	vec2 low_lean;
	float ragged = 0.05 * (fbm(at.xz * 3.1) - 0.5);
	float gap = joint(at.xz, id, lean) + ragged;
	float sunk = joint(at.xz + look.xz / max(-look.y, 0.2) * 0.07 * close, low_id, low_lean) + ragged;
	float own = hash3(vec3(id, 2.0));
	float own_b = hash3(vec3(id, 9.0));
	float wide = 0.032 + 0.03 * own_b;
	float open = 1.0 - smoothstep(wide, wide + max(far, 0.02), gap);
	float floor_ = 1.0 - smoothstep(wide, wide + max(far, 0.02), sunk);
	float lip = clamp(open - floor_, 0.0, 1.0);

	float broad = fbm(at.xz * 0.11);
	float mid = fbm(at.zx * 0.62 + own * 40.0);
	float speck = fbm(at.xz * 11.0);
	float tuft = fbm(at.zx * 6.1);
	float stain = fbm(at.xz * 0.17 + 14.0);
	float shade = fbm(at.zx * 0.13 + 25.0);
	float hollow = fbm(at.xz * 0.105 + vec2(1.7, 4.2));

	vec3 granite = mix(vec3(0.27, 0.29, 0.325), vec3(0.4, 0.405, 0.4), own) * mix(0.8, 1.16, mid);
	granite *= 1.0 + 0.5 * (speck - 0.5);
	vec3 travertine = mix(vec3(0.44, 0.39, 0.32), vec3(0.35, 0.305, 0.25), fbm(at.xz * vec2(0.7, 5.0) + own * 9.0)) * mix(0.84, 1.1, mid);
	vec3 slab = mix(granite, travertine, step(0.86, own_b));
	vec3 basalt = vec3(0.12, 0.13, 0.15) * mix(0.8, 1.3, mid);
	vec3 coil = snake(at.xz);
	float girth = 1.35 * smoothstep(1.0, 0.62, coil.z) * smoothstep(-0.02, 0.1, coil.z) + 0.55 * exp(-pow((coil.z - 0.022) / 0.018, 2.0)) + 0.05;
	float body = 1.0 - smoothstep(girth - max(far, 0.02), girth, abs(coil.x));
	vec2 grid = vec2(coil.y * 1.25, coil.x / girth * 2.5);
	grid.x += 0.5 * mod(floor(grid.y), 2.0);
	vec2 piece = fract(grid) - 0.5;
	float tile = hash3(vec3(floor(grid), 5.0));
	float seam = smoothstep(0.32, 0.46, length(piece * vec2(0.9, 1.0))) * close;
	float spine = step(abs(coil.x), 0.2 * girth) * step(0.5, fract(coil.y * 0.42));
	vec3 scale_ = mix(vec3(0.012, 0.045, 0.034), vec3(0.03, 0.085, 0.05), tile);
	scale_ = mix(scale_, vec3(0.26, 0.17, 0.06), spine * 0.75) * (1.0 - 0.6 * seam);
	slab = mix(slab, scale_, body * 0.94);
	float band = step(abs(inland - 0.7), 0.42) * step(0.02, inland);
	float line = min(abs(abs(coil.x) - girth - 0.06) * 0.6, min(abs(inland - 0.2), abs(inland - 1.2)));
	float brass = clamp((0.045 - line) / far + 0.5, 0.0, 1.0) * min(1.0, 0.09 / far);
	slab = mix(slab, basalt, band * 0.82);

	slab *= mix(0.74, 1.12, smoothstep(0.32, 0.62, stain)) * mix(0.8, 1.12, broad);
	slab = mix(slab, slab * vec3(1.02, 0.8, 0.58), 0.6 * smoothstep(0.62, 0.78, fbm(at.xz * vec2(0.5, 0.33) + 31.0)));
	float crack = (1.0 - smoothstep(0.012, 0.03 + far * 0.6, texture(web_map, at.xz * 0.043 + own * 0.31).r)) * smoothstep(0.55, 0.62, hollow * 0.4 + stain * 0.6 + 0.12 * (own - 0.5));
	float chip = smoothstep(0.62, 0.7, fbm(at.xz * 2.4 + 21.0)) * (1.0 - smoothstep(0.05, 0.22, gap));

	shade = smoothstep(0.42, 0.62, shade + 0.18 * smoothstep(3.0, 0.0, inland));
	float moss = shade * smoothstep(0.02, -0.06, gap - 0.1 - 0.16 * shade * tuft);
	moss = max(moss, shade * smoothstep(0.6, 0.7, fbm(at.zx * 1.1 + 17.0)) * smoothstep(0.35, 0.6, tuft));

	float damp = smoothstep(0.52, 0.6, hollow + 0.05 * open + 0.03 * mid);
	float pool = smoothstep(0.6, 0.63, hollow + 0.05 * open + 0.02 * (own - 0.5) + 0.01 * mid) * (1.0 - moss);

	vec3 color = slab * (1.0 + 0.2 * chip);
	color *= 1.0 - 0.6 * crack * (1.0 - pool * 0.5);
	color = mix(color, vec3(0.1, 0.095, 0.085) * mix(0.7, 1.3, tuft), max(open, floor_) * mix(0.75, 1.0, close));
	color = mix(color, vec3(0.34, 0.33, 0.3), lip * 0.5);
	color = mix(color, mix(vec3(0.05, 0.075, 0.025), vec3(0.17, 0.2, 0.06), tuft), moss * 0.92);
	color = mix(color, vec3(0.62, 0.43, 0.2), brass * 0.85 * (1.0 - moss));
	color *= mix(1.0, 0.52, damp);
	ALBEDO = color;
	METALLIC = brass * 0.75 * (1.0 - moss);
	float polish = mix(0.5, 0.78, own_b) + 0.2 * (speck - 0.5) * close - 0.12 * smoothstep(0.32, 0.62, stain);
	ROUGHNESS = mix(mix(polish, 0.95, max(moss, open)), 0.3, damp * (1.0 - moss));
	ROUGHNESS = mix(ROUGHNESS, 0.05, pool);
	ROUGHNESS = mix(ROUGHNESS, 0.35, brass);
	SPECULAR = mix(0.45, 0.7, pool);
	AO = 1.0 - 0.55 * max(open, floor_) * close;
	AO_LIGHT_AFFECT = 0.4;

	vec3 bend = vec3(-lean.x, 0.0, -lean.y) * 0.55 * (1.0 - open);
	bend += vec3(own - 0.5, 0.0, own_b - 0.5) * 0.05;
	vec2 dip = vec2(fbm((at.xz + vec2(0.05, 0.0)) * 3.3), fbm((at.xz + vec2(0.0, 0.05)) * 3.3)) - fbm(at.xz * 3.3);
	bend += vec3(-dip.x, 0.0, -dip.y) * mix(0.8, 3.0, max(moss, chip));
	bend = mix(bend * close, vec3(0.0), pool);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.0, 1.0, 0.0) + bend), 0.0)).xyz);
#ifdef BAKE
	EMISSION = paged(ALBEDO, normalize(vec3(0.0, 1.0, 0.0) + bend), ROUGHNESS, METALLIC, AO);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
#endif
#endif
}

float window(vec2 q, vec2 size, float soft) {
	vec2 edge = size - abs(q);
	return smoothstep(-soft, soft, edge.x) * smoothstep(-soft, soft, edge.y);
}

void light() {
	vec3 gleam = vec3(1.0);
	if (LIGHT_IS_DIRECTIONAL) {
		vec3 sun = (INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz;
		for (int i = 0; i < 8; i++) {
			vec4 pane = panes[i];
			if (pane.w <= 0.0) {
				continue;
			}
			vec3 n = vec3(sin(pane.z), 0.0, cos(pane.z));
			vec3 a = vec3(n.z, 0.0, -n.x);
			vec3 off = vec3(pane.x - at.x, 2.85 - at.y, pane.y - at.z);
			float side = dot(sun, n);
			float t = dot(off, n) / side;
			vec3 q = sun * abs(t) - off;
			vec2 uv = vec2(dot(q, a), q.y);
			if (t > 0.0) {
				float soft = 0.05 + 0.025 * t;
				float inside = window(uv, vec2(2.86, 2.25), soft) * pane.w;
				vec2 rim = vec2(2.86, 2.25) - abs(uv);
				if (inside <= 0.0) {
					continue;
				}
				vec4 bands = min(rim.x, rim.y) - vec4(0.12, 0.3, 0.38, 0.46);
				bands = exp(-bands * bands * vec4(60.0, 90.0, 90.0, 90.0));
				float web = caustic(uv * vec2(0.42, 0.3) + pane.xy, TIME * 0.25);
				gleam *= mix(vec3(1.0), GLASS_TINT * (0.42 + 3.2 * web) + vec3(0.25, 0.9, 0.7) * bands.x + 0.8 * bands.yzw, inside);
			} else {
				vec3 back = sun - 2.0 * side * n;
				q = back * abs(t) - off;
				uv = vec2(dot(q, a), q.y);
				float inside = window(uv, vec2(2.8, 2.2), 0.1 + 0.05 * abs(t)) * pane.w * smoothstep(16.0, 4.0, abs(t));
				if (inside <= 0.0) {
					continue;
				}
				gleam += inside * vec3(0.8, 0.95, 0.9) * (0.25 + 1.6 * caustic(uv * vec2(0.36, 0.22) + pane.yx, TIME * 0.25));
			}
		}
		float t = (WALL * -sign(sun.x) - at.x) / -sun.x;
		vec3 q = at + vec3(-sun.x, sun.y, sun.z) * t;
		vec2 cell = vec2(q.z / 3.1, q.y / 4.4);
		vec2 id = floor(cell);
		float who = hash3(vec3(id, 4.0));
		vec2 part = fract(cell) - 0.5 + 0.12 * vec2(sin(cell.y * 5.0 + who * 9.0), sin(cell.x * 4.0 + who * 7.0));
		float glint = step(0.66, who) * window(part, vec2(0.36, 0.38), 0.16) * smoothstep(34.0, 26.0, q.y) * smoothstep(60.0, 20.0, t);
		gleam += vec3(1.0, 0.95, 0.85) * glint * 0.4 * (0.4 + caustic(cell * 1.3, 0.0));
	}
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI * gleam * (1.0 - METALLIC);
	vec3 h = normalize(LIGHT + VIEW);
	float a2 = pow(max(ROUGHNESS, 0.2), 4.0);
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float d = a2 / (PI * pow(nh * nh * (a2 - 1.0) + 1.0, 2.0));
	float k = ROUGHNESS * 0.5 + 0.05;
	float nv = clamp(dot(NORMAL, VIEW), 0.02, 1.0);
	float shape = 0.25 / ((lit * (1.0 - k) + k) * (nv * (1.0 - k) + k));
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 f = f0 + (1.0 - f0) * pow(1.0 - clamp(dot(LIGHT, h), 0.0, 1.0), 5.0);
	SPECULAR_LIGHT += min(d * shape, 24.0) * f * lit * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT;
}
