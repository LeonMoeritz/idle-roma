/* Modelling helpers, then the eight attractions of Rome. Each builder takes a Kit and a stage 1-5 and models
   that stage from scratch: ruin, repaired, restored, grand, imperial.
   Local frame: front faces +z, ground at y = 0.
   `out` collects the moving extras: water jets, flames, label height. */

/* ---------- helpers ---------- */
function arcPts(cx, cz, rx, rz, a0, a1, n) {
  const p = [];
  for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n; p.push([cx + Math.cos(a) * rx, cz + Math.sin(a) * rz]); }
  return p;
}
function rim(k, pts, y, h, t, color, over = 1.06) {
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, z0] = pts[i], [x1, z1] = pts[i + 1], L = Math.hypot(x1 - x0, z1 - z0);
    k.box((x0 + x1) / 2, y, (z0 + z1) / 2, L * over, h, t, color, { ry: -Math.atan2(z1 - z0, x1 - x0) });
  }
}
function pool(k, cx, cz, rx, rz, a0, a1, y, n = 14, rings = 4) {
  const P = (i, j) => { const a = a0 + (a1 - a0) * i / n, r = j / rings; return [cx + Math.cos(a) * rx * r, y, cz + Math.sin(a) * rz * r]; };
  const sw = k.sway, gl = k.glow, ao = k.ao, jt = k.jitter; k.sway = -0.05; k.glow = 0.22; k.ao = false; k.jitter = 0;
  for (let i = 0; i < n; i++) for (let j = 0; j < rings; j++)
    k.quad(P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1), j === rings - 1 ? '#5ccdf1' : C.water);
  /* loose ripples, drawn out along the rim */
  for (let i = 0; i < rx * rz * 1.1; i++) {
    const a = a0 + (a1 - a0) * (0.06 + 0.88 * k.rand()), q = 0.3 + k.rand() * 0.55, l = 0.1 + k.rand() * 0.12, h = 0.05 + k.rand() * 0.05, E = (b, o) => [cx + Math.cos(b) * (rx * q + o), y + 0.1, cz + Math.sin(b) * (rz * q + o)];
    k.quad(E(a - l, 0), E(a, h), E(a + l, 0), E(a, -h), C.waterLight);
  }
  k.sway = sw; k.glow = gl; k.ao = ao; k.jitter = jt;
}
/* Flat ring between two ellipses, with an inner riser of height h. */
function ellRing(k, a0, b0, a1, b1, y, h, color, n = 30, from = 0, to = 1, side) {
  for (let i = Math.round(n * from); i < Math.round(n * to); i++) {
    const t = i / n * Math.PI * 2, u = (i + 1) / n * Math.PI * 2, ct = Math.cos(t), st = Math.sin(t), cu = Math.cos(u), su = Math.sin(u);
    k.quad([ct * a0, y, st * b0], [cu * a0, y, su * b0], [cu * a1, y, su * b1], [ct * a1, y, st * b1], color);
    if (h) k.quad([ct * a1, y - h, st * b1], [cu * a1, y - h, su * b1], [cu * a1, y, su * b1], [ct * a1, y, st * b1], side || color);
  }
}
function windows(k, x0, x1, n, y, z, w, h, o = {}) {
  for (let i = 0; i < n; i++) {
    const x = n === 1 ? (x0 + x1) / 2 : x0 + (x1 - x0) * i / (n - 1);
    k.box(x, y - 0.08, z, w + 0.22, h + 0.2, 0.1, o.frame || C.marble);
    if (o.lit) k.lit(0.55, () => k.box(x, y, z + 0.04, w, h, 0.08, '#ffd87a')); else k.lit(k.inner && dusk(0.03, 0.6), () => k.box(x, y, z + 0.04, w, h, 0.08, o.glass || C.dark));
    if (o.hood) k.gable(x, y + h + 0.1, z + 0.05, w + 0.34, 0.24, 0.2, o.hood);
  }
}
function ringDo(n, rx, rz, fn, cx = 0, cz = 0, a0 = 0, a1 = Math.PI * 2) {
  for (let i = 0; i < n; i++) { const a = a0 + (a1 - a0) * i / n; fn(cx + Math.cos(a) * rx, cz + Math.sin(a) * rz, Math.atan2(Math.cos(a), Math.sin(a)), i, a); }
}
function domeRibs(k, x, y, z, r, h, n, color, w = 0.16, rings = 5) {
  for (let i = 0; i < n; i++) {
    const a = i / n * Math.PI * 2;
    k.at(x, y, z, a, () => {
      for (let j = 0; j < rings; j++) {
        const p = j / rings * Math.PI / 2, q = (j + 1) / rings * Math.PI / 2;
        const z0 = Math.cos(p) * r, y0 = Math.sin(p) * h, z1 = Math.cos(q) * r, y1 = Math.sin(q) * h, L = Math.hypot(z1 - z0, y1 - y0);
        k.box(0, y0, z0, w, L * 1.04, w, color, { rx: Math.atan2(z1 - z0, y1 - y0) });
      }
    });
  }
}
function obelisk(k, x, y, z, h, color, tip) {
  k.box(x, y, z, 1.3, 0.3, 1.3, C.travLight); k.box(x, y + 0.3, z, 0.9, 0.7, 0.9, C.marble);
  k.box(x, y + 1, z, 0.6, h, 0.6, color, { taper: 0.66 }); k.cyl(x, y + 1 + h, z, 0, 0.29, 0.5, 4, tip || color, { ry: Math.PI / 4 });
  if (tip) k.ball(x, y + 1.65 + h, z, 0.16, tip, { detail: 0 });
}
function cross(k, x, y, z, h, color) { k.box(x, y, z, h * 0.14, h, h * 0.14, color); k.box(x, y + h * 0.58, z, h * 0.6, h * 0.14, h * 0.14, color); }
function brazier(k, x, z, out, y = 0.1) {
  k.cyl(x, y, z, 0.14, 0.3, 1.0, 6, C.marble); k.cyl(x, y + 1, z, 0.45, 0.2, 0.3, 8, C.goldDark);
  out.flames.push([x, y + 1.25, z]);
}
function gardenBed(k, x, z, w, d, n, colors, y = 0.1) {
  k.box(x, y, z, w, 0.22, d, C.travDark); k.box(x, y + 0.02, z, w - 0.2, 0.28, d - 0.2, C.grassDark);
  k.wave(0.02, () => { for (let i = 0; i < n; i++) k.ball(x + (k.rand() - 0.5) * (w - 0.5), y + 0.36, z + (k.rand() - 0.5) * (d - 0.4), 0.2, colors[i % colors.length], { detail: 0 }); });
}
/* Plot outlines: rounded at the front (rf) and back (rb), so no two pieces of ground share a square edge. */
const PLOTS = {
  trevi: { w: 16, d: 13, rf: 5.5, rb: 2.5 }, steps: { w: 18, d: 17, rf: 5, rb: 1.6 }, pantheon: { w: 15, d: 18, rf: 2.8, rb: 6.8 }, forum: { w: 21, d: 15, rf: 3.4, rb: 4.5 },
  colosseum: { w: 27, d: 24.8, rf: 9.6, rb: 12 }, castel: { w: 17, d: 18.4, rf: 3.2, rb: 2.6 }, circus: { w: 35.4, d: 17, rf: 5, rb: 5.5 }, peter: { w: 21, d: 27, rf: 6, rb: 4 }
};
/* Same number of points for every inset, so two outlines can be joined into a band. */
function plotOutline({ w, d, rf, rb }, inset = 0) {
  const out = [], hw = w / 2, hd = d / 2, side = (x0, z0, x1, z1) => { const n = Math.max(2, Math.round(Math.hypot(x1 - x0, z1 - z0) / 1.6)); return [x0, z0, x1, z1, n]; };
  const corner = (cx, cz, r, a0) => { for (let i = 0; i <= 6; i++) { const a = a0 + i / 6 * Math.PI / 2, q = Math.max(0.2, r - inset); out.push([cx + Math.sign(cx) * Math.max(0, inset - r + 0.2) * -1 + Math.cos(a) * q, cz + Math.sign(cz) * Math.max(0, inset - r + 0.2) * -1 + Math.sin(a) * q]); } };
  const line = (s) => { const a = out.at(-1), [x0, z0, x1, z1, n] = s; s.from = out.length; for (let i = 1; i < n; i++) out.push([x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n]); return a; };
  corner(hw - rf, hd - rf, rf, 0); line(side(hw - rf, hd - inset, -hw + rf, hd - inset));
  corner(-hw + rf, hd - rf, rf, Math.PI / 2); line(side(-hw + inset, hd - rf, -hw + inset, -hd + rb));
  corner(-hw + rb, -hd + rb, rb, Math.PI); line(side(-hw + rb, -hd + inset, hw - rb, -hd + inset));
  corner(hw - rb, -hd + rb, rb, Math.PI * 1.5); line(side(hw - inset, -hd + rb, hw - inset, hd - rf));
  return out;
}
function inPlot({ w, d, rf, rb }, x, z, inset = 0) {
  const hw = w / 2, hd = d / 2, r = z > 0 ? rf : rb, ax = Math.abs(x), az = Math.abs(z); if (ax > hw - inset || az > hd - inset) return false;
  return !(ax > hw - r && az > hd - r) || Math.hypot(ax - hw + r, az - hd + r) < r - inset;
}
function bandOn(k, A, B, y, color, fn) { for (let i = 0; i < A.length; i++) { const j = (i + 1) % A.length; if (fn && !fn(i)) continue; k.quad([A[i][0], y, A[i][1]], [A[j][0], y, A[j][1]], [B[j][0], y, B[j][1]], [B[i][0], y, B[i][1]], color); } }
/* Paving colours by city: field and line run from stage 1 to 5. */
const TONES = {
  warm: { field: ['#e6cc9c', '#efdab2', '#f4e2bf', '#f8e8cb', '#fbeed4'], line: ['#dcbf8d', '#d9a877', C.goldDark], side: C.travDark, top: [C.travLight, C.marble], old: ['#f3dfb8', '#d9bd8a', '#e9d2a4'], fine: ['#fff4dc', '#ecd5ab', '#f9e6c4'], tooth: ['#e6c08f', '#f0b45c'], weed: ['#93c84d', '#a7d65f'] },
  paris: { field: ['#d9cfbd', '#e2d9c8', '#ebe3d4', '#f1eadd', '#f6f0e5'], line: ['#c9bca5', '#b9c4d3', C.goldDark], side: '#b5a890', top: ['#efe8da', C.marble], old: ['#e8dfce', '#c9bda7', '#dcd2bf'], fine: ['#fbf6ec', '#ddd3c1', '#f3ecdf'], tooth: ['#b9c4d3', '#8fa6c4'], weed: ['#8cc653', '#a3d468'] },
  sand: { field: ['#e8c284', '#edcb90', '#f2d6a2', '#f6dfb2', '#fae8c4'], line: ['#d8ab68', '#c98d5a', C.goldDark], side: '#c4935a', top: ['#f3d9a6', '#fdf0d2'], old: ['#f2d49c', '#d9ad6c', '#e6bf84'], fine: ['#fdeac4', '#e8c893', '#f7dcae'], tooth: ['#d98a5a', '#2f9fb0'], weed: ['#e2b877', '#f1d199'] },
  zen: { field: ['#bdbba8', '#cbc9ba', '#d6d4c8', '#dfddd3', '#e8e6de'], line: ['#a3a294', '#c2594a', '#c9402f'], side: '#8d8b80', top: ['#dddbd0', '#f2f0ea'], old: ['#cfcdbd', '#a9a795', '#c2c0b0'], fine: ['#efede6', '#c9c7bc', '#e2e0d6'], tooth: ['#d98f80', '#e0604c'], weed: ['#7fb457', '#97c667'] }
};
/* One calm paving colour, loose flagstones at odd angles, and inlaid bands that get richer with each stage. */
function plaza(k, id, s) {
  const p = PLOTS[id], T = TONES[p.tone || 'warm'], R = k.rand, at = (i) => plotOutline(p, i), field = T.field[s - 1], line = T.line[Math.max(0, s - 3)];
  k.ao = false; const j = k.jitter; k.jitter = 0;
  k.slab(at(0), 0.12, 0.12, T.top[s >= 4 ? 1 : 0], T.side); k.slab(at(0.32), 0.126, 0, field);
  const stones = s >= 3 ? T.fine : T.old;
  for (let i = 0; i < p.w * p.d * (s >= 3 ? 0.2 : 0.28); i++) {
    const x = (R() - 0.5) * p.w, z = (R() - 0.5) * p.d, r = 0.35 + R() * 0.5, n = 4 + Math.floor(R() * 3), a = R() * 6; if (!inPlot(p, x, z, r + (s >= 4 ? 2.2 : 0.6))) continue;
    const grassy = s === 1 && R() < 0.3, q = []; for (let m = 0; m < n; m++) { const u = a + m / n * 6.2832, l = r * (grassy ? 1.5 : 1) * (0.85 + R() * 0.3); q.push([x + Math.cos(u) * l * 1.25, z + Math.sin(u) * l]); }
    k.slab(q, grassy ? 0.136 : 0.131, 0, grassy ? T.weed[i % 2] : stones[Math.floor(R() * 3)]);
  }
  if (s >= 3) bandOn(k, at(0.85), at(1.08), 0.134, line);
  if (s >= 4) {
    const A = at(1.3), B = at(2.15); bandOn(k, at(2.3), at(2.44), 0.134, line);
    for (let i = 0; i < A.length; i++) { const m = (i + 1) % A.length, e = [(B[i][0] + B[m][0]) / 2, (B[i][1] + B[m][1]) / 2]; if (Math.hypot(A[i][0] - A[m][0], A[i][1] - A[m][1]) < 0.25) continue; k.slab([A[i], A[m], e], 0.134, 0, T.tooth[s - 4]); }
  }
  k.jitter = j; k.ao = true;
}
/* Something that turns: windmill sails, a beacon. The game animates it, portraits draw it standing still. */
function spinner(k, out, x, y, z, ry, speed, fn) { if (out.spin) out.spin.push({ x, y, z, ry, speed, fn }); else k.at(x, y, z, ry, fn); }
/* A roof or base with sloping sides: w x d at the bottom, drawn in by inset at the top. */
function mansard(k, x, y, z, w, d, h, inset, color, top = color) {
  const W = w / 2, D = d / 2, U = W - inset, V = D - inset, A = [[-W, -D], [W, -D], [W, D], [-W, D]], B = [[-U, -V], [U, -V], [U, V], [-U, V]];
  return k.at(x, y, z, 0, () => { for (let i = 0; i < 4; i++) { const j = (i + 1) % 4; k.quad([A[i][0], 0, A[i][1]], [A[j][0], 0, A[j][1]], [B[j][0], h, B[j][1]], [B[i][0], h, B[i][1]], color); } k.slab(B, h, 0, top); });
}
/* Block letters, 5 cells high, centred on x and facing +z. */
const FONT = { C: '111 100 100 100 111', S: '111 100 111 001 111', D: '110 101 101 101 110', M: '10001 11011 10101 10001 10001', O: '111 101 101 101 111', U: '101 101 101 101 111', L: '100 100 100 100 111', I: '1 1 1 1 1', N: '1001 1101 1011 1001 1001', R: '110 101 110 101 101', G: '111 100 101 101 111', E: '111 100 110 100 111', T: '111 010 010 010 010', Y: '101 101 010 010 010', X: '101 101 010 101 101', ' ': '0 0 0 0 0' };
function lettering(k, text, x, y, z, cell, color) {
  const rows = [...text].map((c) => FONT[c].split(' ')), total = rows.reduce((a, r) => a + r[0].length + 1, -1); let u = x - total * cell / 2;
  for (const r of rows) { r.forEach((bits, j) => { for (let i = 0; i < bits.length;) { if (bits[i] === '0') { i++; continue; } let n = 1; while (bits[i + n] === '1') n++; k.box(u + (i + n / 2) * cell, y + (4 - j) * cell, z, n * cell, cell, cell * 0.8, color); i += n; } }); u += (r[0].length + 1) * cell; }
}
/* A four-sided pyramid with its sides square to the plot. */
function pyramid(k, x, y, z, w, h, color, o = {}) { const r = w * Math.SQRT1_2; return k.cyl(x, y, z, o.top ? o.top * Math.SQRT1_2 : 0, r, h, 4, color, { ry: Math.PI / 4 }); }

