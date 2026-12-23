shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform float left = 1.0;
uniform float seed = 0.0;

void fragment() {
	float lane = UV.x * 4.0;
	float id = floor(lane);
	float luck = hash3(vec3(id, seed, 1.0));
	float along = UV.y + (luck - 0.5) * 0.22;
	float drift = (noise3(vec3(UV.y * 5.0, id, seed)) - 0.5) * 0.22;
	float wide = 0.2 * smoothstep(0.02, 0.16, along) * smoothstep(1.0, 0.45, along) + 0.03 * noise3(vec3(UV.y * 30.0, id, seed));
	float off = abs(fract(lane) - 0.5 + drift);
	float inside = 1.0 - smoothstep(wide * 0.75, wide, off);
	float lip = (1.0 - smoothstep(wide, wide + 0.12, off)) * step(0.02, along) * step(along, 0.95);
	ALBEDO = mix(vec3(0.33, 0.33, 0.31), vec3(0.012, 0.012, 0.018), inside);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = max(inside * 0.92, lip * 0.5) * left;
}
