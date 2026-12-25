global uniform vec3 hero_at;
global uniform float cue;
uniform float veil = 0.0;

bool veiled(vec3 spot, vec2 pixel, mat4 view, mat4 projection) {
	if (veil <= 0.0 || projection[3][3] > 0.5) {
		return false;
	}
	vec3 hero = (view * vec4(hero_at, 1.0)).xyz;
	vec3 look = normalize(spot);
	float near = dot(hero, look);
	float hole = (1.0 - smoothstep(1.2, 2.3, length(hero - look * near))) * smoothstep(0.2, 0.8, near - length(spot));
	return hole * veil * cue > fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
}
