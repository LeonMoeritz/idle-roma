/* A railway over the roofs of the street (`viaduct` in the plan of a town): one track that goes in at one end of the town and out at the other.
   Over streets it lies on steel frames whose legs stand in the row of the lamps, everywhere else on brick arches; over the river hangs an arch of steel. In the hall of the
   station it parts into two tracks with a platform between them, where the trains from both ends meet (Rail in scripts/rail.gd, _run_city() in scripts/transit.gd).
   way = its middle, points [x, z] and junctions (from one junction to the next it follows the street); stop = the middle of the hall. */
const VIA = { top: 5.9, deck: 5.74, under: 5.1, half: 1.5, foot: 2.56, step: 12, apart: 2.55, hall: 13, part: 13, platform: 0.43 };
function viaductLine(v, avoid = []) {
  const raw = []; let last = null;
  for (const p of v.way) { if (typeof p !== 'string') raw.push(p); else if (last) raw.push(...Streets.link(last, p).pts.map((q) => [q[0], q[1]])); else raw.push(NODES[p]); last = typeof p === 'string' ? p : null; }
  const even = (P) => { const cum = [0]; for (let i = 1; i < P.length; i++) cum.push(cum[i - 1] + Math.hypot(P[i][0] - P[i - 1][0], P[i][1] - P[i - 1][1])); const N = Math.round(cum.at(-1)), out = []; for (let i = 0, j = 0; i <= N; i++) { const d = cum.at(-1) * i / N; while (j < P.length - 2 && cum[j + 1] < d) j++; const t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1); out.push([0, 1].map((c) => P[j][c] + (P[j + 1][c] - P[j][c]) * t)); } return out; };
  /* corners become curves: every point is the mean of those around it, twice */
  let pts = even(raw); for (let r = 0; r < 2; r++) pts = pts.map((p, i) => { const h = Math.min(6, i, pts.length - 1 - i), q = pts.slice(i - h, i + h + 1); return [0, 1].map((c) => q.reduce((t, o) => t + o[c], 0) / q.length); });
  pts = even(pts); const N = pts.length - 1; pts.forEach((p, i) => { const a = pts[Math.max(0, i - 1)], b = pts[Math.min(N, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]); p[2] = (b[0] - a[0]) / l; p[3] = (b[1] - a[1]) / l; });
  let mid = 0; pts.forEach((p, i) => { if (Math.hypot(p[0] - v.stop[0], p[1] - v.stop[1]) < Math.hypot(pts[mid][0] - v.stop[0], pts[mid][1] - v.stop[1])) mid = i; });
  const apart = (i) => { const t = Math.max(0, Math.min(1, (Math.abs(i - mid) - VIA.hall + 1) / VIA.part)); return VIA.apart * (1 - t * t * (3 - 2 * t)); }, half = (i) => VIA.half + apart(i);
  const M = { pts, N, mid, apart, half, at: (i, o) => { const p = pts[Math.max(0, Math.min(N, i))]; return [p[0] - p[3] * o, p[1] + p[2] * o]; } };      // o metres to the right
  M.tracks = [pts.map((p, i) => M.at(i, apart(i))), pts.map((p, i) => M.at(i, -apart(i))).reverse()];
  /* what it stands on, metre by metre: h = in the hall, w = over the river, b = room for arches, s = over a street with room for the legs of a frame, '' = it only passes over */
  const knots = Object.keys(NODES).filter((q) => Streets.meet[q] > 2).map((q) => NODES[q]), river = (x, z, pad) => Math.abs(x - riverX(z)) < RIVER_HALF + pad;
  M.on = pts.map(([x, z], i) => {
    if (Math.abs(i - mid) <= VIA.hall) return 'h'; const rim = [-1, -0.5, 0, 0.5, 1].map((s) => M.at(i, s * (half(i) + 0.15))); if (rim.some(([a, b]) => river(a, b, 1))) return 'w';
    const near = onLand(x, z, -8.5) && !onLand(x, z, 1.5); if (!near && rim.every(([a, b]) => Streets.nearest(a, b).d > ROAD.walk + 1.7)) return 'b';
    if (near || knots.some((q) => Math.hypot(q[0] - x, q[1] - z) < 8.6) || Streets.nearest(x, z).d > 1) return '';
    return [1, -1].every((o) => { const [a, b] = M.at(i, o * VIA.foot); return Streets.nearest(a, b).d > 2.3 && !avoid.some((q) => Math.hypot(q[0] - a, q[1] - b) < q[2]); }) ? 's' : '';
  });
  M.runs = []; for (let i = 0; i <= N; i++) { const q = M.runs.at(-1); if (q && q.on === M.on[i]) q.to = i; else M.runs.push({ on: M.on[i], from: i, to: i }); }
  M.frames = []; for (const q of M.runs) if (q.on === 's') { const n = Math.max(1, Math.ceil((q.to - q.from) / VIA.step)); for (let j = q.to - q.from < 3 ? 1 : 0; j <= n; j++) M.frames.push(Math.round(q.from + (q.to - q.from) * j / n)); }
  /* two junctions close to each other: one more in between, wherever its legs find a pavement */
  for (const q of M.runs) if (q.on === '' && q.to - q.from > 15 && !M.runs.some((r) => r.on === 'w' && Math.abs(r.to - q.from) + Math.abs(r.from - q.to) < 3)) {
    const c = (q.from + q.to) / 2, ok = Array.from({ length: q.to - q.from - 7 }, (_, j) => q.from + 4 + j).filter((i) => [1, -1].every((o) => { const [a, b] = M.at(i, o * VIA.foot); return Streets.nearest(a, b).d > 2.22 && !avoid.some((q) => Math.hypot(q[0] - a, q[1] - b) < q[2]); })).sort((a, b) => Math.abs(a - c) - Math.abs(b - c));
    if (ok.length) M.frames.push(ok[0]);
  }
  M.feet = M.frames.flatMap((i) => [1, -1].map((o) => [...M.at(i, o * VIA.foot), 1.5])); return M;
}
/* The ground it takes from the houses: all of it, for they are as high as the trains */
const viaductRoom = (M, disc) => M.pts.forEach((p, i) => { if (onLand(p[0], p[1], -6)) for (const o of [-1, 0, 1]) disc(...M.at(i, o * M.half(i)), 1.2); });
function buildViaduct(k, M, look = {}) {
  const c = { steel: '#5f7f78', dark: '#4a645f', light: '#7d9b93', brick: '#a8604a', deep: '#8a4c3c', stone: '#c9bfae', gravel: '#9a8d80', wood: '#6e5a48', rail: '#8f949a', plain: '#c4c2bb', ...look }, { pts, N, half, apart } = M, T = VIA.top, U = VIA.under, D = VIA.deck;
  k.ao = false; const P = (s, o, y) => { const i = Math.max(0, Math.min(N - 1, Math.floor(s))), f = s - i, a = M.at(i, o), b = M.at(i + 1, o); return [a[0] + (b[0] - a[0]) * f, y, a[1] + (b[1] - a[1]) * f]; };
  const face = (q, col, y) => trFace(k, q, col, [...P(face.s, 0, 0)].map((v, i) => i === 1 ? y : v)), frame = (i, fn) => { const p = pts[i]; k.at(p[0], 0, p[1], Math.atan2(p[2], p[3]), fn); };      // z along the line, x to its left
  const turn = (i, e) => { const p = pts[i], q = pts[Math.min(N, e)]; return Math.abs(p[2] * q[3] - p[3] * q[2]) + Math.abs(half(i) - half(e)); }, far = (i) => !onLand(pts[i][0], pts[i][1], -70);
  /* ---- the deck: gravel, sleepers and rails between two girders, of steel, of brick or of concrete */
  for (let i = 0; i < N;) {
    const on = M.on[i]; let e = i + 1; while (e < N && e - i < (far(i) ? 8 : 4) && M.on[e] === on && turn(i, e + 1) < 0.03) e++;
    const h = half(i), H = half(e), wall = on === 'b' ? c.brick : on === 'h' ? c.plain : c.steel, cap = on === 'b' ? c.stone : on === 'h' ? '#dcdad4' : c.light; face.s = (i + e) / 2;
    face([P(i, -h, D), P(i, h, D), P(e, H, D), P(e, -H, D)], c.gravel, 0); if (on !== 'b') face([P(i, -h, U), P(i, h, U), P(e, H, U), P(e, -H, U)], on === 'h' ? '#a9a7a0' : c.dark, 9);
    for (const s of [-1, 1]) { const up = T + 0.3; face([P(i, s * h, U), P(e, s * H, U), P(e, s * H, up), P(i, s * h, up)], wall, 5.5); face([P(i, s * (h - 0.16), D), P(e, s * (H - 0.16), D), P(e, s * (H - 0.16), up), P(i, s * (h - 0.16), up)].reverse(), wall, 5.5);
      const [a, b] = [0.06, -0.22].map((d) => [h + d, H + d]); face([P(i, s * a[0], up + 0.09), P(e, s * a[1], up + 0.09), P(e, s * b[1], up + 0.09), P(i, s * b[0], up + 0.09)], cap, 0); face([P(i, s * a[0], up), P(e, s * a[1], up), P(e, s * a[1], up + 0.09), P(i, s * a[0], up + 0.09)], cap, up); face([P(i, s * b[0], up), P(e, s * b[1], up), P(e, s * b[1], up + 0.09), P(i, s * b[0], up + 0.09)], cap, up);
      if (on === 'b') { face([P(i, s * (h + 0.05), U + 0.02), P(e, s * (H + 0.05), U + 0.02), P(e, s * (H + 0.05), U + 0.16), P(i, s * (h + 0.05), U + 0.16)], c.stone, 5); face([P(i, s * (h + 0.05), U + 0.16), P(e, s * (H + 0.05), U + 0.16), P(e, s * H, U + 0.16), P(i, s * h, U + 0.16)], c.stone, 0); }
      if (on !== 'b' && on !== 'h') for (let j = i; j < e; j++) { const [x, , z] = P(j + 0.5, s * (half(j) + 0.03), 0); k.box(x, U, z, 0.09, up - U, 0.09, c.dark, { ry: Math.atan2(pts[j][2], pts[j][3]) }); } }
    for (const s of apart(i) + apart(e) < 0.02 ? [0] : [-1, 1]) {
      const a = s * apart(i), b = s * apart(e); for (const r of [-0.62, 0.62]) { face([P(i, a + r - 0.05, T), P(i, a + r + 0.05, T), P(e, b + r + 0.05, T), P(e, b + r - 0.05, T)], '#b9bec4', 0); for (const d of [-0.05, 0.05]) { const q = [P(i, a + r + d, D), P(e, b + r + d, D), P(e, b + r + d, T), P(i, a + r + d, T)], w = P(face.s, (a + b) / 2 + r, 5.8); trFace(k, q, c.rail, w); } }
      if (!far(i)) for (let j = i + 0.5; j < e; j += 1) { const m = s * apart(Math.round(j)); face([P(j - 0.16, m - 0.95, D + 0.035), P(j - 0.16, m + 0.95, D + 0.035), P(j + 0.16, m + 0.95, D + 0.035), P(j + 0.16, m - 0.95, D + 0.035)], c.wood, 0); }
    }
    i = e;
  }
  k.ao = true;
  /* ---- steel frames over the streets: two legs with a bow between them */
  for (const i of M.frames) frame(i, () => {
    const F = VIA.foot, w = Math.max(F, half(i)); for (const s of [1, -1]) { k.box(s * F, 0, 0, 0.56, 0.34, 0.62, c.stone); k.box(s * F, 0.34, 0, 0.27, U - 0.7, 0.34, c.steel); k.box(s * F, U - 0.62, 0, 0.42, 0.12, 0.46, c.light); k.beam([s * F, U - 1.35, 0], [s * (F - 0.95), U - 0.3, 0], 0.15, c.steel); }
    k.box(0, U - 0.38, 0, w * 2 + 0.3, 0.38, 0.4, c.steel); k.box(0, U - 0.42, 0, w * 2 + 0.36, 0.06, 0.48, c.light);
  });
  /* ---- arches of brick */
  for (const q of M.runs) if (q.on === 'b' && q.to - q.from >= 1) {
    const a = q.from - 0.5, l = q.to - q.from + 1, n = Math.max(1, Math.round(l / (far(q.from) ? 6.4 : 4.8))), step = l / n, pier = 0.55, S = far(q.from) ? 5 : 8, top = U + 0.02;
    for (let b = 0; b < n; b++) {
      const s0 = a + b * step, s1 = s0 + step, open = step > 2.6, m0 = s0 + pier, m1 = s1 - pier, bow = (t) => 2.7 + 1.85 * Math.sqrt(Math.max(0, 1 - (2 * t - 1) ** 2)); face.s = (s0 + s1) / 2;
      const side = (u, v, y0, y1, Y0, Y1) => { for (const s of [-1, 1]) face([P(u, s * half(Math.round(u)), y0), P(v, s * half(Math.round(v)), Y0), P(v, s * half(Math.round(v)), Y1), P(u, s * half(Math.round(u)), y1)], c.brick, 3); };
      if (!open) { side(s0, s1, 0, top, 0, top); continue; }
      side(s0, m0, 0, top, 0, top); side(m1, s1, 0, top, 0, top);
      for (let j = 0; j < S; j++) { const t = j / S, u = (j + 1) / S, x = m0 + (m1 - m0) * t, y = m0 + (m1 - m0) * u; side(x, y, bow(t), top, bow(u), top); const hx = half(Math.round(x)), hy = half(Math.round(y)); trFace(k, [P(x, -hx, bow(t)), P(x, hx, bow(t)), P(y, hy, bow(u)), P(y, -hy, bow(u))].reverse(), c.deep, P(face.s, 0, 9));
        for (const s of [-1, 1]) { const e = 0.05, rim = 0.2; face([P(x, s * (hx + e), bow(t)), P(y, s * (hy + e), bow(u)), P(y, s * (hy + e), Math.min(top, bow(u) + rim)), P(x, s * (hx + e), Math.min(top, bow(t) + rim))], c.stone, 3); } }
      for (const [m, w] of [[m0, 1], [m1, -1]]) { const h = half(Math.round(m)); trFace(k, [P(m, -h, 0), P(m, h, 0), P(m, h, 2.7), P(m, -h, 2.7)], c.deep, P(m - w, 0, 1.4)); for (const s of [-1, 1]) { const e = 0.07, f = m - w * pier; face([P(m, s * (h + e), 2.62), P(f, s * (h + e), 2.62), P(f, s * (h + e), 2.78), P(m, s * (h + e), 2.78)], c.stone, 2); } }
    }
    for (const [s, w] of [[a, 1], [a + l, -1]]) { const h = half(Math.max(0, Math.min(N, Math.round(s)))); if (l < 4 && w < 0) continue; trFace(k, [P(s, -h, 0), P(s, h, 0), P(s, h, D - 0.03), P(s, -h, D - 0.03)], c.brick, P(s + w, 0, 3)); for (const e of [-1, 1]) { const [x, , z] = P(s + w * 0.35, e * (h + 0.02), 0), i = Math.max(0, Math.min(N, Math.round(s))); k.at(x, 0, z, Math.atan2(pts[i][2], pts[i][3]), () => { k.box(0, 0, 0, 0.5, T + 0.55, 0.8, c.deep); k.box(0, T + 0.55, 0, 0.64, 0.14, 0.94, c.stone); }); } }
  }
  /* ---- columns under the hall */
  for (let j = -3; j <= 3; j++) frame(M.mid + j * 4, () => { for (const s of [-1, 1]) k.cyl(s * 2.6, 0, 0, 0.3, 0.34, U, 10, c.plain); });
  /* ---- over the river: two bows of steel from wall to wall that carry the deck */
  for (const q of M.runs) if (q.on === 'w' && q.to - q.from > 5) {
    const a = q.from + 0.6, b = q.to - 0.6, n = 16, H = VIA.half + 0.14, bow = (t) => U + 0.2 + (b - a) * 0.86 * t * (1 - t); for (const e of [q.from + 1, q.to - 1]) frame(e, () => { k.box(0, -3.4, 0, 3.5, U + 3.1, 0.95, c.stone, { taper: 0.92 }); k.box(0, U - 0.3, 0, 3.6, 0.3, 1.1, c.plain); });
    for (const s of [-1, 1]) for (let j = 0; j < n; j++) { const t = j / n, u = (j + 1) / n, x = a + (b - a) * t, y = a + (b - a) * u; k.beam(P(x, s * H, bow(t)), P(y, s * H, bow(u)), 0.24, c.light); if (j && bow(t) > T + 0.6) k.beam(P(x, s * H, T + 0.3), P(x, s * H, bow(t)), 0.08, c.steel); }
    for (let j = 5; j <= 11; j++) if (bow(j / n) > T + 2.75) { const x = a + (b - a) * j / n; k.beam(P(x, -H, bow(j / n)), P(x, H, bow(j / n)), 0.12, c.steel); }
  }
}

