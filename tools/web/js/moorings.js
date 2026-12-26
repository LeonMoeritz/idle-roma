/* What lies along the rivers of the towns and does not move: house boats, landings, decks over the water. THEME.harbour of a city draws it all into one model (outer_harbour, exportOuter() in
   tools/export.js), which is part of the picture of the resting town. The boats that sail (scripts/extras.gd) pass (half - 3) * 0.45 beside the middle, at most 1.5 m: nothing here may reach that far.
   Shanghai's harbour has a file of its own, harbour_sh.js. */
const HB_LEVEL = -1.5;
/* on(z, off, turn, fn, y): draws something at that place of the river, off metres beside its middle, along its current; y over the water */
const hbOn = (k) => (z, off, turn, fn, y = -0.2) => { const lean = Math.atan(riverX(z + 0.5) - riverX(z - 0.5)), c = Math.cos(lean), o = Math.abs(off) > RIVER_HALF / 2 ? off - Math.sign(off) * RIVER_HALF * (1 - c) : off * c;      // half of the river is measured along x: where it runs at an angle the walls are closer
  k.at(riverX(z), HB_LEVEL + y, z, lean, () => k.at(o, 0, 0, turn, () => fn(k))); };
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
/* a lamp for afar: a real lantern has ten times the triangles */
const hbLamp = (k, x, y, z, r) => { k.mark(x, y, z, '#ff7a45', 0.35 + r); k.lit(0.55, () => k.ball(x, y, z, r * 1.1, '#ff5340', { detail: 0 })); };
const hbRaft = (k, z, n) => { k.box(0, 0.08, z, 1.5, 0.16, n, '#b99a6e'); for (let i = 0; i < n; i++) k.box(0, 0.24, z - n / 2 + 0.5 + i, 1.5, 0.015, 0.06, '#8a6f4c'); for (const e of [-1, 1]) k.cyl(0.62, 0, z + e * (n / 2 - 0.2), 0.08, 0.08, 1.1, 6, '#5d4a38'); };
const hbBuoy = (k, c) => { k.cyl(0, -0.1, 0, 0.34, 0.4, 0.42, 8, c); k.cyl(0, 0.32, 0, 0.06, 0.2, 0.75, 6, shadeHex(c, 0.8)); SHINE(k, 2.2, () => k.ball(0, 1.2, 0, 0.13, c, { detail: 0 })); };
/* a post to tie up to; a string of small bulbs between two points */
const hbPost = (k, x, z, c = '#5d4a38') => { k.cyl(x, -0.4, z, 0.09, 0.11, 1.5, 6, c); };
function hbBulbs(k, a, b, n, sag, col = '#ffe2a0') { const P = (t) => [0, 1, 2].map((i) => a[i] + (b[i] - a[i]) * t - (i === 1 ? sag * 4 * t * (1 - t) : 0)); for (let i = 0; i < n; i++) k.beam(P(i / n), P((i + 1) / n), 0.02, '#4a4438'); k.lit(-1.9, () => { for (let i = 1; i < n; i++) { const [x, y, z] = P(i / n); k.ball(x, y - 0.06, z, 0.07, col, { detail: 0 }); } }); }
const hbParasol = (k, x, y, z, a, b) => { k.cyl(x, y, z, 0.03, 0.03, 1.3, 5, '#8a8f96'); k.hip(x, y + 1.25, z, 1.3, 0.34, 1.3, a, {}); k.hip(x, y + 1.27, z, 0.8, 0.34, 0.8, b, { ry: Math.PI / 4 }); };

