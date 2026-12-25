#include "relief.gdshaderinc"
#include "petrify.gdshaderinc"
#ifdef VEIL
#include "veil.gdshaderinc"
#endif

#ifndef ROOT
#define ROOT
uniform float root = 40.0;
#endif
const int SCALE = 0;
const int PLATE = 1;
const int FUR = 2;
const int METAL = 3;
const int SKIN = 4;
const int LEATHER = 5;
const int FROST = 1;
const int SOOT = 2;
const int ACID = 3;
const int SPARK = 4;
const int VENOM = 5;
global uniform float boss_dire;
uniform vec3 deep : source_color = vec3(0.04);
uniform vec3 skin : source_color = vec3(0.3);
uniform vec3 armour : source_color = vec3(0.5);
uniform vec3 belly : source_color = vec3(0.6);
uniform vec3 horn : source_color = vec3(0.7);
uniform vec3 glow : source_color = vec3(0.6, 0.3, 1.0);
uniform vec3 trunk_deep : source_color = vec3(0.02);
uniform vec3 trunk_skin : source_color = vec3(0.2);
uniform vec3 trunk_armour : source_color = vec3(0.2);
uniform vec3 trunk_belly : source_color = vec3(0.6);
uniform ivec4 makes = ivec4(0, 1, 1, 1);
uniform int touch = 0;
uniform float grid = 5.0;
uniform float tall = 0.72;
uniform float soak = 0.0;
uniform float film = 0.0;
uniform float marking = 0.0;
uniform float dread = 1.0;
uniform vec4 cores[3];
uniform vec4 wounds[2];
uniform float heat = 0.0;
uniform float fury = 0.0;
uniform float gleam = 1.0;
uniform float lit = 0.0;
uniform float burnt = 0.0;
varying float along;
varying vec3 at;
varying vec3 born;
varying vec3 ridge;
varying vec3 dent;

struct Coat {
	vec4 h;
	float pit;
	float tone;
	float shine;
	float vein;
	vec3 heart;
};

