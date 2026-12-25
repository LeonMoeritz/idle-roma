// The golden outline of a tourist while the player watches them (scripts/watch.gd): the same body, a little fatter, in one colour and seen through
// houses. shine.gdshader then draws the tourist into it, wherever they are in sight
shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled, depth_test_disabled, depth_draw_never, skip_vertex_transform;
#define DEPTH
#define PERSON
#define GLIDE
#define OUTLINE
#include "res://shaders/lowpoly.gdshaderinc"
