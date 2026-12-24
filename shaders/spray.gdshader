// Fine spray over the foot of a waterfall: soft veils that face the camera, rise and thin out
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform vec3 g_haze;
global uniform float g_night;
varying vec2 q;
varying float own;
void vertex() {
	q = VERTEX.xy;
	vec4 p = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	float big = length(MODEL_MATRIX[0].xyz);
	p.xy += VERTEX.xy * big;
	p.z += 0.5;
	POSITION = PROJECTION_MATRIX * p;
	own = float(INSTANCE_ID) * 1.7;
}
void fragment() {
	float r = length(q) * (1.0 + 0.12 * sin(atan(q.y, q.x) * 3.0 + own)), a = max(0.0, 1.0 - r);
	ALBEDO = mix(vec3(0.92, 0.97, 1.0), g_haze * 0.7, 0.35 + 0.6 * g_night);
	ALPHA = a * a * 0.34;
}
