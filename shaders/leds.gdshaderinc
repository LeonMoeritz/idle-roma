// The towers of Hong Kong as one screen: thin strips of lamps along their floors (where they are says painted() in panes.gdshaderinc) that all show a part of the same
// picture, as in Shenzhen and Chongqing. Six pictures take turns. Worked out for the spot in the city, so that it moves on while the camera rests as well
// (the sheet of scripts/plate.gd knows from the blue of its deep picture where strips are). In the colours of the screen.
const float SCENE = 15.0;       // seconds of each picture
vec3 neon_(float x) { return mix(mix(vec3(0.0, 0.68, 1.0), vec3(1.0, 0.04, 0.5), smoothstep(0.0, 0.5, abs(fract(x) - 0.5))), vec3(0.32, 0.08, 1.0), 0.45 * smoothstep(0.32, 0.0, abs(fract(x) - 0.25))); }
vec3 leds(vec3 p) {
	float t = g_time, now_ = floor(t / SCENE), s = t - now_ * SCENE, u = (p.x - p.z) * 0.7071, v = p.y;
	int which = int(mod(now_, 6.0));
	vec3 c = vec3(0.0);
	if (which == 0) {            // waves of colour that climb the towers
		float w = v * 0.055 - s * 0.32 + 0.12 * sin(u * 0.11 + s * 0.5);
		c = neon_(w) * (0.25 + 0.75 * smoothstep(0.1, 0.9, fract(w * 3.0)));
	} else if (which == 1) {     // rain of light
		float k = floor(u / 0.9), h = fract(sin(k * 12.9898) * 43758.5453), fall = fract((v + s * (7.0 + 7.0 * h)) / 21.0 + h * 7.0);
		c = mix(vec3(0.1, 0.8, 1.0), vec3(1.0, 0.25, 0.7), step(0.78, h)) * pow(1.0 - fall, 5.0) + vec3(0.8, 0.95, 1.0) * smoothstep(0.03, 0.0, fall);
	} else if (which == 2) {     // rings that open like fireworks, one after the other
		for (int i = 0; i < 3; i++) {
			float a = s * 0.42 + float(i) * 0.333, n = floor(a), f = a - n, h = fract(sin((n + float(i) * 7.0) * 78.233) * 43758.5453), far = length(vec2(u + 28.0 - 56.0 * h, (v - 12.0 - 12.0 * fract(h * 17.0)) * 1.3));
			c += neon_(h) * (1.0 - f) * (smoothstep(2.2, 0.0, abs(far - f * 34.0)) + 0.25 * smoothstep(f * 34.0, 0.0, far) * f);
		}
	} else if (which == 3) {     // a golden dragon that winds through the town
		float head = 62.0 - s * 10.5, d = u - head, way_ = 15.0 + 5.0 * sin(u * 0.17 + s * 0.9), wide = 2.9 * smoothstep(0.0, 3.0, d) * smoothstep(58.0, 16.0, d) + 1.2 * smoothstep(3.0, 0.0, abs(d - 3.0)), in_ = wide - abs(v - way_);
		float scale = abs(fract(d * 0.42 + 0.35 * abs(v - way_)) - 0.5) * 2.0;
		c = mix(vec3(1.0, 0.16, 0.06), vec3(1.0, 0.76, 0.2), scale) * smoothstep(0.0, 0.5, in_) * step(0.0, d) + vec3(1.0, 0.5, 0.1) * smoothstep(1.5, 0.0, abs(v - way_ - wide - 0.7)) * step(0.55, fract(d * 0.33)) * step(1.0, d) * step(d, 50.0);
		c += vec3(0.02, 0.07, 0.2) * (0.6 + 0.4 * sin(v * 0.5 - s * 2.0)) * (1.0 - smoothstep(-0.5, 0.5, in_));
	} else if (which == 4) {     // the name of the town in its own writing
		vec2 q = vec2(u + 52.0 - s * 6.0, v - 6.0) / 17.0;
		float k = floor(q.x), n = mod(k, 3.0);
		c = vec3(0.10, 0.02, 0.16) + vec3(0.0, 0.1, 0.22) * smoothstep(0.0, 30.0, v);
		if (n < 1.5 && q.y > 0.0 && q.y < 1.0) {
			float no = n < 0.5 ? 164.0 : 165.0;
			vec2 cell = vec2(fract(q.x), 1.0 - q.y);
			float ink = textureLod(g_detail, vec3((vec2(mod(no, 8.0), floor(mod(no, 64.0) / 8.0)) + clamp(cell, 0.03, 0.97)) / 8.0, 9.0), 0.0).b;
			c = mix(c, mix(vec3(0.2, 0.85, 1.0), vec3(1.0, 0.3, 0.75), q.y) * 1.15, smoothstep(0.46, 0.54, ink));
		}
	} else {                     // bars that dance to the music
		float k = floor(u / 2.4), h = fract(sin(k * 91.17) * 43758.5453), high = 7.0 + 26.0 * abs(sin(s * (1.3 + h) + h * 6.0)) * (0.55 + 0.45 * sin(s * 2.1 + k * 0.6));
		c = mix(vec3(0.1, 0.8, 1.0), vec3(1.0, 0.12, 0.6), clamp(v / 30.0, 0.0, 1.0)) * smoothstep(0.4, 0.0, v - high) * smoothstep(0.5, 0.38, abs(fract(u / 2.4) - 0.5)) + vec3(1.0) * smoothstep(0.5, 0.0, abs(v - high - 0.9));
	}
	return min(c, vec3(1.3)) * smoothstep(0.0, 1.2, s) * smoothstep(SCENE, SCENE - 1.2, s) * g_night;
}
