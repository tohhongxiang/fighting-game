shader_type spatial;
render_mode diffuse_burley, cull_disabled, fog_disabled, depth_draw_always;
stencil_mode write, compare_always, 0;

#include "water.gdshaderinc"
#include "coast.gdshaderinc"
#include "hero.gdshaderinc"

uniform float front = 0.0;
uniform float tall = 3.0;
uniform float broken : hint_range(0.0, 1.0) = 0.0;
uniform float drain : hint_range(0.0, 1.0) = 0.0;
uniform vec3 sun = vec3(0.0, 0.7, -0.7);
varying vec2 rest;
varying vec3 slant;
varying vec2 here;
varying vec2 spot;
const float ROUND = 32.0;

float brink(float turn) {
	return 1.0 / length(vec2(sin(turn) / 37.0, cos(turn) / 47.0)) - RADIUS;
}

const float CREST = 2.4;
const int KNOTS = 11;
const vec3 CURL[KNOTS] = {vec3(0.0, 2.4, 0.0), vec3(1.0, 0.9, 0.1), vec3(2.0, 0.2, 0.4), vec3(2.8, 0.35, 0.76), vec3(3.5, 1.5, 0.93), vec3(4.2, 2.9, 0.72), vec3(4.9, 1.9, 1.02), vec3(5.9, 0.0, 1.0), vec3(7.6, -2.6, 0.6), vec3(10.0, -6.2, 0.2), vec3(13.0, -10.6, 0.0)};

float edge_at(float x) {
	return front + 1.5 * sin(x * 0.21) + 0.8 * sin(x * 0.47 + 1.7) + 0.9 * (noise3(vec3(x * 0.16, 3.0, clock * 0.25)) - 0.5) + 0.7 * (noise3(vec3(x * 0.55, 8.0, clock * 0.6)) - 0.5);
}

vec2 curled(float behind) {
	int i = 1;
	while (i < KNOTS - 1 && CURL[i].x < behind) {
		i++;
	}
	vec3 a = CURL[i - 1];
	vec3 b = CURL[i];
	vec2 into = (b.yz - CURL[max(i - 2, 0)].yz) / (b.x - CURL[max(i - 2, 0)].x);
	vec2 out_ = (CURL[min(i + 1, KNOTS - 1)].yz - a.yz) / (CURL[min(i + 1, KNOTS - 1)].x - a.x);
	float wide = b.x - a.x;
	float u = clamp((behind - a.x) / wide, 0.0, 1.0);
	float u2 = u * u;
	float u3 = u2 * u;
	return (2.0 * u3 - 3.0 * u2 + 1.0) * a.yz + (u3 - 2.0 * u2 + u) * wide * into + (3.0 * u2 - 2.0 * u3) * b.yz + (u3 - u2) * wide * out_;
}

vec4 surge(vec2 p) {
	float behind = edge_at(p.x) - p.y;
	float ends = smoothstep(1.64, 1.5, abs(p.x) / ROUND) * smoothstep(3.0, -2.0, front - brink(p.x / ROUND));
	float peak = tall * ends * (0.72 + 0.12 * (1.0 + sin(p.x * 0.42 + 0.6)) + 0.4 * noise3(vec3(p.x * 0.3, clock * 0.5, 2.0)));
	vec2 roll = curled(max(behind, 0.0));
	roll += vec2(1.6, -0.12) * (noise3(vec3(p.x * 1.1, clock * 1.6, 6.0)) + 0.6 * noise3(vec3(p.x * 3.1, clock * 2.6, 2.0)) - 0.8) * exp(-(behind - 4.2) * (behind - 4.2) * 1.6);
	float bore = smoothstep(-0.1, 2.6, behind) * mix(1.0, exp(-(behind - 3.0) * 0.3), step(3.0, behind));
	float hook = (1.0 - broken) * smoothstep(0.5, 3.5, peak) * step(0.0, behind) * step(behind, 13.0);
	vec3 right;
	vec3 back;
	vec3 small = chop(p, right, back) * smoothstep(0.6, 3.0, behind) * (1.0 - drain);
	float torn = broken * 0.5 * (noise3(vec3(p * 0.9, clock * 3.0)) - 0.5) * bore;
	float y = peak * (mix(bore, roll.y, 1.0 - broken) + torn) + 0.34 * smoothstep(0.0, 1.6, behind) * (1.0 - drain) * ends;
	float lean = hook * (roll.x - CREST + behind) * smoothstep(1.0, 6.0, peak);
	return vec4(small.x, y + small.y * 0.8, lean + small.z, behind);
}

void vertex() {
	rest = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	float turn = rest.x / ROUND;
	vec3 side = vec3(cos(turn), 0.0, -sin(turn));
	vec3 out_ = vec3(sin(turn), 0.0, cos(turn));
	vec4 at = surge(rest);
	vec3 right = vec3(0.15, 0.0, 0.0) + surge(rest + vec2(0.15, 0.0)).xyz - at.xyz;
	vec3 back = vec3(0.0, 0.0, 0.15) + surge(rest + vec2(0.0, 0.15)).xyz - at.xyz;
	slant = normalize(cross(back, right));
	slant = side * slant.x + vec3(0.0, slant.y, 0.0) + out_ * slant.z;
	here = at.yw;
	vec3 place = vec3(HUB.x, at.y - 0.06, HUB.y) + out_ * (RADIUS + rest.y + at.z) + side * at.x;
	spot = place.xz;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(place, 1.0)).xyz;
}

