shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;

#define BANK
#include "bank.gdshaderinc"
uniform vec3 foot = vec3(0.0, 0.0, 99.0);
#include "leaf.gdshaderinc"
