shader_type spatial;
render_mode specular_schlick_ggx;

#include "noise.gdshaderinc"
#include "key.gdshaderinc"

const int STONE = 0, DARK = 1, METAL = 2, POT = 3, RAW = 4, BONE = 5, WALL = 6, WOOD = 7, PAINT = 8, LAMP = 9, VELVET = 10, IRON = 11, CLOTH = 12;
const vec3 GLAZE = vec3(0.018, 0.015, 0.02);
const vec3 TERRA = vec3(0.4, 0.155, 0.068);
const vec3 GLOW = vec3(1.0, 0.8, 0.56);

uniform float lamps = 2.6;
varying vec3 at;
varying vec3 world;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = NORMAL;
}

float veins(vec3 p) {
	float bend = noise3(p * 0.9) * 2.0;
	float broad = abs(noise3(p * vec3(0.6, 0.42, 0.6) + bend) - 0.5);
	float thin = abs(noise3(p * vec3(1.7, 1.3, 1.7) + bend * 1.6 + 9.0) - 0.5);
	return (1.0 - smoothstep(0.0, 0.05, broad)) + 0.3 * (1.0 - smoothstep(0.0, 0.22, broad)) + 0.45 * (1.0 - smoothstep(0.0, 0.03, thin));
}

float warrior(vec2 p) {
	float d = length(p - vec2(0.0, 0.86)) - 0.07;
	d = min(d, line(p, vec2(0.0, 0.8), vec2(0.0, 0.42), 0.045));
	d = min(d, max(abs(p.x) - (p.y - 0.42) * 0.62, p.y - 0.72));
	d = min(d, min(line(p, vec2(0.0, 0.44), vec2(-0.2, 0.22), 0.045), line(p, vec2(-0.2, 0.22), vec2(-0.16, 0.02), 0.03)));
	d = min(d, min(line(p, vec2(0.0, 0.44), vec2(0.15, 0.24), 0.045), line(p, vec2(0.15, 0.24), vec2(0.24, 0.02), 0.03)));
	d = min(d, line(p, vec2(0.36, 0.0), vec2(0.36, 0.98), 0.014));
	d = min(d, line(p, vec2(0.18, 0.7), vec2(0.36, 0.55), 0.025));
	return min(d, max(length(p - vec2(-0.2, 0.58)) - 0.17, 0.03 - abs(length(p - vec2(-0.2, 0.58)) - 0.1)));
}

float bull(vec2 p) {
	float d = line(p, vec2(-0.26, 0.5), vec2(0.18, 0.56), 0.12);
	d = min(d, line(p, vec2(0.18, 0.6), vec2(0.36, 0.52), 0.09));
	d = min(d, min(line(p, vec2(0.3, 0.66), vec2(0.4, 0.8), 0.022), line(p, vec2(0.4, 0.8), vec2(0.34, 0.92), 0.016)));
	d = min(d, min(line(p, vec2(-0.32, 0.45), vec2(-0.38, 0.02), 0.035), line(p, vec2(-0.2, 0.42), vec2(-0.16, 0.02), 0.035)));
	d = min(d, min(line(p, vec2(0.12, 0.45), vec2(0.06, 0.02), 0.035), line(p, vec2(0.22, 0.46), vec2(0.3, 0.02), 0.035)));
	return min(d, line(p, vec2(-0.38, 0.55), vec2(-0.47, 0.25), 0.016));
}

