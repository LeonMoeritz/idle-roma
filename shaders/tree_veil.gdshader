shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_always, cull_disabled, shadows_disabled, fog_disabled;
// What fades just in front of the camera, drawn over the city (scripts/camera_rig.gd)
#define TREE
#define VEIL
#include "res://shaders/lowpoly.gdshaderinc"
