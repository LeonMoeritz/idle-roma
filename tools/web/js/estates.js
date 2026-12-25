/* The houses around the middle of Hong Kong: sixteen towers and old blocks and four pencils for the gaps, models outer0 to outer19. tools/towers.py says which one stands where, and how high.
   Each has the plot of any other house out there, 6.5 x 5.85 m, its front at +z. They are drawn hundreds of times: 150 to 500 triangles each, windows on panes. */
const ledge = (k, pts, y, h, color, out = 0.12) => { const q = pts.map(([x, z]) => { const l = Math.hypot(x, z) || 1; return [x * (1 + out / l), z * (1 + out / l)]; }), a = []; for (let i = 0; i < q.length; i++) { const [A, B] = [q[i], q[(i + 1) % q.length]]; a.push(A[0], y, A[1], B[0], y, B[1], B[0], y + h, B[1], A[0], y, A[1], B[0], y + h, B[1], A[0], y + h, A[1]); } k.raw(a, color); k.slab(q.slice().reverse(), y + h, 0, color); };
const crossPlan = (w, d, a, b) => { const x = w / 2, z = d / 2; return [[-a, z], [a, z], [a, b], [x, b], [x, -b], [a, -b], [a, -z], [-a, -z], [-a, -b], [-x, -b], [-x, b], [-a, b]]; };
const bush3 = (k, spots, y, r = 0.42) => k.wave(0.015, () => spots.forEach(([x, z], i) => k.ball(x, y + r * 0.75, z, r * (i % 2 ? 0.85 : 1.1), i % 2 ? '#5fae55' : '#7cc25f', { detail: 0 })));
/* the foot: shops with their signs on the street, a terrace on top */
function estateFoot(k, color, sign, h = 1.9) { k.box(0, 0, 0, 6.5, h, 5.8, color); k.box(0, h, 0, 6.6, 0.1, 5.9, shadeHex(color, 1.12)); hkShops(k, 6.3, 2.9, k.rand, false); neon(k, 0, 2.02, 3.58, 4, 0.46, sign); return h + 0.1; }
/* flats for the many: a cross on plan, each arm painted, the lift in the middle, washing and coolers in the corners */
function estate(k, H, body, arm, sign) {
  const y0 = estateFoot(k, shadeHex(body, 0.86), sign), h = floors(H - y0), T = y0 + h, P = crossPlan(6.2, 5.5, 1.75, 1.45); walls(k, PANE.flats, [[y0, P], [T, P]], (e) => e % 3 === 0 ? arm : body); cap(k, P, T, '#aeb4bc'); ledge(k, P, T - 0.04, 0.22, '#f4f1ea', 0.06);
  for (const [x, z] of [[-1.75, 1.45], [1.75, 1.45], [1.75, -1.45]]) k.box(x + Math.sign(x) * 0.22, y0, z + Math.sign(z) * 0.22, 0.44, h - 0.8, 0.44, shadeHex(arm, 0.9));
  const S = square(2.6, 2.2); walls(k, PANE.flats, [[T, S], [T + 1.56, S]], arm); cap(k, S, T + 1.56, '#c9cdd3'); band(k, S, T + 1.4, 0.14, sign, 1.3); k.cyl(2, T + 0.18, 0, 0.42, 0.42, 0.7, 7, '#4f86a8'); mast(k, 0, T + 1.56, 0, 1.6);
}
const ESTATES = [
  /* 0-4: old blocks, five to nine metres */
  { h: 5.6, build(k, H) { const c = '#c0a297'; tongLau(k, H, c, '#ff3b5c', '#3f8f8a'); } },
  { h: 6.4, build(k, H) { const c = '#a6bab2'; tongLau(k, H, c, '#ffb01f', '#d8433a'); } },
  { h: 7.2, build(k, H) { const c = '#c4bba2'; tongLau(k, H, c, '#19e3ff', '#5a7fc0'); } },
  /* pods stacked round a frame, each let to somebody else */
  { h: 8.6, build(k, H) {
    const y0 = estateFoot(k, '#8b93a2', '#ff2f8e'), n = 5, s = (H - y0) / n, C = ['#f4f1ea', '#19b4c8', '#f2a03a', '#e9edf2', '#e0527a', '#7a6fd0']; k.box(0, y0, 0, 2.2, H - y0 + 0.6, 2, '#5d6675');
    for (let i = 0; i < n; i++) for (let j = 0; j < 4; j++) { const x = (j % 2 ? 1 : -1) * 1.62, z = (j < 2 ? 1 : -1) * 1.4, o = ((i + j) % 3 - 1) * 0.2, c = C[(i * 5 + j * 2) % 6], y = y0 + i * s + 0.05; k.box(x + o, y, z, 2.9, s - 0.14, 2.5, c); if (j < 2) SHINE(k, 0.8 + (i * 9 + j * 31 + 3) / 16384, () => k.pane(PANE.flats, [x + o, y + s / 2 - 0.07, z + 1.27], [1.2, 0, 0], [0, s / 2 - 0.24, 0], '#b9d6e2')); if (j % 2) SHINE(k, 0.8 + (i * 7 + j * 13 + 5) / 16384, () => k.pane(PANE.flats, [x + o + 1.47, y + s / 2 - 0.07, z], [0, 0, -1], [0, s / 2 - 0.24, 0], '#b9d6e2')); }
    bush3(k, [[-1.8, 1.3], [1.4, 1.6], [2, -1.2]], H - 0.05); mast(k, 0, H + 0.6, 0, 1.4);
  } },
  /* 4-9: nine to fifteen metres */
  { h: 15.4, build(k, H) { /* a hotel with a bent front, balconies all along and a pool on the roof */
    const y0 = estateFoot(k, '#d7dde3', '#ffb01f'), h = floors(H - y0), T = y0 + h, P = [...Array.from({ length: 7 }, (_, i) => { const t = i / 6 * 2 - 1; return [t * 3, 1.5 + 1.1 * (1 - t * t)]; }), [3, -2.4], [-3, -2.4]]; walls(k, PANE.tower, [[y0, P], [T, P]], '#3c7088'); for (let y = y0 + STOREY; y < T + 0.1; y += STOREY * 2) ledge(k, P, y - 0.09, 0.16, '#f6f3ec', 0.2);
    k.lit(-0.4, () => k.box(0.6, T + 0.08, 0.2, 3, 0.06, 1.2, '#4fd0e8')); bush3(k, [[-2.2, 0.8], [-2.3, -1.4], [2.4, -1.6]], T); k.box(-1, T, -1.5, 1.6, 0.9, 1, '#e6ebf0'); hangingSign(k, 3.05, y0 + h * 0.55, 1.1, 0.8, Math.min(5.4, h * 0.7), '#ff2f8e');
  } },
  { h: 17.6, build(k, H) { /* gardens one above the other: boxes that step out and back, trees on every step */
    const y0 = estateFoot(k, '#cfc8bd', '#19e3ff'), n = 4, s = floors((H - y0) / n), W = [[6.3, 5.5, 0, 0], [6, 4.8, -0.12, -0.3], [5.7, 4.6, 0.25, -0.2], [4.4, 3.8, -0.45, -0.4]]; W.forEach(([w, d, x, z], i) => { const y = y0 + i * s, P = square(w, d).map(([a, b]) => [a + x, b + z]); walls(k, PANE.tower, [[y, P], [y + s, P]], ['#3f6f72', '#587f7c', '#3a6674', '#64887f'][i]); k.slab(P.map(([a, b]) => [a + Math.sign(a - x) * 0.2, b + Math.sign(b - z) * 0.2]).reverse(), y + s, 0.14, '#7dbd62', '#f1ede4');
      const N = W[i + 1]; bush3(k, N ? [[x + w / 2 - 0.35, z + d / 2 - 0.3], [x - w / 2 + 0.35, z + d / 2 - 0.35], [x + w / 2 - 0.3, z - d / 2 + 0.6]] : [[x + 0.9, z + 0.8], [x - 0.8, z + 0.5], [x, z - 0.9]], y + s + 0.12, 0.4); });
  } },
  { h: 19.8, build(k, H) { /* offices with round corners and three rings of light */
    const y0 = estateFoot(k, '#aeb7c2', '#19b4ff'), h = floors(H - y0), T = y0 + h, P = cutSquare(6.2, 5.4, 1.3); walls(k, PANE.tower, [[y0, P], [T, P]], '#23567c'); cap(k, P, T, '#8795a4'); for (const t of [0.34, 0.67, 1]) band(k, P, y0 + h * t - 0.16, 0.2, '#19d0ff', 1.3, 0.05); const Q = scaled(P, 0.72); walls(k, PANE.tower, [[T, Q], [T + STOREY, Q]], '#34708f'); cap(k, Q, T + STOREY, '#dfe6ec'); mast(k, 1, T + STOREY, -0.6, 2.2); k.cyl(-0.8, T + STOREY, 0.3, 0.9, 0.9, 0.1, 10, '#4a5364'); SHINE(k, 1.3, () => k.cyl(-0.8, T + 0.89, 0.3, 0.5, 0.5, 0.02, 10, '#ffd23a'));
  } },
  { h: 21.1, build(k, H) { /* two blades of glass with a bridge and a light between them */
    const y0 = estateFoot(k, '#9aa5b4', '#3f7bff'), h = floors(H - y0); [[-1.74, 1, '#2f4480'], [1.74, 0.8, '#2f5a86']].forEach(([x, t, c], j) => { const P = [[-1.46, 2.7], [1.46, 2.7], [1.46, -2.7], [-1.46, -2.7]].map(([a, b]) => [a + x, b]), y = y0 + floors(h * t), hi = 1.3; walls(k, PANE.tower, [[y0, P], [y, P]], c); const [A, B, C, D] = P, s = shadeHex(c, 1.25), v = (p, u) => [p[0], y + u, p[1]]; if (j) k.raw([...v(A, 0), ...v(B, hi), ...v(C, hi), ...v(A, 0), ...v(C, hi), ...v(D, 0), ...v(A, 0), ...v(B, 0), ...v(B, hi), ...v(D, 0), ...v(C, hi), ...v(C, 0), ...v(B, 0), ...v(C, 0), ...v(C, hi), ...v(B, 0), ...v(C, hi), ...v(B, hi)], s); else k.raw([...v(A, hi), ...v(B, 0), ...v(C, 0), ...v(A, hi), ...v(C, 0), ...v(D, hi), ...v(A, 0), ...v(B, 0), ...v(A, hi), ...v(D, 0), ...v(D, hi), ...v(C, 0), ...v(A, 0), ...v(D, hi), ...v(D, 0), ...v(A, 0), ...v(A, hi), ...v(D, hi)], s); });
    for (let i = 1; i < 4; i++) k.box(0, y0 + h * 0.2 * i, 0.3, 0.7, 0.36, 1.6, '#e6ebf0'); SHINE(k, 1.2, () => k.box(0, y0, 1.5, 0.14, h * 0.8, 0.14, '#3f7bff'));
  } },
  { h: 22.1, build(k, H) { estate(k, H, '#f0dccb', '#e39a86', '#ff5f3a'); } },
  { h: 23.4, build(k, H) { /* steps of stone and brass, as in the nineties */
    const y0 = estateFoot(k, '#c9b48c', '#ffd36a'), h = floors(H - y0 - 1.6), S = (s) => cutSquare(6.3 * s, 5.6 * s, 0.8 * s); let y = y0; for (const [s, t] of [[1, 0.58], [0.82, 0.27], [0.62, 0.15]]) { const u = y + floors(h * t); walls(k, PANE.tower, [[y, S(s)], [u, S(s)]], (e) => e % 2 ? '#cdb27a' : '#8a9aa8'); ledge(k, S(s), u - 0.05, 0.2, '#e6cf98', 0.08); band(k, S(s), u - 0.24, 0.12, '#ffcf6a', 1.2, 0.05); y = u; }
    const c = S(0.4), a = []; for (let i = 0; i < 8; i++) { const [A, B] = [c[i], c[(i + 1) % 8]]; a.push(A[0], y + 0.15, A[1], B[0], y + 0.15, B[1], 0, y + 1.8, 0); } SHINE(k, 0.7, () => k.raw(a, '#f2c868')); mast(k, 0, y + 1.7, 0, 1.6);
  } },
  /* 10-15: sixteen to twenty-four metres */
  { h: 27.2, build(k, H) { estate(k, H, '#eef0ea', '#8fc4b4', '#19e3ff'); } },
  { h: 28.8, build(k, H) { /* turns by a sixth on its way up, a rail of light on two edges */
    const y0 = estateFoot(k, '#aab4c0', '#19e3ff'), n = 7, h = floors((H - y0) / n), R = (i) => turned(cutSquare(5.2 - 0.12 * i, 5.2 - 0.12 * i, 0.7), i / n * Math.PI / 3), T = y0 + h * n; walls(k, PANE.tower, Array.from({ length: n + 1 }, (_, i) => [y0 + h * i, R(i)]), (e) => e % 2 ? '#a9d2dc' : '#3f8fa4'); cap(k, R(n), T, '#8fa4ad'); for (let i = 0; i < n; i++) for (const e of [0, 4]) ray(k, [R(i)[e][0] * 1.01, y0 + h * i, R(i)[e][1] * 1.01], [R(i + 1)[e][0] * 1.01, y0 + h * (i + 1), R(i + 1)[e][1] * 1.01], 0.11, e ? '#19e3ff' : '#19b4ff', 1.3); band(k, R(n), T - 0.02, 0.4, '#c9fff2', 1.2, 0); mast(k, 0, T, 0, 2.4);
  } },
  { h: 31.2, build(k, H) { estate(k, H, '#f3e6c4', '#d98fa4', '#ff2f8e'); } },
  { h: 32.8, build(k, H) { /* narrower towards the top, steel crosses of light over two sides */
    const y0 = estateFoot(k, '#8fa0ae', '#e6f6ff'), h = floors(H - y0), T = y0 + h, A = 5.75, B = 4.1, w = (y) => (A + (B - A) * (y - y0) / h) / 2, S = (y) => square(w(y) * 2); walls(k, PANE.tower, [[y0, S(y0)], [T, S(T)]], '#4a7196'); cap(k, S(T), T, '#8a96a5'); const n = 4, m = h / n; for (let i = 0; i < n; i++) { const y = y0 + i * m, u = y + m, a = w(y) + 0.04, b = w(u) + 0.04; ray(k, [-a, y, a], [b, u, b], 0.12, '#e2f6ff', 1.1); ray(k, [a, y, a], [-b, u, b], 0.12, '#e2f6ff', 1.1); ray(k, [a, y, a], [b, u, -b], 0.12, '#e2f6ff', 1.1); ray(k, [a, y, -a], [b, u, b], 0.12, '#e2f6ff', 1.1); }
    band(k, S(T), T - 0.1, 0.24, '#e6f6ff', 1.5); k.box(0, T, 0, 1.6, 1, 1.6, '#c4d0d8'); mast(k, -0.4, T + 1, 0, 3.2, 0.12); mast(k, 0.4, T + 1, 0, 2.4, 0.12);
  } },
  { h: 34.4, build(k, H) { /* a round tower with a ring that floats over it */
    const y0 = estateFoot(k, '#c3cad3', '#ff7fd0'), h = floors(H - y0 - 2), T = y0 + h, m = 5, n = 12, r = (t) => 2.6 + 0.25 * Math.sin(Math.PI * t), R = (i) => ngon(n, r(i / m)); walls(k, PANE.tower, Array.from({ length: m + 1 }, (_, i) => [y0 + h * i / m, R(i)]), (e, i) => blend('#5f9cc0', '#c9a4dc', (Math.sin(e / n * TAU) + 1) * 0.35 + i / m * 0.2)); cap(k, R(m), T, '#b9c6d2'); band(k, R(m), T - 0.14, 0.18, '#ffd9ef', 1.4); const Q = ngon(n, 2.85, 0, 2.85); Q.forEach(([x, z], i) => { const [a, b] = Q[(i + 1) % n]; ray(k, [x, T + 1.5 + x * 0.16, z], [a, T + 1.5 + a * 0.16, b], 0.2, '#ff8fdc', 1.6); if (i % 3 === 0) k.beam([x * 0.8, T, z * 0.8], [x, T + 1.5 + x * 0.16, z], 0.08, '#e4eaf0'); }); k.cyl(0, T, 0, 0.8, 1.1, 0.8, 8, '#dfe6ec'); mast(k, 0, T + 0.8, 0, 2.6);
  } },
  { h: 36.8, build(k, H) { estate(k, H, '#e4e9f0', '#8fa8d0', '#19b4ff'); } }
];
/* a tong lau: shops below, painted walls, balconies full of washing, a big sign on the roof */
function tongLau(k, H, wall, sign, cloth) {
  const y0 = 1.9, trim = shadeHex(wall, 1.12); H = y0 + floors(H - y0); k.box(0, 0, 0, 6.5, y0, 5.8, shadeHex(wall, 0.84)); hkShops(k, 6.4, 2.9, k.rand, false); facade(k, PANE.flats, 6.5, 5.8, y0, H, wall); k.box(0, H, 0, 6.6, 0.26, 5.9, trim); k.box(0, H + 0.26, 0, 6.2, 0.02, 5.5, '#8f949c'); let i = 0;
  for (let y = y0 + 0.78; y < H - 0.5; y += 0.78) for (const x of [-1.7, 1.7]) { k.box(x, y - 0.05, 3.12, 2, 0.07, 0.5, trim); k.box(x, y + 0.02, 3.35, 2, 0.25, 0.05, [cloth, '#f2ede2', wall][i++ % 3]); }
  roofTop(k, 6, 5, H + 0.27, k.rand, false); for (const s of [-1, 1]) k.beam([s * 1.9, H + 0.28, 2], [s * 1.9, H + 1.8, 2.5], 0.08, HK.steelD); k.box(0, H + 0.6, 2.52, 4.6, 1.4, 0.1, HK.dark); neon(k, 0, H + 1.3, 2.6, 4.2, 1.1, sign); hangingSign(k, 2.6, y0 + 1.9, 2.95, 0.7, 2.6, sign);
}
/* 16-19: pencils, squeezed in where a gap is left between two others. Their plot is 5.2 x 3.4 m, the narrow sides look at the street before and the lane behind. */
function pencil(k, H, wall, sign, kind) {
  const y0 = 1.5, h = floors(H - y0), T = y0 + h, glass = kind === PANE.tower; k.box(0, 0, 0, 5.2, y0, 3.4, shadeHex(wall, 0.8)); k.box(0, y0, 0, 5.24, 0.09, 3.44, shadeHex(wall, 1.12)); facade(k, kind, 5, 3.2, y0, T, wall); k.box(0, T, 0, 5.12, 0.22, 3.32, glass ? HK.steel : shadeHex(wall, 1.12)); k.box(0, T + 0.22, 0, 4.8, 0.02, 3, '#8f949c');
  for (const e of [-1, 1]) k.at(0, 0, 0, e * Math.PI / 2, () => { k.lit(-0.15, () => k.box(0, 0.12, 2.6, 2.7, 0.92, 0.04, '#ffe0a0')); neon(k, 0, 1.3, 2.66, 2.9, 0.36, sign);
    if (glass) for (const x of [-1.62, 1.62]) tube(k, x, y0, 2.53, 0.08, h, 0.08, sign, 1.2); else for (let y = y0 + 0.42, i = 0; y < T - 0.4; y += STOREY, i++) { k.box(-0.75, y - 0.3, 2.6, 1.1, 0.24, 0.24, i % 3 ? shadeHex(wall, 1.1) : '#e6e8ea'); if (i % 2) k.box(1.05, y - 0.28, 2.6, 0.42, 0.28, 0.22, '#dfe3e6'); } });
  k.box(1.3, T + 0.24, 0.3, 1.5, 0.9, 1.7, shadeHex(wall, 0.92)); k.cyl(-1.2, T + 0.24, 0.6, 0.45, 0.45, 0.8, 7, glass ? HK.steelD : '#4f86a8'); k.box(-1.3, T + 0.24, -0.8, 0.8, 0.4, 0.7, '#cfd4d9');
  k.at(0, 0, 0, Math.PI / 2, () => { k.box(0, T + 0.5, 2.2, 2.7, 0.95, 0.1, HK.dark); neon(k, 0, T + 0.98, 2.27, 2.5, 0.75, sign); });
}
ESTATES.push({ h: 8.8, build(k, H) { pencil(k, H, '#d9b8a4', '#ffb01f', PANE.flats); } }, { h: 19.2, build(k, H) { pencil(k, H, '#c8d8cf', '#ff3b5c', PANE.flats); } }, { h: 24.8, build(k, H) { pencil(k, H, '#5f8fae', '#19e3ff', PANE.tower); } }, { h: 30.4, build(k, H) { pencil(k, H, '#e9dcc0', '#ff2f8e', PANE.flats); } });
HK_THEME.outer = ESTATES;