void fragment() {
	float veil = clear_of_hero(VERTEX, VIEW_MATRIX);
	if (here.y < 0.0 || veil < 0.25) {
		discard;
	}
	float high = clamp(here.x / max(tall, 0.5), 0.0, 1.0);
	float top = smoothstep(4.0, 6.0, here.y);
	vec2 flow = mix(vec2(0.0, 4.5), vec2(0.3, 1.1), top);
	vec2 along = vec2(rest.x, rest.y - front * mix(1.0, 0.55, top));
	vec2 fine = grain(along, flow) * 0.34;
	vec3 up = normalize(normalize(slant) + vec3(fine.x, 0.0, fine.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(up, 0.0)).xyz);
	NORMAL *= sign(dot(NORMAL, VIEW));
	vec2 tilt = NORMAL.xy - (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;

	float path;
	float deep;
	vec3 under;
	vec3 scene = beneath(SCREEN_UV, VERTEX, tilt, 0.06, 0.0, INV_PROJECTION_MATRIX, INV_VIEW_MATRIX, path, deep, under);
	scene *= 1.0 + caustic(under.xz * 1.2) * 1.1 * smoothstep(0.0, 0.5, deep);
	vec3 clear = exp(-path * EXTINCTION * 3.0);
	float whole = 1.0 - broken;
	float face = smoothstep(0.5, 1.4, here.y) * smoothstep(4.2, 3.2, here.y) * smoothstep(0.8, 2.6, tall);

	float lip = smoothstep(3.7, 4.2, here.y) * smoothstep(6.6, 5.0, here.y) * smoothstep(0.8, 2.6, tall);
	float veins = 0.42 * face * smoothstep(0.35, 0.75, noise3(vec3(rest.x * 1.3, here.y * 0.35 - clock * 1.5, 5.0)));
	float trail = 0.8 * exp(-max(here.y - 5.0, 0.0) * mix(0.3, 0.16, broken)) * smoothstep(4.4, 5.4, here.y);
	float rim = 1.0 - smoothstep(0.3, 1.3, here.y);
	float touch_ = (1.0 - smoothstep(0.0, 0.3, deep)) * smoothstep(4.0, 5.0, here.y) * 0.55;
	float churn = broken * smoothstep(7.0, 2.0, here.y);
	float thick = max(max(max(lip, veins), max(trail, touch_)), max(rim, churn * 0.95)) * (1.0 - 0.55 * drain);
	float foam = lather(along * vec2(1.3, mix(0.5, 1.3, top)), flow, clamp(thick, 0.0, 1.0)) * step(0.04, thick) * 0.94;
	float rush = noise3(vec3(rest.x * 1.4, here.y * 0.9 + clock * 2.4, 1.0)) * 0.55 + noise3(vec3(rest.x * 4.2, here.y * 1.7 + clock * 4.0, 7.0)) * 0.3 + noise3(vec3(rest.x * 11.0, here.y * 4.0 + clock * 6.0, 3.0)) * 0.15;
	float cap = smoothstep(3.6, 4.1, here.y) * smoothstep(7.4, 4.4, here.y) * smoothstep(0.8, 2.6, tall) * whole;
	foam = max(foam * (1.0 - 0.8 * cap), smoothstep(0.62, 0.8, rush + 0.36 * cap) * step(0.01, cap));

	float gone = smoothstep(drain * 1.25 - 0.18, drain * 1.25, noise3(vec3(spot * 0.6, 4.0)) * 0.7 + noise3(vec3(rest * 2.1, 9.0)) * 0.3 + 0.001);
	float wet = smoothstep(0.0, 0.5, here.y) * mix(1.0, gone, step(0.001, drain));
	float shine = fresnel(NORMAL, VIEW);
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	float behind = 0.35 + 0.65 * pow(max(dot(view, normalize(sun * vec3(1.0, 0.25, 1.0))), 0.0), 2.0);
	vec3 murk = mix(DEEP, SHALLOW, (0.25 + 0.75 * high) * (1.0 - 0.8 * face * (1.0 - high)));
	vec3 body = scene * clear * (1.0 - 0.75 * face) + murk * (1.0 - clear.g * (1.0 - face));
	body += vec3(0.03, 0.25, 0.21) * smoothstep(0.5, 1.0, high) * behind * whole * (0.6 + 0.6 * caustic(along * 0.8));
	body *= 1.0 - 0.35 * face * smoothstep(0.3, 0.7, noise3(vec3(rest.x * 2.6, here.y * 0.5 - clock * 2.0, 11.0)));
	ALBEDO = vec3(0.72, 0.8, 0.8) * foam * mix(1.0, 0.55 + 0.75 * rush, cap);
	EMISSION = mix(body, mirrored(spot, up.xz * 1.5), shine * (1.0 - 0.8 * max(face, high))) * (1.0 - foam);
	RADIANCE = vec4(0.0, 0.0, 0.0, 1.0);
	ROUGHNESS = mix(0.08, 0.9, foam);
	SPECULAR = mix(0.35, 0.1, foam);
	ALPHA = wet * mix(1.0, 0.45, smoothstep(7.5, 11.0, here.y)) * veil;
}
