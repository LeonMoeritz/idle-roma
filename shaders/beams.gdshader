// The air above the city, once for the whole screen (scripts/beams.gd): seen from the eye, how much of the way down to 3/4, 2/4, 1/4 and 0 of its height
// lies in the sun? Left half: the strength of the sunbeams there, right half: the lit part of the mist. finish.gdshaderinc looks it up.
shader_type canvas_item;
render_mode unshaded, blend_disabled;
global uniform sampler2D g_still : filter_nearest, repeat_disable;
global uniform mat4 g_sun_map;
global uniform vec4 g_shadow;
global uniform vec3 g_sun;
global uniform vec4 g_rays;
global uniform vec4 g_air;
global uniform float g_time;
uniform vec3 eye;
uniform vec3 corner;
uniform vec3 right;
uniform vec3 down;
const int STEPS = 8;       // looks for each quarter
float depth_in(vec4 q) { return q.a < 0.5 ? 2.0 : q.r + q.g / 255.0; }
vec3 waves(vec3 x) { vec3 s = abs(fract(x * 0.15915494 - 0.25) * 2.0 - 1.0); return s * s * (3.0 - 2.0 * s) * 2.0 - 1.0; }
void fragment() {
	bool mist = UV.x > 0.5;
	vec3 way = normalize(corner + right * fract(UV.x * 2.0) + down * UV.y);
	way.y = min(way.y, -0.06);
	float high = mist ? g_air.y : g_rays.w, top = g_air.z + high;
	vec3 e = normalize(vec3(g_sun.z, 0.0, -g_sun.x) + vec3(1e-4, 0.0, 0.0)), u = cross(g_sun, e);
	vec4 res = vec4(0.0);
	float open = 0.0, much = 0.0, all = 0.0;
	if (high > 0.0 && g_shadow.x > 0.0 && (!mist || g_air.x > 0.0)) for (int k = 0; k < 4; k++) {
		for (int i = 0; i < STEPS; i++) {
			// always at the same heights: so the beams hold still while the camera moves
			float deep = (float(k) + (float(i) + 0.5) / float(STEPS)) / 4.0;
			vec3 p = eye + way * max(0.0, (top - deep * high - eye.y) / way.y), q = (g_sun_map * vec4(p, 1.0)).xyz;
			float w = 0.25 + 0.75 * deep, sees = w * step(q.z - g_shadow.z, depth_in(texelFetch(g_still, ivec2(clamp(q.xy, vec2(0.0), vec2(0.9999)) * g_shadow.x), 0)));
			all += w;
			open += sees;
			if (!mist && sees > 0.0) {
				// they are not all alike: leaves, wires and clouds cut them up. Which beam a spot belongs to is measured across the sun alone, wherever one looks from
				vec2 a = vec2(dot(p, e), dot(p, u));
				much += sees * smoothstep(-0.5, 0.8, dot(waves(vec3(a.x * 0.9 + a.y * 0.5 + g_time * 0.03, a.x * 1.7 - a.y * 1.5 - g_time * 0.05, a.y * 0.8 - a.x * 0.4)), vec3(0.5, 0.35, 0.4)));
			}
		}
		float lit = open / all;
		// where everything lies in the sun there is nothing to tell a beam from
		res[k] = mist ? lit : clamp(3.0 * lit * (1.05 - lit) - 0.12, 0.0, 0.8) * (0.3 + 0.7 * much / max(open, 0.01)) * sqrt((float(k) + 1.0) / 4.0) * (0.7 + 0.6 * max(0.0, dot(way, g_sun)));
	}
	COLOR = res;
}
