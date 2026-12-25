// The towers of Hong Kong as one screen: thin strips of lamps along their floors (where they are says painted() in panes.gdshaderinc) that all show a part of the same
// picture, as in Shanghai and Shenzhen. Calm, as there: slow washes of colour that run into one another, and each picture melts into the next. Worked out for the spot in the
// city, so that it moves on while the camera rests as well (the sheet of scripts/plate.gd knows from the blue of its deep picture where strips are). In the colours of the screen.
const float SCENE = 45.0;       // seconds of each picture ...
const float MELT = 9.0;         // ... of which so many belong to the change
// one round of colour: deep blue, violet, magenta, rose gold, back through violet. No jumps, and never green
vec3 neon_(float x) {
	float a = 0.5 - 0.5 * cos(x * TAU), b = 0.5 - 0.5 * cos(x * TAU * 0.5 + 0.9);
	return mix(mix(vec3(0.04, 0.42, 0.95), vec3(0.42, 0.14, 0.95), smoothstep(0.0, 0.6, a)), mix(vec3(0.92, 0.10, 0.55), vec3(1.0, 0.55, 0.26), b), smoothstep(0.45, 1.0, a));
}
vec3 led_scene(int which, float s, float u, float v) {
	if (which == 0) {            // the whole town glows in one wash of colour that wanders through it
		float w = u * 0.0065 + v * 0.007 - s * 0.022;
		return neon_(w) * (0.62 + 0.22 * waves(vec3(v * 0.09 - s * 0.35 + 0.8 * sin(u * 0.03), 0.0, 0.0)).x);
	}
	if (which == 1) {            // light that climbs the towers like slow breath
		float w = v * 0.045 - s * 0.055 + 0.35 * sin(u * 0.045);
		return neon_(0.12 + u * 0.004 + s * 0.012) * (0.28 + 0.62 * pow(0.5 + 0.5 * cos(w * TAU), 1.6));
	}
	if (which == 2) {            // the river mirrored on the walls: soft ripples in blue and gold
		vec3 w = waves(vec3(u * 0.13 + v * 0.05 - s * 0.32, v * 0.21 - u * 0.04 + s * 0.23, (u + v) * 0.07 - s * 0.17));
		float r = 0.5 + 0.5 * dot(w, vec3(0.4, 0.35, 0.25));
		return mix(vec3(0.02, 0.16, 0.48), vec3(0.12, 0.62, 0.95), smoothstep(0.25, 0.8, r)) + vec3(0.85, 0.5, 0.18) * smoothstep(0.72, 0.98, r) * 0.7;
	}
	if (which == 3) {            // a golden dragon that glides through the town
		float head = 66.0 - s * 4.2, d = u - head, way_ = 15.0 + 4.5 * sin(u * 0.12 + s * 0.3), wide = 3.0 * smoothstep(0.0, 4.0, d) * smoothstep(62.0, 14.0, d), in_ = wide - abs(v - way_);
		vec3 c = mix(vec3(0.95, 0.22, 0.08), vec3(1.0, 0.72, 0.24), 0.5 + 0.5 * sin(d * 0.9)) * smoothstep(-0.3, 1.1, in_) * smoothstep(0.0, 1.5, d);
		return c + mix(vec3(0.03, 0.08, 0.26), vec3(0.10, 0.05, 0.28), 0.5 + 0.5 * sin(u * 0.02 + s * 0.08)) * (1.0 - 0.8 * smoothstep(-1.5, 0.5, in_));
	}
	vec2 q = vec2(u + 60.0 - s * 2.4, v - 6.0) / 17.0;      // the name of the town in its own writing
	float k = floor(q.x), n = mod(k, 3.0);
	vec3 c = mix(vec3(0.05, 0.06, 0.24), vec3(0.16, 0.05, 0.26), smoothstep(0.0, 34.0, v));
	if (n < 1.5 && q.y > 0.0 && q.y < 1.0) {
		float no = n < 0.5 ? 164.0 : 165.0;
		vec2 cell = vec2(fract(q.x), 1.0 - q.y);
		float ink = textureLod(g_detail, vec3((vec2(mod(no, 8.0), floor(mod(no, 64.0) / 8.0)) + clamp(cell, 0.03, 0.97)) / 8.0, 9.0), 0.0).b;
		c = mix(c, neon_(0.05 + q.y * 0.35 + s * 0.012) * 1.1, smoothstep(0.4, 0.6, ink));
	}
	return c;
}
vec3 leds(vec3 p) {
	float now_ = floor(g_time / SCENE), s = g_time - now_ * SCENE, u = (p.x - p.z) * 0.7071;
	int which = int(mod(now_, 5.0));
	vec3 c = led_scene(which, s + MELT, u, p.y);
	if (s > SCENE - MELT) c = mix(c, led_scene((which + 1) % 5, s - SCENE + MELT, u, p.y), smoothstep(SCENE - MELT, SCENE, s));
	return min(c, vec3(1.2)) * 0.85 * g_night;
}
