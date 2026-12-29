shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

#include "noise.gdshaderinc"
#if defined(BAKE) || defined(BAKED)
#include "bake.gdshaderinc"
#endif

const float DISC = 30.0;
const float RING = 19.0;
const vec3 MOUTH = vec3(43.0, -40.0, 30.0);
uniform float power = 1.0;
uniform float lit = 1.0;
varying vec2 at;
varying float sunk;

float verge(vec2 p) {
	return min(length(p) - DISC, min(abs(p.x) - 14.0, abs(p.y) - 8.0));
}

float swell(vec2 p) {
	return flat_noise(p * 0.11) * 0.6 + flat_noise(p * 0.31 + 4.0) * 0.28 + flat_noise(p * 0.83 + 9.0) * 0.12;
}

float outside(vec2 p) {
	return clamp(max(abs(p.x) - MOUTH.x, max(MOUTH.y - p.y, p.y - MOUTH.z)) / 9.0, 0.0, 1.0);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float far = outside(at) * (1.0 - smoothstep(-2.4, -0.6, verge(at)));
	sunk = mix((swell(at) - 0.62) * 0.11, (swell(at) - 0.7) * 1.1, far);
	VERTEX.y += clamp(sunk, mix(-0.045, -0.5, far), mix(0.01, 0.12, far));
#ifdef BAKE
	POSITION = vec4(folded(at) * 2.0 - 1.0, 0.5, 1.0);
#endif
}

float hollow(vec2 p, float road) {
	float worn = flat_noise(p * 0.23 + 31.0) * 0.8 + flat_noise(p * 1.3) * 0.16 + flat_noise(p * 3.9) * 0.04;
	return smoothstep(0.735, 0.8, worn + 0.09 * outside(p)) * road;
}

vec2 split(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 best = vec2(0.0);
	vec2 to = vec2(0.0);
	float near = 8.0;
	for (int i = 0; i < 9; i++) {
		vec2 g = vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 r = g + vec2(hash3(vec3(cell + g, 2.0)), hash3(vec3(cell + g, 6.0))) - f;
		float d = dot(r, r);
		if (d < near) {
			near = d;
			to = r;
			best = cell + g;
		}
	}
	float edge = 8.0;
	for (int i = 0; i < 9; i++) {
		vec2 g = vec2(float(i % 3), float(i / 3)) - 1.0;
		vec2 r = g + vec2(hash3(vec3(cell + g, 2.0)), hash3(vec3(cell + g, 6.0))) - f;
		vec2 gap = r - to;
		if (dot(gap, gap) > 0.0001) {
			edge = min(edge, dot(0.5 * (to + r), normalize(gap)));
		}
	}
	return vec2(edge, hash3(vec3(best, 4.0)));
}

float line(float d, float wide, float px) {
	return 1.0 - smoothstep(wide, wide + max(px, 0.006), d);
}

float box(vec2 p, vec2 half_size) {
	vec2 q = abs(p) - half_size;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
}

void fragment() {
#ifdef BAKED
	float px = max(fwidth(at.x), fwidth(at.y));
	float far = length(at);
	vec2 uv = folded(at);
	vec3 skin = texture(pages[0], uv).rgb;
	vec3 bent = texture(pages[1], uv).rgb;
	vec3 kind = texture(pages[2], uv).rgb;
	float spoke = min(abs(at.x) + 99.0 * step(26.0, abs(at.y)), abs(at.y) + 99.0 * step(29.0, abs(at.x))) + 99.0 * step(far, RING);
	float inlay = min(abs(far - RING), spoke);
	float along = inlay == spoke ? (abs(at.y) > abs(at.x) ? (at.y > 0.0 ? 26.0 - at.y : 47.7 + far) : 17.8 + far) : 7.0 + RING * abs(atan(at.x, at.y));
	float bed = line(inlay, 0.32, px);
	float metal_line = line(inlay, 0.25, px);
	float beat = fract(along / 40.0 - TIME * 0.09);
	float flow = power * smoothstep(along, along + 4.0, lit * 80.0) * (0.35 + 0.65 * smoothstep(0.55, 0.9, beat) * smoothstep(1.0, 0.92, beat));
	float front = exp(-abs(along - lit * 80.0) * 0.3) * step(0.001, lit) * step(lit, 0.995);
	flow += front * 9.0;
	EMISSION = vec3(1.5, 0.72, 0.16) * flow * (line(inlay, 0.09, px) + 0.16 * metal_line + (0.05 + 0.12 * front) * exp(-inlay * 2.2) * (1.0 - metal_line)) * step(inlay, 9.0);
	vec2 bend = bent.xy * 2.0 - 1.0;
	ALBEDO = skin;
	METALLIC = kind.r;
	SPECULAR = 0.35;
	ROUGHNESS = bent.z;
	AO = kind.g;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(bend.x, sqrt(max(1.0 - dot(bend, bend), 0.0)), bend.y));
