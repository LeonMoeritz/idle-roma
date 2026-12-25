/* Roads on pillars (`air` in a plan, see DECK in streets.js): ramp, deck, parapets with a line of light, pillars. Cars drive on them as on every street
   (`up` of a lane says how high), people walk underneath. */
const deckPoint = (e, d) => { const n = e.pts.length - 1, t = Math.max(0, Math.min(n, d / e.len * n)), i = Math.min(n - 1, Math.floor(t)), f = t - i; return e.pts[i].map((v, q) => v + (e.pts[i + 1][q] - v) * f); };
/* Where the pillars stand: every eleven metres, but never on a street below */
function deckPillars(e) {
  const out = [], ground = Streets.edges.filter((q) => !q.outer), clear = (x, z) => ground.every((q) => q.pts.every((p) => Math.hypot(p[0] - x, p[1] - z) > ROAD.kerb + 1.5));
  const from = DECK.flat + DECK.ramp * 0.62, n = Math.max(2, Math.round((e.len - 2 * from) / 11)); for (let i = 0; i <= n; i++) for (const o of [0, 1, -1, 2, -2, 3, -3, 4, -4]) { const d = from + (e.len - 2 * from) * i / n + o, p = deckPoint(e, d); if (d < from - 0.1 || d > e.len - from + 0.1 || !clear(p[0], p[1])) continue; out.push({ x: p[0], z: p[1], ry: Math.atan2(-p[3], p[2]), h: deckAt(e, d) }); break; }
  return out;
}
/* As wide as the street it comes from, all the way up. On the ground its walls are solid; in the air it is a slim box of concrete: a sharp white edge, the
   belly drawn in below it, a rail with panes of glass on top, a line of light inside that shows the way and one outside that is seen from the town. */
