shader_type spatial;
render_mode specular_disabled;

#include "noise.gdshaderinc"

uniform sampler2D palette : source_color, filter_linear_mipmap;
varying vec3 at;
varying vec3 out_way;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_way = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 base = texture(palette, UV).rgb;
	float upright = 1.0 - smoothstep(0.5, 0.7, abs(out_way.y));
	float along = abs(out_way.x) > abs(out_way.z) ? at.z : at.x;
	float near = 1.0 - smoothstep(38.0, 80.0, -VERTEX.z);
	vec2 brick = vec2(along / 1.15, at.y / 0.46);
	brick.x += 0.5 * mod(floor(brick.y), 2.0);
	vec2 part = fract(brick);
	float mortar = max(step(part.x, 0.06), step(part.y, 0.13));
	float tint = hash3(vec3(floor(brick), 3.0));
	float wall = upright * near * smoothstep(0.22, 0.4, dot(base, vec3(0.33)));
	base *= mix(1.0, mix(0.8 + 0.3 * tint, 0.68, mortar), wall);
	float streak = smoothstep(0.5, 0.85, noise3(vec3(along * 1.5, at.y * 0.12, 1.0))) * upright;
	float dirt = layers(at * 0.45);
	base *= mix(1.08, 0.72, dirt) * (1.0 - 0.28 * streak);
	base *= mix(0.62, 1.0, smoothstep(0.0, 7.0, at.y + dirt * 3.0));
	ALBEDO = base;
	ROUGHNESS = 1.0;
}