/* ---------- Paris: barges people live on, a dance bar on the water, rowing boats, the green boxes of the booksellers ---------- */
function paBarge(k, i) {
  const [low, c, roof] = [['#2f353c', '#2f5d52', '#f1e7d2'], ['#3a2a2a', '#8a2f38', '#e9dfc6'], ['#26303c', '#2f4f86', '#f4efe4'], ['#2c2c2c', '#c79a3a', '#f1e7d2']][i % 4]; hbHull(k, { L: 9, W: 2, H: 0.72, bow: 0.4, back: 0.15, stern: 0.8, deck: 0.55, sharp: 3, lean: 0.3, cols: [low, '#e9dfc6', c, '#d9a441'], inner: '#b98a58' });
  k.box(0, 0.56, 0.5, 1.4, 0.55, 4.6, roof); k.box(0, 1.11, 0.5, 1.55, 0.07, 4.8, shadeHex(c, 1.1)); k.lit(-0.2, () => { for (const d of [-1, 1]) for (let j = 0; j < 5; j++) k.box(d * 0.71, 0.72, -1.3 + j * 0.9, 0.03, 0.26, 0.46, '#ffe3a6'); });
  k.box(0, 0.56, -2.7, 1.35, 1.25, 1.3, shadeHex(c, 0.9)); k.box(0, 1.81, -2.7, 1.55, 0.08, 1.5, roof); k.lit(-0.25, () => { k.box(0, 1.2, -2.04, 1, 0.42, 0.03, '#ffe3a6'); for (const d of [-1, 1]) k.box(d * 0.69, 1.2, -2.7, 0.03, 0.42, 0.8, '#ffe3a6'); });
  for (const [x, z, q] of [[-0.45, 2.2, '#e85d8a'], [0.45, 1.6, '#f4d35e'], [-0.45, 0.2, '#fff4e2'], [0.4, -0.8, '#e85d8a']]) { k.box(x, 1.18, z, 0.5, 0.16, 0.26, '#a8573d'); k.ball(x - 0.1, 1.42, z, 0.17, '#6fae4c', { detail: 0 }); k.ball(x + 0.12, 1.44, z, 0.12, q, { detail: 0 }); }
  if (i % 2) hbParasol(k, 0, 1.15, 0.9, '#f4efe4', '#c8452f'); else hbMan(k, 0.3, 0.98, 0.9, i); k.beam([0, 0.7, 3.4], [0, 1.9, 3.4], 0.05, '#4a4f56'); k.box(0, 1.6, 3.62, 0.03, 0.3, 0.4, ['#2f4f86', '#c23c40'][i % 2]); hbBulbs(k, [0, 1.95, -2], [0, 1.9, 3.4], 7, 0.12); k.mark(0, 1.3, 0.5, '#ffcf8a', 0.75);
}
function paBar(k) {      /* the guinguette: a deck with tables under a striped roof, a band stand of light */
  hbHull(k, { L: 12, W: 2.2, H: 0.7, bow: 0.2, back: 0.1, stern: 0.9, deck: 0.6, sharp: 4, lean: 0.2, cols: ['#3a2a2a', '#f4efe4', '#a82f3a', '#d9a441'], inner: '#c79a63' });
  for (let j = 0; j < 8; j++) k.box(0, 2.05, -3.6 + j * 0.9, 2.2, 0.08, 0.9, j % 2 ? '#fbfaf5' : '#c8452f'); for (const x of [-0.95, 0.95]) for (const z of [-4, -1.3, 1.4, 3.1]) k.box(x, 0.62, z, 0.07, 1.45, 0.07, '#f4efe4'); for (const x of [-1, 1]) hbBulbs(k, [x * 1.12, 2, -4.05], [x * 1.12, 2, 3.15], 12, 0.05);
  for (let j = 0; j < 5; j++) { const z = -3.2 + j * 1.35, x = j % 2 ? 0.35 : -0.35; k.cyl(x, 0.6, z, 0.05, 0.05, 0.5, 5, '#4a4f56'); k.cyl(x, 1.1, z, 0.32, 0.32, 0.05, 8, '#f4efe4'); if (j !== 2) hbMan(k, -x, 0.48, z, j); k.lit(-1.9, () => k.box(x, 1.15, z, 0.08, 0.12, 0.08, '#ffd98a')); }
  k.box(0, 0.6, 4.1, 1.3, 1.1, 0.9, '#a82f3a'); k.lit(-0.2, () => k.box(0, 0.95, 3.63, 1, 0.55, 0.04, '#ffe3a6')); k.beam([0, 1.7, 4.4], [0, 3.2, 4.4], 0.06, '#4a4f56'); hbBulbs(k, [0, 3.2, 4.4], [0, 2.1, -4], 12, 0.1, '#ffd36a'); hbBulbs(k, [0, 3.2, 4.4], [0, 1.1, 5.8], 4, 0.05, '#ffd36a'); for (const z of [-3, 0, 3]) k.mark(0, 1.6, z, '#ffb867', 1.1);
}
const paSkiff = (k, i) => { hbHull(k, { L: 3, W: 1, H: 0.36, bow: 0.18, back: 0.08, stern: 0.6, deck: 0.12, sharp: 2.4, lean: 0.2, cols: ['#2a4a3a', '#f4efe4', ['#3f8a5c', '#c23c40', '#2f6fae'][i % 3], '#d9b27c'], inner: '#c79a63' }); for (const z of [-0.8, 0.1, 0.8]) k.box(0, 0.28, z, 0.8, 0.05, 0.2, '#c79a63'); for (const d of [-1, 1]) k.beam([d * 0.3, 0.36, -0.7], [d * 0.24, 0.36, 1], 0.05, '#e8d0a0'); };
/* one stretch of the quay wall with the boxes of the booksellers on it, open: books and prints in rows */
const paBooks = (k, n) => { for (let j = 0; j < n; j++) { const z = (j - (n - 1) / 2) * 1.35; k.box(0, 0, z, 0.5, 0.4, 1.2, '#2f6a4f'); k.box(-0.3, 0.4, z, 0.07, 0.62, 1.2, '#27583f', { rz: 0.35 }); for (let b = 0; b < 5; b++) k.box(0.06, 0.4, z - 0.44 + b * 0.22, 0.3, 0.14, 0.17, ['#c23c40', '#f1e2b8', '#2f4f86', '#d9a441', '#8a5a7a', '#e9dfc6'][(b + j * 2) % 6]); k.box(-0.24, 0.56, z, 0.02, 0.3, 0.8, ['#f1e2b8', '#e8b8a0'][j % 2], { rz: 0.35 }); } };
PARIS_THEME.harbour = (k) => {
  const H = RIVER_HALF, on = hbOn(k); let n = 0; const raft = (z, e, len) => { for (let j = 0; j < len; j += 4) on(z - len / 2 + 2 + j, e * (H - 0.4), 0, () => { k.box(0, 0.08, 0, 0.75, 0.14, 4, '#b99a6e'); hbPost(k, -e * 0.42, 1.8); }, 0); };
  for (const [z, e] of [[42.5, -1], [53, -1], [74, 1], [83.5, 1], [78, -1], [100, -1], [-71, -1], [-82, -1], [-75, 1], [-90, 1]]) { raft(z, e, 8); on(z, e * (H - 1.85), n % 2 ? Math.PI : 0, (q) => paBarge(q, n)); n++; }
  raft(48.5, 1, 12); on(48.5, H - 1.95, 0, paBar);
  for (const [z, e] of [[25.5, -1], [-9, 1], [-20, 1], [-52, -1], [39.5, 1]]) { raft(z, e, 4); for (const d of [-1, 1]) on(z + d * 1.6, e * (H - 1.35), d > 0 ? 0 : Math.PI, (q) => paSkiff(q, n + d + 1)); n++; }
  for (const [z, e, c] of [[4, -1, 4], [13, -1, 3], [47, -1, 5], [-31, -1, 5], [-41, -1, 4], [8, 1, 4], [-36, 1, 4], [57, 1, 3]]) on(z, e * (H + 0.45), e > 0 ? Math.PI : 0, () => paBooks(k, c), PA_COPING);
};
const PA_COPING = 1.85;

