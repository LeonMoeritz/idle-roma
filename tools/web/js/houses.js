/* Houses, made to look rich and to cost little. Whatever is flat - windows with their frames, shutters and rooms, shop fronts,
   doors, railings, tiles, stonework - is one rectangle of two triangles (Kit.pane), and shaders/panes.gdshaderinc of the game draws it, set back
   into the wall. (This web version has no such shader and shows plain rectangles.) Triangles go only into what stands out against
   the sky or throws a shadow: ledges, balconies, dormers, chimneys, awnings, roofs.
   A house has a plan at(u, v): u runs along its front, v from the front (0) to the back (1). */
const PANE = { window: 1, shutters: 2, shop: 3, door: 4, rail: 5, stone: 6, tiles: 7, zinc: 8, paper: 9, lattice: 10, flowers: 11, boards: 12, awning: 13, beams: 14, plain: 15, tower: 16, flats: 17, sign: 18, screen: 19 };

/* One side of a house from a to b, seen from outside: t runs from its left end to the right, off = how far in front of the wall. */
function wallOf(k, a, b, c) {
  const dx = b[0] - a[0], dz = b[1] - a[1], len = Math.hypot(dx, dz) || 1e-3, out = -dz * ((a[0] + b[0]) / 2 - c[0]) + dx * ((a[1] + b[1]) / 2 - c[1]) >= 0, A = out ? a : b, B = out ? b : a, ux = (B[0] - A[0]) / len, uz = (B[1] - A[1]) / len, nx = -uz, nz = ux;
  const P = (t, y, off = 0) => [A[0] + ux * t + nx * off, y, A[1] + uz * t + nz * off];
  const W = {
    len, nx, nz, ry: Math.atan2(nx, nz), at: P,
    /* a plain piece of wall */
    wall(t, y0, y1, w, off, color) { k.raw([...P(t - w / 2, y0, off), ...P(t + w / 2, y0, off), ...P(t + w / 2, y1, off), ...P(t - w / 2, y0, off), ...P(t + w / 2, y1, off), ...P(t - w / 2, y1, off)], color); return W; },
    pane(kind, t, y0, y1, w, off, color) { k.pane(kind, P(t, (y0 + y1) / 2, off), [ux * w / 2, 0, uz * w / 2], [0, (y1 - y0) / 2, 0], color); return W; },
    /* one that leans: its lower edge at off0, its upper one at off1 */
    lean(kind, t, y0, y1, w, off0, off1, color) { k.pane(kind, P(t, (y0 + y1) / 2, (off0 + off1) / 2), [ux * w / 2, 0, uz * w / 2], [nx * (off1 - off0) / 2, (y1 - y0) / 2, nz * (off1 - off0) / 2], color); return W; },
    window(t, y0, y1, w, color, kind = PANE.window, off = 0.035) { k.lit(k.rand() < 0.14 ? -0.02 : dusk(), () => W.pane(kind, t, y0, y1, w, off, color)); return W; },
    /* a ledge: its front, its top and both ends; nobody ever sees it from below */
    ledge(t, y, w, out, h, color) {
      const L = t - w / 2, R = t + w / 2, q = (a, b, c, d) => [...a, ...b, ...c, ...a, ...c, ...d];
      k.raw([...q(P(L, y, out), P(R, y, out), P(R, y + h, out), P(L, y + h, out)), ...q(P(L, y + h, out), P(R, y + h, out), P(R, y + h, 0), P(L, y + h, 0)), ...q(P(L, y, 0), P(L, y, out), P(L, y + h, out), P(L, y + h, 0)), ...q(P(R, y, out), P(R, y, 0), P(R, y + h, 0), P(R, y + h, out))], color); return W;
    },
    /* a balcony with an iron railing */
    balcony(t, y, w, out, h, color, slab, kind = PANE.rail) {
      W.ledge(t, y - 0.12, w, out, 0.12, slab); W.pane(kind, t, y, y + h, w, out - 0.03, color);
      for (const e of [-1, 1]) k.pane(kind, P(t + e * (w / 2 - 0.03), y + h / 2, out / 2), [-e * nx * out / 2, 0, -e * nz * out / 2], [0, h / 2, 0], color); return W;
    },
    /* a flower box: earthenware in front, flowers spilling over it */
    flowers(t, y, w, off, color, box = C.terra) { W.ledgeAt(t, y - 0.1, w, off, 0.2, 0.13, box); W.lean(PANE.flowers, t, y - 0.02, y + 0.22, w + 0.04, off + 0.24, off + 0.04, color); return W; },
    ledgeAt(t, y, w, off, out, h, color) { const L = t - w / 2, R = t + w / 2, o = off + out; k.raw([...P(L, y, o), ...P(R, y, o), ...P(R, y + h, o), ...P(L, y, o), ...P(R, y + h, o), ...P(L, y + h, o)], color); return W; },
    /* a cloth over a shop, with a border hanging down in front */
    awning(t, y, w, out, color, drop = 0.42) { W.lean(PANE.awning, t, y - drop, y, w, out, 0.05, color); W.pane(PANE.awning, t, y - drop - 0.16, y - drop, w, out, color); return W; }
  };
  return W;
}
/* four sides of a plan with their names */
function sidesOf(k, at) { const c = at(0.5, 0.5), a = at(0, 0), b = at(1, 0), e = at(1, 1), f = at(0, 1); return { front: wallOf(k, a, b, c), back: wallOf(k, f, e, c), start: wallOf(k, a, f, c), end: wallOf(k, b, e, c) }; }
/* A piece of roof with three or four corners, the first two at the eaves. It looks up, whichever way round they are given. */
function roofOf(k, kind, pts, color) {
  const [a, b, c] = pts, up = (b[2] - a[2]) * (c[0] - a[0]) - (b[0] - a[0]) * (c[2] - a[2]) > 0; if (!up) pts = [pts[1], pts[0], ...pts.slice(2).reverse()];
  const p = pts[0], q = pts[1], l = Math.hypot(q[0] - p[0], q[1] - p[1], q[2] - p[2]) || 1, r = q.map((v, i) => (v - p[i]) / l), w = pts[2].map((v, i) => v - p[i]), t = w[0] * r[0] + w[1] * r[1] + w[2] * r[2], n = w.map((v, i) => v - t * r[i]), m = Math.hypot(...n) || 1;
  k.shape(kind, pts, p.map((v, i) => (v + q[i]) / 2), r, n.map((v) => v / m), color);
}
/* an open pot or pipe: only its sides */
const pipe = (k, x, y, z, r, h, color, n = 5) => k.cyl(x, y, z, r, r * 1.15, h, n, color, { open: true });
/* a house's own dice, thrown for its place: the plan of the city keeps its own */
const diceFor = (k, x, z) => { const e = k.m.elements, a = e[0] * x + e[8] * z + e[12], b = e[2] * x + e[10] * z + e[14]; return rng(Math.round(a * 977 + 500000) * 31 + Math.round(b * 971 + 500000)); };

/* A small prism: a gable roof over a dormer and the like. */
function gablet(k, W, t, y, w, h, off0, off1, color, front) { const P = W.at, A = P(t - w / 2, y, off0), B = P(t + w / 2, y, off0), T = P(t, y + h, off0), a = P(t - w / 2, y, off1), b = P(t + w / 2, y, off1), T2 = P(t, y + h, off1); k.raw([...A, ...B, ...T], front); k.raw([...B, ...b, ...T2, ...B, ...T2, ...T, ...a, ...A, ...T, ...a, ...T, ...T2], color); }
/* A window that stands out of a slanting roof: off0 = its front, off1 = where the roof swallows it. */
function dormer(k, W, t, y, w, h, off0, off1, o) {
  const P = W.at, L = t - w / 2, R = t + w / 2; k.raw([...P(L, y, off1), ...P(L, y, off0), ...P(L, y + h, off0), ...P(L, y, off1), ...P(L, y + h, off0), ...P(L, y + h, off1), ...P(R, y, off0), ...P(R, y, off1), ...P(R, y + h, off1), ...P(R, y, off0), ...P(R, y + h, off1), ...P(R, y + h, off0)], o.wall);
  W.window(t, y, y + h, w, o.wall, PANE.window, off0); gablet(k, W, t, y + h, w + 0.2, w * 0.42, off0 + 0.1, off1, o.roof, o.wall);
}
/* A chimney wall with a row of pots, along the line of the ridge's end. */
function stack(k, x, y, z, ry, len, h, color, cap, pots) {
  k.box(x, y, z, 0.42, h, len, color, { ry }); k.box(x, y + h, z, 0.54, 0.1, len + 0.12, cap, { ry }); const n = Math.max(1, Math.round(len / 0.36)); for (let i = 0; i < n; i++) { const t = ((i + 0.5) / n - 0.5) * len; pipe(k, x + Math.sin(ry) * t, y + h + 0.08, z + Math.cos(ry) * t, 0.075, 0.3 + 0.08 * ((i * 7) % 3), pots); }
}