/* ---------- 1 Trevi Fountain, 16 x 13 ---------- */
function buildTrevi(k, s, out) {
  plaza(k, 'trevi', s);
  const stone = s >= 4 ? C.marble : s >= 3 ? C.travLight : C.trav, H = [0, 2, 3.4, 5, 6, 6.6][s], W = [0, 7, 9, 11.5, 13, 14][s];
  out.h = H + (s >= 4 ? 3.4 : 1.6);
  if (s === 1) {
    pool(k, 0, 0.6, 2.6, 2.6, 0, Math.PI * 2, 0.42, 12); rim(k, arcPts(0, 0.6, 2.75, 2.75, 0, Math.PI * 2, 12), 0.1, 0.5, 0.42, C.trav);
    k.ball(0, 0.5, 0.6, 0.8, C.grey, { sy: 0.8 }); k.ball(0.5, 0.4, 0.9, 0.5, C.travDark); k.ball(-0.2, 1.1, 0.5, 0.45, C.trav);
    [[-3, 1.6], [-2, 2.1], [-1, 1.2], [0, 0.7], [1, 1.5], [2, 0.5], [3, 1.1]].forEach(([x, h]) => k.box(x, 0.1, -3.8, 1.02, h, 0.9, k.rand() < 0.5 ? C.trav : C.travDark));
    k.column(-4.6, 0.1, -3.4, 0.3, 1.5, C.trav); k.rubble(3.6, -2.6, 1.8, 9, C.trav); k.bush(-5.8, -3.6, 1.2); k.bush(5.4, -4, 1.4); k.tree(6.2, -2, 1);
    out.jets.push([0, 1.3, 0.6, 0, 0, 1.1, 5]);
    return;
  }
  const rx = [0, 0, 4.4, 5.6, 6.2, 6.5][s], rz = [0, 0, 3.9, 4.5, 4.8, 5][s], cz = -2.5;
  pool(k, 0, cz, rx, rz, 0, Math.PI, 0.45, 16, 5);
  rim(k, arcPts(0, cz, rx + 0.15, rz + 0.15, 0, Math.PI, 16), 0.1, 0.55, 0.5, stone);
  if (s >= 4) rim(k, arcPts(0, cz, rx + 0.15, rz + 0.15, 0, Math.PI, 16), 0.65, 0.1, 0.7, s >= 5 ? C.gold : C.marbleShade);
  k.box(0, 0, -4.3, W + 0.3, 0.9, 2.5, C.travDark);
  /* palace front */
  const back = s >= 4 ? '#e9c79a' : C.travDark, sw = (W - 4.4) / 2, wall = s >= 4 ? '#ffe8c4' : s >= 3 ? C.cream : C.trav;
  k.arch(0, 0.9, -3.9, 4.4, H - 0.9, 1.5, 2.6, Math.min(H - 1.5, 4.4), stone, { back });
  for (const d of [-1, 1]) {
    const x = d * (2.2 + sw / 2);
    k.box(x, 0.9, -4.2, sw, H - 0.9, 1.5, wall);
    if (s === 2) { k.box(x, 1.5, -3.42, 0.8, 1.2, 0.1, C.darkWarm); k.box(x, 0.9, -3.4, sw, 0.22, 0.2, stone); }
    if (s >= 3) { windows(k, x - sw * 0.24, x + sw * 0.24, 2, 1.7, -3.43, 0.62, 1.0, { hood: stone, lit: s >= 5 }); windows(k, x - sw * 0.24, x + sw * 0.24, 2, 3.6, -3.43, 0.62, 0.8, { lit: s >= 5 }); }
  }
  const cols = s === 2 ? [2.3] : s === 3 ? [1.85, 2.9] : [1.85, 2.9, W / 2 - 0.35];
  for (const c of cols) for (const d of [-1, 1]) k.column(d * c, 0.9, -3.0, 0.25, H - 0.9, s >= 3 ? C.marble : stone, { cap: s >= 5 ? C.gold : stone });
  k.box(0, H, -3.95, W + 0.5, 0.34, 2.3, s >= 3 ? C.marble : stone); if (s >= 3) k.box(0, H + 0.34, -4, W + 0.2, 0.16, 2, s >= 5 ? C.gold : C.marbleShade);
  if (s === 2) { k.box(-2.6, H + 0.3, -4, 1.6, 0.6, 1.2, C.trav); k.rubble(4.9, -2.2, 1, 5, C.trav); k.tree(6.6, -3.6, 1); k.bush(-6.3, -4, 1.4); }
  if (s === 3) { k.gable(0, H + 0.5, -4, 5, 1.1, 1.8, C.marble); }
  if (s >= 4) {
    k.box(0, H + 0.5, -4.1, 5.2, 1.5, 1.4, stone); k.box(0, H + 0.75, -3.4, 3.6, 0.95, 0.12, s >= 5 ? C.gold : C.marbleShade); k.box(0, H + 2, -4.05, 5.6, 0.22, 1.8, C.marble);
    for (const d of [-1, 1]) { k.rail(d * 2.9, -3.1, d * (W / 2 - 0.1), -3.1, H + 0.5, 0.55, C.marble, { gap: 0.5 }); k.statue(d * 2.2, H + 2.2, -3.8, 0.8, s >= 5 ? C.gold : C.marble, { pose: 'raise' }); }
    k.hip(0, H + 0.5, -5, W, 0.9, 1.4, C.terra);
    k.lamp(-7.1, 1.2); k.lamp(7.1, 1.2);
  }
  /* rocks, cascades, statues */
  const rocks = [0, 0, 6, 13, 19, 22][s];
  for (let i = 0; i < rocks; i++) { const t = i / (rocks - 1) * 2 - 1, r = 0.45 + k.rand() * 0.45; k.ball(t * rx * 0.86, 0.45 + (1 - Math.abs(t)) * 0.45, -2.5 + k.rand() * 0.7, r, i % 3 ? C.trav : C.travDark, { detail: 0, ry: k.rand() * 6, sy: 0.85 }); }
  if (s >= 3) {
    for (const [y, r, z] of [[1.75, 1.15, -2.6], [1.15, 1.9, -2.4]]) { k.box(0, 0.3, z - 0.2, r * 2, y - 0.35, 1.2, C.travDark); pool(k, 0, z, r, r * 0.75, 0, Math.PI, y, 8, 2); rim(k, arcPts(0, z, r, r * 0.75, 0, Math.PI, 8), y - 0.28, 0.32, 0.2, stone); }
    k.lit(0.3, () => k.wave(0.012, () => { for (const [x, y, z, w, h] of [[0, 1.2, -1.72, 1.1, 0.6], [-0.9, 0.4, -1.05, 0.6, 0.75], [0.9, 0.4, -1.05, 0.6, 0.75], [0, 0.4, -0.96, 0.8, 0.75]]) k.box(x, y, z, w, h, 0.07, C.waterLight, { rx: -0.12 }); }));
    k.statue(0, 1.7, -2.75, s >= 4 ? 1.35 : 1.1, s >= 5 ? C.gold : C.marble, { base: false, staff: C.goldDark });
  }
  if (s >= 4) for (const d of [-1, 1]) k.horse(d * 2.1, 0.75, -1.5, 0.9, s >= 5 ? '#fff6de' : C.marble, { rear: 1, ry: d * 0.6, mane: s >= 5 ? C.gold : C.marbleShade });
  const J = { 2: [[0, 1.5, -2.6, 0, 1.2, 0.6, 6]], 3: [[-2.6, 1, -2, 0, 1.1, 1, 5], [2.6, 1, -2, 0, 1.1, 1, 5]] }[s] || [[-3.4, 1, -2, 0.3, 1.1, 1.2, 5], [3.4, 1, -2, -0.3, 1.1, 1.2, 5], [-1.4, 1.4, -1.9, -0.3, 1.1, 1.1, 5], [1.4, 1.4, -1.9, 0.3, 1.1, 1.1, 5]];
  out.jets.push(...J);
  if (s >= 5) {
    out.jets.push([-4.6, 0.5, -0.6, 0, 0, 2.2, 6], [4.6, 0.5, -0.6, 0, 0, 2.2, 6]);
    for (const d of [-1, 1]) { k.banner(d * 5.2, 1.4, -3.35, 0.9, 4.4, C.red); k.flag(d * (W / 2 - 0.3), H + 0.4, -4, 2.4, C.red, { stripe: C.gold }); k.pot(d * 7.2, 0.14, 4.6, 1.2, C.pink); k.pot(d * 7.2, 0.14, 3.2, 1.2, C.pink); }
    k.torus(0, H + 2.95, -4, 0.62, 0.14, 10, C.gold, { rx: Math.PI / 2 }); k.ball(0, H + 2.95, -4, 0.45, C.red, { sz: 0.4 }); k.ball(0, H + 3.75, -4, 0.2, C.gold, { detail: 0 });
    k.lit(0.6, () => { for (let i = 0; i < 26; i++) { const a = k.rand() * Math.PI, r = 0.45 + k.rand() * 0.5; k.cyl(Math.cos(a) * rx * r, 0.5, cz + Math.sin(a) * rz * r, 0.1, 0.1, 0.03, 6, C.gold); } });
  }
}

