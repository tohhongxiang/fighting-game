shader_type spatial;
render_mode fog_disabled, cull_disabled;
stencil_mode write, compare_always, 7;

#include "relief.gdshaderinc"
#include "soft.gdshaderinc"

uniform vec3 tint = vec3(1.0);
uniform float shine = 0.0;
uniform vec3 heat : source_color = vec3(1.0, 0.1, 0.25);
uniform float hot = 0.0;
varying vec3 born;
varying vec3 ridge;

void vertex() {
	born = CUSTOM0.xyz;
	ridge = CUSTOM1.xyz;
}

void fragment() {
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec3 rx = dFdx(born);
	vec3 ry = dFdy(born);
	vec3 face = normalize(cross(px, py));
	face *= sign(dot(face, VIEW));
	float pixel = max(length(rx), length(ry));
	vec3 dye = COLOR.rgb;
	float light_ = dot(dye, vec3(0.3, 0.59, 0.11));
	float gold = step(dye.b, dye.g * 0.25) * step(dye.r * 0.3, dye.g);
	float red = step(dye.g, dye.r * 0.12);
	float skin = (1.0 - gold) * step(dye.r * 0.2, dye.g) * step(dye.g * 1.8, dye.r);
	float metal = max(gold, shine * (1.0 - red));
	float cloth = (1.0 - metal) * (1.0 - skin);
	float leather = cloth * (1.0 - red) * step(light_, 0.03);
	float weave = cloth * (1.0 - leather);

	vec3 thread = born * 210.0;
	float knit = sin(thread.x + thread.z) * sin(thread.y) * fine(67.0, pixel);
	vec4 crease = rough_at(born * vec3(1.0, 0.6, 1.0), 9.0, pixel);
	crease.yzw *= vec3(1.0, 0.6, 1.0);
	vec4 grain = rough_at(born, 60.0, pixel);
	vec4 brush = rough_at(born * vec3(1.0, 0.05, 1.0), 90.0, pixel);
	brush.yzw *= vec3(1.0, 0.05, 1.0);
	float rag = layers(born * 11.0);
	float near = least(ridge);
	float rim = max(metal, leather * 0.6) * smoothstep(0.0, 0.006, 0.004 + 0.012 * (rag - 0.3) - near);
	float bevel = 1.0 - smoothstep(0.0, 0.014, near);

	vec4 h = crease * 0.02 * cloth + grain * 0.0035 * (leather + skin * 0.4) + brush * 0.001 * metal;
	NORMAL *= sign(dot(NORMAL, VIEW));
	NORMAL = bump(normalize(mix(face, NORMAL, mix(0.35, 0.7, bevel) * (1.0 - 0.6 * shine))), px, py, vec2(dot(h.yzw, rx), dot(h.yzw, ry)));

	dye = mix(dye, dye * vec3(0.4, 0.15, 0.55), red);
	dye *= tint * (FRONT_FACING ? 1.0 : 0.4);
	dye *= 1.0 + weave * 0.22 * knit + 0.35 * cloth * crease.x + 0.12 * metal * brush.x;
	dye = mix(dye, dye * 0.55, leather * smoothstep(0.5, 0.75, rag) * 0.6);
	dye = mix(dye, dye * 1.35 + 0.05 * tint, rim);
	ALBEDO = dye;
	METALLIC = metal * mix(0.8, 0.55, shine * step(0.4, light_));
	ROUGHNESS = clamp(mix(mix(mix(0.9, 0.42, leather), 0.55, skin), 0.27, metal) + 0.25 * grain.x + 0.3 * brush.x * metal - 0.08 * rim, 0.1, 1.0);
	SPECULAR = mix(0.5, 0.12, weave);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = dye * (0.2 + 0.1 * shine) + edge * (dye + vec3(0.06, 0.06, 0.09) * (1.0 - red)) * 0.5 + rim * shine * dye * 0.5 + heat * hot * 2.4;
}