/* ---- Paris: pale stone, one height, iron balconies, zinc roofs with dormers, shop fronts in deep colours ---- */
const PARIS_SHOPS = ['#1f4d3f', '#7a1f2b', '#1f3a68', '#3b2a4a', '#8a4a1e', '#20606a', '#c9a13a'], PARIS_FLOWERS = ['#e0344c', '#ff6fa3', '#c9405e', '#f08a3c'];
function parisHouse(k, at, w, d, h, s) {
  const [x0, z0] = at(0.5, 0.5), R = diceFor(k, x0, z0), F = sidesOf(k, at), wall = s.wall, trim = '#fdf6e4', FH = 1.55, floors = Math.max(1, Math.floor((h - 0.2) / FH)), pick = (a) => a[Math.floor(R() * a.length)], shop = pick(PARIS_SHOPS), cloth = pick([shop, shop, '#c62f3a', '#2c55b8']), zinc = s.roof[0], flower = pick(PARIS_FLOWERS);
  const P = (u, v, y) => { const [x, z] = at(u, v); return [x, y, z]; }, long = R() < 0.55 ? 1 : 0;
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front'; W.wall(len / 2, FH + 0.1, h, len, 0, wall); W.pane(PANE.stone, len / 2, 0.02, FH + 0.12, len, 0, shadeHex(wall, 0.93)); if (!s[n]) continue;
    /* ground floor */
    if (main && s.shop && len > 2.3) {
      const m = Math.max(1, Math.round((len - 1) / 2.1)), sw = (len - 1.02) / m, door = R() < 0.5 ? 0 : 1; W.window(door ? len - 0.55 : 0.55, 0.04, 1.42, 0.76, shop, PANE.door, 0.05);
      for (let i = 0; i < m; i++) { const t = (door ? 0.08 : 0.98) + (i + 0.5) * sw; k.lit(R() < 0.75 ? dusk(0.02, 0.4) : dusk(), () => W.pane(PANE.shop, t, 0.05, 1.68, sw - 0.12, 0.06, shop)); if (R() < 0.7) W.awning(t, 1.5, sw - 0.14, 0.78, cloth); }
    } else {
      const m = Math.max(1, Math.round(len / 1.3)), door = main ? Math.floor(m / 2) : -1;
      for (let i = 0; i < m; i++) { const t = (i + 0.5) / m * len; if (i === door) { W.window(t, 0.04, 1.5, 0.92, pick(['#2f5a6b', '#24493a', '#6a2f2a', '#4a3a2c']), PANE.door, 0.05); W.ledge(t, 1.52, 1.12, 0.22, 0.09, trim); } else if (!main && R() < 0.2) continue; else W.window(t, 0.5, 1.4, 0.62, trim); }
    }
    W.ledge(len / 2, FH + 0.1, len + 0.02, 0.13, 0.13, trim);
    /* the floors above: tall windows, a long balcony on the first or the last floor */
    const bays = Math.max(1, Math.round(len / (main ? 1.12 : 1.35))), grand = main && s.balcony && floors > 1 ? (floors > 2 && !long ? floors - 1 : 1) : -1;
    for (let l = 1; l < floors; l++) {
      const y = 0.32 + l * FH; if (l > 1 && l === floors - 1) W.ledge(len / 2, y - 0.16, len, 0.07, 0.08, trim);
      for (let i = 0; i < bays; i++) {
        const t = (i + 0.5) / bays * len; if (!main && R() < 0.16) continue; W.window(t, y, y + 1.06, 0.88, s.shutter, PANE.shutters); if (l === grand) continue;
        W.pane(PANE.rail, t, y, y + 0.36, 0.62, 0.12, wall); if (main && R() < 0.16) W.flowers(t, y + 0.1, 0.6, 0.12, flower, '#3f4252');
      }
      if (l === grand) { W.balcony(len / 2, y - 0.06, len - 0.1, 0.46, 0.44, wall, trim); for (let i = 0; i < bays; i++) if (R() < 0.45) W.flowers((i + 0.5) / bays * len + 0.3, y + 0.14, 0.5, 0.44, flower, '#3f4252'); }
    }
    if (!main && R() < 0.22 && len > 3) W.pane(PANE.flowers, len * (R() < 0.5 ? 0.18 : 0.82), 0.02, Math.min(h - 0.5, 2 + R() * 2.4), Math.min(1.4, len * 0.3), 0.05, '#5fa045');   // ivy
    W.ledge(len / 2, h - 0.16, len + 0.36, 0.2, 0.2, trim);
  }
  /* zinc: steep below, almost level on top; upright walls with chimneys towards the neighbours */
  const up = 1.3, i0 = 0.55 / d, o0 = 0.12 / d, g0 = s.start ? 0.55 / w : 0, g1 = s.end ? 1 - 0.55 / w : 1, e0 = s.start ? -0.12 / w : 0, e1 = s.end ? 1 + 0.12 / w : 1, r0 = s.start ? Math.min(0.45, 1.5 / w) : 0, r1 = s.end ? Math.max(0.55, 1 - 1.5 / w) : 1, y0 = h + 0.03, y1 = h + up, y2 = y1 + 0.36, Z = PANE.zinc, flat = shadeHex(zinc, 1.08);
  roofOf(k, Z, [P(e0, -o0, y0), P(e1, -o0, y0), P(g1, i0, y1), P(g0, i0, y1)], zinc); roofOf(k, Z, [P(e0, 1 + o0, y0), P(e1, 1 + o0, y0), P(g1, 1 - i0, y1), P(g0, 1 - i0, y1)], zinc);
  roofOf(k, Z, [P(g0, i0, y1), P(g1, i0, y1), P(r1, 0.5, y2), P(r0, 0.5, y2)], flat); roofOf(k, Z, [P(g0, 1 - i0, y1), P(g1, 1 - i0, y1), P(r1, 0.5, y2), P(r0, 0.5, y2)], flat);
  for (const [on, e, g, r] of [[s.start, e0, g0, r0], [s.end, e1, g1, r1]]) {
    if (on) { roofOf(k, Z, [P(e, -o0, y0), P(e, 1 + o0, y0), P(g, 1 - i0, y1), P(g, i0, y1)], zinc); roofOf(k, Z, [P(g, i0, y1), P(g, 1 - i0, y1), P(r, 0.5, y2)], flat); continue; }
    const u = e < 0.5 ? 0.012 : 0.988, A = [P(u, 0, h), P(u, 1, h), P(u, 1 - i0, y1 + 0.06), P(u, 0.5, y2 + 0.08), P(u, i0, y1 + 0.06)]; k.raw([1, 2, 3].flatMap((i) => [...A[0], ...A[i], ...A[i + 1]]), wall);
  }
  for (const n of ['front', 'back']) { if (!s[n]) continue; const W = F[n], m = Math.max(1, Math.round(W.len / 1.9)); for (let i = 0; i < m; i++) dormer(k, W, (i + 0.5) / m * W.len, h + 0.18, 0.62, 0.72, -0.08, -0.62, { wall: trim, roof: shadeHex(zinc, 0.86) }); }
  const ends = [s.end ? null : 0.985, s.start ? null : 0.015].filter((q) => q !== null), rows = ends.length ? ends : [R() < 0.5 ? r0 + 0.02 : r1 - 0.02];
  for (const u of rows) { if (R() < 0.25) continue; const [x, z] = at(u, R() < 0.5 ? 0.36 : 0.62); stack(k, x, y1 - 0.1, z, Math.atan2(F.front.nx, F.front.nz), Math.min(1.7, d * 0.36), 0.95, shadeHex(wall, 0.95), trim, C.terra); }
  /* what people put on their roofs: skylights, a little garden, an aerial */
  const T = (u, v) => P(u, v, y1 + 0.36 * (v < 0.5 ? (v - i0) / (0.5 - i0) : (1 - i0 - v) / (0.5 - i0)) + 0.03);
  if (R() < 0.55 && w > 2.6) for (const u of [0.38, 0.62]) { const a = 0.36 / w, b0 = 0.5 - 0.95 / d, b1 = 0.5 - 0.25 / d; if (b0 < i0) break; k.lit(dusk(), () => k.pane(PANE.window, T(u, (b0 + b1) / 2), half(T(u - a, b0), T(u + a, b0)), half(T(u, b0), T(u, b1)), '#fff')); }
  else if (R() < 0.35) { const [x, z] = at(0.5, 0.56); k.cyl(x, y2 - 0.1, z, 0.025, 0.03, 1.1, 4, C.iron); for (const [y, l] of [[0.95, 0.5], [0.75, 0.7]]) k.box(x, y2 + y - 0.1, z, l, 0.035, 0.035, C.iron, { ry: x0 }); }
}
const half = (a, b) => [0, 1, 2].map((i) => (b[i] - a[i]) / 2);
/* a colour made a little lighter or darker */
function shadeHex(c, f) { return '#' + [1, 3, 5].map((i) => Math.max(0, Math.min(255, Math.round(parseInt(c.slice(i, i + 2), 16) * f))).toString(16).padStart(2, '0')).join(''); }


