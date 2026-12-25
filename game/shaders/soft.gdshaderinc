const float MOST_LIGHT = 1.8;
const float RED_LIGHT = 0.8;
const float HUE = 0.2;

void light() {
	vec3 shine_ = LIGHT_COLOR * ATTENUATION / PI;
	shine_ = mix(vec3(dot(shine_, vec3(0.3, 0.59, 0.11))), shine_, HUE);
	float most = mix(MOST_LIGHT, RED_LIGHT, step(ALBEDO.g, ALBEDO.r * 0.12));
	shine_ *= most / max(most, max(shine_.r, max(shine_.g, shine_.b)));
	float facing = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += shine_ * (max(facing, 0.0) + 0.12 * max(-facing, 0.0));
	vec3 half_ = normalize(LIGHT + VIEW);
	float rough_ = max(ROUGHNESS * ROUGHNESS, 0.02);
	float ndh = max(dot(NORMAL, half_), 0.0);
	float spread = ndh * ndh * (rough_ * rough_ - 1.0) + 1.0;
	vec3 base_ = mix(vec3(0.16 * SPECULAR_AMOUNT * SPECULAR_AMOUNT), ALBEDO, METALLIC);
	SPECULAR_LIGHT += shine_ * base_ * min(rough_ * rough_ / (4.0 * spread * spread * max(dot(LIGHT, half_), 0.2)), 6.0) * max(facing, 0.0);
}
