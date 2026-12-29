shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"
#include "key.gdshaderinc"
#if defined(BAKE) || defined(BAKED)
#include "bake.gdshaderinc"
#endif

const float WIDE = 16.4;
const float LANE = 1.5;
const float OUTER = 14.9;
const float CORE = 4.4;
#ifdef BAKE
#define CUTS 0
#else
#define CUTS cut_count
#endif
const vec3 PLAIN = vec3(0.17, 0.175, 0.19);

uniform vec4 cuts[32];
uniform float raised[32];
uniform int cut_count = 0;
uniform float glassy = 0.0;
uniform sampler2D mirror : repeat_disable, filter_linear, hint_default_black;
global uniform vec4 mirror_rect;
varying vec3 at;
varying float calm;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
#ifdef BAKE
	POSITION = vec4(folded(at.xz) * 2.0 - 1.0, 0.5, 1.0);
#endif
}

float inside(float d, float soft) {
	return 1.0 - smoothstep(-soft, soft, d);
}

float axe(vec2 p) {
	p.x = abs(p.x);
	float blade = max(length(p - vec2(0.75, 0.35)) - 0.92, 0.62 - length(p - vec2(0.62, 1.42)));
	blade = max(blade, 0.62 - length(p - vec2(0.62, -0.72)));
	blade = max(blade, -p.x);
	return min(blade, max(p.x - 0.07, abs(p.y + 0.15) - 1.55));
}

float maze(vec2 p, float r) {
	float s = atan(p.x, p.y) * r / LANE;
	float y = (OUTER - r) / LANE;
	if (abs(s) > 2.0) {
		return abs(y - clamp(round(y), 0.0, 7.0)) * LANE;
	}
	float d = 9.0;
	for (float k = 0.0; k < 2.0; k++) {
		vec2 q = vec2(abs(s) - 2.0, y - (s < 0.0 ? 2.0 : 1.0) - 4.0 * k);
		float ring = length(q);
		if (ring < 2.4 && y > -0.1 && y < 7.1) {
			d = min(d, abs(ring - min(round(ring), 2.0)));
		}
	}
	return d * LANE;
}

float edge_of(vec2 p) {
	vec2 a = abs(p);
	return min(min(30.0 - a.x, 23.0 - a.y), (39.0 - a.x - a.y) * 0.7071);
}

float wing_of(vec2 p) {
	vec2 a = abs(p);
	return max(min(min(42.0 - a.x, 7.0 - a.y), a.x - 30.0), min(min(p.y < 0.0 ? 35.0 - a.y : 31.0 - a.y, 8.0 - a.x), a.y - 23.0));
}

float scuffs(vec2 p) {
	float sum = 0.0;
	for (float i = 0.0; i < 3.0; i++) {
		vec2 q = p * (0.42 + 0.23 * i) + i * 7.3;
		vec2 cell = floor(q);
		float turn = hash3(vec3(cell, i)) * TAU;
		vec2 way = vec2(cos(turn), sin(turn));
		vec2 f = fract(q) - 0.5;
		float bend = dot(f, way);
		float across = dot(f, vec2(-way.y, way.x)) + bend * bend * 0.25;
		float fine = 1.0 - smoothstep(0.0, 0.006, abs(abs(across) - 0.02 * hash3(vec3(cell, i + 4.0))));
		sum += fine * (1.0 - smoothstep(0.2, 0.46, abs(bend))) * step(0.45, hash3(vec3(cell, i + 8.0)));
	}
	return min(sum, 1.0);
}

vec3 slab(vec3 p, vec3 pale, vec3 rich, vec3 ink, float own, out float vein) {
	vec3 q = p + own * 17.0;
	float bend = noise3(q * 0.7) * 2.2;
	float broad = abs(noise3(q * 0.42 + bend) - 0.5);
	float thin = abs(noise3(q * 1.5 + bend * 1.7) - 0.5);
	vein = (1.0 - smoothstep(0.0, 0.035, broad)) * 0.8 + (1.0 - smoothstep(0.0, 0.2, broad)) * 0.25 + (1.0 - smoothstep(0.0, 0.035, thin)) * 0.35;
	return mix(mix(pale, rich, noise3(q * 0.9 + 3.0)), ink, min(vein, 1.0));
}

