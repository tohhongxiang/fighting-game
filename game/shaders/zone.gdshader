shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

#include "floor.gdshaderinc"
#include "hero.gdshaderinc"

const float LINE = 0.15;
const float HALO = 0.45;

uniform vec2 half_size = vec2(4.0);
uniform bool lane = false;
uniform float way = 1.0;
uniform float bend = 0.0;
uniform bool outward = false;
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float drawn : hint_range(0.0, 1.0) = 1.0;
uniform float urgent : hint_range(0.0, 1.0) = 0.0;
uniform float last : hint_range(0.0, 1.0) = 0.0;
uniform bool vast = false;
uniform float later : hint_range(0.0, 1.0) = 0.0;
uniform float answer : hint_range(0.0, 1.0) = 0.0;
uniform vec3 hue : source_color = vec3(1.0, 0.58, 0.05);
uniform float bleach = 0.4;
uniform float cooled : hint_range(0.0, 1.0) = 0.0;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float crack(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + hash(cell + g) - part);
			if (d < near) {
				next = near;
				near = d;
			} else {
				next = min(next, d);
			}
		}
	}
	return next - near;
}

void fragment() {
	vec4 spot = floor_at(SCREEN_UV, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, MODEL_MATRIX, CAMERA_POSITION_WORLD);
	vec2 local = spot.xz;
	vec2 ground = local + MODEL_MATRIX[3].xz;
	vec2 here = (MODEL_MATRIX * vec4(local.x, 0.0, local.y, 1.0)).xz;
	if (bend > 0.0) {
		local = vec2(atan(local.x, local.y) * bend, length(local) - bend);
		local = outward ? local.yx : local;
	}
	vec2 size = half_size * mix(0.92, 1.0, drawn);
	float out_ = lane ? max(abs(local.x) - size.x, abs(local.y) - size.y) : length(local) - size.x;
	float deep = lane ? size.y : size.x;
	float soft = fwidth(out_) + 0.01;
	if (out_ > HALO || spot.w <= 0.0) {
		discard;
	}
	float inside = 1.0 - smoothstep(-soft, 0.0, out_);
	float near = lane ? abs(local.y) : length(local);
	float gap = cooled > 0.0 || near < deep * fill + soft || !lane && fill > 0.1 ? mix(crack(ground * 0.62), crack(ground * 1.7), 0.28) : 1.0;
	float vein = 1.0 - smoothstep(0.02, 0.12, gap);

	if (cooled > 0.0) {
		float bed = 1.0 - smoothstep(0.35, 1.0, near / deep + (0.35 - gap) * 0.5);
		float live = 1.0 - smoothstep(0.0, 0.9, cooled);
		vec3 coal = hue * (vein * 3.4 + 0.35) * live * bed * (0.8 + 0.2 * sin(TIME * 5.0 + ground.x * 2.0));
		ALBEDO = coal * inside * spot.w;
		ALPHA = bed * inside * spot.w * 0.8 * (1.0 - smoothstep(0.75, 1.0, cooled));
	} else {
		float wide = LINE * (1.0 + 0.7 * urgent);
		float line = smoothstep(-wide - soft, -wide, out_) * inside;
		float front = deep * fill;
		float burnt = (1.0 - smoothstep(front - soft, front + soft, near)) * step(0.001, fill);
		float edge = burnt * smoothstep(front - 0.22, front - 0.1, near);
		float tail = burnt * smoothstep(front - 0.3 - 0.22 * deep, front, near);
		vec3 pale = mix(hue, vec3(1.0, 0.9, 0.68), 0.7);
		vec3 heat = mix(hue * hue, hue, 0.35 + 0.15 * urgent * (1.0 + bleach));
		float bars = smoothstep(0.62, 0.7, abs(fract((ground.x + ground.y) * 0.55) * 2.0 - 1.0));
		float body = mix(0.6 + 0.12 * bars, 0.8 + 0.08 * urgent, burnt);
		vec3 glow = heat * mix(0.55, 0.85 + 0.35 * urgent, burnt) * body;
		glow += hue * tail * 0.5;
		glow += mix(hue, pale, 0.45) * vein * burnt * mix(0.9, 2.2, urgent);
		if (lane) {
			float pulse = fract((local.x * way + abs(local.y) * 0.9) * 0.3 - TIME * 1.8);
			float arrow = smoothstep(0.74, 0.8, pulse) * (1.0 - smoothstep(0.94, 0.99, pulse)) * (1.0 - smoothstep(deep * 0.72, deep * 0.8, abs(local.y)));
			glow = mix(glow, pale * 1.25, arrow * 0.85);
			body = max(body, arrow * 0.85);
		} else {
			float reach = mix(1.1, 0.6, fill);
			float shade = (1.0 - smoothstep(reach * 0.4, reach, near / deep)) * smoothstep(0.1, 0.75, fill) * 0.6;
			glow *= 1.0 - shade * (1.0 - 0.75 * vein);
			body = max(body, shade);
		}
		float strong = max(line, edge);
		if (vast) {
			float rows = fract((local.x * way + abs(local.y) * 0.5) * 0.11 - TIME * 0.7);
			float arrow = lane ? smoothstep(0.86, 0.89, rows) * (1.0 - smoothstep(0.96, 0.99, rows)) * smoothstep(0.35, 0.42, abs(fract(local.y / 9.0) - 0.5) * 2.0) : 0.0;
			float run = lane ? local.x * way / size.x * 0.5 + 0.5 : near / deep;
			float rim = exp(-max(-out_, 0.0) * 0.9) * 0.4;
			body = 0.05 + 0.05 * step(run, fill) + rim + arrow * 0.5;
			glow = mix(heat * (0.012 + 0.014 * step(run, fill) + rim), pale * 1.2 * body, arrow);
			strong = line;
		}
		glow *= mix(0.3, 1.0, smoothstep(0.7, 1.4, distance(here, hero_at.xz)));
		glow *= mix(1.0, 0.3, later);
		body *= mix(1.0, 0.3, later);
		strong = mix(strong, line, later);
		glow = mix(glow, pale * mix(mix(2.1, 3.8, last), 1.1, later), strong);
		body = mix(body, 1.0, strong);
		float turn = abs(fract(atan(local.y, local.x) / TAU * 12.0 + TIME * 0.5) * 2.0 - 1.0);
		float reply = answer * smoothstep(-1.1, -1.04, out_) * inside * max(smoothstep(-0.3, -0.24, out_), smoothstep(0.24, 0.32, turn));
		glow = mix(glow, vec3(0.05, 0.72, 0.9) * 1.5, reply);
		body = max(body, reply);
		float halo = (1.0 - smoothstep(0.0, HALO, out_)) * (1.0 - inside) * 0.6;
		float shown = spot.w * drawn;
		ALBEDO = glow * inside * shown;
		ALPHA = max(body * inside, halo) * shown;
	}
}
