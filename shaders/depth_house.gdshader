// The same as depth.gdshader for houses that stand upright on a hill (tinted.gdshader): leaning with it they threw a shadow on their own roofs
shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled;
#define DEPTH
#define UPRIGHT
#include "res://shaders/lowpoly.gdshaderinc"