/* ---------- 2 Spanish Steps, 18 x 17 ---------- */
const STEPS_H = [0, 1.5, 2.3, 3, 3.4, 3.6], STEPS_W = [0, 3, 5, 7.4, 8.4, 9];
function stepsY(s, z) { const t = Math.min(1, Math.max(0, (3.6 - z) / 7.2)); return Math.round(t * 14) / 14 * STEPS_H[s]; }
function buildSteps(k, s, out) {
  plaza(k, 'steps', s);
  const T = STEPS_H[s], W = STEPS_W[s], n = [0, 7, 11, 14, 16, 18][s], z0 = 3.6, z1 = -3.6, dz = (z0 - z1) / n, HW = 8.4;
  const stone = s >= 4 ? C.marble : s >= 2 ? C.travLight : C.trav, wall = s >= 3 ? C.cream : C.travDark;
  out.h = T + [0, 4.4, 6, 8, 9.4, 10][s];
  /* hill behind and beside the stairs */
  k.box(0, 0.1, -5.9, HW * 2, T, 4.8, s >= 2 ? wall : C.dirt); k.box(0, T + 0.06, -5.9, HW * 2 + 0.2, 0.1, 5, s >= 3 ? C.travLight : C.grass);
  for (const d of [-1, 1]) for (let i = 0; i < 3; i++) {
    const w = HW - W / 2 - 0.1, h = T * (0.3 + i * 0.28), z = 2 - i * 2.3, x = d * (W / 2 + 0.1 + w / 2);
    k.box(x, 0.1, z, w, h, 2.4, s >= 2 ? wall : C.dirt, s >= 2 ? {} : { taper: 0.94 }); k.box(x, 0.1 + h, z, w - (s >= 3 ? 0.3 : 0), 0.1, s >= 3 ? 2.1 : 2.35, C.grass);
    if (s >= 3) k.box(x, 0.1 + h - 0.12, z + 1.2, w + 0.1, 0.22, 0.2, stone);
    if (s === 1) k.bush(x + (k.rand() - .5) * 2, z, 1, h + 0.1);
    else if (s < 4) (i % 2 ? k.tree(x, z, 0.75, h + 0.1) : k.bush(x, z, 1.1, h + 0.1));
    else { k.wave(0.02, () => { for (let q = 0; q < 9; q++) k.ball(x + (q / 8 - 0.5) * (w - 0.7), h + 0.36, z + (k.rand() - .5) * 1.1, 0.3, [C.pink, '#ffd1e0', '#ff4f88', C.white][(q + i) % 4], { detail: 0 }); }); if (i === 1) k.cypress(x + d * 0.9, z - 0.8, 0.8, h + 0.1); }
  }
  /* flights: one straight run early, then a split upper flight round a terrace wall */
  for (let i = 0; i < n; i++) {
    const h = T * (i + 1) / n, z = z0 - dz * (i + 0.5), up = i / n > 0.5, c = i % 2 ? stone : (s >= 4 ? '#f1e4cd' : C.trav);
    if (s >= 3 && up) { for (const d of [-1, 1]) k.box(d * W * 0.33, 0.1, z, W * 0.34, h, dz + 0.02, c); }
    else k.box(0, 0.1, z, W + (s >= 3 ? (1 - i / n * 2) * 1.5 : 0), h, dz + 0.02, c);
  }
  if (s >= 3) {
    const zc = z0 - (z0 - z1) * 0.52; k.box(0, 0.1, (zc + z1) / 2, W * 0.32, T, zc - z1, wall); k.rail(-W * 0.15, zc - 0.1, W * 0.15, zc - 0.1, T + 0.1, 0.45, C.marble, { gap: 0.45 });
    for (const d of [-1, 1]) { k.rail(d * (W / 2 + 0.2), -3.7, d * (HW - 0.2), -3.7, T + 0.1, 0.5, C.marble, { gap: 0.6 }); k.box(d * (W / 2 + 0.1), 0.1, 3.4, 0.7, 1.2, 0.7, stone); k.ball(d * (W / 2 + 0.1), 1.55, 3.4, 0.32, s >= 5 ? C.gold : stone); }
    obelisk(k, 0, T + 0.1, -4.6, [0, 0, 0, 2.2, 2.6, 2.8][s], s >= 5 ? '#ffd9a8' : C.salmon, s >= 5 ? C.gold : null);
  } else for (const d of [-1, 1]) k.box(d * (W / 2 + 0.05), 0.1, 3.3, 0.4, 0.7, 0.5, stone);
  /* church of Trinita dei Monti */
  const y = T + 0.12, cz = -6.7;
  if (s === 1) { k.box(0, y, cz, 2.8, 2, 2.4, C.trav); k.gable(0, y + 2, cz, 3.2, 1, 2.7, C.terraDark); k.box(0, y, cz + 1.2, 0.7, 1.2, 0.1, C.dark); cross(k, 0, y + 3, cz + 1.1, 0.7, C.woodDark); k.cypress(-5, -6, 1.1, T); k.cypress(5.6, -6.6, 0.9, T); return; }
  const cw = [0, 0, 3.8, 5.2, 5.8, 6][s], ch = [0, 0, 2.8, 3.6, 4.2, 4.4][s], face = s >= 4 ? '#fff0d4' : C.cream;
  k.box(0, y, cz, cw, ch, 3, face); k.gable(0, y + ch, cz - 0.2, cw + 0.4, 1.2, 3, C.terra); k.box(0, y + ch - 0.05, cz + 1.5, cw + 0.2, 0.28, 0.3, stone);
  k.arch(0, y, cz + 1.55, 1.7, 2.1, 0.3, 1, 1.7, stone, { back: C.woodDark });
  if (s === 2) { k.box(1.6, y, cz - 0.4, 1.2, 4.4, 1.2, face); k.cyl(1.6, y + 4.4, cz - 0.4, 0, 1, 1, 4, C.terra, { ry: Math.PI / 4 }); k.box(1.6, y + 3.2, cz + 0.2, 0.5, 0.8, 0.1, C.dark); windows(k, -1.2, -1.2, 1, y + 1.2, cz + 1.5, 0.5, 0.9); }
  else {
    for (const d of [-1, 1]) {
      const x = d * (cw / 2 - 0.1), th = ch + (s >= 4 ? 1.6 : 1.2);
      k.box(x, y, cz + 0.8, 1.5, th, 1.5, face); k.box(x, y + th, cz + 0.8, 1.8, 0.22, 1.8, stone);
      k.arch(x, y + ch + 0.05, cz + 1.56, 1.1, th - ch - 0.1, 0.12, 0.6, th - ch - 0.3, stone, { back: C.dark });
      k.cyl(x, y + th + 0.2, cz + 0.8, 0.7, 0.7, 0.45, 8, face); k.dome(x, y + th + 0.65, cz + 0.8, 0.8, 0.9, 8, s >= 5 ? C.gold : C.lead); cross(k, x, y + th + 1.5, cz + 0.8, 0.7, C.gold);
      for (const e of [-0.65, 0.65]) k.box(x + e, y, cz + 1.56, 0.2, th, 0.14, stone);
      windows(k, x, x, 1, y + 1.3, cz + 1.56, 0.5, 1, { hood: stone, lit: s >= 5 });
    }
    windows(k, 0, 0, 1, y + ch - 1.2, cz + 1.5, 0.9, 0.8, { lit: s >= 4 });
    if (s >= 4) { k.cyl(0, y + ch + 0.45, cz + 1.35, 0.42, 0.42, 0.2, 12, C.marble, { rx: Math.PI / 2 }); k.box(0, y + ch + 0.45, cz + 1.6, 0.06, 0.3, 0.04, C.dark); k.box(0.1, y + ch + 0.45, cz + 1.6, 0.2, 0.06, 0.04, C.dark); }
  }
  if (s === 3 || s === 2) { k.umbrellaPine(-6.6, -6.4, 0.95, T); k.umbrellaPine(6.6, -6.6, 1.05, T); }
  if (s >= 4) {
    k.umbrellaPine(-7, -7, 1, T); k.umbrellaPine(7.1, -7, 1.1, T);
    for (const d of [-1, 1]) for (let i = 0; i < 6; i++) { const z = 3 - i * 1.15; k.pot(d * (W / 2 - 0.15 + (s >= 3 && i < 3 ? 0.35 : 0)), stepsY(s, z) + 0.12, z, 0.85, i % 2 ? C.pink : '#ff4f88'); }
    /* Fontana della Barcaccia */
    pool(k, 0, 6, 1.9, 1.05, 0, Math.PI * 2, 0.38, 12, 3); rim(k, arcPts(0, 6, 2, 1.15, 0, Math.PI * 2, 14), 0.1, 0.42, 0.24, stone); k.cyl(0, 0.1, 6, 0.3, 0.45, 0.9, 8, stone); for (const d of [-1, 1]) k.box(d * 1.95, 0.2, 6, 0.3, 0.75, 0.5, s >= 5 ? C.gold : stone, { rz: d * -0.35 });
    out.jets.push([0, 1, 6, 0, 0, 0.9, 5]);
    k.lamp(-8.2, 5); k.lamp(8.2, 5);
  }
  if (s >= 5) {
    for (let i = 0; i < n * 0.5; i++) { const h = T * (i + 1) / n; k.box(0, h + 0.1, z0 - dz * (i + 0.5), 1.7, 0.04, dz + 0.03, C.red); }
    for (const d of [-1, 1]) { k.banner(d * 1.55, y + 0.9, cz + 1.72, 0.6, 3, C.red); k.flag(d * (HW - 0.5), T, -4, 3, C.red, { stripe: C.gold }); k.statue(d * (W / 2 + 0.9), T + 0.1, -4.4, 1, C.gold, { pose: 'raise' }); }
  }
}

