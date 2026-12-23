shader_type spatial;
render_mode fog_disabled, cull_disabled;

uniform vec3 tint = vec3(1.0);
uniform float shine = 0.0;
uniform vec3 heat : source_color = vec3(1.0, 0.1, 0.25);
uniform float hot = 0.0;

void fragment() {
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	NORMAL *= sign(dot(NORMAL, VIEW));
	vec3 dye = COLOR.rgb * tint * (FRONT_FACING ? 1.0 : 0.4);
	ALBEDO = dye;
	ROUGHNESS = mix(0.75, 0.32, shine);
	METALLIC = 0.2 * shine;
	SPECULAR = 0.5;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = dye * (0.2 + 0.1 * shine) + rim * (dye + vec3(0.06, 0.06, 0.09)) * 0.5 + heat * hot * 2.4;
}
