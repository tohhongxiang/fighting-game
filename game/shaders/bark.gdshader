shader_type spatial;
render_mode diffuse_burley, world_vertex_coords;

#include "noise.gdshaderinc"
#include "wind.gdshaderinc"

uniform vec3 dark : source_color = vec3(0.16, 0.13, 0.11);
uniform vec3 pale : source_color = vec3(0.55, 0.5, 0.44);
uniform vec3 moss : source_color = vec3(0.32, 0.38, 0.18);
uniform float mossy = 0.5;
uniform float drowned = 0.0;
instance uniform float burn = 0.0;
varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = VERTEX;
	out_way = NORMAL;
	VERTEX += lean(VERTEX, TIME);
}

void fragment() {
	float close = 1.0 - smoothstep(0.03, 0.16, length(fwidth(at)));
	vec3 q = vec3(cos(UV.x * TAU) * UV2.x, UV.y * 0.2, sin(UV.x * TAU) * UV2.x) * 4.2;
	q.y += 0.25 * noise3(at * 1.1);
	float ridge = abs(noise3(q) - 0.5) * 2.0;
	float fine = noise3(q * vec3(3.7, 6.0, 3.7) + 9.0);
	float high = smoothstep(0.02, 0.42, ridge) * 0.75 + fine * 0.25 * close;
	float blot = layers(at * 0.7);
	vec3 way = normalize(out_way);
	float grow = mossy * (0.55 + 0.75 * way.y + 0.9 * (1.0 - smoothstep(0.0, 6.0, at.y)));
	float green = smoothstep(-0.12, 0.12, grow + blot - 0.95 - 0.3 * high);
	vec3 color = mix(dark, pale, clamp(high * 0.9 + 0.35 * (blot - 0.5), 0.0, 1.0));
	color = mix(color, moss * mix(0.55, 1.35, noise3(at * 7.0) * close + 0.5 * (1.0 - close)), green);
	float lichen = smoothstep(0.62, 0.7, noise3(at * 2.3 + 40.0)) * (1.0 - green) * close;
	color = mix(color, vec3(0.62, 0.66, 0.55), lichen * 0.45);
	float tide = drowned * (1.0 - smoothstep(0.5, 1.5 + blot, at.y));
	color *= mix(1.0, 0.42, tide);
	float char_ = smoothstep(0.0, 0.6, burn);
	color = mix(color, vec3(0.02, 0.018, 0.018) * (0.5 + high), char_);
	float level = (high * 0.06 + green * 0.03) * close;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = cross(py, NORMAL);
	vec3 ry = cross(NORMAL, px);
	float det = dot(px, rx);
	vec3 rise = (dFdx(level) * rx + dFdy(level) * ry) * sign(det) / max(abs(det), 1e-9);
	NORMAL = normalize(NORMAL - rise / max(1.0, length(rise)));
	ALBEDO = color * COLOR.r;
	AO = COLOR.r * mix(0.45, 1.0, high);
	AO_LIGHT_AFFECT = 0.3;
	ROUGHNESS = mix(mix(0.92, 0.75, high), 0.28, tide);
	SPECULAR = mix(0.25, 0.5, tide);
	EMISSION = vec3(1.0, 0.24, 0.02) * char_ * (1.0 - high) * (1.6 + sin(TIME * 7.0 + at.y * 3.0)) * (1.0 - smoothstep(0.75, 1.0, burn) * 0.7);
}
