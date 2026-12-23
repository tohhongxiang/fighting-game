shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

#include "brush.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.92, 0.07, 0.2);
uniform float power = 0.0;

void fragment() {
	float age = UV.x;
	float across = UV.y;
	float hair = bristle(across, 16.0);
	float lip = smoothstep(0.88, 0.96, across) * (1.0 - smoothstep(0.3, 0.8, age));
	float left = 0.3 + 0.7 * hair - age;
	ALBEDO = mix(tint * (1.2 + power) * (0.7 + 0.5 * hair), vec3(2.1, 1.9, 2.0), lip);
	ALPHA = smoothstep(0.0, 0.14, left) * smoothstep(0.12, 0.3, age) * smoothstep(0.0, 0.3, UV2.x) * mix(0.75, 1.0, lip);
}
