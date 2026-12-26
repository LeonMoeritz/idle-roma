/* The ring line (`metro` in a town): one beam on portals over the streets, two arches over the water, trains that all go the same way round
   (scripts/metro.gd). way = the junctions it passes; where no street joins two of them it goes straight over the water. */
const METRO = { top: 6.1, deep: 0.75, half: 0.32, foot: 2.56, step: 12, car: 3.3, gap: 0.35, platform: 9.6 };
/* The middle of the beam as points [x, z, dx, dz] about a metre apart, a closed ring, and what stands along it */
function metroLine(m, avoid = []) {
  const n = m.way.length, runs = m.way.map((a, i) => {
    const b = m.way[(i + 1) % n]; const e = Streets.link(a, b);      // none over the water
   
    if (e) return { pts: Streets.cut(e.pts, ...[a, b].map((q) => Streets.meet[q] > 2 ? 7.5 : 0.01)).map((p) => [p[0], p[1]]), a, b };
    const [x0, z0] = NODES[a], [x1, z1] = NODES[b], l = Math.hypot(x1 - x0, z1 - z0), u = (x1 - x0) / l, v = (z1 - z0) / l, r = 6.5, c = Math.round((l - 2 * r) / 2); return { wet: true, a, b, pts: Array.from({ length: c + 1 }, (_, i) => { const d = r + (l - 2 * r) * i / c; return [x0 + u * d, z0 + v * d]; }) };
  }), raw = [];
  runs.forEach((q, i) => {
    const w = runs[(i + 1) % n], P = q.pts, W = w.pts, a = P[P.length - 1], a0 = P[P.length - 2], b = W[0], b1 = W[1], dir = (p, o) => { const l = Math.hypot(o[0] - p[0], o[1] - p[1]) || 1; return [(o[0] - p[0]) / l, (o[1] - p[1]) / l]; }, u = dir(a0, a), v = dir(b, b1), h = Math.hypot(b[0] - a[0], b[1] - a[1]) * 0.39;
    raw.push(...P); for (let j = 1; j < 14; j++) { const t = j / 14, s = 1 - t; raw.push([0, 1].map((c) => s * s * s * a[c] + 3 * s * s * t * (a[c] + u[c] * h) + 3 * s * t * t * (b[c] - v[c] * h) + t * t * t * b[c])); }
  });
  const cum = [0]; for (let i = 1; i <= raw.length; i++) { const p = raw[i - 1], q = raw[i % raw.length]; cum.push(cum[i - 1] + Math.hypot(q[0] - p[0], q[1] - p[1])); }
  const len = cum[raw.length], N = Math.round(len), pts = []; let j = 0; for (let i = 0; i < N; i++) { const d = i * len / N; while (cum[j + 1] < d) j++; const p = raw[j], q = raw[(j + 1) % raw.length], t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1); pts.push([p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t]); }
  for (let r = 0; r < 3; r++) { const o = pts.map((p) => p.slice()); for (let i = 0; i < N; i++) for (const c of [0, 1]) pts[i][c] = (o[(i + N - 1) % N][c] + 2 * o[i][c] + o[(i + 1) % N][c]) / 4; }
  for (let i = 0; i < N; i++) { const p = pts[(i + N - 1) % N], q = pts[(i + 1) % N], l = Math.hypot(q[0] - p[0], q[1] - p[1]); pts[i][2] = (q[0] - p[0]) / l; pts[i][3] = (q[1] - p[1]) / l; }
  const near = (x, z) => { let b = 0, d = 1e9; pts.forEach((p, i) => { const q = Math.hypot(p[0] - x, p[1] - z); if (q < d) { d = q; b = i; } }); return b; };
  /* stations in the middle of a street; the platform is on the side given */
  const stops = m.stops.map((s) => { const e = Streets.link(s.at[0], s.at[1]), p = Streets.cut(e.pts, e.e.len * (s.t || 0.5), 0)[0]; return { i: near(p[0], p[1]), side: s.side || 1, name: s.name }; }).sort((a, b) => a.i - b.i);
  /* portals: over streets only, clear of every junction, and one at each end of a platform */
  /* how far out a portal has its foot on this side: beside the carriageway and beside a road on pillars, wider where it has to */
  const decks = (Streets.decks || []).map((e) => e.pts.filter((p, n) => deckAt(e, e.len * n / (e.pts.length - 1)) > 0.05));
  const foot = (i, o) => { const [x, z, u, v] = pts[i]; return [2.56, 2.9, 3.25, 3.7, 4.2, 4.8, 5.4].find((F) => { const X = x - v * F * o, Z = z + u * F * o; return Streets.around(X, Z).d > 2.3 && !inWater(X, Z) && !decks.some((e) => e.some((p) => Math.hypot(p[0] - X, p[1] - Z) < DECK.half + 0.35)) && !avoid.some((q) => Math.hypot(q[0] - X, q[1] - Z) < q[2]); }) || 0; };
  const clear = (i) => foot(i, 1) > 0 && foot(i, -1) > 0;
  const deg = Streets.meet, knots = Object.keys(NODES).filter((q) => deg[q] > 2).map((q) => NODES[q]), main = pts.map(([x, z]) => Streets.edges.some((e) => e.main && e.pts.some((p) => Math.hypot(p[0] - x, p[1] - z) < 1))),      // there one pillar in the green strip carries it
    dry = pts.map(([x, z, u, v], i) => { if (main[i]) return Streets.edges.some((e) => e.main && Streets.strips(e).some(([a, b]) => { const p = Streets.cut(e.pts, a + 0.6, e.len - b + 0.6); return p.some((q) => Math.hypot(q[0] - x, q[1] - z) < 0.75); })); if (knots.some((q) => Math.hypot(q[0] - x, q[1] - z) < 8.6)) return false; const s = Streets.around(x, z); if (s.d > 0.8 || !clear(i)) return false; return true; });
  const portals = new Set(); for (const s of stops) for (const o of [-1, 1]) {
    const at = (l) => (s.i + Math.round(o * l) + N) % N, end = METRO.platform / 2 - 0.6; portals.add(at([0, -1, -2, 1, 2, -3].map((l) => end + l).find((l) => main[at(l)] ? dry[at(l)] : clear(at(l))) ?? end)); }
  for (let i = 0, last = -99; i < N; i++) { if (portals.has(i)) { last = i; continue; } if (!dry[i]) continue; const next = !dry[(i + 1) % N] || i - last >= METRO.step; if (next && [...portals].every((q) => Math.min(Math.abs(q - i), N - Math.abs(q - i)) >= 5)) { portals.add(i); last = i; } }
  for (const s of stops) s.out = main[s.i] ? 5.35 : 2.75;      // the lift comes down on the pavement
  /* the arches stand in the water in front of the walls */
  const wet = pts.map(([x, z]) => inWater(x, z)), arches = []; for (let i = 0; i < N; i++) if (wet[i] && !wet[(i + N - 1) % N]) { let e = i; while (wet[(e + 1) % N]) e++; arches.push([i, e]); }
  return { pts, len, N, stops, portals: [...portals], foot, single: main, arches, feet: [...portals].flatMap((i) => { const [x, z, u, v] = pts[i]; if (main[i]) return [[x, z, 0.9]]; return [1, -1].map((o) => { const F = foot(i, o) || METRO.foot; return [x - v * F * o, z + u * F * o, 1.5]; }); }).concat(stops.map((s) => { const [x, z, u, v] = pts[s.i], l = -METRO.platform / 2 + 0.75, o = s.side * s.out; return [x + v * o + u * l, z - u * o + v * l, 2]; })) };
}
const inWater = (x, z) => Math.abs(x - riverX(z)) < RIVER_HALF + 0.4;      // the wall counts as water: nothing stands on it
/* does this street run under the line? */
const underMetro = (e) => { const m = CITY.theme.metro; return !!m && m.way.some((a, i) => { const b = m.way[(i + 1) % m.way.length]; return e.a === a && e.b === b || e.a === b && e.b === a; }); };
function buildMetro(k, M, look = {}) {
  const c = Object.assign({ beam: '#dfe4ea', under: '#aeb6c2', post: '#c5ccd6', steel: '#eef2f6', glass: '#8fc6dd', floor: '#b9bfc8', glow: '#19e3ff', glow2: '#ff4fd0' }, look), { pts, N } = M, T = METRO.top, B = T - METRO.deep, H = METRO.half;
  const P = (i, o, y) => { const p = pts[(i + N) % N]; return [p[0] - p[3] * o, y, p[1] + p[2] * o]; }, up = (f, color) => k.quad(...f, color);
  const face = (a, b, q, r, color, D) => { const u = b.map((v, i) => v - a[i]), w = r.map((v, i) => v - a[i]), t = (u[1] * w[2] - u[2] * w[1]) * D[0] + (u[2] * w[0] - u[0] * w[2]) * D[1] + (u[0] * w[1] - u[1] * w[0]) * D[2]; k.raw(t > 0 ? [...a, ...b, ...q, ...a, ...q, ...r] : [...a, ...q, ...b, ...a, ...r, ...q], color); };
  const turn = (i) => { const p = pts[(i + N) % N], q = pts[(i + 2) % N]; return Math.abs(p[2] * q[3] - p[3] * q[2]); };
  for (let i = 0; i < N;) {
    let e = i + 1; while (e - i < 4 && e < N && turn(i) < 0.02 && turn(e) < 0.02) e++;
    const out = (o) => { const p = pts[i % N]; return [-p[3] * o, 0, p[2] * o]; };
    face(P(i, -H, T), P(i, H, T), P(e, H, T), P(e, -H, T), c.beam, [0, 1, 0]); face(P(i, -H, B), P(i, H, B), P(e, H, B), P(e, -H, B), c.under, [0, -1, 0]); k.lit(-2.1, () => face(P(i, -0.05, T + 0.012), P(i, 0.05, T + 0.012), P(e, 0.05, T + 0.012), P(e, -0.05, T + 0.012), c.glow, [0, 1, 0]));
    for (const s of [1, -1]) { face(P(i, s * H, B), P(e, s * H, B), P(e, s * H, T), P(i, s * H, T), c.beam, out(s)); k.lit(-1.9, () => face(P(i, s * (H + 0.02), B + 0.1), P(e, s * (H + 0.02), B + 0.1), P(e, s * (H + 0.02), B + 0.22), P(i, s * (H + 0.02), B + 0.22), s > 0 ? c.glow : c.glow2, out(s))); }
    i = e;
  }
  const frame = (i, fn) => { const p = pts[(i + N) % N]; k.at(p[0], 0, p[1], Math.atan2(p[2], p[3]), fn); };      // z along the line, x to its left
  for (const i of M.portals) if (M.single[i]) frame(i, () => {      // in the middle of a main street: one pillar, its head opens under the beam
    k.box(0, 0.1, 0, 0.86, 0.35, 1.1, c.under); k.box(0, 0.4, 0, 0.5, B - 1.3, 0.72, c.post, { taper: 0.94 }); for (const s of [1, -1]) { k.beam([s * 0.12, B - 1.1, 0], [s * 0.62, B - 0.3, 0], 0.26, c.post); k.lit(-1.7, () => k.box(s * 0.255, 1.2, 0, 0.03, B - 2.6, 0.1, s > 0 ? c.glow : c.glow2)); } k.box(0, B - 0.32, 0, 1.5, 0.34, 0.66, c.post);
  }); else frame(i, () => {
    const E = [1, -1].map((s) => M.foot(i, s) || METRO.foot); for (const s of [1, -1]) { const F = E[s > 0 ? 0 : 1]; k.box(s * F, 0, 0, 0.62, 0.3, 0.7, c.under); k.box(s * F, 0.28, 0, 0.34, B - 0.6, 0.46, c.post, { taper: 0.92 }); k.beam([s * F, B - 1.25, 0], [s * (F - 1.05), B - 0.28, 0], 0.2, c.post); k.lit(-1.7, () => k.box(s * (F - 0.18), 1.1, 0, 0.03, B - 2.6, 0.08, s > 0 ? c.glow : c.glow2)); }
    k.box((E[0] - E[1]) / 2, B - 0.4, 0, E[0] + E[1] + 0.5, 0.42, 0.62, c.post);
  });
  for (const [a, b] of M.arches) {
    const n = 14, at = (j) => a + (b - a) * j / n, Q = (j, o) => { const t = j / n, i = Math.floor(at(j)), f = at(j) - i, p = P(i, o, 0), q = P(i + 1, o, 0); return [p[0] + (q[0] - p[0]) * f, B - 0.3 + 4 * (b - a) * 0.2 * t * (1 - t) + (t === 0 || t === 1 ? 0 : 0.2), p[2] + (q[2] - p[2]) * f]; };
    for (const e of [a, b]) frame(e, () => { k.box(0, -3.4, 0, 3, B + 3.1, 1.1, c.post, { taper: 0.86 }); k.box(0, B - 0.42, 0, 3.3, 0.4, 1.3, c.steel); k.lit(-1.8, () => { for (const s of [1, -1]) k.box(s * 1.36, 0.4, 0, 0.05, B - 1.2, 0.14, c.glow); }); });
    for (const o of [1.12, -1.12]) for (let j = 0; j < n; j++) { const p = Q(j, o), q = Q(j + 1, o); k.beam(p, q, 0.3, c.steel); const lift = (r) => [r[0], r[1] + 0.17, r[2]]; k.lit(-2.2, () => k.beam(lift(p), lift(q), 0.07, o > 0 ? c.glow : c.glow2)); if (j) k.beam([p[0], B + 0.1, p[2]], p, 0.06, c.steel); }
    for (let j = 3; j <= n - 3; j += 2) if (Q(j, 0)[1] > T + 3.4) k.beam(Q(j, 1.12), Q(j, -1.12), 0.16, c.steel); for (let j = 1; j < n; j++) { const p = Q(j, 1.12), q = Q(j, -1.12); k.beam([p[0], B + 0.05, p[2]], [q[0], B + 0.05, q[2]], 0.14, c.under); }
  }
  /* a station: platform on one side, glass wall behind, a wing of a roof, and the lift down to the pavement */
  for (const s of M.stops) frame(s.i, () => {
    const L = METRO.platform, Y = T + 0.22, o = s.side; k.box(o * 1.95, Y - 0.28, 0, 1.5, 0.28, L, c.floor); k.box(o * 1.95, Y - 0.62, 0, 0.7, 0.36, L - 0.4, c.under); k.box(o * 1.27, Y, 0, 0.1, 0.02, L, '#f6c21f'); k.lit(-2, () => k.box(o * 1.19, Y - 0.16, 0, 0.03, 0.1, L, c.glow));
    const far = s.out > 2.75, X = o * s.out, Z = -L / 2 + 0.75; k.lit(-1, () => far ? k.box(o * 2.66, Y + 0.15, 0.65, 0.05, 1.5, L - 1.5, c.glass) : k.box(o * 2.66, Y + 0.15, 0, 0.05, 1.5, L - 0.2, c.glass)); for (let i = 0; i <= 4; i++) { const z = (i / 4 - 0.5) * (L - 0.3); k.box(o * 2.66, Y, z, 0.12, 2.35, 0.12, c.steel); k.beam([o * 2.66, Y + 2.3, z], [o * 0.4, Y + 2.86, z], 0.1, c.steel); }
    const a = [o * 2.95, Y + 2.3, -L / 2 - 0.3], b = [o * 2.95, Y + 2.3, L / 2 + 0.3], d = [o * 0.1, Y + 2.98, L / 2 + 0.9], e = [o * 0.1, Y + 2.98, -L / 2 - 0.9], f = (q, h) => [q[0], q[1] + h, q[2]]; 
    /* the roof: panes of glass between ribs of steel */
    const mix = (q, r, t) => q.map((v, i) => v + (r[i] - v) * t), spot = (u, v, h) => f(mix(mix(a, b, u), mix(e, d, u), v), h); face(f(a, 0.06), f(b, 0.06), f(d, 0.06), f(e, 0.06), c.steel, [0, 1, 0]);
    for (let i = 0; i < 6; i++) for (let j = 0; j < 2; j++) { const u = i / 6 + 0.014, U = (i + 1) / 6 - 0.014, v = j / 2 + 0.05, V = (j + 1) / 2 - 0.05; k.lit(-1, () => face(spot(u, v, 0.1), spot(U, v, 0.1), spot(U, V, 0.1), spot(u, V, 0.1), (i + j) % 3 ? '#6db4d4' : '#8accdf', [0, 1, 0])); } k.lit(-2.05, () => face(a, b, d, e, '#dff6ff', [0, -1, 0]));
    face(e, d, f(d, 0.1), f(e, 0.1), c.glow, [-o, 0, 0]); face(a, b, f(b, 0.1), f(a, 0.1), c.steel, [o, 0, 0]); face(a, e, f(e, 0.1), f(a, 0.1), c.steel, [0, 0, -1]); face(b, d, f(d, 0.1), f(b, 0.1), c.steel, [0, 0, 1]);
    for (const z of [-2.6, 0.4, 3]) { k.box(o * 2.36, Y + 0.24, z, 0.34, 0.07, 1.3, '#d9a25c'); k.box(o * 2.36, Y, z, 0.2, 0.24, 0.9, c.under); }
    k.box(X, 0, Z, 1.15, 0.14, 1.15, c.under); k.lit(-1.35, () => k.box(X, 0.14, Z, 0.92, Y + 2, 0.92, c.glass)); for (const x of [-0.5, 0.5]) for (const z of [-0.5, 0.5]) k.box(X + x, 0.14, Z + z, 0.09, Y + 2.05, 0.09, c.steel); k.box(X, Y + 2.18, Z, 1.12, 0.14, 1.12, c.steel);
    if (far) { const w = s.out - 0.5 - 2.7, m = o * (2.7 + w / 2); k.box(m, Y - 0.28, Z, w, 0.28, 1.1, c.floor); k.box(m, Y - 0.44, Z, w, 0.16, 0.5, c.under); for (const q of [-0.5, 0.5]) { k.lit(-1, () => k.box(m, Y + 0.08, Z + q, w, 0.95, 0.04, c.glass)); k.box(m, Y + 1.03, Z + q, w, 0.07, 0.08, c.steel); } k.box(m, Y + 2.18, Z, w, 0.12, 1.12, c.steel); k.lit(-2, () => k.box(m, Y - 0.2, Z - 0.56, w, 0.08, 0.03, c.glow)); }
    for (const z of [-1.5, 1.5]) k.box(o * 0.2, Y + 2.95, z, 0.1, 0.5, 0.1, c.under); k.box(o * 0.2, Y + 3.35, 0, 0.16, 0.95, 3.9, '#232a3a');
    for (const q of [1, -1]) neon(k, o * 0.2 + q * 0.09, Y + 3.82, 0, 3.6, 0.8, q > 0 ? c.glow2 : c.glow, q * Math.PI / 2, 1.3); k.mark(o * (s.out - 0.35), 1.6, Z, c.glow, 1.1);
  });
}
/* One car of a train, its middle at 0, front to +z; both ends are alike in the middle ones, `head` has a nose and lights */
function metroCar(k, head) {
  const W = '#f7f9fb', D = '#29303f', T = '#19b4d8', l = METRO.car, z0 = -l / 2, z1 = head ? l / 2 - 0.95 : l / 2, m = (z0 + z1) / 2, L = z1 - z0; k.ao = false;
  for (const s of [1, -1]) k.box(s * 0.58, -0.62, m, 0.34, 0.9, L - 0.1, D); k.box(0, 0.16, m, 1.62, 0.42, L, T); k.box(0, 0.56, m, 1.68, 0.36, L, W); k.lit(-1.32, () => k.box(0, 0.92, m, 1.64, 0.66, L - 0.02, '#4d6f8c')); k.box(0, 1.58, m, 1.62, 0.3, L, W, { taper: 0.86 }); k.box(0, 1.87, m, 0.8, 0.14, L * 0.6, '#cfd6de');
  for (const s of [1, -1]) { for (let i = 0; i < 2; i++) { const z = m + (i - 0.5) * L * 0.52; k.box(s * 0.835, 0.3, z, 0.03, 1.28, 0.62, W); k.lit(-1.32, () => k.box(s * 0.85, 0.8, z, 0.03, 0.62, 0.42, '#6f93ad')); } k.lit(-1.95, () => k.box(s * 0.85, 0.5, m, 0.02, 0.07, L, '#ff4fd0')); }
  if (!head) return;
  const R = [[0.81, 0.16, 1.86, z1], [0.76, 0.2, 1.62, z1 + 0.5], [0.58, 0.28, 1.06, z1 + 0.95]], q = (a, b, c, d, col) => k.quad(a, b, c, d, col);
  for (let i = 0; i < 2; i++) { const [w, a, b, z] = R[i], [v, c, d, y] = R[i + 1]; for (const s of [1, -1]) { const A = [s * w, a, z], B = [s * v, c, y], C = [s * v, d, y], E = [s * w, b, z]; s > 0 ? k.raw([...A, ...C, ...B, ...A, ...E, ...C], i ? T : W) : k.raw([...A, ...B, ...C, ...A, ...C, ...E], i ? T : W); } k.lit(-1, () => q([-w, b, z], [w, b, z], [v, d, y], [-v, d, y], '#33475f')); q([-v, c, y], [v, c, y], [w, a, z], [-w, a, z], D); }
  const [w, a, b, z] = R[2]; q([-w, a, z], [w, a, z], [w, b, z], [-w, b, z], W); k.lit(-2.3, () => { for (const s of [1, -1]) k.box(s * 0.4, 0.5, z, 0.26, 0.1, 0.05, '#fff6d8'); });
}
/* A cabin of the cable car (tools/ropeway.py, scripts/ropeway.gd); it hangs from the rope at 0, front to +z */
function ropeCabin(k) {
  const W = '#f6f8fa', D = '#39424f'; k.ao = false; k.box(0, -0.12, 0, 0.16, 0.16, 0.7, D); k.beam([0, -0.05, 0], [0, -1.05, 0], 0.09, D);
  k.box(0, -1.12, 0, 1.3, 0.12, 1.4, W, { taper: 0.8 }); k.lit(-1.36, () => k.box(0, -2.02, 0, 1.44, 0.9, 1.56, '#5b86a3')); k.box(0, -2.5, 0, 1.36, 0.48, 1.46, '#e3343c'); k.box(0, -2.62, 0, 1.1, 0.13, 1.2, D);
  for (const x of [-0.7, 0.7]) for (const z of [-0.76, 0.76]) k.box(x, -2.04, z, 0.1, 0.95, 0.1, W); k.lit(-2, () => { for (const s of [1, -1]) k.box(s * 0.7, -2.1, 0, 0.04, 0.07, 1.4, '#ffe2a0'); });
}