#else
	vec2 p = at;
	vec3 ray = normalize(vec3(at.x, 0.0, at.y) - CAMERA_POSITION_WORLD);
	float px = max(fwidth(at.x), fwidth(at.y));
	float close = 1.0 - smoothstep(0.05, 0.14, px);
	float kerb = verge(at);
	float road = 1.0 - step(0.0, kerb);
	float far = length(at);
	bool disc = far < DISC;
	vec2 lane_at = disc ? vec2(far - 24.0, atan(at.x, at.y) * 24.0) : abs(at.y) > abs(at.x) ? at : at.yx;
	float plaza = 1.0 - step(22.0, far);
	float deep = 0.0;
	if (road > 0.5) {
		vec2 slide = ray.xz / max(-ray.y, 0.2) * 0.16 / 8.0;
		float before = 0.0;
		deep = hollow(p, road);
		for (int i = 0; i < 8 && deep > float(i) / 8.0; i++) {
			before = deep - float(i) / 8.0;
			p += slide;
			deep = hollow(p, road);
			float over = float(i + 1) / 8.0 - deep;
			if (over >= 0.0) {
				p -= slide * over / max(over + before, 0.001);
				deep = hollow(p, road);
				break;
			}
		}
	}
	float broad = swell(p);
	float grain = layers(vec3(p, 0.0) * 3.4);
	float fine = mix(0.5, noise3(vec3(p * 23.0, 3.0)), 1.0 - smoothstep(0.02, 0.05, px));
	vec2 bend = vec2(swell(p + vec2(0.4, 0.0)) - broad, swell(p + vec2(0.0, 0.4)) - broad) * -5.0;
	bend += slope(vec3(p, 0.0) * 3.0).xy * -0.5 * close;
	float stain = smoothstep(0.5, 0.72, layers(vec3(p, 5.0) * 0.23));
	float low = smoothstep(0.6, 0.35, broad);
	vec3 color;
	float rough = 0.92;
	float metal = 0.0;
	float shade = 1.0;
	float water = 0.0;
	if (road > 0.5) {
		color = mix(vec3(0.135, 0.145, 0.175), vec3(0.215, 0.225, 0.255), flat_noise(p * 0.16) * 0.6 + flat_noise(p * 0.7) * 0.4);
		color *= mix(0.72, 1.22, grain) * mix(0.8, 1.2, fine);
		vec2 plot = p / vec2(8.3, 10.7);
		vec2 lot = floor(plot);
		float dice = hash3(vec3(lot, 8.0));
		vec2 mid = (fract(plot) - 0.5) * vec2(8.3, 10.7) - vec2(dice - 0.5, fract(dice * 7.0) - 0.5) * 2.0;
		float patch_edge = box(mid, vec2(1.3 + 1.5 * fract(dice * 13.0), 1.6 + 2.2 * fract(dice * 29.0))) + 0.06 * (grain - 0.5);
		float patched = step(0.62, dice) * (1.0 - smoothstep(0.0, max(px, 0.02), patch_edge));
		color = mix(color, vec3(0.085, 0.09, 0.11) * mix(0.75, 1.3, grain) * mix(0.85, 1.2, fine), patched * 0.8);
		color *= 1.0 - 0.5 * step(0.62, dice) * line(abs(patch_edge), 0.05, px) * mix(0.4, 1.0, close);
		float lane = (abs(disc ? lane_at.x : abs(lane_at.x) - 5.0) - 1.3) * 1.5;
		float rut = exp(-lane * lane);
		color *= 1.0 - 0.26 * rut * flat_noise(lane_at * vec2(2.0, 0.12));
		color *= 1.0 - 0.34 * stain;
		vec2 warp = p + 0.3 * vec2(flat_noise(p * 2.7), flat_noise(p * 2.7 + 8.0));
		vec2 crack = split(warp * 0.42);
		float hurt = smoothstep(0.56, 0.8, flat_noise(p * 0.13 + 17.0) + 0.25 * outside(p)) * (1.0 - patched);
		float vein = line(crack.x, 0.012 + 0.022 * hurt, px * 0.42) * max(hurt, 0.32 * step(0.5, crack.y));
		vec2 crazed = vec2(1.0, 0.5);
		if (hurt * close > 0.55) {
			crazed = split(warp * 2.1);
			vein = max(vein, line(crazed.x, 0.05, px * 2.1) * smoothstep(0.55, 0.8, hurt) * 0.75 * close);
		}
		color *= 1.0 - 0.55 * vein;
		color *= 1.0 + 0.16 * hurt * (crazed.y - 0.5) * close;
		shade -= 0.5 * vein;
		float open = disc ? 0.0 : 1.0;
		float dash = step(abs(lane_at.x), 0.17) * step(fract(lane_at.y / 5.0), 0.5) * open * step(DISC + 6.0, far);
		dash = max(dash, line(abs(kerb + 1.4), 0.12, px) * step(DISC + 5.6, far));
		float zebra = step(abs(far - DISC - 2.9), 1.8) * step(fract(lane_at.x / 1.9 + 0.26), 0.52) * step(kerb, -1.2) * open;
		float stop = step(abs(far - DISC - 5.6), 0.22) * step(kerb, -1.4) * open * step(0.0, lane_at.x * lane_at.y);
		float paint = max(dash, max(zebra, stop));
		float kept = smoothstep(0.24, 0.46, flat_noise(p * 2.3) * 0.62 + grain * 0.4) * (1.0 - 0.8 * vein);
		paint *= kept * (1.0 - patched) * (1.0 - 0.45 * rut);
		color = mix(color, vec3(0.6, 0.61, 0.62) * mix(0.72, 1.08, grain), paint * 0.88);
		rough = mix(rough, 0.6, paint);
		if (deep > 0.01) {
			vec2 setts = p / vec2(0.62, 0.36);
			setts.x += 0.5 * mod(floor(setts.y), 2.0);
			vec2 sett = (fract(setts) - 0.5) * vec2(0.62, 0.36);
			float joint = line(min(0.31 - abs(sett.x), 0.18 - abs(sett.y)), 0.02, px);
			vec3 bed = mix(vec3(0.15, 0.125, 0.11), vec3(0.2, 0.18, 0.165), hash3(vec3(floor(setts), 1.0))) * mix(0.6, 1.2, grain) * (1.0 - 0.6 * joint);
			float open = smoothstep(0.35, 0.6, deep);
			float lip = smoothstep(0.02, 0.3, deep) * (1.0 - open);
			color = mix(color, bed, open);
			color = mix(color, vec3(0.06, 0.06, 0.07) + 0.05 * grain, lip * 0.85);
			shade *= mix(1.0, 0.7, open);
			bend += vec2(hollow(p + vec2(0.12, 0.0), road) - deep, hollow(p + vec2(0.0, 0.12), road) - deep) * 0.6 * close;
		}
		vec2 lid = fract(at / vec2(11.6, 17.0) + vec2(0.24, 0.3)) - 0.5;
		vec2 lids = floor(at / vec2(11.6, 17.0) + vec2(0.24, 0.3));
		float hole = length(lid * vec2(11.6, 17.0));
		if (hole < 0.95 && plaza < 0.5 && hash3(vec3(lids, 9.0)) > 0.3) {
			vec2 q = lid * vec2(11.6, 17.0);
			float ring = line(abs(hole - 0.72), 0.03, px) + line(abs(hole - 0.4), 0.02, px);
			float stud = step(0.55, fract(q.x * 6.0)) * step(0.55, fract(q.y * 6.0)) * step(hole, 0.66);
			float plate = 1.0 - smoothstep(0.76, 0.76 + px, hole);
			color = mix(color, vec3(0.05), (1.0 - smoothstep(0.84, 0.9, hole)) * 0.85);
			color = mix(color, vec3(0.2, 0.19, 0.19) * mix(0.6, 1.3, grain) * (1.0 + 0.5 * stud) * (1.0 - 0.5 * ring), plate);
			metal = plate * 0.7;
			rough = mix(rough, 0.6, plate);
			deep *= 1.0 - plate;
		}
		float gutter = smoothstep(-1.7, -0.2, kerb);
		float drain_z = abs(fract(lane_at.y / 13.0) - 0.5) * 13.0;
		float grate = step(drain_z, 0.75) * step(abs(kerb + 0.65), 0.36);
		color = mix(color, color * vec3(0.62, 0.58, 0.52), gutter * 0.7);
		color = mix(color, mix(vec3(0.02), vec3(0.17), step(0.45, fract(lane_at.y * 4.0))), grate);
		metal = max(metal, grate * 0.6);
		float pool = smoothstep(0.35, 0.27, broad + 0.12 * (flat_noise(p * 1.9) - 0.5) - 0.1 * gutter - 0.16 * deep);
		water = pool * 0.7 * (1.0 - plaza);
		low = max(low, smoothstep(0.52, 0.34, broad - 0.1 * gutter));
	} else {
		float square = 1.0 - step(46.0, far);
		vec2 unit = mix(vec2(2.1), vec2(1.55, 1.05), square);
		vec2 grid = at / unit;
		grid.x += square * 0.5 * mod(floor(grid.y), 2.0);
		vec2 id = floor(grid);
		vec2 part = (fract(grid) - 0.5) * unit;
		vec2 rim = unit * 0.5 - abs(part);
		float tone = hash3(vec3(id, 2.0));
		float joint = line(min(rim.x, rim.y) + 0.02 * (grain - 0.5), 0.022, px);
		float band = square * step(abs(kerb - 2.4), 0.4);
		color = mix(vec3(0.33, 0.33, 0.34), vec3(0.43, 0.42, 0.41), tone) * mix(0.8, 1.14, grain) * mix(0.92, 1.08, fine);
		color = mix(color, color * vec3(0.52, 0.53, 0.58), max(band, square * step(0.86, tone) * 0.5));
		bend += (vec2(hash3(vec3(id, 5.0)), hash3(vec3(id, 7.0))) - 0.5) * 0.13;
		bend += sign(part) * (1.0 - smoothstep(vec2(0.02), vec2(0.07), rim)) * 0.5 * close;
		float shard = 0.0;
		if (hash3(vec3(id, 11.0)) > 0.8) {
			shard = line(split((at + 0.2 * vec2(flat_noise(at * 3.0), flat_noise(at * 3.0 + 5.0))) * 0.8).x, 0.018, px * 0.8);
		}
		color *= 1.0 - 0.38 * stain;
		vec3 moss = mix(vec3(0.075, 0.08, 0.07), vec3(0.09, 0.12, 0.045), smoothstep(0.45, 0.65, flat_noise(at * 0.35)));
		color = mix(color, moss, max(joint * mix(0.6, 1.0, close), shard * 0.8) * 0.85);
		shade -= 0.4 * joint * close;
		float gum = step(0.93, hash3(vec3(floor(at * 1.7), 13.0))) * line(length(fract(at * 1.7) - 0.5), 0.07, px * 1.7);
		color *= 1.0 - 0.45 * gum * close;
		water = smoothstep(0.34, 0.27, broad + 0.1 * (flat_noise(at * 1.9) - 0.5)) * 0.85;
		rough = 0.82;
	}
	float spoke = min(abs(at.x) + 99.0 * step(26.0, abs(at.y)), abs(at.y) + 99.0 * step(29.0, abs(at.x))) + 99.0 * step(far, RING);
	float inlay = min(abs(far - RING), spoke);
	float slabbed = max(plaza, line(spoke, 1.15, px)) * road;
	if (slabbed > 0.0) {
		float row = floor(far);
		float count = floor(6.2832 * (row + 0.5) / 1.5);
		vec2 polar = vec2(far, (atan(at.x, at.y) / 6.2832 + 0.5) * count + 0.5 * mod(row, 2.0));
		vec2 wide = vec2(1.0, 1.5);
		vec2 stone_id = vec2(row, mod(floor(polar.y), count));
		if (far > 16.0) {
			row = floor(far / 2.0);
			count = floor(6.2832 * (row * 2.0 + 1.0) / 3.1);
			polar = vec2(far / 2.0, (atan(at.x, at.y) / 6.2832 + 0.5) * count + 0.5 * mod(row, 2.0));
			wide = vec2(2.0, 3.1);
			stone_id = vec2(row + 40.0, mod(floor(polar.y), count));
		}
		vec2 rim = (0.5 - abs(fract(polar) - 0.5)) * wide;
		float tone = hash3(vec3(stone_id, 21.0));
		float joint = line(min(rim.x, rim.y) + 0.02 * (grain - 0.5), 0.025, px);
		float star = abs(fract(atan(at.x, at.y) / 6.2832 * 16.0) - 0.5) * 2.0;
		float dark = max(line(abs(far - 14.5), 0.5, px), max(line(abs(far - 8.5), 0.5, px), line(far, 2.2 + 3.6 * star, px)));
		dark = max(dark, line(abs(far - 21.6), 0.4, px));
		vec3 stone = mix(vec3(0.27, 0.262, 0.255), vec3(0.37, 0.352, 0.33), tone) * mix(0.76, 1.16, grain) * mix(0.9, 1.1, fine);
		stone = mix(stone, stone * vec3(0.5, 0.43, 0.42), dark * 0.85);
		float hurt = step(0.86, hash3(vec3(stone_id, 25.0)));
		stone *= 1.0 - 0.4 * hurt * line(split(at * 0.9).x, 0.02, px);
		stone = mix(stone, vec3(0.085, 0.08, 0.072), joint * 0.8) * (1.0 - 0.3 * stain);
		color = mix(color, stone, slabbed * (1.0 - smoothstep(0.35, 0.6, deep)));
		rough = mix(rough, 0.78, slabbed);
		bend += (vec2(hash3(vec3(stone_id, 5.0)), hash3(vec3(stone_id, 7.0))) - 0.5) * 0.12 * slabbed;
		shade -= 0.35 * joint * close * slabbed;
	}
	float along = inlay == spoke ? (abs(at.y) > abs(at.x) ? (at.y > 0.0 ? 26.0 - at.y : 47.7 + far) : 17.8 + far) : 7.0 + RING * abs(atan(at.x, at.y));
	float bed = line(inlay, 0.32, px);
	float metal_line = line(inlay, 0.25, px);
	float beat = fract(along / 40.0 - TIME * 0.09);
	float flow = power * smoothstep(along, along + 4.0, lit * 80.0) * (0.35 + 0.65 * smoothstep(0.55, 0.9, beat) * smoothstep(1.0, 0.92, beat));
	float front = exp(-abs(along - lit * 80.0) * 0.3) * step(0.001, lit) * step(lit, 0.995);
	flow += front * 9.0;
	color = mix(color, vec3(0.03, 0.026, 0.024), bed);
	color = mix(color, mix(vec3(0.3, 0.165, 0.07), vec3(0.42, 0.26, 0.11), grain), metal_line);
	metal = mix(metal, 0.8, metal_line);
	rough = mix(rough, 0.42, metal_line);
	EMISSION = vec3(1.5, 0.72, 0.16) * flow * (line(inlay, 0.09, px) + 0.16 * metal_line + (0.05 + 0.12 * front) * exp(-inlay * 2.2) * (1.0 - metal_line)) * step(inlay, 9.0);
	float silt = smoothstep(0.55, 0.8, layers(vec3(p, 9.0) * 0.3) + 0.35 * outside(p) + 0.18 * smoothstep(2.2, 0.0, abs(kerb)));
	color = mix(color, vec3(0.3, 0.265, 0.215) * mix(0.75, 1.2, grain), silt * 0.55 * (1.0 - water));
	color *= mix(1.0, 0.72, low * (1.0 - silt));
	rough = mix(rough, 0.55, low * 0.6);
	color *= mix(1.0, 0.42, water);
	rough = mix(rough, 0.4, smoothstep(0.0, 0.7, water));
	bend *= 1.0 - smoothstep(0.0, 0.35, water);
	ALBEDO = color * 1.35;
	METALLIC = metal * (1.0 - water);
	SPECULAR = 0.35;
	ROUGHNESS = rough;
	AO = shade;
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
