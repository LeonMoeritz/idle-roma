// How high the ground is at a spot (scripts/relief.gd): 0 in every city but Bad Gastein
#ifndef BACKDROP
global uniform highp sampler2D g_relief : filter_nearest, repeat_disable;
#endif
global uniform vec4 g_rise;            // how wide the net is, half of the whole, how many knots, 1 = there is one
float rise(vec2 p) {
	if (g_rise.w < 0.5) return 0.0;
	p = clamp((p + g_rise.y) / g_rise.x, vec2(0.0), vec2(g_rise.z - 1.001));
	ivec2 k = ivec2(p);
	p -= vec2(k);
	float a = texelFetch(g_relief, k + ivec2(1, 0), 0).r, b = texelFetch(g_relief, k + ivec2(0, 1), 0).r;
	if (p.x + p.y > 1.0) return texelFetch(g_relief, k + ivec2(1), 0).r * (p.x + p.y - 1.0) + a * (1.0 - p.y) + b * (1.0 - p.x);
	return texelFetch(g_relief, k, 0).r * (1.0 - p.x - p.y) + a * p.x + b * p.y;
}
