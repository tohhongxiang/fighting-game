shader_type spatial;
render_mode fog_disabled;

#include "hide.gdshaderinc"

const float LINK = 2.0;
const int LAST = 20;
uniform vec3 spine[21];
uniform vec3 backs[21];
uniform float size = 1.0;

void vertex() {
	along = VERTEX.y;
	float s = clamp(VERTEX.y / LINK, 0.0, float(LAST) - 0.001);
	int i = int(s);
	float f = s - float(i);
	vec3 a = spine[max(i - 1, 0)];
	vec3 b = spine[i];
	vec3 c = spine[i + 1];
	vec3 d = spine[min(i + 2, LAST)];
	vec3 middle = 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
	vec3 way = normalize(0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * f + 3.0 * (3.0 * b - a - 3.0 * c + d) * f * f));
	vec3 back = mix(backs[i], backs[i + 1], f);
	back = normalize(back - way * dot(way, back));
	mat3 turn = mat3(cross(way, back), way, back);
	VERTEX = middle + turn[0] * VERTEX.x * size + turn[2] * VERTEX.z * size;
	NORMAL = turn * NORMAL;
	TANGENT = turn * TANGENT;
	BINORMAL = turn * BINORMAL;
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
