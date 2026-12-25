shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_back;
// The Earth of the world menu (tools/globe.py): land, sea, clouds and the lights of the towns, each a mesh with this shader and another `part`.
// All light is worked out on the ball itself: `sun` and `eye` are given in its own frame, so the same side is day however it is turned.

uniform int part = 0;             // 0 land, 1 sea, 2 clouds, 3 lights of the towns
uniform vec3 sun = vec3(0.0, 0.0, 1.0);
uniform vec3 eye = vec3(0.0, 0.0, 40.0);
uniform float clock = 0.0;
uniform float drift = 0.0;        // how far the clouds have gone round
uniform sampler2D shadow : filter_linear, repeat_enable;

varying vec3 at;                  // on the ball
varying float shade;              // of the clouds
varying float day;
varying float ice;

vec3 linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }
vec3 turned(vec3 p, float a) { float s = sin(a), c = cos(a); return vec3(p.x * c + p.z * s, p.y, p.z * c - p.x * s); }

void vertex() {
	vec3 p = VERTEX, up = normalize(p);
	if (part == 2) p = turned(p, drift);
	if (part == 1) p *= 1.0 + 0.0011 * (sin(p.x * 5.1 + clock * 0.9) + sin(p.y * 6.3 - clock * 0.7 + p.z * 3.0) + sin(p.z * 5.7 + clock * 0.8 + p.x * 2.0)) * (1.0 - COLOR.a);
	up = normalize(p);
	day = smoothstep(-0.16, 0.2, dot(up, sun));
	shade = 0.0;
	if (part < 2) {
		vec3 q = turned(normalize(up + sun * 0.035), -drift);
		shade = textureLod(shadow, vec2(atan(q.x, q.z) / TAU + 0.5, 0.5 - asin(clamp(q.y, -1.0, 1.0)) / PI), 0.0).r * smoothstep(0.0, 0.3, dot(up, sun));
	}
	if (part == 3) { p = mix(up * 9.0, p, step(0.02, 1.0 - day)); }      // out by day: hidden in the ball
	at = p;
	ice = COLOR.a;
	VERTEX = (MODELVIEW_MATRIX * vec4(p, 1.0)).xyz;
}

void fragment() {
	vec3 up = normalize(at), to = normalize(eye - at), flat_ = normalize(cross(dFdx(at), dFdy(at)));
	flat_ *= sign(dot(flat_, to));
	vec3 c = linear(COLOR.rgb);
	c = mix(vec3(dot(c, vec3(0.3, 0.55, 0.15))), c, 0.86);
	c = pow(c, vec3(part == 1 ? 0.84 : 0.70));      // bright and friendly: the look of the whole game deepens colours once more
	float s = dot(up, sun), face = dot(flat_, sun), rim = 1.0 - max(dot(up, to), 0.0), grain = fract(dot(floor(flat_ * 61.0), vec3(0.137, 0.271, 0.419)));
	vec3 warm = mix(vec3(1.28, 0.62, 0.36), vec3(1.08, 1.03, 0.95), smoothstep(-0.02, 0.34, s)), night = vec3(0.045, 0.075, 0.19);
	if (part == 3) {
		c *= vec3(1.9, 1.35, 0.62) * (1.0 - day) * ice;
	} else if (part == 2) {
		float l = 0.46 + 0.46 * max(face, 0.0) + 0.12 * dot(flat_, up);
		c = c * mix(night * (0.7 + 0.8 * dot(flat_, up)), warm * l, day);
	} else if (part == 1) {
		float wave = pow(max(dot(flat_, normalize(sun + to)), 0.0), 60.0), wide = pow(max(dot(up, normalize(sun + to)), 0.0), 9.0);
		c *= 0.93 + 0.14 * grain;
		c = c * mix(night * 2.0, warm * (0.72 + 0.4 * max(s, 0.0)), day) * (1.0 - 0.32 * shade);
		c += day * vec3(1.0, 0.93, 0.78) * (0.55 * wave * smoothstep(0.0, 0.25, s) + 0.10 * wide) * (1.0 - ice);
		c = mix(c, vec3(0.30, 0.62, 0.95) * mix(0.10, 1.0, day), 0.38 * pow(rim, 3.0));
	} else {
		c *= 0.95 + 0.1 * grain;
		c = mix(min(c, vec3(0.5)) * vec3(0.23, 0.32, 0.6), c, day) * mix(vec3(1.0), warm * (0.34 + 0.86 * max(face, 0.0) + 0.06 * max(s, 0.0)), day) * (1.0 - 0.36 * shade);
	}
	if (part != 3) c = mix(c, mix(vec3(0.03, 0.08, 0.26), mix(vec3(0.9, 0.42, 0.28), vec3(0.36, 0.68, 1.0), smoothstep(0.0, 0.35, s)), day), 0.75 * pow(rim, 3.6));      // the air, thicker towards the edge
	ALBEDO = c;
}
