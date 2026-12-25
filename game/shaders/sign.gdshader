shader_type spatial;
render_mode cull_disabled;

uniform sampler2D picture : source_color, filter_linear_mipmap_anisotropic;
uniform float power = 1.7;

void fragment() {
	vec3 ink = texture(picture, FRONT_FACING ? UV : vec2(1.0 - UV.x, UV.y)).rgb;
	ALBEDO = ink * 0.6;
	EMISSION = ink * ink * power;
	ROUGHNESS = 0.3;
}
