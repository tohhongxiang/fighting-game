shader_type spatial;
render_mode specular_schlick_ggx;

#include "surface.gdshaderinc"

global uniform float cue;
uniform vec3 react : source_color = vec3(0.0);
uniform float stripe = 0.0;
uniform float only = -1.0;
uniform vec3 tint : source_color = vec3(1.0);
varying vec3 own;
varying vec3 out_way;
varying float foot;
varying vec2 data;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	own = VERTEX * size;
	out_way = NORMAL;
	foot = VERTEX.y * size.y;
	own += INSTANCE_CUSTOM.y * 37.0;
	data = UV2;
}

void fragment() {
	float px = length(fwidth(own));
	vec3 paint = COLOR.rgb * tint;
	float bar = step(0.5, fract((own.x + own.y * 0.8) / 0.95)) * step(abs(own.y - 1.2), 0.34) * stripe;
	paint = mix(paint, vec3(0.07, 0.08, 0.1), bar * smoothstep(0.32, 0.45, layers(own * 2.3)));
	Surface s = surface(only < 0.0 ? floor(data.y * 8.0 + 0.5) : only, paint, own, normalize(out_way), data.x, foot, px);
	ALBEDO = s.color;
	ROUGHNESS = s.rough;
	METALLIC = s.metal;
	AO = s.shade;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = s.glow + react * rim * cue;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * s.bend);
}
