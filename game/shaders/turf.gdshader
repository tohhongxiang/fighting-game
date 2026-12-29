shader_type spatial;
#if CURRENT_RENDERER == RENDERER_MOBILE
render_mode cull_disabled, world_vertex_coords, vertex_lighting;
#else
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#endif

#define BANK
#include "bank.gdshaderinc"
uniform vec3 foot = vec3(0.0, 0.0, 99.0);
#include "leaf.gdshaderinc"