function buildDecks(k, look = {}) {
  const c = Object.assign({ tar: '#5d6270', wall: '#c9ced8', under: '#8d94a3', edge: '#eef2f6', line: '#f4f1e8', glow: ['#27e6ff', '#ff4fd0'], pillar: '#aab1bf', glass: '#8fc4da', steel: '#7f8a99' }, look), T = 0.3, W = DECK.half, B = 0.22, UP = 0.3, HIGH = 1.5;
  Streets.decks.forEach((e, no) => {
    const glow = c.glow[no % c.glow.length], n = Math.round((e.len - 2 * DECK.flat) / 1.2), at = Array.from({ length: n + 1 }, (_, i) => { const d = DECK.flat + (e.len - 2 * DECK.flat) * i / n, p = deckPoint(e, d), h = deckAt(e, d) + 0.05 + 0.05 * Math.min(1, Math.min(i, n - i) / 0.5); const w = Math.min(1, (Math.min(d, e.len - d) - DECK.flat) / 9), g = (ROAD.kerb + B + (W - ROAD.kerb - B) * w * w * (3 - 2 * w)) / W; return { d, h, f: Math.max(0, h - T), P: (o, y) => [p[0] + p[2] * o * g, y, p[1] + p[3] * o * g] }; });
    /* a face that looks the way N points */
    const face = (a, b, q, r, color, N = [0, 1, 0]) => { const u = b.map((v, i) => v - a[i]), w = r.map((v, i) => v - a[i]), t = (u[1] * w[2] - u[2] * w[1]) * N[0] + (u[2] * w[0] - u[0] * w[2]) * N[1] + (u[0] * w[1] - u[1] * w[0]) * N[2]; k.raw(t > 0 ? [...a, ...b, ...q, ...a, ...q, ...r] : [...a, ...q, ...b, ...a, ...r, ...q], color); };
    for (let i = 0; i < n; i++) {
      const a = at[i], b = at[i + 1], low = (q) => q.h < 2.1 ? 0 : q.f, A = low(a), Z = low(b), air = Math.min(a.h, b.h) > HIGH;
      const strip = (u, v, color, up = 0.012) => face(a.P(u, a.h + up), a.P(v, a.h + up), b.P(v, b.h + up), b.P(u, b.h + up), color);
      strip(-W + B, W - B, c.tar, 0); if (i % 4 < 2) strip(-0.05, 0.05, c.line);
      for (const s of [1, -1]) {
        const N = a.P(s, 0).map((v, i) => v - a.P(0, 0)[i]), side = (u, y0, y1, z0, z1, color, f = 1) => face(a.P(u, y0), b.P(u, z0), b.P(u, z1), a.P(u, y1), color, N.map((v) => v * f)), slope = (u, y0, z0, v, y1, z1, color, D) => face(a.P(u, y0), b.P(u, z0), b.P(v, z1), a.P(v, y1), color, D);
        const M = [N[0], -0.6, N[2]];
        if (A > 0 && Z > 0) { side(s * W, a.f, a.h + UP, b.f, b.h + UP, c.edge); slope(s * W, a.f, b.f, s * W * 0.52, a.f - 0.46, b.f - 0.46, c.under, M); }
        else { side(s * W, A, a.h - 0.02, Z, b.h - 0.02, i % 3 ? c.wall : shadeHex(c.wall, 0.94)); side(s * W, a.h - 0.02, a.h + UP, b.h - 0.02, b.h + UP, c.edge); }
        side(s * (W - B), a.h, a.h + UP, b.h, b.h + UP, c.wall, -1); strip(s * (W - B), s * W, c.edge, UP);
        k.lit(-1.6, () => side(s * (W + 0.03), a.h + 0.05, a.h + 0.14, b.h + 0.05, b.h + 0.14, glow)); k.lit(-1.35, () => side(s * (W - B - 0.012), a.h + 0.16, a.h + 0.22, b.h + 0.16, b.h + 0.22, '#fff0cf', -1));
        strip(s * (W - B - 0.2), s * (W - B - 0.13), c.line);
        /* the rail, and the panes of glass where the road is in the air */
        const u = s * (W - 0.1), top = air ? 0.98 : 0.62; k.beam(a.P(u, a.h + UP), a.P(u + s * (air ? 0.1 : 0), a.h + top), 0.055, c.steel); k.beam(a.P(u + s * (air ? 0.1 : 0), a.h + top), b.P(u + s * (air ? 0.1 : 0), b.h + top), 0.06, c.steel);
        if (air) { const q = [[UP + 0.06, 0.92]]; for (const [y, z] of q) for (const D of [1, -1]) slope(u + s * 0.012 * D, a.h + y, b.h + y, u + s * (0.1 + 0.012 * D), a.h + z, b.h + z, i % 4 === 1 ? shadeHex(c.glass, 1.12) : c.glass, N.map((v) => v * D)); }
      }
      if (A > 0 && Z > 0) face(a.P(-W * 0.52, a.f - 0.46), a.P(W * 0.52, a.f - 0.46), b.P(W * 0.52, b.f - 0.46), b.P(-W * 0.52, b.f - 0.46), shadeHex(c.under, 0.9), [0, -1, 0]); else if (A > 0 || Z > 0) { const q = A > 0 ? a : b, o = A > 0 ? b : a; face(q.P(-W, 0), q.P(W, 0), q.P(W, q.f), q.P(-W, q.f), c.wall, q.P(0, 0).map((v, i) => v - o.P(0, 0)[i])); }
      /* a joint in the carriageway every now and then, and studs that shine back */
      if (i % 9 === 4) { const f = 0.05; face(a.P(-W + B, a.h + 0.014), a.P(W - B, a.h + 0.014), b.P(W - B, a.h + 0.014 + (b.h - a.h) * f).map((v, j) => j === 1 ? v : a.P(W - B, 0)[j] + (v - a.P(W - B, 0)[j]) * f), b.P(-W + B, a.h + 0.014 + (b.h - a.h) * f).map((v, j) => j === 1 ? v : a.P(-W + B, 0)[j] + (v - a.P(-W + B, 0)[j]) * f), '#3f434c'); }
    }
    const stand = (d, fn) => { const p = deckPoint(e, d); k.at(p[0], deckAt(e, d) + 0.1, p[1], Math.atan2(-p[3], p[2]), fn); };      // x = across the road
    for (const end of [0, 1]) {
      /* where the wall begins: yellow and black, so that nobody drives into it */
      stand(end ? e.len - DECK.flat - 0.2 : DECK.flat + 0.2, () => { for (const s of [1, -1]) for (let j = 0; j < 4; j++) k.box(s * (ROAD.kerb + B / 2), -0.06 + j * 0.12, 0, B + 0.06, 0.12, 0.34, j % 2 ? '#2b3140' : '#f4c430'); });
      /* the portal with the signs over the lanes, as on every motorway of the town */
      stand(end ? e.len - DECK.flat - 8.5 : DECK.flat + 8.5, () => {
        const w = W + 0.34, h = 3.3, f = end ? -1 : 1; for (const s of [1, -1]) { k.box(s * w, -1.2, 0, 0.2, h + 1.4, 0.24, c.steel); k.box(s * w, h + 0.1, 0, 0.3, 0.1, 0.34, c.edge); } for (const [y, z] of [[h, -0.12], [h, 0.12], [h - 0.55, 0]]) k.box(0, y, z, w * 2, 0.08, 0.08, c.steel); for (let j = -5; j < 5; j++) k.beam([j * w / 5, j % 2 ? h : h - 0.52, 0], [(j + 1) * w / 5, j % 2 ? h - 0.52 : h, 0], 0.05, c.steel);
        for (const s of [1, -1]) k.at(s * 1.12, h - 1.02, -0.16 * f, f > 0 ? Math.PI : 0, () => { k.box(0, 0, 0, 1.9, 0.98, 0.07, '#e9edf2'); k.lit(-0.9, () => k.box(0, 0.05, 0.03, 1.8, 0.88, 0.03, s > 0 ? '#1f5fc0' : '#1f7a5a')); k.lit(-1.3, () => { k.box(-0.5, 0.2, 0.05, 0.1, 0.42, 0.02, '#ffffff'); for (const v of [1, -1]) k.beam([-0.5, 0.74, 0.06], [-0.5 + v * 0.17, 0.52, 0.06], 0.09, '#ffffff'); for (const [y, l] of [[0.62, 0.9], [0.4, 0.66], [0.2, 0.78]]) k.box(0.32 - (0.9 - l) / 2, y, 0.05, l, 0.1, 0.02, '#ffffff'); }); });
        k.lit(-1.6, () => { for (const s of [1, -1]) k.box(s * w, 0.2, -0.13 * f, 0.07, h - 0.8, 0.02, glow); });
      });
    }
    /* lamps that lean in over the road, left and right in turn */
    const from = DECK.flat + DECK.ramp * 0.7, m = Math.max(2, Math.round((e.len - 2 * from) / 8.5)); for (let i = 0; i <= m; i++) stand(from + (e.len - 2 * from) * i / m, () => { const s = i % 2 ? 1 : -1; k.at(s * (W + 0.06), 0, 0, 0, () => { k.box(0, -0.1, 0, 0.16, 0.5, 0.2, c.steel); let q = [0, 0.3, 0]; for (const [u, v] of [[0.03, 1.4], [0, 2.2], [-0.22, 2.75], [-0.7, 3.02], [-1.25, 3.05]]) { const r = [s * u, v, 0]; k.beam(q, r, 0.075, c.edge); q = r; } k.lit(-2.2, () => k.box(-s * 0.98, 2.96, 0, 0.6, 0.05, 0.14, '#fff0cf')); k.mark(-s * 0.98, 2.9, 0, '#ffe2b0', 0.75, 2.6); }); });
    for (const q of deckPillars(e)) k.at(q.x, 0, q.z, q.ry, () => { const h = q.h - T - 0.46; k.box(0, 0, 0, 1.5, 0.2, 1.3, c.wall); k.box(0, 0.18, 0, 0.8, Math.max(0.2, h - 0.68), 0.66, c.pillar); k.box(0, h - 0.52, 0, 2.7, 0.56, 0.74, c.pillar); for (const s of [1, -1]) k.beam([s * 0.3, h - 1, 0], [s * 1.2, h - 0.3, 0], 0.4, c.pillar); k.lit(-1.4, () => { for (const z of [0.34, -0.34]) k.box(0, 0.5, z, 0.09, Math.max(0.3, h - 1.3), 0.02, glow); }); });
  });
}
