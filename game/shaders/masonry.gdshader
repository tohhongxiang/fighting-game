shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"

uniform sampler2D palette : source_color, filter_linear_mipmap;
uniform float tide = -100.0;
global uniform float boss_dire;
instance uniform float bay = 0.0;
varying vec3 own;
varying vec3 at;
varying vec3 face;
varying vec3 eye;
varying flat vec3 size;
varying flat float seed;

const float STOREY = 0.7;
const float LOW = 0.2;
const float BAY = 0.4;

void vertex() {
	own = VERTEX;
	face = NORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * size;
	seed = fract(MODEL_MATRIX[3].x * 0.137 + MODEL_MATRIX[3].z * 0.0731) * 40.0;
}

float line(float d, float wide, float px) {
	return 1.0 - smoothstep(wide, wide + max(px, 0.004), d);
}

vec3 course(vec2 p, vec2 unit, float joint, float px, out float gap, out float own_tone) {
	vec2 cell = p / unit;
	cell.x += 0.5 * mod(floor(cell.y), 2.0);
	vec2 id = floor(cell);
	vec2 part = (fract(cell) - 0.5) * unit;
	vec2 edge = unit * 0.5 - abs(part);
	gap = line(min(edge.x, edge.y), joint, px);
	own_tone = hash3(vec3(id, seed));
	vec2 roll = sign(part) * (1.0 - smoothstep(vec2(joint), vec2(joint * 3.2), edge));
	vec2 lean = vec2(hash3(vec3(id, 3.0)), hash3(vec3(id, 5.0))) - 0.5;
	return vec3(roll * 0.75 + lean * 0.16, 0.0);
}

vec3 room(vec3 metre, vec3 ray, float storey, out float lamp) {
	vec3 unit = vec3(BAY * size.x, storey, 5.0);
	vec3 p = vec3((own.x - bay) * size.x, metre.y - LOW * size.y, 0.0) / unit;
	vec3 d = vec3(ray.xy, -ray.z) / unit;
	vec2 id = floor(p.xy);
	vec3 from = vec3(fract(p.xy), 0.0);
	vec3 hit = (step(vec3(0.0), d) - from) / d;
	float t = min(hit.x, min(hit.y, hit.z));
	vec3 q = from + d * t;
	float who = hash3(vec3(id, seed + 1.0));
	float taste = hash3(vec3(id, seed + 7.0));
	float lit = step(0.74 - 0.2 * boss_dire, who);
	vec3 paper = mix(vec3(0.5, 0.42, 0.32), mix(vec3(0.3, 0.4, 0.42), vec3(0.5, 0.3, 0.26), step(0.66, taste)), step(0.33, taste));
	vec3 color = paper;
	float bulb = 0.0;
	if (t == hit.y) {
		color = d.y > 0.0 ? vec3(0.62) : vec3(0.24, 0.16, 0.11) * (0.8 + 0.4 * step(0.5, fract(q.x * 5.0)));
		bulb = d.y > 0.0 ? 1.0 - smoothstep(0.1, 0.16, length((q.xz - vec2(0.5, 0.45)) * vec2(1.0, 1.4))) : 0.0;
	} else if (t == hit.z) {
		float books = step(0.62, taste) * step(q.y, 0.72) * step(abs(q.x - 0.5), 0.36);
		vec3 spine = 0.2 + 0.5 * vec3(hash3(vec3(floor(q.x * 24.0), floor(q.y * 6.0), 1.0)), hash3(vec3(floor(q.x * 24.0), floor(q.y * 6.0), 2.0)), 0.3);
		color = mix(color, spine * step(0.14, fract(q.y * 6.0)), books);
		float art = step(abs(q.x - 0.35 - 0.3 * who), 0.13) * step(abs(q.y - 0.6), 0.12) * (1.0 - books);
		color = mix(color, vec3(0.12, 0.1, 0.1) + 0.5 * noise3(vec3(q.xy * 14.0, seed)), art);
	} else {
		color *= 0.8 - 0.25 * step(0.4, q.z) * step(q.z, 0.75) * step(q.y, 0.75);
	}
	float near = 0.5 / d.z;
	vec2 s = (from + d * near).xy;
	if (near < t && s.x > 0.0 && s.x < 1.0) {
		float desk = step(s.y, 0.27 + 0.1 * step(0.5, fract(s.x * 1.7 + taste))) * step(0.12, s.x) * step(s.x, 0.9);
		float shade = step(abs(s.y - 0.55), 0.08) * step(abs(s.x - 0.25 - 0.5 * taste), 0.09 - 0.25 * (s.y - 0.55));
		float stem = step(abs(s.x - 0.25 - 0.5 * taste), 0.008) * step(s.y, 0.5);
		color = mix(color, vec3(0.13, 0.1, 0.09), max(desk, stem));
		color = mix(color, vec3(0.9, 0.62, 0.34), shade);
		bulb = max(bulb, shade * 0.7);
	}
	float deep = clamp(q.z, 0.0, 1.0);
	vec3 warm = mix(vec3(1.0, 0.72, 0.4), vec3(0.85, 0.92, 1.0), step(0.93, who));
	lamp = lit;
	vec3 day = color * vec3(0.5, 0.58, 0.72) * mix(0.34, 0.05, sqrt(deep));
	vec3 night = color * warm * mix(1.25, 0.75, deep) + warm * bulb * 2.6;
	vec3 seen = mix(day, night, lit);
	float cover = 0.12 + 0.3 * hash3(vec3(id, seed + 3.0));
	vec2 c = (from + d * (0.04 / max(d.z, 0.01))).xy;
	float drape = max(step(c.x, 0.28 + cover * 0.4), step(0.72 - cover * 0.4, c.x)) * step(0.35, taste);
	float fold = 0.65 + 0.35 * sin(c.x * 95.0 + 1.5 * sin(c.y * 6.0));
	vec3 cloth = mix(vec3(0.56, 0.52, 0.46), paper, 0.5) * fold;
	return mix(seen, cloth * mix(vec3(0.1, 0.11, 0.14), warm * 0.7, lit), drape);
}