Coat coat(int make, vec3 p, float pixel) {
	Coat c = Coat(vec4(0.0), 0.0, 1.0, 0.0, 0.0, p);
	if (make == SCALE) {
		float see = fine(grid, pixel);
		Cell one = cells(p * grid * vec3(1.0, tall, 1.0), 0.4, 1.0);
		float dome = clamp(one.edge / 0.26, 0.0, 1.0);
		float size = 0.16 / grid * see;
		c.h = vec4(dome * (2.0 - dome) - one.to.y * 0.9, (2.0 - 2.0 * dome) / 0.26 * one.away * step(one.edge, 0.26) * grid * vec3(1.0, tall, 1.0) + vec3(0.0, 0.9 * tall * grid, 0.0)) * size;
		c.h += rough_at(p, grid * 4.5, pixel) * 0.022;
		c.pit = (1.0 - smoothstep(0.02, 0.15, one.edge)) * see;
		c.tone = mix(1.0, 0.72 + 0.56 * one.id, see);
		c.shine = 0.16 * dome;
		c.heart = p + one.to / (grid * vec3(1.0, tall, 1.0));
	} else if (make == FUR) {
		vec3 way = normalize(vec3(p.x * 0.05, -1.0, -0.35));
		vec3 q = p - way * dot(p, way) * 0.9;
		vec3 wave = vec3(noise3(p * 0.9), 0.0, noise3(p * 0.9 + 9.0)) * 0.7;
		vec4 lock_ = rough_at(q + wave, 3.4, pixel);
		vec4 hair = rough_at(q + wave, 10.0, pixel);
		vec4 thin = rough_at(q + wave, 24.0, pixel);
		c.h = lock_ * 0.17 + hair * 0.05 + thin * 0.014;
		c.pit = clamp(-lock_.x * 1.5 - hair.x * 0.9, 0.0, 1.0);
		c.tone = 1.0 + lock_.x * 0.7 + hair.x * 0.8 + thin.x * 0.6;
		c.shine = -0.05;
	} else if (make == METAL) {
		c.h = rough_at(p, 1.6, pixel) * 0.09 + rough_at(p, 8.0, pixel) * 0.012 + rough_at(p, 23.0, pixel) * 0.003;
		c.pit = smoothstep(0.5, 0.72, layers(p * 0.8 + 3.0));
		c.tone = 0.75 + 0.5 * layers(p * 2.4);
		c.shine = 0.2 * (1.0 - c.pit);
	} else if (make == SKIN) {
		vec3 q = p * vec3(1.0, 2.4, 1.0) + noise3(p * 1.4) * 0.8;
		vec4 fold = rough_at(q, 2.6, pixel);
		fold.yzw *= vec3(1.0, 2.4, 1.0);
		vec4 pore = rough_at(p, 15.0, pixel);
		c.h = fold * 0.05 + pore * 0.012;
		c.pit = clamp(-fold.x * 1.2 - pore.x * 0.5, 0.0, 1.0);
		c.tone = 0.88 + 0.24 * layers(p * 1.2);
		c.vein = 1.0 - smoothstep(0.0, 0.035, abs(noise3(p * 1.15 + 5.0) - 0.5));
		c.shine = 0.06;
	} else if (make == LEATHER) {
		Cell one = cells(p * 9.0, 0.9, 0.0);
		float see = fine(9.0, pixel);
		c.h = vec4(min(one.edge, 0.25), one.away * 9.0 * step(one.edge, 0.25)) * 0.05 * see + rough_at(p, 2.0, pixel) * 0.05;
		c.pit = (1.0 - smoothstep(0.0, 0.16, one.edge)) * see * 0.6;
		c.tone = 0.75 + 0.5 * layers(p * 2.0);
	} else {
		vec3 q = p * vec3(1.0, 0.4, 1.0);
		vec4 rib = rough_at(q, 5.0, pixel);
		rib.yzw *= vec3(1.0, 0.4, 1.0);
		c.h = rib * 0.09 + rough_at(p, 11.0, pixel) * 0.035 + rough_at(p, 25.0, pixel) * 0.012 + rough_at(p, 1.6, pixel) * 0.1;
		c.pit = clamp(-rib.x * 1.3, 0.0, 1.0);
		c.tone = 0.84 + 0.36 * layers(p * 1.9);
		c.shine = 0.08;
	}
	return c;
}

