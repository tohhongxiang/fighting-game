shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, particle_trails;

#include "hero.gdshaderinc"

void fragment() {
	float calm = mix(0.25, 1.0, smoothstep(1.0, 3.0, distance(VERTEX, (VIEW_MATRIX * vec4(hero_at, 1.0)).xyz)));
	float shown = COLOR.a * calm * clear_of_hero(VERTEX, VIEW_MATRIX);
	ALBEDO = min(COLOR.rgb, vec3(1.7)) * shown;
	ALPHA = shown * 0.7;
}