void fragment() {
	vec3 n = normalize(face);
	vec3 metre = own * size;
	vec2 cell = floor(UV * 8.0);
	vec3 base = texture(palette, UV).rgb;
	float up = metre.y;
	bool lateral = abs(n.x) > abs(n.z);
	float along = lateral ? metre.z : metre.x;
	float px = max(fwidth(along), fwidth(up));
	float close = 1.0 - smoothstep(0.05, 0.13, px);
	float upright = 1.0 - smoothstep(0.5, 0.75, abs(n.y));
	vec3 p = vec3(along, up, seed + (lateral ? 9.0 : 0.0));
	float broad = layers(p * vec3(0.16, 0.13, 1.0));
	float grain = layers(p * 1.9 + 3.0);
	float high = clamp((own.y - LOW) / STOREY, 0.0, 8.0);
	vec2 spot = vec2(fract((own.x - bay) / BAY) - 0.5, fract(high));
	bool sash = n.z > 0.9 && (abs(own.z - 0.54) < 0.007 || abs(own.z - 0.34) < 0.007) && !(cell.x == 6.0 && cell.y < 2.0);
	vec3 bend = vec3(0.0);
	float wet = 0.0;
	METALLIC = 0.0;
	SPECULAR = 0.4;
	AO = 1.0;
	if (sash) {
		vec3 ray = normalize(metre - eye);
		float storey = STOREY * size.y / max(round(STOREY * size.y / 4.6), 1.0);
		float lamp;
		vec3 seen = room(metre, ray, storey, lamp);
		float blind = 1.0 - step(cell.x, 1.0) * step(6.0, cell.y);
		vec3 slat = vec3(0.42, 0.4, 0.36) * (0.72 + 0.28 * smoothstep(0.1, 0.5, fract(up * 5.0)));
		seen = mix(seen, slat * mix(vec3(0.13, 0.15, 0.19), vec3(1.0, 0.76, 0.46), lamp), blind);
		float film = layers(p * vec3(0.9, 0.6, 1.0));
		float bar = line(abs(fract(along / (BAY * size.x) - bay / BAY) - 0.5) * BAY * size.x, 0.035, px);
		vec2 tilt = vec2(noise3(vec3(p.xy * 0.5, 2.0)), noise3(vec3(p.xy * 0.5, 6.0))) - 0.5;
		bend = vec3(tilt * 0.09, 0.0);
		float glance = 0.05 + 0.95 * pow(1.0 - clamp(-dot(ray, n), 0.0, 1.0), 5.0);
		ALBEDO = mix(vec3(0.02, 0.025, 0.03) + 0.05 * film, vec3(0.3, 0.3, 0.32), bar);
		EMISSION = seen * (1.0 - glance) * (0.75 + 0.25 * film) * (1.0 - bar);
		ROUGHNESS = mix(0.05 + 0.18 * smoothstep(0.5, 0.8, film), 0.6, bar);
		SPECULAR = 0.6;
	} else {
		float gap = 0.0;
		float tone = 0.5;
		vec3 color = base;
		float rough = 0.85;
		bool trim = cell.x == 1.0 && cell.y < 2.0;
		bool ledge = cell.x == 2.0 && cell.y < 2.0;
		bool cloth = own.z > 0.61 && n.y > 0.25 && n.y < 0.96 && !ledge;
		if (abs(n.y) > 0.75 && !trim) {
			vec2 q = own.xz * size.xz;
			float felt = abs(fract(q.x / 2.2 + 0.03 * noise3(vec3(q, 1.0))) - 0.5) * 2.2;
			float puddle = smoothstep(0.52, 0.62, layers(vec3(q * 0.22, seed)));
			color = vec3(0.16, 0.165, 0.18) * mix(0.75, 1.35, layers(vec3(q * 1.7, 4.0)));
			color *= 1.0 - 0.35 * line(felt, 0.03, px) * close;
			color *= 1.0 - 0.45 * puddle;
			rough = mix(0.95, 0.12, puddle);
			wet = puddle;
			bend = slope(vec3(q * 2.0, 0.0)) * 0.5 * (1.0 - puddle) * close;
		} else if (cloth) {
			float weave = 0.93 + 0.07 * sin(along * 130.0) * close;
			color = mix(base, base * base * 1.7, 0.6) * weave * mix(1.0, 0.72, smoothstep(0.5, 0.75, broad + 0.1 * grain));
			BACKLIGHT = color * 0.75;
			rough = 0.95;
		} else if (cell.x == 6.0 && cell.y < 2.0) {
			float plank = abs(fract(along * 3.0) - 0.5) / 3.0;
			color = mix(vec3(0.1, 0.16, 0.17), vec3(0.2, 0.09, 0.07), step(0.5, fract(seed))) * mix(0.8, 1.25, grain);
			color *= 1.0 - 0.4 * line(plank, 0.006, px);
			rough = 0.45;
		} else if (trim || ledge) {
			vec3 lay = course(p.xy + vec2(0.0, 0.31), vec2(ledge ? 2.3 : 9.0, 40.0), 0.012, px, gap, tone);
			bend = lay * close;
			float chip = smoothstep(0.6, 0.8, layers(p * 2.1 + 1.0));
			color = mix(vec3(0.5, 0.49, 0.46), base, 0.5) * mix(0.86, 1.1, grain);
			color = mix(color, vec3(0.32, 0.29, 0.26), chip * 0.55 * close);
			color *= 1.0 - 0.45 * gap * close;
			bend += slope(p * 2.2) * 0.3 * close;
			rough = mix(0.62, 0.9, chip);
		} else {
			float style = own.y < 0.9 || cell.x == 3.0 ? 0.0 : (cell.x == 7.0 || cell.x == 5.0 || fract(seed * 1.7) > 0.45 ? 1.0 : 2.0);
			float fallen = smoothstep(0.6, 0.63, broad * 0.75 + grain * 0.28);
			float bare = style == 2.0 ? fallen : style;
			if (bare < 0.5) {
				if (style == 0.0) {
					bend = course(p.xy, vec2(1.7, 0.72), 0.02, px, gap, tone);
				}
				float hair = rift(p * 0.7, 0.005 + 0.1 * px);
				color = base * (style == 0.0 ? mix(0.78, 1.12, tone) : 1.0) * mix(0.84, 1.12, grain);
				color = mix(color, color * vec3(1.02, 0.93, 0.8), smoothstep(0.4, 0.7, broad));
				color *= 1.0 - 0.4 * max(gap, hair) * close;
				bend = bend * close + slope(p * 2.6) * 0.35 * close;
				rough = 0.86;
			} else {
				bend = course(p.xy, vec2(0.56, 0.2), 0.013, px, gap, tone) * close;
				vec3 clay = mix(vec3(0.33, 0.145, 0.1), vec3(0.3, 0.2, 0.145), fract(seed * 2.3));
				clay = mix(clay, base, 0.42) * mix(0.62, 1.32, tone) * mix(0.82, 1.14, grain);
				clay = mix(clay, clay * vec3(0.42, 0.44, 0.5), step(0.93, tone));
				vec3 lime = mix(vec3(0.34, 0.32, 0.29), base, 0.3);
				color = mix(clay, lime, mix(0.16, gap, close));
				bend += slope(p * 5.0) * 0.45 * close;
				rough = mix(0.72, 0.95, gap);
				if (style == 2.0) {
					float rim = smoothstep(0.6, 0.63, broad * 0.75 + grain * 0.28) - smoothstep(0.63, 0.67, broad * 0.75 + grain * 0.28);
					color *= 1.0 - 0.4 * rim;
				}
			}
			AO *= 1.0 - 0.45 * gap * close;
		}
		float below = clamp((0.16 - spot.y) * STOREY * size.y, 0.0, 9.0);
		float sill = step(0.01, below) * exp(-below * 0.7) * smoothstep(0.27, 0.16, abs(spot.x)) * step(0.5, n.z);
		float lip = exp(-max(0.9 - own.y, 0.0) * size.y * 1.1) * step(own.y, 0.9);
		float run = smoothstep(0.42, 0.75, noise3(vec3(along * 2.6, up * 0.09, seed + 2.0)));
		float soot = run * max(max(sill, lip * 0.8), 0.3 * smoothstep(0.45, 0.7, broad)) * upright;
		color *= mix(vec3(1.0), vec3(0.42, 0.42, 0.46), clamp(soot, 0.0, 1.0));
		AO *= 1.0 - 0.4 * lip * upright * exp(-max(0.9 - own.y, 0.0) * size.y * 1.5);
		float foot = 1.0 - smoothstep(0.0, 3.4, at.y + (broad - 0.5) * 5.0);
		color *= mix(vec3(1.0), vec3(0.45, 0.45, 0.47), foot * upright);
		rough = mix(rough, 0.35, soot * 0.4);
		float line_up = at.y - tide + 0.9 * (broad - 0.5) + 0.3 * grain;
		float slime = 1.0 - smoothstep(0.0, 1.5, line_up);
		color = mix(color, vec3(0.06, 0.085, 0.035) * mix(0.6, 1.6, grain), slime * 0.85);
		rough = mix(rough, 0.22, slime);
		ALBEDO = color * 1.15;
		ROUGHNESS = rough;
	}
	vec3 across = lateral ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	vec3 lean = abs(n.y) > 0.75 ? vec3(bend.x, 0.0, bend.y) : across * bend.x + vec3(0.0, 1.0, 0.0) * bend.y;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * (lean / size) * 0.55);
}
