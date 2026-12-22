// How deep something lies as the sun sees it, for the shadows of the OpenGL mode (scripts/sunlight.gd)
shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled;
#define DEPTH
#define PERSON
#include "res://shaders/lowpoly.gdshaderinc"
