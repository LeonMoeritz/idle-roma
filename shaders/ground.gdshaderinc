// The hills. The whole town is planned on a flat map, and so are the ways of everybody in it; what is drawn is lifted here
// (tools/heights.py makes the picture, scripts/ground.gd brings it in). red = how high, green and blue = how steep to the east and to the south
#ifndef BACKDROP
global uniform sampler2D g_ground : filter_linear, repeat_disable;
#endif
global uniform vec4 g_ground_box;        // where it begins, and 1 / its size; nothing if the town is flat
// What lies on the ground: shade along the walls, tracks of wheels, moss (tools/floor.py). red = how bright, 0.8 is as it is; green = how mossy
#ifndef BACKDROP
global uniform sampler2D g_floor : filter_linear_mipmap, repeat_disable;
#endif
global uniform vec4 g_floor_box;
vec3 ground_at(vec2 p) { return g_ground_box.z > 0.0 ? textureLod(g_ground, (p - g_ground_box.xy) * g_ground_box.zw, 0.0).rgb : vec3(0.0); }
