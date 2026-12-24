// One rocket: it rises, bursts and its sparks sink (scripts/decor.gd). custom.xyz = the way of a spark, custom.w = how far it is behind the first of its tail
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
global uniform float g_time;
uniform vec3 from;
uniform float high = 14.0;
uniform float wide = 7.0;
uniform float born = -100.0;
uniform vec3 tint = vec3(1.0);
const float RISE = 0.9;
const float LIFE = 2.4;
varying vec3 light;
void vertex() {
	float t = g_time - born - INSTANCE_CUSTOM.w * 0.24, up = clamp(t / RISE, 0.0, 1.0), s = t - RISE;
	vec3 way = INSTANCE_CUSTOM.xyz * 2.0 - 1.0, at = from + vec3(0.0, 2.0 + high * (1.0 - (1.0 - up) * (1.0 - up)), 0.0);
	float own = fract(sin(dot(way, vec3(12.9, 78.2, 37.7))) * 437.5), shine, size;
	if (s < 0.0) {                                    // still on its way up: one of them is enough to show it
		shine = t > 0.0 && INSTANCE_ID < 3 ? 0.9 - INSTANCE_CUSTOM.w : 0.0;
		size = 0.09;
	} else {
		at += way * wide * (0.85 + 0.3 * own) * (1.0 - exp(-2.6 * s)) - vec3(0.0, s * s * wide * 0.11, 0.0);
		shine = (1.0 - smoothstep(0.45, 1.0, s / LIFE)) * (1.0 - INSTANCE_CUSTOM.w) * (s > 1.2 ? 0.55 + 0.45 * sin(g_time * 31.0 + own * 40.0) : 1.0);
		size = 0.085 * (1.0 - 0.6 * INSTANCE_CUSTOM.w);
	}
	vec4 p = VIEW_MATRIX * vec4(at, 1.0);
	p.xy += VERTEX.xy * size * wide * (shine > 0.0 ? 1.0 : 0.0);
	POSITION = PROJECTION_MATRIX * p;
	light = mix(tint, vec3(1.0, 0.95, 0.85), s < 0.0 ? 0.7 : exp(-5.0 * s)) * shine;
}
void fragment() {
	float q = 1.0 - length(UV - 0.5) * 2.0;
	if (q < 0.0) discard;
	vec3 c = light * q * q + (light * 0.5 + 0.5 * dot(light, vec3(0.33))) * smoothstep(0.5, 0.8, q);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = c;
#else
	ALBEDO = pow(c, vec3(1.8));
#endif
}
