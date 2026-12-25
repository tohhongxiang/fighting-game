shader_type spatial;
render_mode specular_schlick_ggx;

#include "surface.gdshaderinc"

uniform sampler2D palette : source_color, filter_linear_mipmap;
uniform vec3 body : source_color = vec3(0.6);
global uniform float cue;
uniform vec3 react : source_color = vec3(0.0);
uniform int role = 0;
uniform bool siren = false;
uniform bool wreck = false;
varying vec3 own;
varying vec3 at;
varying vec3 out_way;
varying float foot;

const int CAR = 1;
const int LAMP_POST = 2;
const int SIGNAL = 3;
const int BENCH = 4;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	own = VERTEX;
	at = VERTEX * size;
	out_way = NORMAL;
	foot = at.y;
}

void fragment() {
	vec2 cell = floor(UV * 8.0);
	vec3 base = texture(palette, UV).rgb;
	float kind = PAINT;
	float edge = 0.0;
	if (role == CAR) {
		if (cell.x < 2.0 && cell.y > 5.0) {
			kind = GLASS;
		} else if (cell.x == 4.0 && cell.y < 2.0) {
			kind = RUBBER;
		} else if (cell.x == 1.0 && cell.y < 2.0 && own.z > 0.42 && own.y < 0.12) {
			kind = LAMP;
			base = vec3(1.0, 0.9, 0.7);
		} else if (cell.x == 6.0 && own.z < -0.42) {
			kind = TAIL;
			base = vec3(0.8, 0.02, 0.015);
		} else if (cell.x == 2.0 && cell.y > 5.0) {
			kind = TAIL;
			base = vec3(0.9, 0.35, 0.05);
		} else if (cell.x == 2.0 && cell.y < 2.0) {
			kind = STEEL;
			base = vec3(0.42);
		} else if (siren && own.y > 0.305 && (cell.x == 4.0 || cell.x == 1.0) && cell.y > 1.0) {
			kind = TAIL;
			base = cell.x == 4.0 ? vec3(0.7, 0.03, 0.03) : vec3(0.05, 0.16, 0.8);
		} else if (cell.y > 1.0) {
			base = body;
		}
	} else if (role == LAMP_POST) {
		kind = cell.y > 1.0 ? LAMP : STEEL;
		base = kind == LAMP ? vec3(1.0, 0.74, 0.42) : vec3(0.09, 0.11, 0.12);
	} else if (role == SIGNAL) {
		if (cell.x == 4.0 && cell.y > 1.0) {
			kind = LAMP;
			base = vec3(1.0, 0.06, 0.03);
		} else if (cell.x == 2.0 && cell.y > 3.0) {
			kind = GLASS;
		} else {
			kind = cell.x == 2.0 ? STEEL : PAINT;
			base = kind == STEEL ? vec3(0.1, 0.11, 0.12) : vec3(0.36, 0.27, 0.1);
		}
	} else if (role == BENCH) {
		kind = STONE;
	} else {
		base = pow(base, vec3(1.35));
	}
	Surface s = surface(kind, base, at, normalize(out_way), edge, foot, length(fwidth(at)));
	if (wreck) {
		s.color = mix(s.color, vec3(0.05, 0.035, 0.028), 0.55 + 0.4 * smoothstep(0.4, 0.6, layers(at * 0.9)));
		s.rough = 0.95;
		s.metal = 0.0;
		s.glow = vec3(0.0);
	}
	ALBEDO = s.color;
	ROUGHNESS = s.rough;
	METALLIC = s.metal;
	AO = s.shade;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = s.glow + react * rim * cue;
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * s.bend / length(MODEL_MATRIX[1].xyz));
}
