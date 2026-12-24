// A little lamp in a tree (scripts/decor.gd): shines after dark and never quite evenly. custom = colour, and a number of its own
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_night;
global uniform float g_time;
varying vec3 tint;
void vertex() {
	float own = INSTANCE_CUSTOM.a * 6.283;
	vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), 1.0);
	p.xyz *= 1.0 - 0.25 / max(1.0, length(p.xyz));      // a little nearer, or the leaves it sits on would cut it in half
	p.xy += VERTEX.xy * 0.72;
	POSITION = PROJECTION_MATRIX * p;
	tint = INSTANCE_CUSTOM.rgb * (0.8 + 0.2 * sin(g_time * (0.9 + INSTANCE_CUSTOM.a) + own * 5.0)) * g_night;
}
void fragment() {
	float q = 1.0 - length(UV - 0.5) * 2.0;
	if (q < 0.0) discard;
	vec3 c = tint * q * q * 0.5 + (tint * 0.85 + 0.15 * g_night) * smoothstep(0.62, 0.8, q);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c;
#else
	ALBEDO = pow(c, vec3(1.8));
#endif
}
