// Glow in the air around a lamp: always faces the camera. custom = colour, width in metres
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_night;
varying vec3 tint;
void vertex() {
	vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), 1.0);
	p.xy += VERTEX.xy * INSTANCE_CUSTOM.w;
	POSITION = PROJECTION_MATRIX * p;
	tint = INSTANCE_CUSTOM.rgb;
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	if (r > 1.0) discard;
	float q = 1.0 - r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = tint * (q * q * 0.42 + pow(q, 6.0) * 0.6) * g_night;   // this mode adds screen colours, like the web version
#else
	ALBEDO = pow(tint * (q * q * 0.42 + pow(q, 6.0) * 0.6) * g_night, vec3(1.8));
#endif
}