// Glow in the air around a lamp: always faces the camera. custom = colour, width in metres; narrower than 0.68 it is a firefly
// (parkLights() in tools/web/js/park.js), which drifts about and goes on and off
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_night;
global uniform float g_time;
global uniform vec3 g_near;
varying vec3 tint;
void vertex() {
	vec3 off = vec3(0.0);
	float shine = 1.0;
	if (INSTANCE_CUSTOM.w < 0.68) {
		float own = MODEL_MATRIX[3].x * 7.3 + MODEL_MATRIX[3].z * 3.1;
		off = vec3(sin(g_time * 0.43 + own) * 1.1, sin(g_time * 0.71 + own * 2.0) * 0.4, cos(g_time * 0.37 + own * 1.7) * 1.1);
		shine = 2.2 * smoothstep(-0.2, 0.8, sin(g_time * 1.3 + own * 4.0));
	}
	vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + off + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), 1.0);
	p.xy += VERTEX.xy * INSTANCE_CUSTOM.w * step(g_near.y, -p.z);      // gone with its lamp
	POSITION = PROJECTION_MATRIX * p;
	tint = INSTANCE_CUSTOM.rgb * shine;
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