const upright = (l) => (l[1][2] - l[0][2]) * (l[2][0] - l[0][0]) - (l[1][0] - l[0][0]) * (l[2][2] - l[0][2]) >= 0 ? l : l.slice().reverse();      // three corners so that they look up
/* a box of a house in the middle of its own coordinates, front to +z */
const boxPlan = (w, d) => (u, v) => [(u - 0.5) * w, d / 2 - v * d];
/* four corners seen from the side that is turned away from c */
function outward(k, pts, c, color) { const [a, b, e] = pts, nx = (b[1] - a[1]) * (e[2] - a[2]) - (b[2] - a[2]) * (e[1] - a[1]), nz = (b[0] - a[0]) * (e[1] - a[1]) - (b[1] - a[1]) * (e[0] - a[0]), p = nx * (a[0] + e[0] - 2 * c[0]) + nz * (a[2] + e[2] - 2 * c[1]) >= 0 ? pts : pts.slice().reverse(); for (let i = 1; i < p.length - 1; i++) k.raw([...p[0], ...p[i], ...p[i + 1]], color); }
/* A roof with its ridge along u. over = how far the eaves stand out, ends = how far it stands out at both ends (0 = a neighbour), hip = how much
   of the length slopes at the ends instead of ending in a gable, curve = sags a little like in Japan, wall = colour of the gables, gable = what is on them. */
function pitched(k, at, w, d, y, rh, o) {
  const P = (u, v, h) => { const [x, z] = at(u, v); return [x, h, z]; }, c = at(0.5, 0.5), ov = o.over / d, [e0, e1] = [-(o.ends[0] || 0.012) / w, 1 + (o.ends[1] || 0.012) / w], h0 = o.hip ? o.hip[0] : 0, h1 = o.hip ? 1 - o.hip[1] : 1, slope = rh / 0.5, yE = y - ov * slope * (o.curve ? 0.45 : 1), yR = y + rh, kind = o.kind || PANE.tiles, r0 = h0 || e0, r1 = h0 || h1 < 1 ? h1 < 1 ? h1 : e1 : e1, col = o.color, thick = o.thick || 0.15;
  const vm = 0.25 - ov * 0.4, ym = o.curve ? y + rh * 0.36 : 0;
  for (const s of [0, 1]) {
    const V = (v) => s ? 1 - v : v, tint = s ? shadeHex(col, 0.96) : col;
    if (o.curve) { const g0 = h0 ? e0 + (r0 - e0) * 0.5 : e0, g1 = h1 < 1 ? e1 + (r1 - e1) * 0.5 : e1; roofOf(k, kind, [P(e0, V(-ov), yE), P(e1, V(-ov), yE), P(g1, V(vm), ym), P(g0, V(vm), ym)], tint); roofOf(k, kind, [P(g0, V(vm), ym), P(g1, V(vm), ym), P(r1, V(0.5), yR), P(r0, V(0.5), yR)], tint); }
    else roofOf(k, kind, [P(e0, V(-ov), yE), P(e1, V(-ov), yE), P(r1, V(0.5), yR), P(r0, V(0.5), yR)], tint);
    outward(k, [P(e0, V(-ov), yE - thick), P(e1, V(-ov), yE - thick), P(e1, V(-ov), yE), P(e0, V(-ov), yE)], c, o.edge);
  }
  for (const [e, r, h, u] of [[e0, r0, h0, 0], [e1, r1, 1 - h1, 1]]) {
    if (h > 0) { if (o.curve) { const g = e + (r - e) * 0.5; roofOf(k, kind, [P(e, -ov, yE), P(e, 1 + ov, yE), P(g, 1 - vm, ym), P(g, vm, ym)], shadeHex(col, 0.93)); roofOf(k, kind, [P(g, vm, ym), P(g, 1 - vm, ym), P(r, 0.5, yR)], shadeHex(col, 0.93)); } else roofOf(k, kind, [P(e, -ov, yE), P(e, 1 + ov, yE), P(r, 0.5, yR)], shadeHex(col, 0.93)); outward(k, [P(e, -ov, yE - thick), P(e, 1 + ov, yE - thick), P(e, 1 + ov, yE), P(e, -ov, yE)], c, o.edge); continue; }
    if (o.gable && (u ? o.ends[1] : o.ends[0]) > 0) { const W = wallOf(k, at(u, 0), at(u, 1), c), a = W.at(0, y - 0.1), b = W.at(W.len, y - 0.1), t = W.at(W.len / 2, yR - 0.05), ux = [(b[0] - a[0]) / W.len, 0, (b[2] - a[2]) / W.len]; k.shape(o.gable, [a, b, t], [(a[0] + b[0]) / 2, y, (a[2] + b[2]) / 2], ux, [0, 1, 0], o.wall); } else outward(k, [P(u, 0, y - 0.1), P(u, 1, y - 0.1), P(u, 0.5, yR - 0.04)], c, o.wall);
    if ((u ? o.ends[1] : o.ends[0]) > 0) for (const s of [0, 1]) { const V = (v) => s ? 1 - v : v, pts = o.curve ? [[-ov, yE], [vm, ym], [0.5, yR]] : [[-ov, yE], [0.5, yR]]; for (let i = 0; i < pts.length - 1; i++) outward(k, [P(e, V(pts[i][0]), pts[i][1] - thick), P(e, V(pts[i + 1][0]), pts[i + 1][1] - thick), P(e, V(pts[i + 1][0]), pts[i + 1][1] + 0.03), P(e, V(pts[i][0]), pts[i][1] + 0.03)], c, o.edge); }
  }
  const a = P(r0, 0.5, yR + 0.02), b = P(r1, 0.5, yR + 0.02); k.beam(a, b, o.ridgeW || 0.2, o.ridge);
  return { yE, yR, top: (u, v) => y + rh * (1 - Math.abs(v - 0.5) * 2) };
}
const smoke = (k, x, y, z, s, h, color, cap, ry = 0) => { k.box(x, y, z, s, h, s, color, { ry }); k.box(x, y + h, z, s + 0.14, 0.1, s + 0.14, cap, { ry }); };
const potted = (k, x, y, z, s, leaf, pot = C.terra) => { k.cyl(x, y, z, 0.17 * s, 0.12 * s, 0.28 * s, 5, pot, { open: true }); k.ball(x, y + 0.42 * s, z, 0.26 * s, leaf, { detail: 0 }); };

