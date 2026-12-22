shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
#define PERSON
#include "res://shaders/lowpoly.gdshaderinc"
