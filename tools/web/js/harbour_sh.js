/* The harbour of Shanghai: what lies moored along the quays. One model of its own (outer_harbour), made by exportOuter() in tools/export.js. It stands still, so it is part of the picture of the resting town.
   The boats that sail (scripts/extras.gd) keep to 2.7 m on both sides of the middle: everything here stays 4 m or more away from it. */
const HB = { tarp: ['#2f7a66', '#c8402e', '#2f6fae', '#d9a03a', '#6a7f92'], hull: [['#3f2a1e', '#d9a441', '#7a4a2e', '#4a2c1e'], ['#1f4a5f', '#f1ead8', '#2f7f9a', '#1c3f50'], ['#7a2a22', '#f1ead8', '#b8443a', '#5f201a'], ['#24563f', '#e8d9a8', '#3a8a63', '#1c4532']] };
/* a sampan: flat, open, half of it under a roof; crates, a lamp, sometimes somebody at the oar */
function hbSampan(k, i) {
  const c = HB.hull[i % 4]; hbHull(k, { L: 4, W: 1.3, H: 0.5, bow: 0.3, back: 0.22, stern: 0.55, deck: 0.32, sharp: 2.6, lean: 0.4, n: 8, cols: c, inner: '#b98a5c' }); hbTilt(k, -1.3, 0.5, 1.16, 0.55, 0.62, HB.tarp[(i * 2 + 1) % 5]);
  k.box(0.18, 0.36, 0.95, 0.42, 0.26, 0.34, '#e8c98a'); k.box(-0.24, 0.36, 1.05, 0.34, 0.2, 0.34, ['#ff9a4a', '#7db84c', '#e8476a'][i % 3]); hbLamp(k, 0, 1, 0.62, 0.11); if (i % 2) hbMan(k, 0.05, 0.34, -1.55, i); k.beam([0.5, 0.5, -1.7], [0.95, 0.1, -2.6], 0.05, '#8a6a48');
}
/* a house on the water: cabin with windows, a deck with pots and washing on the roof */
function hbHome(k, i) {
  const c = HB.hull[(i + 1) % 4], w = ['#e8d9b8', '#bcd8c6', '#eab6a4', '#a9c4d8'][i % 4]; hbHull(k, { L: 6, W: 2, H: 0.7, bow: 0.4, back: 0.3, stern: 0.7, deck: 0.45, sharp: 2.3, lean: 0.4, n: 9, cols: c, inner: '#b98a5c' }); k.box(0, 0.48, -0.5, 1.5, 1.05, 3, w); k.box(0, 1.53, -0.5, 1.75, 0.08, 3.3, shadeHex(w, 0.75));
  k.lit(-0.25 - i % 3 * 0.12, () => { for (const d of [-1, 1]) for (const z of [-1.4, -0.5, 0.4]) k.box(d * 0.755, 0.85, z, 0.03, 0.4, 0.5, '#ffdf9e'); k.box(0, 0.85, 1.01, 0.6, 0.42, 0.03, '#ffdf9e'); }); for (const e of [-1, 1]) k.box(e * 0.7, 1.6, -0.5, 0.05, 0.62, 0.05, '#5d6675');
  k.beam([-0.7, 2.18, -0.5], [0.7, 2.18, -0.5], 0.03, '#5d6675'); ['#e0527a', '#f4f1ea', '#2f8fae'].forEach((q, j) => k.box(-0.42 + j * 0.42, 1.78, -0.5, 0.32, 0.38, 0.03, q)); k.ball(0.5, 1.75, 0.7, 0.24, '#5fae55', { detail: 0 }); k.ball(-0.45, 1.72, -1.7, 0.2, '#7cc25f', { detail: 0 }); hbLamp(k, 0, 1.35, 1.35, 0.12); if (i % 2 === 0) hbMan(k, 0, 0.46, 1.75, i);
}
/* the big junk at rest, sails furled */
function hbJunk(k, i) {
  hbHull(k, { L: 7, W: 2.2, H: 0.95, bow: 0.45, back: 0.75, stern: 0.75, deck: 0.6, sharp: 2.1, lean: 0.6, n: 10, cols: HB.hull[i % 2 ? 2 : 0], inner: '#a87848' }); k.box(0, 0.85, -2.3, 1.6, 0.75, 1.5, '#7a4a2e'); k.box(0, 1.6, -2.3, 1.85, 0.08, 1.75, '#b98a5c'); k.lit(-0.2, () => { for (const d of [-1, 1]) k.box(d * 0.81, 1.05, -2.3, 0.03, 0.34, 1, '#ffd98a'); });
  for (const [z, h] of [[2, 3], [0, 4.6]]) { k.cyl(0, 0.6, z, 0.05, 0.08, h, 6, '#5d3b28'); k.box(0, 1.35, z - 0.5, 0.26, 0.3, 2.1, '#a8322a', { rx: -0.08 }); k.box(0, h + 0.5, z + 0.18, 0.03, 0.22, 0.4, '#ffcf4a'); } hbTilt(k, -1.3, 1.2, 1.7, 1.15, 0.6, HB.tarp[i % 5]); hbLamp(k, 0.55, 1.75, -3.2, 0.14); hbLamp(k, -0.55, 1.75, -3.2, 0.14);
}
/* the pier of the river ferry: a deck on piles, a hall in white and green, the clock over it. The quay is at -x, the water at +x */
function hbPier(k) {
  const W = '#f4f0e2', G = '#2c7a58', D = '#b7a78c'; k.box(0, 1.36, 0, 5.4, 0.26, 12, D); for (const x of [-2.2, 0.4, 2.4]) for (let i = 0; i < 5; i++) k.cyl(x, -0.6, -5.2 + i * 2.6, 0.17, 0.17, 2, 6, '#6d6358'); for (let i = 0; i < 6; i++) k.cyl(2.78, 0.2, -5.5 + i * 2.2, 0.12, 0.12, 1.5, 6, '#33363d');
  const y = 1.62; k.box(-0.1, y, 0.6, 3.7, 1.75, 8.4, W); k.box(-0.1, y + 1.75, 0.6, 4.3, 0.12, 9, G); k.box(-0.2, y + 1.87, 0.6, 3.1, 1.3, 7.2, W); k.hip(-0.2, y + 3.17, 0.6, 3.9, 0.95, 8, G, {}); k.box(-0.2, y + 3.13, 0.6, 3.9, 0.08, 8, shadeHex(W, 0.95));
  k.lit(-0.2, () => { for (let i = 0; i < 6; i++) { const z = -2.6 + i * 1.28; for (const x of [-1.96, 1.76]) k.box(x, y + 0.35, z, 0.04, 1, 0.8, '#ffe6b0'); for (const x of [-1.76, 1.36]) k.box(x, y + 2.2, z, 0.04, 0.66, 0.7, '#ffe6b0'); } }); for (let i = 0; i < 7; i++) for (const x of [-2.05, 1.85]) k.box(x, y, -3.24 + i * 1.28, 0.16, 1.75, 0.16, G);
  k.box(-0.1, y, -4.7, 1.9, 5.4, 1.9, W); k.box(-0.1, y + 5.4, -4.7, 2.2, 0.16, 2.2, G); k.hip(-0.1, y + 5.56, -4.7, 1.9, 1.2, 1.9, G, {}); mast(k, -0.1, y + 6.7, -4.7, 0.9);
  for (const [x, z, r] of [[0.97, 0, 1], [-0.97, 0, 1], [0, 0.97, 0], [0, -0.97, 0]]) { k.lit(-2.1, () => k.box(x - 0.1, y + 3.95, z - 4.7, r ? 0.05 : 1.2, 1.2, r ? 1.2 : 0.05, '#fff6d8')); const s = 1.06; k.box(x * s - 0.1, y + 4.5, z * s - 4.7, r ? 0.05 : 0.08, 0.5, r ? 0.08 : 0.05, '#2a2f38'); k.box(x * s - 0.1 + (r ? 0 : 0.16), y + 4.5, z * s - 4.7 + (r ? 0.16 : 0), r ? 0.05 : 0.38, 0.08, r ? 0.38 : 0.05, '#2a2f38'); }
  k.at(2.12, 0, 0.6, Math.PI / 2, () => { k.box(0, y + 1.92, 0, 5.2, 0.95, 0.12, '#17402f'); nameSign(k, '轮渡站', 0, y + 2.4, 0.1, 4.8, 0.78, '#19e3ff'); }); k.at(-0.1, 0, 5.05, 0, () => { k.box(0, y + 1.92, 0.05, 2.9, 0.8, 0.1, '#17402f'); nameSign(k, '轮渡站', 0, y + 2.32, 0.14, 2.6, 0.64, '#ffb01f'); });
  for (const z of [-3.2, 0.6, 4.4]) { hbLamp(k, 2.35, y + 1.45, z, 0.14); } for (const e of [-1, 1]) k.box(e * 1.3, y, 5.6, 0.9, 0.42, 0.4, '#8a6a48'); k.mark(1.6, y + 1.2, 5.4, '#ffd98a', 1.1); k.mark(2.6, 1, 0.6, '#7dffc4', 1.4);
}
/* the floating palace: a restaurant of three floors under golden roofs, thousands of bulbs along its edges */
function hbPalace(k) {
  const R = '#c23327', G = '#e3b040', J = '#2f8a66'; k.box(0, -0.4, 0, 6.2, 1.5, 17.4, '#7a241c'); k.box(0, 1.1, 0, 6.5, 0.16, 17.8, G); k.box(0, 0.35, 0, 6.26, 0.2, 17.5, '#f1ead8');
  const F = [[5.3, 15.6, 1.26, 1.75], [4.5, 11.6, 3.5, 1.6], [3.5, 6.4, 5.55, 1.5]]; F.forEach(([w, d, y, h], i) => {
    k.box(0, y, 0, w, h, d, R); const n = Math.round(d / 1.3); k.lit(-0.15, () => { for (let j = 0; j < n; j++) for (const e of [-1, 1]) k.box(e * (w / 2 + 0.02), y + 0.3, (j - (n - 1) / 2) * d / n, 0.05, h - 0.62, d / n - 0.5, '#ffd98a'); const m = Math.round(w / 1.2); for (let j = 0; j < m; j++) for (const e of [-1, 1]) k.box((j - (m - 1) / 2) * w / m, y + 0.3, e * (d / 2 + 0.02), w / m - 0.45, h - 0.62, 0.05, '#ffd98a'); });
    for (let j = 0; j <= n; j++) for (const e of [-1, 1]) k.box(e * (w / 2 + 0.12), y, (j - n / 2) * d / n, 0.16, h, 0.16, G);
    k.at(0, y + h + 0.08, 0, Math.PI / 2, () => k.jroof(0, 0, 0, d + 1.4, w + 1.5, i === 2 ? 1.7 : 0.75, i === 1 ? J : G, { up: 0.36, trim: i === 1 ? G : '#a8322a', under: '#8a2a20', ridge: d / 2 - (i === 2 ? 1.4 : 0.6) }));
    for (const e of [-1, 1]) SHINE(k, 1.2, () => k.beam([e * (w / 2 + 0.8), y + h + 0.5, -d / 2 - 0.72], [e * (w / 2 + 0.8), y + h + 0.16, 0], 0.08, '#ffcf5a')); for (const e of [-1, 1]) SHINE(k, 1.2, () => k.beam([e * (w / 2 + 0.8), y + h + 0.16, 0], [e * (w / 2 + 0.8), y + h + 0.5, d / 2 + 0.72], 0.08, '#ffcf5a'));
    for (const e of [-1, 1]) for (const z of [-1, 1]) hbLamp(k, e * (w / 2 + 0.55), y + h - 0.35, z * (d / 2 + 0.35), 0.17);
  });
  k.at(3.05, 0, 0, Math.PI / 2, () => { k.box(0, 3.15, 0, 4.4, 1.1, 0.14, '#5a1712'); neon(k, 0, 3.7, 0.12, 4.1, 0.9, '#ffb01f'); }); for (const e of [-1, 1]) { k.box(2.9, 1.26, e * 1.5, 0.2, 1.9, 0.2, G); k.at(0, 0, e * 8.75, e > 0 ? 0 : Math.PI, () => { k.box(0, 1.26, 0, 3, 1.9, 0.12, '#5a1712'); neon(k, 0, 2.3, 0.1, 2.4, 1.1, '#ff3b5c'); }); }
  for (const z of [-7, -3.5, 0, 3.5, 7]) { k.mark(3.4, 1.2, z, '#ffb45a', 1.6); k.mark(-0.8, 4 + (z ? 0 : 3), z * 0.9, '#ff9a3c', 1.5); }
}
/* The promenade of the Bund: a deck out over the water in front of the quay wall, 3 m a piece so that it follows the bend. The quay is at -x. Its edge glows; people take pictures of the towers across the river */
const hbStarPts = (r, x = 0, z = 0) => Array.from({ length: 10 }, (_, i) => { const a = i * Math.PI / 5, q = i % 2 ? r * 0.42 : r; return [x + Math.sin(a) * q, z + Math.cos(a) * q]; });
const HB_GLOW = ['#19e3ff', '#3a9bff', '#7a6bff', '#c04dff', '#ff2f8e', '#ff5a6a', '#ffb01f', '#19e3ff'];
/* a figure of bronze on a plinth: arms and legs as pairs of ends */
function hbStatue(k, x, y, z, ry, arms, legs) {
  k.at(x, y, z, ry, () => { const B = '#b98a3a'; k.box(0, 0, 0, 0.8, 0.34, 0.8, '#5b616b'); k.box(0, 0.34, 0, 0.66, 0.06, 0.66, '#e0b04a'); for (const l of legs) k.beam([l[0], 0.4, l[1]], [l[0] * 0.35, 0.98, 0], 0.15, B); k.box(0, 0.94, 0, 0.3, 0.56, 0.2, B, { taper: 1.25 }); k.ball(0, 1.68, 0, 0.17, B, { detail: 1 }); for (const q of arms) k.beam([q[0] > 0 ? 0.16 : -0.16, 1.44, 0], q, 0.1, B); }); k.mark(x + 0.3, y + 0.5, z, '#ffd98a', 0.7);
}
function hbStars(k, j, n) {
  const y = 1.6, c = HB_GLOW[j % 8]; k.box(0, y - 0.18, 0, 2.7, 0.18, 3.1, '#c2c6cd'); k.box(0, y, 0, 1.1, 0.012, 2.7, '#8d929c'); for (const z of [-1.1, 1.1]) k.cyl(0.9, -0.6, z, 0.13, 0.16, y + 0.45, 6, '#6d6358'); k.beam([0.9, 0.6, -1.1], [0.9, 1.3, 1.1], 0.07, '#6d6358');
  for (const z of [-0.75, 0.75]) k.box(0, y, z, 0.7, 0.02, 0.7, '#a5abb5'); tube(k, 1.37, y - 0.14, 0, 0.05, 0.1, 3.1, c, 1.5); k.mark(1.5, y - 0.4, 0, c, 1.1);
  for (const z of [-1.5, 0]) k.box(1.24, y, z, 0.06, 0.66, 0.06, HK.steel); k.box(1.24, y + 0.1, 0, 0.025, 0.46, 3.1, '#9fd0dc'); k.box(1.24, y + 0.62, 0, 0.09, 0.06, 3.1, HK.steel); if (!j || j === n - 1) { const e = j ? 1.5 : -1.5; k.box(0.3, y + 0.1, e, 1.9, 0.46, 0.025, '#9fd0dc'); k.box(0.3, y + 0.62, e, 1.95, 0.06, 0.09, HK.steel); }
  const what = 'pmvmgmvmp'[j]; if (what === 'p') { k.box(-0.7, y, 0, 0.9, 0.36, 0.9, '#5d6675'); k.plane(-0.7, 0, 0.62, y + 0.3); }
  if (what === 'm') { hbMan(k, 0.75, y, -0.6, j); hbMan(k, 0.72, y, 0.1, j + 1); k.box(-0.75, y, 0.3, 0.4, 0.3, 1.4, '#8a6a48'); }
  if (what === 's') { hbStatue(k, -0.65, y, 0, 0.9, [[0.5, 1.5, 0.3], [-0.45, 1.75, 0.1]], [[0.22, 0.1], [-0.3, -0.1]]); }       /* an actress who waves */
  if (what === 'd') hbStatue(k, -0.65, y, 0, 0.6, [[0.62, 1.52, 0.12], [-0.34, 1.32, 0.34]], [[0.42, 0.24], [-0.16, -0.1]]);      /* a fighter, one arm out */
  if (what === 'v') { hbMan(k, 0.7, y, 0.3, j * 3); k.at(-0.7, y, 0, 0.7, () => { const B = '#b98a3a'; k.box(0, 0, 0, 0.8, 0.3, 0.8, '#5b616b'); for (const [a, b] of [[0.3, 0.25], [-0.3, 0.25], [0, -0.34]]) k.beam([a, 0.3, b], [0, 1.05, 0], 0.07, B); k.box(0, 1.05, 0, 0.3, 0.34, 0.62, B); k.cyl(0, 1.12, 0.31, 0.1, 0.1, 0.2, 8, '#8a6426', { rx: Math.PI / 2 }); for (const z of [-0.14, 0.16]) k.torus(0, 1.56, z, 0.17, 0.06, 10, B, { ry: Math.PI / 2 }); }); }       /* a film camera */
  if (what === 'g') { k.at(-0.35, y, 0, Math.PI / 4, () => { k.cyl(0, 0, 0, 0.7, 0.85, 0.3, 10, '#5b616b'); k.box(0, 0.3, 0, 0.14, 0.9, 0.14, HK.steelD); const P = hbStarPts(1.15); SHINE(k, 1.7, () => { for (let i = 0; i < 10; i++) { const a = P[i], b = P[(i + 1) % 10]; k.beam([a[0], 2.25 + a[1], 0], [b[0], 2.25 + b[1], 0], 0.09, '#ffcf4a'); } }); const Q = hbStarPts(0.8); SHINE(k, 1.5, () => { for (let i = 0; i < 10; i++) { const a = Q[i], b = Q[(i + 1) % 10]; k.beam([a[0], 2.25 + a[1], 0], [b[0], 2.25 + b[1], 0], 0.05, '#ff2f8e'); } }); }); k.mark(0.3, y + 1.6, 0.4, '#ffcf4a', 1.6); }
}
/* a curved shell, long along z and w wide, that rises by h to its middle and turns its edges up like a wing */
function hbShell(k, zc, l, w, y, h, c) {
  const N = 8, M = 4, P = (i, j, o = 0) => { const u = i / N * 2 - 1, v = j / M * 2 - 1; return [v * w / 2 * (1 - 0.42 * u * u * u * u), y + h * Math.pow(1 - u * u, 0.85) + 0.42 * v * v * (1 - 0.6 * u * u) + o, zc + u * l / 2]; };
  for (let i = 0; i < N; i++) for (let j = 0; j < M; j++) { const [A, B, C, D] = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)], q = [A, B, C, D].map(([a, b, d]) => [a, b - 0.16, d]); k.raw([...A, ...B, ...C, ...A, ...C, ...D], (i + j) % 2 ? c : shadeHex(c, 1.06)); k.raw([...q[0], ...q[2], ...q[1], ...q[0], ...q[3], ...q[2]], shadeHex(c, 0.62)); }
  for (const j of [0, M]) for (let i = 0; i < N; i++) { const a = P(i, j, -0.08), b = P(i + 1, j, -0.08); k.beam(a, b, 0.17, '#f4f7fa'); SHINE(k, 1.5, () => k.beam([a[0] * 1.012, a[1] + 0.02, a[2]], [b[0] * 1.012, b[1] + 0.02, b[2]], 0.09, j ? '#7fe9ff' : '#c9f4ff')); }
}
/* The convention centre at the water: a palace of white stone and glass between two globes, the seas of glass, the lands of silver */
function hbConvention(k) {
  k.box(0, -0.5, 0, 6.6, 1.95, 20.4, '#b9bec6'); k.box(0, 1.45, 0, 6.7, 0.14, 20.5, '#dfe3e8'); const y = 1.59, G = ['#5f9fc4', '#7ab4d2', '#4f8fb6', '#8cc4dc']; for (let i = 0; i < 7; i++) k.cyl(3.36, -0.3, -9 + i * 3, 0.15, 0.15, 1.7, 6, '#5a6068');
  k.box(-0.3, y, 0, 4.4, 0.35, 12, '#e3e0d8'); facade(k, PANE.tower, 4, 11.4, y + 0.35, y + 4.6, '#7fa6bc', { x: -0.3 }); k.box(-0.3, y + 4.6, 0, 4.4, 0.24, 11.9, '#f1eee6'); k.box(-0.3, y + 4.84, 0, 3, 0.8, 8, '#e3e0d8'); k.box(-0.3, y + 5.6, 0, 3.3, 0.14, 8.3, '#f1eee6');
  for (let i = 0; i < 8; i++) { const z = -4.9 + i * 1.4; k.cyl(2.15, y + 0.3, z, 0.15, 0.18, 4.1, 8, '#f4f1ea'); SHINE(k, 0.9, () => k.box(2.3, y + 0.4, z, 0.06, 0.5, 0.18, '#ffd58a')); } k.box(2.05, y + 4.35, 0, 0.8, 0.3, 11, '#f4f1ea'); tube(k, 2.48, y + 4.4, 0, 0.05, 0.1, 11, '#ffd98a', 1.4); k.at(2.0, 0, 0, Math.PI / 2, () => neon(k, 0, y + 5.25, 0.0, 4.2, 0.7, '#ffb01f'));
  for (const [z, r] of [[-7.7, 2.75], [7.5, 2.2]]) { const c = y + r * 0.86; facetBall(k, -0.2, c, z, r, G, 0.45, 16, 9); k.cyl(-0.2, y, z, r * 0.62, r * 0.8, 0.5, 14, '#dfe3e8');
    /* the lands: patches that lie a little above the sea */
    const on = (a, b, q = 1.018) => [-0.2 + Math.cos(b) * Math.sin(a) * r * q, c + Math.sin(b) * r * q, z + Math.cos(b) * Math.cos(a) * r * q]; for (const [a, b, u, v] of [[1.2, 0.5, 0.34, 0.3], [1.75, 0.62, 0.3, 0.22], [1.5, 0.12, 0.24, 0.3], [2.45, 0.1, 0.22, 0.34], [0.35, 0.35, 0.3, 0.26], [0.6, -0.12, 0.2, 0.24], [2.2, 0.75, 0.3, 0.2], [-0.4, 0.5, 0.4, 0.3], [-1.3, 0.3, 0.36, 0.3], [-2.2, 0.2, 0.34, 0.36]]) { const P = Array.from({ length: 7 }, (_, i) => { const t = i / 7 * TAU, w = 1 + 0.25 * Math.sin(i * 2.4 + a * 5); return on(a + Math.cos(t) * u * w, b + Math.sin(t) * v * w); }), m = on(a, b, 1.05); for (let i = 0; i < 7; i++) k.raw([...m, ...P[i], ...P[(i + 1) % 7]], i % 2 ? '#e6e2d2' : '#d8d3c0'); }
    for (const b of [-0.35, 0.05, 0.45]) SHINE(k, 1.2, () => { for (let i = 0; i < 16; i++) k.beam(on(i / 16 * TAU, b, 1.025), on((i + 1) / 16 * TAU, b, 1.025), 0.05, '#8fe0ff'); }); k.mark(2, c, z, '#8fe0ff', 1.6); }
  for (const z of [-4, 0, 4]) k.mark(3, y + 1, z, '#ffd08a', 1.25);
}
/* One of the piers of Shiliupu: a hall on piles under a vault with ribs of light */
function hbFinger(k, i) {
  const c = ['#7fe9ff', '#19e3ff', '#ffd27a'][i % 3]; k.box(0, 1.36, 0, 5.6, 0.24, 2.9, '#b7a78c'); for (let j = 0; j < 4; j++) for (const e of [-1, 1]) k.cyl(-2.3 + j * 1.55, -0.6, e * 1.2, 0.13, 0.13, 2, 6, '#6d6358'); k.box(0.1, 1.6, 0, 4.9, 1.2, 1.9, '#eef0ec');
  k.lit(-0.15, () => { for (let j = 0; j < 5; j++) for (const e of [-1, 1]) k.box(-1.85 + j * 0.96, 1.95, e * 0.96, 0.7, 0.62, 0.04, '#ffe3a6'); }); k.at(0.1, 0, 0, Math.PI / 2, () => { hbTilt(k, -2.7, 2.7, 2.4, 2.8, 0.62, '#4f7f94'); for (let j = 0; j < 5; j++) SHINE(k, 1.3, () => { let q = null; for (let t = 0; t <= 5; t++) { const a = t / 5 * Math.PI, v = [-Math.cos(a) * 1.23, 2.84 + Math.sin(a) * 0.63, -2.4 + j * 1.2]; if (q) k.beam(q, v, 0.07, c); q = v; } }); });
  for (const e of [-1, 1]) tube(k, 0.1, 2.72, e * 1.24, 5.4, 0.08, 0.06, c); k.at(2.62, 0, 0, Math.PI / 2, () => { k.box(0, 2.0, 0.02, 1.7, 0.62, 0.08, '#17303f'); neon(k, 0, 2.31, 0.08, 1.5, 0.5, c); }); for (const e of [-1, 1]) k.torus(1.6, 1.9, e * 1.02, 0.17, 0.06, 8, '#ff7a3a'); k.mark(2.4, 1.4, 0, c, 1.2); k.mark(-0.6, 1.5, 1.5, '#ffd98a', 0.9);
}
function hkHarbour(k) {
  const HALF = RIVER_HALF, on = hbOn(k);
  on(27, -HALF + 2.75, 0, hbPier, 0.02); on(80, -HALF + 3.9, 0, hbPalace, 0); on(-12, -HALF + 3.35, 0, hbConvention, 0); for (const i of [0, 1, 2]) on(39 + i * 5, HALF - 2.8, Math.PI, () => hbFinger(k, i), 0.02);
  /* a jetty of planks with boats on both its sides: [z, side, kinds]. None under a bridge: what stands on a boat comes up through the road */
  const KIND = { s: hbSampan, h: hbHome, j: hbJunk }; let n = 0;
  for (const [z, e, list] of [[26, 1, 'sjs'], [-45, 1, 'ss'], [42, -1, 'ss'], [72, 1, 'hsj'], [89, 1, 'ss'], [-69, 1, 'ss'], [-84, 1, 'hss'], [-82, -1, 'ss']]) {
    const L = { s: 4.6, h: 6.7, j: 7.7 }, all = [...list].reduce((a, c) => a + L[c], 0); let at = z - all / 2; on(z, e * (HALF - 0.95), 0, () => hbRaft(k, 0, Math.round(all * 0.8)), 0);
    for (const c of list) { const m = at + L[c] / 2; at += L[c]; n++; on(m, e * (HALF - (c === 's' ? 2.6 : 3)), n % 3 ? 0 : Math.PI, (q) => KIND[c](q, n)); }
  }
  for (let j = 0; j < 9; j++) on(-14 + j * 3, HALF - 1.3, Math.PI, () => hbStars(k, j, 9), 0);
  /* a ribbon of light under the edge of the quays, its colour runs along the river */
  for (let z = -94; z < 95; z += 3) for (const e of [-1, 1]) { if ([-58, 57].some((q) => Math.abs(z - q) < 6.5) || (e > 0 && z > -17 && z < 13)) continue; on(z, e * (HALF - 0.2), 0, () => tube(k, 0, 1.2, 0, 0.06, 0.07, 3.04 / Math.cos(riverTilt(z)), HB_GLOW[Math.floor((z + 100) / 12 + (e > 0 ? 3 : 0)) % 8], 1.35), 0); }
  for (const [z, e] of [[27, -1], [45, 1], [-28, -1], [-46, 1], [57, 1], [92, -1], [-57, -1], [-96, 1]]) on(z, e * 5, 0, (q) => hbBuoy(q, e > 0 ? '#ff4a3a' : '#19e3ff'));
}
HK_THEME.harbour = hkHarbour;
