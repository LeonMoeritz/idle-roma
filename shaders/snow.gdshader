// Snowflakes in a box around what the camera looks at. They stay where they are in the air when the camera moves.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_time;
uniform vec3 focus;
uniform float span = 60.0;
uniform float strength = 0.0;
varying float shy;
// The flakes repeat every `cell` metres, that is what fills the picture around the camera. A cell that grew with the
// distance of the camera would drag them through the air when zooming. So each one keeps a cell of its own, a bit larger
// than what is seen, and changes to the next size at a moment of its own, while it is faded out. x = cell, y = how much is seen
vec2 cell_of(float own, float wide) {
	float l = log2(wide) * 2.0 - own, f = fract(l);
	return vec2(exp2((floor(l) + 1.0 + own) * 0.5), smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.92, 1.0, f)));
}
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz, v = vec3(0.7 + 0.5 * p.y, -2.4 - 1.4 * p.x, 0.4);
	vec2 cell = cell_of(INSTANCE_CUSTOM.r, span);
	vec3 w = fract(p + (v * g_time - focus) / cell.x) - 0.5;
	w.x += sin(g_time * 1.3 + p.y * 40.0) * 0.006;
	vec4 at = VIEW_MATRIX * vec4(focus + w * cell.x, 1.0);
	w *= cell.x / span;
	at.xy += VERTEX.xy * span * (0.0034 + 0.0024 * p.z);
	POSITION = PROJECTION_MATRIX * at;
	shy = step(p.x, strength) * (1.0 - smoothstep(0.38, 0.5, max(abs(w.x), max(abs(w.y), abs(w.z))))) * cell.y;
}
void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = shy * 0.85 * (1.0 - smoothstep(0.5, 1.0, length(UV * 2.0 - 1.0)));
}
