shader_type spatial;
render_mode cull_disabled, world_vertex_coords, vertex_lighting;

#define BANK
#include "bank.gdshaderinc"
uniform vec3 foot = vec3(0.0, 0.0, 99.0);
#include "leaf.gdshaderinc"
