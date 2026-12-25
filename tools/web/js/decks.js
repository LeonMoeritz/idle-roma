/* Roads on pillars (`air` in a plan, see DECK in streets.js): ramp, deck, parapets with a line of light, pillars. Cars drive on them as on every street
   (`up` of a lane says how high), people walk underneath. */
const deckPoint = (e, d) => { const n = e.pts.length - 1, t = Math.max(0, Math.min(n, d / e.len * n)), i = Math.min(n - 1, Math.floor(t)), f = t - i; return e.pts[i].map((v, q) => v + (e.pts[i + 1][q] - v) * f); };
/* Where the pillars stand: every eleven metres, but never on a street below */
function deckPillars(e) {
  const out = [], ground = Streets.edges.filter((q) => !q.outer), clear = (x, z) => ground.every((q) => q.pts.every((p) => Math.hypot(p[0] - x, p[1] - z) > ROAD.kerb + 1.5));
  const from = DECK.flat + DECK.ramp * 0.62, n = Math.max(2, Math.round((e.len - 2 * from) / 11)); for (let i = 0; i <= n; i++) for (const o of [0, 1, -1, 2, -2, 3, -3, 4, -4]) { const d = from + (e.len - 2 * from) * i / n + o, p = deckPoint(e, d); if (d < from - 0.1 || d > e.len - from + 0.1 || !clear(p[0], p[1])) continue; out.push({ x: p[0], z: p[1], ry: Math.atan2(-p[3], p[2]), h: deckAt(e, d) }); break; }
  return out;
}
function buildDecks(k, look = {}) {
  const c = Object.assign({ tar: '#5d6270', wall: '#c9ced8', under: '#8d94a3', line: '#f4f1e8', glow: ['#27e6ff', '#ff4fd0'], pillar: '#aab1bf' }, look), T = 0.42, W = DECK.half, B = 0.24, UP = 0.5;
  Streets.decks.forEach((e, no) => {
    const n = Math.round((e.len - 2 * DECK.flat) / 1.2), at = Array.from({ length: n + 1 }, (_, i) => { const d = DECK.flat + (e.len - 2 * DECK.flat) * i / n, p = deckPoint(e, d), h = deckAt(e, d) + 0.05; const w = Math.min(1, (Math.min(d, e.len - d) - DECK.flat) / 8), g = (ROAD.kerb + B + (W - ROAD.kerb - B) * w * w * (3 - 2 * w)) / W;      /* at its foot no wider than the street */ return { d, h, f: Math.max(0, h - T), P: (o, y) => [p[0] + p[2] * o * g, y, p[1] + p[3] * o * g] }; });
    /* a face that looks the way N points */
    const face = (a, b, q, r, color, N = [0, 1, 0]) => { const u = b.map((v, i) => v - a[i]), w = r.map((v, i) => v - a[i]), t = (u[1] * w[2] - u[2] * w[1]) * N[0] + (u[2] * w[0] - u[0] * w[2]) * N[1] + (u[0] * w[1] - u[1] * w[0]) * N[2]; k.raw(t > 0 ? [...a, ...b, ...q, ...a, ...q, ...r] : [...a, ...q, ...b, ...a, ...r, ...q], color); };
    for (let i = 0; i < n; i++) {
      const a = at[i], b = at[i + 1], low = (q) => q.h < 2.3 ? 0 : q.f, A = low(a), Z = low(b);
      const strip = (u, v, color, up = 0.012) => face(a.P(u, a.h + up), a.P(v, a.h + up), b.P(v, b.h + up), b.P(u, b.h + up), color);
      strip(-W + B, W - B, c.tar, 0); if (i % 4 < 2) strip(-0.06, 0.06, c.line);
      for (const s of [1, -1]) {
        const N = a.P(s, 0).map((v, i) => v - a.P(0, 0)[i]), side = (u, y0, y1, z0, z1, color, f = 1) => face(a.P(u, y0), b.P(u, z0), b.P(u, z1), a.P(u, y1), color, N.map((v) => v * f));
        side(s * W, A, a.h + UP, Z, b.h + UP, c.wall); side(s * (W - B), a.h, a.h + UP, b.h, b.h + UP, c.wall, -1); strip(s * (W - B), s * W, c.wall, UP);
        k.lit(-1.6, () => side(s * (W + 0.03), a.h + 0.02, a.h + 0.16, b.h + 0.02, b.h + 0.16, c.glow[no % c.glow.length]));
        strip(s * (W - B - 0.22), s * (W - B - 0.14), c.line);
      }
      if (A > 0 && Z > 0) face(a.P(-W, a.f), a.P(W, a.f), b.P(W, b.f), b.P(-W, b.f), c.under, [0, -1, 0]); else if (A > 0 || Z > 0) { const q = A > 0 ? a : b, o = A > 0 ? b : a; face(q.P(-W, 0), q.P(W, 0), q.P(W, q.f), q.P(-W, q.f), c.wall, q.P(0, 0).map((v, i) => v - o.P(0, 0)[i])); }
    }
    for (const q of deckPillars(e)) k.at(q.x, 0, q.z, q.ry, () => { const h = q.h - T; k.box(0, 0, 0, 1.5, 0.22, 1.5, c.pillar); k.box(0, 0.2, 0, 0.95, Math.max(0.2, h - 0.75), 0.8, c.pillar, { taper: 0.86 }); k.box(0, h - 0.6, 0, 4.6, 0.62, 0.9, c.under); k.lit(-1.4, () => k.box(0, Math.max(0.5, h - 1.2), 0.405, 0.5, 0.08, 0.02, c.glow[no % 2])); });
  });
}