/* ---- Rome: plaster in warm colours, green shutters, shops with awnings, low tiled roofs that stand out far, terraces with pergolas ---- */
const ROME_FLOWERS = ['#ff5f9a', '#e0344c', '#ffb03a', '#c94fa0'], ROME_DOORS = ['#5c3a26', '#2f5a48', '#6a2f24', '#3d4f62'];
function romeHouse(k, at, w, d, h, s) {
  const R = diceFor(k, ...at(0.5, 0.5)), F = sidesOf(k, at), wall = s.wall, trim = s.trim, FH = 1.55, floors = Math.max(1, Math.floor((h - 0.2) / FH)), pick = (a) => a[Math.floor(R() * a.length)], P = (u, v, y) => { const [x, z] = at(u, v); return [x, y, z]; }, flower = pick(ROME_FLOWERS), base = R() < 0.5 ? PANE.stone : 0, sill = R() < 0.5;
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front'; W.wall(len / 2, 0.02, h, len, 0, wall); if (!s[n]) continue;
    if (base) W.pane(base, len / 2, 0.02, 1.0, len + 0.03, 0.04, s.base); else W.wall(len / 2, 0.02, 0.8, len + 0.03, 0.04, s.base);
    const bays = Math.max(1, Math.round(len / (main ? 1.35 : 1.6))), door = main ? Math.floor(bays / 2) : -1, shops = main && s.shop && len > 2.3;
    if (shops) {
      const m = Math.max(1, Math.round((len - 1) / 1.9)), sw = (len - 1.02) / m, left = R() < 0.5, col = pick(['#7a3b22', '#2f5f4a', '#8a2f2a', '#34506a', '#a8742e']); W.window(left ? 0.55 : len - 0.55, 0.04, 1.42, 0.78, pick(ROME_DOORS), PANE.door, 0.07);
      for (let i = 0; i < m; i++) { const t = (left ? 0.98 : 0.08) + (i + 0.5) * sw; k.lit(R() < 0.75 ? dusk(0.02, 0.4) : dusk(), () => W.pane(PANE.shop, t, 0.05, 1.62, sw - 0.14, 0.07, col)); if (R() < 0.7) W.awning(t, 1.44, sw - 0.12, 0.72, s.cloth); }
    } else for (let i = 0; i < bays; i++) {
      const t = (i + 0.5) / bays * len; if (i === door) { W.window(t, 0.04, 1.44, 0.9, pick(ROME_DOORS), PANE.door, 0.07); W.ledge(t, 1.46, 1.08, 0.2, 0.09, trim); if (R() < 0.6) { const [x, , z] = W.at(t + 0.72, 0, 0.32); potted(k, x, 0.04, z, 1, C.leaf); } } else if (main || R() > 0.3) W.window(t, 0.55, 1.35, 0.86, s.shutter, PANE.shutters, 0.06);
    }
    if (floors > 1) W.ledge(len / 2, FH + 0.22, len + 0.02, 0.09, 0.1, trim);
    for (let l = 1; l < floors; l++) {
      const y = 0.52 + l * FH, big = l === 1 || floors < 3, wh = big ? 0.92 : 0.7, balcony = main && s.balcony && l === (floors > 2 ? 1 + (R() < 0.4 ? 1 : 0) : 1), bt = balcony ? Math.floor(R() * bays) : -1;
      for (let i = 0; i < bays; i++) {
        const t = (i + 0.5) / bays * len; if (!main && R() < 0.2) continue;
        if (i === bt) { W.window(t, y - 0.22, y + wh, 1.02, s.shutter, PANE.shutters, 0.05); W.balcony(t, y - 0.2, Math.min(1.5, len / bays + 0.2), 0.5, 0.46, wall, trim); if (R() < 0.8) W.flowers(t, y - 0.02, 1.0, 0.48, flower); continue; }
        W.window(t, y, y + wh, 1.02, s.shutter, PANE.shutters, 0.05); if (main && big && sill) W.ledge(t, y + wh + 0.05, 0.86, 0.13, 0.07, trim); if (main && R() < 0.26) W.flowers(t, y - 0.06, 0.66, 0.05, flower);
      }
    }
    if (R() < (main ? 0.12 : 0.3) && len > 2.6) W.pane(PANE.flowers, len * (R() < 0.5 ? 0.14 : 0.86), 0.02, Math.min(h - 0.4, 1.8 + R() * 2.6), Math.min(1.1, len * 0.24), 0.08, R() < 0.5 ? '#c2478f' : '#6aa542');      // bougainvillea or ivy
  }
  const terrace = s.flat || floors > 1 && w > 3.2 && d > 3.2 && R() < 0.13;
  if (terrace) {
    k.raw(upright([P(0, 0, h), P(1, 0, h), P(1, 1, h)]).flat().concat(upright([P(0, 0, h), P(1, 1, h), P(0, 1, h)]).flat()), '#d9a878'); const S = Math.atan2(F.front.nx, F.front.nz);
    for (const n in F) { const W = F[n], [x, , z] = W.at(W.len / 2, 0, -0.09); k.box(x, h - 0.05, z, W.len, 0.5, 0.18, wall, { ry: W.ry }); k.box(x, h + 0.45, z, W.len + 0.06, 0.07, 0.28, trim, { ry: W.ry }); }
    const g = [[0.16, 0.2], [0.62, 0.2], [0.62, 0.8], [0.16, 0.8]].map(([u, v]) => at(u, v)); for (const [x, z] of g) k.box(x, h, z, 0.1, 1.45, 0.1, C.wood, { ry: S }); for (const [i, j] of [[0, 1], [3, 2], [0, 3], [1, 2]]) k.beam([g[i][0], h + 1.45, g[i][1]], [g[j][0], h + 1.45, g[j][1]], 0.1, C.wood);
    /* over it battens, and on them a vine with a few blossoms, a sail of cloth in the colours of the city, or mats of reed. Never a plain bright plate */
    const over = R(), Y = h + 1.52, bat = (u) => { const a = at(u, 0.14), b = at(u, 0.86); k.beam([a[0], Y, a[1]], [b[0], Y, b[1]], 0.07, C.wood); };
    for (let i = 0; i < 5; i++) bat(0.16 + i * 0.115);
    const strip = (u0, u1, v0, v1, y0, y1, col) => k.raw(upright([P(u0, v0, y0), P(u1, v0, y0), P(u1, v1, y1)]).flat().concat(upright([P(u0, v0, y0), P(u1, v1, y1), P(u0, v1, y1)]).flat()), col);
    if (over < 0.5) k.wave(0.012, () => { for (let i = 0; i < 3; i++) for (let j = 0; j < 5; j++) { const t = Math.sin(i * 12.9 + j * 78.2 + w * 3) * 0.5 + 0.5, [x, z] = at(0.2 + i * 0.185, 0.17 + j * 0.165); if (t < 0.12) continue; const s_ = Math.min(w * 0.13, d * 0.12) * (0.85 + t * 0.45);
      k.ball(x, Y + 0.08 + t * 0.07, z, s_, [C.leaf, C.grassDark, '#7dae45'][(i + 2 * j) % 3], { detail: 0, sy: 0.42, ry: t * 6 }); if (t > 0.55) k.ball(x + s_ * 0.3, Y + 0.2 + t * 0.07, z - s_ * 0.2, s_ * 0.42, over < 0.3 ? '#c9628f' : '#f0e3ea', { detail: 0, sy: 0.6, ry: t * 9 }); } });
    else if (over < 0.8) { const [c1, c2] = over < 0.62 ? ['#f3e6cc', '#d08a5c'] : over < 0.72 ? ['#f3e6cc', '#c9a25a'] : ['#efe2c6', '#8fa06a'], ys = [0.1, 0.0, 0.0, 0.1]; k.wave(0.006, () => { for (let i = 0; i < 6; i++) for (let j = 0; j < 3; j++) strip(0.13 + i * 0.0867, 0.13 + (i + 1) * 0.0867, 0.13 + j * 0.247, 0.13 + (j + 1) * 0.247, Y + 0.05 + ys[j], Y + 0.05 + ys[j + 1], i % 2 ? c2 : c1); }); }
    else for (let j = 0; j < 4; j++) strip(0.14, 0.64, 0.15 + j * 0.18, 0.31 + j * 0.18, Y + 0.05, Y + 0.06, ['#cfae72', '#c4a068', '#d6b87e', '#c9a86c'][j]);
    const [tx, tz] = at(0.38, 0.5); k.cyl(tx, h, tz, 0.4, 0.1, 0.5, 7, C.travLight); for (const a of [-1, 1]) { const [x, z] = at(0.38 + a * 0.6 / w, 0.5); k.box(x, h, z, 0.3, 0.3, 0.3, C.wood, { ry: S }); }
    for (const [u, v] of [[0.88, 0.16], [0.9, 0.5], [0.86, 0.84]]) { const [x, z] = at(u, v); potted(k, x, h, z, 1.3, R() < 0.3 ? C.gold : R() < 0.5 ? C.grassDark : C.leaf); } return;
  }
  const rh = Math.min(1.5, d * 0.23), hip = Math.min(0.42, rh * 1.25 / w), roof = pitched(k, at, w, d, h + 0.02, rh, { color: s.roof[0], edge: '#a2583c', ridge: '#b9633f', over: 0.4, ends: [s.start ? 0.36 : 0, s.end ? 0.36 : 0], hip: [s.start ? hip : 0, s.end ? hip : 0], wall });
  if (R() < 0.55) { const v = R() < 0.5 ? 0.3 : 0.7, u = 0.3 + R() * 0.4, [x, z] = at(u, v), y = roof.top(u, v); smoke(k, x, y - 0.25, z, 0.36, 0.95, wall, '#a2583c', F.front.ry); }
  if (floors > 1 && w > 3.6 && R() < 0.22) {      // a little room on the roof
    const u = 0.35 + R() * 0.3, [x, z] = at(u, 0.5), y = h + rh - 0.35, bw = 1.5; k.at(x, y, z, F.front.ry, () => { const B = boxPlan(bw, 1.3), Q = sidesOf(k, B); for (const n in Q) { Q[n].wall(Q[n].len / 2, 0, 1.15, Q[n].len, 0, shadeHex(wall, 1.03)); if (n !== 'back') Q[n].window(Q[n].len / 2, 0.3, 0.95, 0.72, s.shutter, PANE.shutters); } pitched(k, B, bw, 1.3, 1.15, 0.34, { color: s.roof[1], edge: '#a2583c', ridge: '#b9633f', over: 0.2, ends: [0.2, 0.2], wall }); });
  }
}

/* A house with a plan of its own as part of a row (blocks.js): as wide as its lot allows on both sides of a bend, a small step back from the
   pavement. row = which of its two ends can be seen; nothing sticks out of the others. */
const inRow = (house) => (k, at, w, d, h, s) => {
  const mid = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], far = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1]), A = at(0, 0), B = at(1, 0), D = at(0, 1), E = at(1, 1), f = mid(A, B), b = mid(D, E), deep = far(f, b), ox = (f[0] - b[0]) / deep, oz = (f[1] - b[1]) / deep;
  const ry = Math.atan2(ox, oz), swap = (B[0] - A[0]) * Math.cos(ry) - (B[1] - A[1]) * Math.sin(ry) < 0, D1 = deep - 0.5, q = 0.1 + D1 / 2;
  k.at(b[0] + ox * q, 0, b[1] + oz * q, ry, () => house(k, null, Math.min(far(A, B), far(D, E)) - 0.05, D1, s.fl, { start: swap ? s.end : s.start, end: swap ? s.start : s.end }));
};

