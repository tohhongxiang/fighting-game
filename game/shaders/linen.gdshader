shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "noise.gdshaderinc"
#include "key.gdshaderinc"

uniform vec2 size = vec2(2.6, 9.0);
uniform vec3 dye : source_color = vec3(0.36, 0.5, 0.43);
uniform vec3 thread : source_color = vec3(0.86, 0.8, 0.66);
varying vec3 at;
varying float fold;

float sway(vec2 p, float who) {
	float drop = 1.0 - p.y / size.y;
	return (sin(p.x * 4.2 + who + drop * 1.3) * 0.16 + sin(p.x * 9.0 + who * 2.0) * 0.05) * (0.35 + 0.65 * drop) + sin(TIME * 0.7 + who + drop * 2.4) * 0.22 * drop * drop;
}

void vertex() {
	at = VERTEX + vec3(0.0, size.y * 0.5, 0.0);
	float who = NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z;
	fold = sway(at.xy, who);
	VERTEX.z += fold;
	NORMAL = normalize(vec3(fold - sway(at.xy + vec2(0.05, 0.0), who), fold - sway(at.xy + vec2(0.0, 0.05), who), 0.05));
}

float mark(vec2 p) {
	p.x = abs(p.x);
	float d = max(length(p / vec2(0.46, 0.62)) - 1.0, -p.y - 0.5) * 0.46;
	d = min(d, line(p, vec2(0.0, -0.2), vec2(0.0, -0.75), 0.2));
	d = min(d, min(line(p, vec2(0.25, 0.42), vec2(0.72, 0.62), 0.09), line(p, vec2(0.72, 0.62), vec2(0.78, 1.15), 0.055)));
	d = max(d, 0.075 - length(p - vec2(0.2, 0.08)));
	return max(d, 0.06 - length(p - vec2(0.09, -0.78)));
}

void fragment() {
	vec2 p = at.xy;
	float half_ = size.x * 0.5;
	float rim = half_ - abs(p.x);
	float d = mark((p - vec2(0.0, size.y * 0.58)) / 0.95) * 0.95;
	d = min(d, key(vec2(p.x / 0.65, (p.y - 1.1) / 0.55), 0.07) * 0.55);
	d = min(d, key(vec2(p.x / 0.65, (p.y - size.y + 1.2) / 0.55), 0.07) * 0.55);
	d = min(d, abs(rim - 0.17) - 0.035);
	float gold = 1.0 - smoothstep(-0.012, 0.012, d);
	float weave = 0.86 + 0.14 * sin(p.x * 260.0) * sin(p.y * 260.0);
	float fray = p.y - 0.25 - 0.2 * noise3(vec3(p.x * 9.0, 1.0, 2.0));
	ALPHA = step(0.0, fray);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 cloth = mix(dye * dye, thread * thread * 0.8, gold) * weave * (0.75 + 0.5 * layers(vec3(p * 1.4, 3.0)));
	ALBEDO = cloth;
	BACKLIGHT = cloth * mix(2.6, 0.4, gold);
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
}
