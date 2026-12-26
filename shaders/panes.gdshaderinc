// Windows, shop fronts, railings, roof tiles: one flat rectangle each in the model (2 triangles), and this draws what is on it.
// UV2 = metres from the middle of the rectangle, plus 32 times the number of its kind on y (tools/web/js/facade.js, build_models.gd).
// Panes are really set back: what one sees of them, of the reveal and of the room behind moves with the camera.
varying vec2 spot;             // metres from the middle
varying flat vec3 pane;        // half its width and height (not for tiles, stone, zinc and boards, which may have any shape), and which kind it is (0 = an ordinary face)

const vec3 FRAME = vec3(0.84, 0.79, 0.68);

float hash1(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cover(float x, float px) { return clamp(x / px + 0.5, 0.0, 1.0); }                                                 // 1 where x > 0, with a soft edge one pixel wide
float rule(float d, float w, float px) { return clamp((w - abs(d)) / px + 0.5, 0.0, 1.0) * min(1.0, 2.0 * w / px + 0.12); }     // 2 w wide; what gets thinner than a pixel fades instead of flickering
float every(float x, float step_) { return (fract(x / step_ + 0.5) - 0.5) * step_; }                                    // how far to the next multiple of step_
float seen_by(float size, float px) { return clamp(size / px * 0.5 - 0.5, 0.0, 1.0); }                                  // is a pattern of this size large enough on the screen?

// c = the colour of the face, wn = which way it looks, px = how many metres a pixel is wide. glass = how much of it is glass, lit = how bright the room behind it is
vec3 painted(vec3 c, vec3 wn, vec3 eye, float px, float id, out float glass, out float lit) {
	glass = 0.0;
	lit = 0.0;
	int kind = int(pane.z + 0.5);
	vec2 h = pane.xy, p = spot, q = abs(p);
	if (kind < 5 || kind == 9 || kind == 10) {
		// how far one sees to the side for every metre behind the wall
		vec3 d = at - eye;
		vec2 slip = vec2(dot(d.xz, vec2(wn.z, -wn.x)), d.y) / max(dot(d, -wn), 0.35 * length(d));
		vec2 o = h - vec2(0.07, 0.06);                 // the opening
		vec3 edge = FRAME, wood = FRAME * 0.92;
		float deep = 0.14, sill = 0.0;
		if (kind == 2) o.x = h.x * 0.54;               // the rest are the shutters
		if (kind == 3) { p.y -= 0.05; o = h - vec2(0.09, 0.27); deep = 0.2; edge = c; wood = c * 0.8 + 0.02; p.y += 0.0; }
		if (kind == 4) { edge = FRAME * 0.9; deep = 0.12; o = h - vec2(0.09, 0.05); }
		if (kind == 9) { edge = c; wood = c; deep = 0.05; o = h - 0.05; }
		if (kind == 10) { edge = c; wood = c * 0.45; deep = 0.16; o = h - vec2(0.12, 0.1); }
		vec2 g = p + slip * deep, r = p + slip * (deep + (kind == 3 ? 0.7 : 0.4));     // where the ray meets the pane, and something in the room
		float top = kind == 10 ? o.y - o.x * 0.9 * (1.0 - sqrt(max(0.0, 1.0 - min(1.0, p.x * p.x / (o.x * o.x))))) - 0.02 : o.y;    // an arch
		float hole = cover(o.x - abs(p.x), px) * cover(top - p.y, px) * cover(p.y + o.y, px);
		float side_ = cover(abs(g.x) - o.x, px), low = cover(-o.y - g.y, px);
		// the pane: dark, curtains at both sides, a little lighter towards the bottom
		float drape = kind < 3 ? cover(abs(r.x) - o.x * (0.45 + 0.35 * fract(id * 0.37)), px) * step(0.3, fract(id * 0.71)) : 0.0;
		vec3 in_ = mix(vec3(0.018, 0.024, 0.04), vec3(0.05, 0.055, 0.065), clamp(0.5 - g.y / h.y * 0.5, 0.0, 1.0)) + drape * vec3(0.15, 0.13, 0.11);
		float bright = 0.62 + 0.5 * smoothstep(-o.y, o.y, r.y) - 0.3 * drape, bars = 0.0;
		if (kind < 3) {
			float t = o.y * 0.42;
			bars = max(max(rule(g.x, 0.022, px), rule(g.y - t, 0.02, px)), max(rule(abs(g.x) - o.x, 0.045, px), rule(abs(g.y) - o.y, 0.045, px)));
		} else if (kind == 3) {
			// goods on two shelves, a new row for every shop
			vec2 k = vec2(floor(r.x / 0.24), floor((r.y + o.y) / 0.42)), f = vec2(fract(r.x / 0.24) - 0.5, fract((r.y + o.y) / 0.42));
			float n = hash1(k + id), good = step(0.25, n) * step(k.y, 1.0) * cover(0.33 - abs(f.x), px * 4.0) * cover(0.25 + 0.5 * n - f.y, px * 2.4) * step(0.0, r.y + o.y);
			vec3 stock = n < 0.45 ? vec3(0.55, 0.12, 0.07) : n < 0.6 ? vec3(0.6, 0.36, 0.08) : n < 0.8 ? vec3(0.14, 0.27, 0.13) : vec3(0.5, 0.42, 0.33);
			in_ = mix(in_ + vec3(0.03, 0.02, 0.012), stock * 0.55, good * seen_by(0.24, px));
			bright = 0.85 + 0.35 * smoothstep(-o.y, o.y, r.y);
			float part = o.x * 2.0 / max(1.0, floor(o.x * 2.0 / 0.95 + 0.5));
			bars = max(rule(every(g.x + o.x, part), 0.028, px), rule(g.y - o.y * 0.62, 0.022, px));
		} else if (kind == 4) {
			float t = o.y - 0.3;                    // the light over the door
			vec2 k = vec2(abs(g.x) - o.x * 0.5, mod(g.y + o.y, 0.62) - 0.31);
			float field = cover(o.x * 0.32 - abs(k.x), px) * cover(0.21 - abs(k.y), px) * step(g.y, t);
			vec3 leaf = c * (0.86 + 0.0 * field) * mix(1.0, 0.72, max(field * step(0.0, 0.17 - k.y) * cover(k.y - 0.15, px) + field * cover(-k.y - 0.15, px) * 0.0, rule(g.x, 0.012, px)));
			leaf = mix(leaf, c * 1.18, field * cover(0.15 - abs(k.y), px) * cover(o.x * 0.24 - abs(k.x), px));
			leaf = mix(leaf, vec3(0.7, 0.42, 0.08), cover(0.035 - length(vec2(g.x - 0.07, g.y + 0.08)), px));
			float above = cover(g.y - t, px);
			in_ = mix(leaf, in_, above);
			bars = max(rule(g.y - t, 0.025, px), above * rule(every(g.x, o.x * 0.66), 0.014, px));
			glass = above;
		} else if (kind == 9) {
			// paper and slender laths
			in_ = vec3(0.86, 0.83, 0.74) * (0.8 + 0.14 * step(0.5, fract((g.x + o.x) / o.x)));
			bars = max(max(rule(every(g.x + o.x, o.x * 0.5), 0.016, px), rule(every(g.y + o.y, o.y * 0.5), 0.013, px)), max(rule(g.x, 0.03, px), rule(abs(g.y) - o.y, 0.03, px)));
			bright = 0.8 + 0.25 * smoothstep(-o.y, o.y, g.y);
		} else {
			// a carved wooden lattice
			vec2 k = vec2(g.x + g.y, g.x - g.y) * 0.7071;
			bars = max(max(rule(every(k.x, 0.13), 0.026, px), rule(every(k.y, 0.13), 0.026, px)), max(rule(g.x, 0.03, px), rule(g.y - o.y * 0.1, 0.03, px)));
		}
		vec3 pic = in_ * mix(0.5, 1.0, smoothstep(0.0, 0.34, o.y - g.y));          // the lintel shades the top
		if (kind != 4) glass = kind == 9 ? 0.0 : 1.0;
		pic = mix(pic, wood * mix(0.6, 1.0, smoothstep(0.0, 0.3, o.y - g.y)), bars);
		glass *= 1.0 - bars;
		lit = (kind == 4 ? glass : 1.0 - bars) * bright;
		float wall_ = max(side_, low);                                         // the reveal, and the sill that catches the light
		pic = mix(pic, edge * mix(0.62, 1.12, low), wall_);
		lit *= 1.0 - wall_;
		glass *= (1.0 - wall_) * hole;
		lit *= hole;
		// around it
		vec3 rim_ = edge;
		if (kind == 2) {
			float leaf_ = cover(q.x - o.x - 0.035, px), lamella = every(p.y, 0.09) / 0.09 + 0.5, see = seen_by(0.09, px);
			vec3 wing_ = c * mix(0.88, mix(0.7, 1.12, lamella), see);
			wing_ = mix(wing_, c, max(rule(q.x - o.x - 0.06, 0.03, px), max(rule(q.x - h.x + 0.03, 0.03, px), max(rule(q.y - h.y + 0.04, 0.045, px), rule(p.y, 0.035, px)))) * see);
			rim_ = mix(FRAME, wing_, leaf_);
		} else if (kind == 3) {
			// the board with the name on it, and the panels below
			float y = spot.y - h.y + 0.17, n = floor(spot.x / 0.13), wide = min(h.x * 0.62, 0.35 + 1.1 * fract(id * 0.61));
			float letters = cover(0.055 - abs(y), px) * step(0.18, hash1(vec2(n, id))) * cover(0.045 - abs(every(spot.x - 0.065, 0.13)), px) * step(abs((n + 0.5) * 0.13), wide);
			rim_ = mix(c, vec3(0.86, 0.72, 0.42), letters * seen_by(0.13, px) + 0.35 * (1.0 - seen_by(0.13, px)) * step(abs(y), 0.055) * step(abs(spot.x), wide));
			rim_ = mix(rim_, c * 0.6, max(rule(spot.y - h.y + 0.31, 0.014, px), rule(spot.y - h.y + 0.03, 0.02, px)));
		} else if (kind == 10) rim_ = mix(c, c * 0.72, max(rule(q.x - h.x + 0.05, 0.012, px), rule(q.y - h.y + 0.05, 0.012, px)));
		return mix(rim_, pic, hole);
	}
	if (kind == 5) {        // an iron railing in front of its own shade
		float bars = max(rule(every(p.x, 0.115), 0.014, px), max(rule(p.y - h.y + 0.025, 0.03, px), rule(p.y + h.y - 0.05, 0.014, px)));
		vec2 k = vec2(every(p.x, 0.46), p.y);
		bars = max(bars, rule(length(k) - 0.085, 0.014, px) * seen_by(0.17, px));
		return mix(c * 0.66, vec3(0.022, 0.026, 0.035), bars);
	}
	if (kind == 6) {        // courses of stone
		float row = floor(p.y / 0.4), n = hash1(vec2(floor(p.x / 0.8 + 0.5 * mod(row, 2.0)), row)), see = seen_by(0.4, px);
		float joint = max(rule(every(p.y, 0.4), 0.018, px), rule(every(p.x + 0.4 * mod(row, 2.0), 0.8), 0.014, px));
		return c * mix(1.0, 0.94 + 0.12 * n, see) * (1.0 - 0.3 * joint);
	}
	if (kind == 7) {        // rows of roof tiles
		float row = floor(p.y / 0.26), f = fract(p.y / 0.26), x = p.x / 0.2 + 0.5 * mod(row, 2.0), n = hash1(vec2(floor(x), row)), see = seen_by(0.2, px);
		float bow = abs(fract(x) - 0.5) * 2.0, end_ = smoothstep(0.0, 0.3, f - 0.1 * bow * bow);
		return c * mix(0.93, (0.86 + 0.22 * n) * mix(0.62, 1.0, end_) * (1.06 - 0.2 * bow * bow), see);
	}
	if (kind == 8) {        // sheets of zinc with standing seams
		float x = every(p.x, 0.52), sheet = hash1(vec2(floor(p.x / 0.52 + 0.5), 3.0));
		return c * mix(1.0, 0.95 + 0.1 * sheet, seen_by(0.52, px)) * (1.0 + 0.28 * rule(x - 0.018, 0.018, px) - 0.34 * rule(x + 0.022, 0.018, px)) * (1.0 - 0.18 * rule(every(p.y, 1.1), 0.014, px));
	}
	if (kind == 11) {       // a box full of flowers
		vec2 k = floor(p / 0.1 + 0.5 * vec2(mod(floor(p.y / 0.1), 2.0), 0.0)), f = fract(p / 0.1 + 0.5 * vec2(mod(floor(p.y / 0.1), 2.0), 0.0)) - 0.5;
		float n = hash1(k + id), see = seen_by(0.1, px);
		vec3 green = mix(vec3(0.07, 0.2, 0.035), vec3(0.13, 0.31, 0.05), hash1(k * 1.7));
		return mix(mix(green, c, 0.45), mix(green, n < 0.72 ? c : mix(c, vec3(0.9), 0.6), step(0.42, n) * cover(0.42 - length(f), px * 10.0)), see);
	}
	if (kind == 12) {       // boards of wood
		float n = hash1(vec2(floor(p.x / 0.24), 1.0)), see = seen_by(0.24, px);
		return c * mix(1.0, 0.9 + 0.2 * n, see) * (1.0 - 0.35 * rule(every(p.x, 0.24), 0.014, px));
	}
	if (kind == 13) {       // a striped awning
		float s = step(0.5, fract(p.x / 0.5 + 0.25));
		s = mix(0.5, clamp(0.5 + every(p.x, 0.5) * 0.0 + (abs(every(p.x, 0.5)) - 0.125) / px, 0.0, 1.0), seen_by(0.5, px));
		return mix(c, vec3(0.88, 0.82, 0.7), s) * (1.0 - 0.18 * rule(p.y + h.y - 0.13, 0.012, px));
	}
	if (kind == 14) {       // a wall of Kyoto: white plaster between upright posts and level rails, nothing slants
		float n = max(1.0, floor(h.x * 2.0 / 0.9 + 0.5)), w = h.x * 2.0 / n;
		float bars = max(max(rule(every(p.x + h.x, w), 0.05, px), rule(q.y - h.y + 0.05, 0.055, px)), rule(p.y - h.y * 0.3, 0.032, px));
		return mix(vec3(0.82, 0.77, 0.66) * mix(1.0, 0.9, smoothstep(0.35, 0.0, h.y - p.y)), c, bars);      // the eaves shade the top
	}
	// ---- Shanghai: a whole front of a tower, a neon sign, a wall of light on two triangles each. They have a glow below -1 (light at night only); what is not
	// lit gets darker by night instead. The digits behind the comma of the glow are the number of the house.
	float name_ = kind == 18 && id < -11878.0 ? floor(-id - 11878.9) : -1.0;      // a sign that shines with 1.9 and a little says where the name of its place begins
	if (kind > 15 && kind < 20) id = mod(floor(id * 4.0 + 0.5), 977.0);      // the same for every pixel, or the dice fall anew in each
	if (kind == 16 || kind == 17) {
		bool flats = kind == 17, old_ = id > 796.5 && id < 871.5;      // an old house of few floors
		vec2 want = old_ ? vec2(0.86, 1.4) : flats ? vec2(0.78, 1.4) : vec2(0.45, 1.4);      // a storey is as high as in tools/web/js/skyline.js: a little more than a person
		float style = flats ? 0.0 : floor(4.0 * hash1(vec2(id, 7.0)));      // 0 = all glass, 1 = ribbons of windows, 2 = fins from top to bottom, 3 = a frame every third pane
		vec2 n = max(vec2(1.0), floor(2.0 * h / want + 0.5)), s = 2.0 * h / n;
		// On a front with a slanting edge the metres of the model run askew, and the floors with them: there the spot in the city counts
		float slant = abs(dFdx(p.y) * dFdy(at.y) - dFdy(p.y) * dFdx(at.y));
		if (slant > 0.2 * length(vec2(dFdx(at.y), dFdy(at.y))) * length(vec2(dFdx(p.y), dFdy(p.y)))) { s = want; p = vec2(dot(at.xz, vec2(wn.z, -wn.x)), at.y) - h; }
		vec2 k = floor((p + h) / s), f = p + h - (k + 0.5) * s;
		vec2 room_ = vec2(flats ? k.x : floor((k.x + floor(3.0 * hash1(vec2(k.y, id + 5.0)))) / (2.0 + floor(2.0 * hash1(vec2(id, 41.0))))), k.y);      // two or three panes are one room
		float a = hash1(room_ + id), b = hash1(k * 1.7 + id + 3.0), see = seen_by(s.x, px), up = clamp((at.y - 1.5) / 26.0, 0.0, 1.0), floor_ = hash1(vec2(k.y, id));
		vec2 o = flats ? s * vec2(0.3, 0.27) : vec2(s.x * 0.5 - (style == 1.0 ? 0.006 : style == 2.0 ? 0.05 : 0.016), s.y * (style == 1.0 ? 0.31 : 0.36));
		// What gives a tall front its scale from afar: floors full of machines behind louvres, and piers from top to bottom. Both stand out: a lit side, and a shadow beside them
		float every_ = 15.0 + floor(6.0 * hash1(vec2(id, 21.0))), plant = flats || old_ || style == 0.0 || at.y < 14.0 ? 0.0 : step(mod(floor((at.y - f.y) / s.y) + floor(9.0 * hash1(vec2(id, 23.0))), every_), 0.5), bay = (style == 2.0 ? 4.0 : style == 1.0 ? 7.0 : 5.0) * s.x;
		float to_pier = every(p.x + h.x, bay);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		float side_ = dot(g_sun, vec3(wn.z, 0.0, -wn.x)) > 0.0 ? 1.0 : -1.0;
#else
		float side_ = dot(normalize(vec3(-0.46, 1.0, 0.62)), vec3(wn.z, 0.0, -wn.x)) > 0.0 ? 1.0 : -1.0;
#endif
		float pier = flats || old_ || n.x < 5.0 ? 0.0 : rule(to_pier, 0.05, px), beside = flats || old_ || n.x < 5.0 ? 0.0 : clamp(1.0 - (-to_pier * side_ - 0.05) / 0.13, 0.0, 1.0) * step(0.05, -to_pier * side_);
		float rise_ = flats ? s.y * 0.06 : s.y * 0.48 - o.y, hole = cover(o.x - abs(f.x), px) * cover(o.y - abs(f.y - rise_), px);
		hole *= 1.0 - max(pier, plant);
		vec3 d = normalize(at - eye), wall = c, pane_;
		float gone_ = 1.0 - abs(dot(d, wn)), mirror = 0.16 + 0.84 * gone_ * gone_ * gone_;
		// The room behind the pane: light from the ceiling, and dark shapes in front of its far wall. They move against the frame
		vec2 slip = vec2(dot(d.xz, vec2(wn.z, -wn.x)), d.y) / max(dot(d, -wn), 0.35), in_ = f + slip * 0.16;
		float room = 0.82 + 0.4 * smoothstep(-o.y, o.y, in_.y) - 0.22 * step(in_.y + o.y, s.y * (0.1 + 0.4 * hash1(floor(vec2(in_.x / (s.x * 0.31), k.y)) + id))) * seen_by(s.x * 0.3, px);
		// by night: many small lights, most of them dim, a floor here and there that works late, and quarters of the front that are asleep
		float busy = flats ? 0.5 : 0.2 + 0.4 * smoothstep(0.35, 0.75, hash1(floor(k / vec2(7.0, 3.0)) + id)) + 0.6 * step(0.9, floor_), on = step(a, busy), much = 0.16 + 0.84 * b * b * b;
		if (floor_ > 0.9 && !flats) much = 0.55 + 0.2 * b;
		float hue = hash1(k * 2.3 + id + 11.0);
		vec3 lamp = flats ? (hue < 0.62 ? vec3(1.0, 0.6, 0.27) : hue < 0.95 ? vec3(0.7, 0.83, 1.0) : vec3(1.0, 0.3, 0.6)) : hue < 0.24 ? vec3(1.0, 0.64, 0.32) : hue < 0.8 ? vec3(0.55, 0.76, 1.0) : vec3(0.16, 0.8, 1.0);
		vec3 dusk_ = vec3(0.0);
		if (flats) {
			pane_ = vec3(0.03, 0.045, 0.06) * (0.8 + 0.8 * b) + vec3(0.14, 0.19, 0.24) * mirror;
			wall *= 1.0 - 0.24 * rule(f.y + s.y * 0.5, 0.018, px) - 0.1 * step(0.5, fract(k.x * 0.25 + 0.1)) * see;
			float box = cover(s.x * 0.17 - abs(f.x + s.x * 0.08), px) * cover(s.y * 0.07 - abs(f.y + s.y * 0.32), px) * step(0.45, b);      // the cooler under the window
			wall = mix(wall, vec3(0.62, 0.64, 0.64), box);
			float cloth = cover(s.x * 0.27 - abs(f.x), px) * cover(s.y * 0.08 - abs(f.y + s.y * 0.33), px) * step(b, 0.16);              // washing on a pole
			wall = mix(wall, a < 0.3 ? vec3(0.55, 0.12, 0.13) : a < 0.6 ? vec3(0.75) : vec3(0.12, 0.3, 0.52), cloth);
		} else {
			// Glass. No two panes hang quite straight: each mirrors a slightly different spot, and that is what makes a front of glass look like one
			vec2 crook = (vec2(a, b) - 0.5) * vec2(0.11, 0.07) * see;
			vec3 r = reflect(d, normalize(wn + vec3(wn.z, 0.0, -wn.x) * crook.x + vec3(0.0, crook.y, 0.0)));
			// higher up the sky, with clouds that are drawn out along the front ...
			vec2 sky_at = r.xz * 2.6 + at.xz * 0.045 + vec2(at.y * 0.11, -at.y * 0.07);
			float cloud = smoothstep(-0.1, 0.55, dot(waves(vec3(sky_at.x * 1.7 + sky_at.y, sky_at.y * 2.3 - sky_at.x * 0.7, sky_at.x * 3.9 + sky_at.y * 3.1)), vec3(0.42, 0.38, 0.2)));
			vec3 sky = mix(mix(vec3(0.62, 0.76, 0.88), vec3(0.16, 0.36, 0.66), clamp(0.35 + 0.9 * up + 0.8 * crook.y / 0.07 * 0.25, 0.0, 1.0)), vec3(0.93, 0.95, 0.98), cloud * 0.62);
			// ... further down what stands across the street, or the street itself
			float far = min((at.y - 0.2) / max(-r.y, 0.12), 34.0), town = 0.0;
			vec2 there = at.xz + r.xz * far;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			if (g_hollow_box.z > 0.0) for (int i = 0; i < (SIMPLE ? 1 : 3); i++) {
				float t = far * (SIMPLE ? 0.55 : 0.2 + 0.28 * float(i)); vec2 q_ = at.xz + r.xz * t;
				float high = textureLod(g_hollow, (q_ - g_hollow_box.xy) * g_hollow_box.zw, 0.0).g * 64.0;
				town = max(town, smoothstep(-0.8, 0.8, high - at.y - r.y * t));
			}
#endif
			vec3 across = mix(vec3(0.17, 0.2, 0.25), c * 0.3 + vec3(0.05, 0.07, 0.1), 0.5) * (0.75 + 0.5 * step(0.5, fract((at.y + r.y * far * 0.5) * 1.28)) * town);
			float open = smoothstep(0.05, 0.75, up + 0.22 * cloud - 0.3 * town + 0.25 * gone_);
			vec3 seen_ = mix(mix(vec3(0.3, 0.34, 0.39), across, town), sky, open);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
			float sun_ = pow(max(0.0, dot(vec3(r.x, abs(r.y), r.z), g_sun)), 60.0);
#else
			float sun_ = pow(max(0.0, dot(vec3(r.x, abs(r.y), r.z), normalize(vec3(-0.46, 1.0, 0.62)))), 60.0);
#endif
			pane_ = mix(c * (0.34 + 0.12 * b), seen_, clamp(mirror + 0.24 * open, 0.0, 0.85)) + vec3(1.0, 0.9, 0.72) * sun_ * 0.8;
			// by night it mirrors the lights of the street, colour and all
			dusk_ = vec3(0.012, 0.022, 0.05) * (1.0 + 1.5 * up) + c * 0.05 + textureLod(g_lamps, (there - g_box.xy) * g_box.zw, 0.0).rgb * (0.1 + 0.5 * mirror) * (1.0 - 0.6 * town) * smoothstep(26.0, 3.0, far);
			wall = style == 1.0 ? mix(c, vec3(0.72, 0.77, 0.83), 0.6) : style == 2.0 ? mix(c, vec3(0.6, 0.66, 0.74), 0.45) : mix(c * 0.7, vec3(0.5, 0.57, 0.66), 0.35);
			// the glass goes on in front of the floor slab, only darker and never lit; a thin bar parts each pane
			if (style == 0.0 || style == 3.0) wall = mix(wall, pane_ * 0.62, cover(s.x * 0.5 - 0.016 - abs(f.x), px) * step(f.y, rise_ - o.y - 0.03) * step(0.03 - s.y * 0.5, f.y));
			pane_ *= 1.0 - 0.35 * rule(f.y - rise_ + o.y * 0.45, 0.016, px);
		}
		if (plant > 0.0) wall *= mix(1.0, 0.72 + 0.4 * rule(every(f.y, 0.2), 0.05, px), seen_by(0.2, px));      // the colour of the frame, or it would be a black gap in the front
		wall = mix(wall, mix(c, vec3(0.80, 0.84, 0.88), 0.72), pier);
		// each pane sits a little behind the frame, which throws a shadow on it from above and from the side of the sun
		float inset = flats ? 0.09 : 0.06, sunk = max(clamp(1.0 - (o.y - (f.y - rise_)) / inset, 0.0, 1.0), clamp(1.0 - (o.x - f.x * side_) / inset, 0.0, 1.0)) * see;
		pane_ *= 1.0 - 0.45 * sunk;
		vec3 day = mix(wall, pane_, hole);
		vec3 night = (flats ? pane_ * 0.18 : dusk_ * 0.55) + lamp * (on * much * clamp(room, 0.3, 1.3));
		float share = o.x * o.y / (s.x * s.y) * 4.0;                       // from far away: the mean of it all
		bool show_ = !flats && !old_ && mod(id, 3.0) < 0.5;      // every third tower has strips of lamps and is dark but for them; led() in sights_sh.js picks its number
		vec3 wall_ = (wall * vec3(0.075, 0.085, 0.13) + dusk_ * 0.3) * (show_ ? 0.22 : 0.5), dark = mix(wall_, night, hole) + plant * vec3(0.030, 0.045, 0.075) * (0.7 + 0.6 * smoothstep(-0.5, 0.5, f.y / s.y));
		day = mix(mix(wall, pane_, share), day, see);
		dark = mix(mix(wall_, (flats ? vec3(0.3, 0.22, 0.15) : dusk_ * 0.5 + vec3(0.07, 0.1, 0.15)), share), dark, see);
		// Two sides of a tower never have the same light: the one towards the sun or the moon, and the other. Down between the houses it gets darker
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		float turned_ = 0.5 + 0.5 * dot(normalize(wn.xz + vec2(1e-4)), normalize(g_sun.xz + vec2(1e-4)));
#else
		float turned_ = 0.5 + 0.5 * dot(normalize(wn.xz + vec2(1e-4)), normalize(vec2(-0.46, 0.62)));
#endif
		float street = smoothstep(0.0, 14.0, at.y - ground_at(at.xz).r), shade_ = (1.0 - 0.3 * beside) * mix(0.72, 1.0, street);
		day *= shade_ * mix(0.78, 1.12, turned_);
		dark *= (1.0 - 0.3 * beside) * mix(0.62, 1.22, turned_);
		// strips of lamps along the floors, or up the piers: what they show is in leds.gdshaderinc
		if (g_night > 0.0 && show_) lit = 2.0 + min(1.0, mix(0.8, max(rule(every(p.y + h.y, s.y), 0.07, px), style == 2.0 ? pier : 0.0), seen_by(s.y * 0.5, px))) * smoothstep(4.0, 7.0, at.y);      // from afar they run into one picture
		return mix(day, dark, g_night);
	}
	if (kind == 18) {       // a sign: a tube of light round it, and characters that look like writing
		bool tall = h.y > h.x; float w = tall ? h.x : h.y, l = tall ? h.y : h.x, n = max(1.0, floor(l / w + 0.3)), s = 2.0 * l / n, t = (tall ? -p.y : p.x) + l, k = floor(t / s);
		vec2 u = (tall ? vec2(p.x, -(t - (k + 0.5) * s)) : vec2(t - (k + 0.5) * s, p.y)) / w;       // -1 .. 1 in the square of this character
		// a real word of that many characters, out of the last tile of g_detail (tools/signs.py)
		const int START[6] = int[](0, 12, 64, 106, 154, 174);
		const float COUNT[6] = float[](12.0, 26.0, 14.0, 12.0, 4.0, 3.0);
		int m = min(int(n), 6) - 1, no = (name_ < 0.0 ? START[m] + int(hash1(vec2(id, 3.7)) * COUNT[m]) * (m + 1) : 192 + int(name_)) + clamp(int(k), 0, m);
		float e = px / w, ink = 0.0;
		vec2 cell = vec2(u.x, -u.y) * 0.56 + 0.5;
		if (min(cell.x, cell.y) > 0.0 && max(cell.x, cell.y) < 1.0) {
			vec4 ch = textureLod(g_detail, vec3((vec2(float(no % 8), float(no % 64 / 8)) + clamp(cell, 0.03, 0.97)) / 8.0, 9.0), clamp(log2(e * 0.56 * 64.0) - 0.5, 0.0, 2.5));
			float edge = (no < 64 ? ch.r : no < 128 ? ch.g : no < 192 ? ch.b : (ch.a - 0.1) / 0.9) - 0.5;      // 0.5 = 9 texels
			ink = smoothstep(-1.0, 1.0, edge * 18.0 / 64.0 / 0.56 / max(e, 0.02));
		}
		float tube = max(rule(q.x - h.x + 0.07 * w + 0.02, 0.03 * w + 0.008, px), rule(q.y - h.y + 0.07 * w + 0.02, 0.03 * w + 0.008, px)), see = seen_by(w * 0.5, px);
		vec3 hot = mix(c, vec3(1.0), 0.45);
		vec3 day = mix(c * 0.55 + 0.02, mix(c, vec3(1.0), 0.75), max(ink, tube)), dark = mix(c * 0.12, hot, max(ink, tube * 0.9));
		dark += c * 0.25 * (1.0 - ink) * exp(-1.6 * abs(length(u) - 0.35));      // the air glows between the tubes
		return mix(mix(c * 0.75, mix(day, c * 0.5, 0.0), see), mix(c * 0.6, dark, see), g_night);
	}
	if (kind == 19) {       // a wall of light: large shapes that run into each other, in rows of lamps
		vec2 u = p / max(h.x, h.y);
		float a = sin(u.x * 3.1 + id) + sin(u.y * 2.7 - u.x * 1.9 + id * 1.3), b = smoothstep(-0.7, 0.8, sin(a * 2.2 + u.y * 2.0));
		vec3 other = mix(c.brg, vec3(0.1, 0.65, 1.0), 0.4), show = mix(c, other, b) * (0.75 + 0.35 * smoothstep(0.2, 0.9, sin(a * 5.0)));
		vec2 f = abs(fract(p / 0.16) - 0.5);
		show *= mix(1.0, 1.15 - 0.6 * smoothstep(0.25, 0.5, max(f.x, f.y)), seen_by(0.16, px));
		float rim_ = max(cover(q.x - h.x + 0.08, px), cover(q.y - h.y + 0.08, px));
		return mix(show * mix(0.62, 1.0, g_night), vec3(0.05, 0.055, 0.07) * mix(1.0, 0.3, g_night), rim_);
	}
	// ---- the ground (tools/town_ground.py): facets like those of the water, and what years of wheels, feet and rain have left on them ----
	if ((kind == 21 || kind == 22) && g_floor_box.z > 0.0) {
		vec2 worn = texture(g_floor, (at.xz - g_floor_box.xy) * g_floor_box.zw).rg;
		c = mix(c, vec3(0.13, 0.19, 0.055), 0.55 * worn.g) * worn.r * 1.25;
	}
	return c;
}