void fragment() {
	vec2 p = at.xz;
	float soft = max(length(fwidth(p)) * 0.5, 0.006);
	float edge = edge_of(p);
	float wing = wing_of(p);
	calm = smoothstep(-2.0, 1.0, max(edge, wing)) * smoothstep(14.0, 28.0, -VERTEX.z);
#ifdef BAKED
	vec2 spot_ = folded(p);
	vec3 color = texture(pages[0], spot_).rgb;
	vec3 bent = texture(pages[1], spot_).rgb;
	vec3 kind = texture(pages[2], spot_).rgb;
	vec2 bow = bent.xy * 2.0 - 1.0;
	float brass = kind.r * (1.0 - 0.7 * calm);
	float wild = 0.5;
	float grit = 0.5;
	if (cut_count > 0) {
		wild = noise3(vec3(p * 2.4, 6.0).xzy);
		grit = noise3(vec3(p * 9.0, 2.0).xzy);
	}
#else
#ifdef BAKE
	calm = 0.0;
#endif
	vec2 q = p;
	float r = length(q);
	float vein;
	float seam = 9.0;
	float brass = 0.0;
	float own;
	float gloss = 1.0;
	vec3 color;
	const vec3 CREAM = vec3(0.47, 0.44, 0.38), SAND = vec3(0.39, 0.345, 0.275), GREY = vec3(0.21, 0.215, 0.225);
	const vec3 NIGHT = vec3(0.045, 0.058, 0.058), MOSS = vec3(0.062, 0.105, 0.088), BLUSH = vec3(0.32, 0.2, 0.155);
	if (r < WIDE) {
		float ring = floor((r - CORE) / LANE);
		float turn = atan(q.y, q.x) / TAU + 0.5;
		float count = 10.0 + ring * 4.0;
		own = hash3(vec3(ring, floor(turn * count), 5.0));
		seam = min(abs(fract(turn * count) - 0.5) * -1.0 + 0.5, 1.0) / count * TAU * r;
		color = slab(at, CREAM, SAND, vec3(0.24, 0.2, 0.16), own, vein);
		float wall = maze(q, r) - 0.2;
		if (r < CORE - 0.2) {
			seam = 9.0;
			own = 0.4;
			color = slab(at, NIGHT, MOSS, vec3(0.3, 0.32, 0.28), 0.4, vein);
			float labrys = axe(q / 1.7);
			brass = max(inside(labrys, soft), inside(abs(r - CORE + 0.75) - 0.07, soft));
		} else if (r > OUTER + 0.2) {
			own = 0.7;
			seam = 9.0;
			color = slab(at, BLUSH, BLUSH * 0.8, vec3(0.42, 0.36, 0.3), 0.7, vein);
			float wave = abs(fract(turn * 96.0) - 0.5) * 2.0;
			float tooth = (r - WIDE + 1.3) - wave * 0.8;
			color = mix(color, NIGHT, inside(tooth, soft));
			brass = max(inside(abs(r - WIDE + 0.12) - 0.05, soft), inside(abs(r - WIDE + 1.42) - 0.03, soft));
		} else {
			float dark = inside(wall, soft);
			float own_vein;
			color = mix(color, slab(at, NIGHT, MOSS, vec3(0.26, 0.29, 0.25), 0.4, own_vein), dark);
			seam = mix(seam, 9.0, dark);
			brass = inside(abs(wall - 0.03) - 0.028, soft);
		}
	} else if (edge > 2.3 || wing > 0.0) {
		vec2 tile = p / 4.6 + 0.5;
		vec2 cell = floor(tile);
		vec2 f = (fract(tile) - 0.5) * 4.6;
		vec2 g = abs(f);
		float corner = 3.55 - g.x - g.y;
		float box = 2.3 - max(g.x, g.y);
		own = hash3(vec3(cell, 4.0));
		float odd = mod(cell.x + cell.y, 2.0);
		if (corner < 0.0) {
			color = slab(at, NIGHT, MOSS, vec3(0.28, 0.3, 0.27), 0.3 + own * 0.2, vein);
			seam = min(-corner * 0.707, box);
		} else {
			float diamond = 1.75 - (g.x + g.y) * 0.95;
			color = slab(at, CREAM, SAND, vec3(0.25, 0.22, 0.18), own, vein);
			if (odd > 0.5) {
				color = slab(at, GREY * 1.15, GREY * 0.85, vec3(0.4, 0.4, 0.39), own, vein);
			}
			seam = min(corner * 0.707, box);
			if (diamond > 0.0) {
				color = odd > 0.5 ? slab(at, CREAM, SAND, vec3(0.25, 0.22, 0.18), own + 0.5, vein) : slab(at, BLUSH, BLUSH * 0.75, vec3(0.42, 0.35, 0.29), own + 0.5, vein);
				own += 0.37;
			}
			seam = min(seam, abs(diamond) * 0.7);
			brass = inside(abs(diamond) - 0.03, soft) * 0.9;
		}
	} else if (edge > 0.0) {
		vec2 a = abs(p);
		float slant = (39.0 - a.x - a.y) * 0.7071;
		float along = slant < min(30.0 - a.x, 23.0 - a.y) ? (p.x * p.y > 0.0 ? p.x - p.y : p.x + p.y) * 0.7071 : 30.0 - a.x < 23.0 - a.y ? p.y : p.x;
		own = hash3(vec3(floor(along / 3.0), sign(p.x) + 3.0 * sign(p.y), 7.0));
		color = slab(at, NIGHT, MOSS, vec3(0.28, 0.31, 0.27), own, vein);
		seam = min(abs(fract(along / 3.0) - 0.5) * -3.0 + 1.5, 9.0);
		float meander = key(vec2(along / 1.32, (edge - 0.55) / 1.15), 0.065);
		color = mix(color, slab(at, CREAM, SAND, vec3(0.25, 0.22, 0.18), own + 0.2, vein), inside(meander, soft));
		brass = max(inside(abs(edge - 0.24) - 0.05, soft), inside(abs(edge - 2.05) - 0.05, soft));
	} else {
		vec2 tile = vec2(p.x + p.y, p.x - p.y) / 3.4;
		vec2 cell = floor(tile);
		vec2 f = fract(tile);
		own = hash3(vec3(cell, 11.0));
		seam = min(min(f.x, f.y), min(1.0 - f.x, 1.0 - f.y)) * 2.4;
		float odd = mod(cell.x + cell.y, 2.0);
		color = odd > 0.5 ? slab(at, GREY, GREY * 0.8, vec3(0.36, 0.36, 0.35), own, vein) : slab(at, SAND * 0.95, SAND * 0.75, vec3(0.2, 0.17, 0.14), own, vein);
		gloss = 0.75;
	}
	color *= 0.84 + 0.32 * own;
	brass *= 1.0 - 0.7 * calm;
	float dust = layers(vec3(p * 0.3, 1.0).xzy);
	float wild = noise3(vec3(p * 2.4, 6.0).xzy);
	float grit = noise3(vec3(p * 9.0, 2.0).xzy);
	float corners = smoothstep(-2.0, -8.0, max(edge, wing - 1.0)) * 0.55;
	float walked = smoothstep(0.42, 0.7, dust) * smoothstep(5.0, -1.0, abs(r - 18.0) - 2.0) + smoothstep(0.55, 0.8, noise3(vec3(p * 0.16, 9.0).xzy)) * 0.6;
	float worn = clamp(walked, 0.0, 1.0) * (0.55 + 0.45 * grit);
	float dirty = clamp(corners + smoothstep(0.55, 0.85, dust) * 0.5, 0.0, 1.0) * (0.6 + 0.4 * wild);
	float gone = smoothstep(0.7, 0.76, wild) * (1.0 - smoothstep(0.02, 0.2, seam));
	float crack = 1.0 - smoothstep(0.0, 0.012 + soft, abs(noise3(vec3(p * 0.8, own * 40.0).xzy + 0.35 * noise3(vec3(p * 3.1, 1.0).xzy)) - 0.5));
	crack *= step(0.8, own) * step(brass, 0.5);
	float joint = 1.0 - smoothstep(0.012, 0.026 + soft, seam);
	color = mix(color, vec3(0.45, 0.29, 0.12) * (0.75 + 0.5 * grit), brass);
	color = mix(color, color * 0.8 + 0.035, worn * 0.5);
	float score = scuffs(p) * (1.0 - smoothstep(20.0, 60.0, -VERTEX.z));
	color = mix(color, vec3(0.42, 0.4, 0.37), score * 0.28);
	color *= 1.0 - 0.6 * max(max(joint, crack * 0.8), gone * 0.6);
	color = mix(color, vec3(0.23, 0.2, 0.165), dirty * 0.5);
#endif
	color = mix(color, PLAIN, 0.5 * calm);
	float slit = 9.0;
	float broke = 0.0;
	for (int i = 0; i < CUTS; i++) {
		vec2 a = cuts[i].xy, b = cuts[i].zw;
		vec2 d = b - a;
		float far = length(p - a - d * clamp(dot(p - a, d) / max(dot(d, d), 0.01), 0.0, 1.0));
		if (raised[i] < 0.0) {
			vec2 way = length(d) > 0.1 ? normalize(d) : vec2(1.0, 0.0);
			vec2 local = vec2(abs(dot(p - (a + b) * 0.5, way)) - length(d) * 0.5, abs(dot(p - (a + b) * 0.5, vec2(-way.y, way.x))));
			float bed = max(local.x, local.y) + raised[i] + 0.22 * (noise3(vec3(p * 2.6, 3.0).xzy) - 0.5) + 0.12 * (grit - 0.5);
			broke = max(broke, inside(bed, 0.03));
			slit = min(slit, abs(bed) + 0.02);
		} else {
			slit = min(slit, far - raised[i] + 0.1 * (wild - 0.5));
		}
	}
	float trench = 1.0 - smoothstep(0.03, 0.12, slit);
	float shade = 1.0 - smoothstep(0.0, 1.1, slit);
	color = mix(color, vec3(0.3, 0.27, 0.23) * (0.45 + 0.6 * layers(vec3(p * 2.4, 4.0).xzy)) * (0.7 + 0.5 * grit), broke);
	color *= (1.0 - 0.8 * trench) * (1.0 - 0.35 * shade * (1.0 - broke));
#ifdef BAKED
	vec3 lump = broke > 0.0 ? slope(vec3(p.x, 3.0, p.y) * 5.0) * 0.5 * broke : vec3(0.0);
	vec3 normal = normalize(vec3(bow.x + lump.x, sqrt(max(1.0 - dot(bow, bow), 0.0)), bow.y + lump.z));
	float rough = clamp(mix(bent.z + 0.4 * (max(kind.g, max(shade * wild, broke)) - kind.g), 0.95, broke), 0.12, 1.0);
#else
	dirty = max(dirty, max(shade * wild, broke));
	vec3 tilt = vec3(hash3(vec3(own, 1.0, 2.0)) - 0.5, 0.0, hash3(vec3(own, 2.0, 5.0)) - 0.5) * 0.02;
	vec3 lump = slope(vec3(p.x, 0.0, p.y) * 0.8) * 0.035 + slope(vec3(p.x, 3.0, p.y) * 5.0) * (0.006 + 0.2 * gone + 0.5 * broke);
	vec3 normal = normalize(vec3(0.0, 1.0, 0.0) + vec3(tilt.x + lump.x, 0.0, tilt.z + lump.z));
	float rough = mix(0.16, 0.44, worn) + 0.4 * dirty + 0.35 * max(joint, gone) + 0.3 * score + 0.08 * vein + 0.12 * grit * worn;
	rough = clamp(mix(max(rough, brass * 0.42), 0.95, broke) + (1.0 - gloss) * 0.3, 0.12, 1.0);
#endif
	float polish = (1.0 - smoothstep(0.14, 0.72, rough)) * glassy;
	vec3 view = (INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz;
	float bare = pow(1.0 - clamp(view.y, 0.0, 1.0), 4.0);
	float reach = 0.13 + 0.87 * bare;
	vec2 uv = (p - mirror_rect.xy) / mirror_rect.zw + 0.5;
	vec2 bend = normal.xz * 9.0 / mirror_rect.zw;
	float wide = rough * rough * 1.6;
	vec2 spin = vec2(cos(hash3(vec3(FRAGCOORD.xy, 1.0)) * TAU), sin(hash3(vec3(FRAGCOORD.xy, 1.0)) * TAU));
	vec3 seen = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 spot = clamp(uv + bend + spin * wide * (0.35 + 0.3 * float(i)) / mirror_rect.zw, vec2(0.004), vec2(0.996));
		seen += min(textureLod(mirror, vec2(1.0 - spot.x, spot.y), 0.0).rgb, vec3(3.0));
		spin = vec2(-spin.y, spin.x);
	}
	EMISSION = seen * 0.25 * polish * mix(vec3(reach), vec3(0.75, 0.5, 0.24) * 0.3, brass * 0.6);
	ALBEDO = color * (1.0 - 0.5 * reach * polish);
	NORMAL = normalize((VIEW_MATRIX * vec4(normal, 0.0)).xyz);
	ROUGHNESS = rough;
	METALLIC = brass * 0.25;
	SPECULAR = mix(0.45, 0.12, glassy);
	AO = 1.0 - 0.6 * shade;
	AO_LIGHT_AFFECT = 0.3;
#ifdef BAKE
	EMISSION = paged(color, normal, rough, brass, dirty);
	ALBEDO = vec3(0.0);
	SPECULAR = 0.0;
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
#endif
}

void light() {
	float shown = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 0.55, 0.65 * calm) : ATTENUATION;
	DIFFUSE_LIGHT += clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * shown * LIGHT_COLOR / PI;
}
