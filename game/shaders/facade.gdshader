shader_type spatial;

#include "noise.gdshaderinc"
#include "grain.gdshaderinc"
#include "line.gdshaderinc"

uniform vec3 sky : source_color = vec3(0.85, 0.9, 0.95);
uniform float dusk = 0.0;
uniform vec3 sun = vec3(-0.5, 0.6, -0.5);
varying vec3 at;
varying vec3 own;
varying vec3 face;
varying flat vec3 size;
varying flat float seed;

const float STOREY = 4.4;
const float DEEP = 7.0;
const float FIN = 0.26;

void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	own = VERTEX * size;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	seed = fract(MODEL_MATRIX[3].x * 0.1373 + MODEL_MATRIX[3].z * 0.0731) * 60.0;
}

float comb(float p, float wide, float px) {
	return line(abs(fract(p + 0.5) - 0.5), wide, px);
}

vec3 office(vec2 p, vec3 d, vec2 id, float lit, float sunny, out float lamp) {
	vec3 from = vec3(p, 0.0);
	vec3 hit = (step(vec3(0.0), d) - from) / d;
	float t = min(hit.x, min(hit.y, hit.z));
	vec3 q = from + d * t;
	float who = hash3(vec3(id, seed + 1.0));
	float taste = hash3(vec3(id.y, seed, 7.0));
	vec3 paper = mix(vec3(0.62, 0.6, 0.55), mix(vec3(0.36, 0.44, 0.46), vec3(0.6, 0.42, 0.26), step(0.6, taste)), step(0.45, who));
	vec3 color = paper;
	lamp = 0.0;
	if (t == hit.y) {
		vec2 tile = q.xz * vec2(4.0, 3.0);
		color = d.y > 0.0 ? vec3(0.7) * (1.0 - 0.25 * step(0.94, max(fract(tile.x * 2.0), fract(tile.y * 2.0)))) : mix(vec3(0.2, 0.21, 0.24), vec3(0.34, 0.27, 0.2), step(0.5, taste));
		lamp = d.y > 0.0 ? step(abs(fract(tile.x) - 0.5), 0.1) * step(abs(fract(tile.y) - 0.5), 0.36) : 0.0;
	} else if (t == hit.z) {
		float door = step(abs(q.x - 0.2 - 0.6 * who), 0.07) * step(q.y, 0.72);
		float shelf = step(0.55, taste) * step(q.y, 0.62) * step(abs(q.x - 0.75 + 0.5 * who), 0.2);
		color = mix(color, vec3(0.16, 0.13, 0.11), door);
		color = mix(color, vec3(0.2) + 0.45 * hash3(vec3(floor(q.x * 34.0), floor(q.y * 8.0), who)), shelf);
	} else {
		color *= 0.85;
	}
	for (int i = 0; i < 2; i++) {
		float near = (0.3 + 0.34 * float(i)) / d.z;
		vec2 s = (from + d * near).xy;
		if (near < t && s.x > 0.0 && s.x < 1.0) {
			float slot = floor(s.x * 4.0 + float(i) * 0.5);
			float part = fract(s.x * 4.0 + float(i) * 0.5);
			float own_ = hash3(vec3(slot, id + float(i)));
			float desk = step(s.y, 0.23) * step(0.1, part) * step(part, 0.95);
			float screen_ = step(abs(s.y - 0.31), 0.05) * step(abs(part - 0.4), 0.14) * step(0.3, own_);
			float body = step(length((vec2(part, s.y) - vec2(0.72, 0.4)) * vec2(1.5, 3.2)), 0.12) + step(abs(part - 0.72), 0.1) * step(s.y, 0.36);
			color = mix(color, vec3(0.12, 0.12, 0.14), max(desk, clamp(body, 0.0, 1.0) * step(0.72, own_)));
			color = mix(color, vec3(0.35, 0.6, 0.9) * 1.4, screen_ * mix(0.25, 1.0, lit));
			lamp *= 1.0 - max(desk, screen_);
		}
	}
	float deep = clamp(q.z, 0.0, 1.0);
	return color * mix((vec3(0.5, 0.58, 0.7) * mix(0.4, 0.05, sqrt(deep)) + vec3(1.3, 1.0, 0.7) * sunny * step(q.y, 0.02) * step(q.z, 0.34)), mix(vec3(1.0, 0.8, 0.55), vec3(0.9, 0.96, 1.0), step(0.6, taste)) * mix(1.0, 0.62, deep), lit);
}

