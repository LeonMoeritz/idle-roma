// A tourist the player watches, bright over the darkened city (scripts/watch.gd)
shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled, depth_draw_never, skip_vertex_transform;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled, depth_draw_never, skip_vertex_transform;
#endif
#define PERSON
#define GLIDE
#define SHINE
#include "res://shaders/lowpoly.gdshaderinc"
