shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled, skip_vertex_transform;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled, skip_vertex_transform;
#endif
#define TINTED
#define GLIDE
#define WHEELS
#include "res://shaders/lowpoly.gdshaderinc"
