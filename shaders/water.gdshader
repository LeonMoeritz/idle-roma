shader_type spatial;
// The river (scripts/river.gd)
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
#define WATER
#include "res://shaders/lowpoly.gdshaderinc"
