/* Berlin: five attractions, the street plan, stucco houses beside slabs of the East, the slow green Spree and the lakes and pine woods of Brandenburg.
   Stages: worn, patched, restored, splendid, legendary. */
Object.assign(PLOTS, {
  gallery: { w: 25, d: 11, rf: 3, rb: 2.5, tone: 'gallery' }, tor: { w: 19, d: 14, rf: 4, rb: 3, tone: 'tor' }, reichstag: { w: 25, d: 19, rf: 5, rb: 3, tone: 'reichstag' },
  berlinerdom: { w: 20, d: 18, rf: 4, rb: 4, tone: 'berlinerdom' }, fernsehturm: { w: 23, d: 21, rf: 6, rb: 6, tone: 'fernsehturm' }
});
/* Sandstone, copper gone green, concrete, brick; the colours of the painted wall. */
const BLN = {
  sand: '#dfcaa0', sandL: '#f0e1c0', sandD: '#b89f74', soot: '#a5977f', sootD: '#857965', grey: '#c3bfb6', greyL: '#dcd9d1', greyD: '#98948c', concrete: '#cdcac3', concreteD: '#aaa69e', copper: '#78b8a0', copperD: '#5a9a86', copperOld: '#8f8069',
  steel: '#dfe6ec', steelD: '#a9b5c1', iron: '#48505c', brick: '#b4553c', brickD: '#8d3f2e', tile: '#b85a3e', slate: '#5f6a78', glass: '#a9d3e6', pane: '#4f5f74', red: '#d5342f', yellow: '#f5c21b', black: '#33333d', wood: '#93633d'
};
const BLN_PAINT = ['#e8453c', '#f6b81e', '#2f86d8', '#35a86b', '#f0719a', '#7b52b8', '#f08030', '#35b8c4'];
Object.assign(TONES, {
  /* asphalt slabs beside the river */
  gallery: { field: ['#a29f9b', '#a8a5a1', '#afaca8', '#b5b2ae', '#bbb8b4'], line: ['#c9c5bf', '#d6b04a', '#e0b83c'], side: '#827f7b', top: ['#c2beb8', '#d2cec8'], old: ['#b2aea8', '#8f8c87', '#9e9a95'], fine: ['#c4c1bc', '#a09d99', '#aeaba7'], plain: true, weed: ['#86b04e', '#9ac362'], rail: 'chain' },
  /* the granite of Pariser Platz */
  tor: { field: ['#bab1a2', '#c1b9ab', '#c9c2b5', '#d0cabf', '#d7d2c8'], line: ['#a39a8a', '#978f82', '#8b8479'], side: '#948b7c', top: ['#d3ccbf', '#e2dcd1'], old: ['#cac1b1', '#a89f90', '#b7ae9e'], fine: ['#dcd7cd', '#bcb5a9', '#cac4b8'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'chain' },
  /* lawns and pale paths */
  reichstag: { field: ['#c6bda6', '#cdc5b0', '#d4cdba', '#dad4c4', '#e0dbcd'], line: ['#b0a78f', '#a39a83', '#968e79'], side: '#9f967f', top: ['#dcd5c4', '#e8e3d6'], old: ['#d5ccb6', '#b3aa93', '#c2b9a2'], fine: ['#e4dfd2', '#c8c1af', '#d3ccbc'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'garden' },
  berlinerdom: { field: ['#b8b2a5', '#c0bbaf', '#c8c4b9', '#cfccc3', '#d6d4cc'], line: ['#9e978a', '#7fa99a', '#7fb3a0'], side: '#918b7e', top: ['#d0cbbf', '#dfdbd1'], old: ['#c8c2b5', '#a59f92', '#b4aea1'], fine: ['#dad6cc', '#bbb6aa', '#c8c4b9'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'iron' },
  /* the wide plates of Alexanderplatz */
  fernsehturm: { field: ['#aeadab', '#b7b6b4', '#c0bfbd', '#c8c8c6', '#d0d0cf'], line: ['#969593', '#8a96a4', '#7f93aa'], side: '#8b8a88', top: ['#c9c8c5', '#dad9d7'], old: ['#bfbebb', '#9b9a98', '#abaaa7'], fine: ['#d4d4d2', '#b4b4b3', '#c2c2c0'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'chain' }
});

/* ---------- small things found all over the town ---------- */
/* a little car of the East with a pale roof */
function berlinTrabi(k, x, y, z, ry, color, s = 1) {
  return k.at(x, y, z, ry, () => {
    k.box(0, 0.24, 0, 1.12, 0.42, 2.5, color); k.box(0, 0.66, -0.12, 1.02, 0.42, 1.35, '#f3ecdc', { taper: 0.84 }); k.box(0, 0.7, -0.12, 1.05, 0.26, 1.1, BLN.pane, { taper: 0.94 }); k.box(0, 0.3, 1.26, 0.72, 0.2, 0.06, '#d8dade');
    for (const a of [-0.42, 0.42]) { k.lit(-0.5, () => k.cyl(a, 0.46, 1.25, 0.1, 0.1, 0.06, 7, '#fff3c4', { rx: Math.PI / 2 })); k.box(a, 0.38, -1.26, 0.14, 0.16, 0.05, C.red); }
    for (const a of [-0.54, 0.54]) for (const b of [-0.78, 0.78]) k.cyl(a - Math.sign(a) * 0.09, 0.23, b, 0.23, 0.23, 0.18, 8, C.iron, { rz: Math.PI / 2 }); for (const b of [-1.28, 1.28]) k.box(0, 0.22, b, 1.16, 0.1, 0.1, '#b9bec6');
  }, s);
}
/* a lime of the town: dusty green, not quite round, a branch missing here and there */
function berlinTree(k, x, z, s = 1, y = 0.02) {
  return k.at(x, y, z, k.rand() * 6, () => {
    const a = k.rand(), c = a < 0.4 ? '#7f9a49' : a < 0.75 ? '#728f43' : '#8c9d4c', d = shadeHex(c, 0.84); k.cyl(0, 0, 0, 0.1, 0.17, 1.2, 6, '#7a6350');
    k.wave(0.03, () => { k.ball(0, 1.85, 0, 0.88, c); k.ball(0.55, 1.55, 0.3, 0.55, d); if (a < 0.7) k.ball(-0.5, 1.65, -0.3, 0.6, d); k.ball(-0.1, 2.4, 0.2, 0.5, c, { detail: 0 }); });
  }, s);
}
/* the bear of the town, standing with its arms up, painted in two colours */
function berlinBear(k, x, y, z, s, ry, a, b) {
  return k.at(x, y, z, ry, () => {
    k.cyl(0, 0, 0, 0.62, 0.68, 0.2, 10, BLN.greyL); for (const e of [-1, 1]) { k.cyl(e * 0.22, 0.2, 0, 0.2, 0.22, 0.6, 7, b); k.cyl(e * 0.5, 1.42, 0, 0.12, 0.17, 0.85, 6, b, { rz: -e * 0.42 }); k.ball(e * 0.22, 2.42, -0.02, 0.11, a, { detail: 0 }); k.ball(e * 0.1, 2.24, 0.24, 0.035, C.dark, { detail: 0 }); }
    k.ball(0, 1.18, 0, 0.46, a, { detail: 1, sy: 1.35 }); k.ball(0, 1.12, 0.17, 0.34, b, { detail: 1, sy: 1.2 }); k.ball(0, 2.14, 0, 0.31, a, { detail: 1 }); k.ball(0, 2.06, 0.25, 0.14, b, { detail: 0 }); k.ball(0, 2.1, 0.38, 0.05, C.dark, { detail: 0 });
  }, s);
}
/* a street lamp of the old kind: two arms */
function berlinLamp(k, x, z, h = 3) {
  const g = '#3d5148'; k.cyl(x, 0.1, z, 0.12, 0.2, 0.5, 6, g); k.cyl(x, 0.6, z, 0.05, 0.07, h - 0.6, 5, g); k.box(x, h, z, 1, 0.06, 0.06, g);
  for (const d of [-0.44, 0.44]) { k.lit(0.8, () => k.cyl(x + d, h - 0.38, z, 0.15, 0.1, 0.34, 6, '#ffe9b8')); k.cyl(x + d, h - 0.04, z, 0.03, 0.19, 0.12, 6, g); } k.mark(x, h - 0.2, z);
}
const berlinFlag = (k, x, y, z, h, w = 1.5) => { k.cyl(x, y, z, 0.05, 0.07, h, 5, '#d5d9de'); k.ball(x, y + h, z, 0.11, C.gold, { detail: 0 }); ['#e8b820', '#cf2f2f', BLN.black].forEach((c, i) => { const o = y + h - 1 + i * 0.29; k.quad([x, o, z], [x + w, o, z], [x + w, o + 0.29, z], [x, o + 0.29, z], c, (q) => 0.02 + Math.max(0, q - x) * 0.12); }); };
/* scaffolding in front of a wall that faces +z */
function berlinScaffold(k, x, y, z, w, h) {
  const n = Math.max(1, Math.round(w / 1.8)), m = Math.max(1, Math.round(h / 1.7)); for (let i = 0; i <= n; i++) for (const b of [0, 0.7]) k.cyl(x - w / 2 + i * w / n, y, z + b, 0.04, 0.04, h + 0.4, 4, '#b8bec6');
  for (let j = 1; j <= m; j++) { k.box(x, y + j * h / m, z + 0.35, w + 0.1, 0.07, 0.8, '#c99a5c'); k.box(x, y + j * h / m + 0.55, z + 0.72, w, 0.05, 0.05, '#b8bec6'); }
}
/* A disc or a half disc that lies against a wall facing +z. */
const berlinDisc = (k, x, y, z, r, color, a0 = 0, a1 = Math.PI * 2, n = 12) => { const a = []; for (let i = 0; i < n; i++) { const p = a0 + (a1 - a0) * i / n, q = a0 + (a1 - a0) * (i + 1) / n; a.push(x, y, z, x + Math.cos(p) * r, y + Math.sin(p) * r, z, x + Math.cos(q) * r, y + Math.sin(q) * r, z); } return k.raw(a, color); };
const berlinPatch = (k, pts, z, color) => { const a = []; for (let i = 1; i < pts.length - 1; i++) a.push(pts[0][0], pts[0][1], z, pts[i][0], pts[i][1], z, pts[i + 1][0], pts[i + 1][1], z); return k.raw(a, color); };

/* ---------- what a town picks up over the years ---------- */
/* A flat shape on a wall: P(t, y, off) = a place on it, q = its corners [t, y], in any direction. */
function berlinOn(k, P, q, off, color) {
  let a = 0; for (let i = 0; i < q.length; i++) { const u = q[i], v = q[(i + 1) % q.length]; a += u[0] * v[1] - v[0] * u[1]; } if (a < 0) q = q.slice().reverse();
  const o = []; for (let i = 1; i < q.length - 1; i++) o.push(...P(q[0][0], q[0][1], off), ...P(q[i][0], q[i][1], off), ...P(q[i + 1][0], q[i + 1][1], off)); return k.raw(o, color);
}
/* letters as strokes in a square of 1 x 1: S K A R E N O Z T */
const BERLIN_ABC = [[[[1, 1], [0, 0.8]], [[0, 0.8], [1, 0.3]], [[1, 0.3], [0, 0]]], [[[0, 0], [0, 1]], [[0, 0.45], [1, 1]], [[0.2, 0.55], [1, 0]]], [[[0, 0], [0.5, 1]], [[0.5, 1], [1, 0]], [[0.2, 0.35], [0.8, 0.35]]], [[[0, 0], [0, 1]], [[0, 1], [1, 0.72]], [[1, 0.72], [0, 0.45]], [[0.2, 0.45], [1, 0]]], [[[0, 0], [0, 1]], [[0, 1], [1, 1]], [[0, 0.5], [0.75, 0.5]], [[0, 0], [1, 0]]], [[[0, 0], [0, 1]], [[0, 1], [1, 0]], [[1, 0], [1, 1]]], [[[0.1, 0.1], [0, 0.9]], [[0, 0.9], [0.9, 1]], [[0.9, 1], [1, 0.1]], [[1, 0.1], [0.1, 0]]], [[[0, 1], [1, 1]], [[1, 1], [0, 0]], [[0, 0], [1, 0]]], [[[0, 1], [1, 1]], [[0.5, 1], [0.5, 0]]]];
const berlinBlob = (t, y, w, h, R, n = 7) => Array.from({ length: n }, (_, i) => { const a = i / n * Math.PI * 2 + 0.2, f = 0.8 + R() * 0.4; return [t + Math.cos(a) * w / 2 * f, y + Math.sin(a) * h / 2 * f]; });
/* Graffiti, w x h around t, y: fat letters with a dark rim, a quick scrawl of one line, or the square of fresh paint that somebody put over it. */
function berlinTag(k, P, t, y, w, h, R, off = 0.06) {
  const c = BLN_PAINT[Math.floor(R() * 8)], what = R();
  if (what < 0.5) {
    const n = Math.max(2, Math.min(6, Math.round(w / h / 0.8))), sw = w / n, d = R() < 0.35 ? '#dfe3e8' : c, up = (R() - 0.35) * h * 0.35, L = Array.from({ length: n }, () => BERLIN_ABC[Math.floor(R() * BERLIN_ABC.length)]), tall = L.map(() => 0.8 + R() * 0.45), lean = (R() - 0.3) * 0.35;
    for (const [pass, b, color] of [[0, h * 0.4, '#26262e'], [1, h * 0.19, d]]) L.forEach((g, i) => { const x = t - w / 2 + (i + 0.5) * sw, Y = y + up * (i / n - 0.5), H = h * tall[i], at = ([u, v]) => [x + (u - 0.5) * sw * 0.86 + (v - 0.5) * H * lean, Y + (v - 0.5) * H]; for (const [e, f] of g) { const A = at(e), B = at(f), l = Math.hypot(B[0] - A[0], B[1] - A[1]) || 1, ux = (B[0] - A[0]) / l, uy = (B[1] - A[1]) / l, q = b / 2; berlinOn(k, P, [[A[0] - ux * q * 0.7 - uy * q, A[1] - uy * q * 0.7 + ux * q], [A[0] - ux * q * 0.7 + uy * q, A[1] - uy * q * 0.7 - ux * q], [B[0] + ux * q * 0.7 + uy * q, B[1] + uy * q * 0.7 - ux * q], [B[0] + ux * q * 0.7 - uy * q, B[1] + uy * q * 0.7 + ux * q]], off + pass * 0.016, color); } });
  } else if (what < 0.85) {
    const n = 5 + Math.floor(R() * 4), d = R() < 0.6 ? '#2b2b34' : c, b = Math.min(0.055, h * 0.13); let a = [t - w / 2, y]; for (let i = 1; i <= n; i++) { const e = [t - w / 2 + i / n * w, y + (i % 2 ? 1 : -1) * h * (0.2 + R() * 0.3)], l = Math.hypot(e[0] - a[0], e[1] - a[1]) || 1, u = -(e[1] - a[1]) / l * b / 2, v = (e[0] - a[0]) / l * b / 2; berlinOn(k, P, [[a[0] + u, a[1] + v], [a[0] - u, a[1] - v], [e[0] - u, e[1] - v], [e[0] + u, e[1] + v]], off, d); a = e; }
  } else berlinOn(k, P, [[t - w / 2, y - h / 2], [t + w / 2, y - h / 2], [t + w / 2, y + h / 2], [t - w / 2, y + h * 0.46]], off, ['#a9a498', '#b8a688', '#8f8d88'][Math.floor(R() * 3)]);
}
/* plaster that has come off: brick shows through */
function berlinBare(k, P, t, y, w, h, R) {
  const n = 11, f = Array.from({ length: n }, () => 0.55 + R() * 0.65), rag = (m) => f.map((v, i) => { const a = i / n * Math.PI * 2; return [t + Math.cos(a) * w / 2 * v * m, y + Math.sin(a) * h / 2 * v * m]; }), fan = (q, off, c) => q.forEach((v, i) => berlinOn(k, P, [[t, y], v, q[(i + 1) % n]], off, c)); fan(rag(1.18), 0.012, '#9c9382'); fan(rag(0.98), 0.02, '#8f5a48');
  for (let i = 0; i < 4; i++) { const a = t + (R() - 0.5) * w * 0.4, b = y + (R() - 0.5) * h * 0.5; berlinOn(k, P, [[a - 0.12, b - 0.04], [a + 0.12, b - 0.04], [a + 0.12, b + 0.04], [a - 0.12, b + 0.04]], 0.027, i % 2 ? '#7c4433' : '#a8674e'); }
}
/* rain and soot: a streak that gets narrower on its way down */
const berlinStreak = (k, P, t, y, w, h, color) => berlinOn(k, P, [[t - w / 2, y], [t + w / 2, y], [t + w * 0.16, y - h], [t - w * 0.2, y - h * 0.9]], 0.014, color);
const berlinFlat = (z) => (t, y, off) => [t, y, z + off];

/* ---------- 1 East Side Gallery, 25 x 11 ---------- */
/* One field of the wall, w x h with its lower left corner at x, y; t = what is painted on it. All of them made up. */
function berlinMural(k, t, x, y, z, w, h) {
  const P = BLN_PAINT, R = (a, b, c, d, color, q = 1) => berlinPatch(k, [[x + a * w, y + b * h], [x + c * w, y + b * h], [x + c * w, y + d * h], [x + a * w, y + d * h]], z + q * 0.03, color), D = (a, b, r, c, q = 2, a0, a1) => berlinDisc(k, x + a * w, y + b * h, z + q * 0.03, r * h, c, a0, a1);
  if (t === 0) { R(0, 0, 1, 1, P[1]); for (let i = 0; i < 3; i++) { const u = 0.2 + i * 0.3, c = [P[0], P[2], P[3]][i]; D(u, 0.5, 0.3, c); R(u - 0.075, 0, u + 0.075, 0.4, c, 2); D(u - 0.04, 0.58, 0.07, '#ffffff', 3); D(u - 0.03, 0.58, 0.03, C.dark, 4); D(u + 0.05, 0.36, 0.07, '#ffffff', 3); } }       // big heads in a row
  else if (t === 1) { R(0, 0, 1, 1, P[2]); D(0.5, 0.05, 0.62, P[1], 2, 0, Math.PI); for (let i = 1; i < 6; i++) { const a = i / 6 * Math.PI, c = Math.cos(a), s = Math.sin(a), u = w * 0.5, X = x + u, Y = y + 0.05 * h; berlinPatch(k, [[X + (c * 0.68 - s * 0.03) * h, Y + (s * 0.68 + c * 0.03) * h], [X + (c * 0.68 + s * 0.03) * h, Y + (s * 0.68 - c * 0.03) * h], [X + c * 0.88 * h, Y + s * 0.88 * h]], z + 0.06, '#ffe9a3'); } }       // the sun comes up
  else if (t === 2) { R(0, 0, 1, 1, '#f7efe0'); for (const [u, c, r] of [[0.28, P[0], 0.2], [0.7, P[4], 0.26]]) { for (const e of [-1, 1]) D(u + e * r * 0.62 * h / w, 0.6, r * 0.72, c); const X = x + u * w, Y = y + 0.6 * h; berlinPatch(k, [[X - r * 1.27 * h, Y - r * 0.28 * h], [X, Y - r * 1.9 * h], [X + r * 1.27 * h, Y - r * 0.28 * h], [X, Y + r * 0.25 * h]], z + 0.09, c); } }       // two hearts
  else if (t === 3) { R(0, 0, 1, 1, '#7fc4ea'); D(0.42, 0.5, 0.24, '#ffffff'); D(0.62, 0.68, 0.13, '#ffffff'); const X = (u) => x + u * w, Y = (v) => y + v * h; berlinPatch(k, [[X(0.68), Y(0.7)], [X(0.68), Y(0.62)], [X(0.78), Y(0.65)]], z + 0.06, P[6]); berlinPatch(k, [[X(0.36), Y(0.5)], [X(0.52), Y(0.54)], [X(0.3), Y(0.95)]], z + 0.09, '#dfe9f2'); berlinPatch(k, [[X(0.3), Y(0.52)], [X(0.12), Y(0.32)], [X(0.18), Y(0.62)]], z + 0.09, '#dfe9f2'); D(0.76, 0.66, 0.035, P[3], 3); }       // a dove
  else if (t === 4) { for (let i = 0; i < 6; i++) R(0, i / 6, 1, (i + 1) / 6, [P[5], P[2], P[3], P[1], P[6], P[0]][i]); R(0.42, 0, 0.58, 0.62, '#3a3440', 2); D(0.5, 0.62, 0.08 * w / h, '#3a3440', 2, 0, Math.PI); R(0.45, 0.04, 0.55, 0.56, '#fff3c0', 3); }       // a door in the rainbow
  else if (t === 5) { R(0, 0, 1, 1, P[3]); for (let i = 0; i < 5; i++) { const u = 0.12 + i * 0.19, H = 0.36 + (i * 7 % 4) * 0.1; R(u - 0.055, 0, u + 0.055, H, '#f7efe0', 2); for (let j = 0; j < 3; j++) R(u - 0.055 + j * 0.043, H, u - 0.03 + j * 0.043, H + 0.14, '#f7efe0', 2); } }       // hands up
  else if (t === 6) { R(0, 0, 1, 1, P[4]); berlinPatch(k, [[x + 0.1 * w, y + 0.2 * h], [x + 0.9 * w, y + 0.2 * h], [x + 0.9 * w, y + 0.5 * h], [x + 0.1 * w, y + 0.5 * h]], z + 0.06, '#9fd4e8'); berlinPatch(k, [[x + 0.22 * w, y + 0.5 * h], [x + 0.76 * w, y + 0.5 * h], [x + 0.66 * w, y + 0.78 * h], [x + 0.32 * w, y + 0.78 * h]], z + 0.06, '#f7efe0'); for (const u of [0.27, 0.73]) { D(u, 0.2, 0.13, C.iron, 3); D(u, 0.2, 0.055, '#dfe3e8', 4); } R(0.37, 0.53, 0.48, 0.72, BLN.pane, 3); R(0.52, 0.53, 0.62, 0.72, BLN.pane, 3); }       // the little car
  else { R(0, 0, 1, 1, '#3a3f78'); for (let i = 0; i < 9; i++) D(0.08 + (i * 37 % 86) / 100, 0.5 + (i * 23 % 44) / 100, 0.025, '#ffffff'); for (let i = 0; i < 6; i++) { const u = 0.02 + i * 0.165; R(u, 0, u + 0.13, 0.22 + (i * 5 % 4) * 0.08, i % 2 ? P[7] : P[5], 2); } R(0.5, 0, 0.525, 0.8, '#f0f0f4', 3); D(0.5125, 0.62, 0.07, '#f0f0f4', 3); }       // the town by night
}
function buildGallery(k, s, out) {
  plaza(k, 'gallery', s); const n = 9, W = 2.52, H = 3.3, Z = -2.2, x0 = -n * W / 2, c = [0, BLN.greyD, BLN.concrete, BLN.greyL, '#e6e3dc', '#efece6'][s], gap = s === 1 ? [2, 6] : s === 2 ? [6] : [];
  for (let i = 0; i < n; i++) {
    const x = x0 + (i + 0.5) * W; if (gap.includes(i)) { k.box(x - 0.5, 0.12, Z, 1.3, 0.7, 0.34, c, { taper: 0.8 }); for (const e of [-0.7, -0.3, 0.2]) k.cyl(x + e, 0.5, Z, 0.025, 0.025, 1.1 + e, 4, BLN.brickD, { rz: e * 0.4 }); k.rubble(x + 0.2, Z + 0.8, 0.9, 6, BLN.greyD); continue; }
    const tilt = s === 1 ? [0.03, -0.05, 0, 0.06, -0.02, 0.04, 0, -0.04, 0.05][i] : 0, h = s === 1 && i % 3 === 0 ? H - 0.7 : H;
    k.at(x, 0.12, Z, 0, () => {
      k.box(0, 0, 0, W - 0.03, h, 0.3, c); k.box(0, 0, 0.1, W - 0.03, 0.22, 1, BLN.concreteD);
      if (s >= 2) k.cyl(-W / 2 + 0.01, h, 0, 0.24, 0.24, W - 0.02, 8, s >= 4 ? '#f3f1ec' : BLN.concrete, { rz: -Math.PI / 2 });
      if (s === 1) { for (let j = 0; j < 3; j++) berlinPatch(k, [[-0.9 + j * 0.6, 0.8 + (i * j % 3) * 0.4], [-0.5 + j * 0.6, 0.9 + (i + j) % 2 * 0.4], [-0.6 + j * 0.6, 1.4 + (i * j % 3) * 0.3]], 0.19, [BLN.sootD, '#8f9a78', '#a86a5a'][(i + j) % 3]); }
      else if (s >= 3 || i % 2 === 0) berlinMural(k, (i * 3 + 1) % 8, -W / 2 + 0.06, 0.3, 0.16, W - 0.12, h - 0.42);
      if (s >= 3) k.at(0, 0, 0, Math.PI, () => berlinMural(k, (i * 5 + 2) % 8, -W / 2 + 0.06, 0.3, 0.16, W - 0.12, h - 0.42));
      if (s >= 5) k.box(0, 0.26, 0.17, W - 0.03, 0.05, 0.05, C.gold);
      { const R = rng(i * 97 + 5), P = berlinFlat(0.28); if (s >= 2 && R() < 0.8) berlinTag(k, P, (R() - 0.5) * 0.9, 0.62, 0.7 + R() * 0.7, 0.42, R); if (s === 2) berlinTag(k, P, 0, 1.6, 1.7, 0.8, R); berlinStreak(k, P, (R() - 0.5) * 1.4, h - 0.04, 0.4, 0.9, '#8f8b82'); }
    }, 1, tilt);
  }
  out.h = 4.6;
  if (s === 1) { for (const [x, z] of [[-9, 1.4], [8.6, 0.6], [2.4, 2.2]]) k.bush(x, z, 0.8, 0.1, '#8fa050'); k.rubble(-4.6, 1.2, 1.1, 6, BLN.greyD); return; }
  if (s === 2) { for (const x of [-6.4, 3.4]) { k.box(x, 0.12, 0.1, 1.2, 0.08, 0.8, BLN.wood); [0, 1, 2].forEach((i) => k.cyl(x - 0.4 + i * 0.4, 0.2, 0.1, 0.13, 0.12, 0.26, 7, BLN_PAINT[i + (x > 0 ? 3 : 0)])); } for (const e of [-0.3, 0.3]) k.beam([8 + e, 0.12, -0.9], [8 + e, 3.2, -1.85], 0.07, BLN.wood); for (let i = 0; i < 6; i++) k.box(8, 0.5 + i * 0.45, -1.02 - i * 0.14, 0.62, 0.06, 0.07, BLN.wood); }
  /* behind it a strip of green towards the river, in front benches and lamps */
  for (const x of [-10.6, 10.6]) { k.cyl(x, 0.12, 2.1, 0.75, 0.8, 0.3, 10, BLN.grey); berlinTree(k, x, 2.1, s >= 4 ? 1 : 0.8, 0.3); }
  if (s >= 3) { for (const x of [-7.6, 7.6]) k.bench(x, 1.6, Math.PI); for (const x of [-5.2, 0, 5.2]) k.lit(-0.9, () => k.box(x, 0.13, -0.95, 0.5, 0.12, 0.18, '#ffe9b8')); berlinTrabi(k, -9.2, 0.12, -4, 1.35, '#8fc0c9', 0.95); }
  if (s >= 4) {      // a watchtower with a round glass top, nobody in it any more
    k.at(9.4, 0.12, -4.1, 0, () => { k.cyl(0, 0, 0, 0.72, 0.8, 4.2, 10, BLN.concrete); k.cyl(0, 4.2, 0, 1.25, 1, 0.3, 8, BLN.concreteD); k.lit(-0.5, () => k.cyl(0, 4.5, 0, 1.18, 1.1, 0.95, 8, BLN.pane)); for (let i = 0; i < 8; i++) k.box(Math.sin((i + 0.5) * 0.785) * 1.15, 4.5, Math.cos((i + 0.5) * 0.785) * 1.15, 0.09, 0.95, 0.09, BLN.greyL); k.cyl(0, 5.45, 0, 1.36, 1.36, 0.2, 8, s >= 5 ? C.gold : BLN.greyL); berlinMural(k, 2, -0.5, 1.4, 0.84, 1, 1); }); out.h = 6.4;
    berlinBear(k, -11, 0.12, -1, 0.8, 0.6, BLN_PAINT[1], BLN_PAINT[0]); for (const x of [-3.8, 3.8]) berlinLamp(k, x, 2.6, 2.9);
  }
  if (s >= 5) { berlinBear(k, 11, 0.12, 0.4, 0.8, -0.5, BLN_PAINT[2], BLN_PAINT[7]); for (const x of [-1.6, 1.6]) { gardenBed(k, x * 4.4, 3.9, 2.6, 0.9, 9, [BLN_PAINT[4], '#ffffff', BLN_PAINT[1]], 0.12); } for (let i = 0; i < 4; i++) k.lit(-1.6, () => k.box(x0 + (i * 2 + 1.5) * W, 3.98, Z, 0.4, 0.12, 0.2, '#ffd98a')); }
}

/* ---------- 2 Brandenburg Gate, 19 x 14 ---------- */
function berlinQuadriga(k, y, s) {
  const c = s >= 5 ? C.gold : s >= 4 ? BLN.copper : BLN.copperD, d = s >= 5 ? C.goldDark : BLN.copperD; k.box(0, y, -0.1, 3.7, 0.24, 2.4, BLN.sandL);
  for (let i = 0; i < 4; i++) k.horse(-1.2 + i * 0.8, y + 0.24, 0.42 + (i % 3 ? 0.14 : 0), 0.86, c, { mane: d, ry: (i - 1.5) * 0.1 });
  k.box(0, y + 0.5, -0.85, 1.1, 0.7, 0.7, c); for (const e of [-1, 1]) k.cyl(e * 0.68, y + 0.64, -0.85, 0.4, 0.4, 0.1, 10, d, { rz: Math.PI / 2 });
  k.statue(0, y + 0.95, -0.85, 0.95, c, { base: false, wings: c, pose: 'raise' }); k.cyl(0.62, y + 1.1, -0.72, 0.035, 0.035, 2.2, 5, d); k.torus(0.62, y + 3.16, -0.72, 0.2, 0.05, 8, d, { rx: Math.PI / 2 }); k.ball(0.62, y + 3.52, -0.72, 0.13, c, { detail: 0 });
}
function buildTor(k, s, out) {
  plaza(k, 'tor', s); const st = [0, BLN.soot, '#cdb98f', BLN.sand, '#ead7b0', '#f3e4c4'][s], dk = [0, BLN.sootD, '#a8946c', BLN.sandD, '#c9ae80', '#d4b888'][s], tr = [0, '#b3a68d', '#dccaa2', BLN.sandL, '#f8ecd2', '#fff5de'][s], Z = -1.4, D = 3.8, H = 5.5, X = [-5.6, -3.7, -1.35, 1.35, 3.7, 5.6];
  k.box(0, 0.12, Z, 13.4, 0.2, D + 1.3, dk);
  X.forEach((x, i) => {      // six walls that end in Doric columns
    const cut = s === 1 && i === 5; k.box(x, 0.32, Z, 0.56, cut ? 3 : H, D - 1.6, st);
    for (const e of [-1, 1]) { const z = Z + e * (D / 2 - 0.35); if (cut && e > 0) { k.cyl(x, 0.32, z, 0.46, 0.5, 2.2, 10, st); continue; } k.cyl(x, 0.32, z, 0.56, 0.58, 0.16, 10, dk); k.cyl(x, 0.48, z, 0.4, 0.5, H - 0.62, 10, st); k.cyl(x, H - 0.16, z, 0.56, 0.42, 0.2, 10, tr); k.box(x, H + 0.04, z, 1.14, 0.28, 1.14, tr); }
  });
  const w = s === 1 ? 11.4 : 13, cx = s === 1 ? -0.8 : 0; k.box(cx, H + 0.32, Z, w, 0.62, D, st); k.box(cx, H + 0.94, Z, w + 0.1, 0.62, D + 0.1, dk);
  for (let i = 0; i < 22; i++) { const x = -6.2 + i * 12.4 / 21; if (x > cx + w / 2 - 0.2) continue; for (const e of [-1, 1]) k.box(x, H + 0.98, Z + e * (D / 2 + 0.09), 0.26, 0.54, 0.1, i % 2 ? tr : st); }
  k.box(cx, H + 1.56, Z, w + 0.8, 0.24, D + 0.8, tr);
  k.box(0, H + 1.8, Z, 9.4, 0.36, 3.5, st); k.box(0, H + 2.16, Z, 7.4, 1.15, 3, st); if (s >= 2) relief(k, 0, H + 2.28, Z + 1.52, 6.6, 0.88, 17, tr, dk); k.box(0, H + 3.31, Z, 7.9, 0.24, 3.5, tr);
  if (s >= 3) { berlinQuadriga(k, H + 3.55, s); out.h = 13; } else out.h = 9.6;
  /* the two small temples on either side */
  for (const e of [-1, 1]) {
    const x = e * 7.9; if (s === 1) { k.box(x, 0.12, Z + 0.4, 2, e > 0 ? 1.4 : 2.9, 4.6, st, { taper: 0.96 }); k.rubble(x, Z + 3.8, 1.1, 6, BLN.sootD); continue; }
    k.box(x, 0.12, Z + 0.4, 2, 0.24, 6, dk); k.box(x, 0.36, Z - 0.2, 1.7, 3, 4, st); for (const a of [-0.72, 0.72]) for (const z of [2.6, 1.9]) k.cyl(x + a, 0.36, Z + 0.4 + z, 0.17, 0.21, 3, 8, tr); k.box(x, 3.36, Z + 0.4, 2.1, 0.46, 5.9, tr); k.gable(x, 3.82, Z + 0.4, 2.4, 0.75, 6.1, s >= 4 ? BLN.copper : dk);
    k.lit(-0.4, () => k.box(x, 0.36, Z + 1.82, 0.76, 1.9, 0.06, BLN.pane));
  }
  if (s === 1) { k.rubble(5.2, 3.2, 1.6, 8, BLN.sootD); k.cyl(3.4, 0.55, 3.1, 0.42, 0.46, 1.9, 9, BLN.soot, { rz: Math.PI / 2, ry: 0.5 }); for (const [x, z] of [[-6.4, 3.6], [-3.4, 4.2]]) k.bush(x, z, 0.7, 0.1, '#8fa050'); return; }
  if (s === 2) { berlinScaffold(k, 4.65, 0.12, Z + D / 2 + 0.35, 2.6, 5.4); k.box(-4, 0.12, 3.6, 1.7, 0.6, 1.1, BLN.sandL); k.box(-3.8, 0.72, 3.5, 1.1, 0.5, 0.9, BLN.sand); return; }
  inlay(k, [[-1, 0.9], [1, 0.9], [1, 6.2], [-1, 6.2]], s >= 5 ? '#c9b48a' : '#a9a194'); for (const x of [-4.4, 4.4]) berlinLamp(k, x, 3.9, 3.1);
  if (s >= 4) { for (const e of [-1, 1]) { gardenBed(k, e * 6.9, 4.3, 2.6, 1.2, 12, [C.red, '#ffffff', BLN.yellow], 0.12); for (const x of [2.55, 4.65]) k.lit(-0.9, () => k.box(e * x, 0.34, Z + D / 2 + 0.2, 0.4, 0.1, 0.3, '#ffe0a0')); } berlinBear(k, -7.8, 0.12, 2.6, 0.72, 0.4, BLN_PAINT[0], '#ffffff'); }
  if (s >= 5) { for (const e of [-1, 1]) { pool(k, e * 7.5, 5.9, 0.9, 0.55, 0, 6.283, 0.26, 12, 3); rim(k, arcPts(e * 7.5, 5.9, 1, 0.65, 0, 6.283, 12), 0.12, 0.3, 0.2, BLN.sandL); if (out.jets) out.jets.push([e * 7.5, 0.3, 5.9, 0, 0, 0.9, 5]); } for (const e of [-1, 1]) k.box(0, H + 3.4, Z + e * 1.78, 7.9, 0.1, 0.06, C.gold); }
}

/* ---------- 3 Reichstag, 25 x 19 ---------- */
function buildReichstag(k, s, out) {
  plaza(k, 'reichstag', s); const st = [0, BLN.soot, '#bcae92', '#cdbd9c', '#dccdae', '#eadcbe'][s], dk = [0, BLN.sootD, '#978a70', '#a8987a', '#b9a786', '#cbb387'][s], tr = [0, '#b0a48f', '#d2c6ab', '#e2d6bc', '#efe5cf', '#fdf4e0'][s], Z = -2.6, W = 20, D = 10.6, H = s === 1 ? 4 : 5.2, F = Z + D / 2;
  k.box(0, 0.12, Z, W + 0.5, 0.5, D + 0.5, dk); k.box(0, 0.62, Z, W - 2, H - 0.5, D - 1, st); if (s > 1) k.box(0, H + 0.12, Z, W - 1.4, 0.34, D - 0.4, tr);
  const win = (x, z, dead) => { archPane(k, x, 2.7, z + 0.04, 0.78, 1.9, BLN.pane, false, 3); archBand(k, x, 2.7, z, 0.78, 1.9, 0.13, 0.12, tr, false, 3); if (!dead) k.lit(-0.35, () => k.box(x, 0.95, z, 0.64, 0.95, 0.07, BLN.pane)); };
  sides(k, 0, Z, W - 2, D - 1, (len, q, side) => { for (let i = 0, n = Math.round(len / 1.5); i < n; i++) { const x = -len / 2 + (i + 0.5) * len / n; if (side === 0 && Math.abs(x) < 3.4 || Math.abs(x) > len / 2 - 0.9) continue; win(x, q, s === 1); if (s > 1) k.box(x + len / n / 2, 0.62, q + 0.05, 0.22, H - 0.5, 0.14, tr); } k.box(0, 2.25, q + 0.03, len, 0.16, 0.16, dk); });
  /* four towers at the corners */
  for (const a of [-1, 1]) for (const b of [-1, 1]) {
    const x = a * (W / 2 - 1.4), z = Z + b * (D / 2 - 1.3), h = s === 1 ? [6.4, 4.6, 5.2, 3.8][(a + 1) + (b + 1) / 2] : 7.4; k.box(x, 0.12, z, 3, h, 2.9, st); if (s === 1) { k.box(x - 0.6, h + 0.12, z, 1.1, 0.6, 1.5, dk, { taper: 0.6 }); continue; }
    k.box(x, h + 0.12, z, 3.4, 0.3, 3.3, tr); k.box(x, h + 0.42, z, 2.6, 0.5, 2.5, st); k.box(x, 5.4, z, 3.16, 0.2, 3.06, tr); for (const u of [-1, 1]) for (const v of [-1, 1]) k.cyl(x + u * 1.1, h + 0.42, z + v * 1.05, 0.05, 0.16, 0.9, 5, s >= 5 ? C.gold : tr);
    k.at(x, 0, z + 1.46, 0, () => { archPane(k, 0, 2.6, 0.04, 1.1, 2.3, BLN.pane, false, 3); archBand(k, 0, 2.6, 0, 1.1, 2.3, 0.16, 0.12, tr, false, 3); k.lit(-0.4, () => k.box(0, 6.1, 0, 0.8, 0.8, 0.08, BLN.pane)); }); k.at(x + a * 1.51, 0, z, a * Math.PI / 2, () => { archPane(k, 0, 2.6, 0.04, 1.1, 2.3, BLN.pane, false, 3); archBand(k, 0, 2.6, 0, 1.1, 2.3, 0.16, 0.12, tr, false, 3); });
    if (s >= 4) berlinFlag(k, x, h + 0.92, z, 2.1, 1.3);
  }
  /* the portico: broad steps, six columns, a gable */
  for (let i = 0; i < 4; i++) k.box(0, 0.12, F + 1.4 + (3 - i) * 0.42 / 2, 7.4 + (3 - i) * 0.5, 0.14 * (i + 1), 2.2 + (3 - i) * 0.42, i % 2 ? tr : st);
  k.box(0, 0.62, F - 0.2, 6.8, H - 0.6, 1.4, st); for (let i = 0; i < 6; i++) { const x = -2.9 + i * 1.16; if (s === 1 && i === 4) { k.cyl(x, 0.68, F + 1.5, 0.27, 0.3, 1.6, 9, st); continue; } k.column(x, 0.66, F + 1.5, 0.28, H - 0.62, st, { cap: tr, seg: 9 }); }
  k.lit(-0.45, () => { for (const x of [-1.74, 0, 1.74]) k.box(x, 0.66, F + 0.5, 0.9, 2.5, 0.08, BLN.pane); }); k.box(0, H + 0.04, F + 0.7, 7, 0.55, 2.6, tr); if (s > 1) { k.gable(0, H + 0.59, F + 0.7, 7.3, 1.55, 2.7, st); relief(k, 0, H + 0.62, F + 2.06, 4.6, 0.62, 11, tr, dk); }
  if (s >= 5) k.box(0, H + 0.24, F + 2.02, 5, 0.2, 0.05, C.gold);
  /* the dome */
  const y = H + 0.46, r = 2.9, h = 3.7, cz = Z - 0.4; out.h = [0, 7.6, 9.4, 11.4, 12.4, 12.6][s];
  if (s === 1) { for (const [x, z, q] of [[-3, 0, 1.4], [2, -1.4, 1], [4.4, 0.8, 1.2]]) k.rubble(x, 5.4 + z * 0.2, q, 6, BLN.sootD); k.box(-2, 4.1, cz, 7, 0.24, 0.3, BLN.brickD, { ry: 0.4 }); k.box(3, 4.1, cz + 0.6, 6, 0.24, 0.3, BLN.brickD, { ry: -0.5 }); for (const x of [-8.4, 8.8]) k.bush(x, 5, 0.9, 0.1, '#8fa050'); return; }
  k.box(0, y, cz, 8, 0.7, 6.4, dk);
  if (s === 2) { k.cyl(0, y + 0.7, cz, 3, 3.1, 0.5, 16, BLN.concrete); for (let i = 0; i < 8; i++) { const a = i * 0.785; k.cyl(Math.cos(a) * 2.7, y + 1.2, cz + Math.sin(a) * 2.7, 0.04, 0.04, 1.4, 4, BLN.brickD); } berlinScaffold(k, -6, 0.12, F + 0.35, 4, 5.4); return; }
  k.cyl(0, y + 0.7, cz, r + 0.14, r + 0.24, 0.55, 20, BLN.steelD); const Y = y + 1.25;
  if (s >= 4) k.lit(s >= 5 ? -1.35 : -1, () => k.dome(0, Y, cz, r - 0.1, h - 0.1, 20, BLN.glass, { rings: 6 }));
  domeRibs(k, 0, Y, cz, r, h, 14, BLN.steel, 0.1, 6); for (const q of [0.2, 0.42, 0.64, 0.84]) k.torus(0, Y + Math.sin(q * 1.5708) * h, cz, Math.cos(q * 1.5708) * r + 0.02, 0.05, 20, BLN.steel, {}); k.cyl(0, Y + h - 0.12, cz, 0.5, 0.66, 0.2, 12, BLN.steelD);
  if (s === 3) { k.cyl(0, Y - 0.2, cz, 0.9, 0.3, 3, 10, BLN.steelD); for (let i = 0; i < 24; i++) { const a = i * 0.42, q = r - 0.5 - i * 0.055; k.box(Math.cos(a) * q, Y + 0.1 + i * 0.12, cz + Math.sin(a) * q, 0.95, 0.08, 0.42, BLN.greyL, { ry: -a + Math.PI / 2 }); } }
  for (const x of [-6, 6]) { inlay(k, [[x - 3.4, 5.1], [x + 3.4, 5.1], [x + 3.4, 8.2], [x - 3.4, 8.2]], '#8cc653'); }
  if (s >= 4) { for (const x of [-2.4, 2.4]) berlinLamp(k, x, 7.6, 3.1); for (const e of [-1, 1]) { k.wave(0.004, () => k.box(e * 6, 0.12, 8.1, 6.6, 0.4, 0.4, '#5c8a48')); } }
  if (s >= 5) { k.mark(0, Y + 2, cz, '#fff0c8', 1.4); for (const e of [-1, 1]) { gardenBed(k, e * 6, 5.5, 5.4, 0.8, 14, [BLN.yellow, C.red, '#ffffff'], 0.12); k.statue(e * 3.95, 0.7, F + 2.5, 0.8, C.gold, { baseColor: tr, pose: 'raise' }); } k.ball(0, Y + h + 0.2, cz, 0.2, C.gold, { detail: 1 }); }
}

/* ---------- 4 Berlin Cathedral, 20 x 18 ---------- */
function buildBerlinDom(k, s, out) {
  plaza(k, 'berlinerdom', s); const st = [0, '#9c9284', '#b3a896', '#c8bda9', '#d9cfbb', '#e9dfca'][s], dk = [0, '#787065', '#8f8575', '#a39782', '#b3a68e', '#c2ae88'][s], tr = [0, '#aaa090', '#c8bda9', '#ddd3c0', '#ece4d4', '#fbf3e2'][s], cu = [0, BLN.copperOld, '#83917a', BLN.copperD, BLN.copper, '#86c9b0'][s], g = s >= 3 ? C.gold : dk, Z = -1.6, H = 5.4, F = Z + 5;
  k.box(0, 0.12, Z, 14.4, 0.4, 11.2, dk); k.box(0, 0.52, Z, 13.4, H, 9.8, st); k.box(0, 0.52 + H, Z, 13.9, 0.34, 10.3, tr); k.box(0, 3.1, Z, 13.6, 0.2, 10, tr);
  sides(k, 0, Z, 13.4, 9.8, (len, q, side) => { for (let i = 0, n = Math.round(len / 1.9); i < n; i++) { const x = -len / 2 + (i + 0.5) * len / n; if (Math.abs(x) > len / 2 - 1.2 || side === 0 && Math.abs(x) < 2.8) continue; archPane(k, x, 3.5, q + 0.04, 0.9, 1.9, BLN.pane, false, 3); archBand(k, x, 3.5, q, 0.9, 1.9, 0.14, 0.13, tr, false, 3); k.lit(-0.35, () => k.box(x, 1, q, 0.7, 1.4, 0.08, BLN.pane)); } if (s >= 3) balusters(k, -len / 2, len / 2, H + 0.86, q, 0.42, tr, 0.5); });
  /* the great doorway */
  k.box(0, 0.52, F + 0.3, 5.6, H + 1.2, 1.6, st); k.box(0, H + 1.72, F + 0.3, 6.1, 0.3, 2, tr); k.arch(0, 0.52, F + 1.2, 5, H + 0.8, 0.36, 2.9, H - 0.2, tr, { back: BLN.pane, seg: 7 }); for (const e of [-1, 1]) for (const x of [1.85, 2.5]) k.column(e * x, 0.52, F + 1.55, 0.2, H - 0.7, tr, { seg: 8 }); k.lit(-0.5, () => k.box(0, 0.52, F + 1.14, 1.5, 2.3, 0.08, BLN.wood));
  for (let i = 0; i < 3; i++) k.box(0, 0.12, F + 2.1 + (2 - i) * 0.2, 6.6 + (2 - i) * 0.6, 0.14 * (i + 1), 2 + (2 - i) * 0.4, i % 2 ? st : tr);
  /* four corner towers with small domes */
  for (const a of [-1, 1]) for (const b of [-1, 1]) {
    const x = a * 5.7, z = Z + b * 4, h = s === 1 && a > 0 ? 5.6 : 7.4; k.box(x, 0.12, z, 2.7, h, 2.7, st); if (s === 1 && a > 0) { k.box(x, h + 0.12, z, 1.5, 0.7, 1.7, dk, { taper: 0.6 }); continue; }
    k.box(x, h + 0.12, z, 3, 0.26, 3, tr); k.box(x, 3.1, z, 2.86, 0.2, 2.86, tr);
    for (const [q, o] of [[0, b], [a * Math.PI / 2, 1]]) if (o > 0) k.at(x, 0, z, q, () => { archPane(k, 0, 3.8, 1.39, 0.86, 2.3, BLN.pane, false, 3); archBand(k, 0, 3.8, 1.35, 0.86, 2.3, 0.15, 0.12, tr, false, 3); k.box(0, 0.9, 1.35, 1.1, 1.7, 0.08, tr); k.box(0, 1.05, 1.37, 0.72, 1.4, 0.1, dk); });
    k.cyl(x, h + 0.38, z, 1.02, 1.08, 1.7, 8, st); for (let i = 0; i < 8; i++) { const q = i * 0.785 + 0.39; k.cyl(x + Math.sin(q) * 1.06, h + 0.38, z + Math.cos(q) * 1.06, 0.11, 0.12, 1.7, 5, tr); if (b > 0 || i % 2) k.at(x, h + 0.62, z, i * 0.785, () => archPane(k, 0, 0, 1.03, 0.46, 1.15, BLN.pane, false, 2)); }
    k.cyl(x, h + 2.08, z, 1.3, 1.3, 0.2, 8, tr); k.dome(x, h + 2.28, z, 1.16, 1.4, 12, cu); k.cyl(x, h + 3.6, z, 0.2, 0.26, 0.55, 6, tr); k.dome(x, h + 4.15, z, 0.26, 0.3, 8, cu, { rings: 3 }); if (s >= 3) { k.ball(x, h + 4.52, z, 0.1, C.gold, { detail: 0 }); cross(k, x, h + 4.56, z, 0.5, g); }
  }
  /* the drum and the great dome */
  const y = H + 0.86, r = 3.35; k.cyl(0, y, Z, r + 0.35, r + 0.5, 0.6, 16, dk); k.cyl(0, y + 0.6, Z, r, r, 2.1, 16, st);
  for (let i = 0; i < 16; i++) { const a = (i + 0.5) * Math.PI / 8; k.cyl(Math.sin(a) * (r + 0.1), y + 0.6, Z + Math.cos(a) * (r + 0.1), 0.15, 0.17, 2.1, 6, tr); k.at(0, y + 0.85, Z, i * Math.PI / 8, () => archPane(k, 0, 0, r + 0.02, 0.62, 1.55, BLN.pane, false, 3)); } k.cyl(0, y + 2.7, Z, r + 0.42, r + 0.42, 0.3, 16, tr);
  const Y = y + 3, h = 3.9; out.h = [0, 13.4, 14.6, 17.4, 17.6, 17.8][s];
  if (s === 1) { domeRibs(k, 0, Y, Z, r, h, 12, BLN.copperOld, 0.16, 5); for (const q of [0.3, 0.6]) k.torus(0, Y + Math.sin(q * 1.5708) * h, Z, Math.cos(q * 1.5708) * r, 0.07, 16, BLN.copperOld, {}); k.rubble(4.4, 6.2, 1.2, 7, '#8f8575'); k.rubble(-5.2, 5.8, 0.9, 5, '#8f8575'); for (const x of [-7.8, 7.6]) k.bush(x, 5.4, 0.8, 0.1, '#8fa050'); return; }
  k.dome(0, Y, Z, r, h, 20, cu, { rings: 7 }); domeRibs(k, 0, Y, Z, r + 0.03, h + 0.03, 12, s >= 5 ? C.gold : BLN.copperD, 0.12, 6); for (let i = 0; i < 6; i++) k.at(0, 0, Z, i * Math.PI / 3 + 0.26, () => { k.box(0, Y + 0.75, r - 0.26, 0.56, 0.7, 0.4, tr); k.gable(0, Y + 1.45, r - 0.26, 0.74, 0.3, 0.5, cu); });
  k.cyl(0, Y + h - 0.2, Z, 0.95, 1.05, 0.26, 10, tr);
  if (s === 2) { berlinScaffold(k, 4.4, 0.12, F + 0.35, 2.6, 5.6); k.box(-4.4, 0.12, 5.4, 1.6, 0.6, 1, BLN.greyL); return; }
  ringDo(8, 0.72, 0.72, (x, z) => k.cyl(x, Y + h, z, 0.09, 0.1, 1.05, 5, tr), 0, Z); k.lit(-0.6, () => k.cyl(0, Y + h, Z, 0.5, 0.5, 1, 8, BLN.pane)); k.cyl(0, Y + h + 1.05, Z, 0.95, 0.95, 0.16, 10, tr); k.dome(0, Y + h + 1.21, Z, 0.8, 0.85, 10, cu); k.ball(0, Y + h + 2.2, Z, 0.24, g, { detail: 1 }); cross(k, 0, Y + h + 2.4, Z, 1.1, g);
  for (const x of [-4.6, 4.6]) k.statue(x * 0.55, H + 2.02, F + 0.7, 0.8, s >= 5 ? C.gold : cu, { base: false, wings: s >= 5 ? C.gold : cu });
  for (const x of [-6.6, 6.6]) { inlay(k, [[x - 2, 5.2], [x + 2, 5.2], [x + 2, 7.6], [x - 2, 7.6]], '#8cc653'); berlinTree(k, x, 6.3, 0.8, 0.14); }
  if (s >= 4) for (const e of [-1, 1]) berlinLamp(k, e * 3.9, 6.6, 3);
  if (s >= 5) { for (const e of [-1, 1]) { gardenBed(k, e * 6.6, 8, 3.4, 0.7, 10, ['#ffffff', BLN.yellow, C.pink], 0.12); k.lit(-0.9, () => k.box(e * 3.4, 0.14, F + 2.4, 0.4, 0.12, 0.3, '#ffe0a0')); } sides(k, 0, Z, 13.9, 10.3, (len, q) => k.box(0, H + 0.64, q + 0.02, len, 0.1, 0.05, C.gold)); }
}

/* ---------- 5 TV Tower, 23 x 21 ---------- */
/* a crystal of concrete at its foot: roofs folded to points */
function berlinFolds(k, x, z, r, h, n, color, dark, y = 0.12) {
  for (let i = 0; i < n; i++) k.at(x, y, z, i / n * Math.PI * 2, () => { const w = Math.tan(Math.PI / n) * r; k.raw([-w, h * 0.5, r, 0, h, r * 1.28, 0, h * 0.78, 0], color); k.raw([0, h, r * 1.28, w, h * 0.5, r, 0, h * 0.78, 0], dark); k.raw([-w, h * 0.5, r, 0, h * 0.72, r * 0.98, 0, h, r * 1.28, 0, h * 0.72, r * 0.98, w, h * 0.5, r, 0, h, r * 1.28], dark); k.lit(-0.6, () => k.quad([-w, 0, r * 0.94], [w, 0, r * 0.94], [w, h * 0.5, r * 0.94], [-w, h * 0.5, r * 0.94], BLN.pane)); k.box(-w * 0.96, 0, r * 0.96, 0.16, h * 0.52, 0.16, color); });
}
function buildFernsehturm(k, s, out) {
  plaza(k, 'fernsehturm', s); const c = [0, BLN.concreteD, BLN.concrete, '#d8d6d0', '#e4e2dd', '#efeeea'][s], d = [0, '#918d86', BLN.concreteD, '#bab7b0', '#c6c3bd', '#d2cfc9'][s], Z = -2, top = 23.4, at = (y) => 1.95 - 1.18 * Math.min(1, y / top) ** 0.55;
  const shaft = (h) => { const q = [0, 0.6, 1.6, 3.4, 6, 10, 15, 20, top].filter((y) => y < h).concat(h); for (let i = 1; i < q.length; i++) k.cyl(0, 0.12 + q[i - 1], Z, at(q[i]), at(q[i - 1]), q[i] - q[i - 1], 14, i % 2 ? c : shadeHex(c, 0.975)); };
  if (s === 1) {      // a stump of concrete, iron sticking out, and a crane
    k.cyl(0, 0.12, Z, 4.6, 4.8, 0.5, 14, d); shaft(6.4); for (let i = 0; i < 10; i++) { const a = i * 0.628; k.cyl(Math.cos(a) * 1.1, 6.5, Z + Math.sin(a) * 1.1, 0.03, 0.03, 1.2, 4, BLN.brickD); } k.torus(0, 6, Z, 1.55, 0.14, 12, BLN.wood, {});
    k.at(5.6, 0.12, Z - 1.4, 0.7, () => { k.box(0, 0, 0, 1.7, 0.6, 1.7, BLN.greyD); for (const a of [-0.35, 0.35]) for (const b of [-0.35, 0.35]) k.box(a, 0.6, b, 0.11, 10.4, 0.11, BLN.yellow); for (let i = 0; i < 9; i++) k.beam([i % 2 ? 0.35 : -0.35, 0.8 + i * 1.1, 0.35], [i % 2 ? -0.35 : 0.35, 1.9 + i * 1.1, 0.35], 0.08, BLN.yellow); k.box(-2.6, 11, 0, 9.2, 0.34, 0.34, BLN.yellow); k.box(1.7, 10.4, 0, 1, 0.8, 0.8, BLN.greyD); k.box(0, 10.4, 0.5, 0.8, 0.8, 0.6, BLN.pane); k.beam([0, 12.4, 0], [-6.6, 11.3, 0], 0.06, BLN.iron); k.beam([0, 12.4, 0], [1.8, 11.3, 0], 0.06, BLN.iron); k.box(0, 11.3, 0, 0.3, 1.1, 0.3, BLN.yellow); k.cyl(-5.6, 7.2, 0, 0.025, 0.025, 3.8, 4, BLN.iron); k.box(-5.6, 6.6, 0, 1, 0.6, 0.7, BLN.concrete); });
    k.rubble(-5, 3.4, 1.6, 8, BLN.greyD); k.box(-6, 0.12, -4, 2.6, 1.7, 1.6, '#4f8fb0'); k.box(4.4, 0.12, 4.4, 2, 0.4, 0.9, BLN.wood); k.box(4.4, 0.52, 4.4, 1.6, 0.35, 0.8, BLN.wood); out.h = 13.4; return;
  }
  shaft(top); for (const y of [7, 11, 15, 19]) k.lit(-0.5, () => k.box(0, y, Z + at(y) - 0.03, 0.2, 0.42, 0.1, BLN.pane));
  /* the foot */
  k.cyl(0, 0.12, Z, 4.5, 4.7, 0.34, 16, d); if (s >= 3) { for (const e of [-1, 1]) berlinFolds(k, e * 5.4, Z + 0.4, 2.3, 2.5, 6, s >= 5 ? '#fbfaf6' : c, d); k.cyl(0, 0.46, Z, 3.1, 3.1, 2, 14, BLN.pane); k.cyl(0, 2.46, Z, 3.8, 3.5, 0.3, 14, c); } else { k.cyl(0, 0.46, Z, 3, 3.1, 1.6, 14, d); }
  const Y = top + 0.12, R = 3.15, B = Y + 2.7, full = s >= 4;
  if (s === 2) { k.cyl(0, Y, Z, 1, 0.8, 0.5, 12, d); for (let i = 0; i < 8; i++) { const a = i * 0.785; k.beam([Math.cos(a) * 0.7, Y - 1.4, Z + Math.sin(a) * 0.7], [Math.cos(a) * 1.7, Y + 0.3, Z + Math.sin(a) * 1.7], 0.09, BLN.brick); } k.torus(0, Y + 0.3, Z, 1.75, 0.09, 12, BLN.brick, {}); k.rubble(-6, 4, 1, 5, BLN.greyD); for (const x of [-4.4, 5.6]) { k.box(x, 0.12, 3.6, 1.8, 0.5, 1, BLN.wood); } out.h = 26.4; return; }
  if (full) k.ball(0, B, Z, R, s >= 5 ? '#eaf0f6' : '#cfd9e2', { detail: 3 }); else { for (let i = 0; i < 6; i++) k.torus(0, B, Z, R, 0.07, 18, BLN.steelD, { rx: Math.PI / 2, ry: i * Math.PI / 6 }); k.ball(0, B, Z, R * 0.62, '#9fb0bf', { detail: 2 }); }
  for (const q of [-0.5, 0.5]) if (!full) k.torus(0, B + Math.sin(q) * R, Z, Math.cos(q) * R, 0.07, 18, BLN.steelD, {});
  /* its belts of windows, and the sky lobby that turns */
  k.lit(full ? -0.9 : 0, () => k.cyl(0, B - 0.62, Z, R + 0.05, R + 0.02, 0.4, 24, full ? '#5b6d84' : BLN.steelD, { open: true })); if (full) { k.lit(-0.75, () => k.cyl(0, B + 0.12, Z, R + 0.05, R + 0.05, 0.34, 24, '#6b7f98', { open: true })); k.cyl(0, B - 0.2, Z, R + 0.09, R + 0.08, 0.3, 24, s >= 5 ? '#f6f9fc' : BLN.steel, { open: true });
    for (let j = 0; j < 4; j++) { const v = [-0.85, -0.52, 0.42, 0.8][j], n = [8, 12, 12, 8][j]; for (let i = 0; i < n; i++) { const a = (i + (j % 2) * 0.5) / n * Math.PI * 2, q = Math.cos(v) * R; k.at(Math.sin(a) * q, B + Math.sin(v) * R, Z + Math.cos(a) * q, a, () => k.cyl(0, 0, -0.02, 0, 0.3, 0.16, 4, s >= 5 ? '#ffffff' : BLN.steel, { rx: Math.PI / 2 - v })); } } }
  /* the mast in red and white */
  const M = B + R - 0.1; k.cyl(0, M, Z, 0.62, 0.85, 0.6, 12, c); k.cyl(0, M + 0.6, Z, 0.5, 0.5, 0.9, 10, BLN.steelD); [[1.5, 0.34], [2.7, 0.3], [3.9, 0.26], [5, 0.2], [6.1, 0.14], [7.2, 0.09]].forEach(([y, r], i) => k.cyl(0, M + y, Z, r * 0.9, r, 1.2, 8, i % 2 ? '#f7f5f0' : BLN.red)); k.cyl(0, M + 8.4, Z, 0.03, 0.06, 1, 5, BLN.steelD);
  k.lit(-2.2, () => { k.ball(0, M + 9.45, Z, 0.12, '#ff4a3c', { detail: 0 }); for (const a of [0, 2.1, 4.2]) k.ball(Math.cos(a) * 0.6, M + 1.55, Z + Math.sin(a) * 0.6, 0.1, '#ff4a3c', { detail: 0 }); }); k.mark(0, M + 1.6, Z, '#ff6a50', 1); if (full) k.mark(0, B, Z, '#fff0c8', 1.6); out.h = 40.4;
  for (const x of [-8.6, 8.6]) { k.cyl(x, 0.12, 5.6, 0.95, 1, 0.36, 10, BLN.greyL); berlinTree(k, x, 5.6, 0.95, 0.42); }
  if (s >= 4) {
    /* water steps in front of it, and the clock that shows the time of the whole world */
    for (const e of [-1, 1]) { pool(k, e * 4.6, 5.9, 2, 1.3, 0, 6.283, 0.3, 14, 3); rim(k, arcPts(e * 4.6, 5.9, 2.15, 1.45, 0, 6.283, 14), 0.12, 0.34, 0.3, s >= 5 ? '#f1efe9' : BLN.greyL); if (out.jets) out.jets.push([e * 4.6, 0.35, 5.9, 0, 0, 1.5, 7]); berlinLamp(k, e * 2, 8.2, 3); }
    k.at(-9, 0.12, 0.6, 0.3, () => { k.cyl(0, 0, 0, 0.7, 0.75, 0.12, 12, d); k.cyl(0, 0.12, 0, 0.16, 0.2, 1.8, 8, BLN.iron); k.cyl(0, 1.9, 0, 0.98, 0.98, 0.72, 24, '#dfe3e6'); for (let i = 0; i < 24; i++) k.at(0, 2, 0, i * Math.PI / 12, () => k.box(0, 0, 0.98, 0.17, 0.5, 0.04, BLN_PAINT[i % 8])); k.cyl(0, 2.62, 0, 1.04, 1.04, 0.1, 24, BLN.iron); for (const [r, q] of [[0.72, 0.4], [0.5, -0.5]]) k.torus(0, 3.25, 0, r, 0.03, 16, BLN.steel, { rx: q }); k.ball(0, 3.25, 0, 0.18, C.gold, { detail: 1 }); for (const [x, z, y] of [[0.6, 0.35, 3.4], [-0.5, 0.2, 3.05], [0.1, -0.7, 3.5]]) k.ball(x, y, z, 0.09, BLN_PAINT[3], { detail: 0 }); });
  }
  if (s >= 5) { berlinBear(k, 9.2, 0.12, 1.4, 0.85, -0.4, C.gold, '#ffffff'); for (const e of [-1, 1]) gardenBed(k, e * 7.2, 8.6, 3, 0.9, 11, [BLN.yellow, '#ffffff', C.pink], 0.12); k.lit(-1.5, () => k.torus(0, B - 0.24, Z, R + 0.13, 0.05, 28, '#ffe2a0', {})); }
}

const BERLIN_SITES = onLadder([
  { id: 'gallery', name: 'East Side Gallery', the: 'the East Side Gallery', build: buildGallery, x: 36, z: 33.5, w: 25, d: 11, ry: 0, gate: [0, 5.5], q: [0, 1], exit: 5, road: 'gallery', glow: '#ffc46a', guideName: 'Kalle', fact: 'It used to keep people out. Now everyone queues for it.',
    spot: (s, r) => [(r() - 0.5) * 14, 0.14, -0.2 + r() * 2.6], look: [0, -3] },
  { id: 'tor', name: 'Brandenburg Gate', the: 'the Brandenburg Gate', build: buildTor, x: -37, z: -4, w: 19, d: 14, ry: 0, gate: [0, 7], q: [0, 1], exit: 4.6, road: 'tor', glow: '#ffd08a', guideName: 'Frieda', fact: 'Napoleon once took the horses home. Berlin fetched them back.',
    spot: (s, r) => [(r() - 0.5) * 6, 0.14, 1.9 + r() * 3], look: [0, -1] },
  { id: 'reichstag', name: 'Reichstag', the: 'the Reichstag', build: buildReichstag, x: -42.5, z: -45, w: 25, d: 19, ry: 0, gate: [0, 9.5], q: [0, 1], exit: 5, road: 'reichstag', glow: '#fff0c4', hours: [8, 24], guideName: 'Jonas', fact: 'Up in the dome you walk above the politicians.',
    spot: (s, r) => [(r() - 0.5) * 9, 0.14, 5.6 + r() * 1.7], look: [0, -2] },
  { id: 'berlinerdom', name: 'Berlin Cathedral', the: 'Berlin Cathedral', build: buildBerlinDom, x: 25, z: -7.5, w: 20, d: 18, ry: 0, gate: [0, 9], q: [0, 1], exit: 4.6, road: 'dom', glow: '#c8f0dc', hours: [7, 22], guideName: 'Greta', fact: 'The organ has over seven thousand pipes. All are loud.',
    spot: (s, r) => [(r() - 0.5) * 8, 0.14, 6.6 + r() * 0.9], look: [0, -2] },
  { id: 'fernsehturm', name: 'TV Tower', the: 'the TV Tower', build: buildFernsehturm, x: 58, z: -3.5, w: 23, d: 21, ry: 0, gate: [0, 10.5], q: [0, 1], exit: 4.8, road: 'alex', glow: '#ff9a8a', guideName: 'Mandy', fact: 'When the sun shines, a cross of light appears on the ball.',
    spot: (s, r) => r() < 0.6 ? [(r() - 0.5) * 3.6, 0.14, 3.6 + r() * 4] : [(r() - 0.5) * 13, 0.14, 2.5 + r() * 1.4], look: [0, -2] }
]);

/* How high the town lies, see PARIS_HILLS: flat as a lake, but for Prenzlauer Berg in the north-east and the Kreuzberg in the south. */
const BERLIN_HILLS = [[72, 30, 44, 36, 0, 4], [-62, 40, 40, 34, 0, 4], [-60, -56, 40, 24, 0, 2]];
/* The streets are those of OpenStreetMap, much simplified, and turned so that the Spree runs from top to bottom (x = north, z = east): the avenue from the
   Victory Column past the Reichstag, Unter den Linden from the Gate over the Schlossbruecke to the Cathedral and on to Alexanderplatz, Friedrichstrasse,
   Karl-Marx-Allee, the road along the painted wall, and the Oberbaum bridge into Kreuzberg. */
function berlinPlan() {
  const river = { x: -4, amp: 10, freq: 0.035, phase: 0, half: 6.2, level: -1.5 }, { bridges, end } = riverPoints(river, [-28, 8, 45]), P = { x: -68, z: -28, r: 7.5 }, G = (d) => ringPoint(d, 88, 76);
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 4.15 * Math.hypot(1, L(z))), z], N = (z) => quay(z, 1), S = (z) => quay(z, -1);
  return {
    map: { x: 0, z: 0, a: 88, b: 76, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[-10, 9.4, 0.09], [26, 9.6, 0.1]], park: [-60, -4], hills: BERLIN_HILLS, balloons: [[-58, 25, 34], [-16, 27, 2], [50, 26, -56]],
    nodes: {
      gateQs: [S(-75)[0], -75], gateQn: [N(-75)[0], -75], gateN: G(-66), gateNE: G(-44), gateE: G(7), gateS: G(70), gateSr: [N(75)[0], 75], gateSW: G(155), gateW: G(188), gateNW: G(-122),
      sE: ringAt(P, 4), sN: ringAt(P, -84), sW: ringAt(P, 178), sS: ringAt(P, 92),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1),
      reichstag: [-42.5, -26.6], tor: [-37, 11.8], potsdam: [-74, 23], check: [-38, 33],
      oran: [40, -42], termini: [16, -38], nordbahn: [70, -36], dom: [25, 10.4], hacke: [41, 12.6], alex: [58, 16.2], prenz: [77, 13], gallery: [36, 48], ost: [58, 48], warschau: [76, 41], tempelhof: [-50, 53], airport: [65.5, 56.5]
    },
    streets: [
      { name: 'Reichstagufer', rank: 1, pave: 9, pts: ['gateQn', N(-62), N(-46), 'bE1', N(-16), N(-4), 'bE2', N(20), N(32), 'bE3', N(58), 'gateSr'] },
      { name: 'Schiffbauerdamm', rank: 1, pave: 9, pts: ['gateQs', S(-62), S(-46), 'bW1', S(-16), S(-4), 'bW2', S(20), S(32), 'bW3'] },
      { name: 'Straße des 17. Juni', rank: 1, pave: 10, pts: ['sE', [-52, -27], 'reichstag', [-32, -27], 'bW1'] },
      { name: 'Bismarckstraße', pave: 9, pts: ['sW', 'gateW'] },
      { name: 'Altonaer Straße', pave: 9, pts: ['sN', [-65.6, -50], 'gateNW'] },
      { name: 'Hofjägerallee', rank: 1, pave: 9, pts: ['sS', [-74, -10], [-77, 6], 'potsdam'] },
      { name: 'Unter den Linden', rank: 1, pave: 10, pts: ['bW2', [-24, 10.4], 'tor', [-54, 14.5], 'potsdam'] },
      { name: 'Karl-Liebknecht-Straße', rank: 1, pave: 10, pts: ['bE2', 'dom', 'hacke', 'alex', 'prenz', 'gateE'] },
      { name: 'Invalidenstraße', rank: 1, pave: 9, pts: ['bE1', [4, -35.4], 'termini', [28, -39.8], 'oran', [56, -41.5], 'nordbahn'] },
      { name: 'Chausseestraße', pave: 9, pts: ['oran', [39, -57], 'gateN'] },
      { name: 'Rosenthaler Straße', pave: 9, pts: ['oran', [41.6, -28], [41.4, -8], 'hacke'] },
      { name: 'Heidestraße', pave: 9, pts: ['nordbahn', [67, -48], 'gateNE'] },
      { name: 'Schönhauser Allee', rank: 1, pave: 9, pts: ['nordbahn', [73, -25], [76.6, -10], 'prenz'] },
      { name: 'Karl-Marx-Allee', rank: 1, pave: 10, pts: ['alex', [58.6, 32], 'ost'] },
      { name: 'Danziger Straße', pave: 9, pts: ['prenz', [80, 27], 'warschau'] },
      { name: 'Mühlenstraße', rank: 1, pave: 10, pts: ['bE3', 'gallery', 'ost', 'warschau'] },
      { name: 'Adlergestell', pave: 9, pts: ['warschau', [75, 47.6], 'airport', [55, 66], 'gateS'] },
      { name: 'Wilhelmstraße', pave: 9, pts: ['tor', 'check'] },
      { name: 'Oranienstraße', rank: 1, pave: 9, pts: ['check', [-24, 36], 'bW3'] },
      { name: 'Potsdamer Straße', pave: 9, pts: ['potsdam', [-80, 34], 'gateSW'] },
      { name: 'Mehringdamm', pave: 9, pts: ['check', [-41, 43], 'tempelhof'] },
      { name: 'Köpenicker Straße', pave: 9, pts: ['bW3', [-15, 53], [-30, 55.5], 'tempelhof'] },
      { name: 'Tempelhofer Damm', pave: 9, pts: ['tempelhof', [-64, 47], 'potsdam'] },
      { name: 'Moltkebrücke', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Schlossbrücke', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Oberbaumbrücke', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Großer Stern', pave: 10, ring: 'piazza', c: P, pts: ['sE', 'sN', 'sW', 'sS'] }
    ],
    /* the city railway: in from Spandau, over the Spree into the main station, above Rosenthaler Straße to Alexanderplatz and on to the east */
    viaduct: { stop: [16, -53], way: [[-235, -38], [-160, -51], [-100, -58], [-68, -61], [-46, -63], [-28, -60.5], [-6, -53], [16, -53], [39.4, -53], 'oran', 'hacke', 'alex', 'prenz', [92, 8], [140, -4], [235, -20]] },
    entrances: ['gateQs', 'gateQn', 'gateN', 'gateNE', 'gateE', 'gateS', 'gateSr', 'gateSW', 'gateW', 'gateNW', 'termini', 'airport'],
    bus: ['bW2', 'tor', 'check', 'bW3', 'bE3', 'bE2']
  };
}

const BERLIN_WALLS = ['#cdbd8e', '#c2a888', '#cfc6b2', '#b9ae99', '#a9b0a0', '#bf9580', '#a5afb4', '#c9ae78', '#a8a091', '#9d9689'], BERLIN_DOORS = ['#5a3a28', '#2f5a48', '#34506a', '#7a2f2a'], BERLIN_SLABS = ['#b9b6ad', '#aeb1b0', '#c0b8a7', '#a5a39c'], BERLIN_SOOT = ['#a09888', '#968d7e', '#a89c86', '#908a7f'], BERLIN_BRICK = ['#96604e', '#8a5646', '#9f6c56'];
/* Berlin: a clear northern sky, long blue evenings. Same columns as SKY in night.js. */
const BERLIN_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#f4eee2', 2.75, '#c3d2e4', '#c6bcab', 1.62, '#ffffff', 0, 0]; return { sun: [-0.66, 0.84, 0.54], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffe0bc', 2.55, '#cfdfff', '#dcc0a4', 1.58, '#fdebdc', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd6a0', 3.15, '#cdd2f8', '#dfba98', 1.54, '#ffe4d0', 0.45, 0], [18.6, '#ffc78c', 3.1, '#c6c8ee', '#d4ae94', 1.42, '#f8d8c0', 0.55, 0.08], [19.5, '#ff8478', 1.35, '#a49ce4', '#805a88', 1.14, '#c990aa', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const BERLIN_SPOTS = [
  /* a building site: a hole with a pump, sand, pipes, boards in red and white, a small digger. There is always one more */
  { n: 5, w: 6.4, d: 5, gap: 36, make(k, r) {
    k.box(0, 0.02, 0, 6.2, 0.06, 4.8, '#9a8a6c'); k.box(-0.9, 0.05, -0.5, 2.8, 0.05, 1.7, '#5d5242'); for (const [x, z, s] of [[1.9, -1.4, 1.1], [1.2, -1.7, 0.7]]) k.cyl(x, 0.05, z, 0.12, s, s * 0.8, 8, '#c9ad78');
    for (let i = 0; i < 3; i++) k.cyl(-2.2 + i * 0.34, 0.26, 1, 0.15, 0.15, 1.9, 7, '#a2622f', { rz: Math.PI / 2, ry: 0.1 }); for (const [x, z, a, n] of [[0, 2.2, 0, 4], [0, -2.25, 0, 4], [2.95, 0, Math.PI / 2, 3], [-2.95, 0, Math.PI / 2, 3]]) k.at(x, 0, z, a, () => { for (let i = 0; i < n; i++) { const u = (i - (n - 1) / 2) * 1.45; k.box(u, 0.62, 0, 1.36, 0.24, 0.05, '#e6e0d6'); for (const e of [-0.45, 0, 0.45]) k.box(u + e, 0.625, 0, 0.22, 0.23, 0.07, '#c4352f'); k.box(u, 0.05, 0, 0.09, 0.6, 0.09, '#6f6a63'); k.box(u, 0.05, 0, 0.5, 0.12, 0.34, '#4b4a4c'); } });
    k.at(1.6, 0.06, 0.7, 2.3 + r(), () => { for (const e of [-0.42, 0.42]) k.box(e, 0, 0, 0.28, 0.34, 1.5, '#3b3a3d'); k.box(0, 0.34, -0.1, 0.95, 0.42, 1.1, '#d9a02a'); k.box(-0.2, 0.76, -0.05, 0.5, 0.62, 0.6, '#d9a02a'); k.box(-0.2, 0.86, -0.02, 0.53, 0.36, 0.62, BLN.pane); k.beam([0.25, 0.7, 0.4], [0.25, 1.65, 1.1], 0.16, '#c8912a'); k.beam([0.25, 1.65, 1.1], [0.25, 0.7, 1.85], 0.13, '#c8912a'); k.box(0.25, 0.4, 1.8, 0.44, 0.34, 0.3, '#5c5850'); });
  } },
  /* the pipes that carry ground water over the streets of Berlin, pink or blue */
  { n: 7, w: 6.4, d: 1.7, gap: 26, tall: true, make(k, r) {
    const c = r() < 0.7 ? '#d583a0' : '#4f7fa8', d = shadeHex(c, 0.78), q = 0.17, up = 2.5; for (const z of [-0.3, 0.3]) { k.cyl(-2.5, 0, z, q, q, up, 8, c); k.cyl(2.5, 0, z, q, q, up, 8, c); k.beam([-2.5, up, z], [2.5, up, z], q * 1.75, c); for (const x of [-2.5, 2.5]) { k.ball(x, up, z, q * 1.25, c, { detail: 1 }); k.cyl(x, 0.9, z, q * 1.35, q * 1.35, 0.1, 8, d); k.cyl(x, 0.02, z, q * 1.7, q * 1.9, 0.16, 8, BLN.greyD); } for (const x of [-0.85, 0.85]) k.box(x, up - 0.2, z, 0.09, 0.4, 0.4, d); }
    for (const x of [-0.85, 0.85]) { k.box(x, 0, 0, 0.1, up - 0.16, 0.1, '#7a7d82'); k.box(x, up - 0.24, 0, 0.12, 0.09, 1, '#7a7d82'); } } },
  /* igloos for old glass: green, brown, white, and what did not fit in */
  { n: 7, w: 4.2, d: 2, gap: 24, make(k, r) {
    k.box(0, 0.02, 0, 4, 0.05, 1.8, '#8b867d'); ['#3f6b4a', '#6e4a34', '#c3c2b8'].forEach((c, i) => { const x = -1.25 + i * 1.25; k.cyl(x, 0.07, -0.2, 0.5, 0.54, 0.6, 9, c); k.dome(x, 0.67, -0.2, 0.5, 0.46, 9, c); k.cyl(x, 0.76, 0.22, 0.11, 0.11, 0.12, 7, '#222226', { rx: 1.2 }); berlinTag(k, berlinFlat(0.3), x, 0.36, 0.5, 0.24, r); });
    for (let i = 0; i < 9; i++) { const x = -1.7 + r() * 3.4; k.cyl(x, 0.07, 0.5 + r() * 0.3, 0.02, 0.045, 0.24, 5, i % 3 ? '#4a6b45' : '#7a5236'); } k.box(1.1, 0.07, 0.6, 0.5, 0.26, 0.34, '#a5443a'); } },
  /* put out on the street, to give away: a sofa, a lamp, a mattress, a box */
  { n: 8, w: 3.4, d: 1.9, gap: 22, make(k, r) {
    const c = ['#7a5a48', '#6b5a72', '#6f7a58', '#8a4a42'][Math.floor(r() * 4)], d = shadeHex(c, 0.82); k.at(-0.5, 0, -0.1, r() * 0.5 - 0.2, () => { k.box(0, 0.08, 0, 1.7, 0.32, 0.75, c); k.box(0, 0.38, -0.3, 1.7, 0.46, 0.2, d); for (const e of [-0.86, 0.86]) k.box(e, 0.08, 0, 0.18, 0.52, 0.78, d); k.box(-0.4, 0.4, 0.05, 0.74, 0.1, 0.56, shadeHex(c, 1.12)); k.box(0.42, 0.38, 0.1, 0.7, 0.1, 0.5, shadeHex(c, 1.08), { rz: 0.16 }); });
    k.box(0.95, 0.02, 0.3, 0.56, 0.4, 0.46, '#a9834f'); k.box(0.95, 0.42, 0.52, 0.56, 0.02, 0.24, '#b89160', { rx: 0.5 }); k.box(1.3, 0.04, -0.45, 0.62, 0.5, 0.5, '#4a4a4f'); k.box(1.3, 0.12, -0.19, 0.48, 0.34, 0.03, '#6a7a80'); k.cyl(0.62, 0.02, -0.5, 0.03, 0.16, 1.15, 6, '#7a7266', { rz: 0.12 }); k.cyl(0.5, 1.12, -0.5, 0.12, 0.26, 0.28, 8, '#c4b48c', { rz: 0.12 }); } },
  /* a skip full of rubble */
  { n: 6, w: 3.8, d: 2.3, gap: 26, make(k, r) { const c = r() < 0.5 ? '#b5772f' : '#4f6b7a'; k.box(0, 0.12, 0, 2.7, 0.85, 1.5, c, { taper: 1.14 }); for (const x of [-0.8, 0, 0.8]) for (const e of [-1, 1]) k.box(x, 0.14, e * 0.82, 0.1, 0.82, 0.1, shadeHex(c, 0.8)); k.box(0, 0.94, 0, 2.86, 0.06, 1.56, '#6d6256'); for (let i = 0; i < 9; i++) k.box(-1.1 + r() * 2.2, 0.94, -0.5 + r(), 0.3 + r() * 0.3, 0.14 + r() * 0.24, 0.26, ['#a5654c', '#b6b0a4', '#8f8a80'][i % 3], { ry: r() * 3, rz: r() * 0.5 }); k.beam([-0.9, 0.95, 0.2], [0.6, 1.6, -0.3], 0.1, '#9a7448'); berlinTag(k, berlinFlat(0.84), 0, 0.52, 1.7, 0.44, r); } },
  /* a late shop in a cabin: lit fridges, crates of beer, a bench that has seen a lot */
  { n: 5, w: 4.6, d: 3.4, gap: 34, tall: true, make(k, r) {
    k.box(0, 0.02, 0, 4.4, 0.06, 3.2, '#8f8a81'); k.box(0, 0.08, -0.6, 3.6, 2, 1.5, '#8a8c88'); k.box(0, 2.08, -0.55, 3.9, 0.12, 1.9, '#4d4c4e'); k.lit(-1.3, () => k.box(0, 2.2, 0.2, 2.6, 0.42, 0.1, '#ffd23e')); for (let i = 0; i < 5; i++) k.box(-0.9 + i * 0.45, 2.29, 0.26, 0.24, 0.24, 0.02, '#b8322c');
    k.lit(-0.6, () => { k.box(-0.75, 0.9, 0.17, 1.7, 0.85, 0.05, '#ffe0a0'); k.box(1.05, 0.2, 0.18, 0.8, 1.6, 0.06, '#bfe2ea'); }); for (let j = 0; j < 4; j++) for (let i = 0; i < 4; i++) k.box(0.77 + i * 0.19, 0.32 + j * 0.38, 0.22, 0.09, 0.22, 0.04, ['#4a7a4a', '#a5443a', '#c79a3a', '#7a5236'][(i + j) % 4]); berlinTag(k, berlinFlat(0.15), -0.8, 0.48, 1.6, 0.55, r);
    for (const [x, y, c] of [[-1.7, 0.08, '#a5443a'], [-1.7, 0.36, '#3f6272'], [-1.22, 0.08, '#4a6650']]) k.box(x, y, 0.75, 0.44, 0.27, 0.34, c); k.box(0.5, 0.42, 1.1, 1.7, 0.07, 0.34, '#8a6a48'); for (const x of [-0.2, 1.2]) k.box(x, 0.08, 1.1, 0.08, 0.34, 0.3, '#4d4c4e'); for (const x of [0.2, 0.34, 0.9]) k.cyl(x, 0.49, 1.1, 0.02, 0.04, 0.22, 5, '#4a6b45'); } },
  /* grey boxes of the power company: posters and paint */
  { n: 12, w: 1.9, d: 1.2, gap: 15, make(k, r) { k.box(-0.1, 0.02, 0, 1.3, 1.15, 0.5, '#85877f'); k.box(-0.1, 1.17, 0, 1.36, 0.07, 0.56, '#6d6f69'); berlinTag(k, berlinFlat(0.22), -0.1, 0.42, 1.1, 0.46, r); k.box(0.2, 0.68, 0.255, 0.36, 0.42, 0.02, BLN_PAINT[Math.floor(r() * 8)]); k.box(-0.25, 0.72, 0.26, 0.3, 0.38, 0.02, '#ddd6c4'); k.box(0.74, 0.02, 0.1, 0.34, 0.24, 0.3, '#2f3034'); k.ball(0.74, 0.26, 0.1, 0.2, '#2f3034', { detail: 1 }); } },
  /* nobody's corner: weeds, a birch that planted itself, a tyre, a shopping trolley */
  { n: 9, w: 3.8, d: 3, gap: 20, tall: true, make(k, r) { k.cyl(0, 0.01, 0, 1.75, 1.85, 0.05, 8, '#8d8262'); for (let i = 0; i < 8; i++) k.bush(-1.4 + r() * 2.8, -1 + r() * 2, 0.22 + r() * 0.2, 0.02, ['#8a9450', '#75873f', '#a39a55'][i % 3]); k.cyl(-0.5, 0, -0.5, 0.07, 0.1, 2.1, 6, '#dcd8cc'); k.ball(-0.5, 2.5, -0.5, 0.75, '#8a9c4c', { detail: 1 }); k.torus(0.9, 0.14, 0.7, 0.26, 0.1, 9, '#2c2c30'); k.at(0.5, 0.05, -0.7, r() * 3, () => { for (const y of [0.35, 0.55, 0.75]) for (const e of [-1, 1]) { k.box(e * 0.24, y, 0, 0.03, 0.03, 0.8, '#9aa0a6'); k.box(0, y, e * 0.4, 0.5, 0.03, 0.03, '#9aa0a6'); } for (const x of [-0.22, 0.22]) for (const z of [-0.36, 0.36]) k.box(x, 0.03, z, 0.04, 0.75, 0.04, '#9aa0a6'); k.box(0, 0.33, 0, 0.46, 0.03, 0.78, '#858b91'); k.box(0, 0.86, -0.5, 0.5, 0.05, 0.05, '#b8322c'); }, 1, 0, 0.12); } },
  /* a beer garden: long tables under chestnuts, strings of bulbs */
  { n: 4, w: 6.4, d: 5, gap: 34, tall: true, make(k) { BED(k, 6.4, 5, '#d8c8a4', '#c9b48c'); for (const z of [-0.9, 0.9]) { k.box(0, 0.72, z, 4.2, 0.09, 0.62, '#d99a4e'); for (const e of [-0.6, 0.6]) k.box(0, 0.42, z + e, 4.2, 0.08, 0.26, '#d99a4e'); for (const x of [-1.7, 1.7]) k.box(x, 0.1, z, 0.1, 0.64, 1.3, BLN.iron); for (let i = 0; i < 4; i++) k.cyl(-1.5 + i, 0.81, z, 0.08, 0.08, 0.2, 6, i % 2 ? '#f2b32e' : '#fff6da'); } for (const x of [-2.7, 2.7]) berlinTree(k, x, -1.9, 0.85, 0.1); k.lit(-0.9, () => { for (let i = 0; i < 9; i++) k.ball(-2.4 + i * 0.6, 2.5 - Math.sin(i / 8 * Math.PI) * 0.4, 0, 0.08, '#ffd98a', { detail: 0 }); }); } },
  /* a snack stand: sausage, curry, a red and white roof */
  { n: 5, w: 3.8, d: 3, gap: 32, tall: true, make(k) { k.box(0, 0.05, -0.2, 3, 1.05, 1.7, '#f6efe0'); k.box(0, 0.4, 0.67, 3.04, 0.3, 0.06, BLN.red); k.box(0, 1.1, 0.72, 3.1, 0.08, 0.5, '#c9a066'); k.box(0, 1.1, -0.95, 3, 1, 0.12, '#e6dcc8'); for (const x of [-1.42, 1.42]) k.box(x, 1.1, -0.2, 0.1, 1, 1.6, '#e6dcc8'); k.lit(-0.5, () => k.box(0, 1.5, -0.86, 2.4, 0.4, 0.05, '#ffe0a0')); for (let i = 0; i < 6; i++) k.box(-1.5 + i * 0.6, 2.12, 0.1, 0.6, 0.1, 2.6, i % 2 ? '#fffaf0' : BLN.red, { rx: 0.1 }); k.at(0, 2.36, 0.4, 0, () => { k.cyl(-0.7, 0.14, 0, 0.17, 0.17, 1.4, 8, '#a8492c', { rz: -Math.PI / 2 }); k.box(0, 0.26, 0.02, 1.1, 0.07, 0.12, '#d5342f'); }); for (const x of [-1.2, 1.2]) k.cyl(x, 0.05, 1.3, 0.3, 0.06, 0.95, 8, '#e9e4d8'); } },
  /* a painted bear on its stone */
  { n: 3, w: 2.4, d: 2.4, gap: 40, tall: true, make(k, r) { const a = Math.floor(r() * 8); berlinBear(k, 0, 0.03, 0, 0.95, 0, BLN_PAINT[a], a % 2 ? '#fff6e4' : BLN_PAINT[(a + 3) % 8]); } },
  /* tables for ping pong, of concrete */
  { n: 4, w: 4.4, d: 3.4, gap: 34, make(k) { k.box(0, 0.02, 0, 4.2, 0.07, 3.2, '#c4b8a4'); k.box(0, 0.72, 0, 2.5, 0.1, 1.4, '#4f8f7a'); for (const x of [-0.8, 0.8]) k.box(x, 0.09, 0, 0.24, 0.63, 1, BLN.concrete); k.box(0, 0.82, 0, 0.05, 0.18, 1.5, '#e8ecef'); k.box(0, 0.826, 0, 2.5, 0.01, 0.05, '#ffffff'); } },
  /* a piece of the wall that was left */
  { n: 5, w: 4.4, d: 2, gap: 38, tall: true, make(k, r) { const a = Math.floor(r() * 8); k.box(0, 0.02, 0, 4.2, 0.08, 1.8, '#b7b2a8'); for (let i = 0; i < 3; i++) { const x = -1.25 + i * 1.25; k.box(x, 0.1, 0, 1.2, 2.1, 0.22, BLN.greyL); if (i !== 1) berlinMural(k, (a + i * 3) % 8, x - 0.56, 0.3, 0.12, 1.12, 1.8); berlinTag(k, berlinFlat(0.24), x, 0.75, 0.95, 0.5, r); } } },
  { n: 3, w: 3.4, d: 2.2, gap: 40, make(k, r) { k.box(0, 0.02, 0, 3.2, 0.06, 2, '#a9a49b'); berlinTrabi(k, 0, 0.08, 0, Math.PI / 2, ['#8fc0c9', '#e6d9a8', '#a8bf8a', '#d98a6a'][Math.floor(r() * 4)], 0.95); } },
  /* bicycles, one behind the other */
  { n: 10, w: 4, d: 2.2, gap: 20, make(k, r) { k.box(0, 0.02, 0, 3.8, 0.06, 2, '#bdb6a9'); for (let i = 0; i < 5; i++) { const x = -1.5 + i * 0.75, c = BLN_PAINT[Math.floor(r() * 8)]; for (const z of [-0.5, 0.5]) k.torus(x, 0.4, z, 0.3, 0.04, 9, BLN.iron, { rz: Math.PI / 2 }); k.beam([x, 0.4, -0.5], [x, 0.78, 0.36], 0.06, c); k.beam([x, 0.78, -0.2], [x, 0.4, 0.06], 0.06, c); k.beam([x, 0.4, 0.5], [x, 0.98, 0.36], 0.05, c); k.box(x, 0.98, 0.36, 0.42, 0.05, 0.05, BLN.iron); k.box(x, 0.84, -0.26, 0.14, 0.07, 0.26, C.dark); } } },
  SPOT.market(3, 30, [BLN.red, '#2f6f8a', '#3f7a4a', '#e0a02e'], ['#e0962e', '#c8402e', '#f0cf5a', '#7f9f4a']),
  SPOT.tables(6, 24, '#a39a8a', [BLN.red, '#f6efe0', '#2f6f8a', '#3f7a4a'], { seat: '#b58a5c', pot: C.red }),
  /* allotments: beds of cabbage */
  SPOT.plot(9, 22, '#8a6546', '#c9bb9a', ['#6fae3f', '#8fbf4a', '#5f9a3a', '#b8c95a']),
  SPOT.tree(30, 7.5, BLN.greyD, (k, r) => r() < 0.75 ? berlinTree(k, 0, 0, 0.95, 0.3) : k.poplar(0, 0, 0.8, 0.3), [C.red, '#fff3e0', BLN.yellow]),
  SPOT.bed(9, 16, BLN.greyD, [C.red, '#fff3e0', BLN.yellow], (k, r) => { if (r() < 0.6) { k.bench(0, 0, 0, 0.05); k.pot(1.15, 0.05, 0, 0.9, C.red); } else for (const x of [-0.8, 0, 0.8]) { k.box(x, 0.05, 0, 0.5, 0.42, 0.5, '#8f7355'); k.ball(x, 0.8, 0, 0.36, '#5f9f55', { detail: 1 }); } })
];
/* A tenement of the 1890s: coloured stucco, tall windows with cornices, balconies, shops, red tiles with dormers. One in six is a slab of the
   East instead: plates of concrete, loggias in bright colours, a flat roof. */
function berlinHouse(k, at, w, d, h, s) {
  const R = diceFor(k, ...at(0.5, 0.5)), F = sidesOf(k, at), pick = (a) => a[Math.floor(R() * a.length)], P = (u, v, y) => { const [x, z] = at(u, v); return [x, y, z]; }, FH = 1.55, floors = Math.max(1, Math.floor((h - 0.2) / FH)), slab = floors > 2 && R() < 0.26, old = R(), wall = slab ? pick(BERLIN_SLABS) : old < 0.34 ? pick(BERLIN_SOOT) : old < 0.42 ? pick(BERLIN_BRICK) : s.wall, trim = slab ? '#cfccc3' : old < 0.34 ? '#aaa08c' : old < 0.42 ? '#c2ae8c' : s.trim, fire = R() < 0.55 ? pick(BERLIN_BRICK) : pick(BERLIN_SOOT), worn = old < 0.75, dirt = shadeHex(wall, 0.8), loud = pick(['#c07a3c', '#4f8296', '#b89d45', '#7a9268', '#a8584a']), pub = pick(['#7a2f2a', '#2f5f4a', '#34506a', '#8a5a2e', '#4a3a5a']), flower = pick(['#e0344c', '#ff7fa3', '#ffb03a']);
  for (const n in F) {
    const W = F[n], len = W.len, main = n === 'front', side = n === 'start' || n === 'end', P = W.at;
    /* a fire wall: no windows, brick or grey plaster, a picture as high as the house or whatever people have sprayed on it */
    if (!s[n] || side && !slab && len > 2.6 && R() < 0.55) {
      W.wall(len / 2, 0, h, len, 0, fire); if (!s[n]) continue;
      if (floors > 1 && len > 3 && R() < 0.42) { const m = Math.min(len * 0.78, 3.6), y = FH * 0.95, [x, , z] = P(0, 0, 0.01), t = Math.floor(R() * 8); k.at(x, 0, z, W.ry, () => berlinMural(k, t, (len - m) / 2, y, 0, m, h - y - 0.5)); }
      else { berlinBare(k, P, len * (0.3 + R() * 0.4), h * (0.5 + R() * 0.2), 0.9 + R() * 0.8, 0.8 + R() * 0.7, R); for (let i = 0; i < 3; i++) berlinStreak(k, P, len * (0.15 + i * 0.33), h - 0.05, 0.5, 1 + R() * 1.4, shadeHex(fire, 0.8)); if (R() < 0.6) W.window(len * (R() < 0.5 ? 0.22 : 0.78), h * 0.55, h * 0.55 + 0.6, 0.42, trim); }
      berlinTag(k, P, len * 0.36, 0.72, Math.min(1.9, len * 0.5), 0.72, R); if (len > 3.4 && R() < 0.7) berlinTag(k, P, len * 0.78, 0.6, 0.9, 0.4, R); W.ledge(len / 2, h - 0.1, len + 0.1, 0.06, 0.12, '#8f887b'); continue;
    }
    W.wall(len / 2, FH + 0.1, h, len, 0, wall); W.pane(PANE.stone, len / 2, 0.02, FH + 0.12, len, 0, slab ? '#97948c' : old < 0.34 ? '#7f776a' : s.base);
    if (floors > 1) { for (let i = 0, m = worn ? 4 : 2; i < m; i++) berlinStreak(k, P, len * (i + 0.2 + R() * 0.6) / m, h - 0.1, 0.3 + R() * 0.5, 0.5 + R() * 1.3, dirt); if (worn && !slab && R() < 0.6) berlinBare(k, P, len * (0.2 + R() * 0.6), FH + 0.5 + R() * (h - FH - 1.2), 0.7 + R() * 0.8, 0.5 + R() * 0.6, R); }
    /* graffiti: low on the wall, as high as an arm reaches */
    const tags = Math.round(len / 1.9 * (0.5 + R() * 0.8)); for (let i = 0; i < tags; i++) { const w = 0.6 + R() * 0.7, t = len * (i + 0.5) / tags + (R() - 0.5) * 0.4; if (t > w / 2 && t < len - w / 2) berlinTag(k, P, t, 0.3 + R() * 0.12, w, 0.32 + R() * 0.1, R, 0.085); }
    if (main && s.shop && len > 2.3) {
      const m = Math.max(1, Math.round((len - 1) / 2)), sw = (len - 1.02) / m, left = R() < 0.5; W.window(left ? 0.55 : len - 0.55, 0.04, 1.44, 0.78, pick(BERLIN_DOORS), PANE.door, 0.05);
      for (let i = 0; i < m; i++) { const t = (left ? 0.98 : 0.08) + (i + 0.5) * sw; if (R() < 0.3) { W.pane(PANE.boards, t, 0.05, 1.5, sw - 0.14, 0.06, '#8b8d8e'); berlinTag(k, P, t, 0.85, (sw - 0.14) * 0.86, 0.75, R, 0.075); continue; } k.lit(R() < 0.75 ? dusk(0.02, 0.4) : dusk(), () => W.pane(PANE.shop, t, 0.05, 1.64, sw - 0.14, 0.06, pub)); if (R() < 0.32) W.awning(t, 1.5, sw - 0.14, 0.72, s.cloth); }
    } else { const m = Math.max(1, Math.round(len / 1.35)), door = main ? Math.floor(m / 2) : -1; for (let i = 0; i < m; i++) { const t = (i + 0.5) / m * len; if (i === door) { W.window(t, 0.04, 1.5, 0.96, pick(BERLIN_DOORS), PANE.door, 0.05); W.ledge(t, 1.52, 1.16, 0.2, 0.09, trim); } else if (main || R() > 0.25) W.window(t, 0.52, 1.4, 0.64, trim); } }
    if (floors > 1) W.ledge(len / 2, FH + 0.12, len + 0.02, slab ? 0.05 : 0.12, 0.12, trim);
    const bays = Math.max(1, Math.round(len / (main ? 1.2 : 1.5))), bal = main && s.balcony && floors > 1 ? Math.floor(R() * bays) : -1;
    for (let l = 1; l < floors; l++) {
      const y = 0.4 + l * FH; if (slab) { W.ledge(len / 2, y - 0.3, len, 0.03, 0.07, '#85827b'); if (main) W.pane(PANE.plain, len / 2, y - 0.12, y + 0.2, len - 0.2, 0.03, l % 2 ? loud : '#c3c0b7'); }
      for (let i = 0; i < bays; i++) {
        const t = (i + 0.5) / bays * len; if (!main && R() < 0.2) continue;
        if (i === bal || slab && main && i % 2 && bays > 2) { W.window(t, y - 0.1, y + 1, 0.9, trim, PANE.window, 0.05); W.balcony(t, y - 0.12, Math.min(1.5, len / bays + 0.1), 0.52, 0.46, slab ? loud : wall, trim, slab ? PANE.plain : PANE.rail); if (R() < 0.16) W.flowers(t, y + 0.08, 0.9, 0.5, flower); else if (R() < 0.6) { const [x, , z] = P(t + 0.3, 0, 0.6); k.cyl(x, y + 0.5, z, 0.2, 0.2, 0.05, 8, '#d6d4cd', { rx: 1.1 }); } continue; }
        W.window(t, y, y + (slab ? 0.84 : 1.02), slab ? 0.92 : 0.66, trim, PANE.window, 0.05); if (main && !slab) W.ledge(t, y + 1.06, 0.86, 0.12, 0.08, trim);
      }
    }
    if (main && floors > 2 && !slab && len > 2.6 && R() < 0.12) {      /* being done up: nets and boards on a scaffold that begins above people's heads */
      const top = h - 0.3, n = Math.max(2, Math.round(len / 1.3)); for (let i = 0; i < n; i++) if (R() < 0.8) W.pane(PANE.plain, (i + 0.5) / n * len, FH + 0.5, top - R() * 0.8, len / n - 0.05, 0.62, i % 3 ? '#8fae9a' : '#b9c3c4');
      for (let y = FH + 0.3; y < top; y += FH) W.ledge(len / 2, y, len, 0.66, 0.07, '#a8835a'); for (let i = 0; i <= n; i++) W.ledge(Math.min(len - 0.04, Math.max(0.04, i / n * len)), FH + 0.3, 0.06, 0.7, top - FH, '#8f959b');
    }
    W.ledge(len / 2, h - 0.14, len + (slab ? 0.04 : 0.3), slab ? 0.06 : 0.18, 0.18, trim);
  }
  if (slab || s.flat) {
    k.raw(upright([P(0, 0, h), P(1, 0, h), P(1, 1, h)]).flat().concat(upright([P(0, 0, h), P(1, 1, h), P(0, 1, h)]).flat()), '#77736d');
    for (const n in F) { const W = F[n], [x, , z] = W.at(W.len / 2, 0, -0.08); k.box(x, h - 0.04, z, W.len, 0.36, 0.16, wall, { ry: W.ry }); k.box(x, h + 0.32, z, W.len + 0.04, 0.06, 0.24, trim, { ry: W.ry }); }
    const [x, z] = at(0.4, 0.55), [x1, z1] = at(0.7, 0.4); k.box(x, h, z, 1.1, 0.8, 1, '#c9c5bb', { ry: F.front.ry }); k.box(x, h + 0.8, z, 1.24, 0.08, 1.14, '#8f8b84', { ry: F.front.ry }); k.cyl(x1, h, z1, 0.03, 0.04, 1.5, 4, BLN.iron); k.box(x1, h + 1.25, z1, 0.6, 0.04, 0.04, BLN.iron, { ry: F.front.ry }); return;
  }
  const rh = Math.min(1.75, d * 0.28), hip = Math.min(0.34, rh * 0.8 / w), roof = pitched(k, at, w, d, h + 0.02, rh, { color: s.roof[0], edge: '#5f4038', ridge: shadeHex(s.roof[0], 0.86), over: 0.26, ends: [s.start ? 0.24 : 0, s.end ? 0.24 : 0], hip: [s.start ? hip : 0, s.end ? hip : 0], wall });
  for (const n of ['front', 'back']) { if (!s[n]) continue; const W = F[n], m = Math.max(1, Math.round(W.len / 2.3)); for (let i = 0; i < m; i++) dormer(k, W, (i + 0.5) / m * W.len, h + 0.32, 0.6, 0.62, -0.32, -1.25, { wall: worn ? '#a59b89' : trim, roof: shadeHex(s.roof[0], 0.9) }); }
  const u = R() < 0.5 ? 0.2 : 0.8, [x, z] = at(u, 0.6); smoke(k, x, roof.top(u, 0.6) - 0.2, z, 0.42, 0.95, '#8a5a49', '#8f8b84', F.front.ry);
}
const BERLIN_BLOCKS = {
  walls: BERLIN_WALLS, base: ['#a39880', '#948a79', '#ada28a', '#857d70'], roofs: [['#8e5344', '#7d483b'], ['#9a6350', '#875444'], ['#74493f', '#653f37'], ['#66676c', '#57585e'], ['#706761', '#5f5751']], shutters: ['#e4d8c0'], trim: '#d9d1be', cloth: ['#a83a34', '#3f6272', '#4a6650', '#b08a3a', '#6f6a66'], mansard: true, floors: [3, 3, 4], court: '#a39c8f', flat: 0.1,
  build: (...a) => berlinHouse(...a),
  /* a square: the green pump of the street corners, a bear, limes */
  square(k, n) {
    k.box(0, 0.02, 0, 8, 0.1, 7.5, '#a39c8f'); k.box(0, 0.1, 0, 6.6, 0.04, 6.1, '#b5ac9b'); k.cyl(0, 0.12, 0, 1.3, 1.4, 0.28, 10, BLN.greyL); berlinBear(k, 0, 0.4, 0, 1, 0, BLN_PAINT[n % 8], n % 2 ? '#fff6e4' : BLN_PAINT[(n + 3) % 8]);
    for (const [x, z] of [[-3, -2.7], [3, -2.7], [-3, 2.7], [3, 2.7]]) berlinTree(k, x, z, 0.85, 0.1); for (const e of [-1, 1]) k.bench(e * 2.9, 0, -e * Math.PI / 2, 0.12);
    k.at(1.7, 0.12, 2.6, 0, () => { k.cyl(0, 0, 0, 0.14, 0.18, 1.3, 7, '#2f6a50'); k.cyl(0, 1.3, 0, 0.05, 0.2, 0.3, 7, '#2f6a50'); k.beam([0, 1.1, 0], [0.5, 0.6, 0], 0.06, '#2f6a50'); k.box(0, 0.75, 0.24, 0.08, 0.08, 0.36, '#2f6a50'); });
  },
  /* courtyards: a sandpit, a chestnut, bicycles or raised beds */
  yard(k, t, R) {
    k.cyl(0, 0.02, 0, 1.9, 2, 0.07, 9, '#a39c8f');
    if (t === 0) { k.box(0, 0.05, 0, 2, 0.24, 1.7, BLN.wood); k.box(0, 0.1, 0, 1.76, 0.24, 1.46, '#efd9a2'); k.cyl(0.4, 0.34, 0.2, 0.05, 0.22, 0.26, 7, '#e6c988'); k.box(-0.4, 0.34, -0.2, 0.22, 0.18, 0.22, BLN_PAINT[Math.floor(R() * 8)]); }
    else if (t === 1) { berlinTree(k, 0, 0, 0.95); k.bench(1.1, 0.9, 0.6, 0.08); }
    else if (t === 2) { for (const x of [-0.7, 0.7]) { k.box(x, 0.08, 0, 1, 0.42, 1.8, '#a8794c'); k.box(x, 0.44, 0, 0.84, 0.08, 1.64, '#7a5a3e'); for (let i = 0; i < 4; i++) k.ball(x, 0.6, -0.6 + i * 0.4, 0.2, i % 2 ? '#7fb54a' : flowerOf(R), { detail: 0 }); } }
    else { for (let i = 0; i < 3; i++) { const x = -0.8 + i * 0.8; k.box(x, 0.08, -0.4, 0.62, 0.95, 0.56, ['#5a6068', '#d9a82e', '#3f7fb0'][i]); k.box(x, 1.03, -0.38, 0.68, 0.08, 0.62, BLN.iron); } k.bush(0.9, 0.9, 0.7, 0.05); }
  }
};
function flowerOf(R) { return ['#e0344c', '#ff7fa3', '#ffb03a', '#ffffff'][Math.floor(R() * 4)]; }
/* The car park: yellow and green like a station of the elevated railway, white tiles, a roof of glass over the ramp. See buildCarPark(). */
const BERLIN_CAR_PARK = {
  tall: [2.4, 2.6, 4.6, 4.7, 4.8, 5.8, 5.9], pave: '#bfb9ad', tar: '#77777c', stone: BLN.greyL, stoneD: BLN.greyD, trim: '#efece4', iron: '#3f5a50', ticket: '#2f5a4a', flower: C.red, pot: '#6b7280', car: '#f3efe6',
  mouth(k, s, L, X, Rr, z0, z1) {
    const g = this.iron, h = 2.35, n = 6; for (const x of [L, X, Rr]) for (const z of [z0, z1]) k.box(x, 0.63, z, 0.13, h - 0.63, 0.13, g); k.box(X, h, z0, Rr - L + 0.5, 0.14, 0.12, g); k.box(X, h, z1, Rr - L + 0.5, 0.14, 0.12, g);
    for (let i = 0; i < n; i++) { const a = L - 0.25 + i * (Rr - L + 0.5) / n, b = a + (Rr - L + 0.5) / n; k.lit(-1.15, () => k.quad([a, h + 0.2, z1 + 0.5], [b, h + 0.2, z1 + 0.5], [b, h + 0.42, z0 - 0.4], [a, h + 0.42, z0 - 0.4], i % 2 ? '#b2cfd8' : '#a1c3cf')); } for (let i = 0; i <= n; i++) { const a = L - 0.25 + i * (Rr - L + 0.5) / n; k.beam([a, h + 0.22, z1 + 0.5], [a, h + 0.44, z0 - 0.4], 0.07, g); }
    k.box(X, h + 0.1, z1 + 0.52, Rr - L + 0.6, 0.3, 0.08, BLN.yellow); for (const x of [L - 0.14, Rr + 0.14]) k.pane(PANE.rail, [x, 0.86, 0.5], [0, 0, 3], [0, 0.24, 0], BLN.greyL);
  },
  house(k, s, w, d, h, tall) {
    const F = sidesOf(k, boxPlan(w, d)), wall = '#c4ad7c', trim = '#d9d1be';
    for (const n in F) {
      const V = F[n], l = V.len, front = n === 'front'; V.pane(PANE.stone, l / 2, 0, tall ? 2.3 : h, l, 0, '#c9b892'); if (tall) { V.wall(l / 2, 2.3, h, l, 0, wall); V.ledge(l / 2, 2.25, l + 0.02, 0.13, 0.13, trim); } V.ledge(l / 2, h - 0.18, l + 0.3, 0.18, 0.2, trim);
      for (const t of [l * 0.17, l * 0.83]) { if (front && l < 3.2) continue; V.window(t, 0.6, 1.75, front ? 0.55 : 0.68, trim); if (s >= 3) V.flowers(t, 0.6, 0.55, 0.05, C.red, '#3f4252'); }
      if (tall) for (const t of front ? [0.2, 0.5, 0.8] : [0.28, 0.72]) V.window(l * t, 2.65, 3.7, 0.72, trim, PANE.window, 0.04);
    }
    F.front.window(w / 2, 0.02, 1.8, 1.25, this.ticket, PANE.door, 0.09); k.arch(0, 0, d / 2 + 0.05, 1.6, 2.02, 0.24, 1.18, 1.78, trim);
    pitched(k, boxPlan(w, d), w, d, h + 0.02, 1.15, { color: '#b85a3e', edge: '#5f4038', ridge: '#9f4c34', over: 0.26, ends: [0.26, 0.26], hip: [0.2, 0.2], wall }); if (s >= 5) smoke(k, w * 0.24, h + 0.5, -0.4, 0.4, 0.9, BLN.brick, '#8f8b84');
  },
  first(k, x, z) { k.poplar(x, z, 0.55, 0.1); },
  garden(k, s) {
    k.bench(0.2, -1.2, Math.PI / 2, 0.1); for (const x of [0.6, 3.6]) berlinTree(k, x, -3.2, 0.62, 0.1); parkBed(k, 2.1, -3, BLN.grey, BLN.greyL, C.red); potted(k, 7.3, 0.1, -0.6, 1.6, C.leaf, this.pot); if (s >= 4) { k.poplar(7.2, -3.4, 0.65, 0.1); potted(k, 7.3, 0.1, 0.6, 1.4, BLN.yellow, this.pot); }
  },
  /* the green iron pump of the street corners over a stone trough */
  water(k) { const g = '#2f6a50'; k.cyl(0, 0, 0, 0.62, 0.68, 0.16, 8, BLN.greyD); k.box(0, 0.16, 0.34, 0.8, 0.32, 0.5, BLN.greyL); k.lit(0.1, () => k.box(0, 0.46, 0.34, 0.64, 0.05, 0.36, C.water)); k.cyl(0, 0.16, -0.12, 0.16, 0.2, 1.3, 8, g); k.cyl(0, 1.46, -0.12, 0.22, 0.22, 0.1, 8, g); k.cyl(0, 1.56, -0.12, 0.03, 0.2, 0.36, 8, g); k.box(0, 0.98, 0.14, 0.1, 0.1, 0.42, g); k.beam([0.12, 1.3, -0.12], [0.56, 0.74, -0.12], 0.07, g); }
};

const BERLIN_THEME = {
  carPark: BERLIN_CAR_PARK,
  calm: { trim: '#c9c1b0', square: '#a59d8f' }, spots: BERLIN_SPOTS, water: ['#3f6f6a', '#4c7a74', '#5f8f86', '#9dbab2', '#dde8e2'],
  grass: '#8a9f55', blobs: ['#97a85c', '#7c9149'], pave: '#b6aea0', stones: ['#c0b8aa', '#a39c90', '#b7afa1'], walk: '#bab2a4', slabs: ['#a8a192', '#bdb6a8'], kerb: '#8f8a7e', tar: '#6f7175', setts: ['#67696d', '#7a7c80'], bank: '#a59d8c', wall: '#bfb6a4', flowers: [C.red, '#ffffff', BLN.yellow, C.pink],
  blocks: BERLIN_BLOCKS, floors: (R, town) => town && R() < 0.6 ? 3 : 2, houseMax: 96,
  house(k, R, w, d, fl) { berlinHouse(k, boxPlan(w, d), w, d, fl * 1.55 + 0.3, { fl, front: true, back: true, start: true, end: true, wall: shadeOf(k, BERLIN_WALLS), base: '#a39880', roof: shadeOf(k, BERLIN_BLOCKS.roofs), cloth: '#a83a34', trim: '#d9d1be', shop: false, balcony: true }); },
  gate: (k) => gateArch(k, { wall: BLN.brick, trim: BLN.sandL, tower: BLN.brickD, flag: BLN.red, stripe: '#ffffff', roof: (q, x) => { q.cyl(x, 5.7, 0, 0, 1.6, 2.6, 8, BLN.copper); } }),
  /* lamps; on the last one the two brick towers of the Oberbaum bridge */
  bridge(k, n, len) {
    if (n < 2) { for (const d of [-1, 1]) for (const x of [-len * 0.36, -len * 0.12, len * 0.12, len * 0.36]) k.lamp(x, d * 3.2, 2.2, 0.4); if (n === 1) for (const d of [-1, 1]) for (const x of [-len / 2 - 0.35, len / 2 + 0.35]) { k.box(x, 0, d * 3.3, 0.95, 1.7, 0.95, BLN.sandL); k.statue(x, 1.7, d * 3.3, 0.95, '#f4f1ea', { base: false, wings: '#f4f1ea' }); } return; }
    for (const d of [-1, 1]) for (const x of [-len / 2 - 0.35, len / 2 + 0.35]) { k.box(x, 0, d * 3.35, 1.15, 5.2, 1.15, BLN.brick); for (const y of [1.5, 3.1, 4.7]) k.box(x, y, d * 3.35, 1.21, 0.18, 1.21, BLN.sandL); k.box(x, 5.2, d * 3.35, 1.4, 0.24, 1.4, BLN.brickD); pyramid(k, x, 5.44, d * 3.35, 1.3, 1.9, BLN.brickD); k.ball(x, 7.4, d * 3.35, 0.13, C.gold, { detail: 0 }); k.lit(-0.5, () => k.box(x, 3.6, d * 3.35, 1.18, 0.7, 0.36, BLN.pane)); }
    for (const d of [-1, 1]) for (const x of [-len * 0.24, len * 0.24]) k.lamp(x, d * 3.2, 2.2, 0.4);
  },
  /* the Victory Column */
  centre(k) {
    k.box(0, 0.6, 0, 2, 0.8, 2, '#a86a58'); k.box(0, 1.4, 0, 2.2, 0.14, 2.2, BLN.sandL); ringDo(8, 0.82, 0.82, (x, z) => k.cyl(x, 1.54, z, 0.09, 0.1, 0.9, 6, BLN.sandL)); k.cyl(0, 1.54, 0, 0.6, 0.6, 0.9, 10, '#8f9aa0'); k.cyl(0, 2.44, 0, 1.02, 1.02, 0.18, 12, BLN.sandL);
    for (let i = 0; i < 4; i++) { const r = 0.52 - i * 0.045; k.cyl(0, 2.62 + i * 1.15, 0, r - 0.04, r, 1.15, 12, BLN.sand); k.cyl(0, 2.62 + i * 1.15 + 0.98, 0, r + 0.03, r + 0.03, 0.17, 12, C.gold); } k.cyl(0, 7.22, 0, 0.66, 0.42, 0.26, 12, BLN.sandL); k.box(0, 7.48, 0, 0.7, 0.3, 0.7, BLN.sandL); k.statue(0, 7.78, 0, 1.05, C.gold, { base: false, wings: C.gold, pose: 'raise' });
  },
  pavilion(k) { ringDo(8, 1.2, 1.2, (x, z) => k.cyl(x, 0.45, z, 0.06, 0.08, 1.9, 6, '#f6f1e6')); k.cyl(0, 2.3, 0, 1.45, 1.45, 0.16, 8, '#f6f1e6'); k.cyl(0, 2.45, 0, 0.25, 1.65, 0.9, 8, BLN.copper); k.ball(0, 3.4, 0, 0.16, C.gold, { detail: 0 }); },
  parkTree: (k, x, z, i, s) => i % 4 === 1 ? k.poplar(x, z, s) : i % 4 === 3 ? k.bush(x, z, s * 1.2, 0.02) : berlinTree(k, x, z, s * 1.15),
  /* a lime tree for the avenue that is named after them */
  alley(k) { k.plane(0, 0, 1, 0, ['#84a04a', '#6b8a3f']); },
  tree(k, x, z, q, s) { if (q < 0.4) berlinTree(k, x, z, s * 1.1); else if (q < 0.55) k.poplar(x, z, s); else if (q < 0.75) k.fir(x, z, s, 0.02); else k.bush(x, z, s * 1.2, 0.02, q > 0.93 ? '#e8c94a' : null); },
  /* the flat white boats that go round the museums */
  boat(q, i) { const c = i ? BLN.red : '#2f6f8a'; q.box(0, 0, 0, 2.3, 0.62, 6, C.white, { taper: 1.08 }); q.cyl(0, 0, 3.2, 1.25, 1.1, 0.62, 4, C.white); q.box(0, 0.62, 0, 2.46, 0.12, 6.4, c); q.lit(0.2, () => q.box(0, 0.74, 1, 1.9, 0.7, 2.4, '#a9d8ea', { taper: 0.94 })); q.box(0, 1.44, 1, 2, 0.1, 2.6, C.white); for (let j = 0; j < 8; j++) { const x = j % 2 ? 0.55 : -0.55, z = -2.5 + Math.floor(j / 2) * 0.66; q.box(x, 0.74, z, 0.34, 0.45, 0.24, [C.blue, C.pink, C.gold, C.leaf][j % 4]); q.ball(x, 1.36, z, 0.19, ['#f3c39b', '#d9a27a', '#8f5f42'][j % 3]); } berlinFlag(q, 0, 0.7, -3.05, 1.8, 0.9); },
  land: {
    haze: '#dde8ee', hill: 5, peak: 13, seed: 51, road: '#c4bba6', shore: '#e3d3a4', woods: 0.72,
    ground: ['#8fc452', '#a0d160', '#82b84a', '#b4d66c', '#cfd476'], high: ['#7aa654', '#88b060', '#98ba6c'],
    lakes: [[-112, 34, 14], [104, -70, 11], [-44, -118, 12]],
    fields: [['#ecca62', '#dcb247', 'wheat'], ['#f4d95e', '#8fbf4a', 'low'], ['#a9d35f', '#7fb54a', 'low'], ['#c9b26a', '#a8b050', 'wheat'], ['#8fc650', '#6da63e', 'rows']], fieldCount: 30,
    trees: [[5, (k) => k.fir(0, 0, 1.35, 0)], [3, (k) => berlinTree(k, 0, 0, 1.4, 0)], [1, (k) => k.poplar(0, 0, 1.25, 0)], [1, (k) => k.bush(0, 0, 1.6, 0)]], treeCount: 760, avenue: 0,
    farm(k, R, i) { const w = 3.8 + R() * 1.6, c = i % 3 ? BLN.brick : '#efe0be'; k.box(0, -0.6, 0, w, 2.5, 3.2, c); k.gable(0, 1.9, 0, w + 0.4, 1.7, 3.7, i % 2 ? '#b85a3e' : '#8f5140', { ry: 0 }); for (const x of [-w / 4, w / 4]) k.lit(dusk(), () => k.box(x, 0.7, 1.62, 0.55, 0.7, 0.08, BLN.pane)); k.box(0, 0, 1.63, 0.7, 1.3, 0.1, '#2f5a48'); k.box(w * 0.5 + 1.6, -0.6, -0.4, 2.8, 2, 2.6, BLN.wood); k.gable(w * 0.5 + 1.6, 1.4, -0.4, 3.1, 1.2, 2.9, '#8f5140'); },
    extras(L) {
      const k = L.k;
      for (let i = 0; i < 7; i++) { const p = L.spot(1.15, 2.2, 4); if (p) k.at(p[0], p[1] - 0.3, p[2], 0.7, () => { /* wind turbines */ k.cyl(0, 0, 0, 0.16, 0.36, 11, 8, '#f3f5f6'); k.box(0, 10.9, 0.1, 0.5, 0.5, 1.1, '#f3f5f6'); k.at(0, 11.15, 0.75, 0, () => { for (let j = 0; j < 3; j++) k.at(0, 0, 0, 0, () => k.box(0, 0.1, 0, 0.32, 5, 0.09, '#f8f9fa', { taper: 0.35 }), 1, 0, j * 2.094 + i); k.ball(0, 0, 0, 0.3, '#e2e6e9', { detail: 0 }); }); }); }
      const c = L.spot(1.1, 1.6, 12, 3); if (c) k.at(c[0], c[1] - 0.2, c[2], 0.7, () => { /* Sanssouci: a low yellow palace over terraces of vines */ for (let i = 0; i < 4; i++) { k.box(0, -1.4 + i * 0.7, 5.6 - i * 1.5, 18 - i, 0.7, 5, '#d9cfb8'); k.wave(0.004, () => k.box(0, -0.78 + i * 0.7, 7.9 - i * 1.5, 15 - i, 0.4, 0.3, '#6a9a42')); } k.box(0, 1.4, -2.4, 14, 2.6, 3.6, '#f3cf6a'); k.box(0, 4, -2.4, 14.4, 0.24, 4, '#fbf5e6'); mansard(k, 0, 4.2, -2.4, 14, 3.8, 0.8, 0.9, BLN.slate); for (let i = 0; i < 9; i++) k.lit(dusk(), () => k.box(-6 + i * 1.5, 1.7, -0.58, 0.7, 1.8, 0.08, BLN.pane)); k.cyl(0, 1.4, -1.2, 2.1, 2.1, 2.7, 14, '#f3cf6a'); k.cyl(0, 4.1, -1.2, 2.3, 2.3, 0.2, 14, '#fbf5e6'); k.dome(0, 4.3, -1.2, 2.05, 1.7, 14, BLN.copper); k.ball(0, 6.1, -1.2, 0.18, C.gold, { detail: 0 }); });
      for (let i = 0; i < 24; i++) { const p = L.spot(1.04, 1.8, 1.2); if (!p) continue; i % 3 ? k.cyl(p[0], p[1] + 0.55, p[2], 0.6, 0.6, 1.1, 10, '#ecca62', { rz: Math.PI / 2, ry: i }) : k.at(p[0], p[1], p[2], i, () => { k.box(0, 0.45, 0, 0.6, 0.6, 1.3, '#fffaf0'); k.box(0.12, 0.62, 0.1, 0.5, 0.45, 0.5, C.dark); k.box(0, 0.75, 0.8, 0.36, 0.4, 0.45, '#fffaf0'); for (const a of [-0.2, 0.2]) for (const b of [-0.45, 0.45]) k.box(a, 0, b, 0.14, 0.5, 0.14, C.dark); }); }
    }
  }
};

CITIES.push((() => {
  const projects = makeProjects({ gelato: ['Currywurst stands', 'Sausage, sauce and curry by every queue.'], lights: ['Beer gardens and bulbs', 'Long tables under strings of light.'], vespa: ['Scooter hire', 'Scooters hum down the wide avenues.'], boats: ['Spree cruises', 'Flat boats slip under the low bridges.'], balloon: ['Balloon rides', 'East and west in one look.'] });
  const goals = makeGoals(BERLIN_SITES, projects, 'the kaiser', 'Legendary');
  return {
    id: 'berlin', light: BERLIN_LIGHT, name: 'Berlin', country: 'Germany', lat: 52.5, lon: 13.4, stars: 22, hero: 'fernsehturm', tagline: 'Turning up the bass', text: 'A painted wall, a gate and a silver ball in the sky.', stages: ['Worn', 'Patched', 'Restored', 'Splendid', 'Legendary'], landmarks: BERLIN_SITES, projects, quests: goals, plan: berlinPlan, theme: BERLIN_THEME,
    traffic: { cinque: 7, berlina: 16, taxi: 9, van: 8, ape: 0, vespa: 5, bus: 1 },
    guideLines: ['This way, bitte!', 'Mind the bike lane!', 'Follow the flag!', 'Currywurst after this.', 'Any questions?', 'No climbing!', 'Alles klar?'], touristLines: ['Wunderbar!', 'Wow!', 'Selfie time!', 'My feet...', 'So much sky!', 'Pretzel next?', 'Is that the wall?', 'Photo, please?'],
    vip: { name: 'the kaiser', cap: 'The kaiser', from: ['gateNW', 'gateW', 'gateQs'], to: ['airport', 'gateS', 'gateE'], mid: ['reichstag', 'tor', 'bE2'],
      model(k) { k.box(0, -0.4, 0, 0.5, 0.5, 0.36, '#f3f1ea', { taper: 0.94 }); k.box(0, 0.06, 0, 0.56, 0.46, 0.36, '#2c3f73', { taper: 1.06 }); k.box(0, 0.08, 0.17, 0.12, 0.42, 0.06, BLN.red, { rz: 0.5 }); for (const d of [-1, 1]) { k.box(d * 0.3, 0.46, 0, 0.2, 0.09, 0.36, C.gold); k.box(d * 0.1, 0.72, 0.25, 0.2, 0.06, 0.07, '#8a8078', { rz: d * 0.45 }); } k.cyl(0, 0.94, 0, 0.27, 0.31, 0.12, 9, '#2f2f38'); k.dome(0, 1.06, 0, 0.27, 0.26, 9, '#2f2f38', { rings: 3 }); k.box(0, 0.98, 0.27, 0.22, 0.18, 0.05, C.gold); k.cyl(0, 1.3, 0, 0.02, 0.06, 0.3, 6, C.gold); } }
  };
})());
