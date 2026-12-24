// Paper lanterns that rise over the town after dark (scripts/decor.gd). custom.x = a number of its own, custom.y = how fast
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_night;
global uniform float g_time;
uniform float dist = 60.0;       // how far away the camera is from what it looks at: what is much nearer than that would fill the picture
varying float shine;
void vertex() {
	float own = INSTANCE_CUSTOM.x * 6.283, u = fract(g_time * INSTANCE_CUSTOM.y / 60.0 + INSTANCE_CUSTOM.x * 7.31);
	vec3 at = MODEL_MATRIX[3].xyz + vec3(sin(g_time * 0.11 + own) * 3.0 + u * 9.0, u * 34.0, cos(g_time * 0.09 + own * 2.0) * 3.0 - u * 5.0);
	vec4 p = VIEW_MATRIX * vec4(at, 1.0);
	float size = smoothstep(0.33, 0.56, length(p.xyz) / dist);
	p.xy += VERTEX.xy * vec2(2.4, 2.4) * size;
	POSITION = PROJECTION_MATRIX * p;
	shine = g_night * smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.82, 1.0, u)) * (0.88 + 0.12 * sin(g_time * 5.0 + own * 9.0));
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;           // y grows downwards
	float wide = mix(0.27, 0.19, smoothstep(-0.36, 0.34, q.y));
	float paper = smoothstep(wide + 0.05, wide - 0.02, abs(q.x)) * smoothstep(-0.42, -0.34, q.y) * smoothstep(0.38, 0.33, q.y);
	float halo = max(0.0, 1.0 - length(q));
	vec3 c = (mix(vec3(0.85, 0.36, 0.1), vec3(1.0, 0.8, 0.42), smoothstep(-0.4, 0.35, q.y)) * paper + vec3(1.0, 0.46, 0.14) * halo * halo * 0.3) * shine;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c;
#else
	ALBEDO = pow(c, vec3(1.8));
#endif
}