/* ---- Cairo: sand-coloured cubes in steps, carved wooden bays, arched windows, domes, life on the roofs ---- */
const CAIRO_WOODS = ['#8a5230', '#7a4526', '#9c6238'], CAIRO_DOORS = ['#2f8f9e', '#2f6f8a', '#7a4526', '#3f8a5c'];
function cairoHouse(k, R0, w, d, fl, row) {
  const at = boxPlan(w, d), R = diceFor(k, 0, 0), pick = (a) => a[Math.floor(R() * a.length)], F = sidesOf(k, at), wall = pick(CAIRO_WALLS), FH = 1.6, h = fl * FH + 0.3, wood = pick(CAIRO_WOODS), cloth = pick(CLOTH), pale = '#fbeccb', trim = shadeHex(wall, 1.1), bayAt = fl > 1 ? (R() < 0.5 ? -1 : 1) : 0;
  k.box(0, 0.02, 0, w + (row ? 0 : 0.9), 0.14, d + (row ? 0.3 : 0.9), '#e0bd84');
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front', bays = Math.max(1, Math.round(len / 1.45)); W.wall(len / 2, 0.1, h + 0.42, len, 0, wall); if (row && row[n] === false) continue; W.pane(PANE.stone, len / 2, 0.1, 1.0, len, 0.03, shadeHex(wall, 0.84));
    if (n === 'back') { for (let l = 0; l < fl; l++) W.window(len * (0.3 + 0.4 * R()), 0.62 + l * FH, 1.4 + l * FH, 0.62, trim, PANE.lattice); }
    else {
      const door = main ? Math.floor(bays / 2) : -1, bay = main && bayAt ? len / 2 + bayAt * len * 0.24 : -9;
      for (let l = 0; l < fl; l++) for (let i = 0; i < bays; i++) {
        const t = (i + 0.5) / bays * len, y = 0.55 + l * FH;
        if (!l && i === door) { W.window(t, 0.12, 1.56, 1.02, trim, PANE.lattice, 0.05); W.window(t, 0.12, 1.22, 0.7, pick(CAIRO_DOORS), PANE.door, 0.07); continue; }
        if (!l && main && R() < 0.6) { k.lit(dusk(0.02, 0.5), () => W.pane(PANE.shop, t, 0.12, 1.5, Math.min(1.3, len / bays - 0.12), 0.05, wood)); W.awning(t, 1.5, Math.min(1.5, len / bays), 0.7, cloth); continue; }
        if (l && Math.abs(t - bay) < 1) continue; if (!main && R() < 0.25) continue; W.window(t, y, y + 1.0, 0.74, trim, PANE.lattice, 0.05);
      }
      if (bay > 0) for (let l = 1; l < fl; l++) {      // a bay of carved wood where one sees and is not seen
        const y = l * FH + 0.12, [x, , z] = W.at(bay, 0, 0.3); k.at(x, 0, z, W.ry, () => { const B = boxPlan(1.36, 0.6), Q = sidesOf(k, B); for (const m of ['front', 'start', 'end']) { const q = Q[m]; q.wall(q.len / 2, y, y + 1.36, q.len, 0, wood); k.lit(dusk(0.05, 0.6), () => { if (m === 'front') for (const e of [-0.32, 0.32]) q.pane(PANE.lattice, q.len / 2 + e, y + 0.22, y + 1.26, 0.6, 0.02, wood); else q.pane(PANE.lattice, q.len / 2, y + 0.22, y + 1.26, q.len - 0.08, 0.02, wood); }); } k.raw(upright([[-0.74, y + 1.36, 0.4], [0.74, y + 1.36, 0.4], [0.74, y + 1.52, -0.3]]).flat().concat(upright([[-0.74, y + 1.36, 0.4], [0.74, y + 1.52, -0.3], [-0.74, y + 1.52, -0.3]]).flat()), shadeHex(wood, 0.8)); outward(k, [[-0.74, y + 1.26, 0.4], [0.74, y + 1.26, 0.4], [0.74, y + 1.36, 0.4], [-0.74, y + 1.36, 0.4]], [0, -1], shadeHex(wood, 1.2)); outward(k, [[-0.6, y - 0.2, 0.05], [0.6, y - 0.2, 0.05], [0.68, y, 0.3], [-0.68, y, 0.3]], [0, -1], shadeHex(wood, 0.7)); });
      }
      if (R() < 0.3 && fl > 1) { const t = len * (0.2 + 0.6 * R()); W.pane(PANE.awning, t, h - 0.62, h + 0.44, 0.7, 0.05, pick(CLOTH)); }      // a rug over the parapet
    }
    if (fl > 1) W.ledge(len / 2, FH + 0.24, len + 0.02, 0.07, 0.1, pale); W.ledge(len / 2, h + 0.36, len + 0.1, 0.06, 0.1, pale);
  }
  k.raw(upright([[-w / 2, h, d / 2], [w / 2, h, d / 2], [w / 2, h, -d / 2]]).flat().concat(upright([[-w / 2, h, d / 2], [w / 2, h, -d / 2], [-w / 2, h, -d / 2]]).flat()), pick(CAIRO_ROOFS));
  const c = [0, 0]; for (const n in F) { const W = F[n]; const a = W.at(0, 0, -0.16), b = W.at(W.len, 0, -0.16); k.raw([...[b[0], h, b[2]], ...[a[0], h, a[2]], ...[a[0], h + 0.42, a[2]], ...[b[0], h, b[2]], ...[a[0], h + 0.42, a[2]], ...[b[0], h + 0.42, b[2]]], shadeHex(wall, 0.92)); const p = W.at(0, h + 0.46, 0.02), q = W.at(W.len, h + 0.46, 0.02), p1 = W.at(0, h + 0.46, -0.16), q1 = W.at(W.len, h + 0.46, -0.16); k.raw([...p, ...q, ...q1, ...p, ...q1, ...p1], pale); }
  /* a second, smaller storey, a dome, or just a roof where people live */
  const q = R(), e = R() < 0.5 ? -1 : 1, y = h;
  const shade = (x, z, sw, sd) => { for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(x + a * (sw / 2 - 0.05), y, z + b * (sd / 2 - 0.05), 0.07, b > 0 ? 1.35 : 1.55, 0.07, EG.wood); roofOf(k, PANE.awning, [[x - sw / 2 - 0.1, y + 1.33, z + sd / 2 + 0.1], [x + sw / 2 + 0.1, y + 1.33, z + sd / 2 + 0.1], [x + sw / 2 + 0.1, y + 1.57, z - sd / 2 - 0.1], [x - sw / 2 - 0.1, y + 1.57, z - sd / 2 - 0.1]], cloth); k.box(x, y, z, sw * 0.6, 0.16, sd * 0.55, pick(CLOTH)); for (const a of [-1, 1]) k.box(x + a * sw * 0.2, y + 0.16, z - sd * 0.16, 0.32, 0.12, 0.28, pick(CLOTH)); };
  if (q < 0.2) { const r = Math.min(w, d) * 0.33; k.cyl(0, y, 0, r, r * 1.02, 0.6, 10, wall, { open: true }); k.dome(0, y + 0.6, 0, r * 1.04, r * 1.1, 10, R() < 0.5 ? EG.turq : pale); k.ball(0, y + 0.68 + r * 1.1, 0, 0.1, C.gold, { detail: 0 }); k.cyl(0, y + 0.7 + r * 1.1, 0, 0.02, 0.03, 0.5, 4, C.gold); }
  else if (q < 0.62) {
    const uw = w * 0.52, ud = d * 0.6, ux = e * (w - uw) / 2 * 0.94, uz = -(d - ud) / 2 * 0.94, uh = 1.45; k.at(ux, y, uz, 0, () => { const B = boxPlan(uw, ud), Q = sidesOf(k, B); for (const n in Q) { const W = Q[n]; W.wall(W.len / 2, 0, uh, W.len, 0, shadeHex(wall, 1.04)); W.ledge(W.len / 2, uh - 0.02, W.len + 0.14, 0.07, 0.1, pale); if (n === 'front') { W.window(W.len * 0.3, 0.02, 1.1, 0.66, pick(CAIRO_DOORS), PANE.door); W.window(W.len * 0.72, 0.35, 1.15, 0.6, trim, PANE.lattice); } else if (n !== 'back') W.window(W.len / 2, 0.35, 1.15, 0.6, trim, PANE.lattice); } k.raw([[-uw / 2, uh, ud / 2], [uw / 2, uh, ud / 2], [uw / 2, uh, -ud / 2], [-uw / 2, uh, ud / 2], [uw / 2, uh, -ud / 2], [-uw / 2, uh, -ud / 2]].flat(), pick(CAIRO_ROOFS)); if (R() < 0.35) k.dome(0, uh, 0, Math.min(uw, ud) * 0.36, Math.min(uw, ud) * 0.36, 8, R() < 0.5 ? EG.turq : pale); else if (R() < 0.5) { k.cyl(0.2, uh, -0.1, 0.05, 0.05, 0.4, 4, C.dark); k.cyl(0.2, uh + 0.35, -0.05, 0.36, 0.08, 0.14, 8, '#e6e2d6', { rx: 0.9 }); } });
    if (R() < 0.6) shade(-e * w * 0.24, d * 0.12, w * 0.4, d * 0.5); else for (const a of [0.1, 0.32]) potted(k, -e * w * 0.32, y, d * a, 1.2, R() < 0.5 ? '#8fae4a' : '#e87f9c', '#b8623c');
  } else if (q < 0.85) { shade(e * w * 0.1, 0, w * 0.62, d * 0.62); potted(k, -e * w * 0.38, y, d * 0.3, 1.3, '#8fae4a', '#b8623c'); potted(k, -e * w * 0.38, y, -d * 0.3, 1.1, '#e87f9c', '#b8623c'); }
  else { /* washing, a tank and a loft for pigeons */ k.beam([-w * 0.36, y + 1.3, d * 0.16], [w * 0.36, y + 1.3, d * 0.16], 0.035, C.dark); for (const a of [-1, 1]) k.box(a * w * 0.36, y, d * 0.16, 0.06, 1.32, 0.06, EG.wood); k.wave(0.02, () => { for (let j = 0; j < 4; j++) { const x = -w * 0.26 + j * w * 0.17, q2 = [[x - 0.2, y + 0.7, d * 0.16], [x + 0.2, y + 0.7, d * 0.16], [x + 0.2, y + 1.28, d * 0.16], [x - 0.2, y + 1.28, d * 0.16]]; outward(k, q2, [0, -9], CLOTH[j]); outward(k, q2, [0, 9], CLOTH[j]); } }); k.cyl(e * w * 0.28, y, -d * 0.24, 0.42, 0.5, 1.7, 7, '#f2dcb0'); k.dome(e * w * 0.28, y + 1.7, -d * 0.24, 0.44, 0.5, 7, pale); }
  /* satellite dishes, all of them look the same way */
  if (q >= 0.2) for (let i = 0; i < 2; i++) if (R() < 0.45) { const x = -e * w * (0.4 - i * 0.16), z = -d * 0.38; k.box(x, y, z, 0.05, 0.42, 0.05, '#8a857c'); const n = [-0.5, 0.6, 0.62], u = [0.78, 0, 0.62], v = [0.37, 0.8, -0.48], P = Array.from({ length: 8 }, (_, j) => { const a = j * Math.PI / 4; return [0, 1, 2].map((m) => [x, y + 0.55, z][m] + (u[m] * Math.cos(a) + v[m] * Math.sin(a)) * 0.34); }); for (let j = 1; j < 7; j++) { k.raw([...P[0], ...P[j], ...P[j + 1]], '#f1eee6'); k.raw([...P[0], ...P[j + 1], ...P[j]], '#b5b0a5'); } }
}

