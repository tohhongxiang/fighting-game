uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;

float fbm(vec2 p) {
	return 0.05 + 0.9 * texture(grain, p * 0.125).r;
}