/* ---------- 3 Pantheon, 15 x 18 ---------- */
function buildPantheon(k, s, out) {
  plaza(k, 'pantheon', s);
  const R = [0, 4.6, 4.9, 5.3, 5.5, 5.7][s], H = [0, 3, 3.8, 4.5, 4.9, 5.1][s], cz = -2.9, stone = s >= 4 ? C.marble : C.travLight, brick = s >= 4 ? '#f4cfa0' : s >= 3 ? '#e8b98a' : C.trav;
  out.h = [0, 4, 6, 9.4, 10.4, 11.4][s];
  if (s === 1) {
    k.cyl(0, 0.05, cz, R - 0.3, R - 0.3, 0.14, 16, C.grass); k.box(0, 0.1, 3.4, 9, 0.35, 4, C.travDark);
    ringDo(16, R, R, (x, z, ry, i) => { const front = Math.sin(i / 16 * Math.PI * 2) > 0.5; if (front || i === 14) return; k.box(x, 0.1, z, 1.9, [2.4, 1, 3, 1.6, 2, .7, 2.6, 3, 3.1, 2.8, 2.2, 1.2, 2.7, 3, 2, 1.4][i], 0.8, i % 2 ? C.trav : C.travDark, { ry }); }, 0, cz);
    [[-3.6, 3.4], [-1.2, 1.5], [1.2, 2.7], [3.6, 0.9]].forEach(([x, h]) => k.column(x, 0.45, 4.6, 0.36, h, C.trav));
    k.cyl(1.9, 0.5, 6.6, 0.34, 0.34, 1.8, 8, C.travDark, { rz: Math.PI / 2, ry: 0.4 }); k.rubble(-2, 6, 2, 8, C.trav); k.bush(-6, -2, 1.5); k.bush(0.5, cz, 1.6); k.tree(5.8, 2, 1.1); k.tree(-6.4, 5, 0.9);
    return;
  }
  /* rotunda */
  k.cyl(0, 0.1, cz, R + 0.25, R + 0.35, 0.5, 20, stone); k.cyl(0, 0.1, cz, R, R, H, 20, brick);
  for (const y of s >= 3 ? [0.36, 0.68, 1] : [0.5, 1]) k.cyl(0, H * y - 0.15, cz, R + 0.22, R + 0.12, 0.28, 20, stone);
  if (s >= 3) ringDo(18, R + 0.02, R + 0.02, (x, z, ry, i, a) => { if (Math.sin(a) > 0.75) return; k.box(x, H * 0.4 + 0.1, z, 0.75, 0.95, 0.16, stone, { ry }); s >= 5 ? k.lit(0.5, () => k.box(x, H * 0.4 + 0.2, z, 0.48, 0.72, 0.24, '#ffd87a', { ry })) : k.lit(k.inner, () => k.box(x, H * 0.4 + 0.2, z, 0.48, 0.72, 0.24, C.dark, { ry })); }, 0, cz);
  if (s === 2) { k.cyl(0, H + 0.1, cz, 1.2, R + 0.3, 1.3, 16, C.terraDark); k.cyl(0, H + 1.4, cz, 1.2, 1.2, 0.1, 16, C.dark); }
  else {
    const dc = s >= 5 ? C.gold : s >= 4 ? C.bronze : C.grey, rc = s >= 5 ? '#ffe08a' : s >= 4 ? '#8cc4b0' : C.travDark;
    for (let i = 0; i < 4; i++) k.cyl(0, H + i * 0.32, cz, R * (0.97 - i * 0.075), R * (1 - i * 0.07), 0.34, 20, i % 2 ? rc : dc);
    k.dome(0, H + 1.1, cz, R * 0.76, R * 0.46, 20, dc, { cut: 0.3, rings: 5 }); k.torus(0, H + 1.1 + R * 0.44, cz, R * 0.235, 0.16, 16, s >= 4 ? C.gold : C.travLight);
    if (s >= 4) domeRibs(k, 0, H + 1.1, cz, R * 0.765, R * 0.46, 10, rc, 0.18, 4);
  }
  /* portico */
  const pw = s >= 3 ? 10.6 : 9, n = s >= 3 ? 8 : 6, ph = [0, 0, 3.4, 4, 4.3, 4.5][s], zf = 5;
  for (let i = 0; i < 3; i++) k.box(0, 0.1, 3.8 + i * 0.15, pw + 0.6 - i * 0.2, 0.15 * (3 - i), 3.6 + i * 0.35, i % 2 ? C.trav : stone);
  k.box(0, 0.1, 2, pw - 0.4, ph + 0.7, 1.6, brick); k.arch(0, 0.5, 2.85, 2.6, ph - 0.2, 0.2, 1.7, ph - 1, stone, { back: s >= 5 ? C.goldDark : C.woodDark });
  for (let i = 0; i < n; i++) { const x = -pw / 2 + 0.6 + (pw - 1.2) * i / (n - 1); k.column(x, 0.5, zf, 0.3, ph, s >= 3 ? C.marble : C.trav, { cap: s >= 5 ? C.gold : stone }); if (s >= 4 && (i % 2 === 0 || i === n - 1)) k.column(x, 0.5, zf - 1.3, 0.28, ph, C.marble); }
  k.box(0, 0.5 + ph, 3.6, pw + 0.3, 0.6, 3.6, stone); if (s >= 4) k.box(0, 0.72 + ph, zf + 0.42, pw - 0.6, 0.2, 0.06, s >= 5 ? C.gold : C.goldDark);
  if (s === 2) { k.box(-3, 1.1 + ph, zf, 2.4, 0.5, 0.8, C.trav); k.tree(-6.4, 6.6, 0.9); k.tree(6.5, 6, 1.1); k.rubble(6, 3, 0.9, 4, C.trav); }
  else {
    k.gable(0, 1.1 + ph, 3.5, pw + 0.8, 1.9, 4, s >= 4 ? C.terra : C.terraDark); k.gable(0, 1.1 + ph, zf + 0.5, pw + 0.9, 1.95, 0.35, stone); k.gable(0, 1.28 + ph, zf + 0.6, pw - 1, 1.45, 0.25, s >= 5 ? C.gold : C.marbleShade);
    if (s >= 4) { k.cyl(0, 1.75 + ph, zf + 0.7, 0.42, 0.42, 0.1, 10, s >= 5 ? C.red : C.travDark, { rx: Math.PI / 2 }); for (const d of [-1, 1]) { k.statue(d * 6.5, 0.1, 6.2, 1.1, s >= 5 ? C.gold : C.marble, { staff: s >= 5 ? C.goldDark : null }); k.lamp(d * 6.4, 7.8); k.cypress(d * 6.6, 3.2, 0.95); } }
    else { k.cypress(-6.6, 4, 1); k.cypress(6.6, 4, 1); k.bench(-5.6, 7.6); k.bench(5.6, 7.6); }
  }
  if (s >= 5) {
    for (const x of [-pw / 2, 0, pw / 2]) k.statue(x, (x ? 1.2 : 3) + ph, zf + 0.2, 0.85, C.gold, { base: false, pose: 'raise', wings: x ? null : C.gold });
    for (const i of [0, 2, 4, 6]) k.banner(-pw / 2 + 0.6 + (pw - 1.2) * (i + 0.5) / (n - 1), 1.5, zf + 0.1, 0.75, ph - 1, i % 4 ? C.purple : C.red);
    brazier(k, -3.6, 7.6, out); brazier(k, 3.6, 7.6, out);
    k.lit(0.9, () => k.cyl(0, H + 1.5, cz, 1, 1, 0.05, 12, '#fff3bd'));
  }
}

/* ---------- 4 Roman Forum, 21 x 15 ---------- */
function buildForum(k, s, out) {
  plaza(k, 'forum', s);
  const stone = s >= 4 ? C.marble : s >= 2 ? C.travLight : C.trav; out.h = [0, 4.6, 6, 7.6, 8.4, 10.6][s];
  /* Temple of Saturn */
  k.at(-5, 0, -2, 0, () => {
    const bh = [0, 0.5, 1, 1.3, 1.5, 1.6][s], w = 8, d = 8.4, ch = [0, 3, 3.4, 3.6, 3.9, 4][s];
    k.box(0, 0.1, 0, w, bh, d, s >= 3 ? stone : C.travDark); k.box(0, 0.1 + bh, 0, w + 0.2, 0.14, d + 0.2, stone);
    const ns = Math.round(bh / 0.25); for (let i = 0; i < ns; i++) k.box(0, 0.1, d / 2 + 0.2 + i * 0.35, w * 0.7, bh * (ns - i) / (ns + 1), 0.36, i % 2 ? stone : C.trav);
    const y = bh + 0.24, X = [-3.2, -1.07, 1.07, 3.2], Z = [3.6, 1.4, -0.8, -3];
    if (s === 1) {
      k.column(-3.2, y, 3.6, 0.36, 3, C.trav); k.column(-1.07, y, 3.6, 0.36, 3, C.trav); k.box(-2.1, y + 3, 3.6, 3.2, 0.5, 0.8, C.trav); k.column(1.07, y, 3.6, 0.36, 1.3, C.trav); k.column(3.2, y, 3.6, 0.36, 0.7, C.trav); k.column(-3.2, y, 1.4, 0.36, 1.8, C.trav); k.column(3.2, y, -3, 0.36, 2.2, C.trav);
      k.rubble(0, -0.5, 2.6, 9, C.trav); k.bush(1.4, -2.2, 1.2, y); return;
    }
    if (s === 2) {
      X.forEach((x) => k.column(x, y, 3.6, 0.36, ch, stone)); k.column(-3.2, y, 1.4, 0.36, ch, stone); k.column(3.2, y, 1.4, 0.36, ch, stone); k.column(-3.2, y, -0.8, 0.36, 1.6, C.trav); k.column(3.2, y, -3, 0.36, 0.9, C.trav);
      k.box(0, y + ch, 3.6, 7.4, 0.55, 0.9, stone); k.box(-3.2, y + ch, 2.4, 0.9, 0.55, 2.6, stone); k.box(3.2, y + ch, 2.4, 0.9, 0.55, 2.6, stone); k.box(-1.6, y + ch + 0.55, 3.6, 3, 0.5, 0.7, C.trav); k.rubble(0, -1.6, 2.2, 7, C.trav); return;
    }
    for (const x of X) k.column(x, y, 3.6, 0.36, ch, C.marble, { cap: s >= 5 ? C.gold : stone });
    for (const z of Z.slice(1)) for (const x of [-3.2, 3.2]) k.column(x, y, z, 0.36, ch, C.marble, { cap: s >= 5 ? C.gold : stone });
    k.box(0, y, -0.9, 4.6, ch, 5, s >= 4 ? '#f6c9a2' : C.salmon); k.box(0, y, 1.64, 1.5, ch * 0.72, 0.12, s >= 5 ? C.gold : C.woodDark);
    k.box(0, y + ch, 0.2, 7.8, 0.6, 8, stone); if (s >= 4) k.box(0, y + ch + 0.2, 4.24, 7, 0.22, 0.08, C.gold);
    k.gable(0, y + ch + 0.6, 0.1, 8.5, 1.9, 8.2, C.terra); k.gable(0, y + ch + 0.6, 4.1, 8.6, 1.95, 0.35, stone); k.gable(0, y + ch + 0.78, 4.2, 6.8, 1.4, 0.28, s >= 5 ? C.gold : '#b9d6dc');
    if (s >= 4) for (const x of [-4, 0, 4]) k.statue(x, y + ch + (x ? 0.7 : 2.5), 4, s >= 5 ? 0.85 : 0.65, s >= 5 ? C.gold : C.marble, { base: false, pose: 'raise' });
    if (s >= 5) for (const x of [-2.13, 0, 2.13]) k.banner(x, y + 0.9, 3.7, 0.9, ch - 1.1, x ? C.red : C.purple);
  });
  /* Triumphal arch */
  k.at(5.6, 0, -4.4, 0, () => {
    if (s === 1) { k.box(-2, 0.1, 0, 1.3, 2.4, 1.6, C.trav); k.box(2, 0.1, 0, 1.3, 1.1, 1.6, C.travDark); k.rubble(0.5, 1.4, 1.8, 8, C.trav); k.bush(3.4, 0.4, 1.1); return; }
    const w = s >= 4 ? 6.6 : 4.6, h = [0, 0, 3.6, 4.4, 4.8, 5][s];
    if (s === 2) { k.arch(0, 0.1, 0, w, h, 1.7, 2, 2.8, C.travLight); k.box(-1.4, h + 0.1, 0, 1.6, 0.6, 1.4, C.trav); k.rubble(2.8, 1.5, 1, 5, C.trav); return; }
    if (s === 3) k.arch(0, 0.1, 0, w, h, 1.9, 2.2, 3.3, C.travLight);
    else { k.arch(0, 0.1, 0, 2.9, h, 1.9, 2, 3.5, stone); for (const d of [-1, 1]) { k.arch(d * 2.37, 0.1, 0, 1.86, h, 1.9, 1, 2.2, stone); k.box(d * 2.37, 3, 0.97, 1.1, 0.9, 0.08, C.marbleShade); } }
    for (const x of s >= 4 ? [-3.2, -1.4, 1.4, 3.2] : [-2, 2]) k.column(x, 0.1, 1.15, 0.2, h - 0.1, s >= 5 ? '#f7d9b0' : C.marble, { cap: s >= 5 ? C.gold : stone });
    k.box(0, h + 0.1, 0, w + 0.5, 0.35, 2.7, stone); k.box(0, h + 0.45, 0, w - 0.1, 1.2, 1.8, stone); k.box(0, h + 0.65, 0.92, w - 1.2, 0.75, 0.08, s >= 5 ? C.gold : C.marbleShade); k.box(0, h + 1.65, 0, w + 0.2, 0.2, 2.1, stone);
    if (s >= 5) { for (const x of [-0.95, -0.32, 0.32, 0.95]) k.horse(x, h + 1.85, 0.5, 0.75, C.gold, { mane: C.goldDark }); k.box(0, h + 2.1, -0.75, 1, 0.8, 0.8, C.gold); k.statue(0, h + 2.4, -0.75, 0.8, C.gold, { base: false, pose: 'raise' }); k.banner(-2.37, 0.3, 1.1, 0.7, 2.2, C.red); k.banner(2.37, 0.3, 1.1, 0.7, 2.2, C.red); }
  });
  /* Temple of Vesta */
  if (s <= 2) { [[3.4, 1.6, 0.8], [5, 2.6, 1.4], [6.6, 1.4, 0.6]].forEach(([x, z, h]) => k.column(x, 0.1, z, 0.28, h * (s === 2 ? 1.8 : 1), C.trav)); k.cyl(8, 0.4, 1.6, 0.32, 0.32, 1.9, 8, C.travDark, { rz: Math.PI / 2, ry: 0.6 }); k.tree(9.2, -3, 1); k.bush(8.6, 4, 1.1); k.umbrellaPine(0.6, -5.6, 0.95); }
  else k.at(4.4, 0, 2, 0, () => {
    const r = 2.1, h = s >= 4 ? 3 : 2.6; k.cyl(0, 0.1, 0, r + 0.3, r + 0.5, 0.35, 14, stone); k.cyl(0, 0.45, 0, r, r + 0.15, 0.25, 14, C.trav);
    if (s >= 4) k.cyl(0, 0.7, 0, 1.2, 1.2, h, 12, '#f6c9a2');
    ringDo(s >= 4 ? 10 : 8, r - 0.25, r - 0.25, (x, z) => k.column(x, 0.7, z, 0.2, h, C.marble, { cap: s >= 5 ? C.gold : stone }));
    k.cyl(0, 0.7 + h, 0, r + 0.15, r + 0.1, 0.35, 14, stone);
    if (s >= 4) { k.cyl(0, 1.05 + h, 0, 0.35, r + 0.2, 1.1, 14, s >= 5 ? C.gold : C.terra); k.ball(0, 2.3 + h, 0, 0.26, C.gold); } else { k.box(0, 0.7, 0, 0.8, 0.8, 0.8, C.trav); }
  });
  if (s >= 3) { k.umbrellaPine(0.4, -6, 1); k.bench(1, 6.2); k.bench(-5, 6.6); if (s === 3) { k.tree(9.2, 1, 1); k.cypress(9.4, -5, 1); } }
  if (s >= 4) {
    k.cypress(9.7, -6, 1.1); brazier(k, 1.1, 1.6, out); brazier(k, 1.1, 4.6, out); gardenBed(k, 5, 5.9, 4.4, 1, 12, [C.pink, C.white, C.gold]); k.lamp(-9.9, 6.6); k.lamp(9.9, 6.6);
    const g = s >= 5, hh = g ? 6.4 : 3.2; k.box(8.8, 0.1, 1.4, 1.7, 1, 1.7, stone); k.cyl(8.8, 1.1, 1.4, 0.5, 0.58, hh, 10, g ? '#fff0cf' : C.marble); if (g) for (let i = 0; i < 9; i++) k.torus(8.8, 1.5 + i * 0.66, 1.4, 0.56, 0.06, 10, C.goldDark, { rx: 0.22 }); k.box(8.8, 1.1 + hh, 1.4, 1.3, 0.25, 1.3, stone); k.statue(8.8, 1.35 + hh, 1.4, 0.95, g ? C.gold : C.marble, { base: false, staff: g ? C.goldDark : null });
  }
  if (s >= 5) { for (const x of [-9.9, 1.2, 10]) k.flag(x, 0.1, 3.6, 4, x === 1.2 ? C.purple : C.red, { stripe: C.gold }); k.statue(-9.6, 0.1, 0, 1.1, C.gold); k.statue(-9.6, 0.1, -4, 1.1, C.gold); }
}