vec3 pottery(vec2 uv, out float glaze) {
	float d = 1.0;
	float v = uv.y;
	if (v < 0.1 || v > 1.19) {
		d = -1.0;
	} else if (v < 0.36) {
		float ray = abs(fract(uv.x * 22.0) - 0.5);
		d = ray - 0.42 * (0.34 - v) / 0.24;
	} else if (v < 0.4) {
		d = abs(v - 0.38) - 0.012;
	} else if (v < 0.71) {
		vec2 p = vec2(fract(uv.x * 11.0) - 0.5, (v - 0.415) / 0.28);
		d = mod(floor(uv.x * 11.0), 2.0) < 0.5 ? warrior(p) : bull(p);
	} else if (v < 0.735) {
		d = -1.0;
	} else if (v < 0.835) {
		d = key(vec2(uv.x * 26.0, (v - 0.74) / 0.09), 0.07);
	} else if (v < 0.86) {
		d = -1.0;
	} else if (v < 0.96) {
		d = abs(fract(uv.x * 34.0) - 0.5) - 0.3 * smoothstep(0.86, 0.9, v);
	} else if (v < 0.985 || v > 1.15) {
		d = -1.0;
	} else {
		d = abs(abs(fract(uv.x * 9.0) - 0.5) * 0.32 - (v - 0.99) * 1.0) - 0.022;
	}
	float soft = max(fwidth(d), 0.004);
	glaze = 1.0 - smoothstep(-soft, soft, d);
	return mix(TERRA, GLAZE, glaze);
}

vec3 canvas(vec2 p, float wide, float seed) {
	float n = floor(seed * 16.0);
	float a = hash3(vec3(n, 1.0, 4.0));
	vec2 dab = p + (vec2(noise3(vec3(p * vec2(60.0, 24.0), n)), noise3(vec3(p * vec2(24.0, 60.0), n + 7.0))) - 0.5) * 0.03;
	vec3 high = mix(vec3(0.16, 0.25, 0.33), vec3(0.42, 0.3, 0.2), a);
	vec3 low = mix(vec3(0.5, 0.44, 0.32), vec3(0.5, 0.33, 0.2), a);
	vec3 c = mix(low, high, smoothstep(0.35, 1.0, dab.y));
	float x = dab.x * wide;
	if (mod(n, 3.0) < 1.5 || wide > 1.8) {
		c += vec3(0.5, 0.42, 0.26) * (1.0 - smoothstep(0.04, 0.09, length(vec2(x - wide * (0.25 + 0.5 * a), dab.y - 0.68))));
		c = mix(c, low * 1.25, smoothstep(0.5, 0.7, noise3(vec3(x * 2.0, dab.y * 7.0, n))) * 0.6);
		for (float i = 0.0; i < 4.0; i++) {
			float top = 0.56 - 0.13 * i + 0.22 * (noise3(vec3(x * (1.4 + i), n * 3.0, i)) - 0.5) + 0.06 * (noise3(vec3(x * 7.0, n, i)) - 0.5);
			vec3 land = mix(vec3(0.24, 0.27, 0.28), vec3(0.07, 0.075, 0.035), i / 3.0) * (0.8 + 0.7 * noise3(vec3(x * 9.0, dab.y * 22.0, i)));
			c = mix(c, land, smoothstep(0.012, -0.012, dab.y - top));
		}
	} else {
		c = mix(vec3(0.045, 0.032, 0.024), vec3(0.17, 0.1, 0.055), 1.0 - smoothstep(0.0, 0.75, length(vec2(x - wide * 0.38, dab.y - 0.7))));
		vec2 q = vec2(x - wide * 0.5, dab.y);
		float coat = length(vec2(q.x * 0.9, q.y + 0.05) / vec2(0.44, 0.46)) - 1.0;
		c = mix(c, mix(vec3(0.03, 0.05, 0.045), vec3(0.12, 0.055, 0.04), a) * (0.7 + noise3(vec3(q * 14.0, n))), smoothstep(0.05, -0.05, coat));
		c = mix(c, vec3(0.42, 0.38, 0.3), smoothstep(0.02, -0.02, length((q - vec2(0.0, 0.38)) / vec2(1.7, 0.7)) - 0.075));
		float hair = length((q - vec2(0.0, 0.62)) / vec2(0.155, 0.2)) - 1.0;
		c = mix(c, vec3(0.05, 0.03, 0.02), smoothstep(0.05, -0.05, hair));
		float face = length((q - vec2(0.01, 0.58)) / vec2(0.105, 0.155)) - 1.0;
		vec3 skin = mix(vec3(0.5, 0.31, 0.2), vec3(0.16, 0.08, 0.05), smoothstep(-0.05, 0.1, q.x + 0.4 * abs(noise3(vec3(q * 22.0, n)) - 0.5)));
		c = mix(c, skin, smoothstep(0.06, -0.06, face));
	}
	float crack = abs(noise3(vec3(p * vec2(wide, 1.0) * 26.0, 3.0)) - 0.5);
	return c * (0.82 + 0.36 * noise3(vec3(p * vec2(180.0, 70.0), n))) * mix(0.72, 1.0, smoothstep(0.0, 0.03, crack));
}

