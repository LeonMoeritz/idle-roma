// The ground is not flat: everything in the world is lifted by the height of the ground below it. One number every
// 4 metres; between them each half of a square is a flat triangle, and tools/build_models.gd cuts the ground the same way.
global uniform sampler2D g_hills : filter_nearest, repeat_disable;
float hill(vec2 p) {
	vec2 q = clamp((p + 400.0) / 4.0, 0.0, 199.999), f = fract(q);
	ivec2 i = ivec2(q);
	float a = texelFetch(g_hills, i + ivec2(1, 0), 0).r, b = texelFetch(g_hills, i + ivec2(0, 1), 0).r;
	if (f.x + f.y < 1.0) {
		float c = texelFetch(g_hills, i, 0).r;
		return c + (a - c) * f.x + (b - c) * f.y;
	}
	float d = texelFetch(g_hills, i + ivec2(1, 1), 0).r;
	return d + (b - d) * (1.0 - f.x) + (a - d) * (1.0 - f.y);
}