void fragment() {
	vec3 n = normalize(face);
	vec3 ray = normalize(at - CAMERA_POSITION_WORLD);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (n.y > 0.5) {
		vec2 rim = size.xz * 0.5 - abs(own.xz);
		float edge = min(rim.x, rim.y);
		float px = max(fwidth(at.x), fwidth(at.z));
		float puddle = smoothstep(0.54, 0.6, fbm(at.xz * 0.21 + seed));
		float felt = comb(at.x / 2.4, 0.012, px / 2.4) + comb(at.z / 9.0, 0.004, px / 9.0);
		vec3 roof = mix(vec3(0.2, 0.21, 0.23), vec3(0.33, 0.32, 0.3), fract(seed * 1.7)) * mix(0.7, 1.3, fbm(at.xz * 0.9));
		roof *= (1.0 - 0.35 * min(felt, 1.0)) * (1.0 - 0.5 * puddle) * mix(0.55, 1.0, smoothstep(0.5, 1.6, edge));
		ALBEDO = mix(roof, vec3(0.46, 0.47, 0.49), line(edge, 0.55, px));
		ROUGHNESS = mix(0.92, 0.08, puddle * step(0.6, edge));
	} else {
		bool lateral = abs(n.x) > 0.5;
		float half_ = lateral ? size.z : size.x;
		float along = (lateral ? own.z : own.x) + half_ * 0.5;
		float up = own.y + size.y * 0.5;
		float high = size.y - up;
		float style = floor(fract(seed * 0.83) * 3.0);
		float unit = half_ / max(round(half_ / (style == 2.0 ? 2.1 : 1.55)), 1.0);
		float storey = size.y / max(round(size.y / STOREY), 1.0);
		vec3 d = vec3(lateral ? ray.z : ray.x, ray.y, max(-dot(ray, n), 0.02));
		vec2 px = vec2(fwidth(along), fwidth(up)) + 0.0001;
		float close = 1.0 - smoothstep(0.1, 0.35, max(px.x, px.y));
		vec2 slide = clamp(d.xy / d.z, vec2(-4.0), vec2(4.0)) * FIN * vec2(1.0, 0.6);
		vec2 out_ = vec2(along, up) - slide;
		float wide = style == 2.0 ? 0.13 : 0.05;
		float front_ = comb(out_.x / unit, wide / unit, px.x / unit);
		float side = mix(min(abs(slide.x) / unit, 1.0), abs(floor(out_.x / unit) - floor(along / unit)), close) * (1.0 - front_);
		float band = style == 1.0 ? 0.42 : 0.14;
		float ledge = line(abs(fract(out_.y / storey + 0.5) - 0.5) * storey, band, px.y);
		float under = mix(min(abs(slide.y) / storey, 1.0), abs(floor(out_.y / storey) - floor(up / storey)), close) * (1.0 - ledge);
		float metal = max(max(front_, side), max(ledge, under));
		metal = max(metal, max(line(min(along, half_ - along), 0.45, px.x), line(high, 2.2, px.y)));
		vec2 pane = floor(vec2(along / unit, up / storey));
		float tone = hash3(vec3(pane, seed));
		float rise = fract(up / storey);
		float spandrel = line(rise * storey, 0.85, px.y);
		vec2 id = vec2(floor(pane.x / 4.0), pane.y);
		vec3 unit3 = vec3(unit * 4.0, storey * 0.81, DEEP);
		vec2 in_room = vec2(fract(along / (unit * 4.0)), clamp((rise - 0.19) / 0.81, 0.001, 0.999));
		float hall = step(-0.2, at.y) * step(at.y, 4.3);
		float lit = max(step(0.86, hash3(vec3(id, seed + 9.0))), step(0.93, hash3(vec3(id.y, seed, 3.0))));
		lit = max(lit, hall);
		float lamp = 0.12;
		vec3 room = mix(vec3(0.05, 0.06, 0.075), vec3(0.42, 0.36, 0.29), lit);
		if (max(px.x, px.y) < 0.28) {
			room = office(in_room, d / unit3, id, lit, step(0.05, dot(n, sun)), lamp);
		}
		float drop = hash3(vec3(pane.x, id.y, seed + 4.0));
		float blind = step(0.55, drop) * step(1.0 - (drop - 0.55) * 1.7, in_room.y) * (1.0 - hall);
		vec3 slat = vec3(0.55, 0.54, 0.5) * (0.75 + 0.25 * sin(up * 60.0) * close);
		room = mix(room, slat * mix(vec3(0.16, 0.19, 0.24), vec3(0.95, 0.76, 0.5), lit * 0.8), blind);
		room *= mix(vec3(1.0), vec3(0.62, 0.42, 0.24), lit * dusk);
		lamp *= lit * (1.0 - blind);
		vec3 coat = style == 0.0 ? vec3(0.13, 0.25, 0.35) : style == 1.0 ? vec3(0.17, 0.225, 0.29) : vec3(0.13, 0.26, 0.27);
		float streak = fbm(vec2(along * 1.1, up * 0.13) + seed);
		float grime = smoothstep(0.52, 0.9, streak) * 0.3 + 0.35 * smoothstep(1.2, 0.0, rise * storey - 0.85) * fbm(vec2(along * 2.0, up));
		vec2 lean = vec2(tone, fract(tone * 17.0)) - 0.5;
		vec2 dish = (vec2(fract(along / unit), rise) - 0.5) * vec2(0.016, 0.022);
		vec3 tilt = lateral ? vec3(0.0, lean.y * 0.03 + dish.y, lean.x * 0.03 + dish.x) : vec3(lean.x * 0.03 + dish.x, lean.y * 0.03 + dish.y, 0.0);
		vec3 bent = normalize(n + tilt + 0.02 * (vec3(fbm(vec2(along, up) * 0.5 + seed), fbm(vec2(up, along) * 0.5 + seed), 0.5) - 0.5));
		float glance = 0.16 + 0.76 * pow(1.0 - d.z, 5.0);
		vec3 frame = style == 0.0 ? vec3(0.075, 0.085, 0.1) : style == 1.0 ? vec3(0.2, 0.205, 0.21) : vec3(0.15, 0.105, 0.07);
		frame *= mix(0.8, 1.1, fbm(vec2(along, up) * 0.8 + seed)) * mix(1.0, 0.72, grime);
		frame *= 1.0 - 0.45 * max(side, under) * (1.0 - max(front_, ledge));
		frame *= mix(1.0, 0.6 + 0.4 * smoothstep(0.3, 0.6, fract(high * 4.0)), step(high, 2.0) * step(0.3, high) * close);
		ALBEDO = mix(mix(coat * (0.86 + 0.28 * tone), vec3(0.24, 0.235, 0.22), grime * 0.35), frame, metal);
		METALLIC = mix(0.88 - 0.3 * grime, style == 1.0 ? 0.0 : 0.5, metal);
		ROUGHNESS = mix(0.03 + 0.2 * grime, 0.55, metal);
		NORMAL = normalize((VIEW_MATRIX * vec4(mix(bent, n, metal), 0.0)).xyz);
		vec3 inside = mix(room * (1.0 - glance) * vec3(0.86, 0.96, 0.98), coat * 0.02, spandrel);
		inside += lamp * vec3(1.0, 0.9, 0.74) * mix(1.7, 1.2, dusk) * (1.0 - spandrel);
		EMISSION = inside * (1.0 - metal) * mix(1.0, 0.75, grime);
		AO = 1.0 - 0.3 * max(side, under);
	}
	float sink = smoothstep(-4.0, -46.0, at.y);
	EMISSION += sky * 0.10 * sink;
}
