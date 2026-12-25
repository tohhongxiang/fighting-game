shader_type spatial;
render_mode diffuse_burley;

#include "noise.gdshaderinc"

#include "coast.gdshaderinc"
varying vec3 world;

float floor_at(vec2 p) {
	float out_ = -coast(p);
	float drop = 1.5 + 5.6 * smoothstep(6.0, 46.0, out_ + 5.0 * noise3(vec3(p.x * 0.09, 1.0, p.y * 0.09)));
	return -drop + 0.9 * noise3(vec3(p * 0.22, 3.0)) + 0.3 * noise3(vec3(p * 0.8, 6.0));
}

void vertex() {
	vec2 half_ = vec2(95.0, 65.0);
	vec2 u = VERTEX.xz / half_;
	VERTEX.x = half_.x * sign(u.x) * pow(abs(u.x), 1.5);
	VERTEX.z = half_.y * (1.0 - 2.0 * pow((1.0 - u.y) * 0.5, 1.7));
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world.y = floor_at(world.xz);
	VERTEX.y = world.y;
	vec2 e = vec2(0.4, 0.0);
	NORMAL = normalize(vec3(floor_at(world.xz - e.xy) - floor_at(world.xz + e.xy), 0.8, floor_at(world.xz - e.yx) - floor_at(world.xz + e.yx)));
}

void fragment() {
	vec2 p = world.xz;
	float silt = layers(vec3(p * 0.35, 2.0));
	float grit = noise3(vec3(p * 5.0, 1.0));
	vec2 tile = p / 2.6 + 0.1 * vec2(noise3(vec3(p * 0.7, 4.0)), noise3(vec3(p * 0.7, 9.0)));
	vec2 seam = abs(fract(tile) - 0.5);
	float joint = smoothstep(0.44, 0.49, max(seam.x, seam.y));
	float slab = hash3(vec3(floor(tile), 2.0));
	float paved = smoothstep(0.5, 0.56, noise3(vec3(p * 0.16, 12.0)) + 0.35 * slab * step(silt, 0.55));
	vec3 mud = mix(vec3(0.17, 0.15, 0.1), vec3(0.36, 0.33, 0.23), silt) * (0.8 + 0.4 * grit);
	vec3 stone = mix(vec3(0.27, 0.29, 0.28), vec3(0.42, 0.43, 0.4), slab) * (0.8 + 0.3 * grit) * (1.0 - 0.6 * joint);
	float weed = smoothstep(0.52, 0.68, noise3(vec3(p * 0.5, 20.0)) * 0.7 + noise3(vec3(p * 2.6, 21.0)) * 0.3);
	vec3 color = mix(mud, stone, paved);
	color = mix(color, vec3(0.07, 0.16, 0.05) * (0.6 + 0.9 * grit), weed * 0.8);
	ALBEDO = color * 0.72;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
