// Headlight on the road
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_night;
void fragment() {
	float x = UV.x * 2.0 - 1.0, a = (1.0 - UV.y) * (1.0 - UV.y) * (1.0 - x * x);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = vec3(1.0, 0.86, 0.58) * a * 0.62 * g_night;   // this mode adds screen colours, like the web version
#else
	ALBEDO = pow(vec3(1.0, 0.86, 0.58) * a * 0.62 * g_night, vec3(1.8));
#endif
}