/* ---------- 5 Colosseum, 27 x 23 ---------- */
const COL = { a: 12, b: 9.8, n: 30, st: 2.05 };
function buildColosseum(k, s, out) {
  plaza(k, 'colosseum', s);
  const { a, b, n, st } = COL, main = s >= 4 ? '#ffe7bf' : s >= 2 ? '#f3d7a6' : C.trav, trim = s >= 5 ? C.marble : s >= 3 ? C.travLight : C.travDark;
  out.h = [0, 4.2, 6.2, 9, 10.2, 12.4][s];
  const ruin = [1, 0.5, 1, 1, 0.35, 0, 0.4, 1, 1, 0.7, 1, 1, 0.5, 0, 0.3, 1, 1, 1, 1, 1, 0.6, 1, 1, 1, 1, 1, 0.5, 1, 0.4, 0.8];
  for (let i = 0; i < n; i++) {
    const t0 = i / n * Math.PI * 2, t1 = (i + 1) / n * Math.PI * 2, tm = (t0 + t1) / 2, x0 = Math.cos(t0) * a, z0 = Math.sin(t0) * b, x1 = Math.cos(t1) * a, z1 = Math.sin(t1) * b;
    const w = Math.hypot(x1 - x0, z1 - z0) * 1.03, ry = Math.atan2(Math.cos(tm) / a, Math.sin(tm) / b), cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, back = Math.sin(tm) < 0.25;
    const lv = s === 1 ? ruin[i] : s === 2 ? (Math.sin(tm) < -0.2 ? 2 : i % 7 === 3 ? 1.4 : 1) : s === 3 ? (i >= 14 && i <= 28 ? (i >= 16 && i <= 26 ? 4 : 3) : 2) : 4;
    k.at(cx, 0.1, cz, ry, () => {
      k.box(0, 0, 0.1, w + 0.1, 0.25, 1.5, C.travDark);
      for (let l = 0; l < Math.ceil(lv); l++) {
        const y = 0.2 + l * st, part = Math.min(1, lv - l);
        if (part < 1) { k.box(-w * 0.2, y, 0, w * 0.55, st * part, 0.9, main); k.box(w * 0.25, y, 0, w * 0.5, st * part * 0.6, 0.9, C.travDark); continue; }
        if (l === 3) { k.box(0, y, 0, w, st * 0.9, 0.9, main); k.box(0, y + 0.6, 0.44, 0.6, 0.6, 0.1, s >= 5 ? C.gold : C.dark); }
        else {
          k.arch(0, y, 0, w, st, 0.9, w * 0.56, st * 0.78, main, { back: s >= 3 ? C.darkWarm : C.dark, seg: 5 });
          if (s >= 5 && l > 0 && i % 2) k.statue(0, y, 0.42, 0.62, l === 1 ? C.gold : C.marble, { base: false });
          if (s >= 5 && l === 0 && i % 5 === 2 && i !== 7 /* the door */) k.banner(0, y + 0.1, 0.5, 0.7, 1.7, C.red);
        }
        if (s >= 2) k.box(0, y + st * 0.93, 0.1, w + 0.1, 0.17, 1.12, s >= 5 && l % 2 ? C.gold : trim);
        if (s >= 3) k.box(-w / 2, y, 0.48, 0.24, st * 0.95, 0.2, trim);
      }
      if (s >= 4) { k.box(0, 0.2 + st * 3.9, 0.08, w + 0.15, 0.24, 1.25, trim); }
      if (s >= 5) { k.cyl(0, 0.2 + st * 3.7, 0.62, 0.05, 0.07, 1.9, 5, C.woodDark); if (i % 5 === 0) k.flag(w / 2, 0.2 + st * 4, 0.2, 2.5, i % 2 ? C.purple : C.red, { stripe: C.gold }); }
    });
    /* velarium: striped sails around the rim */
    if (s >= 5) { const y = 8.75, f = 0.66, g = 0.02; k.quad([x0, y, z0], [x1, y, z1], [x1 * f, y - 1.1, z1 * f], [x0 * f, y - 1.1, z0 * f], i % 2 ? C.red : '#fff3dc', (px) => Math.hypot(px) * 0.006 + g); }
    if (s >= 4 && back && i % 3 === 0) k.box(cx * 0.9, 0.1, cz * 0.9, 0.5, 5.4, 0.5, main, { ry });
  }
  /* seating bowl and arena */
  const rows = [0, 1, 2, 4, 6, 7][s], seat = s >= 5 ? [C.marble, '#f7d2c4'] : s >= 3 ? [C.travLight, C.trav] : [C.trav, C.travDark];
  const ia = 5.6, ib = 3.9;
  for (let r = 0; r < rows; r++) {
    const f = (q) => [ia + (a - 0.5 - ia) * q, ib + (b - 0.5 - ib) * q], [a1, b1] = f(r / rows), [a0, b0] = f((r + 1) / rows), y = 0.5 + (r + 1) / rows * [0, 0.6, 1.5, 3.4, 5.6, 6][s];
    s === 1 ? ellRing(k, a0, b0, a1, b1, 0.5, 0.4, C.grass, n, 0, 1, C.dirt) : ellRing(k, a0, b0, a1, b1, y, 1.2, seat[r % 2], n, 0, 1, C.travDark);
  }
  if (s >= 4) ellRing(k, ia + 0.35, ib + 0.35, ia, ib, 1.5, 1.4, s >= 5 ? C.red : C.travLight, n, 0, 1, s >= 5 ? C.redDark : C.trav);
  const sand = arcPts(0, 0, ia, ib, 0, Math.PI * 2, 24).slice(0, -1); k.ao = false; k.slab(sand, s >= 3 ? 0.3 : 0.2, 0, s === 1 ? C.grass : C.sand); k.ao = true;
  if (s === 1) { k.bush(-2, 1, 1.4); k.bush(3, -1.4, 1.2); k.tree(0.4, -1, 1); k.rubble(0, 0, 5, 14, C.trav); k.rubble(6, 10, 2, 6, C.trav); k.tree(-10, 8, 1); k.tree(9.5, -7.5, 1.1); }
  if (s === 2) { k.rubble(1, 1, 3, 7, C.trav); k.tree(-10, 8, 1); k.cypress(10.2, 8.2, 1); k.cypress(9.5, -7.5, 1.1); }
  if (s === 3 || s === 4) for (let i = 0; i < 7; i++) { const x = -3.3 + i * 1.1, L = Math.sqrt(1 - (x * x) / 22) * 4.2; k.box(x, 0.28, 0, 0.6, 0.06, L, C.darkWarm); k.box(x + 0.42, 0.28, 0, 0.16, 0.35, L, C.trav); }
  if (s >= 5) { k.lit(0.1, () => { k.cyl(0, 0.3, 0, 1.9, 1.9, 0.03, 20, C.red); k.cyl(0, 0.33, 0, 1.6, 1.6, 0.03, 20, C.sand); k.cyl(0, 0.36, 0, 0.8, 0.8, 0.03, 6, C.gold); }); for (const d of [-1, 1]) brazier(k, d * 4.6, 0, out, 0.3); out.fighters = true; }
  if (s >= 3) for (const [x, z] of [[-10.2, 8.2], [10.2, 8.2], [9.5, -7.5], [-9.5, -7.5]]) k.cypress(x, z, s >= 4 ? 1.25 : 1);
  if (s >= 4) { k.lamp(-7, 11); k.lamp(7, 11); k.lamp(13, 4); k.lamp(13, -4); }
  if (s >= 5) { k.statue(-5.6, 0.1, 9.9, 1.3, C.gold, { staff: C.goldDark }); k.statue(5.6, 0.1, 9.9, 1.3, C.gold, { staff: C.goldDark }); for (const d of [-1, 1]) gardenBed(k, d * 7.9, 9.9, 2.2, 0.9, 8, [C.pink, C.white, C.red]); }
}

