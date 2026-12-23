shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec2 half_size = vec2(4.0);
uniform bool lane = false;
uniform float way = 1.0;
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float veil : hint_range(0.0, 1.0) = 1.0;
uniform vec3 hue : source_color = vec3(1.0, 0.58, 0.05);
uniform float bleach = 0.4;
uniform vec3 ember_color = vec3(1.0, 0.45, 0.05);
uniform float cooled : hint_range(0.0, 1.0) = 0.0;
varying vec2 local;
varying vec2 ground;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float crack(vec2 p) {
	vec2 cell = floor(p);
	vec2 part = fract(p);
	float near = 8.0;
	float next = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			float d = length(g + hash(cell + g) - part);
			if (d < near) {
				next = near;
				near = d;
			} else {
				next = min(next, d);
			}
		}
	}
	return next - near;
}

void vertex() {
	local = VERTEX.xz;
	ground = VERTEX.xz + NODE_POSITION_WORLD.xz + NODE_POSITION_WORLD.y;
}

void fragment() {
	float gap = crack(ground * 0.62) * 0.72 + crack(ground * 1.7) * 0.28;
	float edge = lane ? abs(local.y) / half_size.y : length(local) / half_size.x;
	edge += (0.35 - gap) * 0.07;
	float inside = 1.0 - smoothstep(0.985, 1.0, edge);
	float urgent = smoothstep(0.78, 0.98, fill);
	float rim = smoothstep(mix(0.91, 0.8, urgent), mix(0.97, 0.9, urgent), edge) * inside;
	float hot = 1.0 - smoothstep(fill - 0.05, fill + 0.01, edge);
	float vein = 1.0 - smoothstep(0.02, 0.13, gap);
	vec3 ember = pow(hue, vec3(1.0 / 2.2)) * mix(vec3(1.0, 0.86, 1.0), vec3(1.0), hot);
	vec3 pale = mix(ember, vec3(1.0, 0.97, 0.85), 0.82);
	vec3 color = mix(ember, pale, max(vein * hot, rim));
	float strength = max(mix(0.5, 0.88, hot), max(rim, vein * 0.75));
	if (lane) {
		float pulse = fract((local.x * way) * 0.16 + abs(local.y) * 0.22 - TIME * 1.8);
		float arrow = smoothstep(0.78, 0.84, pulse) * (1.0 - smoothstep(0.93, 0.99, pulse));
		color = mix(color, pale, arrow);
		strength = max(strength, arrow * 0.9);
	}
	if (!lane) {
		float reach = mix(1.15, 0.62, fill);
		float shade = (1.0 - smoothstep(reach * 0.45, reach, edge)) * smoothstep(0.1, 0.7, fill) * 0.62;
		color = mix(color, vec3(0.16, 0.03, 0.04), shade * (1.0 - vein * hot));
		strength = max(strength, shade);
	}
	color = mix(color, vec3(1.0, 0.97, 0.82), urgent * bleach);
	vec3 scorched = mix(vec3(0.17, 0.16, 0.22), ember_color, vein * (1.0 - smoothstep(0.0, 0.45, cooled)));
	float scar = (0.38 + vein * 0.5) * (1.0 - smoothstep(0.45, 1.0, edge)) * (1.0 - smoothstep(0.7, 1.0, cooled));
	ALBEDO = cooled > 0.0 ? pow(scorched, vec3(2.2)) : pow(color, vec3(2.2)) * (1.0 + 0.7 * max(vein * hot, rim));
	ALPHA = inside * (cooled > 0.0 ? scar : strength * veil);
}