/* ---------- Rome: rowing clubs with their eights, a bar on a raft, painted boats, men with rods on the wall, ducks ---------- */
function rmShell(k, i) {      /* a four, slim as a needle, its oars flat on the water */
  hbHull(k, { L: 5, W: 0.55, H: 0.26, bow: 0.05, back: 0.03, stern: 0.3, deck: 0.1, sharp: 1.6, lean: 0.1, cols: ['#8a2f2a', '#f4efe4', ['#c8452f', '#2f5f9e', '#e0a83a'][i % 3], '#f4efe4'], inner: '#d9b27c' });
  for (let j = 0; j < 4; j++) { const z = -1.3 + j * 0.8, d = j % 2 ? 1 : -1; k.box(0, 0.2, z, 0.28, 0.34, 0.24, ['#f4efe4', '#c8452f'][(i + 1) % 2]); k.box(0, 0.54, z, 0.18, 0.2, 0.18, '#e8b48c'); k.beam([d * 0.1, 0.42, z + 0.15], [d * 0.95, 0.12, z + 0.35], 0.04, '#e8d0a0'); k.box(d * 1.08, 0.1, z + 0.37, 0.32, 0.03, 0.14, '#c8452f'); }
}
function rmClub(k, i) {      /* the club house on its raft: boats in a rack below, a terrace on top */
  const W = ['#f0c98a', '#e79a6a', '#f6e6c4'][i % 3], T = ['#c8452f', '#2f5f9e', '#3a7a5c'][i % 3]; k.box(0, -0.2, 0, 2.2, 0.62, 6.4, '#6a5a48'); k.box(0, 0.42, 0, 2.3, 0.08, 6.5, '#c9a06a'); k.box(-0.1, 0.5, -0.6, 1.6, 1.4, 4.4, W); k.box(-0.1, 1.9, -0.6, 1.9, 0.1, 4.7, '#f6ecd6');
  k.lit(-0.3, () => { for (let j = 0; j < 4; j++) k.box(0.71, 0.95, -2.2 + j * 1.06, 0.04, 0.6, 0.6, '#ffe0a0'); k.box(-0.1, 0.55, 1.61, 0.7, 1.05, 0.04, '#ffe0a0'); }); for (let j = 0; j < 4; j++) k.box(0.76, 1.6, -2.2 + j * 1.06, 0.14, 0.08, 0.8, T);
  for (const x of [-1, 0.8]) for (let j = 0; j < 5; j++) k.box(x, 2, -2.8 + j * 1.1, 0.05, 0.42, 0.05, '#f6ecd6'); for (const x of [-1, 0.8]) k.box(x, 2.4, -0.6, 0.06, 0.05, 4.5, '#f6ecd6'); hbParasol(k, -0.2, 2, -1.7, '#f6ecd6', T); hbParasol(k, -0.1, 2, 0.4, '#f6ecd6', T); hbMan(k, 0.45, 1.9, -0.7, i); hbMan(k, -0.6, 1.9, 0.9, i + 1);
  for (let j = 0; j < 5; j++) k.box(-0.1, 1.72 - j * 0.03, 1.8 + j * 0.28, 1.7, 0.05, 0.28, j % 2 ? '#fbf6ea' : T); for (const x of [-0.85, 0.65]) k.box(x, 0.5, 2.95, 0.05, 1.15, 0.05, '#f6ecd6'); k.beam([0.95, 0.5, 2.9], [0.95, 3.3, 2.9], 0.05, '#e4e0d6'); k.box(0.95, 2.85, 2.6, 0.03, 0.4, 0.55, T); k.box(0.95, 2.98, 2.6, 0.04, 0.13, 0.55, '#fbf6ea'); hbBulbs(k, [-1, 2.75, -2.8], [0.95, 3.2, 2.9], 9, 0.25); k.mark(0, 1.6, 2.4, '#ffc27a', 1); k.mark(0, 2.5, -0.8, '#ffc27a', 0.8);
}
function rmBar(k) {      /* a summer bar: planks, tables, deck chairs, lemons in pots, strings of lights */
  k.box(0, -0.2, 0, 2.3, 0.6, 8, '#6a5a48'); for (let j = 0; j < 10; j++) k.box(0, 0.4, -3.6 + j * 0.8, 2.36, 0.07, 0.76, j % 2 ? '#d8b27a' : '#c9a06a'); k.box(0, 0.47, -3.1, 1.7, 1.2, 1.2, '#3f8f9a'); k.box(0, 1.2, -2.48, 1.3, 0.05, 0.3, '#f6ecd6'); k.lit(-0.25, () => k.box(0, 1.24, -2.52, 1.3, 0.4, 0.05, '#ffe0a0')); for (let j = 0; j < 6; j++) k.box(-0.83 + j * 0.332, 1.72, -2.9, 0.332, 0.07, 1.9, j % 2 ? '#fbf6ea' : '#e0a83a');
  for (let j = 0; j < 3; j++) { const z = -1.2 + j * 1.45, x = j % 2 ? 0.45 : -0.4; k.cyl(x, 0.47, z, 0.05, 0.05, 0.5, 5, '#8a8f96'); k.cyl(x, 0.97, z, 0.33, 0.33, 0.05, 8, '#fbf6ea'); hbMan(k, x + (j % 2 ? -0.65 : 0.7), 0.4, z, j); k.lit(-1.9, () => k.box(x, 1.02, z, 0.08, 0.12, 0.08, '#ffd98a')); }
  hbParasol(k, 0.45, 0.6, 0.25, '#fbf6ea', '#e0a83a'); for (const [x, z] of [[-0.6, 3.1], [0.35, 3.1]]) { k.box(x, 0.62, z, 0.5, 0.06, 1.2, '#fbf6ea'); k.box(x, 0.78, z - 0.6, 0.5, 0.06, 0.5, '#e0a83a', { rx: -0.8 }); } for (const [x, z] of [[-0.95, 3.75], [0.95, 3.75], [-0.95, -2.1], [0.95, -2.1]]) { k.cyl(x, 0.47, z, 0.2, 0.15, 0.3, 7, '#c8703a'); k.ball(x, 1, z, 0.32, '#5fa046', { detail: 0 }); k.ball(x + 0.16, 1.05, z + 0.2, 0.09, '#ffd84a', { detail: 0 }); }
  for (const x of [-1.05, 1.05]) { k.box(x, 0.47, 3.8, 0.06, 2, 0.06, '#7a5a42'); hbBulbs(k, [x, 2.4, 3.8], [x * 0.8, 1.9, -2.2], 11, 0.3); } hbBulbs(k, [-1.05, 2.4, 3.8], [1.05, 2.4, 3.8], 5, 0.15); for (const z of [-2, 0.6, 3]) k.mark(0, 1.5, z, '#ffbe6a', 0.95);
}
const rmBoat = (k, i) => { hbHull(k, { L: 3, W: 1.05, H: 0.38, bow: 0.22, back: 0.1, stern: 0.6, deck: 0.14, sharp: 2.4, lean: 0.2, cols: ['#3a4a5a', '#fbf6ea', ['#2f7fae', '#c8452f', '#e0a83a', '#3f8a5c'][i % 4], '#d9b27c'], inner: '#c79a63' }); for (const z of [-0.7, 0.3]) k.box(0, 0.3, z, 0.85, 0.05, 0.22, '#c79a63'); if (i % 3 === 0) hbTilt(k, -1.1, 0.1, 0.95, 0.4, 0.55, '#f6ecd6'); };
/* stands at the wall, the water at +x */
const rmFisher = (k, i) => { hbMan(k, 0, 0, 0, i); k.beam([0.2, 0.65, 0.1], [1.9, 1.7, 0.3], 0.035, '#7a5a42'); k.beam([1.9, 1.7, 0.3], [2.05, -1.8, 0.35], 0.015, '#dfe6ec'); k.box(-0.15, 0, 0.6, 0.36, 0.26, 0.26, '#3f8a5c'); k.cyl(-0.05, 0, -0.5, 0.15, 0.12, 0.28, 7, '#5fa0c8'); };
const rmDucks = (k, n, r) => { for (let j = 0; j < n; j++) { const x = (r() - 0.5) * 1.1, z = j * 0.5, c = j ? '#d9c08c' : '#fbf6ea', s = j ? 0.6 : 1; k.ball(x, 0.16, z, 0.2 * s, c, { detail: 0, sy: 0.6 }); k.ball(x, 0.16 + 0.24 * s, z - 0.16 * s, 0.1 * s, j ? '#d9c08c' : '#3f8a5c', { detail: 0 }); k.box(x, 0.12 + 0.24 * s, z - 0.3 * s, 0.07, 0.04, 0.1, '#f0a02a'); } };
ROME_THEME.harbour = (k) => {
  const H = RIVER_HALF, on = hbOn(k), r = rng(23); let n = 0; const raft = (z, e, len) => { for (let j = 0; j < len; j += 2) on(z - len / 2 + 1 + j, e * (H - 0.35), 0, () => { k.box(0, 0.08, 0, 0.65, 0.14, 2.05, '#b99a6e'); if (j % 4 === 0) hbPost(k, -e * 0.36, 0.8); }, 0); };
  for (const [z, e] of [[-34, 1], [27, -1], [88, 1], [-92, -1]]) { on(z, e * (H - 1.5), e > 0 ? Math.PI : 0, (q) => rmClub(q, n)); raft(z + 6, e, 5); on(z + 6, e * (H - 1.35), n % 2 ? 0 : Math.PI, (q) => rmShell(q, n)); n++; }
  for (const [z, e] of [[-46, -1], [55, 1]]) on(z, e * (H - 1.5), 0, rmBar);
  for (const [z, e, c] of [[-58, 1, 2], [-25, -1, 2], [-3, 1, 2], [2, -1, 1], [22, 1, 2], [32, 1, 1], [49, -1, 2], [61, -1, 1], [80, -1, 2], [99, -1, 2], [-83, 1, 2], [-101, 1, 1]]) { raft(z, e, c * 2 + 2); for (let j = 0; j < c; j++) on(z + (j - (c - 1) / 2) * 3.3, e * (H - 1.25), (n + j) % 2 ? 0 : Math.PI, (q) => rmBoat(q, n + j)); n++; }
  for (const [z, e] of [[-52, 1], [-50.5, 1], [-28, 1], [-9.5, -1], [6, 1], [19, -1], [46.5, 1], [63.5, 1], [82, 1], [-64, -1]]) on(z, e * (H + 0.3), e > 0 ? Math.PI : 0, () => rmFisher(k, n++), PA_COPING);
  for (const [z, e, c] of [[-40, -1, 4], [5, 1, 5], [24, 1, 4], [58, -1, 5], [93, -1, 4], [-19.5, 1, 3]]) on(z, e * (H - 2.2), 0, () => rmDucks(k, c, r), 0);
};