/* ---- Kyoto: dark timber and white plaster, paper windows, two rows of eaves, curtains over the doors ---- */
const KYOTO_NOREN = ['#2f4f8a', '#b8372c', '#5a3d7a', '#2f6f5b', '#c98a2e'];
function kyotoHouse(k, R0, w, d, fl, row) {
  const at = boxPlan(w, d), R = diceFor(k, 0, 0), pick = (a) => a[Math.floor(R() * a.length)], F = sidesOf(k, at), wood = pick(KYOTO_WOOD), FH = 1.55, h = 0.15 + fl * FH, tile = pick(KYOTO_ROOFS), noren = pick(KYOTO_NOREN), white = '#f3ecdc', dark = shadeHex(wood, 0.72), edge = '#4a5163';
  k.box(0, 0.02, 0, w + (row ? 0 : 0.8), 0.14, d + (row ? 0.3 : 0.8), '#bfbbac');
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front', bays = Math.max(2, Math.round(len / 1.15)); W.wall(len / 2, 0.12, h, len, 0, white); if (row && row[n] === false) continue; W.pane(PANE.boards, len / 2, 0.12, main ? FH + 0.1 : 0.95, len, 0.02, wood);
    const door = main ? (R() < 0.5 ? 0 : bays - 1) : -1, bw = len / bays;
    for (let i = 0; i < bays; i++) {
      const t = (i + 0.5) * bw; if (main) {
        if (i === door) { k.lit(dusk(0.02, 0.4), () => W.pane(PANE.paper, t, 0.14, 1.4, bw - 0.1, 0.05, dark)); const q = bw - 0.16; for (const e of [-1, 1]) W.wall(t + e * q / 4, 0.86, 1.4, q / 2 - 0.03, 0.14, noren); W.wall(t, 1.02, 1.22, 0.2, 0.15, '#fbf6ea'); continue; }
        if (R() < 0.82) k.lit(dusk(0.02, 0.6), () => W.pane(PANE.paper, t, 0.42, 1.36, bw - 0.1, 0.05, dark));
      } else if (n !== 'back' ? R() < 0.62 : R() < 0.4) W.window(t, 0.98, 1.5, bw * 0.66, dark, PANE.paper);
    }
    if (fl > 1) { W.pane(PANE.beams, len / 2, FH + 0.12, h, len, 0.03, wood); const m = Math.max(1, Math.round(len / 1.8)); for (let i = 0; i < m; i++) if (main || R() < 0.7) k.lit(dusk(), () => W.pane(PANE.paper, (i + 0.5) / m * len, FH + 0.66, FH + 1.36, Math.min(1.25, len / m - 0.3), 0.07, dark)); }
    if (main && fl > 1) { /* the lower eaves */ const y = FH + 0.18, o = row ? 0 : 0.15, a = W.at(-o, y - 0.3, 0.85), b = W.at(len + o, y - 0.3, 0.85), c = W.at(len + o, y + 0.12, 0), e = W.at(-o, y + 0.12, 0); roofOf(k, PANE.tiles, [a, b, c, e], tile); W.wall(len / 2, y - 0.42, y - 0.3, len + 2 * o, 0.85, edge); }
    if (main) { const y = 1.2, out = fl > 1 ? 0.72 : 0.4; if (R() < 0.75) { const m = 1 + Math.floor(R() * 3), e = door ? -1 : 1; for (let i = 0; i < m; i++) { const [x, , z] = W.at(len / 2 + e * (len / 2 - 0.3 - i * 0.55), 0, out); k.lit(0.6, () => k.cyl(x, y - 0.16, z, 0.13, 0.13, 0.3, 6, R() < 0.6 ? '#ff7a4a' : '#ffe9b8')); } } if (R() < 0.5) { const [x, , z] = W.at(door ? 0.35 : len - 0.35, 0, 0.34); potted(k, x, 0.12, z, 1.1, '#5f9f4c', '#4f6f8f'); } }
  }
  const along = R() < 0.72 || !!row, B = along ? at : (u, v) => at(v, 1 - u), [L, D] = along ? [w, d] : [d, w], rh = Math.min(1.6, D * 0.3), hip = R() < 0.4 && !row ? Math.min(0.3, 1.1 / L) : 0, ends = row ? [row.start ? 0.4 : 0, row.end ? 0.4 : 0] : [0.5, 0.5];
  const roof = pitched(k, B, L, D, h, rh, { color: tile, edge, ridge: shadeHex(tile, 0.8), ridgeW: 0.26, over: 0.62, ends, hip: [hip, hip], curve: true, wall: hip ? white : wood, gable: PANE.beams, thick: 0.12 });
  for (const u of hip ? [hip, 1 - hip] : [-ends[0] / L, 1 + ends[1] / L]) { if (row && u >= 0 && u <= 1) continue; const [x, z] = B(u, 0.5); k.box(x, h + rh - 0.08, z, 0.3, 0.42, 0.3, shadeHex(tile, 0.74), { ry: along ? 0 : Math.PI / 2 }); }
}

