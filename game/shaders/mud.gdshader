shader_type spatial;
render_mode diffuse_burley;

#include "noise.gdshaderinc"

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec3 deep = vec3(at.x, 0.0, at.y);
	float grit = layers(deep * 3.2);
	float patch_ = layers(deep * 0.22 + 3.0);
	vec3 road = mix(vec3(0.47, 0.49, 0.5), vec3(0.56, 0.58, 0.58), layers(deep * 0.7)) * mix(0.8, 1.14, grit);
	float seam = abs(noise3(deep * 0.42 + 0.35 * noise3(deep * 2.6)) - 0.5);
	road *= 1.0 - 0.5 * (1.0 - smoothstep(0.004, 0.022, seam));
	float line = step(abs(at.y - 4.0), 0.16) * step(fract(at.x / 5.0), 0.5) * smoothstep(0.3, 0.5, noise3(deep * 1.9));
	road = mix(road, vec3(0.8, 0.82, 0.8), line * 0.7);
	vec3 moss = mix(vec3(0.46, 0.55, 0.43), vec3(0.6, 0.67, 0.53), layers(deep * 1.7)) * mix(0.76, 1.18, grit);
	float grown = smoothstep(0.47, 0.56, patch_ + 0.16 * smoothstep(13.0, 28.0, abs(at.x)) + 0.12 * (1.0 - smoothstep(0.004, 0.06, seam)));
	vec3 color = mix(road, moss, grown);
	float bank = 1.0 - smoothstep(-6.0, -3.2, at.y + 0.9 * (noise3(deep * 0.6) - 0.5));
	color = mix(color, vec3(0.38, 0.4, 0.36), bank * 0.75);
	float wet = max(smoothstep(0.6, 0.66, layers(deep * 0.3 + 17.0)), bank);
	color *= 1.0 - 0.34 * wet;
	ALBEDO = pow(color * 0.72, vec3(2.2));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * slope(deep * 3.0) * vec3(0.5, 0.0, 0.5) * (1.0 - 0.85 * wet));
	ROUGHNESS = mix(1.0, 0.22, wet);
	SPECULAR = 0.35 * wet;
}