/* ---------- Cairo: feluccas with their sails tied up, painted rowing boats, white house boats, papyrus along the walls ---------- */
function caFelucca(k, i) {
  hbHull(k, { L: 6.4, W: 1.9, H: 0.7, bow: 0.55, back: 0.2, stern: 0.6, deck: 0.42, sharp: 2.3, lean: 0.4, cols: [['#7b4a34', '#2f8f9e', '#fff8ea', '#2f8f9e'], ['#5a3a2a', '#e8b04a', '#f7eeda', '#c8452f'], ['#6a4632', '#c8452f', '#fffaf0', '#2f6fae']][i % 3], inner: '#e9d5a8' }); k.cyl(0, 0.42, 0.9, 0.05, 0.09, 4.2, 6, '#8a5a38'); const A = [0, 1.5, 2.9], B = [0, 7, -0.9]; k.beam(A, B, 0.08, '#8a5a38');
  for (let j = 0; j < 5; j++) { const t = 0.12 + j * 0.16, P = (u) => A.map((a, q) => a + (B[q] - a) * u); const [x, y, z] = P(t + 0.07); k.beam(P(t), P(t + 0.14), 0.26, j % 2 ? '#f7eeda' : '#fffaf0'); k.box(x, y - 0.05, z, 0.32, 0.07, 0.07, '#c8452f'); } for (const d of [-1, 1]) { k.box(d * 0.6, 0.42, -0.7, 0.34, 0.26, 2.4, '#c9674a'); for (let j = 0; j < 3; j++) k.box(d * 0.72, 0.68, -1.5 + j * 0.8, 0.1, 0.24, 0.55, ['#f2b84b', '#2f8f9e', '#e0625c'][(j + i) % 3]); }
  if (i % 2) hbMan(k, 0, 0.42, -2.3, i); hbLamp(k, 0, 1.25, -2.75, 0.12);
}
function caHouse(k, i) {      /* an awama: two floors on a pontoon, wooden lattices, a terrace with a sail for shade */
  const W = ['#fff8ea', '#f2dcb8', '#e8efe6'][i % 3], T = ['#2f8f9e', '#c8703a', '#3a7a5c'][i % 3], y = 0.5; k.box(0, -0.2, 0, 2.5, 0.7, 10.4, '#6a5a48'); k.box(0, 0.44, 0, 2.6, 0.1, 10.5, '#c9a06a'); k.box(0, y, -0.4, 1.9, 1.35, 8.2, W); k.box(0, y + 1.35, -0.4, 2.5, 0.12, 9, T); k.box(0, y + 1.47, -1.2, 1.7, 1.25, 5.4, W); k.box(0, y + 2.72, -1.2, 2.1, 0.12, 5.8, T);
  for (const d of [-1, 1]) { k.lit(-0.25, () => { for (let j = 0; j < 6; j++) k.box(d * 0.96, y + 0.35, -3.7 + j * 1.32, 0.04, 0.72, 0.66, '#ffdf9e'); for (let j = 0; j < 4; j++) k.box(d * 0.86, y + 1.8, -3.2 + j * 1.3, 0.04, 0.62, 0.6, '#ffdf9e'); }); for (let j = 0; j < 6; j++) k.box(d * 0.99, y + 0.98, -3.7 + j * 1.32, 0.06, 0.14, 0.86, '#8a5a38'); k.box(d * 1.02, y + 1.7, -1.9, 0.36, 0.8, 1.1, '#8a5a38'); for (let j = 0; j < 9; j++) k.box(d * 1.2, y + 1.47, -4.6 + j * 1.05, 0.05, 0.42, 0.05, '#fff8ea'); k.box(d * 1.2, y + 1.87, -0.4, 0.06, 0.05, 8.6, '#fff8ea'); }
  for (let j = 0; j < 5; j++) k.box(0, y + 2.6 + 0, 2.1 + j * 0.42, 1.9, 0.06, 0.42, j % 2 ? '#fff3d6' : '#c8452f'); for (const x of [-0.85, 0.85]) k.box(x, y + 1.47, 3.9, 0.06, 1.15, 0.06, '#8a5a38'); k.box(-0.4, y + 1.47, 2.8, 0.7, 0.24, 1.2, '#c9674a'); k.cyl(0.4, y + 1.47, 2.9, 0.26, 0.26, 0.3, 8, '#e8b04a'); for (const [x, z] of [[0.75, 4.5], [-0.75, 4.5]]) { k.cyl(x, y, z, 0.2, 0.15, 0.3, 7, '#c8703a'); k.ball(x, y + 0.5, z, 0.3, '#6fae4c', { detail: 0 }); }
  hbLamp(k, 0.9, y + 1.2, 4.2, 0.13); hbLamp(k, -0.9, y + 1.2, 4.2, 0.13); k.mark(0, 2.4, 2.6, '#ffbe6a', 1.2); k.mark(0, 1.6, -2.5, '#ffbe6a', 0.9);
}
const caRow = (k, i) => { hbHull(k, { L: 3.4, W: 1.15, H: 0.4, bow: 0.35, back: 0.25, stern: 0.5, deck: 0.14, sharp: 2.2, lean: 0.3, cols: ['#7b4a34', '#f4d35e', ['#2f8f9e', '#e8623c', '#5a8f3a'][i % 3], '#fff8ea'], inner: '#e9d5a8' }); for (const z of [-0.7, 0.4]) k.box(0, 0.32, z, 0.9, 0.05, 0.24, '#c9a06a'); k.ball(0.1, 0.36, -0.15, 0.22, '#d9c08c', { detail: 0, sy: 0.7 }); };
/* papyrus: stalks with a tuft each, and leaves of lotus on the water with a flower here and there */
const caReeds = (k, n, r) => { k.wave(0.03, () => { for (let j = 0; j < n; j++) { const x = (r() - 0.5) * 0.9, z = (r() - 0.5) * n * 0.32, h = 1 + r() * 0.9; k.beam([x, -0.2, z], [x * 1.25, h, z + (r() - 0.5) * 0.4], 0.05, '#5f8f3f'); k.ball(x * 1.25, h + 0.08, z, 0.22, j % 3 ? '#86b04a' : '#a8c25a', { detail: 0, sy: 0.6 }); } }); };
const caLotus = (k, n, r, c = '#f0a8c8') => { for (let j = 0; j < n; j++) { const x = (r() - 0.5) * 1.5, z = (r() - 0.5) * n * 0.42; k.cyl(x, 0.14, z, 0.28 + r() * 0.12, 0.28, 0.035, 7, j % 2 ? '#4f9a58' : '#6cb465'); if (j % 3 === 0) k.hip(x, 0.18, z, 0.3, 0.26, 0.3, c, { ry: r() * 3 }); } };
CAIRO_THEME.harbour = (k) => {
  const H = RIVER_HALF, on = hbOn(k), r = rng(71); let n = 0; const raft = (z, e, len) => on(z, e * (H - 0.45), 0, () => { hbRaft(k, 0, len); }, 0);
  for (const [z, e, list] of [[58, -1, 'hf'], [60, 1, 'ffr'], [80, 1, 'fr'], [84, -1, 'fh'], [16, 1, 'fr'], [30, -1, 'rf'], [-9, -1, 'fr'], [-22, 1, 'rrf'], [-52, 1, 'hf'], [-50, -1, 'frf'], [-72, -1, 'hr'], [-73, 1, 'fr'], [108, 1, 'hf'], [-100, -1, 'fh']]) {
    const L = { f: 7, h: 11.6, r: 4 }, all = [...list].reduce((a, c) => a + L[c], 0); let at = z - all / 2; for (let j = 0; j < all - 3; j += 4) on(at + 3 + j, e * (H - 0.45), 0, () => { k.box(0, 0.08, 0, 0.9, 0.14, 4, '#b99a6e'); hbPost(k, -e * 0.5, 1.6); }, 0);
    for (const c of list) { const m = at + L[c] / 2; at += L[c]; n++; on(m, e * (H - (c === 'h' ? 2.3 : c === 'f' ? 2 : 1.65)), c === 'h' || n % 2 ? 0 : Math.PI, (q) => ({ f: caFelucca, h: caHouse, r: caRow })[c](q, n)); }
  }
  for (const [z, e] of [[7.5, 1], [9, -1], [36.5, 1], [-28, -1], [-4, 1], [47.5, 1], [71, 1], [-39.5, -1], [-63, 1], [94, -1], [-62, -1], [23, -1]]) { on(z, e * (H - 0.75), 0, () => caReeds(k, 11, r), 0); on(z + 1.5, e * (H - 1.9), 0, () => caLotus(k, 7, r), -0.1); }
};