/* ---------- 6 Castel Sant'Angelo, 17 x 17 ---------- */
function merlons(k, n, r, y, color, cx = 0, cz = 0, w = 0.5, h = 0.5) { ringDo(n, r, r, (x, z, ry) => k.box(x, y, z, w, h, 0.35, color, { ry }), cx, cz); }
function merlonRow(k, x0, z0, x1, z1, y, n, color) { for (let i = 0; i < n; i++) { const t = (i + 0.5) / n; k.box(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t, 0.5, 0.45, 0.5, color); } }
function buildCastel(k, s, out) {
  plaza(k, 'castel', s);
  const R = [0, 5.4, 5, 4.9, 5, 5.1][s], H = [0, 1.5, 3.8, 4.6, 5, 5.2][s], brick = s >= 4 ? '#eeb27c' : s >= 2 ? '#d99a68' : C.trav, stone = s >= 4 ? C.marble : C.travLight, cz = -0.8;
  out.h = [0, 4.4, 6.4, 9, 13, 14.6][s];
  if (s === 1) {
    k.cyl(0, 0.1, cz, R - 0.5, R, H, 12, C.travDark); k.dome(0, H, cz, R - 0.6, 0.8, 12, C.grass, { rings: 3 });
    ringDo(12, R - 0.3, R - 0.3, (x, z, ry, i) => { if (i % 3) k.box(x, 0.1, z, 1.6, 1.2 + (i % 4) * 0.5, 0.7, C.trav, { ry }); }, 0, cz);
    k.umbrellaPine(-1.4, cz - 1, 0.9, H + 0.5); k.tree(1.8, cz + 0.6, 0.9, H + 0.4); k.bush(0, cz + 2, 1.2, H + 0.3); k.rubble(2, 6, 2.4, 10, C.trav); k.tree(-6.8, 6, 1); k.bush(6.8, -6, 1.5);
    return;
  }
  const bw = 13.4, bh = [0, 0, 1.2, 2.1, 2.4, 2.5][s], hb = bw / 2;
  for (const [x, z, w, d] of [[0, cz - hb, bw, 0.8], [-hb, cz, 0.8, bw], [hb, cz, 0.8, bw], [-hb / 2 - 0.7, cz + hb, hb - 1.4, 0.8], [hb / 2 + 0.7, cz + hb, hb - 1.4, 0.8]]) { k.box(x, 0.1, z, w, bh, d, s >= 4 ? '#f6dcae' : C.trav); k.box(x, bh, z, w + 0.2, 0.2, d + 0.2, stone); }
  if (s >= 3) {
    k.arch(0, 0.1, cz + hb, 3, bh + 0.9, 1.1, 1.6, bh - 0.1, stone, { back: s >= 5 ? C.goldDark : C.woodDark }); merlonRow(k, -1.5, cz + hb, 1.5, cz + hb, bh + 1, 4, stone);
    for (const [x, z] of [[-hb, -hb], [hb, -hb], [-hb, hb], [hb, hb]]) {
      const th = bh + (s >= 4 ? 1.1 : 0.7); k.cyl(x, 0.1, z + cz, 1.45, 1.7, th, 10, brick); k.cyl(x, th, z + cz, 1.7, 1.5, 0.3, 10, stone); merlons(k, 8, 1.5, th + 0.3, stone, x, z + cz, 0.5, 0.42);
      if (s >= 4) { k.cyl(x, th + 0.2, z + cz, 0.95, 0.95, 1, 8, brick); k.cyl(x, th + 1.2, z + cz, 0, 1.3, 1.2, 8, s >= 5 ? C.gold : C.terra); if (s >= 5) k.flag(x, th + 2.3, z + cz, 1.5, C.red, { w: 0.9, fh: 0.5, stripe: C.gold }); }
    }
    merlonRow(k, hb, cz - hb + 1.8, hb, cz + hb - 1.8, bh + 0.2, 9, stone); merlonRow(k, -hb + 1.8, cz - hb, hb - 1.8, cz - hb, bh + 0.2, 9, stone); merlonRow(k, -hb, cz - hb + 1.8, -hb, cz + hb - 1.8, bh + 0.2, 9, stone);
  } else { k.rubble(-5, 7, 1, 5, C.trav); k.tree(6.4, 7.2, 0.9); }
  /* drum */
  k.cyl(0, 0.1, cz, R + 0.15, R + 0.45, 1.1, 18, stone); k.cyl(0, 0.1, cz, R, R, H, 18, brick); if (s >= 3) k.cyl(0, H * 0.55, cz, R + 0.12, R + 0.12, 0.3, 18, stone);
  ringDo(18, R + 0.02, R + 0.02, (x, z, ry, i) => { if (i % 2) return; const y = H * 0.66; s >= 5 ? k.lit(0.55, () => k.box(x, y, z, 0.4, 0.75, 0.16, '#ffd87a', { ry })) : k.lit(k.inner, () => k.box(x, y, z, 0.35, 0.7, 0.16, C.dark, { ry })); }, 0, cz, Math.PI / 18, Math.PI * 2 + Math.PI / 18);
  if (s === 2) { k.cyl(0, H + 0.1, cz, R, R, 0.1, 18, C.grass); k.umbrellaPine(-1.6, cz - 1.4, 0.8, H); k.box(1.2, H, cz, 2.2, 1.5, 2.2, C.trav); k.rubble(-1.6, cz + 2, 0.1, 0, C.trav); merlons(k, 9, R - 0.2, H + 0.1, C.trav, 0, cz, 0.7, 0.45); return; }
  k.cyl(0, H, cz, R + 0.45, R + 0.1, 0.45, 18, stone); merlons(k, 20, R + 0.2, H + 0.45, stone, 0, cz, 0.62, 0.55);
  if (s >= 5) ringDo(14, R - 0.75, R - 0.75, (x, z) => k.cypress(x, z, 0.5, H + 0.4), 0, cz);
  /* papal apartments and angel */
  k.box(0, H + 0.4, cz, 5, s >= 4 ? 2 : 1.7, 4.4, s >= 4 ? C.cream : '#eec48f'); const y1 = H + 0.4 + (s >= 4 ? 2 : 1.7); k.box(0, y1, cz, 5.4, 0.25, 4.8, stone);
  windows(k, -1.6, 1.6, 4, H + 1, cz + 2.2, 0.45, 0.75, { lit: s >= 4 }); k.at(0, 0, cz, Math.PI / 2, () => windows(k, -1.2, 1.2, 3, H + 1, 2.5, 0.45, 0.75, { lit: s >= 4 }));
  if (s === 3) { merlonRow(k, -2.5, cz + 2.2, 2.5, cz + 2.2, y1 + 0.25, 6, stone); merlonRow(k, 2.5, cz - 2.2, 2.5, cz + 2.2, y1 + 0.25, 5, stone); k.flag(0, y1 + 0.2, cz, 2.4, C.red); k.lamp(-3.4, 7.8); k.lamp(3.4, 7.8); k.cypress(7.8, 7.8, 0.9); return; }
  k.box(0, y1 + 0.25, cz, 3.2, 1.6, 2.8, '#f3bd88'); k.box(0, y1 + 1.85, cz, 3.6, 0.25, 3.2, stone); windows(k, -0.8, 0.8, 2, y1 + 0.7, cz + 1.4, 0.45, 0.75, { lit: true });
  k.box(0, y1 + 2.1, cz, 1.3, 0.8, 1.3, C.marble); const g = s >= 5; k.statue(0, y1 + 2.9, cz, g ? 1.5 : 1.15, g ? C.gold : C.bronze, { base: false, pose: 'raise', wings: g ? '#ffe08a' : '#8cc4b0' });
  for (const d of [-1, 1]) { k.statue(d * 2.6, 0.1, 7.7, 0.95, g ? C.gold : C.marble, { wings: g ? '#ffe08a' : C.marbleShade }); k.lamp(d * 4.6, 7.9); k.pot(d * 6.4, 0.14, 7.8, 1.2, C.pink); }
  if (g) {
    for (const x of [-4.6, 4.6]) k.banner(x, 0.4, cz + hb + 0.5, 1, 2, C.red); for (const a of [-0.5, 0, 0.5]) k.at(0, 0, cz, a, () => k.banner(0, 0.9 + H * 0.1, R + 0.3, 1.05, 2.6, a ? C.red : C.purple)); brazier(k, -1.6, 7.9, out); brazier(k, 1.6, 7.9, out);
    k.at(0, 0, cz, Math.PI / 2 - 0.1, () => k.banner(0, 1.3, R + 0.3, 1.05, 2.6, C.red)); k.at(0, 0, cz, Math.PI / 2 + 0.5, () => k.banner(0, 1.3, R + 0.3, 1.05, 2.6, C.purple));
  }
}