void fragment() {
#ifdef VEIL
	if (veiled(VERTEX, FRAGCOORD.xy, VIEW_MATRIX, PROJECTION_MATRIX)) {
		discard;
	}
#endif
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(born);
	vec3 ry = dFdy(born);
	vec3 face = normalize(cross(px, py));
	face *= sign(dot(face, VIEW));
	float pixel = max(length(rx), length(ry));
	float blown = length(px) / max(length(rx), 1e-6);
	float shade = COLOR.r;
	int kind = clamp(int(round(COLOR.g * 3.0)), 0, 3);
	int make = makes[kind];
	float merge = smoothstep(root - 5.0, root + 1.0, along);

	vec3 lean = slant(face, VIEW, px, py, rx, ry) * blown;
	Coat c = coat(make, born, pixel);
	vec3 p = born;
	if ((make == SCALE || make == LEATHER) && pixel < 0.035) {
		p += lean * clamp(c.h.x - 0.1 / grid, -0.12, 0.05);
		c = coat(make, p, pixel);
	}
	float line = shade * 26.0 + 2.0 * noise3(p * 1.5);
	float ring = make == PLATE ? sin(line) * fine(26.0, max(abs(dFdx(shade)), abs(dFdy(shade)))) : 0.0;
	float rag = layers(p * 2.6 + 3.0);
	float grit = noise3(p * 12.0) * fine(12.0, pixel);
	bool hard = make == PLATE || make == METAL;
	float rim = hard ? smoothstep(0.0, 0.05, 0.02 + 0.3 * (rag - 0.4) - least(ridge)) : 0.0;
	float bevel = (1.0 - smoothstep(0.0, make == METAL ? 0.12 : 0.07, least(ridge))) * (make == FUR ? 0.0 : 1.0);
	float nook = 1.0 - smoothstep(0.0, 0.25 + 0.6 * rag, least(dent));

	vec2 rise = vec2(dot(c.h.yzw, rx), dot(c.h.yzw, ry)) * blown;
	rise += vec2(dFdx(shade), dFdy(shade)) * cos(line) * 0.09 * blown * (make == PLATE ? 1.0 : 0.0);
	NORMAL = bump(normalize(mix(face, NORMAL, bevel * 0.7)), px, py, rise);
	vec3 up = mat3(INV_VIEW_MATRIX) * NORMAL;

	vec3 low = mix(deep, trunk_deep, merge);
	vec3 high = kind == 0 ? mix(skin, trunk_skin, merge) : kind == 1 ? mix(belly, trunk_belly, merge) : kind == 2 ? mix(armour, trunk_armour, merge) : horn;
	vec3 color = mix(low, high, pow(clamp(shade * 1.25, 0.0, 1.0), 1.3)) * c.tone * (0.72 + 0.3 * grit);
	if (marking > 0.0 && make != METAL) {
		vec3 heart = c.heart;
		float turn = abs(atan(heart.x, -heart.z)) / PI;
		float zig = abs(fract(heart.y / 5.2) - 0.5) * 2.0;
		float bar = zig * 0.55 + turn * 1.1;
		color = mix(color, low * 1.6, smoothstep(0.62, 0.58, bar) * marking);
		color = mix(color, belly * 0.62, smoothstep(0.07, 0.05, abs(bar - 0.62)) * marking * 0.75);
	}
	color = mix(color, color * color * 0.5 + low * 0.25, max(c.pit * 0.95, nook * 0.6));
	color *= 1.0 + 0.16 * ring;
	color = mix(color, high * (make == METAL ? 1.7 : 1.25) + (make == METAL ? 0.06 : 0.03), rim * 0.7);
	color = mix(color, color * vec3(0.72, 0.5, 0.62), c.vein * 0.4);

	float tide = soak * (1.0 - smoothstep(0.1, 2.4, at.y + 1.6 * (rag - 0.5)));
	float damp = max(tide, soak * smoothstep(0.62, 0.8, rough(vec3(p.x * 2.3, p.y * 0.4, p.z * 2.3) + 5.0).x) * 0.6);
	color *= 1.0 - 0.45 * tide - 0.15 * damp;
	float patch_ = layers(at * 0.55);
	float ash = burnt * (1.0 - smoothstep(1.5, 5.5, along + 2.0 * patch_));
	color = mix(color, vec3(0.012, 0.01, 0.012), ash * 0.94);
	float flash = lit * (1.0 - smoothstep(3.0, 8.0, along));
	float gloss = clamp((make == METAL ? 0.42 : make == FUR ? 0.82 : make == SKIN ? 0.52 : make == LEATHER ? 0.62 : 0.64) - c.shine - 0.12 * rim + 0.22 * c.pit + 0.3 * (grit - 0.5) * (make == METAL ? 0.5 : 1.0), 0.12, 1.0);
	gloss = mix(gloss, 0.16 + 0.12 * grit, max(tide, damp * 0.7));
	METALLIC = make == METAL ? mix(0.9, 0.35, c.pit) : kind == 2 && make == PLATE ? 0.18 : 0.0;
	SPECULAR = 0.5 * (1.0 - 0.8 * c.pit);
	vec3 shining = vec3(0.0);
	float own = 1.0 - merge;

	if (touch == FROST) {
		float rime = smoothstep(0.35, 0.75, layers(p * 1.7 + 8.0) + 0.35 * up.y + 0.3 * rim) * own;
		color = mix(color, vec3(0.78, 0.88, 0.97), rime * 0.75);
		gloss = mix(gloss, 0.3 + 0.4 * grit, rime);
		shining += vec3(0.7, 0.9, 1.0) * step(0.93, noise3(p * 21.0)) * fine(21.0, pixel) * rime * 0.8;
	} else if (touch == SOOT) {
		float coal = smoothstep(0.42, 0.68, layers(p * 0.9 + 2.0) + 0.3 * (c.pit - 0.3) - 0.2 * rim) * own;
		color = mix(color, vec3(0.022, 0.014, 0.014), coal * 0.85);
		gloss = mix(gloss, 0.8, coal);
		shining += vec3(1.0, 0.22, 0.02) * coal * smoothstep(0.09, 0.0, abs(noise3(p * 2.4) - 0.5)) * (0.5 + 1.6 * heat + 0.5 * fury) * (0.7 + 0.3 * sin(TIME * 2.0 + p.y * 3.0));
	} else if (touch == ACID) {
		float eaten = layers(p * 2.3 + 6.0);
		float hole = smoothstep(0.63, 0.68, eaten) * own;
		color = mix(color, vec3(0.012, 0.014, 0.012), hole * 0.8);
		color = mix(color, vec3(0.2, 0.25, 0.05), smoothstep(0.035, 0.0, abs(eaten - 0.632)) * own * 0.7);
		gloss = mix(gloss, 0.2, hole);
		shining += glow * smoothstep(0.7, 0.85, eaten) * own * 0.7;
	} else if (touch == SPARK) {
		float arc = abs(noise3(p * 1.5 + vec3(0.0, floor(TIME * 6.0) * 3.7, 0.0)) - 0.5) + 0.06 * abs(noise3(p * 7.0) - 0.5);
		shining += glow * smoothstep(0.028, 0.0, arc) * step(0.62, hash3(vec3(floor(TIME * 6.0), 1.0, 4.0)) + 0.3 * heat + 0.12 * fury) * own * 2.2;
		shining += glow * c.pit * 0.16 * own;
	} else if (touch == VENOM) {
		float spot = smoothstep(0.6, 0.72, noise3(p * 1.6 + 12.0)) * own;
		color = mix(color, glow * 0.35, spot * 0.6);
		gloss = mix(gloss, 0.2, spot);
	}

	float maw = along > 0.0 ? 0.0 : step(0.03, COLOR.b) * step(COLOR.b, 0.09);
	color = mix(color, vec3(0.1, 0.014, 0.024) * c.tone * (0.6 + 0.8 * rag), maw);
	gloss = mix(gloss, 0.2 + 0.15 * grit, maw);
	shining *= 1.0 - maw;

	float faint = clamp(dot(normalize(mix(face, NORMAL, 0.3)), VIEW), 0.0, 1.0);
	float edge = pow(1.0 - faint, 3.0);
	if (film > 0.0) {
		vec3 hues = mix(vec3(0.03, 0.42, 0.34), vec3(0.3, 0.08, 0.5), smoothstep(0.35, 0.75, 1.0 - faint + 0.3 * (c.tone - 1.0)));
		shining += hues * film * 0.4 * pow(1.0 - faint, 1.6) * (1.0 - c.pit) * (make == SCALE ? 1.0 : 0.0);
	}
	ALBEDO = color * (1.0 + flash * 0.9);
	ROUGHNESS = gloss;
	CLEARCOAT = tide * 0.8;
	CLEARCOAT_ROUGHNESS = 0.12;
	AO = 1.0 - 0.55 * max(c.pit, nook);
	vec3 ember = mix(glow, vec3(1.0, 0.42, 0.03), heat * 0.2);
	float beat = 0.75 + 0.25 * sin(TIME * 2.1 - along * 0.35);
	float surge = heat * pow(0.5 + 0.5 * sin(along * 0.7 + TIME * 16.0), 3.0);
	EMISSION = shining * gleam * (1.0 - ash);
	EMISSION += ember * COLOR.b * (1.0 - 0.9 * maw) * (0.9 * beat + 1.4 * fury + 2.6 * heat + 3.0 * surge) * (0.6 + 0.6 * c.tone) * gleam * (1.0 - ash) * (1.0 - 0.6 * merge);
	EMISSION += edge * mix(color * 1.2 + vec3(0.05, 0.06, 0.08), ember, 0.15 + 0.35 * fury) * 0.45 * (0.4 + 0.6 * gleam);
	if (make == FUR) {
		EMISSION += pow(1.0 - faint, 2.0) * (high * 0.5 + vec3(0.2, 0.26, 0.55) * boss_dire * smoothstep(-0.3, 0.5, up.y)) * c.tone;
	}
	if (make == METAL) {
		vec3 bounce = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		EMISSION += color * smoothstep(0.1, 0.95, bounce.y) * 0.3 * (1.0 - c.pit);
	}
	float dire = boss_dire * dread;
	float hurt = 0.0;
	for (int i = 0; i < 2; i++) {
		hurt = max(hurt, wounds[i].w * (1.0 - smoothstep(2.5, 5.0, distance(born, wounds[i].xyz) + 1.5 * (rag - 0.5))));
	}
	hurt *= 1.0 - merge;
	ALBEDO *= 1.0 - 0.45 * hurt;
	float much = 0.0;
	for (int i = 0; i < 3; i++) {
		much = max(much, reach(born, cores[i], rag));
	}
	much = max(much * dire, hurt * 0.8);
	if (max(dire, hurt) > 0.0) {
		ALBEDO = max(mix(vec3(dot(ALBEDO, vec3(0.3, 0.59, 0.11))), ALBEDO, 1.0 + marking * dire), 0.0) * (1.0 - 0.22 * dire);
		vec3 hot = mix(glow, vec3(1.0, 0.9, 0.75), 0.14);
		vec2 split_ = torn(p, mix(2.4, 1.1, step(0.001, hurt)), 0.1, much);
		float pulse = 0.72 + 0.28 * sin(TIME * 6.0 - born.y * 0.6);
		EMISSION += (hot * split_.x * 2.6 + glow * glow * split_.y * 0.4) * pulse * gleam * (1.0 - ash);
	}
	if (stone > 0.0) {
		float grain = layers(at * 1.1);
		float front = along > 0.0 ? along / 40.0 : at.y / 17.0;
		float rock = petrified(front, grain);
		vec3 bent = p + (noise3(p * 2.2) - 0.5) * 0.8;
		Cell shard = cells(bent * 0.8, 1.0, 0.0);
		float crack = (1.0 - smoothstep(0.004, 0.03, shard.edge)) * smoothstep(0.4, 0.6, noise3(p * 0.6));
		vec4 chip = rough_at(p, 4.0, pixel) * 0.07 + rough_at(p, 13.0, pixel) * 0.02;
		vec3 raw = bump(NORMAL, px, py, vec2(dot(chip.yzw, rx), dot(chip.yzw, ry)) * blown);
		vec3 slab = rocky(color, 0.45 * grain + 0.35 * grit + 0.35 * shade) * (1.0 - 0.6 * c.pit) * (1.0 - 0.75 * crack);
		slab = mix(slab, vec3(0.78, 0.78, 0.75), max(rim, bevel * 0.4) * 0.6 * rag);
		ALBEDO = mix(ALBEDO, slab, rock);
		NORMAL = normalize(mix(NORMAL, raw, rock));
		ROUGHNESS = mix(ROUGHNESS, 0.92, rock);
		METALLIC *= 1.0 - rock;
		CLEARCOAT *= 1.0 - rock;
		EMISSION = EMISSION * (1.0 - rock) + vec3(1.0, 0.8, 0.35) * petrify_edge(front, grain) * (0.2 + 1.6 * max(crack, c.pit));
	}
	EMISSION += vec3(1.0, 0.25, 0.02) * ash * smoothstep(0.62, 0.7, patch_) * 0.5 * gleam;
}
