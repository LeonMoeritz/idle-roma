// The last touch of every picture, for all that is opaque: air, mirrored light, colours (scripts/look.gd says how much of each).
// It is part of drawing the city, no further pass over the screen: a phone need not read and write the whole picture once more, and
// the city looks the same while the camera moves and while it rests (scripts/plate.gd).
global uniform vec4 g_air;             // mist: how thick, how high it reaches above .z (metres), and .w: how much of the sun is seen in it
global uniform vec3 g_air_color;       // its colour in the shade, ready for the screen ...
global uniform vec3 g_air_sun;         // ... and what the sun adds
global uniform vec4 g_rays;            // sunbeams between the houses: their colour, and how high above the ground they can be seen (0 = none)
global uniform vec3 g_low;             // colours: what the dark ones are multiplied with ...
global uniform vec3 g_high;            // ... and the bright ones
global uniform vec4 g_grade;           // contrast, saturation, darker towards the corners, how much water and wet streets mirror
global uniform sampler2D g_tops : filter_linear, repeat_disable;    // the town from above in its own colours (scripts/hollows.gd)

const float LEAN = 0.07;      // how much of its slope a face shifts what it mirrors
#ifdef WATER
const int HALVES = 4;         // how often the way to a wall is halved to find it
const float RICH = 1.4;       // the colour of the water takes some of what it mirrors: a cherry tree would come out grey
#else
const int HALVES = 5;
const float RICH = 1.0;
#endif
// How high things are: x = with soft edges, y = as they are, z = from there down they are open, under the crown of a tree, w = how far it is to its trunk (hollows.gdshader)
vec4 heights_at(vec2 p) {
	vec3 h = textureLod(g_hollow, (p - g_hollow_box.xy) * g_hollow_box.zw, 0.0).bga;
	float high = h.y * 64.0, tree = (1.0 - h.z) * 16.0 + 0.04, from = (floor(tree) - 1.0) * 0.5;
	return vec4(h.x * h.x * 32.0, high, tree < 1.0 ? 0.0 : from + 7.5 * max(0.0, floor((high - from) / 7.5)), max(0.0, fract(tree) - 0.14) * 1.3);
}
vec3 top_at(vec2 p) { return textureLod(g_tops, (p - g_hollow_box.xy) * g_hollow_box.zw, 0.0).rgb; }
// Follows a ray over the picture of heights, from metre t on, and adds up what it runs into. rgb = the colours, a = how much of the ray they take.
// Each step looks at one spot, but asks how much of the way up to the next one lies within what stands there: so nothing flat is missed.
// Every answer is a "how much", never a plain yes or no, and so the picture has soft edges and does not jump between two pixels.
// stride = how long the first step is, and how much longer each next one. Two are enough up to metre `near`: over the river there is nothing but a bridge.
vec4 traced(vec3 from, vec3 way, float t, float near, int steps, vec2 stride, vec2 reach_) {
	vec3 c = vec3(0.0), wall = vec3(0.0);
	float rest = 1.0, known = 0.0, len = length(way.xz), last = t;
	bool stem = false, front = false;
	for (int i = 0; i < steps && rest > 0.03; i++) {
		float far = t + max(stride.x, i < 2 ? (near - t) / float(2 - i) : 0.0);
		stride.x *= stride.y;
		vec2 p = from.xz + way.xz * 0.5 * (t + far), y = from.y + way.y * vec2(t, far);
		vec4 h = heights_at(p);
		if (!stem && h.z > 0.0 && h.w < 0.95 && y.x < h.z && h.y > h.z) {      // below the crown of a tree: does the ray hit its trunk? Two spots tell how far that is, a third how far beside it
			stem = true;
			vec2 on_ = way.xz / len;
			float next = heights_at(p + on_ * 0.7).w, ahead = next > 0.95 ? -h.w : (h.w * h.w - next * next + 0.49) / 1.4, at_ = from.y + way.y * (0.5 * (t + far) + ahead / len);
			vec4 q = heights_at(p + on_ * ahead);
			float much = 0.8 * smoothstep(0.3, 0.1, q.w) * step(q.z, q.y) * smoothstep(0.0, 0.2, at_ - from.y) * smoothstep(h.z + 0.4, h.z, at_) * smoothstep(reach_.y, reach_.x, t);
			c += rest * much * vec3(0.40, 0.21, 0.10);
			known += rest * much;
			rest *= 1.0 - much;
		}
		float within = min(h.x, y.y) - max(h.z, y.x);
		if (within > 0.0) {
			float on = smoothstep(0.3, 0.7, h.y / (h.x + 0.01)), much = smoothstep(0.0, min(0.7, y.y - y.x), within) * smoothstep(reach_.y, reach_.x, t);
			much *= 0.6 + 0.4 * on;      // just beside a thing: its soft edge, but the colour there is that of the ground
			known += rest * much * on;
			if (on > 0.0 && h.z == 0.0 && !front) {      // a house: its colour is that of its front, not of wherever on the roof the step ended
				front = true;
				float in_ = 0.5 * (t + far);
				for (int k = 0; k < HALVES; k++) {
					float m = 0.5 * (last + in_);
					if (heights_at(from.xz + way.xz * m).y > from.y + way.y * m) in_ = m; else last = m;
				}
				wall = top_at(from.xz + way.xz * (in_ + 0.35 / len)) * mix(0.7, 1.0, smoothstep(0.0, 3.0, way.y * in_));      // darker further down
			}
			if (on > 0.0) c += rest * much * on * (h.z == 0.0 ? wall : top_at(p) * (1.0 - 0.3 * smoothstep(0.3, 3.0, h.x - y.x)));
			rest *= 1.0 - much;
		}
		last = 0.5 * (t + far);
		t = far;
	}
	return vec4(c / max(known, 0.001), (1.0 - rest) * smoothstep(0.03, 0.3, known));
}
#ifdef WATER
// The wall of the quay is no part of the picture of heights, but where it stands is known. How much of it does the ray meet, and after how many metres?
vec4 quay(vec3 from, vec3 way, out float t) {
	float z = from.z, side_ = 1.0;
	t = 0.0;
	for (int i = 0; i < 2; i++) {      // to the straight line along the bank, and once more from there
		float a = (z + g_river.w) * g_river.z, bends = g_river.y * g_river.z * cos(a), to = way.x - bends * way.z;
		if (i == 0) side_ = to < 0.0 ? -1.0 : 1.0;
		t += (side_ * g_river_half - (from.x + way.x * t - g_river.x - g_river.y * sin(a))) / (side_ * max(abs(to), 0.05));
		t = clamp(t, 0.0, 30.0);
		z = from.z + way.z * t;
	}
	vec3 p = from + way * t;
	float up = p.y - from.y;
	if (up > 5.0) return vec4(0.0);
	p.x += side_ * 0.2;
	float high = max(heights_at(p.xz).y, from.y + 0.8);
	p.x += side_ * 0.15;
	return vec4(top_at(p.xz) * mix(0.34, 0.62, smoothstep(0.1, 0.7, up)), smoothstep(0.25, -0.15, p.y - high));      // wet and dark at its foot
}
#endif
// Light mirrored by water or a wet street that faces wn: what stands behind it, or else the sky
// clear = a puddle: a film of water lies still and shows the sky as well
vec3 mirrored(vec3 seen, vec3 wn, float much, vec3 eye, float clear) {
	vec3 look = normalize(at - eye), from = at;
	float flat_ = 1.0 - max(0.0, dot(-look, wn)), much_ = much * mix(0.5 + 0.5 * flat_ * flat_, 0.95, clear);
	// The picture is that of a still surface. Each face only shifts it a little, and all of it wavers: the faces' own slopes would tear it to shreds
	vec3 way = normalize(vec3(look.x + wn.x * LEAN, max(-look.y, 0.12), look.z + wn.z * LEAN));
	vec2 sway = waves(vec3(at.x * 1.9 + at.z * 1.3 - g_time * 1.1, at.z * 2.7 - at.x * 0.8 + g_time * 0.9, 0.0)).xy;
	from.xz += sway * 0.05;
	way.xz += vec2(-way.z, way.x) * 0.02 * (sway.x + sway.y);
	vec4 hit = vec4(0.0);
#ifdef WATER
	from.y = level + fall(at.z);
	from.xz += wn.xz * 0.6;
	if (g_hollow_box.z > 0.0) {
		float bank;
		hit = quay(from, way, bank);
		if (hit.a < 0.97) {
			float t = max(0.35 - from.y, 0.9) / way.y;
			bank = min(bank, t + 5.0);
			vec4 more = traced(from, way, t, bank, SIMPLE ? 6 : 9, SIMPLE ? vec2(0.9, 1.4) : vec2(0.6, 1.25), vec2(12.0, 32.0));
			hit = vec4(mix(more.rgb * more.a, hit.rgb, hit.a), 1.0 - (1.0 - hit.a) * (1.0 - more.a));
			hit.rgb /= max(hit.a, 0.001);
		}
	}
	much_ *= mix(1.0, 1.0 + 0.3 * flat_, hit.a);
#else
	if (g_hollow_box.z > 0.0) hit = traced(from, way, max(0.35, 0.3 - from.y) / way.y, 0.0, SIMPLE ? 4 : 8, SIMPLE ? vec2(1.1, 1.6) : vec2(0.8, 1.3), SIMPLE ? vec2(6.0, 18.0) : vec2(10.0, 30.0));
	much_ *= 1.0 + 0.35 * hit.a;
#endif
	hit.rgb = max(mix(vec3(dot(hit.rgb, vec3(0.33))), hit.rgb, RICH), vec3(0.0)) * mix(1.12, 0.8, g_night);
	vec3 light = encode(mix(g_down, g_up, 0.55) / PI + g_sun_color * 0.05);
	vec3 streaks = vec3(0.0);
	float wave = 0.0;
	if (g_night > 0.0) {
		vec2 u = (at.xz + way.xz * 5.0 - g_box.xy) * g_box.zw;
		light += sqrt(textureLod(g_lamps, u, 0.0).rgb) * 0.55 * g_night;
#ifdef WATER
		// The lights of the town stand in the water as long streaks: what shines within thirty metres behind the bank
		vec2 far = way.xz * (1.0 + 0.3 * sway.x) * g_box.zw;      // the ripples run the lamps into each other
		streaks = textureLod(g_lamps, u + far * 5.0, 0.0).rgb * 0.8 + textureLod(g_lamps, u + far * 12.0, 1.0).rgb * 0.7 + textureLod(g_lamps, u + far * 20.0, 1.0).rgb * 0.55;
		streaks = sqrt(max(streaks * 1.6 - dot(streaks, vec3(0.2)), vec3(0.0))) * g_night; wave = sway.y;      // colours first: white light would only make the water grey
#endif
	}
	vec3 sky = mix(g_air_color, vec3(0.55, 0.74, 0.92) * light, 0.5);
	seen = mix(seen, mix(sky, hit.rgb * light * 0.8, hit.a), much_ * mix(0.16 + 0.7 * flat_ * flat_ * flat_ + 0.5 * clear, 1.0, hit.a));
#ifdef WATER
	float bright = max(streaks.r, max(streaks.g, streaks.b));
	much_ *= mix(0.2, 1.0, smoothstep(0.1, 0.4, 1.0 - min(streaks.r, min(streaks.g, streaks.b)) / max(bright, 0.001)));      // white light has no colour to give
	seen = mix(seen, streaks / max(bright, 0.001), much_ * mix(0.1, 0.9, smoothstep(0.3, 0.75, streaks.b / max(bright, 0.001))) * smoothstep(0.1, 1.1, bright + 0.2 * wave));      // broken by the ripples; neon, hardly the plain lamps: gold on blue is mud
#else
	if (g_night > 0.0) {
		// A wet street after dark: the ground itself goes nearly black, and every light behind it pulls a long streak towards the viewer, broken by the grain of the asphalt
		vec2 u = (at.xz - g_box.xy) * g_box.zw, far = way.xz / max(length(way.xz), 0.1) * g_box.zw;
		vec2 grain = waves(vec3(at.x * 5.3 + at.z * 2.1, at.z * 6.1 - at.x * 2.7, 0.0)).xy;
		far *= 1.0 + 0.16 * grain.x * (1.0 - clear);
		vec3 s = textureLod(g_lamps, u + far * 2.2, 0.0).rgb + textureLod(g_lamps, u + far * 5.0, 0.0).rgb * 0.85 + textureLod(g_lamps, u + far * 9.0, 1.0).rgb * 0.7;
		if (!SIMPLE) s += textureLod(g_lamps, u + far * 14.0, 1.0).rgb * 0.55;
		s = max(s - 0.4 * min(s.r, min(s.g, s.b)), vec3(0.0));      // the colour of the sign rather than its white
		float most = max(s.r, max(s.g, s.b)), on = smoothstep(0.12, 1.5, most + 0.16 * grain.y);
		seen = seen * (1.0 - 0.42 * much_ * g_night) + s / max(most, 0.001) * on * much_ * g_night * (0.2 + 0.5 * flat_ + 0.22 * clear) * (1.0 - 0.6 * hit.a);
	}
#endif
	return seen;
}

