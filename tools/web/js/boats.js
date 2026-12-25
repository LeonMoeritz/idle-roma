/* The boats on the rivers, two for every city, and what the water does behind them. Each looks along +z; y = 0.2 is about where the water stands.
   Their course and how they turn: _sail() in scripts/extras.gd. A city names its two in its theme as `boat(q, i)`. */
const BO = { skin: ['#f3c39b', '#e3a878', '#b9805a', '#f6cfae'], hair: ['#4a3426', '#2d2a2c', '#8a5a34', '#d9b26a'], cloth: ['#3f7fc4', '#e0625c', '#f2b84b', '#5aa469', '#e98fb0', '#f4efe4', '#7a62b0'], deck: '#d6a970', plank: '#b9854f', glass: '#a9d5e3', dark: '#3a4350' };
/* A hull with a round bow: rows of planks from under the water up to the rail, a deck inside, a rim on top.
   o: L, W = length and width; H = how high its side is; bow, back = how much it rises there; stern = how wide it still is at the end (0 = pointed);
   deck = height of the deck; cols = [under water, stripe, side, rim]; n = pieces along it */
function boHull(q, o) {
  const N = o.n || 14, [low, stripe, side, rim] = o.cols, st = o.stern == null ? 0.7 : o.stern, mid = o.mid || 0.45, S = [];
  for (let i = 0; i <= N; i++) {
    const u = i / N, h = o.W / 2 * (u < mid ? st + (1 - st) * Math.sin(u / mid * Math.PI / 2) : Math.pow(Math.max(0, 1 - Math.pow((u - mid) / (1 - mid), o.sharp || 2.2)), 0.8)), w = Math.max(0.035, h);
    const top = o.H + (o.bow || 0) * Math.pow(Math.max(0, (u - 0.5) / 0.5), 2) + (o.back || 0) * Math.pow(Math.max(0, (0.35 - u) / 0.35), 2), z = o.L * (u - 0.5), lean = (o.lean == null ? 0.35 : o.lean) * Math.pow(Math.max(0, (u - 0.7) / 0.3), 2);
    S.push([[w * 0.6, -0.2, z - lean], [w * 0.88, 0.28, z - lean * 0.6], [w * 0.92, 0.38, z - lean * 0.5], [w, top - 0.1, z], [w + 0.05, top - 0.1, z + 0.02], [w + 0.05, top, z + 0.02], [Math.max(0.01, w - 0.07), top, z - 0.02], [Math.max(0.01, w - 0.07), Math.min(top, o.deck), z - 0.02]]);
  }
  const col = [low, stripe, side, rim, rim, rim, o.inner || side];
  for (let i = 0; i < N; i++) for (let r = 0; r < 7; r++) for (const d of [-1, 1]) {
    const P = [S[i][r], S[i + 1][r], S[i + 1][r + 1], S[i][r + 1]].map(([x, y, z]) => [d * x, y, z]), m = [0, 1, 2].map((k) => (P[0][k] + P[2][k]) / 2);
    trFace(q, P, col[r], r === 6 ? [m[0] + d * 3, m[1], m[2]] : r === 3 || r === 5 ? [m[0] + (r === 3 ? 0 : 0), m[1] + (r === 3 ? 3 : -3), m[2]] : [0, m[1], m[2] - (i > N * 0.7 ? 1 : 0)]);
  }
  for (let i = 0; i < N; i++) { const a = S[i][7], b = S[i + 1][7]; trFace(q, [[-a[0], a[1], a[2]], [a[0], a[1], a[2]], [b[0], b[1], b[2]], [-b[0], b[1], b[2]]], i % 2 ? BO.deck : (o.board || '#cf9f66'), [0, -9, a[2]]); }
  if (st > 0.05) { const A = S[0]; for (let r = 0; r < 4; r++) trFace(q, [[-A[r][0], A[r][1], A[r][2]], [A[r][0], A[r][1], A[r][2]], [A[r + 1][0], A[r + 1][1], A[r + 1][2]], [-A[r + 1][0], A[r + 1][1], A[r + 1][2]]], col[r], [0, A[r][1], 9]); trFace(q, [[-A[5][0], A[5][1], A[5][2]], [A[5][0], A[5][1], A[5][2]], [A[6][0], A[7][1], A[6][2]], [-A[6][0], A[7][1], A[6][2]]], o.inner || side, [0, A[6][1], -9]); }
  return S;
}
/* Somebody on board. y = the bench or the deck; o: ry, stand, arms = where the hands are [x, y, z] from the shoulders, hat = fn(k) */
function boMan(q, x, y, z, i, o = {}) {
  const skin = o.skin || BO.skin[i % 4], shirt = o.shirt || BO.cloth[i % 7], legs = o.legs || (i % 2 ? '#46566e' : '#6b5a4c'), up = o.stand ? 0.42 : 0;
  q.at(x, y, z, o.ry || 0, (k) => {
    if (o.stand) for (const d of [-0.09, 0.09]) k.box(d, 0, 0, 0.14, 0.44, 0.15, legs); else { k.box(0, 0, 0.12, 0.32, 0.13, 0.4, legs); k.box(0, -0.28, 0.27, 0.28, 0.3, 0.11, legs); }
    k.box(0, up, 0, 0.36, 0.46, 0.23, shirt, { taper: 0.82 });
    for (const d of [-1, 1]) { const h = o.arms ? [d * Math.abs(o.arms[0]), up + 0.38 + o.arms[1], o.arms[2]] : [d * 0.17, up + 0.12, 0.24]; k.beam([d * 0.18, up + 0.38, 0], h, 0.085, shirt); }
    k.ball(0, up + 0.63, 0, 0.18, skin); if (o.hat) k.at(0, up + 0.66, 0, 0, o.hat); else k.dome(0, up + 0.64, -0.02, 0.2, 0.18, 7, BO.hair[(i * 3 + 1) % 4], { rings: 2 });
  }, o.s || 1);
}
const boStraw = (k) => { k.cyl(0, 0.06, 0, 0.1, 0.32, 0.12, 8, '#e8cf8f'); }, boCap = (c) => (k) => { k.cyl(0, 0.04, 0, 0.17, 0.2, 0.13, 7, c); k.box(0, 0.04, 0.17, 0.24, 0.03, 0.14, BO.dark); };
/* A railing along x = both sides from z0 to z1; a string of small lamps; a lifebelt; a cloth roof in stripes */
function boRail(q, w, y, z0, z1, h, col, gap = 0.7) { const n = Math.max(1, Math.round((z1 - z0) / gap)); for (const d of [-1, 1]) { for (let i = 0; i <= n; i++) q.box(d * w, y, z0 + (z1 - z0) * i / n, 0.05, h, 0.05, col); for (const e of [0.5, 1]) q.box(d * w, y + h * e, (z0 + z1) / 2, 0.055, 0.045, z1 - z0, col); } }
function boString(q, a, b, n, sag, col = '#ffe2a0') { const P = (t) => [0, 1, 2].map((k) => a[k] + (b[k] - a[k]) * t - (k === 1 ? sag * 4 * t * (1 - t) : 0)); for (let i = 0; i < n; i++) { q.beam(P(i / n), P((i + 1) / n), 0.025, BO.dark); if (i) q.lit(-1.9, () => q.ball(...P(i / n), 0.075, col, { detail: 0 })); } }
function boRing(q, x, y, z, ry) { q.at(x, y, z, ry, (k) => { k.torus(0, 0, 0, 0.17, 0.055, 8, '#f4f0e6', { rx: Math.PI / 2 }); for (const a of [0.25, 0.75]) k.box(Math.cos(a * 6.283) * 0.17 - 0.0, Math.sin(a * 6.283) * 0.17 - 0.06, 0, 0.13, 0.12, 0.13, '#d8453a'); }); }
function boAwning(q, y, z0, z1, w, rise, a, b, n = 8) { for (let i = 0; i < n; i++) { const p = z0 + (z1 - z0) * i / n, r = z0 + (z1 - z0) * (i + 1) / n, c = i % 2 ? a : b; for (const d of [-1, 1]) { q.box(d * w / 4, y + rise / 2, (p + r) / 2, Math.hypot(w / 2, rise) + 0.02, 0.05, r - p, c, { rz: -d * Math.atan2(rise, w / 2) }); q.box(d * (w / 2), y - 0.15, (p + r) / 2, 0.03, 0.18, r - p, i % 2 ? b : a); } } }
/* A cabin with a row of windows: walls, glass, posts between, a roof that stands out */
function boCabin(q, y, z0, z1, w, h, wall, roof, o = {}) {
  const L = z1 - z0, m = (z0 + z1) / 2, sill = o.sill == null ? 0.32 : o.sill, n = Math.max(2, Math.round(L / (o.step || 0.8))), t = o.head || 0.1;
  q.box(0, y, m, w, sill, L, wall); q.lit(-0.03, () => q.box(0, y + sill, m, w - 0.08, h - sill - t, L - 0.08, o.glass || BO.glass)); q.box(0, y + h - t, m, w, t, L, wall);
  for (const d of [-1, 1]) for (let i = 0; i <= n; i++) q.box(d * (w / 2 - 0.02), y + sill, z0 + 0.04 + (L - 0.08) * i / n, 0.07, h - sill - t, 0.07, wall);
  for (const e of [z0, z1]) q.box(0, y + sill, e, 0.07, h - sill - t, 0.07, wall);
  q.box(0, y + h, m, w + 0.22, 0.07, L + 0.26, roof);
}
/* An old tyre on the outside of a hull (H = what boHull gave back), d = -1 or 1 */
const boTyre = (q, H, d, y, z) => { let i = 0; while (i < H.length - 2 && H[i + 1][3][2] < z) i++; const a = H[i][3], b = H[i + 1][3], t = (z - a[2]) / (b[2] - a[2]), x = a[0] + (b[0] - a[0]) * t; q.torus(d * (x + 0.05), y, z, 0.15, 0.06, 7, '#2f3338', { rz: Math.PI / 2, ry: d * Math.atan2(b[0] - a[0], b[2] - a[2]) }); };