/* ---- Bad Gastein: chalets with balconies full of geraniums, plastered houses, and the tall hotels of the belle epoque ---- */
const ALPS_FLOWERS = ['#e0344c', '#f0567a', '#e0344c', '#ff8f3a'], HOTEL_WALLS = ['#f3dfae', '#f5e9cf', '#e9c9a0', '#dfe4d2', '#f0cfb4', '#f7e3a4'], ALPS_WHITE = ['#fdf8ee', '#f6ecd6', '#fbf1dc', '#efe6d8'];
/* What the houses of a street look like in the little towns of the Alps (Kitzbuehel, Rattenberg): wall to wall, each with its own colour and height, the gable to the street */
const VILLAGE_WALLS = ['#fbf4e4', '#f4d99c', '#efc3a0', '#dbe6cf', '#f7e8c6', '#e6b096', '#cbdbe4', '#f8dfa6', '#fbf4e4', '#ecd0c4'];
/* o = in a row: start, end = a neighbour stands there, shop = colour of the awning of its shop, wall = its colour */
function alpineHouse(k, R0, w, d, fl, o = null) {
  const R = diceFor(k, 0, 0), pick = (a) => a[Math.floor(R() * a.length)], roof = pick(GASTEIN_ROOFS), shutter = pick(['#3f7d5c', '#a8433a', '#5f7f9a', '#6d8f74']), white = o ? o.wall : pick(ALPS_WHITE);
  if (!o && fl >= 3 && R() < 0.62) return hotelHouse(k, R, w, d, fl + (R() < 0.45 ? 1 : 0) + (R() < 0.25 ? 1 : 0), pick(HOTEL_WALLS), R() < 0.6 ? '#66748c' : '#7a5548', pick(['#b8433a', '#3f7d5c', '#d9a441']));
  const at = boxPlan(w, d), F = sidesOf(k, at), FH = 1.62, y0 = 0.4, h = y0 + fl * FH, wood = pick([GA.wood, '#a8754a', '#8a5a38']), kind = R(), boardsFrom = o ? kind < 0.72 ? fl : Math.max(1, fl - 1) : kind < 0.35 ? fl : kind < 0.8 ? 1 : 0, flower = pick(ALPS_FLOWERS), out = o ? 0.5 : 0.8, porch = (l) => l > 0 && (!o || (l === fl - 1 ? kind > 0.3 : kind > 0.8));
  for (const n in F) {
    if (o && o[n]) { F[n].wall(F[n].len / 2, 0, h, F[n].len, 0, shadeHex(white, 0.95)); continue; }      // only what stands out above a lower neighbour is ever seen
    const W = F[n], len = W.len, main = n === 'front', bays = Math.max(1, Math.round(len / 1.4)), door = main ? Math.floor(bays / 2) : -1; W.wall(len / 2, y0, h, len, 0, white); W.pane(PANE.stone, len / 2, 0, y0 + 0.1, len + 0.06, 0.05, '#b7b2a6'); if (boardsFrom < fl) W.pane(PANE.boards, len / 2, y0 + boardsFrom * FH, h, len, 0.03, wood);
    for (let l = 0; l < fl; l++) for (let i = 0; i < bays; i++) {
      const t = (i + 0.5) / bays * len, y = y0 + l * FH + 0.42, bal = main && porch(l); if (o && o.shop && main && !l && i !== door) { k.lit(dusk(0.02, 0.5), () => W.pane(PANE.window, t, 0.42, 1.62, 1.06, 0.05, white)); W.awning(t, 1.86, 1.24, 0.62, o.shop, 0.3); if (!i) { const [x, , z] = W.at(t - 0.62, 0, 0.36); k.box(x, 2.12, z, 0.05, 0.05, 0.62, GA.woodD, { ry: W.ry }); k.ball(W.at(t - 0.62, 0, 0.6)[0], 1.9, W.at(t - 0.62, 0, 0.6)[2], 0.17, C.gold, { detail: 0 }); } continue; } if (!l && i === door) { W.window(t, 0.12, 1.75, 0.94, R() < 0.5 ? shutter : '#6b4a30', PANE.door, 0.08); W.ledge(t, 0.02, 1.3, 0.5, 0.12, '#cfcabd'); W.ledge(t, 1.8, 1.3, 0.42, 0.08, wood); continue; }
      if (!main && R() < 0.15) continue; W.window(t, bal ? y - 0.3 : y, y + 0.86, 1.04, shutter, PANE.shutters, 0.06); if (!bal && R() < 0.5) W.flowers(t, y - 0.04, 0.66, 0.06, flower, wood);
    }
    if (main) for (let l = 1; l < fl; l++) { if (!porch(l)) continue; const y = y0 + l * FH, c = shadeHex(wood, 0.86), len_ = o ? len - 0.16 : len; W.balcony(len / 2, y + 0.04, len_ + 0.2, out, 0.5, c, shadeHex(wood, 0.72), PANE.boards); W.ledgeAt(len / 2, y + 0.52, len_ + 0.24, out - 0.06, 0.1, 0.08, shadeHex(wood, 0.72)); W.lean(PANE.flowers, len / 2, y + 0.36, y + 0.78, len_ + 0.1, out + 0.16, out - 0.04, flower); for (const e of [0.06, len - 0.06]) { const [x, , z] = W.at(e, 0, out - 0.02); k.box(x, y, z, 0.1, FH, 0.1, shadeHex(wood, 0.72), { ry: W.ry }); } }
  }
  const B = (u, v) => at(v, u), rh = w * (o ? 0.4 : 0.3 + R() * 0.05), top = pitched(k, B, d, w, h + 0.03, rh, { kind: PANE.tiles, color: roof, edge: shadeHex(wood, 0.8), ridge: shadeHex(roof, 0.84), over: o ? 0.04 : 0.78, ends: o ? [0.55, 0.35] : [1.0, 0.55], hip: kind > 0.92 ? [0.14, 0.14] : null, wall: boardsFrom < fl || R() < (o ? 0.25 : 0.5) ? wood : white, gable: o && boardsFrom === fl ? PANE.plain : PANE.boards, thick: 0.18 });
  const [gx, gz] = [0, d / 2], W = F.front; if (rh > 1 && kind <= 0.92) k.lit(dusk(), () => W.pane(PANE.window, W.len / 2, h + 0.18, h + 0.86, 0.6, 0.06, white));
  const s = R() < 0.5 ? -1 : 1; smoke(k, s * w * 0.22, h + rh * 0.4, -d * 0.18, 0.46, rh * 0.5 + 0.75, white, '#8d8a82');
}
function hotelHouse(k, R, w, d, fl, wall, roof, cloth) {
  const at = boxPlan(w, d), F = sidesOf(k, at), FH = 1.5, y0 = 0.35, h = y0 + fl * FH, trim = '#fffaf0', loggia = R() < 0.5;
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front', bays = Math.max(2, Math.round(len / 1.2)), mid = (bays - 1) / 2; W.wall(len / 2, y0 + FH, h, len, 0, wall); W.pane(PANE.stone, len / 2, 0, y0 + FH, len, 0, shadeHex(wall, 0.94)); W.ledge(len / 2, y0 + FH, len + 0.04, 0.14, 0.12, trim); W.ledge(len / 2, h - 0.12, len + 0.4, 0.22, 0.2, trim); if (fl > 4) W.ledge(len / 2, h - FH - 0.05, len + 0.02, 0.08, 0.08, trim);
    for (const t of [0.09, len - 0.09]) W.wall(t, y0 + FH + 0.1, h - 0.1, 0.18, 0.04, trim);
    for (let l = 0; l < fl; l++) for (let i = 0; i < bays; i++) {
      const t = (i + 0.5) / bays * len, y = y0 + l * FH + 0.3; if (main && !l) { if (Math.abs(i - mid) < 0.6 && i <= mid) { W.window(t, 0.04, 1.62, 0.96, '#5a3a26', PANE.door, 0.06); W.awning(t, 1.72, 1.3, 0.9, cloth, 0.3); } else k.lit(dusk(0.02, 0.5), () => W.pane(PANE.window, t, 0.45, 1.6, 0.9, 0.05, trim)); continue; }
      if (n === 'back' && R() < 0.4) continue; W.window(t, y, y + 0.98, 0.66, trim, PANE.window, 0.045); if (main && l && l < fl - 1 && Math.abs(i - mid) >= 0.6 && (i + (loggia ? l : 0)) % 2 === 0) W.balcony(t, y - 0.02, 0.98, 0.42, 0.4, wall, trim); else if (l === 1 && n !== 'back') W.awning(t, y + 1.05, 0.78, 0.36, cloth, 0.3);
    }
    if (main && fl > 3) for (let l = 2; l < fl; l += 1) W.balcony(len / 2, y0 + l * FH + 0.28, Math.min(1.7, len * 0.34), 0.62, 0.42, wall, trim);
  }
  const up = 1.3, P = (u, v, y) => { const [x, z] = at(u, v); return [x, y, z]; }, a = 0.12, i = 0.62, E = (o, y) => [P(-o / w, -o / d, y), P(1 + o / w, -o / d, y), P(1 + o / w, 1 + o / d, y), P(-o / w, 1 + o / d, y)], lo = E(a, h + 0.06), hi = E(-i, h + up), top = P(0.5, 0.5, h + up + 0.42);
  for (let q = 0; q < 4; q++) { const r = (q + 1) % 4; roofOf(k, PANE.zinc, [lo[q], lo[r], hi[r], hi[q]], shadeHex(roof, q % 2 ? 0.94 : 1)); roofOf(k, PANE.zinc, [hi[q], hi[r], top], shadeHex(roof, 1.1)); }
  for (const n of ['front', 'start', 'end']) { const W = F[n], m = Math.max(1, Math.round(W.len / 1.7)); for (let j = 0; j < m; j++) dormer(k, W, (j + 0.5) / m * W.len, h + 0.22, 0.62, 0.74, -0.05, -0.66, { wall: trim, roof: shadeHex(roof, 0.86) }); }
  if (R() < 0.34) { /* a corner tower with a pointed roof */ const e = R() < 0.5 ? -1 : 1, tx = e * (w / 2 - 0.3), tz = d / 2 - 0.3, th = h + 1.1; k.at(tx, 0, tz, e * Math.PI / 4, () => { k.cyl(0, 0, 0, 1, 1.02, th, 8, wall, { open: true }); k.cyl(0, th - 0.06, 0, 1.2, 1.1, 0.2, 8, trim); k.cyl(0, th + 0.14, 0, 0, 1.2, 2.1, 8, roof, { open: true }); k.ball(0, th + 2.3, 0, 0.14, C.gold, { detail: 0 }); for (let l = 0; l <= fl; l++) for (const q of [-0.785, 0, 0.785]) { const y = l * FH + 0.62; k.lit(dusk(), () => k.pane(PANE.window, [Math.sin(q + Math.PI / 8) * 0.955, y + 0.45, Math.cos(q + Math.PI / 8) * 0.955], [Math.cos(q + Math.PI / 8) * 0.26, 0, -Math.sin(q + Math.PI / 8) * 0.26], [0, 0.45, 0], trim)); } }); }
  for (const e of [-1, 1]) if (R() < 0.7) smoke(k, e * w * 0.2, h + up - 0.1, -d * 0.12, 0.42, 1.05, wall, '#8d8a82');
}

