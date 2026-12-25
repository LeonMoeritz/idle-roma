// A beam of the show of lights over Hong Kong (scripts/light_show.gd): one strip that turns to the camera round its own axis.
// custom = phase of its swing, direction it leans to, length in metres; colour = that of its tower
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_time;
global uniform float g_night;
uniform float level = 0.0;          // 0 = the show is out, 1 = in full swing
varying vec3 tint;
varying vec2 spot;
void vertex() {
	float t = g_time * 0.55, act = mod(floor(g_time / 12.0), 3.0), own = INSTANCE_CUSTOM.x;
	// three figures that take turns: all swing together like a fan, each goes its own way, a wave runs through the town
	float swing = mix(mix(sin(t + INSTANCE_CUSTOM.y * 2.0), sin(t * 1.3 + own * 6.2832), step(0.5, act)), sin(t * 1.7 + MODEL_MATRIX[3].x * 0.06 - MODEL_MATRIX[3].z * 0.06), step(1.5, act));
	float turn = INSTANCE_CUSTOM.y * 6.2832 + swing * 0.7, lean = 0.55 + 0.28 * sin(t * 0.8 + own * 3.0);
	vec3 way = vec3(cos(turn) * sin(lean), cos(lean), sin(turn) * sin(lean));
	vec3 foot = MODEL_MATRIX[3].xyz + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), p = foot + way * VERTEX.y * INSTANCE_CUSTOM.z;
	vec3 side = normalize(cross(way, normalize(CAMERA_POSITION_WORLD - p)));
	p += side * VERTEX.x * mix(0.22, 1.5, VERTEX.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	tint = COLOR.rgb * level * mix(0.3, 1.0, g_night) * (0.75 + 0.25 * sin(g_time * 2.1 + own * 9.0));
	spot = VERTEX.xy;
}
void fragment() {
	float across = 1.0 - abs(spot.x), along = 1.0 - spot.y;
	ALBEDO = tint * across * across * along * (0.35 + 0.65 * smoothstep(0.0, 0.04, spot.y)) * 1.8;
}
