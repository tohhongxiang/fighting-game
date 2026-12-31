shader_type spatial;
render_mode specular_schlick_ggx, fog_disabled;

#include "noise.gdshaderinc"

const float PITS = 0.45;
uniform vec3 tint : source_color = vec3(0.6, 0.63, 0.7);
uniform float heat = 0.0;
varying vec3 at;
varying vec3 out_way;
varying vec2 data;
varying float high;

void vertex() {
	at = VERTEX * 4.0;
	out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	data = UV2;
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	float px = length(fwidth(at));
	float close = 1.0 - smoothstep(0.06, 0.25, px);
	float broad = layers(at * 0.45 + 6.0);
	float grain = layers(at * 1.6);
	float fine = noise3(at * 9.0);
	vec3 tilt = vec3(0.21, 0.96, 0.17);
	float bed = dot(at, tilt) * 1.5 + 1.1 * noise3(at * 0.7);
	float band = hash3(vec3(floor(bed), 3.0, 8.0));
	float seam = smoothstep(0.12, 0.0, min(fract(bed), 1.0 - fract(bed)));
	float crack = rift(at, 0.012 + 0.08 * px);
	float pit = smoothstep(0.62, 0.74, layers(at * 5.2)) * close;
	float tar = smoothstep(0.35, 0.6, data.y + 0.35 * (grain - 0.5) * step(0.02, data.y));
	float edge = data.x * smoothstep(0.25, 0.55, grain + 0.2 * fine);
	vec3 color = tint * mix(0.52, 1.18, grain) * mix(0.8, 1.12, band) * mix(0.9, 1.1, fine);
	color = mix(color, color * vec3(1.05, 0.86, 0.66), smoothstep(0.48, 0.75, broad) * 0.8);
	color *= 1.0 - 0.32 * seam * mix(0.4, 1.0, close);
	color *= 1.0 - PITS * pit;
	color = mix(color, tint * 1.35 + 0.04, edge * 0.8);
	color *= 1.0 - 0.75 * crack;
	vec3 asphalt = vec3(0.055, 0.06, 0.072) * mix(0.7, 1.4, grain) * mix(0.6, 1.5, fine);
	color = mix(color, asphalt, tar);
	color = mix(color, vec3(0.33, 0.29, 0.235), smoothstep(0.5, 0.95, out_way.y) * smoothstep(0.35, 0.65, broad) * 0.45);
	vec3 bend = slope(at * 1.9) * 0.45 + slope(at * 5.3) * 0.75 * close + slope(at * 13.0) * 0.4 * close + tilt * (seam - 0.3) * 0.12;
	ALBEDO = color;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * bend * mix(1.0, 0.5, tar));
	ROUGHNESS = mix(mix(0.92, 0.7, edge), 0.96, tar);
	SPECULAR = 0.35;
	EMISSION = vec3(1.0, 0.33, 0.05) * heat * (2.4 * exp(-max(high, 0.0) * 1.5) + 2.2 * crack * exp(-max(high, 0.0) * 0.35));
	AO = 1.0 - 0.55 * max(crack, pit * PITS);
}
