/* Kyoto: five attractions, the street plan, wooden town houses and the forested mountains around it.
   Stages: overgrown, repaired, restored, grand, imperial. */
Object.assign(PLOTS, {
  inari: { w: 15, d: 16, rf: 4, rb: 6.5, tone: 'zen' }, zen: { w: 18, d: 13, rf: 4, rb: 2.5, tone: 'zen' }, kinkaku: { w: 22, d: 18, rf: 7, rb: 6, tone: 'zen' },
  pagoda: { w: 14, d: 14, rf: 4, rb: 4, tone: 'zen' }, castle: { w: 24, d: 22, rf: 5, rb: 4, tone: 'zen' }
});
const KY = { red: '#e0452f', redD: '#b8321f', wood: '#8a5a3c', woodD: '#5f3d2c', plaster: '#fbf6ea', tile: '#5d6a80', tileD: '#465166', moss: '#7fb457', mossD: '#649a45', stone: '#a9a89c', stoneD: '#86857a', gravel: '#eeeae0', maple: '#e8552f', mapleL: '#f5883a' };
function maple(k, x, z, s = 1, y = 0.02, a = KY.maple, b = KY.mapleL) { return k.at(x, y, z, k.rand() * 6, () => { k.beam([0, 0, 0], [0.1, 1.2, 0], 0.24, KY.woodD); k.beam([0.1, 1, 0], [0.6, 1.9, 0.1], 0.12, KY.woodD); k.wave(0.035, () => { k.ball(0, 2.1, 0, 0.95, a, { sy: 0.75 }); k.ball(0.75, 1.9, 0.25, 0.68, b, { sy: 0.75 }); k.ball(-0.7, 1.8, -0.2, 0.7, b, { sy: 0.75 }); k.ball(0.05, 2.6, 0.1, 0.6, a, { sy: 0.75 }); }); }, s); }
/* Garden pine with clipped cloud-like pads */
function pine(k, x, z, s = 1, y = 0.02) { return k.at(x, y, z, k.rand() * 6, () => { k.beam([0, 0, 0], [0.35, 1.2, 0], 0.26, KY.woodD); k.beam([0.35, 1.15, 0], [-0.1, 2.3, 0.1], 0.18, KY.woodD); k.wave(0.02, () => { for (const [a, b, c, r] of [[0.95, 1.35, 0.2, 0.75], [-0.75, 1.75, 0, 0.7], [0.4, 2.1, -0.3, 0.62], [-0.1, 2.65, 0.1, 0.72]]) k.ball(a, b, c, r, r > 0.7 ? C.pine : '#4fae62', { sy: 0.42 }); }); }, s); }
function stoneLantern(k, x, z, s = 1, y = 0.1, lit = 0.7) { return k.at(x, y, z, 0, () => { k.cyl(0, 0, 0, 0.34, 0.42, 0.22, 6, KY.stoneD); k.cyl(0, 0.2, 0, 0.15, 0.18, 0.75, 6, KY.stone); k.cyl(0, 0.95, 0, 0.36, 0.2, 0.16, 6, KY.stoneD); k.lit(lit, () => k.box(0, 1.1, 0, 0.36, 0.36, 0.36, lit ? '#ffd98a' : '#6f6e66')); if (lit) k.mark(0, 1.3, 0, '#ffb55e', 0.7); k.cyl(0, 1.46, 0, 0.1, 0.52, 0.3, 6, KY.stone); k.ball(0, 1.84, 0, 0.12, KY.stoneD, { detail: 0 }); }, s); }
function fox(k, x, y, z, s, ry) { return k.at(x, y, z, ry, () => { k.box(0, 0, 0, 0.8, 0.9, 0.9, KY.stone); const w = '#fdfaf2'; k.loft([[0, 0.92, -0.2, 0.24, 0.26, 1.57], [0, 1.15, -0.14, 0.23, 0.24, 1.4], [0, 1.45, 0.04, 0.15, 0.15, 1.2], [0, 1.62, 0.08, 0.12, 0.13, 1.4]], w); k.loft([[0, 1.72, -0.06, 0.12, 0.12], [0, 1.72, 0.1, 0.17, 0.16], [0, 1.66, 0.28, 0.08, 0.08], [0, 1.63, 0.42, 0.035, 0.035]], w); k.box(0, 1.63, 0.43, 0.05, 0.04, 0.04, C.dark); for (const e of [-1, 1]) { k.beam([e * 0.1, 1.3, 0.1], [e * 0.11, 0.92, 0.22], 0.11, w); k.box(e * 0.11, 0.9, 0.26, 0.12, 0.07, 0.18, w); k.loft([[e * 0.2, 0.92, 0.08, 0.06, 0.05], [e * 0.2, 1.04, -0.12, 0.1, 0.16], [e * 0.16, 1.02, -0.32, 0.08, 0.1]], w); k.box(e * 0.085, 1.74, 0.235, 0.05, 0.025, 0.03, C.dark); } for (const d of [-0.1, 0.1]) k.cyl(d, 1.84, 0.04, 0, 0.07, 0.24, 4, w); k.box(0, 1.35, 0.18, 0.42, 0.2, 0.12, KY.red); k.cyl(0, 0.95, -0.4, 0.12, 0.2, 0.95, 5, '#fdfaf2', { rx: -0.35 }); }, s); }
/* A timber hall: posts, plaster and paper screens, veranda and tiled roof. */
function hall(k, x, z, w, d, h, o = {}) {
  return k.at(x, o.y == null ? 0.1 : o.y, z, o.ry || 0, () => {
    const post = o.post || KY.wood; k.box(0, 0, 0, w + 0.9, 0.35, d + 0.9, o.base || KY.stone); k.box(0, 0.35, 0, w + 0.7, 0.14, d + 0.7, o.deck || '#b98a5c'); k.box(0, 0.49, 0, w, h, d, o.wall || KY.plaster); k.box(0, 0.49 + h - 0.3, 0, w + 0.1, 0.22, d + 0.1, post);
    for (const [ry, L, D] of [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0.49, 0, ry, () => { const n = Math.max(2, Math.round(L / 1.15)); for (let i = 0; i <= n; i++) k.box(-L / 2 + i * L / n, 0, D / 2 + 0.03, 0.16, h, 0.14, post); for (let i = 0; i < n; i++) { const p = -L / 2 + (i + 0.5) * L / n; if (o.blank) continue; k.lit(o.lit || 0, () => k.box(p, 0.1, D / 2 + 0.02, L / n - 0.2, h * 0.66, 0.06, o.lit ? '#ffe6ac' : '#fffdf4')); k.box(p, 0.1 + h * 0.32, D / 2 + 0.06, L / n - 0.2, 0.05, 0.04, post); k.box(p, 0.1, D / 2 + 0.06, 0.05, h * 0.66, 0.04, post); } });
    k.jroof(0, 0.49 + h + 0.05, 0, w + (o.over || 2), d + (o.over || 2), o.rh || 1.7, o.roof || KY.tile, { trim: o.trim || KY.tileD, tip: o.tip, up: o.up, under: o.under || KY.woodD });
  });
}

/* ---------- 1 Torii gates of Fushimi Inari, 15 x 16 ---------- */
const INARI = { y: (x, z) => { const a = x / 6.3, b = (z + 2.6) / 4.7, q = 1 - a * a - b * b; return 0.12 + (q > 0 ? 2.5 * Math.sqrt(q) * Math.min(1, q * 3) : 0); }, path: (t) => [Math.sin(t * 5.2) * 2.5 * (0.35 + t * 0.4), 6.4 - t * 9] };
function buildInari(k, s, out) {
  plaza(k, 'inari', s); const N = 26, P = Array.from({ length: N + 1 }, (_, i) => INARI.path(i / N)), g1 = s === 1 ? '#86a850' : KY.moss, g2 = s === 1 ? '#7fa14d' : '#76aa50';
  /* wooded mound */
  for (let r = 0; r < 5; r++) for (let i = 0; i < 18; i++) { const at = (a, q) => { const x = Math.cos(a) * 6.3 * q, z = -2.6 + Math.sin(a) * 4.7 * q; return [x, INARI.y(x, z) + 0.02, z]; }, a = i / 18 * 6.283, b = (i + 1) / 18 * 6.283, u = r / 5, v = (r + 1) / 5; k.quad(at(a, u), at(b, u), at(b, v), at(a, v), r < 3 ? g1 : g2); }
  /* stone path up the hill */
  for (let i = 0; i < N; i++) { const [x, z] = P[i], [a, b] = P[i + 1], ry = Math.atan2(a - x, b - z); if (s === 1 && i % 3 === 1) continue; k.box(x, INARI.y(x, z) - 0.1, z, 1.7, 0.2, 0.42, i % 2 ? '#cfcdbd' : KY.stone, { ry }); }
  const gate = (t, w, h, c, o) => { const [x, z] = INARI.path(t), [a, b] = INARI.path(t + 0.02); k.torii(x, z, w, h, c, Object.assign({ y: INARI.y(x, z) - 0.05, ry: Math.atan2(a - x, b - z) }, o)); return INARI.y(x, z) + h; };
  if (s === 1) { gate(0.16, 2.6, 2.7, '#9a998c', { cap: '#88877b', foot: KY.stoneD }); k.at(-3.4, 0.2, 3.6, 0.5, () => k.box(0, 0, 0, 0.3, 0.3, 2.8, '#9a998c')); k.box(3.6, 0.1, 4, 1.8, 0.28, 0.4, '#9a998c', { ry: -0.6 }); stoneLantern(k, 2.2, 5.4, 0.9, 0.1, 0); k.rubble(-3.8, 4.8, 1.2, 6, KY.stoneD); for (const [x, z, q] of [[-4.8, 1.6, 1.3], [4.6, 1.4, 1.5], [-1.8, -1.2, 1.2], [2.6, -3.2, 1.6], [-3, -4.4, 1.5], [0.6, 0.6, 0.9]]) k.bush(x, z, q, INARI.y(x, z) - 0.1); k.bamboo(-5.4, -3.6, 1); k.fir(4.6, -4.2, 0.9, 0.8); out.h = 5; return; }
  const n = [0, 0, 3, 8, 15, 21][s], red = [0, 0, '#d9694a', '#e2502f', KY.red, '#f0432a'][s], cap = s >= 5 ? C.goldDark : '#3a2f3a';
  for (let i = 0; i < n; i++) { const t = s === 2 ? 0.1 + i * 0.22 : 0.08 + i * 0.76 / (n - 1); out.h = Math.max(out.h || 0, gate(t, 2.35, 2.5, i % 2 && s >= 3 ? red : s === 2 ? red : '#ea5a34', { cap, plate: s >= 5 ? C.gold : undefined }) + 1.2); }
  /* hilltop shrine */
  const [sx, sz] = [0, -5], sy = INARI.y(0, -3.6) - 0.15, u = [0, 0, 1.7, 2.6, 3.3, 3.6][s]; k.box(sx, 0.1, sz - 0.2, u + 1.3, sy, 2.8, KY.stone); hall(k, sx, sz, u, 1.7, 1.2, { y: sy, post: red, roof: s >= 5 ? '#4b6f86' : s >= 3 ? KY.tile : '#8a7a66', rh: 1.2, over: 1.5, trim: s >= 5 ? C.gold : KY.tileD, lit: s >= 4 ? 0.45 : 0 }); out.h = Math.max(out.h, sy + 4.2);
  for (const [x, z] of [[-5, -1], [5, -1.6]]) maple(k, x, z, 1, INARI.y(x, z) - 0.1); if (s < 4) for (const d of [-1, 1]) stoneLantern(k, d * 2.2, 6.2); /* later the big gate stands there */ if (s === 2) { k.bush(4.8, 2.6, 1.2); return; }
  fox(k, -2.4, 0.1, 4.6, 0.95, 0.25); fox(k, 2.4, 0.1, 4.6, 0.95, -0.25); k.fir(-4.2, -5, 0.8, 0.6); k.bamboo(4.4, -4.6, 0.9, 0.5);
  if (s >= 4) { for (const d of [-1, 1]) { for (let i = 0; i < 3; i++) stoneLantern(k, d * (4.2 + i * 0.8), 5.2 - i * 1.1, 0.8); maple(k, d * 5.4, 1.4, 0.95); k.box(d * 4.9, 0.1, 3.2, 0.2, 2.4, 0.2, red); k.lantern(d * 4.9, 2.5, 3.2, 0.3, '#ff5340'); } k.torii(0, 6.9, 4.8, 4.2, red, { cap, plate: s >= 5 ? C.gold : '#3a2f3a', y: 0.1 }); }
  if (s >= 5) { k.beam([-1.7, 3.25, 6.9], [1.7, 3.25, 6.9], 0.2, '#f1e2b0'); for (const x of [-1, 0, 1]) k.box(x, 2.6, 6.9, 0.22, 0.55, 0.05, '#ffffff'); for (const d of [-1, 1]) { brazier(k, d * 5.6, 5.3, out); k.blossom(d * 6.1, 3.6, 0.75); } }
}

/* ---------- 2 Zen garden, 18 x 13 ---------- */
function rocks(k, x, z, r, n, ring) {
  if (ring) { k.ao = false; const j = k.jitter; k.jitter = 0; for (let i = 0; i < 4; i++) k.at(x, 0, z, 0.2, () => ellRing(k, r * 1.15 + i * 0.28, r * 0.8 + i * 0.28, r * 1.15 + i * 0.28 + 0.12, r * 0.8 + i * 0.28 + 0.12, 0.305, 0, '#c6c0af', 18)); k.jitter = j; k.ao = true; }
  k.cyl(x, 0.14, z, r * 0.95, r * 1.1, 0.2, 9, KY.moss, { sz: 0.72 }); for (let i = 0; i < n; i++) { const a = i * 2.3, q = i ? r * 0.55 : 0; k.ball(x + Math.cos(a) * q, 0.4, z + Math.sin(a) * q * 0.6, r * (i ? 0.36 : 0.52), i % 2 ? KY.stoneD : '#97958a', { detail: 0, sy: i ? 0.9 : 1.6, ry: a }); }
}
function buildZen(k, s, out) {
  plaza(k, 'zen', s);
  if (s === 1) { k.ao = false; for (const [x, z, r] of [[-3, 0.6, 4], [3.4, 1.2, 3.6], [0, -1.4, 3]]) { const p = []; for (let i = 0; i < 9; i++) { const a = i / 9 * 6.283, q = r * (0.75 + k.rand() * 0.35); p.push([x + Math.cos(a) * q, z + Math.sin(a) * q * 0.62]); } k.slab(p, 0.14, 0, x ? '#8fb85a' : '#a6c26c'); } k.ao = true; rocks(k, -3.6, 0.8, 1.2, 3); rocks(k, 3.6, 0.4, 1.1, 2); k.box(-4, 0.1, -4.6, 4.6, 1.4, 0.5, '#cbb894'); k.box(1.6, 0.1, -4.6, 3, 0.7, 0.5, '#cbb894'); k.gable(-4, 1.5, -4.6, 0.9, 0.35, 0.9, KY.tileD); for (const [x, z, q] of [[-6.6, -2.6, 1.3], [6.2, -3.4, 1.6], [0.6, 2.8, 1], [5.8, 2.6, 1.1], [-1, -3.4, 1.2]]) k.bush(x, z, q); for (let i = 0; i < 16; i++) k.cyl(-6 + k.rand() * 12, 0.1, -2 + k.rand() * 5, 0, 0.12, 0.6 + k.rand() * 0.5, 4, KY.mossD); k.bamboo(7, -1, 0.9); out.h = 3.6; return; }
  const X = 6.9, Z0 = -1.9, Z1 = 4.1; k.box(0, 0.08, (Z0 + Z1) / 2, X * 2 + 0.7, 0.16, Z1 - Z0 + 0.7, KY.stoneD); k.box(0, 0.1, (Z0 + Z1) / 2, X * 2, 0.18, Z1 - Z0, KY.gravel);
  /* raked lines */
  k.ao = false; k.jitter = 0; for (let i = 0; i < (s >= 3 ? 14 : 7); i++) { const z = Z0 + (i + 0.5) * (Z1 - Z0) / (s >= 3 ? 14 : 7); k.quad([-X + 0.15, 0.292, z], [X - 0.15, 0.292, z], [X - 0.15, 0.292, z + 0.14], [-X + 0.15, 0.292, z + 0.14], '#d2ccbb'); } k.jitter = 0.035; k.ao = true;
  const R = [[-4.4, 0.4, 1.15, 3], [0.2, 1.9, 0.8, 2], [3.8, 0.1, 1.25, 4], ...(s >= 3 ? [[-1.2, -0.6, 0.6, 2], [5.4, 2.9, 0.65, 2]] : [])]; for (const r of R) rocks(k, ...r, s >= 3); out.h = 4.4;
  if (s === 2) { for (let i = 0; i < 12; i++) k.box(-6.8 + i * 1.24, 0.1, -4.4, 0.16, 1.5, 0.16, '#a9b86a'); for (const y of [0.6, 1.2]) k.box(0, y, -4.4, 14, 0.12, 0.2, '#93a655'); maple(k, -7.2, -3.2, 1); k.bush(6.8, -3.4, 1.4); stoneLantern(k, 7.6, 4.6); return; }
  /* earthen wall with a little tiled roof, and the viewing hall */
  const wall = (x0, z0, x1, z1) => { const L = Math.hypot(x1 - x0, z1 - z0), ry = -Math.atan2(z1 - z0, x1 - x0); k.box((x0 + x1) / 2, 0.1, (z0 + z1) / 2, L, 1.5, 0.45, s >= 4 ? '#e7c994' : '#d9bf92', { ry }); k.box((x0 + x1) / 2, 0.1, (z0 + z1) / 2, L, 0.35, 0.55, KY.stoneD, { ry }); k.gable((x0 + x1) / 2, 1.6, (z0 + z1) / 2, 1.1, 0.45, L + 0.2, s >= 5 ? C.goldDark : KY.tile, { ry: ry + Math.PI / 2 }); };
  wall(-7.9, -4.8, -7.9, 2.8); wall(7.9, -4.8, 7.9, 2.8); hall(k, 0, -4.1, s >= 4 ? 11 : 8.4, 2.1, 1.7, { roof: s >= 5 ? '#6b5a4c' : KY.tile, rh: 1.6, over: 1.9, lit: s >= 4 ? 0.4 : 0, trim: s >= 5 ? C.gold : KY.tileD }); out.h = 5.4; maple(k, -6.8, -3.6, 1.1); stoneLantern(k, 6.6, 5); if (s === 3) { pine(k, 6.8, -3.6, 1); return; }
  pine(k, 6.9, -3.2, 1.1); k.blossom(-6.9, 5, 0.75); k.box(-3.6, 0.1, 4.75, 3, 0.5, 0.9, '#b98a5c'); k.cyl(3.2, 0.1, 5, 0.42, 0.5, 0.5, 9, KY.stoneD); k.cyl(3.2, 0.5, 5, 0.33, 0.33, 0.14, 9, C.water); k.beam([3.8, 0.1, 5], [3.8, 1.1, 5], 0.1, '#8ccf5a'); k.beam([3.8, 1, 5], [3.25, 0.85, 5], 0.09, '#8ccf5a'); stoneLantern(k, -6.4, 3.2, 0.8, 0.28);
  if (s >= 5) { /* red bridge over a stream of gravel, golden screens, plum and parasol */
    k.at(0.2, 0.2, 0.1, 0.5, () => { for (let i = 0; i < 9; i++) { const t = i / 8, y = Math.sin(t * Math.PI) * 0.75; k.box(0, y, -2 + t * 4, 1.3, 0.14, 0.52, KY.red); if (i % 2 === 0) for (const d of [-0.65, 0.65]) { k.box(d, y, -2 + t * 4, 0.13, 0.75, 0.13, KY.red); k.ball(d, y + 0.82, -2 + t * 4, 0.1, C.gold, { detail: 0 }); } } }); for (const x of [-4.2, -2.1, 0, 2.1, 4.2]) k.lit(0.35, () => k.box(x, 0.75, -3.02, 1.5, 1.2, 0.05, C.gold)); k.cyl(-3.6, 0.5, 4.75, 0.05, 0.05, 2.1, 5, KY.woodD); k.cyl(-3.6, 2.2, 4.75, 0, 1.5, 0.7, 10, KY.red); k.blossom(7, 4.9, 0.8); for (const d of [-1, 1]) { k.box(d * 5.4, 0.1, 5.2, 0.18, 2, 0.18, KY.red); k.lantern(d * 5.4, 2.2, 5.2, 0.3); } }
}

/* ---------- 3 Golden Pavilion, 22 x 18 ---------- */
function buildKinkaku(k, s, out) {
  plaza(k, 'kinkaku', s); const px = 0, pz = 1.1, rx = 8.6, rz = 5.4;
  if (s === 1) {
    k.slab(arcPts(px, pz, rx, rz, 0, 6.283, 20).slice(0, -1), 0.15, 0, '#9a8a62'); k.slab(arcPts(px + 1, pz + 0.4, 5.4, 3, 0, 6.283, 16).slice(0, -1), 0.16, 0, '#86764f'); pool(k, 2.2, 1.6, 2.4, 1.4, 0, 6.283, 0.18, 12, 3); rim(k, arcPts(px, pz, rx + 0.1, rz + 0.1, 0, 4.6, 14), 0.1, 0.36, 0.55, KY.stoneD, 0.9);
    for (const x of [-2.2, 0, 2.2]) for (const z of [-5.6, -3]) k.box(x, 0.1, z, 0.28, 1.6 + k.rand() * 1.8, 0.28, KY.woodD, { rz: (k.rand() - 0.5) * 0.2 }); k.box(0, 0.5, -4.3, 5.4, 0.2, 3.4, KY.wood, { rz: 0.04 }); k.box(1, 2.6, -4.4, 3.6, 0.18, 3, '#7b6a52', { rz: -0.32 }); for (const [x, z, q] of [[-7.4, -4.6, 1.6], [6.6, -5.2, 1.8], [-9, 3.6, 1.2], [4, 5.2, 1], [-3.4, 2.6, 1.1], [8.8, 4, 1.2]]) k.bush(x, z, q); for (let i = 0; i < 14; i++) k.cyl(-5 + k.rand() * 10, 0.1, -1 + k.rand() * 4.6, 0.03, 0.06, 1 + k.rand() * 0.8, 4, '#b5a860'); k.fir(8, -4, 1); k.fir(-5.4, -6.4, 1.1); out.h = 5; return;
  }
  pool(k, px, pz, rx, rz, 0, 6.283, 0.2, 24, 6); rim(k, arcPts(px, pz, rx + 0.15, rz + 0.15, 0, 6.283, 22), 0.08, 0.36, 0.6, s >= 4 ? KY.stone : KY.stoneD);
  for (const [x, z, r] of [[-4.8, 2.4, 1.2], [4.6, 0.6, 1.4], ...(s >= 4 ? [[0.8, 3.6, 0.9]] : [])]) { k.cyl(x, 0.1, z, r * 0.85, r, 0.4, 9, KY.moss, { sz: 0.75 }); k.ball(x + r * 0.7, 0.3, z + 0.2, r * 0.34, KY.stoneD, { detail: 0 }); pine(k, x, z, r * 0.72, 0.45); }
  /* the pavilion stands at the back of the pond, half over the water */
  const gold = s >= 5 ? '#ffc838' : '#f0b73a', tiers = [0, 0, 1, 2, 3, 3][s], zc = -3.9, W = 6.4, D = 4.6; k.box(0, 0.1, zc, W + 1.6, 0.4, D + 1.6, KY.stone); k.box(0, 0.5, zc, W + 1.5, 0.16, D + 1.5, '#b98a5c'); let y = 0.66;
  for (let i = 0; i < tiers; i++) {
    const w = W - i * 1.1 - (i === 2 ? 0.8 : 0), d = D - i * 0.7 - (i === 2 ? 0.4 : 0), h = [1.9, 1.7, 1.45][i], au = s >= 5 || (s === 4 && i > 0), wl = au ? gold : KY.plaster, ps = au ? C.goldDark : KY.wood;
    k.lit(au ? 0.14 : 0, () => k.box(0, y, zc, w, h, d, wl)); for (const [ry, L, dd] of [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, y, zc, ry, () => { const n = Math.round(L / 1.1); for (let j = 0; j <= n; j++) k.box(-L / 2 + j * L / n, 0, dd / 2 + 0.04, 0.15, h, 0.13, ps); for (let j = 0; j < n; j++) if (i === 2) { k.arch(-L / 2 + (j + 0.5) * L / n, 0.15, dd / 2 + 0.05, 0.8, 1.05, 0.08, 0.5, 0.9, ps, { back: '#fff3cf', seg: 4 }); } else k.lit(s >= 4 ? 0.4 : 0, () => k.box(-L / 2 + (j + 0.5) * L / n, 0.25, dd / 2 + 0.03, L / n - 0.3, h * 0.55, 0.06, s >= 4 ? '#ffedb8' : '#fffdf4')); k.rail(-L / 2 - 0.5, dd / 2 + 0.55, L / 2 + 0.5, dd / 2 + 0.55, 0, 0.42, au ? gold : KY.red, { gap: 0.75, post: 0.08, cap: 0.08, capW: 0.1 }); });
    y += h; const last = i === tiers - 1; k.jroof(0, y, zc, w + 2.3, d + 2.3, last ? 1.6 : 0.75, au && s >= 5 ? '#c98a24' : last && s >= 4 ? '#7a6350' : KY.tile, { trim: au ? gold : KY.tileD, ridge: last ? (tiers === 3 ? 0 : 1.2) : w * 0.28, under: au ? gold : KY.woodD, up: 0.36 }); if (!last) { y += 0.55; k.box(0, y, zc, w - 0.2, 0.14, d - 0.1, au ? gold : KY.wood); y += 0.12; } else y += 1.6;
  }
  out.h = y + 1.6; if (tiers === 3) { k.cyl(0, y - 0.1, zc, 0.1, 0.2, 0.5, 6, C.gold); k.at(0, y + 0.4, zc, 0.3, () => { k.ball(0, 0.2, 0, 0.24, C.gold, { sz: 1.4 }); k.box(0, 0.35, 0.28, 0.1, 0.5, 0.1, C.gold); for (const d of [-1, 1]) k.box(d * 0.36, 0.3, -0.05, 0.7, 0.06, 0.4, C.gold, { rz: d * 0.6 }); k.box(0, 0.4, -0.45, 0.2, 0.06, 0.7, C.gold, { rx: 0.7 }); }, 1.2); }
  for (const [x, z, f] of [[-8.4, -4.8, 0], [8, -5, 1], [-6, -6.8, 2], [5.8, -7, 2]]) f === 0 ? maple(k, x, z, 1.25) : f === 1 ? pine(k, x, z, 1.3) : k.fir(x, z, 1); stoneLantern(k, -4.6, 7.4); stoneLantern(k, 4.6, 7.4);
  if (s >= 4) { /* arched red bridge, koi, blossoms */ k.at(-6.9, 0.25, 1.4, 1.05, () => { for (let i = 0; i < 9; i++) { const t = i / 8, q = Math.sin(t * Math.PI) * 0.9; k.box(0, q, -2.1 + t * 4.2, 1.1, 0.14, 0.56, s >= 5 ? KY.red : '#c9543c'); if (i % 2 === 0) for (const d of [-0.55, 0.55]) { k.box(d, q, -2.1 + t * 4.2, 0.12, 0.7, 0.12, KY.red); k.ball(d, q + 0.76, -2.1 + t * 4.2, 0.09, C.gold, { detail: 0 }); } } }); for (let i = 0; i < 9; i++) k.box(-2.4 + (i * 1.7) % 6.4, 0.2, 1 + (i * 1.3) % 3.4, 0.14, 0.05, 0.5, i % 3 ? '#ff7a3a' : '#ffffff', { ry: i * 1.1 }); k.blossom(8.6, 4.4, 0.9); k.blossom(-8.8, 4.8, 0.9); maple(k, 8.9, -1.4, 1, 0.02, '#f2a33a', '#f7c75a'); }
  if (s >= 5) { for (const d of [-1, 1]) { k.box(d * 3, 0.1, 7.8, 0.18, 2.2, 0.18, KY.red); k.lantern(d * 3, 2.4, 7.8, 0.32); brazier(k, d * 6.6, 7.2, out); } k.box(0, 0.13, 7.6, 2, 0.05, 2.4, KY.red); for (let i = 0; i < 8; i++) { const a = i * 0.8 + 0.4, x = px + Math.cos(a) * 6.4, z = pz + Math.sin(a) * 4.2; if (z < -0.6) continue; k.cyl(x, 0.2, z, 0.3, 0.3, 0.05, 7, C.leaf); k.ball(x, 0.36, z, 0.16, C.pink, { detail: 0 }); } }
}

/* ---------- 4 Five-storey pagoda, 14 x 14 ---------- */
function buildPagoda(k, s, out) {
  plaza(k, 'pagoda', s); const red = [0, '#a0705a', '#c05a44', '#d24a33', KY.red, '#ec3f27'][s], roof = s >= 5 ? '#3f6f7a' : s >= 3 ? KY.tile : '#7d7768', trim = s >= 5 ? C.gold : KY.tileD;
  k.box(0, 0.1, -0.6, 8.4, 0.5, 8.4, KY.stoneD); k.box(0, 0.6, -0.6, 7.6, 0.4, 7.6, s >= 3 ? '#d6d4c8' : KY.stone); for (let i = 0; i < 3; i++) k.box(0, 0.1 + i * 0.3, 4.2 - i * 0.4, 2.6, 0.3, 0.6, '#d6d4c8');
  if (s === 1) { for (const [x, z, h] of [[-2, 1.2, 2.2], [0.2, 1.2, 1.5], [2, 1.2, 2.8], [2, -2.6, 2.4], [-2, -2.6, 1.2], [0, -0.7, 3.2]]) k.box(x, 1, z, 0.36, h, 0.36, red); k.box(0, 3.3, -0.8, 4.6, 0.24, 0.3, red, { rz: 0.16 }); k.at(0.6, 2.3, -2.6, 0.2, () => k.jroof(0, 0, 0, 5, 3.4, 1, roof, { trim }), 1, 0.3, 0.22); k.rubble(-3.6, 3, 1.8, 9, '#7d7768'); for (const [x, z, q] of [[-5, -3.6, 1.6], [4.8, 2.6, 1.3], [-3, -0.6, 0.9], [5, -4.4, 1.5]]) k.bush(x, z, q); k.fir(-5, 1.4, 0.9); out.h = 6; return; }
  const n = [0, 0, 2, 3, 5, 5][s]; let y = 1;
  for (let i = 0; i < n; i++) {
    const w = 4.8 - i * 0.48, h = i ? 1.35 : 1.8; k.box(0, y, -0.6, w, h, w, i % 2 || s < 3 ? KY.plaster : '#fff6e4'); for (let f = 0; f < 4; f++) k.at(0, y, -0.6, f * Math.PI / 2, () => { for (let j = 0; j <= 3; j++) k.box(-w / 2 + j * w / 3, 0, w / 2 + 0.04, 0.2, h, 0.16, red); k.box(0, h - 0.26, w / 2 + 0.04, w + 0.2, 0.22, 0.2, red); k.box(0, 0.06, w / 2 + 0.03, w / 3 - 0.22, h - 0.4, 0.08, s >= 5 ? C.goldDark : KY.woodD); k.lit(s >= 4 ? 0.5 : 0, () => { for (const d of [-1, 1]) k.box(d * w / 3, 0.3, w / 2 + 0.03, w / 3 - 0.4, h - 0.85, 0.06, s >= 4 ? '#ffd98a' : '#6b7d58'); }); if (i) k.rail(-w / 2 - 0.35, w / 2 + 0.38, w / 2 + 0.35, w / 2 + 0.38, 0, 0.34, s >= 5 ? C.gold : red, { gap: 0.6, post: 0.07, cap: 0.07, capW: 0.09 }); for (let j = 0; j < 7; j++) k.box(-w / 2 + (j + 0.5) * w / 7, h - 0.06, w / 2 + 0.3, 0.16, 0.2, 0.7, s >= 5 ? C.gold : red); });
    y += h; const last = i === n - 1; k.jroof(0, y + 0.06, -0.6, w + 3, w + 3, last ? 1.5 : 0.95, roof, { trim, ridge: last ? 0 : w * 0.3, under: red, up: 0.42, tip: s >= 5 ? C.gold : undefined }); if (s >= 4) for (const a of [-1, 1]) for (const b of [-1, 1]) { const q = (w + 3) / 2 - 0.1; k.lit(0.4, () => k.ball(a * q, y + 0.2, -0.6 + b * q, 0.13, C.gold, { detail: 0 })); } y += last ? 1.45 : 0.8;
  }
  out.h = y + 1.4; if (s >= 3) { k.cyl(0, y - 0.1, -0.6, 0.06, 0.1, s >= 4 ? 3.6 : 2, 6, C.goldDark); for (let i = 0; i < (s >= 4 ? 7 : 3); i++) k.torus(0, y + 0.5 + i * 0.34, -0.6, 0.42 - i * 0.04, 0.06, 10, C.gold); k.ball(0, y + (s >= 4 ? 3.5 : 1.9), -0.6, 0.2, C.gold, { detail: 0 }); out.h = y + (s >= 4 ? 4 : 2.4); }
  stoneLantern(k, -2.6, 5.2, 0.95); stoneLantern(k, 2.6, 5.2, 0.95); k.blossom(-5.4, 3, 0.95); if (s === 2) { k.box(4.6, 0.1, 3, 0.1, 4.4, 0.1, KY.wood); k.box(4.6, 0.1, 0.4, 0.1, 4.4, 0.1, KY.wood); k.box(4.4, 3, 1.7, 0.7, 0.1, 3, '#b98a5c'); k.bush(5.4, -4, 1.3); return; }
  maple(k, 5.4, 2.8, 0.95); k.blossom(5.4, -5, 0.95); if (s >= 4) { maple(k, -5.4, -4.8, 1); for (const d of [-1, 1]) { k.box(d * 4.6, 0.1, 5, 0.18, 2.1, 0.18, red); k.lantern(d * 4.6, 2.3, 5, 0.3); for (const z of [0.6, -1.8]) stoneLantern(k, d * 5.8, z, 0.75); } }
  if (s >= 5) { for (const d of [-1, 1]) { brazier(k, d * 1.9, 6.1, out); gardenBed(k, d * 5.7, -0.6, 0.9, 1.4, 5, [C.pink, '#fff']); } k.torii(0, 6.3, 3.4, 3.2, red, { cap: C.goldDark, plate: C.gold, y: 0.1 }); k.box(0, 0.13, 5.4, 1.5, 0.05, 2.4, KY.red); }
}

/* ---------- 5 Nijo Castle, 24 x 22 ---------- */
function buildCastle(k, s, out) {
  plaza(k, 'castle', s); const st = s >= 4 ? '#c9c5b8' : '#b2afa2', sd = '#8e8b80', W = KY.plaster, g = s >= 5 ? C.gold : KY.tileD, roof = s >= 5 ? '#4a6b86' : KY.tile;
  const stones = (w, d, h, z) => { for (const [ry, L, D] of [[0, w, d], [Math.PI / 2, d, w], [-Math.PI / 2, d, w]]) k.at(0, 0.1, z, ry, () => { for (let i = 0; i < L * h * 0.55; i++) { const y = k.rand() * (h - 0.7), q = k.rand(), x = (q - 0.5) * (L - 1.8 - y * 0.7); k.box(x, y + 0.15, D / 2 - (y + 0.4) * 0.42 - 0.02, 0.5 + k.rand() * 0.6, 0.45, 0.16, i % 2 ? sd : '#bdb9ab', { rx: -0.4 }); } }); };
  if (s === 1) { mansard(k, -1, 0.1, -3, 13, 10, 2.2, 0.9, '#a3a092', '#93a35e'); stones(13, 10, 2.2, -3); for (const [x, z, h] of [[-4, -4.4, 1.6], [-1, -5, 2.6], [2, -4.2, 1.2], [2.4, -1.6, 2]]) k.box(x, 2.3, z, 0.4, h, 0.4, KY.woodD); k.box(-2.4, 2.3, -3.6, 4, 1.2, 0.3, '#ddd3bd'); k.rubble(6.4, 2.4, 2.6, 14, '#a3a092'); k.box(-8, 0.1, 5.4, 2, 1.3, 1.8, '#a3a092'); k.box(-4.4, 0.1, 5.4, 2, 0.7, 1.8, sd); for (const [x, z, q] of [[-8.8, -6, 1.9], [8, -6.4, 2], [4.6, 5.8, 1.2], [-1.4, 3.4, 1.4], [9, 4.6, 1.4]]) k.bush(x, z, q); k.fir(8.6, -2, 1.1); k.fir(-9.4, 0.6, 1); k.bush(0, -2, 1.2, 2.2); out.h = 6; return; }
  /* moat with a wooden bridge */
  const moat = (r) => plotOutline({ w: 20.6, d: 17.4, rf: 4, rb: 3.4 }, r).map(([x, z]) => [x, z - 0.9]); if (s >= 3) { k.ao = false; const j = k.jitter; k.jitter = 0; k.glow = 0.18; k.sway = -0.04; bandOn(k, moat(0), moat(2.3), 0.17, C.water); k.sway = 0; k.glow = 0; k.jitter = j; k.ao = true; const o = moat(-0.15), q = moat(2.4); rim(k, [...o, o[0]], 0.08, 0.34, 0.4, st); rim(k, [...q, q[0]], 0.08, 0.6, 0.5, sd); }
  const b = s >= 4 ? [13, 10.4, 3] : [11.4, 9.4, 2.4], zc = -2.2; mansard(k, 0, 0.1, zc, b[0], b[1], b[2], b[2] * 0.42, st, s >= 4 ? '#dddacd' : '#c9c5b8'); stones(b[0], b[1], b[2], zc); let y = b[2] + 0.1;
  /* keep */
  const tiers = [0, 0, 1, 2, 3, 4][s]; let w = s >= 4 ? 9.2 : 7.6, d = s >= 4 ? 6.8 : 5.8;
  for (let i = 0; i < tiers; i++) {
    const h = i ? 1.55 : 1.9; k.box(0, y, zc, w, h, d, W); k.box(0, y, zc, w + 0.1, h * 0.36, d + 0.1, s >= 5 ? '#33414f' : KY.woodD); for (const [ry, L, D] of [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, y, zc, ry, () => { const n = Math.round(L / 1.2); for (let j = 0; j < n; j++) { const x = -L / 2 + (j + 0.5) * L / n; k.lit(s >= 4 && (j + i) % 2 ? 0.5 : 0, () => k.box(x, h * 0.46, D / 2 + 0.03, 0.5, h * 0.3, 0.07, s >= 4 && (j + i) % 2 ? '#ffd98a' : '#4d4a4a')); k.box(x, h * 0.46, D / 2 + 0.07, 0.07, h * 0.3, 0.05, W); } });
    y += h; const last = i === tiers - 1; k.jroof(0, y, zc, w + 2.2, d + 2.2, last ? 1.7 : 0.85, roof, { trim: g, ridge: last ? w * 0.36 : w * 0.34, under: W, up: 0.4, tip: s >= 5 ? C.gold : undefined });
    if (!last && s >= 3) for (const f of [1, -1]) { k.gable(0, y + 0.2, zc + f * (d / 2 + 0.45), i % 2 ? 2 : 2.8, 1, 0.7, W); for (const e of [-1, 1]) { const hw = i % 2 ? 1 : 1.4; k.beam([e * (hw + 0.25), y + 0.12, zc + f * (d / 2 + 0.85)], [0, y + 1.34, zc + f * (d / 2 + 0.85)], 0.2, g, 0.5); } k.lit(s >= 5 ? 0.3 : 0, () => k.ball(0, y + 0.6, zc + f * (d / 2 + 0.84), 0.16, s >= 4 ? C.gold : g, { detail: 0 })); }
    if (last && s >= 4) for (const e of [-1, 1]) k.at(e * (w * 0.36), y + 1.7, zc, 0, () => { k.box(0, 0, 0, 0.3, 0.6, 0.24, C.gold, { rz: e * 0.5 }); k.box(e * -0.3, 0.5, 0, 0.18, 0.6, 0.2, C.gold, { rz: e * -0.5 }); }); y += last ? 1.7 : 0.72; w -= 1.5; d -= 1.15;
  }
  out.h = y + 1.6;
  /* gatehouse at the front */
  const gz = 7.7; for (const e of [-1, 1]) { k.box(e * 2, 0.1, gz, 0.5, 2.5, 0.5, KY.woodD); k.box(e * 5.2, 0.1, gz, 5.6, 0.7, 0.9, st); k.box(e * 5.2, 0.8, gz, 5.5, 1.1, 0.6, W); k.gable(e * 5.2, 1.9, gz, 1.5, 0.6, 5.8, roof, { ry: Math.PI / 2 }); } k.box(0, 2.3, gz, 5, 0.35, 0.7, KY.woodD); k.jroof(0, 2.7, gz, 6.4, 2.7, 1.3, roof, { trim: g, under: KY.woodD, tip: s >= 5 ? C.gold : undefined }); for (const e of [-1, 1]) k.box(e * 1.35, 0.1, gz - 0.5, 0.9, 2, 0.12, KY.wood, { ry: e * 0.7 });
  if (s >= 3) { k.box(0, 0.3, 5.4, 2.2, 0.2, 4, '#b98a5c'); for (const e of [-1, 1]) k.rail(e * 1.1, 3.6, e * 1.1, 7.2, 0.4, 0.5, KY.red, { gap: 0.9, post: 0.1, cap: 0.1, capW: 0.14 }); }
  for (const [x, z, f] of [[-10.6, 7, 0], [10.6, 7, 1], [-10.9, -7.4, 1], [10.9, -7.4, 0]]) f ? pine(k, x, z, 1) : k.blossom(x, z, 0.95); if (s === 2) { k.box(6.8, 0.1, -1, 0.12, 6, 0.12, KY.wood); k.box(6.8, 0.1, -4, 0.12, 6, 0.12, KY.wood); for (const q of [2.6, 4.6]) k.box(6.6, q, -2.5, 0.8, 0.1, 3.6, '#b98a5c'); return; }
  if (s >= 4) { /* corner turrets on their own stone bases */ for (const e of [-1, 1]) { mansard(k, e * 8.1, 0.1, 4.2, 3.6, 3.4, 1.6, 0.5, st, '#dddacd'); hall(k, e * 8.1, 4.2, 2.3, 2.1, 1.3, { y: 1.6, roof, trim: g, rh: 1.1, over: 1.4, post: KY.woodD, base: st, lit: 0.4, tip: s >= 5 ? C.gold : undefined }); } for (const e of [-1, 1]) { stoneLantern(k, e * 3.4, 9.4, 0.95); k.flag(e * 4.6, 0.1, 9.2, 3.4, s >= 5 ? C.gold : KY.red, { w: 0.7, fh: 1.4 }); k.flag(e * 6.2, 0.1, 9, 3.4, s >= 5 ? KY.red : '#ffffff', { w: 0.7, fh: 1.4 }); } }
  if (s >= 5) { for (const e of [-1, 1]) { k.blossom(e * 5.2, -8.6, 0.9, 0.6); brazier(k, e * 2.3, 9.8, out); k.lantern(e * 2, 2, gz + 0.5, 0.26); } k.box(0, 0.13, 9.3, 1.9, 0.05, 2.2, KY.red); k.lit(0.25, () => k.cyl(0, 3.4, gz + 1.15, 0.36, 0.36, 0.1, 10, C.gold, { rx: Math.PI / 2 })); }
}

const KYOTO_SITES = onLadder([
  { id: 'inari', name: 'Torii Gates', the: 'the Torii Gates', build: buildInari, x: 43, z: 48.5, w: 15, d: 16, ry: 0, gate: [0, 8], q: [0, 1], exit: 4.2, road: 'inari', glow: '#ff7c4c', guideName: 'Yuki', fact: 'Ten thousand gates, give or take a fox.',
    spot: (s, r) => { if (r() < 0.6) { const t = 0.06 + r() * 0.72, [x, z] = INARI.path(t); return [x + (r() - 0.5) * 0.7, INARI.y(x, z) + 0.06, z]; } return [(r() - 0.5) * 8, 0.14, 4.2 + r() * 2.4]; }, look: [0, -4], tall: 2.9 },
  { id: 'zen', name: 'Zen Garden', the: 'the Zen Garden', build: buildZen, x: -46, z: 16.5, w: 18, d: 13, ry: 0, gate: [0, 6.5], q: [0, 1], exit: 4.2, road: 'zen', glow: '#ffe0b8', hours: [6, 21], guideName: 'Haruto', fact: 'Fifteen rocks. You can only ever see fourteen.',
    spot: (s, r) => s === 1 ? [(r() - 0.5) * 11, 0.14, 2.4 + r() * 2.4] : [(r() - 0.5) * 12.5, 0.14, 4.7 + r() * 0.9], look: [0, 0] },
  { id: 'kinkaku', name: 'Golden Pavilion', the: 'the Golden Pavilion', build: buildKinkaku, x: -44.5, z: -47.8, w: 22, d: 18, ry: 0, gate: [0, 9], q: [0, 1], exit: 4, road: 'kinkaku', glow: '#ffc540', hours: [7, 23], guideName: 'Sakura', fact: 'Real gold leaf, thinner than a breath.',
    spot: (s, r) => [(r() - 0.5) * 11, 0.14, 7 + r() * 1.2], look: [0, -2] },
  { id: 'pagoda', name: 'Five-Storey Pagoda', the: 'the Five-Storey Pagoda', build: buildPagoda, x: 68.5, z: 19.4, w: 14, d: 14, ry: 0, gate: [0, 7], q: [0, 1], exit: 4.4, road: 'pagoda', glow: '#ffa066', guideName: 'Ren', fact: 'It sways in an earthquake, and that saves it.',
    spot: (s, r) => [(r() - 0.5) * 7.5, 0.14, 4.6 + r() * 1.4], look: [0, 0] },
  { id: 'castle', name: 'Nijo Castle', the: 'Nijo Castle', build: buildCastle, x: -46.5, z: -13.6, w: 24, d: 22, ry: 0, gate: [0, 11], q: [0, 1], exit: 4.6, road: 'castle', glow: '#fff0d4', guideName: 'Aoi', fact: 'The floors chirp, so no ninja gets past.',
    spot: (s, r) => [(r() - 0.5) * 12, 0.14, 8.7 + r() * 1.3], look: [0, 0] }
]);

/* How high the town lies, see PARIS_HILLS: Higashiyama along the whole east, and the hills behind the Golden Pavilion. */
const KYOTO_HILLS = [[84, -14, 28, 66, 0, 9], [-72, -62, 48, 32, 0, 7], [48, 74, 40, 24, 0, 5]];
/* The streets are those of OpenStreetMap, much simplified: the chessboard of the old capital between Nishioji and the Kamo, Shijo from end to end up to
   the steps of Gion, both banks of the river, Higashioji at the foot of the eastern hills. */
function kyotoPlan() {
  const river = { x: 18, amp: 12, freq: 0.02, phase: 88.5, half: 4.2, level: -1.5 }, { bridges, end } = riverPoints(river, [-30, 6, 33]), P = { x: 54, z: 5, r: 7.5 }, G = (d) => ringPoint(d, 88, 78);
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 4.15 * Math.hypot(1, L(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1);
  return {
    map: { x: 0, z: 0, a: 88, b: 78, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[19.5, 5.4, 0.12], [-12, 9.2, 0.09]], park: [6.5, -12.5], hills: KYOTO_HILLS, balloons: [[70, 26, 20], [-60, 24, 8], [2, 24, -58]],
    nodes: {
      gateN: [-9, -78], gateQn: [W(-77)[0], -77], gateQe: [E(-77)[0], -77], gateNE: G(-40), gateE: G(2), gateSE: G(66), gateQs: [E(77)[0], 77], gateS: [W(77)[0], 77], gateSW: G(152), gateW: G(178), gateNW: G(-141),
      gE: ringAt(P, -6), gN: ringAt(P, -88), gW: ringAt(P, 180), gS: ringAt(P, 88),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1),
      nk: [-63, -57], kk: [-9, -64], rk: W(-62), ni: [-66, -30], kinkaku: [-46, -30.5], hi: [-28, -30], ki: [-8.5, -30], ns: [-67, 6], castle: [-46, 6.4], hs: [-27.5, 6], ks: [-8, 6],
      ng: [-66, 32], zen: [-46, 32.4], hg: [-27, 32], kg: [-7.5, 32.4], airport: [-50, 55], termini: [-8, 50.5], rj: W(51),
      higashi: [51, -33], shira: [71, -34], keage: [73, 3], gojo: [54.5, 34.5], pagoda: [67, 34], fushimi: [70, 50], inari: [42, 65], sj: E(63)
    },
    streets: [
      { name: 'Kitaoji-dori', pave: 9, pts: ['nk', [-46, -65], [-26, -66], 'kk', 'rk'] },
      { name: 'Imadegawa-dori', rank: 1, pave: 9, pts: ['ni', 'kinkaku', 'hi', 'ki', 'bW1'] },
      { name: 'Shijo-dori', rank: 1, pave: 10, pts: ['gateW', 'ns', 'castle', 'hs', 'ks', 'bW2'] },
      { name: 'Gion', rank: 1, pave: 10, pts: ['bE2', 'gW'] },
      { name: 'Gojo-dori', rank: 1, pave: 9, pts: ['ng', 'zen', 'hg', 'kg', 'bW3'] },
      { name: 'Kujo-dori', pave: 9, pts: ['airport', [-39, 54.6], [-27, 52], 'termini', 'rj'] },
      { name: 'Nishioji-dori', rank: 1, pave: 9, pts: ['gateNW', 'nk', [-65.5, -44], 'ni', [-67.5, -12], 'ns', [-67.5, 19], 'ng', [-64, 45], [-59, 52], 'airport'] },
      { name: 'Horikawa-dori', pave: 9, pts: ['hi', [-28.6, -12], 'hs', [-27.2, 19], 'hg'] },
      { name: 'Karasuma-dori', rank: 1, pave: 9, pts: ['gateN', 'kk', [-9.4, -47], 'ki', [-8, -12], 'ks', [-7.6, 19], 'kg', [-8, 42], 'termini'] },
      { name: 'Kawaramachi-dori', rank: 1, pave: 9, pts: ['gateQn', 'rk', W(-46), 'bW1', W(-18), W(-6), 'bW2', W(20), 'bW3', W(42), 'rj', 'gateS'] },
      { name: 'Kawabata-dori', pave: 9, pts: ['gateQe', E(-62), E(-46), 'bE1', E(-18), E(-6), 'bE2', E(20), 'bE3', E(48), 'sj', 'gateQs'] },
      { name: 'Imadegawa Higashi', pave: 9, pts: ['bE1', 'higashi', 'shira', 'gateNE'] },
      { name: 'Higashioji-dori', rank: 1, pave: 9, pts: ['higashi', [53.5, -18], 'gN'] },
      { name: 'Higashiyama-dori', rank: 1, pave: 9, pts: ['gS', [53.6, 23], 'gojo'] },
      { name: 'Gojo-zaka', pave: 9, pts: ['bE3', 'gojo', 'pagoda'] },
      { name: 'Fushimi Road', pave: 9, pts: ['inari', [45, 71], 'gateSE'] },
      { name: 'Shirakawa-dori', pave: 9, pts: ['shira', [76.5, -21], [76, -8], 'keage'] },
      { name: 'Sanjo-dori', pave: 9, pts: ['gE', 'keage', 'gateE'] },
      { name: 'Shiokoji-dori', pave: 9, pts: ['pagoda', [68.5, 42], 'fushimi', [60, 61], 'inari', 'sj'] },
      { name: 'Senbon-dori', pave: 9, pts: ['ng', 'gateSW'] },
      { name: 'Imadegawa Bridge', pave: 0, bridge: true, pts: ['bW1', 'bE1'] }, { name: 'Shijo Bridge', pave: 0, bridge: true, pts: ['bW2', 'bE2'] }, { name: 'Gojo Bridge', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Gion Circle', pave: 10, ring: 'piazza', c: P, pts: ['gE', 'gN', 'gW', 'gS'] }
    ],
    /* the Shinkansen: in from Osaka past the airport, over Kujo-dori into the station, across the Kamo and above Shiokoji-dori out to the east */
    viaduct: { stop: [-8, 65.5], foot: 3.1, way: [[-235, 22], [-160, 36], [-100, 50], [-76, 55.5], 'airport', [-39, 54.6], [-30, 58], [-22, 65.5], [-8, 65.5], [12, 65.5], [20, 64], 'sj', 'inari', 'fushimi', [78, 40], [92, 30], [140, 24], [235, 40]], look: { steel: '#b4b6b2', dark: '#8f938f', light: '#d9dad5', brick: '#c3c1b8', deep: '#a5a39a', stone: '#dedcd2', gravel: '#a59f95', wood: '#cfccc2', plain: '#d2d0c8' } },
    entrances: ['gateN', 'gateQn', 'gateQe', 'gateNE', 'gateE', 'gateSE', 'gateQs', 'gateS', 'gateSW', 'gateW', 'gateNW', 'termini', 'airport'],
    bus: ['gW', 'gS', 'gojo', 'bE3', 'bW3', 'kg', 'ks', 'bW2', 'bE2']
  };
}

const KYOTO_WOOD = ['#8a5a3c', '#9c6a44', '#74492f', '#a87850'], NOREN = ['#2f4f8a', '#c8402e', '#5a3d7a', '#2f7a6a'];
/* Kyoto: clear, gentle light, evenings in plum and pink. Same columns as SKY in night.js. */
const KYOTO_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#fff3dc', 3.05, '#c8deff', '#dccbb2', 1.72, '#ffffff', 0, 0]; return { sun: [-0.6, 0.88, 0.62], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffdfbe', 2.6, '#d4e0ff', '#dcbda8', 1.58, '#ffeae0', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd0a0', 3.2, '#d6ccf4', '#e4b4a0', 1.52, '#ffdcd2', 0.45, 0], [18.6, '#ffc49a', 3.1, '#cbbfea', '#dcaca0', 1.42, '#f8d2cc', 0.55, 0.08], [19.5, '#fa809a', 1.35, '#a894e6', '#865a92', 1.14, '#c88cb8', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const KYOTO_SPOTS = [
  /* a raked gravel garden with stones on moss */
  { n: 10, w: 6.2, d: 4.6, gap: 26, make(k) { FLOOR(k, 6.2, 4.6, 0.09, KY.gravel); for (let i = 0; i < 8; i++) k.box(0, 0.09, -1.85 + i * 0.53, 5.5, 0.03, 0.09, '#d6d1c2'); LOW_WALL(k, 6.2, 4.6, '#b9b5a6', 0.24); for (const [x, z, s] of [[-1.5, -0.5, 0.8], [1.2, 0.6, 0.62], [2, -1.1, 0.4]]) { k.cyl(x, 0.08, z, s * 1.35, s * 1.5, 0.12, 9, KY.moss); k.ball(x, 0.3, z, s * 0.75, KY.stoneD, { detail: 0, sy: 1.1 }); k.ball(x + s * 0.7, 0.2, z + 0.2, s * 0.4, KY.stone, { detail: 0 }); } } },
  /* a koi pond */
  { n: 8, w: 5.4, d: 4.6, gap: 28, make(k) { FLOOR(k, 5.4, 4.6, 0.09, KY.moss, true); k.cyl(0, 0.05, 0, 1.75, 1.8, 0.1, 12, KY.stoneD); k.lit(0.1, () => k.cyl(0, 0.12, 0, 1.55, 1.55, 0.06, 12, '#5fc0b4')); for (const [x, z, a, c] of [[-0.5, 0.3, 0.4, '#ff7a3a'], [0.5, -0.4, 2, '#ffffff'], [0.3, 0.7, 1.2, '#ff7a3a']]) k.box(x, 0.18, z, 0.4, 0.03, 0.14, c, { ry: a }); for (let i = 0; i < 9; i++) k.ball(Math.cos(i * 0.7) * 1.75, 0.14, Math.sin(i * 0.7) * 1.75, 0.26 + (i % 3) * 0.07, i % 2 ? KY.stone : KY.stoneD, { detail: 0, sy: 0.7 }); stoneLantern(k, -1.95, -1.55, 0.75, 0.08); k.bush(2, 1.5, 0.75, 0.08, '#f06a9c'); } },
  /* tea in the open: red benches under a red parasol */
  { n: 14, w: 4.8, d: 3.6, gap: 17, make(k) { FLOOR(k, 4.8, 3.6, 0.09, '#cfc9b8'); for (const x of [-1.3, 1.3]) { k.box(x, 0.08, 0.1, 1.5, 0.34, 1.1, KY.wood); k.box(x, 0.42, 0.1, 1.54, 0.06, 1.14, KY.red); k.box(x, 0.48, 0.1, 0.5, 0.1, 0.35, '#fbf6ea'); } k.cyl(0, 0.08, -0.7, 0.06, 0.07, 2.5, 5, KY.woodD); k.cyl(0, 2.1, -0.7, 0, 1.75, 0.55, 12, KY.red); k.cyl(0, 2.06, -0.7, 1.76, 1.76, 0.06, 12, '#fbf6ea'); } },
  /* a wayside shrine behind a small gate */
  { n: 7, w: 3.6, d: 4.4, gap: 34, make(k) { FLOOR(k, 3.6, 4.4, 0.09, '#b9d088', true); k.box(0, 0.05, 0.4, 0.9, 0.08, 3.2, KY.stone); k.torii(0, 1.1, 2, 1.9, KY.red); k.box(0, 0.08, -1.3, 1.3, 0.4, 1.1, KY.stoneD); k.box(0, 0.48, -1.3, 0.9, 0.8, 0.75, KY.wood); k.box(0, 0.62, -0.9, 0.5, 0.5, 0.05, '#fbf6ea'); k.jroof(0, 1.3, -1.3, 1.7, 1.5, 0.6, KY.tile, { up: 0.12 }); for (const x of [-1.2, 1.2]) stoneLantern(k, x, -0.3, 0.62, 0.08); } },
  /* bamboo behind a fence */
  { n: 12, w: 4.6, d: 2.6, gap: 17, tall: true, make(k, r) { FLOOR(k, 4.6, 2.6, 0.1, '#a9c878', true); for (const x of [-1.4, 0, 1.4]) k.bamboo(x, -0.2, 0.62 + r() * 0.12, 0.08); k.rail(-2.1, 1, 2.1, 1, 0.05, 0.55, '#c9a869', { gap: 0.5, post: 0.09, cap: 0.08, capW: 0.1 }); } },
  /* clipped rows of tea */
  { n: 14, w: 5, d: 4, gap: 15, make(k) { FLOOR(k, 5, 4, 0.1, '#8f7a58'); for (let i = 0; i < 4; i++) { k.box(0, 0.08, -1.35 + i * 0.9, 4.4, 0.42, 0.52, i % 2 ? '#5f9f4c' : '#6cab54'); k.box(0, 0.5, -1.35 + i * 0.9, 4.2, 0.12, 0.34, '#7fbb60'); } } },
  SPOT.market(8, 28, ['#2f4f8a', '#c8402e', '#5a3d7a'], ['#ff9a4a', '#7db84c', '#f0a0b8', '#e8dcc0']),
  SPOT.tree(38, 7.5, KY.stone, (k, r) => { const q = r(); q < 0.45 ? k.blossom(0, 0, 0.8, 0.3) : q < 0.7 ? maple(k, 0, 0, 0.8, 0.3) : pine(k, 0, 0, 0.8, 0.3); }, [C.pink, '#ffffff', '#e8dcf2']),
  SPOT.bed(32, 8, KY.stone, [C.pink, '#ffffff', '#c9b0e8'], (k, r) => { if (r() < 0.55) { k.cyl(0, 0.02, 0, 1, 1.05, 0.12, 9, KY.moss); stoneLantern(k, 0, 0, 0.75, 0.12); k.ball(0.75, 0.15, 0.3, 0.28, KY.stoneD, { detail: 0 }); } else { k.bench(0, 0, 0, 0.05); k.ball(1.15, 0.2, 0, 0.34, '#5f9f4c', { detail: 1 }); } })
];
const KYOTO_ROOFS = ['#62718a', '#74829a', '#6a7c7c', '#83786e', '#566379', '#8a939f'];
/* Town houses side by side as in Gion, see blocks.js; between them wayside shrines, small gardens, and yards with a lantern, bamboo, moss or a pine */
const KYOTO_BLOCKS = {
  eaves: 1.0, walls: ['#f3ecdc'], base: KYOTO_WOOD, roofs: [[KYOTO_ROOFS[0], KYOTO_ROOFS[1]]], shutters: KYOTO_WOOD, cloth: NOREN, mansard: true, floors: [1, 2, 2, 2], flat: 0, court: '#cfcabb', build: (...a) => inRow(kyotoHouse)(...a),
  shrine: [7, 8.4, 34, (k, n) => {
    FLOOR(k, 7, 8.4, 0.12, KY.moss, true); k.box(0, 0.08, 1.4, 1.5, 0.08, 5.2, KY.stone); k.torii(0, 3.1, 3, 2.9, KY.red, { y: 0.1 }); for (const e of [-1, 1]) stoneLantern(k, e * 1.4, 1.4, 0.8); hall(k, 0, -1.9, 3.4, 2.6, 1.7, { y: 0.1, rh: 1.3, over: 1.35, lit: 0.4 });
    n % 2 ? maple(k, 2.5, 0.6, 0.75) : k.blossom(2.5, 0.6, 0.75); pine(k, -2.5, 0.2, 0.7);
  }],
  square: (k, n) => {
    FLOOR(k, 8.2, 7.7, 0.1, '#cfcabb'); k.cyl(0, 0.08, 0, 2.5, 2.6, 0.12, 12, KY.moss); n % 2 ? k.blossom(0, 0, 1.15, 0.15) : maple(k, 0, 0, 1.15, 0.15); for (const [x, z, q] of [[1.5, 0.9, 0.5], [-1.4, 1.1, 0.36], [1, -1.4, 0.4]]) k.ball(x, 0.24, z, q, KY.stoneD, { detail: 0, sy: 0.7 });
    stoneLantern(k, -1.6, -0.7, 0.9, 0.15); for (const e of [-1, 1]) k.bench(e * 3.2, 0, -e * Math.PI / 2, 0.08); for (const [x, z] of [[-3.2, -2.8], [3.2, -2.8]]) k.bamboo(x, z, 0.7, 0.05);
  },
  yard(k, t, R) {
    k.cyl(0, 0.02, 0, 1.9, 2, 0.07, 9, t % 2 ? KY.gravel : KY.moss);
    if (t === 0) { stoneLantern(k, 0.5, -0.3, 0.8, 0.08); k.ball(-0.7, 0.15, 0.5, 0.42, KY.stoneD, { detail: 0, sy: 0.7 }); k.bush(-0.6, -0.8, 0.7, 0.05); }
    else if (t === 1) { k.bamboo(0, -0.7, 0.8, 0.06); k.cyl(0.3, 0.08, 0.6, 0.45, 0.4, 0.4, 8, KY.stone); k.cyl(0.3, 0.46, 0.6, 0.34, 0.34, 0.04, 8, '#63bcab'); }
    else if (t === 2) R() < 0.5 ? pine(k, 0, 0, 0.8, 0.06) : k.blossom(0, 0, 0.75, 0.06);
    else { for (const r of [1.6, 1.15]) for (let i = 0; i < 9; i++) { const a = i * 0.698; k.box(Math.cos(a) * r, 0.09, Math.sin(a) * r, 0.08, 0.02, r * 0.7, '#d6d1c2', { ry: -a }); } for (const [x, z, q] of [[0, 0, 0.55], [0.7, 0.35, 0.3]]) k.ball(x, 0.2, z, q, KY.stoneD, { detail: 0, sy: 0.85 }); }
  }
};
/* The car park: dark timber, white plaster and curved tiles, a roofed gate over the ramp, a small garden with stone lanterns. See buildCarPark(). */
const KYOTO_CAR_PARK = {
  tall: [2.4, 2.6, 4, 4.1, 4.2, 5.7, 5.8], pave: '#bfbbae', tar: '#797b7d', stone: KY.stone, stoneD: '#96948a', trim: '#cfccc0', iron: '#3a3130', ticket: KY.woodD, flower: '#ea9db6', pot: '#4f6f8f', car: '#f3efe6',
  mouth(k, s, L, X, Rr, z0, z1) {
    const h = 2.25, m = (z0 + z1) / 2, w = Rr - L + 0.7; for (const x of [L, X, Rr]) for (const z of [z0, z1]) k.box(x, 0.63, z, 0.17, h - 0.63, 0.17, KY.woodD); for (const z of [z0, z1]) k.box(X, h - 0.12, z, w - 0.2, 0.16, 0.14, KY.woodD);
    k.at(X, 0, m, 0, () => pitched(k, boxPlan(w, 1.2), w, 1.2, h + 0.08, 0.55, { color: KY.tile, edge: '#4a5163', ridge: KY.tileD, ridgeW: 0.2, over: 0.35, ends: [0.2, 0.2], curve: true, wall: '#f3ecdc', thick: 0.1 }));
    if (s >= 4) for (const x of [X - PARK.half / 2, X + PARK.half / 2]) k.lantern(x, h - 0.42, z1 + 0.12, 0.17);
  },
  house(k, s, w, d, h, tall) {
    const B = boxPlan(w, d), F = sidesOf(k, B), wood = '#7a4f35', dark = shadeHex(wood, 0.72), white = '#f3ecdc', edge = '#4a5163', low = 1.7; k.box(0, 0, 0, w + 0.3, 0.12, d + 0.2, KY.stone);
    for (const n in F) {
      const V = F[n], l = V.len, front = n === 'front'; V.wall(l / 2, 0.1, h, l, 0, white); V.pane(PANE.boards, l / 2, 0.1, front ? low : 0.95, l, 0.02, wood); if (tall) V.pane(PANE.beams, l / 2, low + 0.1, h, l, 0.03, wood);
      if (!front) for (const t of [0.28, 0.72]) V.window(l * t, 1, 1.6, 0.75, dark, PANE.paper); else for (const t of [l / 2 - 1.1, l / 2 + 1.1]) k.lit(dusk(0.02, 0.5), () => V.pane(PANE.paper, t, 0.42, 1.45, 0.72, 0.05, dark));
      if (tall) for (const t of front ? [0.27, 0.73] : [0.5]) k.lit(dusk(), () => V.pane(PANE.paper, l * t, 2.5, 3.3, 1.15, 0.07, dark));
    }
    const V = F.front, t = w / 2; k.lit(-0.3, () => V.pane(PANE.paper, t, 0.12, 1.65, 1.25, 0.05, dark)); for (const e of [-1, 0, 1]) V.wall(t + e * 0.42, 1.05, 1.62, 0.39, 0.15, '#2f4f8a'); V.wall(t, 1.22, 1.44, 0.22, 0.16, '#fbf6ea');
    if (tall) { const y = low + 0.3, a = V.at(-0.15, y - 0.26, 0.62), b = V.at(w + 0.15, y - 0.26, 0.62), c = V.at(w + 0.15, y + 0.14, 0), e = V.at(-0.15, y + 0.14, 0); roofOf(k, PANE.tiles, [a, b, c, e], KY.tile); V.wall(t, y - 0.37, y - 0.26, w + 0.3, 0.62, edge); }
    pitched(k, B, w, d, h, 0.95, { color: KY.tile, edge, ridge: KY.tileD, ridgeW: 0.24, over: 0.5, ends: [0.4, 0.4], hip: [0, 0], curve: true, wall: wood, gable: PANE.beams, thick: 0.12 });
    if (s >= 2) for (const e of [-1, 1]) k.lantern(e * 0.85, 1.5, d / 2 + 0.36, 0.14);
  },
  first(k, x, z) { k.bush(x, z, 0.5, 0.1, KY.moss); },
  garden(k, s) {
    k.at(0.2, 0.1, -1.2, Math.PI / 2, () => { k.box(0, 0.3, 0, 1.5, 0.1, 0.5, KY.wood); for (const e of [-0.6, 0.6]) k.box(e, 0, 0, 0.12, 0.32, 0.42, KY.woodD); });
    k.slab([[-0.6, -4], [5, -4], [5.2, -3.2], [4.3, -2.3], [2.4, -2.6], [0.6, -2.2], [-0.7, -2.7]], 0.15, 0.05, KY.gravel, KY.stone); maple(k, 0.6, -3.2, 0.72, 0.14); pine(k, 4, -3.2, 0.72, 0.14); stoneLantern(k, 2.3, -3.2, 0.8, 0.14); for (const [x, z, r] of [[1.5, -3.6, 0.3], [2.9, -2.95, 0.22], [3.2, -3.7, 0.26]]) k.ball(x, 0.2, z, r, KY.stoneD, { detail: 0, sy: 0.7 });
    potted(k, 7.3, 0.1, -0.6, 1.5, '#5f9f4c', this.pot); if (s >= 4) { k.bamboo(7.2, -3.4, 0.72, 0.1); potted(k, 7.3, 0.1, 0.5, 1.3, '#ea9db6', this.pot); }
  },
  /* a stone basin, filled from a bamboo pipe */
  water(k) { k.cyl(0, 0, 0, 0.5, 0.58, 0.5, 7, KY.stone); k.lit(0.1, () => k.cyl(0, 0.5, 0, 0.36, 0.36, 0.03, 7, C.water)); k.cyl(-0.72, 0, 0, 0.06, 0.07, 1.05, 6, '#8ccf5a'); k.beam([-0.76, 0.98, 0], [-0.1, 0.8, 0], 0.09, '#6db548'); for (const [x, z, r] of [[0.7, 0.3, 0.24], [-0.4, 0.62, 0.2], [0.45, -0.6, 0.22]]) k.ball(x, 0.08, z, r, KY.stoneD, { detail: 0, sy: 0.7 }); }
};

const KYOTO_THEME = {
  carPark: KYOTO_CAR_PARK,
  blocks: KYOTO_BLOCKS,
  /* a cherry tree for a street: thin trunk, a light cloud of blossom */
  alley(k) {
    k.cyl(0, 0.05, 0, 0.08, 0.14, 1.7, 5, '#6b4a3a', { rz: 0.04 }); k.cyl(0.08, 1.5, 0, 0.04, 0.06, 0.8, 4, '#6b4a3a', { rz: -0.7 }); k.cyl(-0.06, 1.5, 0, 0.04, 0.06, 0.8, 4, '#6b4a3a', { rz: 0.7 });
    k.wave(0.03, () => { k.ball(0, 2.45, 0, 0.95, '#f3b6c8', { sy: 0.8 }); k.ball(0.48, 2.2, 0.22, 0.6, '#ea9db6', { detail: 0 }); k.ball(-0.42, 2.75, -0.2, 0.58, '#fbd3de', { detail: 0 }); });
  },
  calm: { trim: '#f4f1e8', square: '#b9b4a6' }, spots: KYOTO_SPOTS, water: ['#48a394', '#54afa0', '#63bcab', '#aadfd0', '#ecf9f3'],
  grass: '#8fc75c', blobs: ['#a0d46c', '#7db84f'], pave: '#d4d0c2', stones: ['#e6e3d8', '#bfbbac', '#dcd8cb'], walk: '#e6e3d8', slabs: ['#d2cec0', '#f3f1ea'], kerb: '#a5a294', tar: '#878994', setts: ['#7d7f8b', '#94969f'], bank: '#b5b2a4', wall: '#d9d6ca', flowers: [C.pink, '#ffd6e5', '#ffffff', KY.red],
  floors: (R, town) => R() < (town ? 0.7 : 0.4) ? 2 : 1, houseMax: 98,
  house: (...a) => kyotoHouse(...a),
  gate: (k) => { k.torii(0, 0, 11.4, 7.4, KY.red, { plate: '#3a2f3a' }); },
  rail(k, d, len) { k.rail(-len / 2, d * 3.2, len / 2, d * 3.2, 0.06, 0.55, KY.red, { gap: 0.9, post: 0.14, cap: 0.13, capW: 0.2 }); for (const x of [-len / 2, -len / 6, len / 6, len / 2]) { k.cyl(x, 0.06, d * 3.2, 0.14, 0.14, 0.85, 6, KY.redD); k.ball(x, 1.05, d * 3.2, 0.17, C.gold, { detail: 0, sy: 1.2 }); } },
  bridge(k, n, len) { for (const d of [-1, 1]) for (const e of [-1, 1]) stoneLantern(k, e * bridgeEnd(n, e, d), d * 3.27, 0.8, 1.04); },
  centre(k) { k.cyl(0, 0.55, 0, 1.2, 1.4, 0.5, 8, KY.moss); k.ball(0.8, 0.95, 0.4, 0.5, KY.stoneD, { detail: 0 }); k.at(0, 0.95, 0, 0, () => { k.beam([0, 0, 0], [0.2, 1.7, 0], 0.42, '#6b4436'); k.beam([0.2, 1.6, 0], [1.2, 2.9, 0.3], 0.22, '#6b4436'); k.beam([0.2, 1.6, 0], [-1, 2.8, -0.2], 0.22, '#6b4436'); k.wave(0.03, () => { for (const [x, y, z, r] of [[0, 3.6, 0, 1.6], [1.4, 3, 0.4, 1.15], [-1.3, 2.9, -0.3, 1.2], [0.2, 3, 1.2, 1], [0, 3, -1.2, 1], [0.1, 4.5, 0, 1.05]]) k.ball(x, y, z, r, y > 3.2 ? '#ffd0e0' : '#ffa9c8', { sy: 0.72 }); }); }); },
  pavilion(k) { hall(k, 0, 0, 1.9, 1.7, 1.2, { y: 0.4, rh: 1.1, over: 1.4, lit: 0.4 }); },
  parkTree: (k, x, z, i, s) => i % 4 === 0 ? maple(k, x, z, s * 1.1) : i % 4 === 2 ? pine(k, x, z, s * 1.1) : k.blossom(x, z, s * 1.05),
  tree(k, x, z, q, s) { if (q < 0.34) k.blossom(x, z, s); else if (q < 0.52) maple(k, x, z, s); else if (q < 0.66) pine(k, x, z, s * 1.1); else if (q < 0.78) k.fir(x, z, s); else if (q < 0.88) k.bamboo(x, z, s * 0.9); else k.bush(x, z, s * 1.2, 0.02, q > 0.94 ? '#f06a9c' : null); },
  lamp(k, x, z) { k.cyl(x, 0.1, z, 0.05, 0.07, 2, 5, KY.woodD); k.box(x, 2.05, z, 0.5, 0.08, 0.5, KY.woodD); k.lit(0.7, () => k.box(x, 1.5, z, 0.36, 0.55, 0.36, '#ffe3a0')); k.mark(x, 1.8, z); k.cyl(x, 2.12, z, 0.05, 0.4, 0.22, 4, KY.red, { ry: 0.785 }); },
  boat: boKyoto,
  land: {
    haze: '#dcebe6', hill: 14, peak: 34, seed: 53, road: '#b9b4a2', shore: '#c8c2a8', woods: 0.36, snow: 25,
    ground: ['#8fc75c', '#a2d46b', '#7db84f', '#95cc60', '#86c056'], high: ['#5f9f5c', '#6fae66', '#83a58c'], bird: '#ffffff',
    /* one great snow-capped cone on the horizon */
    shape(h, x, z) { const r = Math.hypot(x + 126, z + 66); return Math.max(h * smooth(20, 60, r), 36 * Math.max(0, 1 - r / 46) ** 1.45 + (r < 46 ? 0 : -1)); },
    lakes: [[38, -116, 12]],
    fields: [['#a9d860', '#7cc6e0', 'paddy'], ['#4f9a4a', '#8fb85a', 'vine'], ['#bfe070', '#86cbe2', 'paddy'], ['#5aa653', '#9cc25f', 'low']], fieldCount: 34,
    trees: [[7, (k) => k.fir(0, 0, 1.5, 0)], [3, (k) => k.tree(0, 0, 1.35, 0)], [2, (k) => k.blossom(0, 0, 1.35, 0)], [1.6, (k) => maple(k, 0, 0, 1.35, 0)], [1, (k) => k.bamboo(0, 0, 1.2, 0)]], treeCount: 1050,
    treeAt(x, y, z, wood, R) { if (Math.hypot(x + 126, z + 66) < 34) return y < 12 ? 0 : undefined; const q = R(); return y > 7 ? (q < 0.8 ? 0 : 1) : q < 0.34 ? 0 : q < 0.55 ? 1 : q < 0.76 ? 2 : q < 0.92 ? 3 : 4; }, avenue: 2,
    farm(k, R, i) { const w = 3.6 + R(); k.box(0, -0.6, 0, w, 2.2, 3, KY.plaster); k.box(0, 0, 0, w + 0.06, 0.8, 3.06, KY.wood); for (const x of [-w / 2, 0, w / 2]) k.box(x, 0, 1.53, 0.16, 1.6, 0.1, KY.woodD); k.lit(dusk(), () => k.box(w * 0.25, 0.2, 1.54, 0.9, 1.1, 0.06, '#fffdf4')); k.jroof(0, 1.6, 0, w + 1.5, 4.5, 2.2, i % 3 ? '#b3925c' : KY.tile, { trim: '#8a6c40', up: 0.1 }); },
    extras(L) {
      const k = L.k;
      for (let i = 0; i < 3; i++) { const p = L.spot(1.08, 1.8, 5); if (p) k.at(p[0], p[1] - 0.4, p[2], 0.6 + i, () => { let y = 0; for (let j = 0; j < 3 + i % 2 * 2; j++) { const w = 3.2 - j * 0.35; k.box(0, y - (j ? 0 : 1), 0, w, 1.1 + (j ? 0 : 1), w, KY.plaster); for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(a * w / 2, y, b * w / 2, 0.18, 1.1, 0.18, KY.red); k.jroof(0, y + 1.1, 0, w + 1.9, w + 1.9, 0.9, KY.tile, { ridge: 0.2 }); y += 1.75; } k.cyl(0, y, 0, 0.05, 0.09, 1.8, 5, C.gold); }, 1.3); }
      for (let i = 0; i < 5; i++) { const p = L.spot(1.04, 1.7, 3, 3); if (p) k.torii(p[0], p[2], 4.4, 4, KY.red, { y: p[1] - 0.2, ry: 0.5 + i }); }
      for (let i = 0; i < 4; i++) { const p = L.spot(1.04, 1.5, 4, 3); if (p) for (let j = 0; j < 5; j++) { const x = p[0] + Math.cos(j * 1.3) * 2.2, z = p[2] + Math.sin(j * 1.3) * 2.2; k.blossom(x, z, 1 + (j % 3) * 0.15, L.y(x, z) - 0.1, j % 2 ? '#ffb3cf' : '#ffc6da'); } }
    }
  }
};

CITIES.push((() => {
  const projects = makeProjects({ gelato: ['Mochi stands', 'Soft rice cakes by every queue.'], lights: ['Lanterns and tea houses', 'Matcha under paper lanterns.'], vespa: ['Scooter hire', 'Scooters hum down the old lanes.'], boats: ['River boats', 'Lantern boats drift past the blossoms.'], balloon: ['Balloon rides', 'Float above the temple roofs.'] });
  const goals = makeGoals(KYOTO_SITES, projects, 'the shogun', 'Imperial');
  return {
    id: 'kyoto', light: KYOTO_LIGHT, name: 'Kyoto', country: 'Japan', lat: 35, lon: 135.8, stars: 28, hero: 'castle', tagline: 'Raking the gravel', text: 'Temples and blossoms under a snowy peak.', stages: ['Overgrown', 'Repaired', 'Restored', 'Grand', 'Imperial'], landmarks: KYOTO_SITES, projects, quests: goals, plan: kyotoPlan, theme: KYOTO_THEME,
    traffic: { cinque: 13, berlina: 11, taxi: 7, van: 7, ape: 3, vespa: 5, bus: 1 },
    guideLines: ['This way, please!', 'Shoes off, please!', 'Follow the flag!', 'Matcha after this.', 'Any questions?', 'Quiet in the garden!', 'Mind the step!'], touristLines: ['Sugoi!', 'Wow!', 'Selfie time!', 'My feet...', 'So peaceful!', 'Ramen next?', 'Konnichiwa!', 'Photo, please?'],
    vip: { name: 'the shogun', cap: 'The shogun', from: ['gateN', 'gateNE', 'gateNW'], to: ['gateS', 'gateSE', 'airport'], mid: ['gN', 'inari', 'bE1'],
      model(k) { k.box(0, -0.42, 0, 0.62, 0.5, 0.46, '#2f3f6e', { taper: 0.82 }); k.box(0, 0.02, 0, 0.5, 0.44, 0.34, KY.red); k.box(0, 0.1, 0.18, 0.3, 0.3, 0.03, C.gold); for (const d of [-1, 1]) k.box(d * 0.36, 0.2, 0, 0.28, 0.26, 0.42, C.goldDark, { rz: d * -0.25 }); k.dome(0, 0.72, 0, 0.3, 0.26, 8, '#2b2f3d'); k.cyl(0, 0.7, 0, 0.34, 0.42, 0.12, 8, '#2b2f3d'); for (const d of [-1, 1]) k.box(d * 0.2, 0.82, 0.2, 0.07, 0.5, 0.05, C.gold, { rz: d * -0.5 }); k.ball(0, 0.86, 0.26, 0.08, KY.red, { detail: 0 }); } }
  };
})());
