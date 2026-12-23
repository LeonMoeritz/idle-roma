// Morning mist: soft banks that always face the camera. custom.x = its own number, custom.y = width, custom.z = height in metres
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform vec3 g_haze;
uniform float strength = 0.0;
varying float own;
void vertex() {
	vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), 1.0);
	p.xy += VERTEX.xy * INSTANCE_CUSTOM.yz;
	POSITION = PROJECTION_MATRIX * p;
	own = INSTANCE_CUSTOM.x;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = q.y + 0.22 * sin(q.x * 4.0 + own * 6.0) + 0.1 * sin(q.x * 9.0 + own * 13.0), a = max(0.0, 1.0 - q.x * q.x) * max(0.0, 1.0 - edge * edge * 1.4) * (1.0 - smoothstep(0.75, 1.0, abs(q.y)));
	ALBEDO = mix(g_haze, vec3(1.0), 0.45);
	ALPHA = a * a * 0.5 * strength;
}
