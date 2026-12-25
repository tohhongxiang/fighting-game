shader_type spatial;
render_mode diffuse_burley;

#include "noise.gdshaderinc"

const vec3 LOW = vec3(-4.2, -2.35, -7.0);
const vec3 HIGH = vec3(4.2, 3.0, 0.0);
const vec3 LAMP = vec3(1.7, -1.2, -3.6);
const float WIDE = 2.75;

varying vec3 own;
varying vec3 eye;

void vertex() {
	own = VERTEX;
	eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float mouth(vec2 p) {
	vec2 way = normalize(p + 0.0001);
	return WIDE + 0.55 * (noise3(vec3(way * 2.6, 3.0)) - 0.5) + 0.3 * (noise3(vec3(way * 9.0, 5.0)) - 0.5);
}

void fragment() {
	float far = length(own.xy);
	float edge = mouth(own.xy);
	ALPHA = step(far, edge + 0.5 + 0.25 * noise3(vec3(own.xy * 3.0, 9.0)));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 ray = normalize(own - eye);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	if (far > edge) {
		vec2 brick = vec2(own.x / 0.62, own.y / 0.26);
		brick.x += 0.5 * mod(floor(brick.y), 2.0);
		vec2 part = fract(brick);
		float joint = max(step(part.x, 0.07), step(part.y, 0.14));
		ALBEDO = mix(vec3(0.3, 0.13, 0.085), vec3(0.42, 0.2, 0.13), hash3(vec3(floor(brick), 2.0))) * mix(0.65, 1.15, layers(own * 3.0));
		ALBEDO = mix(ALBEDO, vec3(0.3, 0.28, 0.25), joint);
		ALBEDO *= mix(0.3, 1.0, smoothstep(0.0, 0.25, far - edge));
	} else {
		vec3 hit = (mix(LOW, HIGH, step(0.0, ray)) - own) / ray;
		float t = max(min(hit.x, min(hit.y, hit.z)), 0.0);
		vec3 q = own + ray * t;
		float grain = layers(q * 2.4);
		float rot = smoothstep(0.45, 0.62, layers(q * 0.8 + 5.0));
		vec3 color;
		vec3 face;
		if (t == hit.y) {
			face = vec3(0.0, -sign(ray.y), 0.0);
			float board = q.x / 0.42;
			color = mix(vec3(0.2, 0.13, 0.08), vec3(0.32, 0.22, 0.14), hash3(vec3(floor(board), 1.0, 2.0))) * mix(0.5, 1.1, grain) * step(0.05, fract(board));
			color = ray.y > 0.0 ? mix(vec3(0.38, 0.36, 0.32), color, rot) : color * 0.7;
		} else {
			bool back = t == hit.z;
			face = back ? vec3(0.0, 0.0, 1.0) : vec3(-sign(ray.x), 0.0, 0.0);
			float along = back ? q.x : q.z;
			float stripe = smoothstep(0.38, 0.42, abs(fract(along / 0.7) - 0.5));
			color = mix(vec3(0.24, 0.33, 0.3), vec3(0.4, 0.42, 0.34), stripe) * mix(0.7, 1.1, grain);
			float lath = step(0.22, fract(q.y / 0.17));
			color = mix(color, mix(vec3(0.03), vec3(0.33, 0.23, 0.15), lath) * mix(0.7, 1.1, grain), rot);
			color = mix(color, vec3(0.2, 0.14, 0.1), step(q.y, LOW.y + 0.28));
			vec2 door = abs(vec2(along + 1.5, q.y + 0.95)) - vec2(0.75, 1.45);
			if (back) {
				color = mix(color, vec3(0.3, 0.24, 0.18), step(max(door.x, door.y), 0.14));
				color *= step(0.0, max(door.x, door.y));
			}
		}
		float day = exp(q.z * 0.42) * 0.42;
		vec3 gap = LAMP - q;
		float warm = max(dot(normalize(gap), face), 0.0) / (0.6 + dot(gap, gap)) * 1.6;
		EMISSION = color * (day * vec3(0.8, 0.95, 1.0) + warm * vec3(1.0, 0.55, 0.22) * (0.92 + 0.08 * sin(TIME * 9.0) * sin(TIME * 5.3)));
		vec3 to = LAMP - own;
		float near = length(to - ray * dot(to, ray));
		EMISSION += vec3(1.0, 0.52, 0.18) * (1.0 - smoothstep(0.07, 0.13, near)) * 3.0;
		float slip = (-2.0 - own.z) / ray.z;
		vec3 beam = own + ray * slip;
		float bar = min(abs(beam.y - 1.0 - 0.55 * beam.x), abs(beam.x + 1.9 + 0.12 * beam.y));
		EMISSION = mix(EMISSION, vec3(0.1, 0.075, 0.055) * mix(0.5, 1.2, layers(beam * vec3(2.0, 9.0, 1.0))), step(bar, 0.17) * step(slip, t));
		EMISSION *= smoothstep(0.0, 0.3, edge - far);
		ALBEDO = vec3(0.0);
	}
}
