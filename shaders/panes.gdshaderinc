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
	if (kind == 14) {       // beams in white plaster
		float n = max(1.0, floor(h.x * 2.0 / 0.9 + 0.5)), w = h.x * 2.0 / n, x = every(p.x + h.x, w), k = abs(fract((p.x + h.x) / w) - 0.5) * w * 2.0;
		return mix(vec3(0.82, 0.77, 0.66), c, max(max(rule(x, 0.055, px), rule(q.y - h.y + 0.05, 0.055, px)), rule((k / w - (p.y + h.y) / (2.0 * h.y)) * 0.6 * w, 0.04, px)));
	}
	// ---- the ground (tools/town_ground.py): small differences of shade, never lines, which look like shadows from far away ----
	if (kind == 15) {       // setts laid in fans
		vec2 g = at.xz, cell = vec2(1.3, 0.65);
		float row = floor(g.y / cell.y), r_ = 9.0, n = 0.0;
		vec2 q0 = vec2(every(g.x + 0.65 * mod(row, 2.0), cell.x), g.y - row * cell.y);
		// the fan this place belongs to: the one of its own row, or the one before, which reaches over it
		if (length(q0) > 0.65) { row += 1.0; q0 = vec2(every(g.x + 0.65 * mod(row, 2.0), cell.x), g.y - row * cell.y); }
		r_ = length(q0);
		float ring = floor(r_ / 0.13), turn = floor(atan(q0.x, abs(q0.y) + 0.001) * (ring + 0.5) + 0.5);
		n = hash1(vec2(ring * 7.0 + row, turn + floor(g.x / cell.x) * 3.0));
		float fine = seen_by(0.13, px), wide_ = seen_by(1.3, px);
		return c * (1.0 + (n - 0.5) * 0.17 * fine + (r_ / 0.65 - 0.5) * 0.07 * wide_ - 0.13 * fine * smoothstep(0.32, 0.5, abs(fract(r_ / 0.13) - 0.5)));
	}
	if (kind == 16) {       // slabs of the pavement, laid along the kerb
		float row = step(0.0, p.y), x = p.x / 0.6 + 0.5 * row, n = hash1(vec2(floor(x) + floor(at.x * 0.31) * 5.0, row + floor(at.z * 0.31))), see = seen_by(0.45, px);
		float joint = max(rule((fract(x + 0.5) - 0.5) * 0.6, 0.014, px), rule(p.y, 0.014, px));
		return c * (1.0 + (n - 0.5) * 0.17 * see + (hash1(floor(at.xz / 2.7)) - 0.5) * 0.05) * (1.0 - 0.17 * joint * see);
	}
	if (kind == 17) {       // large square slabs, light and dark by chance
		vec2 k = at.xz / 0.8, f = abs(fract(k) - 0.5);
		float n = hash1(floor(k)), see = seen_by(0.8, px);
		return c * (1.0 + (n - 0.5) * 0.17 * see + (hash1(floor(at.xz / 2.4)) - 0.5) * 0.06) * (1.0 - 0.13 * see * smoothstep(0.5 - 0.02 - px, 0.5, max(f.x, f.y)));
	}
	if (kind == 18) return c * (1.0 + (hash1(floor(at.xz / 0.09)) - 0.5) * 0.2 * seen_by(0.09, px) + 0.05 * sin(at.x * 0.7 + 1.7 * sin(at.z * 0.45)) * sin(at.z * 0.8 + 1.3 * sin(at.x * 0.5)));       // gravel
	if (kind == 19) {       // a lawn: mown in lanes, with tufts
		vec2 g = at.xz;
		float lane_ = smoothstep(-0.25, 0.25, sin((g.x + 0.35 * g.y) * 2.1)), n = hash1(floor(g / 0.16 + 0.5 * sin(g.yx * 3.0)));
		return c * (0.95 + 0.09 * lane_ + (n - 0.5) * 0.18 * seen_by(0.16, px));
	}
	if (kind == 20) return c * (1.0 + (hash1(floor(at.xz / 0.11)) - 0.5) * 0.09 * seen_by(0.11, px));        // asphalt
	return c;
}
