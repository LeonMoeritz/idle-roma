// The Eiffel Tower glitters at the beginning of every hour of the night: thousands of small flashes, each for a moment. custom.x = a number of its own
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_time;
uniform float much = 0.0;
varying float shine;
void vertex() {
	float own = INSTANCE_CUSTOM.x, beat = g_time * (1.6 + own) + own * 57.0, n = fract(sin(floor(beat) * 12.9 + own * 78.2) * 437.585), f = fract(beat);
	shine = much * step(0.35, n) * smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.12, 0.5, f));
	vec4 p = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	p.xy += VERTEX.xy * (0.5 + 0.9 * n) * (shine > 0.0 ? 1.0 : 0.0);
	p.z += 0.4;
	POSITION = PROJECTION_MATRIX * p;
}
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	float star = max(0.0, 1.0 - length(q)), a = (star * star * star * 1.3 + 0.5 * star * smoothstep(0.12, 0.0, min(q.x, q.y))) * shine;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = vec3(1.0, 0.95, 0.82) * a;
#else
	ALBEDO = pow(vec3(1.0, 0.95, 0.82) * a, vec3(1.8));
#endif
}
