// A beam of the show of lights over Shanghai (scripts/light_show.gd): one strip that turns to the camera round its own axis.
// custom = phase of its swing, direction it leans to, length in metres, 1 = shines all night, not only during the show; colour = that of its tower
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/ground.gdshaderinc"
global uniform float g_time;
global uniform float g_night;
global uniform vec3 g_near;
uniform float level = 0.0;          // 0 = the show is out, 1 = in full swing
varying vec3 tint;
varying vec2 spot;
void vertex() {
	float t = g_time * 0.22, own = INSTANCE_CUSTOM.x;
	// three figures that take turns: all swing together like a fan, each goes its own way, a wave runs through the town
	vec3 part = max(vec3(0.0), cos(g_time * 0.07 + vec3(0.0, 2.094, 4.189)));      // and melt into one another
	float swing = dot(vec3(sin(t + INSTANCE_CUSTOM.y * 2.0), sin(t * 1.3 + own * 6.2832), sin(t * 1.5 + MODEL_MATRIX[3].x * 0.06 - MODEL_MATRIX[3].z * 0.06)), part / (part.x + part.y + part.z));
	float turn = INSTANCE_CUSTOM.y * 6.2832 + swing * 0.7, lean = 0.55 + 0.28 * sin(t * 0.8 + own * 3.0);
	vec3 way = vec3(cos(turn) * sin(lean), cos(lean), sin(turn) * sin(lean));
	vec3 foot = MODEL_MATRIX[3].xyz + vec3(0.0, ground_at(MODEL_MATRIX[3].xz).r, 0.0), p = foot + way * VERTEX.y * INSTANCE_CUSTOM.z;
	vec3 side = normalize(cross(way, normalize(CAMERA_POSITION_WORLD - p)));
	p += side * VERTEX.x * mix(0.22, 1.5, VERTEX.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	tint = COLOR.rgb * mix(0.3, 1.0, g_night) * max(level, INSTANCE_CUSTOM.w * 0.7 * smoothstep(0.35, 0.8, g_night)) * (0.85 + 0.15 * sin(g_time * 0.5 + own * 9.0))
		* smoothstep(g_near.x, g_near.y + 0.01, -(VIEW_MATRIX * vec4(foot, 1.0)).z);      // it goes when the house with its lamp dissolves in front of the camera
	spot = VERTEX.xy;
}
void fragment() {
	float across = 1.0 - abs(spot.x), along = 1.0 - spot.y;
	ALBEDO = tint * across * across * along * (0.35 + 0.65 * smoothstep(0.0, 0.04, spot.y)) * 1.8;
}
