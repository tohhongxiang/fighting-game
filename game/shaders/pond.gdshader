shader_type spatial;
render_mode diffuse_burley;

#include "noise.gdshaderinc"

uniform vec3 beast = vec3(0.0, 1.0, -15.0);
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
	float shore = 1.0 - smoothstep(0.0, 1.3 + 0.5 * sin(TIME * 0.9 + at.x * 0.4), -5.9 - at.z);
	float foam = shore * smoothstep(0.35, 0.6, noise3(vec3(at.x * 1.3, TIME * 0.6, at.z * 1.8)));
	vec2 gap = (at.xz - beast.xz - vec2(0.0, 0.0)) / vec2(10.4, 6.4);
	float ring = length(gap) - 1.0;
	for (int i = 0; i < 2; i++) {
		vec2 paw = at.xz - beast.xz - vec2(i == 0 ? -10.4 : 10.4, 7.2);
		ring = min(ring, (length(paw) - 1.7) / 5.0);
	}
	float froth = noise3(vec3(at.x * 1.6, TIME * 0.9, at.z * 1.6));
	float ripple = smoothstep(0.55, 0.95, sin(ring * 34.0 - TIME * 3.0 + 2.0 * froth)) * exp(-max(ring, 0.0) * 5.5) * step(0.0, ring);
	foam = max(foam, beast.y * max(smoothstep(0.07, 0.0, abs(ring) - 0.05 * froth) * smoothstep(0.45, 0.75, froth + 0.12), ripple * 0.55));
	color *= 1.0 - 0.45 * beast.y * exp(-max(ring, 0.0) * 3.0);
	color = mix(color, vec3(0.86, 0.9, 0.87), foam * 0.75);
	ALBEDO = pow(color, vec3(2.2));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * slope(flow * 2.4) * vec3(0.7, 0.0, 0.7));
	ROUGHNESS = 0.16;
	SPECULAR = 0.55;
}
