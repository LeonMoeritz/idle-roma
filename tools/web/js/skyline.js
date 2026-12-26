/* The towers of Shanghai that everybody knows by their outline. Each is built of rings of points, one above the other, and the sides between two rings are
   panes with a whole front of windows on two triangles (PANE.tower, see shaders/panes.gdshaderinc): some 300 to 900 triangles for a tower of thirty floors.
   Rings run so that their sides look outwards: angle a -> [sin a, cos a], a growing. Origin = middle of the plot, the street lies at +z. */
const STOREY = 1.4, TAU = Math.PI * 2;
const ngon = (n, r, turn = 0, rz = r) => Array.from({ length: n }, (_, i) => { const a = turn + i / n * TAU; return [Math.sin(a) * r, Math.cos(a) * rz]; });
/* The scale is that of all towns: a storey is 1.4 high, a person 1.25, a car 2.1 long. */
/* a square with its corners cut off by c */
const cutSquare = (w, d, c) => { const x = w / 2, z = d / 2; return [[-x + c, z], [x - c, z], [x, z - c], [x, -z + c], [x - c, -z], [-x + c, -z], [-x, -z + c], [-x, z - c]]; };
const square = (w, d = w) => [[-w / 2, d / 2], [w / 2, d / 2], [w / 2, -d / 2], [-w / 2, -d / 2]];
const turned = (pts, a) => pts.map(([x, z]) => [x * Math.cos(a) + z * Math.sin(a), z * Math.cos(a) - x * Math.sin(a)]);
const scaled = (pts, s) => pts.map(([x, z]) => [x * s, z * s]);
const cap = (k, pts, y, color) => k.slab(pts.slice().reverse(), y, 0, color);
/* The walls of a tower: rings = [[height, points], ...]; pieces higher than a pane can be are cut into several */
function walls(k, kind, rings, color, o = {}) {
  const id = (Math.floor(k.rand() * 900) + 1) / 16384, pick = typeof color === 'function' ? color : () => color;
  SHINE(k, (o.g ?? 0.8) + id, () => { for (let i = 0; i < rings.length - 1; i++) { const [y0, A] = rings[i], [y1, B] = rings[i + 1], m = Math.max(1, Math.ceil((y1 - y0) / 18)), n = A.length; for (let j = 0; j < m; j++) for (let e = 0; e < n; e++) { if (o.open && o.open(e)) continue; const f = (e + 1) % n, P = (q, r, t) => [q[0] + (r[0] - q[0]) * t, y0 + (y1 - y0) * t, q[1] + (r[1] - q[1]) * t]; k.skin(kind, [P(A[e], B[e], j / m), P(A[f], B[f], j / m), P(A[f], B[f], (j + 1) / m), P(A[e], B[e], (j + 1) / m)], pick(e, i)); } } });
}
/* A ribbon of light round a ring of points, h high: two triangles a side */
function band(k, pts, y, h, color, g = 1.3, out = 0.03) {
  const q = pts.map(([x, z]) => { const l = Math.hypot(x, z) || 1; return [x * (1 + out / l), z * (1 + out / l)]; }); SHINE(k, g, () => { for (let i = 0; i < q.length; i++) { const a = q[i], b = q[(i + 1) % q.length]; k.raw([a[0], y, a[1], b[0], y, b[1], b[0], y + h, b[1], a[0], y, a[1], b[0], y + h, b[1], a[0], y + h, a[1]], color); } });
}
const ray = (k, a, b, t, color, g = 1.3) => SHINE(k, g, () => k.beam(a, b, t, color));
const floors = (h) => Math.max(1, Math.round(h / STOREY)) * STOREY;
const blend = (a, b, t) => '#' + [1, 3, 5].map((i) => Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - t) + parseInt(b.slice(i, i + 2), 16) * t).toString(16).padStart(2, '0')).join('');
/* The red light for aircraft on a mast */
function mast(k, x, y, z, h, r = 0.09) { k.cyl(x, y, z, 0.025, r, h, 6, '#e4eaf0'); SHINE(k, 2.4, () => k.ball(x, y + h, z, 0.13, '#ff3b30', { detail: 0 })); }
/* What a tower stands on: shops on the street and round the corner, a terrace with trees above them */
function podium(k, w, d, color, sign, o = {}) {
  const h = 2.3, z = d / 2, n = Math.max(2, Math.round(w / 1.6)), b = w / n; k.box(0, 0, 0, w, h, d, color); k.box(0, h, 0, w + 0.1, 0.12, d + 0.1, shadeHex(color, 1.12));
  for (let i = 0; i < n; i++) k.lit(dusk(0.02, 0.4), () => k.pane(PANE.shop, [-w / 2 + b * (i + 0.5), 0.95, z + 0.02], [b / 2 - 0.07, 0, 0], [0, 0.82, 0], ['#2a3a55', '#1f5a6a', '#5a2f4a', '#3a4a5a'][i % 4]));
  for (const e of [-1, 1]) { const m = Math.max(1, Math.round(d / 1.8)), c = d / m; for (let i = 0; i < m; i++) k.lit(dusk(0.02, 0.4), () => k.pane(PANE.shop, [e * (w / 2 + 0.02), 0.95, (-d / 2 + c * (i + 0.5)) * -e], [0, 0, -e * (c / 2 - 0.08)], [0, 0.82, 0], '#2a3a55')); }
  k.box(0, 1.86, z + 0.36, w * 0.96, 0.08, 0.74, '#eef2f6'); tube(k, 0, 1.8, z + 0.71, w * 0.96, 0.07, 0.05, sign, 1.4);
  if (o.garden !== false) k.wave(0.015, () => { for (const [x, y] of [[-w / 2 + 0.4, z - 0.4], [w / 2 - 0.4, z - 0.4], [w / 2 - 0.4, -z + 0.4]]) { k.ball(x, h + 0.42, y, 0.38, '#5fae55', { detail: 0 }); k.ball(x + 0.3, h + 0.32, y - 0.25, 0.26, '#7cc25f', { detail: 0 }); } });
  k.mark(-w * 0.3, 1.9, z + 1.2, sign, 0.85); k.mark(w * 0.3, 1.9, z + 1.2, sign, 0.85); return h + 0.12;      /* the street in front takes its colour, and the harbour */
}

