shader_type spatial;
render_mode specular_schlick_ggx;

#include "relic.gdshaderinc"

uniform float glow = 1.0;
varying vec3 at;
varying vec3 way;

void vertex() {
	at = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	way = NORMAL;
}

void fragment() {
	int kind = int(round(UV.y * 8.0));
	float edge = UV.x;
	float px = length(fwidth(at));
	float close = 1.0 - smoothstep(0.03, 0.12, px);
	vec3 n = normalize(way);
	vec3 tint = COLOR.rgb;
	vec3 bend = vec3(0.0);
	float grain = layers(at * 3.0);
	float worn = max(edge * smoothstep(0.3, 0.5, noise3(at * 5.0)), smoothstep(0.68, 0.72, layers(at * 2.2 + 5.0)));
	float grime = smoothstep(0.45, 0.8, layers(vec3(at.x * 2.0, at.y * 0.5, at.z * 2.0)));
	METALLIC = 0.0;
	SPECULAR = 0.5;
	if (kind == 0) {
		float rough;
		ALBEDO = weathered(at, n, edge, tint, px, rough, bend);
		ROUGHNESS = rough;
	} else if (kind == 2) {
		float brush = noise3(vec3(at.xz * 60.0, at.y * 1.5)) * close;
		ALBEDO = tint * mix(0.75, 1.1, grain) * (1.0 - 0.3 * grime) + 0.22 * edge * worn;
		METALLIC = 0.9 - 0.4 * grime;
		ROUGHNESS = 0.26 + 0.14 * brush + 0.35 * grime - 0.1 * edge;
	} else if (kind == 3) {
		float along = abs(n.x) > 0.8 ? at.z : at.x;
		float ring = layers(vec3(along * 0.7, at.y * 9.0, at.z * 9.0));
		float line = noise3(vec3(along * 1.3, at.y * 40.0, at.z * 40.0)) * close;
		ALBEDO = tint * mix(0.55, 1.2, ring) * mix(0.8, 1.05, line);
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.41, 0.39) * mix(0.7, 1.1, ring), 0.35 + 0.4 * worn);
		ROUGHNESS = 0.78;
	} else if (kind == 4) {
		ALBEDO = tint;
		EMISSION = tint * glow * (0.75 + 0.25 * n.y * n.y);
		ROUGHNESS = 0.3;
	} else {
		vec3 paint = tint;
		if (kind == 5) {
			float stripe = fract((at.x + at.y + at.z) * 1.6);
			paint = mix(tint, vec3(0.03, 0.03, 0.035), clamp((abs(stripe - 0.5) - 0.25) / max(px * 1.6, 0.01) + 0.5, 0.0, 1.0));
		}
		float rust = smoothstep(0.62, 0.7, layers(at * 1.6 + 13.0) + 0.12 * edge);
		paint *= mix(0.8, 1.08, grain) * (1.0 - 0.45 * grime);
		paint = mix(paint, vec3(0.24, 0.12, 0.06) * mix(0.6, 1.3, noise3(at * 11.0)), rust * 0.8);
		ALBEDO = mix(paint, vec3(0.5, 0.52, 0.55), worn * edge);
		METALLIC = worn * edge * 0.8;
		ROUGHNESS = mix(0.42, 0.9, max(rust, grime));
		bend = slope(at * 6.0) * 0.4 * rust * close;
	}
	if (kind != 4) {
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * bend);
	}
}