/* ---------- the main station of Berlin: a hall of glass over the track, a second one across it with the way in, and two slabs that stand astride both ----------
   In its own frame the track runs along x at z = HBF.z, the front looks to +z; tools/web/js/transit.js: buildTermini() is its cousin with buffers. s = -1 is the building site. */
const HBF = { z: -2, front: 6, back: -8.3, wide: 13 };
function buildHauptbahnhof(k, s) {
  const Z = HBF.z, F = HBF.front, T = VIA.top, S = '#d9dde0', W = '#eceae4', dark = '#4b545c', glass = ['#7fb0c6', '#93c0d2', '#6fa3bc'], red = '#d8201f'; k.ao = false;
  k.slab(trChamfer(0, 0.4, 28.6, 17.6, 2.2, false, false), 0.052, 0.05, '#b9b3a6', '#8f8a7e'); k.slab(trChamfer(0, 4.6, 27.2, 8.4, 1.8, false, false), 0.058, 0, '#cbc5b8'); for (let i = -3; i <= 3; i++) k.box(i * 3.9, 0.058, 5.4, 0.12, 0.006, 6, '#aaa497'); k.ao = true;
  if (s < 0) {      // trains go through already; below them they are still digging
    k.rubble(-8, 5, 2.4, 9, '#b9b3a6'); k.rubble(8, 5.4, 2, 7, '#a39c90'); k.at(4.4, 0, 4.4, 0, () => buildScaffold(k, 0)); k.box(-3.2, 0.05, 5, 3.4, 1.5, 1.7, '#e0a526'); k.box(-3.2, 1.55, 5, 3.5, 0.08, 1.8, '#b9b3a6'); k.lit(-0.3, () => k.box(-3.6, 0.6, 5.86, 1, 0.6, 0.03, '#5d7886'));
    for (const x of [-12.4, -6.2, 0, 6.2, 12.4]) k.box(x, 0, 8.6, 0.2, 1, 0.2, C.wood); for (const y of [0.35, 0.75]) k.box(0, y, 8.6, 25, 0.14, 0.1, y > 0.5 ? C.red : C.white);
    k.box(10.6, 0, 6.2, 1, 0.3, 1, '#8f8a7e'); k.box(10.6, 0.3, 6.2, 0.34, 10.6, 0.34, '#e8b820'); k.box(8.4, 10.7, 6.2, 8, 0.26, 0.26, '#e8b820'); k.beam([10.6, 12, 6.2], [5, 10.9, 6.2], 0.06, dark); k.box(10.6, 10.9, 6.2, 0.2, 1.1, 0.2, '#e8b820'); k.box(12, 10.2, 6.2, 0.9, 0.6, 0.6, '#8f8a7e'); k.beam([6, 10.7, 6.2], [6, 6.6, 6.2], 0.04, dark); k.box(6, 6.2, 6.2, 1.2, 0.4, 0.5, '#a8604a'); return;
  }
  const gold = s >= 5, trim = gold ? C.gold : S, long = 11.5, reach = [0, 5.2, 7.4, 9.2, 10.8, 12][s], tall = [0, 0, 11.6, 12.4, 13.1, 13.9][s];
  /* the ground floor under the tracks: shops and ways through */
  k.box(0, 0.05, Z, HBF.wide * 2, 4.6, 8.3, W); k.box(0, 0.05, Z, HBF.wide * 2 + 0.16, 0.4, 8.46, '#a9a398'); k.box(0, 4.65, Z, HBF.wide * 2 + 0.5, 0.3, 8.9, trim);
  const cloth = ['#d8201f', '#2f6f8f', '#e0a526', '#3f8a5f', '#7b52b8', '#d8201f']; for (const e of [0, 1]) k.at(0, 0, Z, e * Math.PI, () => { const z = 4.15; [-11.3, -8.4, -5.5, 5.5, 8.4, 11.3].forEach((x, i) => { k.lit(dusk(0.02, 0.35), () => { k.pane(PANE.shop, [x, 1.2, z + 0.03], [1.2, 0, 0], [0, 1.02, 0], cloth[i]); k.pane(PANE.window, [x, 3.45, z + 0.03], [1.2, 0, 0], [0, 0.62, 0], '#8f989f'); }); if (s >= 1) k.quad([x - 1.25, 2.6, z], [x - 1.25, 2.3, z + 0.65], [x + 1.25, 2.3, z + 0.65], [x + 1.25, 2.6, z], i % 2 ? '#f4f1ea' : cloth[i]); k.box(x + 1.45, 0.05, z + 0.05, 0.22, 4.6, 0.16, S); }); });
  for (const e of [-1, 1]) k.at(e * HBF.wide, 0, Z, e * Math.PI / 2, () => { for (const x of [-2.6, 0, 2.6]) k.lit(dusk(0.05, 0.6), () => k.pane(PANE.window, [x, 2.2, 0.03], [0.9, 0, 0], [0, 1.4, 0], '#8f989f')); });
  /* the platform between the tracks, its stairs in the middle, benches and signs */
  const y = T + VIA.platform; k.box(0, y - 0.6, Z, long * 2, 0.6, 3, '#b3aea3'); k.box(0, y, Z, long * 2, 0.012, 2.96, '#cfcabf'); for (const e of [-1, 1]) k.box(0, y + 0.012, Z + e * 1.24, long * 2, 0.012, 0.12, '#f4f1ea');
  for (const e of [-1, 1]) { k.box(e * 2.1, y + 0.014, Z, 1.9, 0.012, 1.1, '#3a4048'); for (const d of [-0.62, 0.62]) k.box(e * 2, y, Z + d, 2.1, 0.5, 0.07, S); k.box(e * 1, y, Z, 0.07, 0.5, 1.3, S); for (const x of [5.6, 8.6]) { k.box(e * x, y + 0.2, Z, 1, 0.07, 0.36, red); k.box(e * x, y, Z, 0.8, 0.2, 0.12, dark); } k.box(e * 7.1, y, Z, 0.1, 1.75, 0.1, dark); k.lit(-1.6, () => k.box(e * 7.1, y + 1.4, Z, 1.5, 0.42, 0.09, '#24457f')); }
  /* the hall along the tracks: bows of steel with glass between them; at first there is only a roof over the platform */
  const base = 8.5, R = 4.25, up = 2.35, m = 12, bow = (a, r = 0) => [Z - Math.cos(a) * (R + r), base + Math.sin(a) * (up + r)];
  if (!s) { k.box(0, y + 2.3, Z, 17, 0.14, 2.9, S); for (const x of [-7.4, -3.7, 3.7, 7.4]) k.box(x, y, Z, 0.16, 2.3, 0.16, dark); }
  else {
    const n = Math.round(reach / 1.15), dx = reach * 2 / n; for (const e of [-1, 1]) { k.box(0, base - 0.12, Z + e * R, reach * 2 + 0.3, 0.24, 0.26, trim); for (let i = 0; i <= n; i += 2) k.beam([-reach + i * dx, T + 0.3, Z + e * (VIA.half + VIA.apart - 0.05)], [-reach + i * dx, base, Z + e * R], 0.17, S); }
    for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = bow(Math.PI * j / m), b = bow(Math.PI * (j + 1) / m), x0 = -reach + i * dx + 0.05, x1 = x0 + dx - 0.1, q = [[x0, a[1], a[0]], [x1, a[1], a[0]], [x1, b[1], b[0]], [x0, b[1], b[0]]], col = glass[(i * 5 + j * 3) % 7 % 3]; k.lit((i + j) % 3 ? -0.985 : -0.12, () => trFace(k, q, col, [0, base, Z])); trFace(k, q.map(([x, h, z]) => [x, h - 0.05, z]).reverse(), '#c9d6dc', [0, 30, Z]); }
    for (let i = 0; i <= n; i++) for (let j = 0; j < m; j++) { const a = bow(Math.PI * j / m, 0.04), b = bow(Math.PI * (j + 1) / m, 0.04), x = -reach + i * dx, w = i === 0 || i === n ? 0.22 : 0.1; k.beam([x, a[1], a[0]], [x, b[1], b[0]], w, i === 0 || i === n ? trim : S); }
    for (const j of [3, 6, 9]) { const a = bow(Math.PI * j / m, 0.05); k.box(0, a[1] - 0.04, a[0], reach * 2, 0.09, 0.09, S); }
  }
  /* the hall across, with the way in: a front of glass under a bow */
  const w = 3.7, h = s ? [0, 8.6, 9, 9.5, 10, 10.6][s] : 5.4, rise = s ? 1.7 : 0.5, zb = s ? HBF.back : 2, q = 10, roof = (t) => [(t * 2 - 1) * w, h + rise * Math.sqrt(1 - (t * 2 - 1) ** 2)];
  for (const [z, e] of s ? [[F, 1], [zb, -1]] : [[F, 1]]) {
    k.at(0, 0, z, e > 0 ? 0 : Math.PI, () => {
      const cols = 6, cw = w * 2 / cols, rows = Math.round((h - 2.4) / 1.05), rh = (h - 2.4) / rows; for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) { const x = -w + cw * (i + 0.5); k.lit((i * 7 + j * 5) % 4 ? -0.985 : -0.08, () => k.pane(PANE.plain, [x, 2.4 + rh * (j + 0.5), 0], [cw / 2 - 0.05, 0, 0], [0, rh / 2 - 0.05, 0], glass[(i + j * 2) % 3])); }
      for (let i = 0; i < q; i++) { const a = roof(i / q), b = roof((i + 1) / q); k.lit(-0.985, () => trFace(k, [[a[0], h, 0], [b[0], h, 0], [b[0], b[1], 0], [a[0], a[1], 0]].filter((p, n, L) => !n || p[1] !== L[n - 1][1] || p[0] !== L[n - 1][0]), glass[i % 3], [0, h, -1])); }
      k.box(0, 0.05, -0.12, w * 2, h - 0.05, 0.2, S); for (let i = 0; i <= cols; i++) k.box(-w + cw * i, i > 1 && i < 5 ? 2.4 : 0.05, 0.05, 0.09, h - (i > 1 && i < 5 ? 2.4 : 0.05), 0.12, S); k.box(0, h - 0.05, 0.05, w * 2 + 0.1, 0.12, 0.14, S);
      /* doors, their roof, a clock */
      for (const x of [-2.6, 2.6]) k.lit(-0.2, () => k.pane(PANE.plain, [x, 1.2, 0.02], [0.95, 0, 0], [0, 1.12, 0], glass[1])); k.box(0, 0.06, 0.02, 2.5, 2.2, 0.06, '#2b3138'); k.lit(-1.5, () => k.box(0, 0.1, 0.05, 2.1, 2, 0.03, '#5a4a38')); for (const x of [-1.25, 0, 1.25]) k.box(x, 0.05, 0.1, 0.1, 2.3, 0.1, S); k.box(0, 2.3, 0.55, w * 2 + 0.4, 0.14, 1.2, trim);
      if (s) { k.cyl(0, h - 1.25, 0.16, 0.72, 0.72, 0.1, 20, dark, { rx: Math.PI / 2 }); k.lit(-1.25, () => k.cyl(0, h - 1.25, 0.24, 0.62, 0.62, 0.06, 20, '#fbfaf5', { rx: Math.PI / 2 })); k.box(0, h - 1.27, 0.3, 0.06, 0.44, 0.03, dark); k.box(0.17, h - 1.28, 0.3, 0.36, 0.06, 0.03, dark); }
    });
  }
  for (const e of [-1, 1]) k.at(e * w, 0, (F + zb) / 2, e * Math.PI / 2, () => k.box(0, 0.05, -0.1, F - zb, h - 0.05, 0.16, '#c3d3da'));
  for (let i = 0; i < q; i++) { const a = roof(i / q), b = roof((i + 1) / q), n = Math.round((F - zb) / 1.3), d = (F - zb) / n; for (let j = 0; j < n; j++) { const z = zb + j * d; k.lit((i + j) % 4 ? -0.985 : -0.12, () => trFace(k, [[a[0], a[1], z + 0.05], [b[0], b[1], z + 0.05], [b[0], b[1], z + d - 0.05], [a[0], a[1], z + d - 0.05]], glass[(i * 2 + j) % 3], [0, h - 1, z])); } trFace(k, [[a[0], a[1] - 0.05, zb], [b[0], b[1] - 0.05, zb], [b[0], b[1] - 0.05, F], [a[0], a[1] - 0.05, F]], S, [0, h - 1, (F + zb) / 2]); for (const z of [zb, (zb + F) / 2, F]) k.beam([a[0], a[1] + 0.04, z], [b[0], b[1] + 0.04, z], 0.2, trim); }
  if (s >= 1) k.at(0, 0, F + 0.02, 0, () => { k.box(0, 2.56, 0.9, 4.1, 0.62, 0.1, red); lettering(k, 'BERLIN', 0, 2.65, 0.97, 0.085, '#ffffff'); });
  /* the two slabs astride the tracks: offices, their legs in front of the hall and behind it */
  if (s >= 2) for (const e of [-1, 1]) k.at(e * 5.3, 0, 0, 0, () => {
    const b = 2.7, y0 = 11.15, zf = 5, zr = -8.2, wall = '#e3e5e4'; for (const [z0, z1] of [[2.75, zf], [zr, -6.75]]) { k.box(0, 0.05, (z0 + z1) / 2, b, y0, z1 - z0, wall); }
    k.box(0, y0, (zf + zr) / 2, b, tall - y0 + 1.1, zf - zr, wall); const H = tall + 1.1; k.box(0, H, (zf + zr) / 2, b + 0.16, 0.22, zf - zr + 0.16, trim); k.box(0, H + 0.2, (zf + zr) / 2, b - 0.2, 0.04, zf - zr - 0.2, '#8f979c'); k.box(0, H + 0.22, (zf + zr) / 2 - 1, 1.4, 0.45, 5, '#a9b0b4');
    const strip = (x, z, ry, wide, from, to) => k.at(x, 0, z, ry, () => { const n = Math.max(1, Math.round((to - from) / 1.15)), fh = (to - from) / n; for (let j = 0; j < n; j++) k.lit(dusk(0.05, 0.85), () => k.pane(PANE.window, [0, from + fh * (j + 0.5), 0.02], [wide / 2 - 0.16, 0, 0], [0, fh / 2 - 0.17, 0], '#8f989f')); });
    for (const x of [-0.66, 0.66]) { strip(x, zf, 0, 1.3, 5.2, H - 0.1); strip(x, zr, Math.PI, 1.3, 5.2, H - 0.1); } k.lit(dusk(0.02, 0.3), () => k.pane(PANE.shop, [0, 1.25, zf + 0.02], [1.15, 0, 0], [0, 1.05, 0], cloth[1])); k.lit(-0.3, () => k.pane(PANE.window, [0, 3.7, zf + 0.02], [1.1, 0, 0], [0, 0.9, 0], '#8f989f'));
    for (const f of [-1, 1]) { const n = 8; for (let i = 0; i < n; i++) strip(f * b / 2, zr + (zf - zr) * (i + 0.5) / n, f * Math.PI / 2, (zf - zr) / n, y0 + 0.1, H - 0.1); for (const [z, d] of [[(2.75 + zf) / 2, 2.1], [(zr - 6.75) / 2, 1.3]]) strip(f * b / 2, z, f * Math.PI / 2, d, 5.3, y0); }
    if (s >= 3) { k.at(0, H + 0.67, zf - 1.5, 0, () => { k.box(0, 0, 0, 1.3, 1, 0.16, red); k.lit(-1.6, () => k.box(0, 0.1, 0.09, 1.08, 0.8, 0.02, '#ffffff')); k.box(0, 0.28, 0.11, 0.7, 0.14, 0.02, red); k.box(0, 0.58, 0.11, 0.7, 0.14, 0.02, red); }); }
    if (s >= 4) k.lit(-2, () => { for (const f of [-1, 1]) k.box(f * (b / 2 + 0.1), H + 0.06, (zf + zr) / 2, 0.05, 0.08, zf - zr, gold ? '#ffd27a' : '#bfe4ff'); });
  });
  /* the square in front of it: flags, trees in tubs, bicycles */
  if (s >= 2) for (const e of [-1, 1]) { k.box(e * 9.6, 0.05, 6.9, 1.5, 0.4, 1.5, '#a9a398'); k.wave(0.015, () => { k.cyl(e * 9.6, 0.45, 6.9, 0.08, 0.11, 1.3, 6, '#6b5140'); k.ball(e * 9.6, 2.3, 6.9, 0.85, '#7f9b4a', { detail: 0 }); }); }
  if (s >= 3) for (const e of [-1, 1]) { k.cyl(e * 12.2, 0, 7.2, 0.05, 0.07, 5, 6, '#dfe2e4'); ['#26262e', '#cf2f2f', '#e8b820'].forEach((q, i) => k.box(e * 12.2 + 0.62, 4.55 - i * 0.28, 7.2, 1.2, 0.28, 0.03, q)); }
  for (const x of [-10.6, 10.6]) k.mark(x, 1.6, 3.2, '#ffd9a0', 1.1); k.mark(0, 3, 6.8, '#fff0cf', 1.3); if (s) for (const x of [-7, 7]) k.mark(x, 7.6, Z, '#eaf4ff', 1.3);
}
