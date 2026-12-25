float line(float d, float wide, float px) {
	return clamp((wide - d) / px + 0.5, 0.0, 1.0) * min(1.0, 2.0 * wide / px);
}
