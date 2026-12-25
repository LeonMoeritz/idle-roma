shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, shadows_disabled, depth_draw_never;
// The sky behind the city (scripts/firmament.gd): the haze at the horizon, the open sky above it, sun, moon and stars.
// It is drawn last, so only where no house stands in front of it.
global uniform vec3 g_haze;
uniform vec3 above = vec3(0.1, 0.3, 0.7);   // straight up, as light
uniform vec3 low = vec3(1.0, 0.5, 0.2);     // round the sun when it stands low ...
uniform float glows = 0.0;                  // ... and how much of that there is
uniform vec3 orb = vec3(0.0, 1.0, 0.0);     // where sun or moon is
uniform vec3 orb_light = vec3(1.0);
uniform float moon = 0.0;
uniform float clear = 1.0;                  // 0 = thick clouds: neither sun nor stars
uniform float stars = 0.0;
varying vec3 ray;
varying vec3 sky;

vec3 encode(vec3 v) { return pow(max(v, vec3(0.0)), vec3(1.0 / 2.2)); }
void vertex() {
	ray = VERTEX;
	float up = max(VERTEX.y, 0.0);
	vec3 side = normalize(vec3(orb.x, 0.0, orb.z) + 0.0001);
	float to = 0.5 + 0.5 * dot(normalize(VERTEX.xz + 0.0001), side.xz);
	sky = mix(encode(g_haze), encode(above), 1.0 - exp(-up * 5.5));
	sky = mix(sky, encode(low), glows * to * to * exp(-up * 6.0) * smoothstep(-0.02, 0.05, VERTEX.y));
}

void fragment() {
	vec3 c = sky, d = normalize(ray);
	float near = dot(d, orb);
	if (near > 0.9) {
		float r = acos(min(near, 1.0));
		c += orb_light * clear * (0.34 * exp(-r * 15.0) + 0.16 * exp(-r * 6.0)) * (1.0 - 0.6 * moon);
		float disc = smoothstep(0.047, 0.043, r) * clear;
		vec3 side = normalize(cross(orb, vec3(0.0, 1.0, 0.0))), p = vec3(dot(d, side), dot(d, cross(side, orb)), 0.0);
		float sea = smoothstep(0.012, 0.009, length(p.xy - vec2(0.012, 0.01))) + smoothstep(0.016, 0.013, length(p.xy + vec2(0.014, 0.006))) + smoothstep(0.008, 0.006, length(p.xy - vec2(-0.008, 0.024)));
		c = mix(c, mix(vec3(1.0, 0.97, 0.86), vec3(0.93, 0.94, 0.9) - 0.12 * sea, moon), disc);
	}
	if (stars > 0.0 && d.y > 0.0) {
		vec2 q = vec2(atan(d.x, d.z) * 26.0, d.y * 34.0), i = floor(q);
		vec3 h = fract(sin(vec3(dot(i, vec2(127.1, 311.7)), dot(i, vec2(269.5, 183.3)), dot(i, vec2(419.2, 371.9)))) * 43758.5453);
		float r = length((q - i - 0.2 - 0.6 * h.xy) * vec2(sqrt(max(1.0 - d.y * d.y, 0.01)), 1.0));
		c += stars * step(0.45, h.z) * smoothstep(0.05 + 0.05 * h.z, 0.0, r) * (0.75 + 0.25 * sin(TIME * (1.0 + 2.0 * h.x) + h.y * 40.0)) * smoothstep(0.01, 0.12, d.y);
	}
	ALBEDO = min(c, vec3(1.0));
}