/* Rome: the round trip boat of the Tiber, and an old wooden gozzo with fruit and flowers for the market */
function boRome(q, i) {
  if (!i) {
    const H = boHull(q, { L: 7.2, W: 2.4, H: 0.95, bow: 0.4, back: 0.05, stern: 0.78, deck: 0.62, cols: ['#8f2f2a', '#f6efe0', '#fbf7ee', '#b8403a'] });
    boCabin(q, 0.62, -0.7, 2.0, 1.75, 1.15, '#fbf7ee', '#b8403a'); q.box(0, 1.84, 0.65, 1.3, 0.05, 2.3, '#f6efe0'); q.box(0, 1.85, 1.5, 0.5, 0.16, 0.3, BO.dark);
    for (const x of [-0.92, 0.92]) for (const z of [-3.05, -1.0]) q.cyl(x, 0.62, z, 0.035, 0.035, 1.3, 5, '#e9dcc0'); boAwning(q, 1.98, -3.2, -0.72, 2.1, 0.22, '#f6efe0', '#c94a40');
    for (const z of [-2.7, -1.9]) { q.box(0, 0.62, z, 1.7, 0.32, 0.34, BO.plank); for (let k = 0; k < 3; k++) if (k + z !== 1 - 1.9) boMan(q, -0.55 + k * 0.55, 0.94, z, k + (z < -2 ? 0 : 4)); }
    boMan(q, 0.15, 0.62, 2.5, 5, { stand: 1, ry: -0.9, arms: [0.14, 0.22, 0.26] }); boRail(q, 0.98, 0.95, -3.4, -0.8, 0.32, '#f4e6c4');
    q.flag(0, 0.95, -3.5, 1.3, '#2f9e57', { w: 0.75, fh: 0.45, stripe: C.white, ry: Math.PI / 2 }); boRing(q, 0.9, 1.05, 0.1, Math.PI / 2); boRing(q, -0.9, 1.05, 0.1, -Math.PI / 2); for (const d of [-1, 1]) for (const z of [-2, 0, 1.4]) boTyre(q, H, d, 0.6, z);
    q.lit(-2, () => q.ball(0, 2.0, 2.05, 0.09, '#fff1c4', { detail: 0 })); boString(q, [0, 2.3, -3.1], [0, 2.0, 1.9], 7, 0.02);
  } else {
    boHull(q, { L: 5.2, W: 1.75, H: 0.72, bow: 0.5, back: 0.3, stern: 0.25, deck: 0.42, cols: ['#2d5f73', '#f3e6c6', '#3c8fa3', '#c98f4e'], inner: '#e9d5a8' });
    for (const z of [-1.5, 0.95]) q.box(0, 0.66, z, 1.5, 0.07, 0.3, BO.plank); boMan(q, 0.1, 0.73, -1.55, 1, { shirt: '#f4efe4', hat: boStraw, arms: [0.12, 0.02, -0.4] }); q.beam([0.1, 0.95, -1.95], [0, 0.72, -2.55], 0.06, BO.plank); q.box(0, 0, -2.66, 0.07, 0.75, 0.24, BO.plank);
    boMan(q, 0.35, 0.73, 0.95, 4, { ry: 0.4 });
    [['#e8623c', -0.42, -0.7], ['#f2b84b', 0.38, -0.7], ['#7fb548', -0.4, -0.1], ['#d8453a', 0.4, -0.1]].forEach(([c, x, z], j) => { q.box(x, 0.42, z, 0.62, 0.26, 0.46, '#c99a5c'); for (let k = 0; k < 5; k++) q.ball(x - 0.2 + (k % 3) * 0.2, 0.72, z - 0.1 + (k > 2 ? 0.2 : 0), 0.12, c, { detail: 0 }); });
    for (const x of [-0.35, 0.3]) { q.cyl(x, 0.42, 1.55, 0.17, 0.12, 0.26, 7, '#c86a3f'); for (let k = 0; k < 5; k++) q.ball(x + Math.cos(k * 1.26) * 0.12, 0.78, 1.55 + Math.sin(k * 1.26) * 0.12, 0.1, k % 2 ? '#e85d8a' : '#fff4e2', { detail: 0 }); q.ball(x, 0.72, 1.55, 0.17, C.leaf, { detail: 0 }); }
    for (const x of [-0.78, 0.78]) for (const z of [-0.95, 0.45]) q.cyl(x, 0.6, z, 0.03, 0.03, 1.35, 5, BO.plank); boAwning(q, 1.9, -1.1, 0.6, 1.75, 0.3, '#f6efe0', '#d9783c', 6); q.lit(-2, () => q.ball(0, 1.72, 0.55, 0.1, '#ffd98f', { detail: 0 }));
  }
}
/* Paris: a bateau-mouche under glass, and a peniche somebody lives on */
function boParis(q, i) {
  if (!i) {
    boHull(q, { L: 9.6, W: 2.9, H: 0.86, bow: 0.4, stern: 0.86, deck: 0.55, n: 16, mid: 0.55, sharp: 2.6, cols: ['#8a2f38', '#f4efe4', '#fbfaf5', '#c23c40'], board: '#c79a63' });
    boCabin(q, 0.55, -1.5, 3.0, 2.2, 1.0, '#fbfaf5', '#fbfaf5', { sill: 0.28, step: 0.75 }); q.lit(-0.03, () => q.box(0, 1.6, 0.75, 1.75, 0.2, 4.1, '#bfe3ee', { taper: 0.86 })); for (let k = 0; k < 6; k++) q.box(0, 1.6, -1.2 + k * 0.78, 1.72, 0.225, 0.06, '#fbfaf5', { taper: 0.88 });
    for (let r = 0; r < 4; r++) { const z = -4.0 + r * 0.66; for (const x of [-0.62, 0.62]) { q.box(x, 0.55, z, 0.95, 0.3, 0.3, '#e07a3c'); q.box(x, 0.85, z - 0.16, 0.95, 0.3, 0.06, '#e07a3c'); } for (let k = 0; k < 4; k++) if ((r * 4 + k) % 5 !== 2) boMan(q, [-0.85, -0.4, 0.4, 0.85][k], 0.85, z + 0.02, r * 4 + k, { arms: (r + k) % 6 === 3 ? [0.1, 0.24, 0.22] : null }); }
    boRail(q, 1.28, 0.86, -4.5, -1.6, 0.36, '#e9e4d6'); q.at(0, 0.55, 3.55, 0, (k) => { k.box(0, 0, 0, 0.7, 0.5, 0.35, '#fbfaf5'); boMan(k, 0, 0, -0.32, 9, { stand: 1, shirt: '#2f4f86', hat: boCap('#f7f5ee'), arms: [0.16, 0, 0.3] }); });
    tricolore(q, 0, 0.86, -4.65, 1.6, 0.8, Math.PI / 2); for (const d of [-1, 1]) { boRing(q, d * 1.13, 1.0, -1.2, d * Math.PI / 2); for (let k = 0; k < 6; k++) q.lit(-1.9, () => q.ball(d * 1.24, 1.66, -1.4 + k * 0.86, 0.07, '#ffe7ad', { detail: 0 })); }
    for (const d of [-0.5, 0.5]) q.lit(-2.2, () => q.ball(d, 1.78, 2.95, 0.12, '#fff6d8', { detail: 0 })); boString(q, [0, 1.85, -1.5], [0, 2.3, -4.6], 7, 0.12);
  } else {
    const H = boHull(q, { L: 9.0, W: 2.6, H: 0.95, bow: 0.45, back: 0.15, stern: 0.6, deck: 0.72, n: 14, mid: 0.6, sharp: 3, cols: ['#3a3f45', '#e9dfc6', '#2f5d52', '#d9a441'], board: '#b98a58' });
    boCabin(q, 0.72, -0.6, 2.7, 1.7, 0.62, '#f1e7d2', '#2f5d52', { sill: 0.16, step: 0.82 }); boCabin(q, 0.72, -2.7, -1.0, 1.6, 1.3, '#a8573d', '#f1e7d2', { sill: 0.5, step: 0.6 });
    q.cyl(0.45, 1.4, 0.1, 0.07, 0.07, 0.55, 6, BO.dark); q.cyl(0.45, 1.95, 0.1, 0.05, 0.12, 0.08, 6, BO.dark); q.lit(-1.6, () => q.box(0, 1.41, 1.5, 0.7, 0.05, 0.7, '#ffe0a0'));
    for (let k = 0; k < 6; k++) { const x = k % 2 ? 0.62 : -0.62, z = 0.0 + (k >> 1) * 1.05; q.box(x, 1.41, z, 0.2, 0.15, 0.62, '#a8573d'); for (let e = 0; e < 3; e++) { q.ball(x, 1.62, z - 0.2 + e * 0.2, 0.13, e % 2 ? C.leaf : '#6fae4c', { detail: 0 }); q.ball(x, 1.72, z - 0.2 + e * 0.2, 0.07, ['#e85d8a', '#f4d35e', '#fff4e2'][(k + e) % 3], { detail: 0 }); } }
    q.cyl(-0.05, 0.72, 3.2, 0.04, 0.05, 0.5, 6, BO.dark); q.cyl(-0.05, 1.2, 3.2, 0.36, 0.36, 0.05, 9, '#f4efe4'); boMan(q, -0.05, 1.02, 3.66, 2, { ry: Math.PI, shirt: '#f4efe4' }); q.box(-0.05, 0.72, 3.68, 0.34, 0.3, 0.3, BO.plank);
    boMan(q, 0.1, 0.72, -3.15, 1, { stand: 1, shirt: '#3f5f8f', hat: boCap('#2f3f5c'), arms: [0.17, 0, 0.3] }); q.torus(0.1, 1.42, -2.78, 0.2, 0.03, 9, BO.plank, { rx: Math.PI / 2 }); 
    /* a bicycle against the wheelhouse, a rope, laundry */
    q.at(-0.98, 0.98, -1.75, Math.PI / 2, (k) => { for (const x of [-0.36, 0.36]) k.torus(x, 0, 0, 0.24, 0.03, 9, BO.dark, { rx: Math.PI / 2 }); k.beam([-0.36, 0, 0], [-0.1, 0.36, 0], 0.04, '#d8453a'); k.beam([-0.1, 0.36, 0], [0.28, 0.36, 0], 0.04, '#d8453a'); k.beam([0.28, 0.42, 0], [0.36, 0, 0], 0.04, '#d8453a'); k.beam([0, 0, 0], [0.28, 0.36, 0], 0.04, '#d8453a'); });
    q.torus(0.6, 0.76, 3.0, 0.2, 0.06, 8, '#d9c08c'); tricolore(q, 0, 0.95, -4.3, 1.3, 0.7, Math.PI / 2); for (const d of [-1, 1]) for (const z of [-2.6, -0.6, 1.4]) boTyre(q, H, d, 0.62, z); boString(q, [0, 2.1, -1.0], [0, 1.6, 4.0], 8, 0.1);
  }
}
/* Cairo: a felucca under its sail, and a painted taxi boat of the Nile with lamps */
function boCairo(q, i) {
  if (!i) {
    boHull(q, { L: 6.6, W: 2.1, H: 0.78, bow: 0.55, back: 0.2, stern: 0.6, deck: 0.45, cols: ['#7b4a34', '#2f8f9e', '#fff8ea', '#2f8f9e'], inner: '#e9d5a8' });
    q.cyl(0, 0.45, 1.0, 0.055, 0.09, 4.4, 7, EG.wood); const A = [0, 1.25, 2.95], B = [0, 7.6, -0.9]; q.beam(A, B, 0.085, EG.wood);
    /* the sail in strips, full of wind */
    const Q = (u, v) => { const t = [A, B, [0, 1.05, -2.5]], a = [0, 1, 2].map((k) => t[0][k] + (t[1][k] - t[0][k]) * u), b = [0, 1, 2].map((k) => t[0][k] + (t[1][k] - t[0][k]) * u * 0.02 + (t[2][k] - t[0][k]) * u * 0.98), p = [0, 1, 2].map((k) => a[k] + (b[k] - a[k]) * v); p[0] = 0.95 * Math.sin(Math.PI * Math.min(1, v * 0.85 + 0.05)) * Math.sin(Math.PI * Math.min(0.92, u * 0.85 + 0.05)); return p; };
    for (let u = 0; u < 7; u++) for (let v = 0; v < 5; v++) { const P = [Q(u / 7, v / 5), Q((u + 1) / 7, v / 5), Q((u + 1) / 7, (v + 1) / 5), Q(u / 7, (v + 1) / 5)], c = u === 5 ? '#e8b04a' : (u + v) % 2 ? '#fffaf0' : '#f7eeda'; for (const d of [-1, 1]) { const o = P.map((p) => [p[0] + d * 0.012, p[1], p[2]]); trFace(q, u ? o : [o[0], o[1], o[2]], c, [-d * 30, P[0][1], P[0][2]]); } }
    q.beam([0, 1.05, -2.5], [0.1, 0.8, -2.9], 0.03, '#d9c08c');
    for (const d of [-1, 1]) { q.box(d * 0.68, 0.45, -0.7, 0.36, 0.26, 2.6, '#c9674a'); for (let k = 0; k < 4; k++) q.box(d * 0.84, 0.72, -1.75 + k * 0.7, 0.1, 0.24, 0.5, ['#f2b84b', '#2f8f9e', '#e0625c', '#f4efe4'][k]); for (let k = 0; k < 3; k++) if (k + d !== 0) boMan(q, d * 0.62, 0.72, -1.55 + k * 0.85, k + d + 2, { ry: -d * Math.PI / 2 }); }
    boMan(q, 0.1, 0.62, -2.75, 2, { stand: 1, shirt: '#f4efe4', legs: '#f4efe4', skin: '#b9805a', hat: (k) => { k.cyl(0, 0.02, 0, 0.15, 0.2, 0.16, 8, '#fff8ea'); }, arms: [0.1, -0.1, -0.3] }); q.beam([0.1, 0.95, -3.0], [0, 0.85, -3.5], 0.06, EG.wood); q.box(0, -0.1, -3.45, 0.08, 1.0, 0.36, EG.wood);
    q.box(0, 0.45, -0.7, 0.4, 0.3, 0.8, EG.wood); q.cyl(0, 0.75, -0.7, 0.05, 0.1, 0.2, 7, '#e8b04a'); q.lit(-2, () => q.ball(0, 1.35, 2.9, 0.12, '#ffce7a', { detail: 0 }));
  } else {
    const H = boHull(q, { L: 6.6, W: 2.2, H: 0.85, bow: 0.7, back: 0.15, stern: 0.72, deck: 0.5, cols: ['#a03a34', '#f4d35e', '#2f8f9e', '#e8623c'], inner: '#f4e2b4' });
    for (let k = 0; k < 7; k++) for (const d of [-1, 1]) q.box(d * 1.08, 0.5, -2.4 + k * 0.62, 0.06, 0.2, 0.2, k % 2 ? '#f4d35e' : '#fff8ea', { rx: Math.PI / 4 });
    for (const x of [-0.88, 0.88]) for (const z of [-2.7, -0.9, 1.1]) q.cyl(x, 0.8, z, 0.04, 0.04, 1.25, 6, '#fff8ea'); boAwning(q, 2.05, -2.9, 1.3, 2.05, 0.28, '#fff3d6', '#c8452f', 10);
    for (const d of [-1, 1]) { q.box(d * 0.74, 0.5, -0.9, 0.36, 0.26, 3.3, '#d9783c'); for (let k = 0; k < 4; k++) if ((k * 2 + d) % 3) boMan(q, d * 0.66, 0.77, -2.25 + k * 0.85, k * 2 + d + 1, { ry: -d * Math.PI / 2 }); for (let k = 0; k < 6; k++) q.lit(-1.9, () => q.ball(d * 1.02, 1.84, -2.7 + k * 0.76, 0.09, ['#ff9a4d', '#6fd0ff', '#ffe08a', '#ff7aa8', '#8fe08a', '#ffb347'][k], { detail: 0 })); }
    q.box(0, 0.5, 1.75, 0.8, 0.55, 0.3, '#fff8ea'); boMan(q, 0, 0.5, 1.4, 6, { stand: 1, shirt: '#8fb7d6', legs: '#8fb7d6', skin: '#b9805a', arms: [0.16, 0, 0.3] }); q.flag(0, 0.95, -3.2, 1.5, '#ce3b32', { w: 0.7, fh: 0.42, ry: Math.PI / 2, stripe: C.white }); for (const d of [-1, 1]) for (const z of [-1.8, 0]) boTyre(q, H, d, 0.55, z);
  }
}
/* Kyoto: a yakatabune with its paper lanterns, and the long flat boat of the Hozu with three boatmen */
function boKyoto(q, i) {
  const W = KY.woodD, L = '#c08a52';
  if (!i) {
    boHull(q, { L: 6.8, W: 2.0, H: 0.72, bow: 0.55, back: 0.2, stern: 0.7, deck: 0.5, sharp: 2.8, lean: 0.7, cols: ['#5b3a28', '#c9a06a', '#8a5a38', W], inner: '#c9a06a' });
    q.box(0, 0.5, -0.3, 1.5, 0.08, 4.0, '#b7bf7c'); for (const x of [-0.8, 0.8]) for (const z of [-2.3, -0.95, 0.4, 1.7]) q.box(x, 0.66, z, 0.08, 1.2, 0.08, W);
    for (const d of [-1, 1]) { q.box(d * 0.8, 0.66, -0.3, 0.06, 0.3, 4.0, L); q.box(d * 0.8, 1.55, -0.3, 0.05, 0.3, 4.0, '#fbf6e6'); for (let k = 0; k < 9; k++) q.box(d * 0.815, 1.55, -2.1 + k * 0.45, 0.05, 0.3, 0.03, W); }
    for (const d of [-1, 1]) { q.box(d * 0.33, 2.12, -0.3, 0.76, 0.07, 4.7, KY.tile, { rz: -d * 0.5 }); q.box(d * 0.84, 1.87, -0.3, 0.5, 0.07, 4.9, KY.tile, { rz: -d * 0.22 }); for (let k = 0; k < 11; k++) { q.box(d * 0.33, 2.17, -2.55 + k * 0.45, 0.76, 0.05, 0.07, KY.tileD || '#3b4658', { rz: -d * 0.5 }); q.box(d * 0.84, 1.92, -2.55 + k * 0.45, 0.5, 0.05, 0.07, KY.tileD || '#3b4658', { rz: -d * 0.22 }); } }
    q.box(0, 2.3, -0.3, 0.2, 0.13, 4.95, W); for (const e of [-2.5, 1.9]) { trFace(q, [[-0.62, 1.94, e], [0.62, 1.94, e], [0, 2.3, e]], '#fbf6e6', [0, 2, -0.3]); q.box(0, 2.3, e + Math.sign(e) * 0.3, 0.26, 0.24, 0.1, KY.red); }
    for (const d of [-1, 1]) for (let k = 0; k < 6; k++) { q.lit(-1.75, () => q.ball(d * 1.0, 1.62, -2.3 + k * 0.8, 0.13, k % 2 ? '#fff3da' : '#ff5a44', { sy: 1.25 })); q.cyl(d * 1.0, 1.77, -2.3 + k * 0.8, 0.06, 0.06, 0.05, 6, W); }
    q.box(0, 0.58, -0.3, 0.6, 0.28, 2.9, '#a8663c'); for (let k = 0; k < 4; k++) q.cyl((k % 2 ? 0.12 : -0.12), 0.86, -1.35 + k * 0.7, 0.07, 0.05, 0.07, 6, k % 2 ? '#f4efe4' : '#5a8f8a');
    for (const d of [-1, 1]) for (let k = 0; k < 3; k++) if (k !== 1 || d > 0) boMan(q, d * 0.52, 0.6, -1.4 + k * 1.05, k * 2 + d + 1, { ry: -d * Math.PI / 2, shirt: ['#3a4f8f', '#c4475a', '#e8b8c8', '#5a8f6a', '#f0ead8', '#7a5a9a'][(k * 2 + d + 1) % 6] });
    boMan(q, 0, 0.56, -2.85, 1, { stand: 1, shirt: '#2f4a7a', legs: '#2d3448', hat: boStraw, arms: [0.12, 0.05, 0.26] }); q.beam([0.25, 1.5, -2.5], [0.55, -0.2, -3.7], 0.05, L);
    q.lit(-1.75, () => q.ball(0, 1.4, 2.75, 0.19, '#ff5a44', { sy: 1.25 })); q.beam([0, 0.8, 2.6], [0, 1.85, 2.75], 0.05, W);
  } else {
    boHull(q, { L: 7.0, W: 1.6, H: 0.6, bow: 0.7, back: 0.35, stern: 0.55, deck: 0.34, sharp: 3, lean: 0.9, cols: ['#8f6a45', '#d8b27c', '#c99a62', '#a87a48'], inner: '#dcb986' });
    for (let k = 0; k < 4; k++) { const z = -1.5 + k * 0.85; q.box(0, 0.5, z, 1.36, 0.1, 0.34, '#c0453a'); for (const x of [-0.36, 0.36]) if (k * 2 + (x > 0) !== 5) boMan(q, x, 0.6, z, k * 2 + (x > 0), k === 2 ? { hat: boStraw } : {}); }
    const coat = { stand: 1, shirt: '#2f5aa0', legs: '#2d3448', hat: boStraw }; boMan(q, -0.15, 0.5, 2.45, 0, { ...coat, ry: 0.5, arms: [0.16, 0.2, 0.24] }); q.beam([-0.1, 2.3, 2.6], [0.95, -0.2, 3.0], 0.045, '#d9b86a'); boMan(q, 0.1, 0.42, -2.75, 2, { ...coat, arms: [0.12, 0, -0.26] }); q.beam([0.1, 1.05, -2.9], [0.2, -0.1, -4.1], 0.06, L); q.box(0.2, -0.12, -4.0, 0.06, 0.3, 0.6, L);
    q.at(0, 0.62, 3.2, 0, (k) => { k.beam([0, 0, 0], [0, 0.7, 0.1], 0.045, W); k.lit(-1.75, () => k.ball(0, 0.82, 0.1, 0.16, '#fff3da', { sy: 1.25 })); });
  }
}
/* Bad Gastein: a raft full of people with helmets, and two kayaks side by side on their way down */
function boGastein(q, i) {
  const helm = (c) => (k) => { k.dome(0, 0, 0, 0.215, 0.2, 8, c, { rings: 2 }); k.box(0, 0, 0.13, 0.3, 0.05, 0.16, c); };
  if (!i) {
    const c = '#e5533f', P = []; for (let k = 0; k <= 20; k++) { const a = k / 20 * Math.PI * 2, s = Math.sin(a), e = Math.cos(a), x = 0.8 * Math.sign(e) * Math.pow(Math.abs(e), 0.45), z = 2.1 * Math.sign(s) * Math.pow(Math.abs(s), 0.75); P.push([x, 0.36 + 0.34 * Math.pow(Math.abs(z) / 2.1, 4), z]); }
    for (let k = 0; k < 20; k++) { const a = P[k], b = P[k + 1], u = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), n = new THREE.Vector3(0, 1, 0), r = new THREE.Vector3().crossVectors(u, n).normalize(); n.crossVectors(r, u).normalize(); for (let e = 0; e < 7; e++) { const at = (p, t) => { const v = t / 7 * Math.PI * 2; return [0, 1, 2].map((m) => p[m] + (Math.cos(v) * r.getComponent(m) + Math.sin(v) * n.getComponent(m)) * 0.29); }; trFace(q, [at(a, e), at(b, e), at(b, e + 1), at(a, e + 1)], k % 5 === 2 ? '#fff4e2' : c, [0, 1, 2].map((m) => (a[m] + b[m]) / 2)); } }
    q.box(0, 0.16, 0, 1.3, 0.1, 3.5, '#4a5264'); for (const z of [-0.95, 0.35]) q.cyl(0.62, 0.4, z, 0.19, 0.19, 1.24, 8, '#f2b84b', { rz: Math.PI / 2 });
    for (const [x, z, k] of [[-0.62, 1.15, 0], [0.62, 1.15, 1], [-0.64, 0.1, 2], [0.64, 0.1, 3], [-0.62, -0.95, 4], [0.62, -0.95, 5]]) { const d = Math.sign(x); boMan(q, x, 0.62, z, k, { shirt: k % 2 ? '#f28a2e' : '#2f7de0', legs: '#2d3448', hat: helm(k % 3 ? '#ffffff' : '#f4d35e'), arms: [0.2, -0.08, 0.3] }); q.beam([x - d * 0.12, 1.15, z + 0.3], [x + d * 0.85, 0.1, z + 0.5], 0.05, '#3a3f45'); q.box(x + d * 0.88, -0.02, z + 0.51, 0.2, 0.34, 0.06, '#f4d35e', { rz: d * 0.7 }); }
    boMan(q, 0, 0.72, -1.85, 1, { shirt: '#5aa469', legs: '#2d3448', hat: helm('#e5533f'), arms: [0.16, 0.1, 0.24] }); q.beam([0.1, 1.2, -1.6], [0.35, 0.1, -2.7], 0.05, '#3a3f45');
  } else for (const [x, z, a, b] of [[-0.75, 0.5, '#ffb52e', '#e5533f'], [0.8, -0.7, '#4bb3c8', '#f4d35e']]) q.at(x, -0.06, z, 0, (k) => {
    boHull(k, { L: 3.7, W: 0.78, H: 0.48, bow: 0.2, back: 0.2, stern: 0, mid: 0.5, sharp: 2, deck: 0.46, lean: 0.2, n: 12, cols: [a, a, a, a], board: a }); k.torus(0, 0.52, -0.1, 0.3, 0.05, 9, '#2d3448', { sz: 1.4 }); k.box(0, 0.48, 1.1, 0.12, 0.05, 0.7, '#fff4e2');
    boMan(k, 0, 0.42, -0.12, x > 0 ? 1 : 2, { shirt: b, legs: '#2d3448', hat: helm(b), arms: [0.34, -0.04, 0.32] }); k.beam([-1.0, 0.95, 0.3], [1.0, 0.68, 0.24], 0.045, '#3a3f45'); for (const d of [-1, 1]) k.box(d * 1.12, 0.67 - d * 0.14, 0.27, 0.36, 0.2, 0.04, '#fff4e2', { ry: d * 0.5 });
  });
}
/* What a boat leaves behind: splinters of foam in the shape of a V, thinner the further away, and churned water in the middle. Flat, 1 long at 1 m a second. */
function boWake(q) {
  const R = rng(7), put = (x, z, s, c) => { const a = R() * 6.28, P = [0, 1, 2].map((k) => { const v = a + k * 2.09 + (R() - 0.5) * 0.7, l = s * (0.7 + R() * 0.6); return [x + Math.cos(v) * l * 0.55, 0, z + Math.sin(v) * l]; }); trFace(q, P, c, [x, -5, z]); };
  for (const d of [-1, 1]) for (let k = 0; k < 34; k++) { const t = k / 33; put(d * (0.45 + Math.min(1, t * 4) * 0.55 + t * 1.5) + (R() - 0.5) * 0.2, 2.6 - t * 9.5, 0.44 - t * 0.24, k % 3 ? '#f2fbf8' : '#bfe4de'); }
  for (let k = 0; k < 34; k++) { const t = k / 33; put((R() - 0.5) * (1.1 + t * 0.9), -2.6 - t * 5, 0.42 - t * 0.24, k % 2 ? '#ffffff' : '#cdeae4'); }
}
