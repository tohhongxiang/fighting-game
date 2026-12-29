shader_type spatial;
#if CURRENT_RENDERER == RENDERER_MOBILE
render_mode cull_disabled, world_vertex_coords, vertex_lighting;
#else
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#endif

#include "leaf.gdshaderinc"
