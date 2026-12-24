// The last touch of every picture, for all that is opaque: air, mirrored light, colours (scripts/look.gd says how much of each).
// It is part of drawing the city, no further pass over the screen: a phone need not read and write the whole picture once more, and
// the city looks the same while the camera moves and while it rests (scripts/plate.gd).
global uniform vec4 g_air;             // mist: how thick, how high it reaches above .z (metres), and .w: how much of the sun is seen in it
global uniform vec3 g_air_color;       // its colour in the shade, ready for the screen ...
global uniform vec3 g_air_sun;         // ... and what the sun adds
global uniform vec3 g_low;             // colours: what the dark ones are multiplied with ...
global uniform vec3 g_high;            // ... and the bright ones
global uniform vec4 g_grade;           // contrast, saturation, darker towards the corners, how much water and wet streets mirror
global uniform sampler2D g_tops : filter_linear, repeat_disable;    // the town from above in its own colours (scripts/hollows.gd)

float height_at(vec2 p) { return textureLod(g_hollow, (p - g_hollow_box.xy) * g_hollow_box.zw, 0.0).g * 64.0; }
vec3 top_at(vec2 p) { return textureLod(g_tops, (p - g_hollow_box.xy) * g_hollow_box.zw, 0.0).rgb; }
// Follows a ray over the picture of heights that belongs to the soft shade: what does it hit first? rgb = its colour, a = how sure that is
vec4 traced(vec3 from, vec3 way, int steps, float wider) {
	if (g_hollow_box.z == 0.0) return vec4(0.0);
	float t = 0.7, last = 0.0;
	if (from.y < -0.25) {         // a river lies lower than the picture knows: first out of its bed, or against its bank
		t = max(t, (0.35 - from.y) / way.y);
		vec3 p = from + way * t;
		if (abs(p.x - river_x(p.z)) > g_river_half + 0.3) return vec4(top_at(p.xz) * 0.62, 1.0);
		last = t;
		t += 0.6;
	}
	for (int i = 0; i < steps; i++) {
		vec3 p = from + way * t;
		if (height_at(p.xz) > p.y) {
			for (int k = 0; k < 5; k++) {          // where exactly
				float m = 0.5 * (last + t);
				p = from + way * m;
				if (height_at(p.xz) > p.y) t = m; else last = m;
			}
			p = from + way * (t + 0.35);
			vec2 across = normalize(vec2(-way.z, way.x)) * 0.55;
			float broad = smoothstep(-1.3, -0.1, min(min(height_at(p.xz + across), height_at(p.xz - across)), height_at(p.xz + way.xz * 0.5)) - p.y);      // nothing as thin as a lamp post: that would be a row of dots
			return vec4(top_at(p.xz), smoothstep(30.0, 14.0, t) * broad);
		}
		last = t;
		t = t * wider + 0.25;
	}
	return vec4(0.0);
}
// Light mirrored by water or a wet street that faces wn: what stands behind it, or else the sky
vec3 mirrored(vec3 seen, vec3 wn, float much, vec3 eye) {
	vec3 look = normalize(at - eye), way = reflect(look, wn);
	way = normalize(vec3(way.x, max(way.y, 0.12), way.z));
	float flat_ = 1.0 - max(0.0, dot(-look, wn)), much_ = much * (0.5 + 0.5 * flat_ * flat_);
	bool river = at.y < -0.25;
	vec4 hit = traced(at + vec3(0.0, river ? 0.1 : 0.4, 0.0), way, river && !SIMPLE ? 9 : 6, river && !SIMPLE ? 1.45 : 1.75);      // a wet street shows less of it
	vec3 light = encode(mix(g_down, g_up, 0.55) / PI + g_sun_color * 0.05);
	if (g_night > 0.0) {
		vec2 u = (at.xz + way.xz * 5.0 - g_box.xy) * g_box.zw;
		light += sqrt(textureLod(g_lamps, u, 0.0).rgb) * 0.55 * g_night;
	}
	vec3 sky = mix(g_air_color, vec3(0.55, 0.74, 0.92) * light, 0.5);
	return mix(seen, mix(sky, hit.rgb * light * 0.8, hit.a), much_ * mix(0.16 + 0.7 * flat_ * flat_ * flat_, 1.0, hit.a));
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

// c = the picture so far, wn = which way the face looks (0 = not known), uv = where on the screen, eye = the camera
vec3 finish(vec3 c, vec3 wn, vec2 uv, vec3 eye) {
	if (g_border == 0.0) return min(c, vec3(1.0));            // the globe
	vec3 look = at - eye;
#ifndef WATER
	if (g_wet * g_grade.w > 0.02 && !SIMPLE) {                 // streets in the rain
		float over = at.y - ground_at(at.xz).r - rise(at.xz);
		if (over < 0.3 && over > -0.3 && (wn.y > 0.9 || wn == vec3(0.0))) {
			float pool = 0.5 + 0.5 * dot(waves(vec3(at.x * 0.7 + at.z * 0.31, at.z * 0.83 - at.x * 0.4, (at.x - at.z) * 0.23)), vec3(0.34));
			c = mirrored(c, vec3(0.0, 1.0, 0.0), g_wet * g_grade.w * (0.45 + 0.75 * smoothstep(0.35, 0.8, pool)), eye);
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
		c = mix(c, color, clamp(much, 0.0, 0.85));
	}
	return min(graded(c, uv), vec3(1.0));
}
