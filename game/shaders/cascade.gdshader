shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never;

#include "water.gdshaderinc"

uniform bool flat_ = false;
varying float down;

float torrent(float x, float fall, float dense) {
	vec3 p = vec3(x * dense, fall * dense * 0.75 - clock * 2.6 * sqrt(dense), clock * 0.5 + dense);
	return noise3(p) * 0.6 + noise3(p * vec3(2.3, 1.9, 1.0) + 5.0) * 0.4;
}

void vertex() {
	down = UV.y;
	if (!flat_) {
		float bulge = noise3(vec3(UV.x * 4.0, sqrt(UV.y) * 3.0 - clock * 2.4, 3.0)) - 0.5;
		VERTEX.x *= 1.0 - 0.3 * sqrt(UV.y);
		VERTEX += vec3(bulge * 0.5 * UV.y, 0.0, bulge * 0.7 * UV.y);
	}
}

void fragment() {
	float foam;
	float solid;
	vec2 push;
	if (flat_) {
		vec2 out_ = UV * 2.0 - 1.0;
		float far = length(out_);
		foam = lather(out_ * 2.6, normalize(out_ + 0.001) * 1.8, 1.0 - smoothstep(0.15, 0.95, far));
		solid = foam;
		push = vec2(0.0);
	} else {
		float fall = sqrt(down) * 3.0;
		float x = UV.x * 3.4;
		float broad = torrent(x, fall, 1.5);
		float small = torrent(x + 3.0, fall, 4.0);
		float drops = torrent(x + 7.0, fall, 9.0);
		float mass = broad * 0.5 + small * 0.33 + drops * 0.17;
		float edge = (0.5 - abs(UV.x - 0.5)) * 2.0;
		float body = smoothstep(0.0, 0.5, edge) * mix(1.0, 0.8, down) + (mass - 0.5) * mix(0.7, 1.9, down);
		solid = smoothstep(0.12, 0.42, body) * smoothstep(0.0, 0.03, down) * (1.0 - smoothstep(0.92, 1.0, down) * 0.6);
		foam = smoothstep(mix(0.52, 0.32, down), mix(0.68, 0.56, down), mass);
		solid *= mix(mix(0.8, 0.55, down), 0.92, foam);
		push = vec2(small - 0.5, broad - 0.5);
	}
	vec3 scene = textureLod(screen, SCREEN_UV + push * 0.035, 1.0).rgb;
	ALBEDO = vec3(0.55, 0.65, 0.66) * foam;
	EMISSION = (scene * vec3(0.55, 0.85, 0.84) + vec3(0.01, 0.05, 0.05)) * (1.0 - foam);
	NORMAL = normalize(NORMAL + vec3(push * 1.2, 0.0));
	ROUGHNESS = mix(0.12, 0.9, foam);
	SPECULAR = 0.35;
	ALPHA = solid;
}