vec3 graded(vec3 c, vec2 uv) {
	vec3 over = max(c - 0.78, vec3(0.0));                      // bright walls in the sun keep their shape instead of turning plain white
	c = min(c, vec3(0.78)) + 0.22 * (1.0 - exp(-over / 0.22));
	float neon = max(0.0, c.g - max(c.r, c.b));               // leaves are never as green as paint
	c += neon * vec3(0.13, -0.10, 0.02);
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	c = max(mix(vec3(l), c, g_grade.y), vec3(0.0));
	c = mix(c, c * c * (3.0 - 2.0 * c), g_grade.x);
	c *= mix(g_low, g_high, smoothstep(0.05, 0.85, l));
	uv -= 0.5;
	return c * (1.0 - g_grade.z * smoothstep(0.12, 0.5, dot(uv, uv)));
}

// c = the picture so far, wn = which way the face looks (0 = not known), uv = where on the screen, eye = the camera, ahead = where it looks
vec3 finish(vec3 c, vec3 wn, vec2 uv, vec3 eye, vec3 ahead) {
	if (g_border == 0.0) return min(c, vec3(1.0));            // the globe
	vec3 look = at - eye;
#ifndef WATER
	if (g_wet * g_grade.w > 0.02) {                 // streets in the rain
		float over = at.y - ground_at(at.xz).r - rise(at.xz);
		if (over < 0.3 && over > -0.3 && (wn.y > 0.9 || wn == vec3(0.0))) {
			// puddles: water gathers in the hollows of the pavement. They grow from the middle, dry at the edge, and drops draw rings that bend what they mirror
			vec2 p = at.xz;
			float pool = dot(waves(vec3(p.x * 0.7 + p.y * 0.31, p.y * 0.83 - p.x * 0.4, (p.x - p.y) * 0.23)), vec3(0.34)), fine = dot(waves(vec3(p.x * 2.3 - p.y * 1.1, p.y * 2.9 + p.x * 1.3, p.x * 4.3 + p.y * 3.7)), vec3(0.3, 0.3, 0.12));
			float deep = pool + 0.24 * fine - mix(0.95, 0.56, g_wet), film = smoothstep(0.0, 0.14, deep), near_ = smoothstep(85.0, 35.0, length(look));      // from afar single drops would only be specks
			vec3 up = vec3(0.0, 1.0, 0.0);
			if (film > 0.0) {
				float ring = 0.0;
				if (g_rain > 0.0 && near_ > 0.0) {
					for (int i = 0; i < 2; i++) {
						vec2 q = p * (i == 0 ? 0.9 : 1.4) + float(i) * 0.37, k = floor(q), d = q - k - 0.5;
						float h = fract(sin(dot(k, vec2(12.9898, 78.233))) * 43758.5453), u = fract(g_time * (0.8 + 0.5 * h) + h * 9.0), l = length(d);
						float w = sin((l - u * 0.46) * 30.0) * smoothstep(0.12, 0.0, abs(l - u * 0.46)) * (1.0 - u) * (1.0 - u) * step(h, g_rain * 0.7) * near_;
						up.xz += d / max(l, 0.05) * w * 1.1 * film; ring += w * film;
					}
				}
				c = c * mix(0.84, 0.6, film) + 0.05 * max(0.0, ring);      // dark ground under it
			} else c *= 1.0 - 0.16 * smoothstep(-0.2, 0.0, deep);      // soaked around it
			c = mirrored(c, up, g_wet * g_grade.w * (0.45 + 0.35 * smoothstep(-0.5, 0.0, deep) + 0.25 * film), eye, film * 0.45);
		}
	}
#endif
	float above = g_air.z + g_air.y - at.y;
	if (g_air.x > 0.0 && above > 0.0) {
		vec3 way = normalize(look);
		float len = min(above / max(-way.y, 0.08), 60.0);
		vec3 mid = at - way * len * 0.5;
		vec2 p = mid.xz / 19.0 + g_time * vec2(0.021, 0.013);                      // it drifts in banks, and wisps run through them
		p += 0.7 * waves(vec3(p.yx * vec2(0.9, 0.77) + vec2(0.7, 2.1), 0.0)).xy;
		vec3 w = waves(vec3(p.x * 1.3 + p.y * 0.5, p.y * 1.17 - p.x * 0.8 + 1.3, dot(p, vec2(2.9, -2.3)) + g_time * 0.05));
		float bank = smoothstep(-0.35, 0.95, w.x * 0.45 + w.y * 0.4 + w.z * 0.25);
		bank = 0.14 + 1.9 * bank + 0.45 * smoothstep(5.0, 0.0, abs(mid.x - river_x(mid.z)) - g_river_half);      // thickest over the water
		float much = 1.0 - exp(-g_air.x * len * min(above / g_air.y, 1.0) * bank);
		vec3 color = g_air_color;
		if (g_night > 0.0) color += sqrt(textureLod(g_lamps, (mid.xz - g_box.xy) * g_box.zw, 0.0).rgb) * 0.5 * g_night;      // it glows around the lamps
#ifndef LITE
		if (g_air.w > 0.0 && g_shadow.x > 0.0) {             // shafts of light: is there sun on the way through the mist?
			float open = 1.0;
			if (!SIMPLE) {
				open = 0.0;
				for (int i = 0; i < 4; i++) {
					vec3 q = (g_sun_map * vec4(at - way * len * (0.14 + 0.24 * float(i)), 1.0)).xyz;
					open += 0.25 * step(q.z - g_shadow.z, depth_in(texelFetch(g_still, ivec2(clamp(q.xy, vec2(0.0), vec2(0.9999)) * g_shadow.x), 0)));
				}
			}
			color += g_air_sun * open * (0.75 + 0.5 * max(0.0, dot(normalize(way.xz + vec2(1e-4)), -normalize(g_sun.xz + vec2(1e-4)))));      // brighter towards the sun
		}
#endif
		c = mix(c, color, clamp(much, 0.0, 0.62));
	}
#ifndef LITE
	// Sunbeams: how much of the way from the eye down to here lies in the sun? Only where houses or trees leave some of it in the shade are there beams; high quality only
	float up_ = g_air.z + g_rays.w - at.y;
	if (g_rays.w > 0.0 && up_ > 0.0 && g_shadow.x > 0.0 && !SIMPLE) {
		vec3 way = normalize(look);
		float len = min(up_ / max(-way.y, 0.2), 42.0), off = fract(52.9829 * fract(dot(uv * vec2(1913.0, 1079.0), vec2(0.06711, 0.00584)))), open = 0.0;
		vec4 a = g_sun_map * vec4(at, 1.0), b = g_sun_map * vec4(-way * len, 0.0);
		for (int i = 0; i < 9; i++) {
			float t = (float(i) + off) / 9.0;
			vec3 q = a.xyz + b.xyz * t;
			open += (1.0 - 0.75 * t) * step(q.z - g_shadow.z, depth_in(texelFetch(g_still, ivec2(clamp(q.xy, vec2(0.0), vec2(0.9999)) * g_shadow.x), 0)));
		}
		open /= 5.95;
		// they are not all alike: leaves, wires and clouds cut them up. Measured across both the sun and the view, so that each stays one straight beam
		float x = dot(at, normalize(cross(g_sun, ahead)));
		vec3 w = waves(vec3(x * 0.9 + g_time * 0.03, x * 2.3 - g_time * 0.05, x * 0.31));
		float part = 0.3 + 0.7 * smoothstep(-0.5, 0.8, w.x * 0.5 + w.y * 0.35 + w.z * 0.4), beam = open * (1.9 - 1.8 * open) * part * (0.7 + 0.6 * max(0.0, dot(way, g_sun)));
		c += g_rays.rgb * beam * (1.0 - 0.75 * c);
	}
#endif
	return min(graded(c, uv), vec3(1.0));
}
