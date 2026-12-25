global uniform vec3 hero_at;

float around_hero(vec3 at, mat4 view) {
	vec3 hero = (view * vec4(hero_at, 1.0)).xyz;
	vec3 look = normalize(at);
	return mix(0.06, 1.0, smoothstep(1.0, 1.9, length(hero - look * dot(hero, look))));
}

float clear_of_hero(vec3 at, mat4 view) {
	vec3 hero = (view * vec4(hero_at, 1.0)).xyz;
	vec3 look = normalize(at);
	float near = dot(hero, look);
	float cover = step(length(at), near + 1.5);
	return mix(1.0, 0.12, cover * (1.0 - smoothstep(0.9, 2.1, length(hero - look * near))));
}