/* ---------- 7 Circus Maximus, 33 x 17 ---------- */
const CIR = { half: 8.6, r: 5.6, inner: 1.5 };
function stadium(half, r, n = 10) {
  const p = []; for (let i = 0; i <= n; i++) { const a = Math.PI / 2 - Math.PI * i / n; p.push([half + Math.cos(a) * r, Math.sin(a) * r]); } for (let i = 0; i <= n; i++) { const a = -Math.PI / 2 - Math.PI * i / n; p.push([-half + Math.cos(a) * r, Math.sin(a) * r]); } return p;
}
function buildCircus(k, s, out) {
  const { half, r, inner } = CIR, stone = s >= 5 ? C.marble : s >= 4 ? C.travLight : C.trav;
  plaza(k, 'circus', Math.max(2, s)); out.h = [0, 2.6, 4, 5.4, 7, 8.4][s];
  k.ao = false;
  k.slab(stadium(half, r + 0.35), 0.17, 0.1, s >= 3 ? stone : C.grassDark); k.slab(stadium(half, r), 0.2, 0, s === 1 ? C.dirt : s >= 4 ? '#f8d99b' : C.sand);
  if (s >= 3) for (const q of [2.9, 4.3]) rim(k, stadium(half, q).concat([stadium(half, q)[0]]), 0.2, 0.015, 0.07, s >= 5 ? C.white : C.sandDark, 1);
  k.ao = true;
  /* spina */
  const sp = half - 0.4;
  if (s === 1) { k.slab(stadium(half - 0.6, inner - 0.2), 0.3, 0.1, C.grass, C.dirt); k.tree(-4, 0, 0.9, 0.3); k.bush(1, 0.2, 1.2, 0.3); k.tree(5, 0.1, 1, 0.3); k.rubble(-1, 0, 1, 4, C.trav); }
  else {
    k.slab(stadium(sp, inner - 0.35), [0, 0, 0.6, 0.8, 0.9, 1][s], 0.9, s >= 5 ? C.marble : s >= 3 ? stone : C.travDark, s >= 5 ? C.red : C.travDark);
    const y = [0, 0, 0.6, 0.8, 0.9, 1][s]; for (const d of [-1, 1]) for (const o of [-0.5, 0, 0.5]) k.cyl(d * (sp + 0.4), y, o * 1.1, 0.02, 0.2, 1, 7, s >= 4 ? C.gold : C.trav);
    if (s >= 3) obelisk(k, 0, y, 0, [0, 0, 0, 2, 2.6, 3.4][s], s >= 5 ? '#ffd9a8' : C.salmon, s >= 5 ? C.gold : null); else k.column(0, y, 0, 0.3, 2, C.trav);
    if (s >= 4) { for (const d of [-1, 1]) { k.statue(d * 2.6, y, 0, 0.9, s >= 5 ? C.gold : C.marble, { pose: 'raise' }); for (const o of [-0.35, 0.35]) k.column(d * 5 + o * 2, y, 0, 0.12, 1.3, C.marble); k.box(d * 5, y + 1.3, 0, 1.3, 0.15, 0.4, C.marble); for (let i = 0; i < 4; i++) k.ball(d * 5 - 0.5 + i * 0.33, y + 1.58, 0, 0.14, C.gold, { detail: 0, sy: 1.3 }); } }
    if (s >= 5) for (const d of [-1, 1]) { pool(k, d * 3.9, 0, 0.6, 0.6, 0, Math.PI * 2, y + 0.18, 8, 2); out.jets.push([d * 3.9, y + 0.2, 0, 0, 0, 0.9, 4]); k.horse(d * 6.7, y, 0, 0.8, C.gold, { ry: Math.PI / 2 * d, rear: 1, mane: C.goldDark }); }
  }
  /* stands: long back side, west curve, low front side */
  const bleach = (pts, rows, rise, dep, colors, start) => { for (let j = 0; j < rows; j++) for (let i = 0; i < pts.length - 1; i++) { const A = pts[i], B = pts[i + 1], nx = A[2] + B[2], nz = A[3] + B[3], l = Math.hypot(nx, nz) || 1, off = start + dep * (j + 0.5), x0 = A[0] + A[2] * off, z0 = A[1] + A[3] * off, x1 = B[0] + B[2] * off, z1 = B[1] + B[3] * off; k.box((x0 + x1) / 2, 0.1, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.04, 0.4 + rise * (j + 1), dep * 1.02, colors[(j + (s >= 5 && i % 2)) % colors.length], { ry: -Math.atan2(z1 - z0, x1 - x0) }); } };
  const backP = [], curve = [], frontP = []; for (let i = 0; i <= 7; i++) { const x = half - 2 * half * i / 7; backP.push([x, -r, 0, -1]); frontP.push([-x, r, 0, 1]); } for (let i = 0; i <= 9; i++) { const a = -Math.PI / 2 - Math.PI * i / 9; curve.push([-half + Math.cos(a) * r, Math.sin(a) * r, Math.cos(a), Math.sin(a)]); }
  if (s === 1) { for (const x of [-6, -1, 4]) k.bench(x, -6.7); for (let i = 0; i < 14; i++) k.box(-9 + i * 1.4, 0.1, -6.1, 0.14, 0.6, 0.14, C.wood); k.box(0, 0.6, -6.1, 18.4, 0.12, 0.1, C.wood); k.tree(-14, -6, 1.1); k.umbrellaPine(13.6, -6.4, 1); k.bush(-15, 5, 1.4); k.bush(12, 6.8, 1.2); return; }
  if (s === 2) { for (const g of [-6, 0, 6]) for (let j = 0; j < 3; j++) { k.box(g, 0.1, -6.3 - j * 0.6, 5, 0.35 + j * 0.4, 0.6, j % 2 ? C.wood : C.ochre); } for (const x of [-8.8, -3, 3, 8.8]) k.flag(x, 0.1, -8, 2.6, x % 2 ? C.red : C.gold); k.rail(-9, 6.2, 9, 6.2, 0.1, 0.5, C.wood, { gap: 1.2 }); k.tree(-14.8, -6, 1); k.umbrellaPine(13.6, -6.6, 1); k.bush(-14.8, 6, 1.4); }
  if (s >= 3) {
    const cols = s >= 5 ? [C.marble, '#f7d2c4'] : [stone, C.travDark], rows = s === 3 ? 3 : 4;
    bleach(backP, rows, s >= 4 ? 0.62 : 0.5, 0.56, cols, 0.4); bleach(curve, rows, s >= 4 ? 0.62 : 0.5, 0.56, cols, 0.4); bleach(frontP, 2, 0.3, 0.5, cols, 0.4);
    /* steps up to the stands */
    { const h = 0.4 + (s >= 4 ? 0.62 : 0.5) * rows, n = Math.round(h / 0.26); for (let i = 1; i < n; i++) k.box(half + i * 0.3, 0.1, -r - 0.4 - 0.28 * rows, 0.32, h * (n - i) / n, 0.56 * rows, i % 2 ? stone : cols[1]); k.box(half + 0.35, 0.1, r + 0.9, 0.5, 0.32, 1, stone); }
    if (s >= 4) {
      const o = 0.4 + 0.56 * rows, wallP = (P) => { for (let i = 0; i < P.length - 1; i++) { const A = P[i], B = P[i + 1], x0 = A[0] + A[2] * o, z0 = A[1] + A[3] * o, x1 = B[0] + B[2] * o, z1 = B[1] + B[3] * o, L = Math.hypot(x1 - x0, z1 - z0), m = Math.max(1, Math.round(L / 1.25)); k.at((x0 + x1) / 2, 2.9, (z0 + z1) / 2, -Math.atan2(z1 - z0, x1 - x0), () => { for (let q = 0; q < m; q++) k.arch(-L / 2 + (q + 0.5) * L / m, 0, 0, L / m, 1.5, 0.35, L / m * 0.6, 1.15, stone, { seg: 4 }); k.box(0, 1.5, 0, L * 1.05, 0.18, 0.7, s >= 5 ? C.gold : C.marble); k.box(0, -2.8, 0, L * 1.04, 2.8, 0.35, C.trav); }); } };
      wallP(backP); wallP(curve);
      for (let i = 0; i < 7; i++) { const x = half - 2 * half * (i + 0.5) / 7; if (s >= 5 && i === 3) continue; k.quad([x - 1.2, 4.5, -r - 2.6], [x + 1.2, 4.5, -r - 2.6], [x + 1.2, 3.7, -r - 0.7], [x - 1.2, 3.7, -r - 0.7], i % 2 ? C.red : '#fff3dc', () => 0.02); for (const d of [-1.15, 1.15]) k.cyl(x + d, 1, -r - 0.75, 0.05, 0.05, 2.7, 5, C.woodDark); }
    }
    /* carceres: starting gates at the east end */
    const gx = half + r + 0.8, gates = s >= 4 ? 7 : 5, gw = (r * 2 - 0.6) / gates; k.at(gx, 0.1, 0, -Math.PI / 2, () => { for (let i = 0; i < gates; i++) { const x = -r + 0.3 + (i + 0.5) * gw; if (i === (gates - 1) / 2) { k.arch(x, 0, 0, gw, s >= 4 ? 3.6 : 2.8, 1.1, gw * 0.72, s >= 4 ? 2.8 : 2.1, stone); continue; } k.arch(x, 0, 0, gw, s >= 4 ? 2.4 : 2, 0.9, gw * 0.66, 1.5, stone, { back: s >= 4 ? [C.red, C.blue, '#2f9e57', C.white][i % 4] : C.woodDark }); } k.box(0, s >= 4 ? 2.4 : 2, 0, r * 2 - 0.4, 0.2, 1.1, s >= 5 ? C.gold : C.travLight); });
    if (s >= 4) for (const z of [-4.6, 4.6]) k.flag(gx, 2.6, z, 2.4, z > 0 ? C.blue : C.red, { stripe: s >= 5 ? C.gold : null });
    k.cypress(-15.4, 7.4, 1); k.cypress(-15.4, -7.4, 1);
  }
  out.chariots = [0, 0, 1, 2, 3, 4][s];
  if (s >= 5) {
    k.at(0, 0, -r - 1.6, 0, () => { k.box(0, 0.1, 0, 4.6, 2.2, 2.6, C.marble); k.box(0, 2.3, 0, 4.8, 0.18, 2.8, C.gold); for (const x of [-2, -0.7, 0.7, 2]) k.column(x, 2.5, 1.1, 0.15, 2.2, C.marble, { cap: C.gold }); k.box(0, 2.5, -1, 4.2, 2.2, 0.3, C.purple); k.box(0, 4.7, 0, 4.8, 0.3, 2.8, C.marble); k.gable(0, 5, 0, 5, 1.1, 2.9, C.gold); k.box(0, 2.5, -0.3, 0.9, 1.2, 0.5, C.gold); k.banner(-1.35, 0.2, 1.32, 0.8, 2, C.red); k.banner(1.35, 0.2, 1.32, 0.8, 2, C.red); k.statue(0, 6, 0.8, 0.8, C.gold, { base: false, wings: C.gold, pose: 'raise' }); });
    for (const x of [-8.6, -5, 5, 8.6]) k.flag(x, 4.5, -r - 2.6, 2.2, x < 0 ? C.red : C.purple, { stripe: C.gold }); brazier(k, 12, 7.4, out); brazier(k, 15.6, 7.4, out); for (const x of [-6, 0, 6]) k.pot(x, 0.14, 7.8, 1.1, C.pink);
  }
}

