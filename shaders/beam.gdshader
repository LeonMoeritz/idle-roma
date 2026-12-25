// Headlight on the road
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_night;
global uniform float g_time;
#include "res://shaders/rise.gdshaderinc"
void vertex() {   // a message as in scripts/glide.gd, but instead of the sizes: how far in front of the middle, how wide
	float way = clamp((g_time - MODEL_MATRIX[2].z) * 1000.0 / max(1.0, floor(MODEL_MATRIX[3].z)), 0.0, 1.0), yaw = mix(MODEL_MATRIX[2].x, MODEL_MATRIX[2].y, way);
	vec3 q = vec3(VERTEX.x * MODEL_MATRIX[3].y, 0.04, VERTEX.z + fract(MODEL_MATRIX[3].x * 0.1 + 0.5) * 10.0 - 5.0);
	q.y += q.z * floor(MODEL_MATRIX[3].x * 0.1 + 0.5) * 0.002;      // up a ramp, see tilted() in glide.gd
	vec3 at = mix(MODEL_MATRIX[0].xyz, MODEL_MATRIX[1].xyz, way) + vec3(q.x * cos(yaw) + q.z * sin(yaw), q.y, q.z * cos(yaw) - q.x * sin(yaw));
	at.y += ground_at(at.xz).r + rise(at.xz);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
}
void fragment() {
	float x = UV.x * 2.0 - 1.0, a = (1.0 - UV.y) * (1.0 - UV.y) * (1.0 - x * x);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = vec3(1.0, 0.86, 0.58) * a * 0.62 * g_night;   // this mode adds screen colours, like the web version
#else
	ALBEDO = pow(vec3(1.0, 0.86, 0.58) * a * 0.62 * g_night, vec3(1.8));
#endif
}