shader_type sky;
render_mode use_half_res_pass;

const vec3 RAYLEIGH = vec3(0.05, 0.115, 0.27);
const float FLOOR = 900.0;
const float ROOF = 1900.0;

uniform sampler3D puff : repeat_enable, filter_linear;
uniform vec3 sun = vec3(0.0, 0.5, -0.86);
uniform vec3 light : source_color = vec3(1.0);
uniform vec3 dust = vec3(0.05, 0.08, 0.14);
uniform vec3 veil : source_color = vec3(0.2, 0.22, 0.28);
uniform vec3 shade : source_color = vec3(0.3, 0.33, 0.42);
uniform float power = 3.0;
uniform float cover = 0.5;
uniform float drift = 0.0;
uniform float low : hint_range(0.0, 1.0) = 0.0;

float lobe(float mu, float g) {
	return (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * mu, 1.5) * 0.25;
}

vec3 warm() {
	return light * exp(-(RAYLEIGH + dust) / (max(sun.y, 0.0) + 0.09));
}

vec3 air(vec3 way) {
	float up = max(way.y, 0.0);
	float mu = dot(way, sun);
	vec3 depth = RAYLEIGH + dust;
	vec3 seen = 1.0 - exp(-depth / (up + 0.07));
	vec3 spread = (RAYLEIGH * 0.12 * (1.0 + mu * mu) + dust * (0.6 * lobe(mu, 0.72) + 0.04)) / depth;
	return (spread * warm() * power + veil * mix(0.6, 0.14, smoothstep(-0.1, 0.95, mu))) * seen;
}

float cloud(vec3 at, bool fine) {
	float high = (at.y - FLOOR) / (ROOF - FLOOR);
	vec3 p = at * 0.00016 + vec3(drift, 0.0, drift * 0.35);
	float body = texture(puff, p).r * 0.62 + texture(puff, p * 2.7 + 0.31).r * 0.38;
	if (fine) {
		body -= (1.0 - texture(puff, p * 7.0 - vec3(drift * 2.0, 0.0, 0.0)).r) * 0.2 + (1.0 - texture(puff, p * 19.0).r) * 0.09 - 0.1;
	}
	float shape = smoothstep(0.0, 0.16, high) * smoothstep(1.0, 0.45, high);
	return max(body * (0.55 + 0.45 * shape) - (1.0 - cover), 0.0) * shape * 0.024;
}

vec4 clouds(vec3 way, int steps, bool fine, float luck) {
	if (way.y < 0.03) {
		return vec4(0.0);
	}
	float near = FLOOR / way.y;
	float pace = min((ROOF - FLOOR) / way.y, 5200.0) / float(steps);
	float mu = dot(way, sun);
	vec3 glow = warm() * power * (0.4 * lobe(mu, 0.7) + 0.5 * lobe(mu, -0.1));
	vec3 toward = normalize(vec3(sun.x, max(sun.y, 0.22), sun.z));
	vec4 sum = vec4(0.0, 0.0, 0.0, 1.0);
	for (int i = 0; i < steps && sum.a > 0.03; i++) {
		vec3 at = way * (near + (float(i) + luck) * pace);
		float thick = cloud(at, fine);
		if (thick > 0.0) {
			float blocked = 0.0;
			for (int j = 1; j < (fine ? 5 : 3); j++) {
				blocked += cloud(at + toward * 75.0 * float(j * j), false) * 75.0 * float(2 * j - 1);
			}
			float high = (at.y - FLOOR) / (ROOF - FLOOR);
			float powder = 1.0 - 0.6 * exp(-thick * 260.0);
			vec3 lit = glow * (exp(-blocked * 0.75) + 0.28 * exp(-blocked * 0.16)) * powder + shade * mix(0.35, 1.0, high);
			float pass = exp(-thick * pace);
			sum.rgb += sum.a * lit * (1.0 - pass);
			sum.a *= pass;
		}
	}
	float fade = smoothstep(0.03, 0.16, way.y);
	return vec4(sum.rgb, 1.0 - sum.a) * fade;
}

float heap(vec3 p) {
	return texture(puff, p).r * 0.55 + texture(puff, p * 2.6 + 0.31).r * 0.3 + texture(puff, p * 6.8).r * 0.15;
}

vec4 bank(vec3 way) {
	if (low <= 0.0 || way.y > 0.17) {
		return vec4(0.0);
	}
	vec3 p = vec3(way.xz / max(length(way.xz), 0.01), way.y * 3.2).xzy * 0.8 + vec3(drift, 0.0, drift * 0.35);
	float body = heap(p);
	float lit = clamp(0.45 + (body - heap(p + vec3(sun.x * 0.04, 0.07, sun.z * 0.04))) * 4.0, 0.0, 1.0);
	float thick = smoothstep(0.36, 0.57, body) * low * smoothstep(0.17, 0.04, way.y);
	return vec4(warm() * power * 0.16 * lit * lit + shade * 0.4 + veil * 0.2, 1.0) * thick;
}

void sky() {
	vec3 way = EYEDIR;
	if (AT_CUBEMAP_PASS) {
		vec4 mass = clouds(way, 8, false, 0.5);
		COLOR = air(way) * (1.0 - mass.a) + mass.rgb;
	} else if (AT_HALF_RES_PASS) {
		float luck = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		vec4 mass = clouds(way, 28, true, luck);
		mass += bank(way) * (1.0 - mass.a);
		COLOR = mass.rgb;
		ALPHA = mass.a;
	} else {
		float mu = dot(way, sun);
		vec3 disc = warm() * power * (smoothstep(0.99955, 0.99985, mu) * 14.0 + 0.6 * exp((mu - 1.0) * 900.0));
		float dusk = 1.0 - 0.25 * low * smoothstep(0.12, -0.1, way.y);
		COLOR = ((air(way) + disc) * (1.0 - HALF_RES_COLOR.a) + HALF_RES_COLOR.rgb) * dusk;
		COLOR = mix(COLOR, veil, 0.92 * low * smoothstep(-0.03, -0.17, way.y));
	}
}