const TOWERS = {
  /* The International Finance Centre: slim, drawn in towards the top, a crown of fingers */
  ifc: { w: 6.8, d: 6.8, h: 68, at: [-22, -46], build(k, H) {
    const y0 = podium(k, 6.8, 6.8, '#c3cad3', '#dff4ff'), h = floors(H - y0), glass = '#2f5a7e', S = (s) => cutSquare(5.4 * s, 5.4 * s, 1.1 * s), Y = (t) => y0 + floors(h * t);
    walls(k, PANE.tower, [[y0, S(1)], [Y(0.62), S(1)]], glass); walls(k, PANE.tower, [[Y(0.62), S(0.93)], [Y(0.82), S(0.93)]], glass); walls(k, PANE.tower, [[Y(0.82), S(0.85)], [Y(0.94), S(0.85)]], glass); walls(k, PANE.tower, [[Y(0.94), S(0.76)], [Y(1), S(0.72)]], glass);
    cap(k, S(1), Y(0.62), '#dfe6ec'); cap(k, S(0.93), Y(0.82), '#dfe6ec'); cap(k, S(0.85), Y(0.94), '#dfe6ec'); const T = Y(1); cap(k, S(0.72), T, '#8fa0b0');
    for (const [t, s] of [[0.62, 1], [0.82, 0.93], [0.94, 0.85]]) band(k, S(s), Y(t) - 0.2, 0.16, '#e6f6ff', 1.2);
    /* the fingers: each leans in and bends upright */
    const n = 20; for (let i = 0; i < n; i++) { const a = i / n * TAU, c = Math.max(Math.abs(Math.sin(a)), Math.abs(Math.cos(a))), r = Math.min(2.02 / c, 2.45), x = Math.sin(a) * r, z = Math.cos(a) * r; SHINE(k, 1.1, () => { k.beam([x, T - 0.9, z], [x * 0.95, T + 0.9, z * 0.95], 0.17, '#f4fbff'); k.beam([x * 0.95, T + 0.85, z * 0.95], [x * 0.74, T + 1.9 + 0.35 * Math.cos(4 * a), z * 0.74], 0.12, '#f4fbff'); }); }
    SHINE(k, 1.6, () => k.cyl(0, T + 0.02, 0, 1.1, 1.5, 0.7, 10, '#bfe9ff')); for (const e of S(1).filter((_, i) => i % 2)) ray(k, [e[0] * 1.005, y0, e[1] * 1.005], [e[0] * 1.005, Y(0.62), e[1] * 1.005], 0.06, '#cdeeff', 1); k.mark(0, T + 1, 0, '#cfeaff', 1.4);
  } },
  /* The White Magnolia Plaza: a foot that spreads like a skirt, corners cut in, writing of light all the way up */
  icc: { w: 7.2, d: 7.2, h: 76, at: [89, -36], build(k, H) {
    const y0 = podium(k, 7.2, 7.2, '#aeb7c2', '#19e3ff', { garden: false }), h = floors(H - y0), glass = '#264c72', N = (w) => { const x = w / 2, c = 0.42; return [[-x + c, x], [x - c, x], [x - c, x - c], [x, x - c], [x, -x + c], [x - c, -x + c], [x - c, -x], [-x + c, -x], [-x + c, -x + c], [-x, -x + c], [-x, x - c], [-x + c, x - c]]; };
    const r = [[y0, N(6.9)], [y0 + STOREY, N(6.2)], [y0 + STOREY * 2, N(5.75)], [y0 + STOREY * 4, N(5.4)]], T = y0 + h; walls(k, PANE.tower, r, glass); walls(k, PANE.tower, [[y0 + STOREY * 4, N(5.4)], [T, N(5.1)]], glass); cap(k, N(5.1), T, '#8a96a5');
    for (let i = 0; i < 4; i++) k.at(0, 0, 0, i * Math.PI / 2, () => { k.box(0, T, 2.46, 4.3, 1.5, 0.12, '#a8c3d8'); SHINE(k, 1.3, () => k.box(0, T + 1.5, 2.46, 4.34, 0.09, 0.16, '#e6f6ff')); });
    /* the show of light on the two sides one sees */
    for (const [ry, c, g] of [[0, '#d8f3ff', 1.45], [Math.PI / 2, '#8fdcff', 1.4]]) { const l = h * 0.62, m = 2; for (let i = 0; i < m; i++) SHINE(k, g + (7 + i * 13) / 4096, () => k.at(0, 0, 0, ry, () => k.pane(PANE.sign, [0, T - 0.6 - l / m * (i + 0.5), 2.68 + 0.13 * (0.5 + i * 0.5)], [1.55, 0, 0], [0, l / m / 2 - 0.05, 0], c))); }
    for (const [x, z] of [[2.28, 2.28], [-2.28, 2.28], [2.28, -2.28]]) ray(k, [x * 1.02, y0 + 3.2, z * 1.02], [x * 0.99, T + 1.4, z * 0.99], 0.07, '#19e3ff', 1.1); SHINE(k, 1.2, () => k.cyl(0, T + 0.02, 0, 1.6, 1.9, 0.8, 4, '#9fe6ff', { ry: Math.PI / 4 })); k.mark(0, T + 1, 0, '#9fe6ff', 1.4);
  } },
  /* Bank of China: a square cut along its diagonals into four prisms, each ends at a height of its own; white lines of light where the steel runs */
  /* Tomorrow Square: a shaft that turns by an eighth on its way up and ends in four claws round a ball of light */
  tomorrow: { w: 6.6, d: 6.6, h: 60, at: [-16, 24], build(k, H) {
    const y0 = podium(k, 6.6, 6.6, '#9fb0bf', '#e6f6ff'), Y = (t) => y0 + (H - y0) * t, A = square(4.9), B = turned(square(3.9), Math.PI / 4), g = '#4a6f8c'; walls(k, PANE.tower, [[y0, A], [Y(0.52), A]], g); cap(k, A, Y(0.52), '#8fa3b4'); walls(k, PANE.tower, [[Y(0.5), B], [Y(0.86), B]], shadeHex(g, 1.12)); cap(k, B, Y(0.86), '#7d92a4');
    for (const [x, z] of B) { k.beam([x, Y(0.84), z], [x * 0.62, Y(0.93), z * 0.62], 0.62, '#c3ced8'); k.beam([x * 0.62, Y(0.93), z * 0.62], [x * 0.16, Y(1), z * 0.16], 0.4, '#dfe6ec'); ray(k, [x * 1.03, Y(0.52), z * 1.03], [x * 1.03, Y(0.86), z * 1.03], 0.1, '#bfe9ff', 1.3); } SHINE(k, 1.7, () => k.ball(0, Y(0.92), 0, 0.85, '#fff0c0', { detail: 1 })); band(k, A, Y(0.52) - 0.2, 0.16, '#bfe9ff', 1.3); for (const p of A) ray(k, [p[0] * 1.01, y0, p[1] * 1.01], [p[0] * 1.01, Y(0.52), p[1] * 1.01], 0.08, '#7fc8ff', 1.1); k.mark(0, Y(0.92), 0, '#ffe2a0', 1.4);
  } },
  /* Aurora: a slab of golden glass at the river, its whole front one picture */
  aurora: { w: 7.6, d: 4.6, h: 46, at: [-14, -18], build(k, H) {
    const y0 = podium(k, 7.6, 4.6, '#c9b88a', '#ffb01f'), Y = (t) => y0 + (H - y0) * t, P = [...Array.from({ length: 7 }, (_, i) => { const u = i / 6 * 2 - 1; return [u * 3.2, 1.1 + 0.65 * (1 - u * u)]; }), [3.2, -1.5], [-3.2, -1.5]], Q = P.map(([x, z]) => [x * 0.86, z * 0.86]); walls(k, PANE.tower, [[y0, P], [Y(0.92), P]], '#a8803a'); cap(k, P, Y(0.92), '#c9b88a'); walls(k, PANE.tower, [[Y(0.92), Q], [Y(1), Q]], '#c29a4a'); cap(k, Q, Y(1), '#d8c48a');
    SHINE(k, 0.95 + 21 / 4096, () => k.pane(PANE.screen, [0, Y(0.56), 1.8], [1.9, 0, 0], [0, (H - y0) * 0.27, 0], '#ffb01f')); band(k, P, Y(0.92) - 0.16, 0.2, '#ffd27a', 1.5); band(k, Q, Y(1) - 0.14, 0.16, '#ffd27a', 1.5); for (const e of [-1, 1]) ray(k, [e * 3.23, y0, 1.12], [e * 3.23, Y(0.92), 1.12], 0.1, '#ffcf6a', 1.3); mast(k, 0, Y(1), 0, 2.4);
  } },
  /* Bund Center: a white tower under a crown like a lotus */
  lotus: { w: 6.4, d: 6.4, h: 48, at: [84, 6], build(k, H) {
    const y0 = podium(k, 6.4, 6.4, '#e4ddcf', '#ffd98a'), T = y0 + floors(H - y0 - 3.4), P = cutSquare(4.9, 4.9, 1.2), n = 12; walls(k, PANE.tower, [[y0, P], [T, P]], '#a9b7c0'); cap(k, P, T, '#dcd6c6'); band(k, P, T - 0.2, 0.2, '#ffd98a', 1.4); k.cyl(0, T, 0, 1.7, 2.1, 0.9, 12, '#e9e2d0'); SHINE(k, 1.4, () => k.cyl(0, T + 0.9, 0, 1.2, 1.65, 0.7, 12, '#ffd98a'));
    for (let i = 0; i < n; i++) { const p = (r, y, o) => { const a = (i + 0.5 + o) / n * TAU; return [Math.sin(a) * r, T + y, Math.cos(a) * r]; }, a = p(2.05, 0.1, -0.46), b = p(2.05, 0.1, 0.46), c = p(3.0, 2.3, 0.4), d = p(3.0, 2.3, -0.4), e = p(3.15, 3.4, 0); for (const f of [0, 1]) SHINE(k, f ? 0.9 : 0.55, () => k.raw(f ? [...a, ...c, ...b, ...a, ...d, ...c, ...d, ...e, ...c] : [...a, ...b, ...c, ...a, ...c, ...d, ...d, ...c, ...e], f ? '#ffe3a6' : '#f1ead8')); ray(k, d, e, 0.07, '#ffd98a', 1.5); ray(k, c, e, 0.07, '#ffd98a', 1.5); } k.mark(0, T + 2, 0, '#ffd98a', 1.6);
  } },
  /* The Center: a star, ribbons of colour from violet to pink, a stepped point */
  star: { w: 6.6, d: 6.6, h: 50, at: [-36, -20], build(k, H) {
    const y0 = podium(k, 6.6, 6.6, '#8f93b8', '#ff2f8e'), h = floors(H - y0 - 3), T = y0 + h, P = Array.from({ length: 16 }, (_, i) => { const a = i / 16 * TAU, r = i % 2 ? 2.28 : 2.95; return [Math.sin(a) * r, Math.cos(a) * r]; }); walls(k, PANE.tower, [[y0, P], [T, P]], '#33407e'); cap(k, P, T, '#7a80b4');
    const n = Math.round(h / STOREY / 2); for (let i = 1; i <= n; i++) { const t = i / n; band(k, P, y0 + i * STOREY * 2 - 0.1, 0.13 + 0.1 * t, t < 0.5 ? blend('#3b6bff', '#a03bff', t * 2) : blend('#a03bff', '#ff4fc3', t * 2 - 1), 0.75 + 0.7 * t, 0.04); }
    let y = T; for (const [s, l] of [[0.78, 0.9], [0.56, 0.8], [0.34, 0.8]]) { const q = scaled(P, s); walls(k, PANE.tower, [[y, q], [y + l, scaled(P, s * 0.92)]], '#7a5ac8'); cap(k, scaled(P, s * 0.92), y + l, '#a08ae0'); band(k, scaled(P, s * 0.92), y + l - 0.14, 0.16, '#ff6fd0', 1.6); y += l; } mast(k, 0, y, 0, 4.4, 0.16); SHINE(k, 1.7, () => k.cyl(0, y, 0, 0.16, 0.42, 1.3, 8, '#ff8fdc')); k.mark(0, y, 0, '#d07bff', 1.6);
  } },
  /* Central Plaza: three sides with cut corners, bands of gold and silver, a golden pyramid, and the clock of lights on its mast */
  plaza: { w: 7, d: 6.4, h: 62, at: [-34, 28], build(k, H) {
    const y0 = podium(k, 7, 6.4, '#c9b48c', '#ffd36a'), h = floors(H - y0 - 4), T = y0 + h, P = [[-2.2, 2.4], [2.2, 2.4], [2.95, 1.2], [0.8, -2.6], [-0.8, -2.6], [-2.95, 1.2]], gold = '#ffcf6a'; walls(k, PANE.tower, [[y0, P], [T, P]], (e) => e % 2 ? '#7a6238' : '#3c4a5e');
    for (const [i, [x, z]] of P.entries()) { ray(k, [x * 1.012, y0, z * 1.012], [x * 1.012, T, z * 1.012], 0.12, gold, 1.5); const [u, v] = P[(i + 1) % 6]; if (i % 2 === 0) for (const t of [1 / 3, 2 / 3]) ray(k, [(x + (u - x) * t) * 1.012, y0 + h * 0.12, (z + (v - z) * t) * 1.012], [(x + (u - x) * t) * 1.012, T, (z + (v - z) * t) * 1.012], 0.06, '#ffb84a', 1.1); } band(k, P, T - 0.2, 0.2, gold, 1.5); cap(k, P, T, '#d9c28c'); const Q = scaled(P, 0.72), y1 = T + 1.17; walls(k, PANE.tower, [[T, scaled(P, 0.8)], [y1, scaled(P, 0.8)]], '#d0b476'); band(k, scaled(P, 0.8), y1 - 0.12, 0.14, gold, 1.5);
    SHINE(k, 0.9, () => { for (let i = 0; i < 6; i++) { const a = Q[i], b = Q[(i + 1) % 6]; k.raw([a[0] * 1.1, y1, a[1] * 1.1, b[0] * 1.1, y1, b[1] * 1.1, 0, y1 + 2.8, -0.1], i % 2 ? '#ffe09a' : '#f2b84a'); } }); [['#ff4a3a', 0], ['#ffb01f', 0.55], ['#ff2f8e', 1.1], ['#19e3ff', 1.65]].forEach(([c, u]) => SHINE(k, 1.7, () => k.cyl(0, y1 + 2.7 + u, -0.1, 0.17, 0.17, 0.46, 8, c))); mast(k, 0, y1 + 4.9, -0.1, 2.6); k.mark(0, y1 + 2, 0, '#ffd36a', 1.5);
  } },
  /* A tower that turns by a quarter on its way up, a rail of light on two of its edges, gardens in the sky */
  twist: { w: 6.4, d: 6.4, h: 48, at: [75, -36], build(k, H) {
    const y0 = podium(k, 6.4, 6.4, '#aab4c0', '#19e3ff'), n = 11, h = floors((H - y0) / n), R = (i) => turned(cutSquare(4.7 - 0.09 * i, 4.7 - 0.09 * i, 0.7), i / n * Math.PI * 0.5), rings = Array.from({ length: n + 1 }, (_, i) => [y0 + h * i, R(i)]), T = y0 + h * n;
    walls(k, PANE.tower, rings, (e) => e % 2 ? '#4f8494' : '#215c6c'); cap(k, R(n), T, '#7f97a0'); for (let i = 0; i < n; i++) for (const e of [0, 4]) for (const c of [e, e + 1]) ray(k, [R(i)[c][0] * 1.01, y0 + h * i, R(i)[c][1] * 1.01], [R(i + 1)[c][0] * 1.01, y0 + h * (i + 1), R(i + 1)[c][1] * 1.01], 0.1, e ? '#19e3ff' : '#19b4ff', 1.3);
    band(k, R(n), T - 0.02, 0.5, '#c9fff2', 1.2, 0); k.wave(0.015, () => { for (const [x, z] of ngon(6, 1.2)) k.ball(x, T + 0.4, z, 0.42, '#5fae55', { detail: 0 }); }); k.box(0, T, 0, 1.1, 1.3, 1.1, '#dfe8ec'); mast(k, 0, T + 1.3, 0, 2.6); k.mark(0, T, 0, '#7fffe0', 1.2);
  } },
  /* A bud of curved glass, ribs of light that open like petals */
  bud: { w: 6.8, d: 6.8, h: 42, at: [75, 20], build(k, H) {
    const y0 = podium(k, 6.8, 6.8, '#d7dde3', '#ff7fd0'), m = 9, n = 12, r = (t) => 2.35 + 0.75 * Math.sin(Math.PI * Math.min(1, t * 0.9 + 0.12)) - 1.5 * Math.max(0, t - 0.72) ** 1.3 * 2.2, L = H - y0, R = (i) => ngon(n, r(i / m), 0.12 * i, r(i / m) * 0.94), rings = Array.from({ length: m + 1 }, (_, i) => [y0 + L * i / m, R(i)]);
    walls(k, PANE.tower, rings, (e, i) => blend('#2c5f86', '#c8a0d0', (Math.sin(e / n * TAU) + 1) * 0.3 + i / m * 0.3)); cap(k, R(m), H, '#b9c6d2'); for (let e = 0; e < n; e += 2) for (let i = 0; i < m; i++) { const A = R(i)[e], B = R(i + 1)[e], y = y0 + L * i / m; ray(k, [A[0] * 1.012, y, A[1] * 1.012], [B[0] * 1.012, y + L / m, B[1] * 1.012], 0.08, blend('#ff5fc0', '#8fe6ff', i / m), 1.2); }
    band(k, R(m), H - 0.1, 0.3, '#ffe3f6', 1.6); for (const i of [3, 6]) band(k, R(i), rings[i][0] - 0.1, 0.22, '#ffd9ef', 1); k.mark(0, H, 0, '#ff9fe0', 1.2);
  } },
  /* The round tower with the restaurant that turns */
  round: { w: 6.2, d: 6.2, h: 36, at: [-34, 10], build(k, H) {
    const y0 = podium(k, 6.2, 6.2, '#d8d2c4', '#ffb01f'), h = floors(H - y0 - 2.4), T = y0 + h, n = 14, P = ngon(n, 2.55), Q = ngon(n, 2.85); walls(k, PANE.tower, [[y0, P], [T, P]], '#d6cdbd'); for (const [x, z] of ngon(n, 2.58)) k.beam([x, y0, z], [x, T, z], 0.13, '#efe8da');
    walls(k, PANE.tower, [[T, P], [T + 0.35, Q], [T + 0.35 + STOREY, Q]], '#8fa6b8'); cap(k, Q, T + 0.35 + STOREY, '#e4ddcf'); band(k, Q, T + 0.12, 0.2, '#ffb01f', 1.5, 0.06); band(k, Q, T + STOREY + 0.3, 0.14, '#ff5f3a', 1.5, 0.05); const t = T + 0.35 + STOREY; k.cyl(0, t, 0, 1.7, 1.9, 0.8, n, '#cfc6b4'); SHINE(k, 1.3, () => k.cyl(0, t + 0.8, 0, 1.72, 1.72, 0.12, n, '#ffcf6a')); mast(k, 0, t + 0.9, 0, 2.2); k.mark(0, t, 0, '#ffb54a', 1.2);
  } },
  /* Slabs of different height hung from steel trusses */
  hanger: { w: 7.6, d: 5.8, h: 26, at: [-22, 30], build(k, H) {
    const st = '#c9d2db', y0 = 2.6; k.box(0, 0, 0, 7.4, 0.2, 5.6, '#a9afb8'); for (const x of [-2.7, 2.7]) for (const z of [-2, 0, 2]) { k.cyl(x, 0.2, z, 0.2, 0.22, 2.4, 7, st); } k.lit(0.14, () => k.box(0, 0.22, 0, 4.4, 0.03, 4.4, '#ffe3b0')); k.lit(-0.2, () => k.box(0, 2.5, 0, 6.4, 0.1, 5, '#dff0f8')); for (const x of [-1.9, 1.9]) { k.box(x, 0.2, 2.3, 0.9, 0.4, 0.5, '#8a7a52'); k.ball(x, 0.95, 2.4, 0.36, '#9a8a5a', { detail: 0, sy: 0.9 }); k.ball(x, 1.25, 2.6, 0.24, '#9a8a5a', { detail: 0 }); }      // open below, between two lions
    [[-1.75, 0.78, 1.6], [0, 1, 0], [1.75, 0.66, -1.6]].forEach(([z, t, _], i) => { const h = floors((H - y0) * t); k.at(0, 0, -z, 0, () => { walls(k, PANE.tower, [[y0, square(5.6, 1.7)], [y0 + h, square(5.6, 1.7)]], '#8b9dab'); cap(k, square(5.6, 1.7), y0 + h, st); k.box(0, y0 + h, 0, 2, 0.7, 1, '#9aa5b0'); if (i === 1) for (const x of [-1.8, 1.8]) { k.box(x, y0 + h, 0, 0.3, 1.1, 0.3, st); k.beam([x - 0.9, y0 + h + 0.8, 0], [x + 0.9, y0 + h + 1.4, 0], 0.12, st); } }); });
    const z = 1.75 + 0.92, top = y0 + floors((H - y0) * 0.66); for (const f of [z]) { for (const x of [-2.85, 2.85, 0]) k.box(x, 0.2, f, 0.24, top - 0.2, 0.2, st); for (let y = y0 + 2.4; y < top + 0.1; y += 3.12) { for (const e of [-1, 1]) { ray(k, [e * 2.85, y, f + 0.08], [e * 1.42, y - 1.05, f + 0.08], 0.13, '#ff3b30', 1.2); ray(k, [e * 1.42, y - 1.05, f + 0.08], [0, y, f + 0.08], 0.13, '#ff3b30', 1.2); } k.box(0, y - 0.02, f, 5.9, 0.12, 0.16, st); } } band(k, square(5.6, 5.4), top + 0.02, 0.14, '#ffffff', 1.2, 0.05); neon(k, 0, 2.0, z + 0.14, 4.6, 0.6, '#ff3b30'); k.mark(0, 1.6, 2, '#ffe3b0', 1.2);
  } },
  /* Twins with bays that climb round them */
  twins: { w: 9.4, d: 5.6, h: 38, at: [-14, -50], build(k, H) {
    const y0 = podium(k, 9.4, 5.6, '#8fa0ae', '#19e3ff'); [[-2.35, 1], [2.35, 0.84]].forEach(([x, t], j) => k.at(x, 0, 0, 0, () => { const h = floors((H - y0) * t), P = cutSquare(3.1, 3.1, 0.95), T = y0 + h, m = floors(2.8), glass = j ? '#1f5566' : '#2a4a78'; walls(k, PANE.tower, [[y0, P], [T, P]], glass); cap(k, P, T, '#7f909c');
      for (let i = 0; y0 + 1.4 + i * m * 0.92 + m < T - 0.4; i++) k.at(0, y0 + 1.4 + i * m * 0.92, 0, (i % 4) * Math.PI / 2 + Math.PI / 4 * 0, () => { for (const e of [0, 1]) k.at(0, 0, 0, e * Math.PI, () => { walls(k, PANE.tower, [[0, square(1.5, 0.8).map(([a, b]) => [a, b + 1.62])], [m, square(1.5, 0.8).map(([a, b]) => [a, b + 1.62])]], shadeHex(glass, 1.15)); cap(k, square(1.56, 0.86).map(([a, b]) => [a, b + 1.62]), m, '#d2dde4'); SHINE(k, 1.2, () => k.box(0, 0, 1.64, 1.54, 0.08, 0.84, j ? '#19e3ff' : '#19e3ff')); }); });
      band(k, P, T - 0.12, 0.16, j ? '#19e3ff' : '#19e3ff', 1.5); k.cyl(0, T, 0, 0.9, 1.1, 0.6, 8, '#c4d0d8'); mast(k, 0, T + 0.6, 0, 1.9); }));
    SHINE(k, 0.2, () => k.box(0, y0 + 5.6, 0, 2.2, 0.7, 1, '#a8d8e8')); k.box(0, y0 + 6.3, 0, 2.4, 0.1, 1.2, '#dfe6ec'); k.box(0, y0 + 5.5, 0, 2.4, 0.1, 1.2, '#dfe6ec'); k.mark(0, y0 + 6, 0.6, '#9fe6ff', 1);
  } },
  /* A gate for the wind: one house with a hole in it, as they are built between the hill and the sea so that the dragons can pass; terraces with trees */
  gate: { w: 9, d: 5.4, h: 34, at: [91, 24], build(k, H) {
    const y0 = podium(k, 9, 5.4, '#cfc8bd', '#ff8a3a'), h = floors(H - y0), T = y0 + h, a = y0 + floors(h * 0.42), b = y0 + floors(h * 0.72), P = (w, x) => square(w, 3.4).map(([u, v]) => [u + x, v]), W = [[-4, 1.7], [-1.3, 1.7], [1.3, 1.7], [4, 1.7], [4, -1.7], [1.3, -1.7], [-1.3, -1.7], [-4, -1.7]], c = '#b9b3a8'; walls(k, PANE.flats, [[y0, W], [a, W]], c); walls(k, PANE.flats, [[a, P(2.7, -2.65)], [b, P(2.7, -2.65)]], c); walls(k, PANE.flats, [[a, P(2.7, 2.65)], [b, P(2.7, 2.65)]], c); walls(k, PANE.flats, [[b, W], [T, W]], c);
    cap(k, P(8, 0), T, '#b9b2a5'); k.slab([[-1.3, -1.7], [1.3, -1.7], [1.3, 1.7], [-1.3, 1.7]], a, 0.06, '#79c25f'); k.wave(0.02, () => { for (const [x, z] of [[-0.8, 0.9], [0.7, 1], [0, -0.6]]) { k.cyl(x, a, z, 0.05, 0.07, 0.6, 5, '#6d5647'); k.ball(x, a + 0.95, z, 0.52, '#5fae55', { detail: 0 }); } }); k.box(0, b - 0.08, 0, 2.62, 0.08, 3.42, '#efe8da'); SHINE(k, 1.5, () => { for (const z of [-1.72, 1.72]) { k.box(0, b - 0.16, z, 2.6, 0.1, 0.06, '#ff8a3a'); for (const e of [-1.28, 1.28]) k.box(e, a, z, 0.08, b - a, 0.06, '#ff8a3a'); } });
    for (const x of [-2.6, 0, 2.6]) { k.box(x, T, -0.2, 1.7, 0.9, 1.6, '#e6dfd2'); k.hip(x, T + 0.9, -0.2, 1.9, 0.6, 1.8, '#2f9e8c'); SHINE(k, 1.2, () => k.box(x, T + 0.8, -0.2, 1.96, 0.08, 1.86, '#7fffe0')); } k.mark(0, (a + b) / 2, 1.8, '#ff9a4a', 1.2);
  } }
};
