/* The harbour of Hong Kong: what lies moored along the quays. One model of its own (outer_harbour), made by exportOuter() in tools/export.js. It stands still, so it is part of the picture of the resting town.
   The boats that sail (scripts/extras.gd) keep to 2.7 m on both sides of the middle: everything here stays 4 m or more away from it. */
const HB = { level: -1.5, tarp: ['#2f7a66', '#c8402e', '#2f6fae', '#d9a03a', '#6a7f92'], hull: [['#3f2a1e', '#d9a441', '#7a4a2e', '#4a2c1e'], ['#1f4a5f', '#f1ead8', '#2f7f9a', '#1c3f50'], ['#7a2a22', '#f1ead8', '#b8443a', '#5f201a'], ['#24563f', '#e8d9a8', '#3a8a63', '#1c4532']] };
/* The hull of a boat at rest: like boHull() in boats.js, with a fifth of its triangles */
function hbHull(k, o) {
  const N = 6, [low, stripe, side, rim] = o.cols, S = []; for (let i = 0; i <= N; i++) { const u = i / N, w = Math.max(0.05, o.W / 2 * (u < 0.45 ? o.stern + (1 - o.stern) * Math.sin(u / 0.45 * Math.PI / 2) : Math.pow(Math.max(0, 1 - Math.pow((u - 0.45) / 0.55, o.sharp)), 0.8))), y = o.H + o.bow * Math.pow(Math.max(0, u * 2 - 1), 2) + o.back * Math.pow(Math.max(0, 1 - u / 0.35), 2), z = o.L * (u - 0.5), l = o.lean * Math.pow(Math.max(0, (u - 0.6) / 0.4), 2); S.push([[w * 0.62, -0.2, z - l], [w * 0.9, 0.3, z - l * 0.5], [w * 0.95, 0.42, z - l * 0.4], [w, y, z], [Math.max(0.02, w - 0.09), y, z], [Math.max(0.02, w - 0.09), o.deck, z]]); }
  const col = [low, stripe, side, rim, o.inner]; for (let r = 0; r < 5; r++) { const a = []; for (let i = 0; i < N; i++) for (const d of [1, -1]) { const [A, B, C, D] = [S[i][r], S[i + 1][r], S[i + 1][r + 1], S[i][r + 1]].map(([x, y, z]) => [x * d, y, z]); a.push(...(d > 0 ? [A, C, B, A, D, C] : [A, B, C, A, C, D]).flat()); } k.raw(a, col[r]); }
  const e = []; for (let i = 0; i < N; i++) { const [x, y, z] = S[i][5], [X, , Z] = S[i + 1][5]; e.push(-x, y, z, X, y, Z, x, y, z, -x, y, z, -X, y, Z, X, y, Z); } k.raw(e.map((v, i) => v), '#cf9f66'); for (let r = 0; r < 3; r++) { const A = S[0][r], B = S[0][r + 1]; k.raw([-A[0], A[1], A[2], B[0], B[1], B[2], A[0], A[1], A[2], -A[0], A[1], A[2], -B[0], B[1], B[2], B[0], B[1], B[2]], col[r]); }
}
const hbMan = (k, x, y, z, i) => { k.box(x, y, z, 0.3, 0.36, 0.22, '#46566e'); k.box(x, y + 0.36, z, 0.38, 0.44, 0.25, ['#e0527a', '#f4f1ea', '#2f8fae', '#ffb01f'][i % 4]); k.box(x, y + 0.82, z, 0.24, 0.26, 0.24, '#e8b48c'); k.hip(x, y + 1.02, z, 0.6, 0.2, 0.6, '#e8cf8f', {}); };
/* a roof of cloth or mats, bent over hoops: along z from a to b */
function hbTilt(k, a, b, w, y, h, color) {
  const n = 5, P = (i) => { const t = i / n * Math.PI; return [-Math.cos(t) * w / 2, y + Math.sin(t) * h]; }; for (let i = 0; i < n; i++) { const [x, u] = P(i), [X, U] = P(i + 1); k.raw([x, u, a, x, u, b, X, U, b, x, u, a, X, U, b, X, U, a], i % 2 ? color : shadeHex(color, 1.1)); k.raw([x, u - 0.05, a, X, U - 0.05, b, x, u - 0.05, b, x, u - 0.05, a, X, U - 0.05, a, X, U - 0.05, b], shadeHex(color, 0.6)); }
}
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
/* the pier of the Star Ferry: a deck on piles, a hall in white and green, the clock over it. The quay is at -x, the water at +x */
function hbPier(k) {
  const W = '#f4f0e2', G = '#2c7a58', D = '#b7a78c'; k.box(0, 1.36, 0, 5.4, 0.26, 12, D); for (const x of [-2.2, 0.4, 2.4]) for (let i = 0; i < 5; i++) k.cyl(x, -0.6, -5.2 + i * 2.6, 0.17, 0.17, 2, 6, '#6d6358'); for (let i = 0; i < 6; i++) k.cyl(2.78, 0.2, -5.5 + i * 2.2, 0.12, 0.12, 1.5, 6, '#33363d');
  const y = 1.62; k.box(-0.1, y, 0.6, 3.7, 1.75, 8.4, W); k.box(-0.1, y + 1.75, 0.6, 4.3, 0.12, 9, G); k.box(-0.2, y + 1.87, 0.6, 3.1, 1.3, 7.2, W); k.hip(-0.2, y + 3.17, 0.6, 3.9, 0.95, 8, G, {}); k.box(-0.2, y + 3.13, 0.6, 3.9, 0.08, 8, shadeHex(W, 0.95));
  k.lit(-0.2, () => { for (let i = 0; i < 6; i++) { const z = -2.6 + i * 1.28; for (const x of [-1.96, 1.76]) k.box(x, y + 0.35, z, 0.04, 1, 0.8, '#ffe6b0'); for (const x of [-1.76, 1.36]) k.box(x, y + 2.2, z, 0.04, 0.66, 0.7, '#ffe6b0'); } }); for (let i = 0; i < 7; i++) for (const x of [-2.05, 1.85]) k.box(x, y, -3.24 + i * 1.28, 0.16, 1.75, 0.16, G);
  k.box(-0.1, y, -4.7, 1.9, 5.4, 1.9, W); k.box(-0.1, y + 5.4, -4.7, 2.2, 0.16, 2.2, G); k.hip(-0.1, y + 5.56, -4.7, 1.9, 1.2, 1.9, G, {}); mast(k, -0.1, y + 6.7, -4.7, 0.9);
  for (const [x, z, r] of [[0.97, 0, 1], [-0.97, 0, 1], [0, 0.97, 0], [0, -0.97, 0]]) { k.lit(-2.1, () => k.box(x - 0.1, y + 3.95, z - 4.7, r ? 0.05 : 1.2, 1.2, r ? 1.2 : 0.05, '#fff6d8')); const s = 1.06; k.box(x * s - 0.1, y + 4.5, z * s - 4.7, r ? 0.05 : 0.08, 0.5, r ? 0.08 : 0.05, '#2a2f38'); k.box(x * s - 0.1 + (r ? 0 : 0.16), y + 4.5, z * s - 4.7 + (r ? 0.16 : 0), r ? 0.05 : 0.38, 0.08, r ? 0.38 : 0.05, '#2a2f38'); }
  k.at(2.12, 0, 0.6, Math.PI / 2, () => { k.box(0, y + 1.92, 0, 5.2, 0.95, 0.12, '#17402f'); neon(k, 0, y + 2.4, 0.1, 4.8, 0.78, '#2dff9a'); }); k.at(-0.1, 0, 5.05, 0, () => { k.box(0, y + 1.92, 0.05, 2.9, 0.8, 0.1, '#17402f'); neon(k, 0, y + 2.32, 0.14, 2.6, 0.64, '#ffb01f'); });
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
const hbBuoy = (k, c) => { k.cyl(0, -0.1, 0, 0.34, 0.4, 0.42, 8, c); k.cyl(0, 0.32, 0, 0.06, 0.2, 0.75, 6, shadeHex(c, 0.8)); SHINE(k, 2.2, () => k.ball(0, 1.2, 0, 0.13, c, { detail: 0 })); };
const hbRaft = (k, z, n) => { k.box(0, 0.08, z, 1.5, 0.16, n, '#b99a6e'); for (let i = 0; i < n; i++) k.box(0, 0.24, z - n / 2 + 0.5 + i, 1.5, 0.015, 0.06, '#8a6f4c'); for (const e of [-1, 1]) k.cyl(0.62, 0, z + e * (n / 2 - 0.2), 0.08, 0.08, 1.1, 6, '#5d4a38'); };
/* a lamp for afar: a real lantern has ten times the triangles */
const hbLamp = (k, x, y, z, r) => { k.mark(x, y, z, '#ff7a45', 0.35 + r); k.lit(0.55, () => k.ball(x, y, z, r * 1.1, '#ff5340', { detail: 0 })); };
function hkHarbour(k) {
  const HALF = RIVER_HALF, on = (z, off, turn, fn, y = -0.2) => { const lean = Math.atan((riverX(z + 0.5) - riverX(z - 0.5))); k.at(riverX(z), HB.level + y, z, lean, () => k.at(off, 0, 0, turn, () => fn(k))); };
  on(36.5, -HALF + 2.75, 0, hbPier, 0.02); on(78, -HALF + 3.9, 0, hbPalace, 0);
  /* a jetty of planks with boats on both its sides: [z, side, kinds] */
  const KIND = { s: hbSampan, h: hbHome, j: hbJunk }; let n = 0;
  for (const [z, e, list] of [[39, 1, 'sss'], [5, 1, 'ss'], [-6, -1, 'ss'], [-33, 1, 'shs'], [-40, -1, 'ssh'], [64, 1, 'hsj'], [84, 1, 'shhs'], [94, 1, 'ss'], [-62, 1, 'jhs'], [-66, -1, 'hsh'], [-84, 1, 'hssj'], [-88, -1, 'shj'], [122, -1, 'jsh'], [126, 1, 'hhs']]) {
    const L = { s: 4.6, h: 6.7, j: 7.7 }, all = [...list].reduce((a, c) => a + L[c], 0); let at = z - all / 2; on(z, e * (HALF - 0.95), 0, () => hbRaft(k, 0, Math.round(all * 0.8)), 0);
    for (const c of list) { const m = at + L[c] / 2; at += L[c]; n++; on(m, e * (HALF - (c === 's' ? 2.6 : 3)), n % 3 ? 0 : Math.PI, (q) => KIND[c](q, n)); }
  }
  for (const [z, e] of [[27, -1], [45, 1], [-28, -1], [-46, 1], [57, 1], [92, -1], [-57, -1], [-96, 1]]) on(z, e * 5, 0, (q) => hbBuoy(q, e > 0 ? '#ff4a3a' : '#2dff9a'));
}
HK_THEME.harbour = hkHarbour;