/* ---------- 8 St Peter's Basilica, 21 x 27 ---------- */
function buildPeter(k, s, out) {
  plaza(k, 'peter', s);
  const stone = s >= 4 ? C.marble : C.travLight, wall = s >= 4 ? '#ffedcd' : s >= 2 ? C.cream : C.trav; out.h = [0, 6, 8, 12.4, 14, 15.4][s];
  if (s === 1) {
    k.box(0, 0.1, -7, 5, 3, 8, C.trav); k.gable(0, 3.1, -7, 5.6, 1.6, 8.5, C.terraDark); k.box(0, 0.1, -2.95, 1.1, 1.7, 0.12, C.woodDark); k.cyl(0, 2.9, -2.95, 0.45, 0.45, 0.12, 8, C.dark, { rx: Math.PI / 2 }); cross(k, 0, 4.6, -3, 0.8, C.woodDark);
    k.box(3.9, 0.1, -4.6, 1.8, 5, 1.8, C.travDark); k.box(3.9, 4, -3.68, 0.7, 0.8, 0.1, C.dark); k.cyl(3.9, 5.1, -4.6, 0, 1.4, 1.1, 4, C.terraDark, { ry: Math.PI / 4 }); k.box(-3.4, 0.1, -7.5, 1.8, 1.8, 5, C.travDark);
    k.cypress(-6, -3, 1.2); k.cypress(-7.8, -5, 1); k.tree(7.6, -2, 1.2); k.rubble(-5, 3, 2.4, 8, C.trav); k.bush(7, 5, 1.4); k.bush(-8, 8, 1.2); k.umbrellaPine(7.8, -10, 1.1); pool(k, 0, 5, 1.2, 1.2, 0, 6.2832, 0.35, 8, 2); rim(k, arcPts(0, 5, 1.3, 1.3, 0, 6.2832, 8), 0.1, 0.4, 0.25, C.trav); return;
  }
  const dc = s >= 5 ? '#9fc4d4' : C.lead, rc = s >= 5 ? C.gold : s >= 4 ? C.marble : C.leadDark;
  const bigDome = (x, y, z, r, dr, dh) => {
    k.cyl(x, y, z, r, r, dr, 16, wall); ringDo(12, r + 0.08, r + 0.08, (px, pz, ry) => { k.box(px, y, pz, 0.26, dr, 0.3, stone, { ry }); }, x, z); if (r > 2) ringDo(12, r + 0.02, r + 0.02, (px, pz, ry) => k.lit(k.inner, () => k.box(px, y + dr * 0.25, pz, 0.45, dr * 0.5, 0.12, C.dark, { ry })), x, z, Math.PI / 12, Math.PI * 2 + Math.PI / 12);
    k.cyl(x, y + dr, z, r + 0.28, r + 0.2, 0.3, 16, stone); k.dome(x, y + dr + 0.3, z, r, dh, 16, dc, { rings: 6 }); domeRibs(k, x, y + dr + 0.3, z, r, dh, r > 2 ? 12 : 8, rc, r > 2 ? 0.2 : 0.12);
    const t = y + dr + dh + 0.2, l = r * 0.24; k.cyl(x, t, z, l, l * 1.15, r * 0.4, 8, stone); k.cyl(x, t + r * 0.4, z, 0, l * 1.2, r * 0.3, 8, s >= 5 ? C.gold : C.leadDark); k.ball(x, t + r * 0.74, z, r * 0.08, C.gold); cross(k, x, t + r * 0.78, z, r * 0.28, C.gold);
  };
  if (s === 2) {
    k.box(0, 0.1, -7.6, 7, 4.2, 8.6, wall); k.gable(0, 4.3, -7.6, 7.5, 1.7, 8.9, C.terra); for (const d of [-1, 1]) { k.box(d * 4.4, 0.1, -7.6, 2, 2.6, 8, wall); k.box(d * 4.4, 2.6, -7.6, 2.4, 0.3, 8.4, C.terraDark, { rz: d * -0.2 }); }
    k.box(0, 0.1, -2.6, 8, 0.4, 2.2, stone); for (const x of [-2.9, -1, 1, 2.9]) k.column(x, 0.5, -2, 0.28, 3.4, stone); k.box(0, 3.9, -2.4, 7, 0.45, 1.6, stone); k.gable(0, 4.35, -2.4, 7.4, 1.3, 1.6, C.travLight); k.box(0, 0.5, -3.25, 1.4, 2.2, 0.1, C.woodDark); bigDome(0, 4.6, -9.6, 1.7, 1, 1.7);
    k.cypress(-7.4, -3, 1.2); k.cypress(7.4, -3, 1.2); k.tree(-8, 4, 1.1); k.tree(8, 4, 1.1); k.bench(-5, 6); k.bench(5, 6); pool(k, 0, 5, 1.6, 1.6, 0, 6.2832, 0.42, 10, 3); rim(k, arcPts(0, 5, 1.75, 1.75, 0, 6.2832, 10), 0.1, 0.48, 0.28, stone); k.cyl(0, 0.1, 5, 0.2, 0.4, 1, 8, stone); out.jets.push([0, 1.1, 5, 0, 0, 0.9, 5]); return;
  }
  const fw = s >= 4 ? 15 : 13.4, fh = s >= 4 ? 5 : 4.6, zf = -2.4;
  k.box(0, 0.1, -7.6, 9, 5, 9.6, wall); k.hip(0, 5.1, -7.8, 9.4, 1.1, 10, C.terra); k.box(0, 0.1, -9, 14, 3.8, 5, wall); k.hip(0, 3.9, -9, 14.4, 1, 5.4, C.terra); bigDome(0, 5.6, -8.8, 3.1, 1.9, 3.6);
  if (s >= 4) for (const d of [-1, 1]) bigDome(d * 4.9, 4.3, -5.4, 1.15, 0.8, 1.2);
  for (let i = 0; i < 4; i++) k.box(0, 0.1, zf + 1.6 + i * 0.32, fw * 0.8, 0.14 * (4 - i), 0.5 + i * 0.1, i % 2 ? C.trav : stone);
  k.box(0, 0.1, zf, fw, fh, 2, wall); k.box(0, fh, zf, fw + 0.4, 0.4, 2.5, stone); k.box(0, fh + 0.4, zf, fw - 0.2, 1.2, 1.9, wall); k.box(0, fh + 1.6, zf, fw + 0.2, 0.25, 2.2, stone);
  const n = s >= 4 ? 8 : 6; for (let i = 0; i < n; i++) k.column(-fw / 2 + 0.6 + (fw - 1.2) * i / (n - 1), 0.3, zf + 1.15, 0.32, fh - 0.2, C.marble, { cap: s >= 5 ? C.gold : stone });
  for (let i = 0; i < n - 1; i++) { const x = -fw / 2 + 0.6 + (fw - 1.2) * (i + 0.5) / (n - 1), mid = i === (n - 2) / 2; k.box(x, 0.3, zf + 1.02, mid ? 1.2 : 0.75, mid ? 2.6 : 1.9, 0.1, mid && s >= 5 ? C.gold : C.darkWarm); windows(k, x, x, 1, 3.1, zf + 1.02, 0.6, 0.85, { hood: stone, lit: s >= 5 }); windows(k, x, x, 1, fh + 0.65, zf + 0.96, 0.5, 0.6, { lit: s >= 4 }); }
  k.gable(0, fh + 0.4, zf + 1.1, 5.6, 1.5, 0.4, stone); k.gable(0, fh + 0.55, zf + 1.22, 4.2, 1.05, 0.3, s >= 5 ? C.gold : C.marbleShade);
  obelisk(k, 0, 0.14, 6, s >= 4 ? 4 : 3, s >= 5 ? '#ffd9a8' : C.salmon, C.gold);
  if (s === 3) { for (const [x, z] of [[-9, -1], [9, -1], [-9, 4], [9, 4], [-9, 9], [9, 9]]) k.cypress(x, z, 1.1); k.bench(-5, 9.6); k.bench(5, 9.6); k.lamp(-6, 2); k.lamp(6, 2); return; }
  for (let i = 0; i < 9; i++) k.statue(-fw / 2 + 0.7 + (fw - 1.4) * i / 8, fh + 1.85, zf + 0.5, i === 4 ? 0.95 : 0.7, s >= 5 ? C.gold : C.marble, { base: false, pose: i % 2 ? 'raise' : null, staff: i === 4 ? C.goldDark : null });
  /* Bernini's colonnade */
  for (const d of [-1, 1]) {
    const c = 13, a0 = -1.02, a1 = 1.02, P = (i, r) => { const a = a0 + (a1 - a0) * i / c; return [d * (2.6 + Math.cos(a) * r), 6 + Math.sin(a) * r * 0.98]; };
    for (let i = 0; i <= c; i++) for (const r of [6, 7.3]) { const [x, z] = P(i, r); k.column(x, 0.1, z, 0.23, 2.8, C.marble, { seg: 7 }); }
    for (let i = 0; i < c; i++) { const [x0, z0] = P(i, 6.65), [x1, z1] = P(i + 1, 6.65), ry = -Math.atan2(z1 - z0, x1 - x0); k.box((x0 + x1) / 2, 2.9, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.16, 0.42, 2, stone, { ry }); k.box((x0 + x1) / 2, 3.32, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.12, 0.18, 1.7, s >= 5 ? C.gold : C.terra, { ry }); if (i % 2 === 0) { const [sx, sz] = P(i + 0.5, 6.1); k.statue(sx, 3.45, sz, 0.55, s >= 5 ? C.gold : C.marble, { base: false, ry: -d * 0.9 }); } }
    pool(k, d * 4.3, 6, 1.05, 1.05, 0, 6.2832, 0.5, 10, 3); rim(k, arcPts(d * 4.3, 6, 1.15, 1.15, 0, 6.2832, 10), 0.1, 0.55, 0.24, stone); k.cyl(d * 4.3, 0.1, 6, 0.16, 0.3, 1.1, 8, stone); k.cyl(d * 4.3, 1.2, 6, 0.6, 0.2, 0.22, 10, s >= 5 ? C.gold : stone); out.jets.push([d * 4.3, 1.4, 6, 0, 0, 1.3, 7]);
    k.lamp(d * 2.6, 11.6); k.cypress(d * 9.4, -2.4, 1.2); k.cypress(d * 9.6, -5, 1.3);
  }
  if (s >= 5) {
    k.box(0, 0.12, 3, 1.8, 0.04, 4.4, C.red); k.box(0, 0.12, 10, 1.8, 0.04, 5.4, C.red); for (const d of [-1, 1]) { k.banner(d * 3.05, 0.7, zf + 1.6, 1, 3.9, C.gold, C.white); k.banner(d * 5.15, 0.7, zf + 1.6, 1, 3.9, C.red); k.flag(d * (fw / 2 - 0.1), fh + 1.8, zf - 0.6, 2.6, C.gold, { stripe: C.white }); for (const z of [1.2, 9, 11.4]) k.pot(d * 1.5, 0.14, z, 1, z === 9 ? C.white : C.pink); gardenBed(k, d * 7.4, 12.6, 4, 0.9, 12, [C.gold, C.white, C.pink]); }
    k.ao = false; for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2; k.box(Math.cos(a) * 1.9, 0.14, 6 + Math.sin(a) * 1.9, 0.28, 0.02, 1.7, i % 2 ? C.gold : C.red, { ry: Math.PI / 2 - a }); } k.ao = true;
  }
}

/* ---------- building site shown before an attraction is bought ---------- */
function buildSite(k, l, out) {
  const p = PLOTS[l.id], { w, d } = p, O = plotOutline(p, 0.3); out.h = 4.4;
  k.ao = false; k.slab(plotOutline(p), 0.12, 0.12, C.dirt, C.soil); k.slab(plotOutline(p, 0.7), 0.15, 0, '#cfa06a');
  for (let i = 0; i < w * d * 0.12; i++) { const x = (k.rand() - 0.5) * w, z = (k.rand() - 0.5) * d, r = 0.5 + k.rand(); if (inPlot(p, x, z, r + 0.8)) k.slab(arcPts(x, z, r * 1.3, r, 0, 5.4, 6), 0.156, 0, i % 3 ? '#dbb07a' : '#bd8d58'); } k.ao = true;
  /* fence along the outline, open where the queue will start */
  let last = null, n = 0; for (let i = 0; i <= O.length; i++) { const q = O[i % O.length]; if (last && i < O.length && Math.hypot(q[0] - last[0], q[1] - last[1]) < 1.7) continue; k.box(q[0], 0.1, q[1], 0.16, 1.1, 0.16, C.woodDark); if (last) { const mx = (q[0] + last[0]) / 2, mz = (q[1] + last[1]) / 2, L = Math.hypot(q[0] - last[0], q[1] - last[1]); if (Math.hypot(mx - l.gate[0], mz - l.gate[1]) > 1.6) k.box(mx, 0.55, mz, L - 0.1, 0.45, 0.08, n++ % 2 ? C.white : C.red, { ry: -Math.atan2(q[1] - last[1], q[0] - last[0]) }); } last = q; }
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) { const x = -2.4 + i * 2.4, z = -1.6 + j * 1.8; k.cyl(x, 0.1, z, 0.07, 0.07, 3.6, 5, C.ochre); }
  for (const y of [1.3, 2.5, 3.5]) { k.box(0, y, -0.7, 5.2, 0.12, 2, C.wood); k.box(0, y + 0.45, 0.2, 5, 0.08, 0.08, C.ochre); } k.box(-1.2, 0.1, -0.8, 1, 2.8, 0.14, C.ochre, { rz: 0.5 });
  k.column(w / 2 - 4, 0.1, -d / 2 + 3.2, 0.34, 1.4, C.trav); k.column(w / 2 - 5.6, 0.1, -d / 2 + 3, 0.34, 0.8, C.trav); k.rubble(-w / 2 + 3.8, d / 2 - 3.6, 1.6, 10, C.trav);
  for (const [x, y, z] of [[w / 2 - 3.8, 0.1, d / 2 - 3.6], [w / 2 - 5, 0.1, d / 2 - 3.4], [w / 2 - 4.3, 1, d / 2 - 3.5]]) { k.box(x, y, z, 1, 0.9, 1, C.ochre); k.box(x, y + 0.35, z, 1.06, 0.18, 1.06, C.wood); }
  k.at(-w / 2 + 3.6, 0.1, -d / 2 + 3.4, 0.7, () => { k.box(0, 0, 0, 1.6, 0.3, 1.6, C.woodDark); k.cyl(0, 0.3, 0, 0.14, 0.2, 4, 6, C.ochre); k.box(1.1, 4, 0, 4, 0.2, 0.2, C.ochre); k.box(-1.1, 3.6, 0, 0.6, 0.6, 0.6, C.grey); k.cyl(2.6, 2.4, 0, 0.03, 0.03, 1.6, 4, C.iron); k.box(2.6, 1.8, 0, 0.8, 0.6, 0.8, C.travLight); });
}
