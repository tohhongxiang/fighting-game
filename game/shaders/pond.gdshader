shader_type spatial;
render_mode diffuse_burley;

#include "noise.gdshaderinc"

uniform vec3 swell = vec3(0.0, 0.0, 0.0);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 flow = vec3(at.x * 0.35, TIME * 0.22, at.z * 0.5);
	float wave = noise3(flow) * 0.6 + noise3(flow * 2.7 + 5.0) * 0.4;
	vec3 color = mix(vec3(0.17, 0.27, 0.3), vec3(0.32, 0.44, 0.45), wave);
	float glint = smoothstep(0.66, 0.74, noise3(vec3(at.x * 0.7, TIME * 0.5, at.z * 2.4)));
	color = mix(color, vec3(0.78, 0.84, 0.8), glint * 0.4);
	float far = distance(at.xz * vec2(1.0, 1.35), swell.xz * vec2(1.0, 1.35));
	float ring = abs(sin(far * 0.9 - TIME * 2.2)) * exp(-abs(far - 12.5) * 0.3);
	float foam = smoothstep(0.62, 0.95, ring * swell.y + 0.5 * wave);
	float shore = 1.0 - smoothstep(0.0, 1.3 + 0.5 * sin(TIME * 0.9 + at.x * 0.4), -5.9 - at.z);
	foam = max(foam, shore * smoothstep(0.35, 0.6, noise3(vec3(at.x * 1.3, TIME * 0.6, at.z * 1.8))));
	color = mix(color, vec3(0.86, 0.9, 0.87), foam * 0.75);
	ALBEDO = pow(color, vec3(2.2));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * slope(flow * 2.4) * vec3(0.7, 0.0, 0.7));
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
}
