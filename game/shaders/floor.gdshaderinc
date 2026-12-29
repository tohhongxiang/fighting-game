uniform sampler2D depths : hint_depth_texture, filter_nearest, repeat_disable;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D slopes : hint_normal_roughness_texture, filter_nearest, repeat_disable;
#endif

vec4 floor_at(vec2 uv, mat4 unproject, mat4 view, mat4 model, vec3 eye) {
	vec4 seen = unproject * vec4(uv * 2.0 - 1.0, textureLod(depths, uv, 0.0).r, 1.0);
	mat3 turn = transpose(mat3(normalize(model[0].xyz), normalize(model[1].xyz), normalize(model[2].xyz)));
	vec3 at = turn * ((view * vec4(seen.xyz / seen.w, 1.0)).xyz - model[3].xyz);
	vec3 from = turn * (eye - model[3].xyz);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	float lean = (turn * (mat3(view) * normalize(textureLod(slopes, uv, 0.0).xyz * 2.0 - 1.0))).y;
#else
	float lean = abs(normalize(cross(dFdx(at), dFdy(at))).y);
#endif
	float seat = (1.0 - smoothstep(0.35, 0.7, at.y)) * smoothstep(0.3, 0.6, lean);
	if (at.y < -0.3) {
		at = mix(from, at, from.y / max(from.y - at.y, 0.001));
		seat = 1.0;
	}
	return vec4(at, seat);
}