/* A house that stands alone, in the style of the city: front to +z. */
function anyHouse(k, w, d, fl) {
  const T = CITY.theme, L = T.blocks; if (!L) return T.house(k, null, w, d, fl); const R = diceFor(k, 1, 1), look = L.walls ? L : BLOCK_LOOK, pick = (a) => a[Math.floor(R() * a.length)];
  (look.build || romeHouse)(k, boxPlan(w, d), w, d, fl * 1.55 + 0.25, { fl, front: true, back: true, start: true, end: true, wall: pick(look.walls), base: pick(look.base), roof: pick(look.roofs), shutter: pick(look.shutters), cloth: pick(look.cloth), trim: look.trim || '#fdf3df', shop: R() < 0.6, balcony: R() < 0.7 });
}
/* Tables in front of a cafe's door, w wide and d deep: a wooden floor, parasols, flower boxes. */
function cafeTerrace(k, w, d, color) {
  k.pane(PANE.boards, [0, 0.13, d / 2], [w / 2, 0, 0], [0, 0, -d / 2], '#b98a5a'); outward(k, [[-w / 2, 0, d], [w / 2, 0, d], [w / 2, 0.13, d], [-w / 2, 0.13, d]], [0, 0], '#8a6242'); for (const e of [-1, 1]) outward(k, [[e * w / 2, 0, 0], [e * w / 2, 0, d], [e * w / 2, 0.13, d], [e * w / 2, 0.13, 0]], [0, d / 2], '#9a6e48');
  for (const e of [-1, 1]) { const x = e * w * 0.27, z = d * 0.5; k.cyl(x, 0.8, z, 0.42, 0.4, 0.06, 8, '#fffaf0'); k.cyl(x, 0.13, z, 0.03, 0.05, 2.2, 5, '#8a6242', { open: true }); for (let i = 0; i < 8; i++) { const a = (i - 0.5) * Math.PI / 4, b = a + Math.PI / 4, q = (r, t, y) => [x + Math.sin(t) * r, y, z + Math.cos(t) * r]; k.raw([...q(0, a, 2.55), ...q(1.25, a, 2.08), ...q(1.25, b, 2.08)], i % 2 ? color : '#fffaf0'); } for (let i = 0; i < 4; i++) k.at(x, 0.13, z, i * Math.PI / 2 + 0.6, () => { k.box(0, 0.36, 0.78, 0.36, 0.06, 0.34, '#a5633a'); k.box(0, 0, 0.78, 0.26, 0.36, 0.24, '#7a4a2c'); k.box(0, 0.42, 0.95, 0.36, 0.36, 0.05, '#a5633a'); }); k.box(e * (w / 2 - 0.5), 0.13, d - 0.2, 0.86, 0.32, 0.26, '#8a5a38'); k.pane(PANE.flowers, [e * (w / 2 - 0.5), 0.52, d - 0.18], [0.44, 0, 0], [0, 0.12, -0.1], '#e2475c'); }
}
/* The houses on the plots of data/<city>.json (tools/plots.py found the places). more: 1 = one house, 2 = a cafe, none = room for two. */
function plotHouses(plots, service) {
  const k = new Kit(77);
  for (const p of plots) {
    if (service && Math.abs(p.x - service.x) + Math.abs(p.z - service.z) < 0.1) continue; const R = rng(Math.round(p.x * 53 + 9000) * 31 + Math.round(p.z * 59 + 9000)), fl = R() < 0.6 ? 2 : R() < 0.6 ? 3 : 1, own = k.rand; k.rand = rng(Math.floor(R() * 1e6));
    k.home(p.x, p.z, () => k.at(p.x, 0, p.z, p.ry, () => { if (!p.more) { const a = 3.7 + R() * 0.5, b = 7.9 - a; k.at(-4.05 + a / 2, 0, 0.35, 0, () => anyHouse(k, a - 0.1, 4.5, 2)); k.at(4.05 - b / 2, 0, 0.45 - R() * 0.4, 0, () => anyHouse(k, b - 0.1, 4.4, R() < 0.5 ? 2 : 3)); return; }
      const w = Math.max(2.6, p.w - 1.3), out = p.more > 1 ? 3.3 : 0, d = Math.max(2.6, p.d - out - 1.5); k.at(0, 0, -out / 2, 0, () => anyHouse(k, w, d, Math.min(fl, w < 3.2 ? 2 : 3))); if (out) k.at(0, 0, p.d / 2 - 3.25, 0, () => cafeTerrace(k, p.w - 0.6, 3.1, ['#e2475c', '#2f9e8f', '#f0a52e'][Math.floor(R() * 3)])); }));
    k.rand = own;
  }
  return k;
}

/* Where houses, streets, lamps and trees stand and how each tree is shaped comes from two rows of random numbers, and people, cars and
   waiting lines were planned for that. Houses have dice of their own; after each one, as many numbers of both rows are skipped as its
   first version took: here, two digits to the base of 36 for each house. */
const PLAN_DRAWS = {
  rome: ['1417120d0u0i0g0y1k140v0h0r0g0b07060d0y0f0a0e0b18130m0p0l0b110o0m0d040h0c0h0j0a0l0o11140m0n0u0t0t0r0j0t0a0l0y0g0e0b170y0t0e070h0b090j0m1g150o0p0n0e0z14111m1d0u0v0g16131p0r0k0n240v0f1g0n0s080c1o0c190a090z0d0b0e0e0f0c050v180g090u0l0u0k0m1n0c0b0g0o1c0x0s0k10170w0l0o0p0r0k0l1c0l0p0m0k0p07070d0g0y0i0s0v0o0j0l0t0k040e0d07070v1g140g0y0u060l0p2l0c0a0l0c0f0k0e0r0d0i0i0b0t0y0v0j0d0606040b0k100k0p0l0y0m090h0b07140o1t0o0b0l0b0d0x100o1f0d0d0n0n0v0q0d0w0h0w0h180q1g0e110v0a0s0p0a09090j0z0f0x120r0h080s0t0g0e0j0j0e0o0l0q0m0c0i0e0d0l0n0l0s0a080i0g0c0e0i0c0c1b0r0e0o0c0f12160o0w0p0d090b0h0j0a0g0g0t0s0e0r0y0r0a0a0e0k0n0e0b0q0s0b101a150c0b090a070b090b0s060c0809070g0b0b0r0j0b0d090b09070b08100e0c090d0c0a0e0d0e0c0c0i0f0b0f090e0t080f0b0d0b0f09', '1q1r1v131p1e151n251k1f111r19120r0t191j190y130w281m1e1j1e0x1w1e1d0y0r1a0v161d0y141d1y1w1c161m1e1o1c121j0y1l1q1h140u211f1p110r1e100z121i2b1m151k1g141j1l1o211z1k1n141u1m2e1o1f1c2o1e15281e1m0y1224111r110t1f1110141113110o1t1y1f0x1o1b1l18161y0z0y141e2a1m1m1b1x1u1s1n1x1e1b1d1c1y1d1f1f151d0w0y151b1w111b1d1f1a181h190p15140y0y1m1w1n171j1l0u1h1m300x0v1c14171m151f0x15140v1s1p1n14180u100r12131j111e1h1o1b0x1g160s2318291f151e0z181k1m1h1x14141a171m1s101p1b1m161v1b2e121p1e0y1h1d0y0y0x131n141k1t1a1a0y1g1g1f141c1b1118141d1d131c12131f1c1d1a150v1g1414141c0y0v261l121g12121y1t1i1h1d140u0z1i1a0z1e1e1o1d141q1r1i0y0v171d1a160v1h1h0x1p271l100y0w0y0r130y0u1m0p140r0t0q17130x1j1911130x0w0s0v0y0x2618100u15110x15171411151c19121a0y171v0r1a1210131912'],
  paris: ['2e19110s0u0v1o12140m12150n0w1i140m0y0t100h0n12150s0z0t1h190u231c131x1a1l1e0y0x190i100o0p0l151h0s0h0g0m0q100h0l0o120v0u130v0h0j0r270v1k1b0v0p150t180w0i0h0i180r0u130v150y1n1b1j190p0e0i0b0y0s0j0t0i0n0d0o0b0h', '2l1z1o181p1b1z1m221i1s1p1c1r22241b1m1i1u1e1d1t201c1r1i211s1f2e241s2g1r22231u1i22171b1g1q161s221c17141g1p1n171a1j1r1l1o1p1y131i1e2s1n1o1x1e1m261g1q1k1e1614201n1i1z1j1y1n2624202c1c10130t1q1i121f171d0z190x16'],
  cairo: ['10171v12100i0f0h0f0h0i1x180u170i0d160z0f170g160i0h0i0f0g170f110g150f11160f0i1116110f0h160e0d10100g100t', '1r202o1u1q160x1111110z2t1v1j1t160x1r1p111t0v1v0z15160x0v1t0x1s0v1t111s1z11161l1y1l0x151y0r0t1j1r0v1q1d'],
  kyoto: ['0r0r0d0r0r0d0r0n0f0f0f0r0r0n0n0f0r0f0n0r0r0f0r0d0r0f0d0r0d0n0f0r0n0n0d0f0r0h0b0d0d0f0h0d0v0r0n0r0r0d0n0r0r0f0n0n0d0r0r0n0b0j0r0r0j0f0f0d0n0r0f', '52522m4z522j524b2v2v2v4z4z4b4b2y522v4b4z4z2y522j4z2y2m4z2j4b2y4z4e4e2j2v4z37272j2j2v372m5q524e524z2j4b4z4z2y4b4b2j524z4b2a3q52523n2v2y2j4e522v'],
  gastein: ['0b050c040c070e04070e07040e050b04040b0c04040f0d07070d07050b040c070d0e040504040g0e0g0e0d04', '2g1m302o2y1m3g2o4a3f1e2o3l162p1e162m2y1e1e302w4c4c2e161e2i26333e2y3g2m1m2o2m3g333g35342m'],
};
/* build one house after the other: home(kit, x, z, what builds it) */
const homesOf = (R) => {
  const t = PLAN_DRAWS[CITY.id] || ['', '']; let n = 0; const skip = (r, row) => { for (let i = parseInt(row.slice(n * 2, n * 2 + 2) || '0', 36); i > 0; i--) r(); };
  return (k, x, z, fn) => { const own = k.rand; k.rand = rng(Math.round(x * 31 + 9000) * 71 + Math.round(z * 37 + 9000)); k.home(x, z, fn); k.rand = own; skip(R, t[0]); skip(own, t[1]); n++; };
};
