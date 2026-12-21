// Snowflakes in a box around what the camera looks at. They stay where they are in the air when the camera moves.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_time;
uniform vec3 focus;
uniform float span = 60.0;
uniform float strength = 0.0;
varying float shy;
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz, v = vec3(0.7 + 0.5 * p.y, -2.4 - 1.4 * p.x, 0.4);
	vec3 w = fract(p + (v * g_time - focus) / span) - 0.5;
	w.x += sin(g_time * 1.3 + p.y * 40.0) * 0.006;
	vec4 at = VIEW_MATRIX * vec4(focus + w * span, 1.0);
	at.xy += VERTEX.xy * span * (0.0034 + 0.0024 * p.z);
	POSITION = PROJECTION_MATRIX * at;
	shy = step(p.x, strength) * (1.0 - smoothstep(0.38, 0.5, max(abs(w.x), max(abs(w.y), abs(w.z)))));
}
void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = shy * 0.85 * (1.0 - smoothstep(0.5, 1.0, length(UV * 2.0 - 1.0)));
}
