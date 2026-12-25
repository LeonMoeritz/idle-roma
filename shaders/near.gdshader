shader_type spatial;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
render_mode cull_disabled, unshaded, fog_disabled;
#else
render_mode cull_disabled, ambient_light_disabled, specular_disabled;
#endif
// The same for what stands between the camera and the street: it dissolves there (scripts/camera_rig.gd). To leave out pixels costs a
// phone some of its speed, so the city only wears this while something is that close.
#define NEARBY
#include "res://shaders/lowpoly.gdshaderinc"