vec3 unit(vec3 v, vec3 other) {
	float d = dot(v, v);
	return d > 1e-6 && d < 1e9 ? v * inversesqrt(d) : other;
}

void fragment() {
	NORMAL = unit(NORMAL, VIEW);
	int kind = int(round(COLOR.g * 15.0));
	float shade = clamp(COLOR.r, 0.0, 1.2);
	float ao = clamp(COLOR.b, 0.0, 1.0);
	float far = smoothstep(18.0, 55.0, -VERTEX.z);
	float dirt = layers(world * 0.55 + 3.0);
	float fine = noise3(at * 21.0);
	float edge = 9.0;
	if (UV2.x > 0.0) {
		vec2 rim = min(UV, UV2 - UV);
		edge = min(rim.x, rim.y);
	}
	float worn = 1.0 - smoothstep(0.0, 0.03 + 0.09 * noise3(at * 4.0), edge + 0.012 * fine);
	float chip = smoothstep(0.64, 0.7, noise3(at * 3.1 + 5.0)) * (1.0 - smoothstep(0.02, 0.13, edge + 0.04 * noise3(at * 13.0)));
	vec3 bump = vec3(0.0);
	vec3 color = vec3(0.5);
	float rough = 0.5;
	float metal = 0.0;
	float shine = 0.5;
	vec3 glow = vec3(0.0);
	if (kind == RAW) {
		chip = 0.0;
		float lump = layers(at * 2.6);
		color = mix(vec3(0.3, 0.27, 0.225), vec3(0.52, 0.49, 0.43), lump) * (0.75 + 0.5 * fine);
		color *= mix(0.55, 1.0, smoothstep(0.25, 0.42, noise3(at * 6.0)));
		bump = slope(at * 5.0) * 2.6 + slope(at * 1.7) * 2.0;
		rough = 0.95;
	} else if (kind == METAL) {
		float green = smoothstep(0.42, 0.7, dirt + 0.45 * (1.0 - ao));
		color = mix(vec3(0.5, 0.33, 0.13), vec3(0.2, 0.125, 0.06), smoothstep(0.35, 0.75, layers(at * 1.8)));
		color = mix(color, vec3(0.72, 0.52, 0.25), worn * 0.8);
		color = mix(color, vec3(0.12, 0.2, 0.155), green * 0.55 * (1.0 - worn));
		metal = 0.85 * (1.0 - green * 0.5);
		rough = mix(0.24, 0.62, green) + 0.12 * fine;
		chip = 0.0;
	} else if (kind == POT) {
		float glaze;
		color = pottery(UV, glaze);
		float craze = abs(noise3(at * 5.0 + noise3(at * 9.0)) - 0.5);
		float flake = smoothstep(0.66, 0.7, noise3(at * 4.3)) * smoothstep(0.45, 0.6, noise3(at * 15.0));
		color = mix(color, TERRA * 0.75, flake * 0.8);
		color *= (0.82 + 0.36 * layers(at * 2.2)) * mix(0.62, 1.0, smoothstep(0.0, 0.012, craze));
		rough = mix(0.42, 0.14, glaze * (1.0 - flake));
		shine = 0.65;
		chip = 0.0;
	} else if (kind == BONE) {
		float pore = smoothstep(0.62, 0.74, noise3(at * 11.0)) * 0.7 + smoothstep(0.66, 0.74, noise3(at * 27.0)) * 0.5;
		float split = 1.0 - smoothstep(0.0, 0.035, abs(noise3(at * vec3(2.6, 2.6, 1.1) + noise3(at * 3.0)) - 0.5));
		color = mix(vec3(0.74, 0.67, 0.53), vec3(0.45, 0.34, 0.21), layers(at * 1.3));
		color *= (1.0 - 0.55 * split) * (1.0 - 0.4 * pore);
		bump = slope(at * 7.0) * 1.2;
		rough = 0.68;
	} else if (kind == WALL) {
		bool painted = shade < 0.65;
		vec2 p = vec2(abs(facing.x) > 0.5 ? at.z : at.x, at.y);
		vec2 size = vec2(2.4, 1.25);
		p.x += size.x * 0.5 * mod(floor(p.y / size.y), 2.0);
		vec2 cell = floor(p / size);
		vec2 rim = min(fract(p / size), 1.0 - fract(p / size)) * size;
		float seam = min(rim.x, rim.y);
		float own = hash3(vec3(cell, 2.0));
		color = mix(vec3(0.33, 0.305, 0.262), vec3(0.42, 0.395, 0.345), own) * (0.86 + 0.28 * layers(at * 1.1 + own * 9.0));
		color *= mix(0.5, 1.0, smoothstep(0.0, 0.035, seam));
		color *= 1.0 + 0.16 * (1.0 - smoothstep(0.03, 0.11, seam)) * smoothstep(0.03, 0.045, seam);
		bump = (rim.x < rim.y ? vec3(0.0) : vec3(0.0, (fract(p.y / size.y) < 0.5 ? -1.0 : 1.0), 0.0)) * (1.0 - smoothstep(0.02, 0.07, seam)) * 0.5;
		if (painted) {
			color = mix(vec3(0.052, 0.085, 0.072), vec3(0.075, 0.115, 0.1), layers(at * 0.9)) * (0.9 + 0.2 * fine);
			bump = vec3(0.0);
			shade = 1.0;
		}
		float streak = smoothstep(0.52, 0.85, noise3(vec3(p.x * 2.1, at.y * 0.14, 1.0)));
		color *= 1.0 - 0.3 * streak;
		rough = 0.78;
		shine = 0.3;
	} else if (kind == WOOD) {
		vec2 p = UV2.x > UV2.y ? UV : UV.yx;
		if (UV2.x == 0.0) {
			p = at.zy;
		}
		float own = hash3(vec3(floor(UV2 * 37.0), 1.0));
		float grain = noise3(vec3(p.x * 1.1, p.y * 11.0 + noise3(vec3(p * 1.4, own)) * 3.0, own * 30.0));
		color = mix(vec3(0.105, 0.052, 0.024), vec3(0.23, 0.125, 0.062), grain) * (0.8 + 0.4 * noise3(vec3(p.x * 4.0, p.y * 70.0, own)));
		color = mix(color, color * 1.9, worn * 0.6);
		rough = 0.38 + 0.2 * grain;
		chip = 0.0;
	} else if (kind == PAINT) {
		color = canvas(UV / UV2, UV2.x / UV2.y, shade) * 1.3;
		glow = color * GLOW * 0.4 * (0.35 + 0.65 * smoothstep(0.0, 1.0, UV.y / UV2.y));
		shade = 0.87;
		rough = 0.34;
		worn = 0.0;
		chip = 0.0;
	} else if (kind == LAMP) {
		glow = GLOW * lamps * (0.45 + 0.55 * clamp(dot(NORMAL, VIEW), 0.0, 1.0));
		color = vec3(0.6);
		chip = 0.0;
	} else if (kind == VELVET) {
		float pile = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		color = mix(vec3(0.012, 0.035, 0.026), vec3(0.09, 0.16, 0.12), pile) * (0.75 + 0.5 * fine);
		rough = 0.95;
		shine = 0.2;
		chip = 0.0;
	} else if (kind == IRON) {
		color = mix(vec3(0.045, 0.05, 0.052), vec3(0.11, 0.075, 0.05), smoothstep(0.5, 0.75, dirt)) * (1.0 + worn);
		metal = 0.6;
		rough = 0.5;
		chip = 0.0;
	} else if (kind == CLOTH) {
		color = vec3(0.6, 0.54, 0.42) * (0.85 + 0.3 * noise3(vec3(at.xy * 60.0, 1.0)));
		BACKLIGHT = vec3(0.35, 0.3, 0.2);
		rough = 0.9;
		chip = 0.0;
	} else {
		bool dark = kind == DARK;
		vec3 p = at + floor(NODE_POSITION_WORLD * 1.7);
		if (UV2.x > 0.0) {
			p += 7.0 * vec3(floor(facing * 1.5)) + hash3(vec3(UV2 * 3.0, 1.0)) * 5.0;
		}
		float vein = veins(p);
		float cloud = layers(p * 0.8);
		color = dark ? mix(vec3(0.055, 0.075, 0.07), vec3(0.13, 0.155, 0.145), cloud) : mix(vec3(0.36, 0.345, 0.315), vec3(0.5, 0.485, 0.45), cloud);
		color = mix(color, dark ? vec3(0.42, 0.44, 0.4) : vec3(0.17, 0.17, 0.18), clamp(vein * (dark ? 0.5 : UV2.x > 0.0 ? 0.36 : 0.34), 0.0, 0.7));
		color = mix(color, dark ? color * 1.9 : vec3(0.6, 0.58, 0.54), worn * 0.55);
		rough = mix(dark ? 0.2 : 0.3, 0.62, smoothstep(0.35, 0.75, dirt)) + worn * 0.18;
		if (UV2.x == 0.0 && !dark) {
			float pit = smoothstep(0.6, 0.72, noise3(at * 31.0)) * smoothstep(0.4, 0.6, cloud);
			bump = slope(at * 7.0) * 0.22 + slope(at * 24.0) * 0.16;
			color *= (1.0 - 0.2 * pit) * mix(0.86, 1.08, fine);
			rough = mix(0.5, 0.75, smoothstep(0.35, 0.75, dirt)) + 0.12 * fine;
		}
	}
	if (chip > 0.0) {
		color = mix(color, vec3(0.4, 0.37, 0.32) * (0.6 + 0.7 * fine), chip * 0.85);
		bump += slope(at * 6.0) * chip * 2.0;
		rough = mix(rough, 0.95, chip);
	}
	float low = 1.0 - smoothstep(0.0, 1.1 + 1.5 * dirt, world.y);
	float grime = clamp(low * (0.35 + 0.65 * dirt) + (1.0 - ao) * 0.8 * dirt, 0.0, 1.0);
	color = mix(color, color * vec3(0.5, 0.44, 0.36), kind == LAMP || kind == PAINT ? 0.0 : grime * 0.85);
	color *= shade * 1.15 * mix(vec3(0.34, 0.33, 0.36), vec3(1.0), ao);
	if (UV2.x > 0.0 && kind != RAW && kind != PAINT) {
		vec2 side = vec2(UV.x < UV2.x * 0.5 ? -1.0 : 1.0, UV.y < UV2.y * 0.5 ? -1.0 : 1.0);
		vec2 rim = min(UV, UV2 - UV);
		vec2 bevel = side * (1.0 - smoothstep(0.0, 0.045 + 0.02 * fine, rim)) * 0.6;
		vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
		vec2 ux = dFdx(UV), uy = dFdy(UV);
		float turn = sign(ux.x * uy.y - ux.y * uy.x);
		vec3 right = unit((dx * uy.y - dy * ux.y) * turn * 1e6, vec3(0.0));
		vec3 up = unit((dy * ux.x - dx * uy.x) * turn * 1e6, vec3(0.0));
		NORMAL = unit(NORMAL + (right * bevel.x + up * bevel.y) * (1.0 - far), NORMAL);
	}
	NORMAL = unit(NORMAL + mat3(VIEW_MATRIX) * MODEL_NORMAL_MATRIX * bump * (1.0 - far * 0.7), NORMAL);
	ALBEDO = clamp(color, 0.0, 1.0);
	ROUGHNESS = clamp(rough + 0.12 * far, 0.08, 1.0);
	METALLIC = clamp(metal, 0.0, 1.0);
	SPECULAR = shine;
	AO = mix(0.4, 1.0, ao);
	AO_LIGHT_AFFECT = 0.2;
	EMISSION = glow;
}
