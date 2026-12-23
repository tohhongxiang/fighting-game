shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

#include "brush.gdshaderinc"

uniform vec3 steel : source_color = vec3(0.93, 0.93, 0.98);
uniform vec3 blood : source_color = vec3(0.86, 0.05, 0.16);
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.12);

void fragment() {
	float hair = bristle(UV.y, 9.0);
	float left = min(hair * 0.75 + 0.3 - UV.x, UV2.x * 2.0 + 0.5 * hair - 0.35);
	if (left < 0.0) {
		discard;
	}
	vec3 body = mix(mix(steel, blood, 0.85 * smoothstep(0.35, 1.0, UV.x + 0.3 * hair)), vec3(1.3), step(0.86, UV.y));
	ALBEDO = mix(body, ink, max(step(0.975, UV.y), step(left, 0.05)));
}
