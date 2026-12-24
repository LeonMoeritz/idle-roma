// A puddle: the sky in it, the lamps at night, and rings while it rains. It grows and dries at its edge.
// custom = a number of its own, length, width
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_time;
global uniform float g_wet;
global uniform float g_night;
global uniform vec3 g_up;
global uniform vec3 g_haze;
global uniform sampler2D g_lamps : filter_linear, repeat_disable;
global uniform vec4 g_box;
#include "res://shaders/rise.gdshaderinc"
uniform float rain = 0.0;
varying vec3 at;
varying flat vec3 own;
varying flat vec3 sky;
void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float up = ground_at(at.xz).r + rise(at.xz);
	at.y += up;
	VERTEX.y += up / max(MODEL_MATRIX[1].y, 0.01);
	own = INSTANCE_CUSTOM.xyz;
	vec2 mid = MODEL_MATRIX[3].xz;
	sky = mix(g_haze, g_up, 0.45) * 0.62 + texture(g_lamps, (mid - g_box.xy) * g_box.zw).rgb * g_night * 0.95;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = floor((atan(p.y, p.x) / TAU + 0.5) * 9.0 + own.x * 5.0), f = fract((atan(p.y, p.x) / TAU + 0.5) * 9.0 + own.x * 5.0);
	float edge = 0.78 + 0.2 * mix(fract(sin(mod(a, 9.0) * 12.9 + own.x * 78.0) * 437.5), fract(sin(mod(a + 1.0, 9.0) * 12.9 + own.x * 78.0) * 437.5), f);
	float r = length(p) / (edge * smoothstep(own.x * 0.4, own.x * 0.4 + 0.55, g_wet));
	if (r > 1.0) discard;
	vec3 c = sky * (0.92 + 0.16 * step(0.0, p.x * 0.8 + p.y - 0.25));      // two flat faces, like all water here
	if (rain > 0.0) {
		vec2 q = at.xz * 3.2, k = floor(q);
		float h = fract(sin(dot(k, vec2(12.9898, 78.233))) * 43758.5453), u = fract(g_time * (1.1 + h) + h * 9.0);
		float d = length(q - k - 0.5) - u * 0.46;
		c += vec3(0.25) * (1.0 - smoothstep(0.02, 0.07, abs(d))) * (1.0 - u) * step(h, rain);
	}
	ALBEDO = c;
	ALPHA = 0.72;
}
