uniform vec4 whole;
uniform vec4 dense;

const float MARGIN = 0.1;

float fold(float x, float a, float b, float c, float d) {
	return x < b ? MARGIN * (x - a) / (b - a) : x < c ? MARGIN + (1.0 - 2.0 * MARGIN) * (x - b) / (c - b) : 1.0 - MARGIN * (d - x) / (d - c);
}

vec2 folded(vec2 p) {
	return vec2(fold(p.x, whole.x, dense.x, dense.z, whole.z), fold(p.y, whole.y, dense.y, dense.w, whole.w));
}

#ifdef BAKE
uniform int page = 0;

vec3 paged(vec3 color, vec3 up, float rough, float metal, float shade) {
	return page == 0 ? color : page == 1 ? vec3(up.xz * 0.5 + 0.5, rough) : vec3(metal, shade, 0.0);
}
#else
uniform sampler2D pages[3] : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#endif
