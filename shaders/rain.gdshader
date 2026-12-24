// Rain in a box around what the camera looks at: streaks that fall, and rings where they hit the ground (custom.r = 1).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_time;
global uniform vec3 g_up;
#include "res://shaders/rise.gdshaderinc"
uniform vec3 focus;
uniform float span = 60.0;
uniform float strength = 0.0;
varying float shy;
varying flat float ring;
// Everything here repeats every `cell` metres, that is what fills the picture around the camera. A cell that grew with the
// distance of the camera would drag all of it over the ground when zooming. So each one keeps a cell of its own, a bit larger
// than what is seen, and changes to the next size at a moment of its own, while it is faded out. x = cell, y = how much is seen
vec2 cell_of(float own, float wide) {
	float l = log2(wide) * 2.0 - own, f = fract(l);
	return vec2(exp2((floor(l) + 1.0 + own) * 0.5), smoothstep(0.0, 0.08, f) * (1.0 - smoothstep(0.92, 1.0, f)));
}
void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	ring = INSTANCE_CUSTOM.r;
	vec2 cell = cell_of(INSTANCE_CUSTOM.b, span);
	if (ring > 0.5) {
		float beat = g_time * 2.2 + p.y * 7.0, u = fract(beat), n = floor(beat);
		vec2 q = fract(p.xz + fract(sin(vec2(n + p.x * 91.0, n + p.z * 57.0)) * 4375.5) - focus.xz / cell.x) - 0.5;
		vec3 at = vec3(focus.x + q.x * cell.x, 0.15, focus.z + q.y * cell.x);
		at.y += ground_at(at.xz).r + rise(at.xz);
		q *= cell.x / span;
		float s = (0.05 + 0.2 * u) * clamp(span / 30.0, 1.0, 3.0);
		POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + vec3(VERTEX.x, 0.0, VERTEX.y) * 2.0 * s, 1.0);
		shy = step(INSTANCE_CUSTOM.g, strength) * (1.0 - u) * (1.0 - smoothstep(0.38, 0.5, max(abs(q.x), abs(q.y)))) * (1.0 - smoothstep(60.0, 110.0, span)) * cell.y * 0.6;
	} else {
		vec3 v = vec3(2.2 + p.x, -19.0 - 5.0 * p.z, 1.0);
		vec3 w = fract(p + (v * g_time - focus) / cell.x) - 0.5;
		vec4 at = VIEW_MATRIX * vec4(focus + w * cell.x, 1.0);
		w *= cell.x / span;
		vec3 along = normalize((VIEW_MATRIX * vec4(v, 0.0)).xyz);
		vec2 side = normalize(vec2(along.y, -along.x) + vec2(0.0001, 0.0));
		float far = clamp(span / 40.0, 0.6, 3.5);
		at.xyz += along * VERTEX.y * 1.25 * far;
		at.xy += side * VERTEX.x * 0.036 * far;
		POSITION = PROJECTION_MATRIX * at;
		shy = step(INSTANCE_CUSTOM.g, strength) * (1.0 - smoothstep(0.38, 0.5, max(abs(w.x), max(abs(w.y), abs(w.z))))) * cell.y * 0.62;
	}
}
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	ALBEDO = mix(vec3(0.75, 0.86, 1.0), g_up, 0.35);
	ALPHA = shy * (ring > 0.5 ? smoothstep(0.6, 0.8, r) * (1.0 - smoothstep(0.85, 1.0, r)) : 1.0 - abs(UV.y * 2.0 - 1.0));
}