/* ---------- Kyoto: decks on stilts over the river, where one eats on summer evenings; pleasure boats, a barge with sake ---------- */
function kyDeck(k, len, i) {      /* its floor is as high as the quay, which is at -x */
  const W = KY.woodD, L = '#c8a06c', y = 1.58, n = Math.round(len / 2); k.box(0, y - 0.1, 0, 2.2, 0.12, len, L); for (let j = 0; j < len * 2; j++) k.box(0, y + 0.02, -len / 2 + 0.25 + j * 0.5, 2.2, 0.012, 0.05, '#a87f50'); for (let j = 0; j <= n; j++) { const z = (j - n / 2) * (len - 0.3) / n; k.box(0.95, -0.4, z, 0.12, y + 0.95, 0.12, W); k.box(-0.8, -0.4, z, 0.12, y + 0.3, 0.12, W); k.beam([0.95, 0.5, z], [-0.8, y - 0.2, z], 0.07, W); }
  k.box(0.97, y + 0.48, 0, 0.07, 0.07, len, W); k.box(0.97, y + 0.22, 0, 0.04, 0.04, len, W); for (const e of [-1, 1]) { k.box(0, y + 0.48, e * (len / 2 - 0.05), 1.9, 0.07, 0.07, W); }
  for (let j = 0; j < n; j++) { const z = (j - (n - 1) / 2) * len / n; k.box(0.05, y, z, 0.8, 0.26, 0.55, '#8a3b2c'); k.box(0.05, y + 0.26, z, 0.12, 0.08, 0.3, '#f4efe4'); for (const e of [-1, 1]) { k.box(0.05, y + 0.02, z + e * 0.55, 0.42, 0.08, 0.36, e > 0 ? '#c4475a' : '#3a4f8f'); if ((j + e + i) % 3) { k.box(0.05, y + 0.1, z + e * 0.58, 0.36, 0.46, 0.26, ['#e8b8c8', '#5a8f6a', '#f0ead8', '#7a5a9a'][(j * 2 + e + i + 1) % 4]); k.box(0.05, y + 0.58, z + e * 0.58, 0.24, 0.25, 0.24, '#f0c09a'); k.box(0.05, y + 0.78, z + e * 0.6, 0.27, 0.1, 0.28, '#2d2a2e'); } } }
  k.lit(-1.75, () => { for (let j = 0; j <= n * 2; j++) k.ball(0.97, y + 0.78, (j / (n * 2) - 0.5) * (len - 0.4), 0.11, j % 2 ? '#fff3da' : '#ff5a44', { detail: 0, sy: 1.25 }); }); for (let j = 0; j < n; j += 2) k.mark(0.4, y + 0.8, (j - (n - 1) / 2) * len / n, '#ff9a5a', 0.85);
}
function kyBoat(k, i) {      /* a pleasure boat under its roof */
  const W = KY.woodD; hbHull(k, { L: 5.6, W: 1.5, H: 0.6, bow: 0.5, back: 0.2, stern: 0.7, deck: 0.45, sharp: 2.8, lean: 0.6, cols: ['#5b3a28', '#c9a06a', '#8a5a38', W], inner: '#c9a06a' }); for (const x of [-0.6, 0.6]) for (const z of [-1.7, -0.3, 1.1]) k.box(x, 0.46, z, 0.07, 1.05, 0.07, W); for (const d of [-1, 1]) { k.box(d * 0.36, 1.66, -0.3, 0.84, 0.07, 3.7, i % 2 ? KY.tile : '#7a4a36', { rz: -d * 0.4 }); k.box(d * 0.62, 1.28, -0.3, 0.04, 0.22, 3, '#fbf6e6'); }
  k.box(0, 1.8, -0.3, 0.16, 0.1, 3.8, W); k.lit(-1.75, () => { for (const d of [-1, 1]) for (let j = 0; j < 4; j++) k.ball(d * 0.78, 1.3, -1.8 + j, 0.11, j % 2 ? '#fff3da' : '#ff5a44', { detail: 0, sy: 1.25 }); }); k.box(0, 0.48, -0.3, 0.5, 0.22, 2, '#a8663c'); k.mark(0, 1.2, -0.3, '#ff9a5a', 0.7);
}
function kyBarge(k) {      /* takasebune: flat, with casks of sake in straw */
  hbHull(k, { L: 5, W: 1.25, H: 0.42, bow: 0.5, back: 0.25, stern: 0.6, deck: 0.22, sharp: 3, lean: 0.8, cols: ['#8f6a45', '#d8b27c', '#c99a62', '#a87a48'], inner: '#dcb986' }); for (const [x, y, z] of [[-0.26, 0.24, -0.9], [0.26, 0.24, -0.9], [-0.26, 0.24, -0.3], [0.26, 0.24, -0.3], [0, 0.66, -0.6], [0, 0.24, 0.4]]) { k.cyl(x, y, z, 0.24, 0.24, 0.42, 8, '#efe2c0'); k.cyl(x, y + 0.14, z, 0.25, 0.25, 0.12, 8, '#c4475a'); } k.beam([0.4, 0.4, -1.6], [0.45, 0.4, 1.9], 0.05, '#d9b86a');
}
KYOTO_THEME.harbour = (k) => {
  const H = RIVER_HALF, on = hbOn(k), r = rng(72); let n = 0; for (const [z, e, len] of [[20, -1, 8], [-12, -1, 10], [44, -1, 10], [58, -1, 8], [-42, -1, 8], [-56, -1, 10], [74, 1, 8], [-70, 1, 8], [49, 1, 6]]) on(z, e * (H - 0.95), e > 0 ? Math.PI : 0, (q) => kyDeck(q, len, n++), 0);
  for (const [z, e, c] of [[27.5, 1, 0], [-1, 1, 1], [-22, 1, 1], [40, 1, 0], [66, -1, 1], [-37, 1, 0], [-50, 1, 1], [84, -1, 0], [-80, -1, 1]]) { on(z, e * (H - 0.25), 0, () => { k.box(0, 0.08, 0, 0.5, 0.14, 4.4, '#b99a6e'); hbPost(k, -e * 0.28, 2, KY.woodD); hbPost(k, -e * 0.28, -2, KY.woodD); }, 0); on(z, e * (H - 1.35), n % 2 ? 0 : Math.PI, (q) => c ? kyBarge(q) : kyBoat(q, n)); n++; }
  for (const [z, e] of [[12, 1], [15, 1], [-6, -1], [-17, 1], [38, -1], [53, 1], [-34, -1], [-62, 1], [70, -1], [-26, 1]]) on(z, e * (H - 1), 0, () => caLotus(k, 8, r, z % 2 ? '#ffffff' : '#f0a8c8'), -0.1);
};
