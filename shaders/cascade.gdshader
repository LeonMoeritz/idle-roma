shader_type spatial;
// A waterfall, and the foam where it lands: ribbon() in tools/web/js/gastein.js
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
#define CASCADE
#include "res://shaders/lowpoly.gdshaderinc"
