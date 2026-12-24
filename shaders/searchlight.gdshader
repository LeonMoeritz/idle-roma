// The two beams that turn over Paris after dark. UV.y = how far along the beam
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_night;
varying float near;
void vertex() {
	near = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	float across = abs(dot(normalize(NORMAL), normalize(VIEW)));     // a cone is brightest where one looks through the middle of it
	float a = across * across * pow(1.0 - UV.y, 1.15) * (0.5 + 0.5 * smoothstep(0.0, 0.02, UV.y)) * smoothstep(5.0, 22.0, near) * smoothstep(0.02, 0.5, g_night);
	vec3 c = vec3(1.0, 0.93, 0.74) * a * 0.54;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c;   // this mode adds screen colours, like the web version
#else
	ALBEDO = pow(c, vec3(1.8));
#endif
}
