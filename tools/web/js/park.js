/* The park of Rome: a pond with soft banks instead of a basin, a small round temple on its shore, a gravel walk that winds round it and
   out to the streets, and trees in groups. px, pz = its middle. The ground is one net of triangles: rings from the shore to the edge of
   the lawn (PARK_RINGS), and columns that bend as they run outwards. Nobody walks here, so nothing depends on where things stand;
   to change only the park, see "Only the park" in PORTING.md. */
const PARK_RINGS = [0, 0.05, 0.13, 0.2, 0.28, 0.4, 0.53, 0.66, 0.79, 0.9, 1], PARK_WATER = 0.13;
function romePark(k, px, pz) {
  const PI2 = Math.PI * 2, n = 72, r = k.rand, ao = k.ao, jt = k.jitter, still = -0.02;      // -0.02: calm water, see `wet` in shaders/lowpoly.gdshaderinc
  const shore = (a) => { const q = 1 + 0.15 * Math.sin(2 * a + 0.5) + 0.1 * Math.sin(3 * a + 2.4) + 0.035 * Math.sin(5 * a + 1); return [0.7 + Math.cos(a) * 5 * q, 0.7 + Math.sin(a) * 3.35 * q]; };
  const edge = (a) => { const q = 0.97 + 0.04 * Math.sin(a * 3 + 0.5) + 0.025 * Math.sin(a * 5 + 1); return [Math.cos(a) * 11.4 * q, Math.sin(a) * 9.1 * q]; };
  /* a place in the park: a = which way from the pond, t = 0 at the water, 1 at the edge of the lawn */
  const spot = (a, t) => { const [x0, z0] = shore(a), [x1, z1] = edge(a + 0.3 * t * t * Math.sin(a * 2 + 1.2)); return [x0 + (x1 - x0) * t, z0 + (z1 - z0) * t]; };
  const mound = (a, t) => { const up = Math.min(1, t / 0.13), out = Math.min(1, (1 - t) / 0.45); return 0.02 + (t < 0.05 ? 0.02 : 0) + (0.24 * up * up * (3 - 2 * up) + 0.2 * Math.max(0, Math.sin(a * 3 + 0.8) * Math.sin(t * Math.PI))) * out * (2 - out); };
  const P = (i, j) => { const a = i / n * PI2, t = PARK_RINGS[j], [x, z] = spot(a, t); return [px + x, mound(a, t), pz + z]; };
  /* ---- lawn, banks and walks ---- */
  const lawn = ['#7db045', '#82b64a', '#86bb49', '#8dc24c', '#95c853'], ways = [9, 33, 57];      // the columns that lead out to the streets
  k.ao = false; k.jitter = 0.018;
  for (let i = 0; i < n; i++) for (let j = 0; j < PARK_RINGS.length - 1; j++) {
    const walk = j === 3 || j > 3 && ways.includes(i), tone = Math.min(4, Math.floor((Math.sin(i * 0.31 + j * 0.8) + Math.sin(i * 0.13 - j * 1.1 + 2) + 2) * 1.05 + r() * 0.8));
    const c = walk ? (r() < 0.5 ? '#dcc79c' : '#d5bf92') : j === 0 ? (r() < 0.5 ? '#a08b66' : '#ac976f') : j === 1 ? ['#7a9a48', '#87a350', '#6f9444'][Math.floor(r() * 3)] : lawn[tone];
    const [A, B, D, E] = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)];
    if ((i + j) % 2 && !walk) k.quad(A, B, D, E, c); else k.quad(B, D, E, A, c);
  }
  /* ---- the water: deep and dark in the middle, clear and green over the sand at the shore; it neither glows nor glitters ---- */
  const deep = [['#3d7f7c', '#41847f'], ['#41827e'], ['#4f9187', '#54968b'], ['#659f8d', '#6ba491'], ['#86ae92', '#8cb397']], rings = [0, 0.3, 0.55, 0.76, 0.91, 1.03];
  k.jitter = 0; k.wave(still, () => { for (let i = 0; i < n; i += 2) for (let j = 0; j < 5; j++) {
    const W = (q, u) => { const a = q / n * PI2, [x, z] = shore(a), s = rings[u] * (u && u < 5 ? 1 + 0.05 * Math.sin((q % n) * 1.9 + u * 2.3) : 1); return [px + 0.7 + (x - 0.7) * s, PARK_WATER, pz + 0.7 + (z - 0.7) * s]; };
    k.quad(W(i, j), W(i + 2, j), W(i + 2, j + 1), W(i, j + 1), deep[j][j < 2 ? 0 : Math.floor(r() * 2)]);
  } });
  k.ao = ao; k.jitter = jt;
  /* fn at a place of the park, on its ground; or on the water, x and z from the middle of the pond */
  const put = (a, t, fn, ry = 0, s = 1) => { const [x, z] = spot(a, t); k.at(px + x, mound(a, t), pz + z, ry, fn, s); };
  const afloat = (x, z, fn, ry = 0) => k.at(px + 0.7 + x, PARK_WATER, pz + 0.7 + z, ry, fn);
  /* ---- water lilies, reeds, stones, two ducks ---- */
  for (const [cx, cz, m] of [[2.9, 1.1, 8], [-2.6, -0.9, 6], [0.4, -1.9, 4]]) for (let i = 0; i < m; i++) {
    const a = i * 2.4, d = 0.4 * Math.sqrt(i); afloat(cx + Math.cos(a) * d, cz + Math.sin(a) * d * 0.8, () => {
      const q = 0.17 + r() * 0.11, leaf = [[0, 0]]; for (let e = 0; e < 7; e++) leaf.push([Math.cos(e * 0.92) * q, Math.sin(e * 0.92) * q]); k.ao = false; k.slab(leaf, 0.035, 0, i % 2 ? '#5f9a49' : '#6fa852');
      if (i % 3 === 1) { k.ball(0, 0.09, 0, 0.09, i % 2 ? '#f6d3df' : '#fdf6ee', { detail: 0, sy: 0.8 }); k.ball(0, 0.14, 0, 0.035, '#f0c64a', { detail: 0 }); } k.ao = ao;
    }, r() * 6);
  }
  for (const [a, m] of [[0.25, 12], [0.42, 9], [2.35, 12], [2.55, 8], [3.35, 9], [5.35, 12], [5.6, 8]]) put(a, 0.015, () => k.wave(0.09, () => { for (let i = 0; i < m; i++) {
    const x = (r() - 0.5) * 1.1, z = (r() - 0.5) * 0.7, h = 0.55 + r() * 0.55; k.cyl(x, 0, z, 0.005, 0.045, h, 3, ['#7c9a44', '#8fa94e', '#6a8b3f'][i % 3], { rx: (r() - 0.5) * 0.4, rz: (r() - 0.5) * 0.4 });
    if (i % 4 === 0) { k.cyl(x, 0, z, 0.012, 0.016, h + 0.12, 3, '#7c9a44'); k.cyl(x, h + 0.05, z, 0.04, 0.04, 0.22, 5, '#7a4d2e'); }
  } }));
  for (const [a, s] of [[0.1, 0.3], [0.62, 0.22], [1.3, 0.34], [1.37, 0.2], [2.15, 0.26], [2.8, 0.34], [2.9, 0.2], [3.7, 0.22], [4.9, 0.3], [5.05, 0.2], [5.9, 0.28]]) put(a, 0.02 + r() * 0.03, () => k.ball(0, 0, 0, s, r() < 0.5 ? '#a39c8c' : '#b5ad9a', { detail: 0, sy: 0.65, ry: r() * 6, sx: 1.25 }));
  for (const [x, z, ry, body, head] of [[1.2, 0.35, 0.7, '#8d7a62', '#2f6b4d'], [0.45, 0.8, 1.1, '#b39a78', '#9a8060']]) afloat(x, z, () => { k.ball(0, 0.07, 0, 0.2, body, { sx: 0.7, sy: 0.6 }); k.ball(0, 0.25, 0.17, 0.085, head, { detail: 0 }); k.box(0, 0.21, 0.27, 0.06, 0.03, 0.1, '#e0a030'); }, ry);
  /* ---- the temple stands on the shore, among cypresses ---- */
  put(4.12, 0.1, () => { k.cyl(0, -0.1, 0, 1.75, 1.9, 0.28, 12, C.travDark); k.cyl(0, 0.18, 0, 1.55, 1.6, 0.14, 12, C.travLight); k.at(0, -0.14, 0, 0.3, () => ROME_THEME.pavilion(k)); }, 0, 0.92);
  for (const [a, t, s] of [[3.78, 0.42, 0.95], [4.02, 0.5, 1.15], [4.5, 0.47, 1.05]]) put(a, t, () => k.cypress(0, 0, s, 0));
  /* ---- trees in groups, and glades between them ---- */
  const oak = ([a, b, d]) => { k.cyl(0, -0.05, 0, 0.13, 0.24, 1.5, 6, C.wood); k.cyl(0.1, 1, 0, 0.06, 0.1, 0.9, 5, C.wood, { rz: -0.6 }); k.wave(0.03, () => { k.ball(0, 2.15, 0, 1.1, a); k.ball(0.75, 1.85, 0.35, 0.78, b); k.ball(-0.7, 1.95, -0.25, 0.82, b); k.ball(0.1, 1.8, -0.75, 0.7, b); k.ball(-0.15, 2.7, 0.1, 0.72, d); }); };
  const willow = () => { k.cyl(0, -0.05, 0, 0.15, 0.26, 1.7, 6, C.wood, { rz: 0.12 }); k.wave(0.04, () => { k.ball(-0.1, 2.35, 0, 1.0, '#a3c566', { sy: 0.6 }); for (let i = 0; i < 9; i++) { const a = i / 9 * PI2, q = 0.85 + 0.12 * (i % 2); k.ball(-0.1 + Math.cos(a) * q, 1.62 - 0.14 * (i % 3), Math.sin(a) * q, 0.4, ['#a9ca6b', '#93b957', '#9dc261'][i % 3], { sy: 1.9 }); } }); };
  const greens = [['#62a845', '#4f9440', '#79ba52'], ['#74ad45', '#5f9a3f', '#8cbf55'], ['#5a9e4a', '#478a44', '#6fb058']];
  for (const [a, t, s] of [[4.95, 0.62, 1.05], [5.2, 0.84, 0.88], [2.9, 0.68, 1.08], [3.12, 0.88, 0.85], [1.72, 0.84, 0.92]]) put(a, t, () => k.umbrellaPine(0, 0, s, 0));
  [[5.75, 0.66, 0.95], [6.05, 0.86, 0.8], [3.5, 0.8, 0.95], [2.3, 0.82, 0.85], [0.5, 0.8, 0.9], [4.35, 0.84, 0.85]].forEach(([a, t, s], i) => put(a, t, () => oak(greens[i % 3]), r() * 6, s));
  put(2.68, 0.33, willow, 0.5, 0.95);
  /* ---- shrubs along the edge, oleander, and flowers in the grass ---- */
  [[0.15, 0.93, 1.1], [0.95, 0.92, 0.9], [1.4, 0.93, 1], [2.05, 0.92, 0.9], [2.62, 0.93, 1.1], [3.3, 0.94, 0.9], [3.95, 0.92, 1.1], [4.65, 0.93, 1], [5.45, 0.93, 1.1], [5.95, 0.6, 0.7], [3.62, 0.33, 0.75], [4.62, 0.33, 0.7]].forEach(([a, t, s], i) => put(a, t, () => k.bush(0, 0, s, -0.05, i % 4 === 1 ? '#e58aa8' : i % 4 === 3 ? '#5b9443' : null)));
  const petals = ['#fff6e6', '#f2c14e', '#e98fb0', '#b79be0'];
  [[0.75, 0.55], [1.15, 0.5], [2.0, 0.55], [3.25, 0.5], [5.45, 0.6], [6.15, 0.45], [1.5, 0.62]].forEach(([a, t], g) => { for (let i = 0; i < 9; i++) put(a + (r() - 0.5) * 0.24, t + (r() - 0.5) * 0.16, () => k.wave(0.06, () => { k.ball(0, 0.16 + r() * 0.06, 0, 0.075, petals[(g + (i % 3 ? 0 : 1)) % 4], { detail: 0 }); k.cyl(0, 0, 0, 0.01, 0.07, 0.2, 3, '#6b9a3f'); })); });
  /* ---- benches beside the walk, looking at the water ---- */
  for (const a of [0.78, 1.85, 5.2]) { const [x0, z0] = spot(a, 0), [x1, z1] = spot(a, 0.33); put(a, 0.33, () => k.bench(0, 0, 0, 0.02), Math.atan2(x0 - x1, z0 - z1)); }
  parkLights(k, put, afloat);
}

/* After dark: lamps along the walk, a fire bowl in the temple, small spots at the foot of the trees, candles on the water, fairy lights in
   the willow and fireflies. A mark smaller than 0.2 is a firefly, which drifts about (shaders/halo.gdshader). The light
   reaches less far than that of a street lamp, so that it stays dark between the lamps. */
function parkLights(k, put, afloat) {
  const PI2 = Math.PI * 2, r = k.rand, warm = '#ffb55e';
  for (const [a, t] of [[0.36, 0.34], [1.36, 0.34], [2.3, 0.34], [3.36, 0.34], [4.78, 0.34], [5.62, 0.34]]) put(a, t, () => {
    k.cyl(0, -0.05, 0, 0.07, 0.17, 0.35, 6, C.iron); k.cyl(0, 0, 0, 0.04, 0.06, 2, 6, C.iron); k.cyl(0, 2, 0, 0.17, 0.05, 0.1, 6, C.iron);
    k.lit(0.8, () => k.cyl(0, 2.1, 0, 0.19, 0.13, 0.34, 6, '#ffe9a3')); k.cyl(0, 2.44, 0, 0.03, 0.26, 0.2, 6, C.iron); k.mark(0, 2.25, 0, warm, 0.7, 4);
  });
  /* the temple: a bronze bowl with a fire, seen between the columns */
  put(4.12, 0.1, () => {
    k.cyl(0, 0.3, 0, 0.12, 0.26, 0.6, 6, C.bronze); k.cyl(0, 0.88, 0, 0.42, 0.16, 0.24, 8, C.bronze);
    k.wave(0.04, () => { k.lit(0.9, () => k.cyl(0, 1.08, 0, 0.02, 0.27, 0.62, 5, '#ff9a3c')); k.lit(1.1, () => k.cyl(0.05, 1.08, 0.12, 0.01, 0.16, 0.4, 5, '#ffe08a')); });
    k.mark(0, 1.4, 0, '#ff9a4a', 1.05, 3.6);
  }, 0, 0.92);
  /* spots in the grass: cool ones at the cypresses, warm ones at the big trees */
  for (const [a, t, c] of [[3.8, 0.31, '#8fd0b8'], [4.52, 0.35, '#8fd0b8'], [5.06, 0.56, '#ffd08a'], [2.98, 0.58, '#ffd08a'], [1.78, 0.7, '#ffd08a'], [0.56, 0.64, '#ffd08a'], [5.84, 0.52, '#ffd08a']])
    put(a, t, () => { k.cyl(0, -0.05, 0, 0.13, 0.15, 0.2, 6, C.iron); k.lit(0.7, () => k.cyl(0, 0.15, 0, 0.1, 0.1, 0.03, 6, c)); k.mark(0, 0.3, 0, c, 0.4, 2.6); });
  /* candles in paper cups drift on the pond */
  for (const [x, z] of [[-1.5, 0.9], [-3.1, 0.8], [2.4, -0.7], [3.9, 0], [-0.8, -0.7], [2, 2.1], [0, 2.2]]) afloat(x, z, () => {
    k.cyl(0, 0, 0, 0.19, 0.16, 0.04, 7, '#8a6a44'); k.lit(-1.9, () => k.cyl(0, 0.04, 0, 0.13, 0.1, 0.21, 7, '#ffd9a0')); k.mark(0, 0.2, 0, '#ff9f4a', 0.36, 1.7);
  }, r() * 6);
  /* fairy lights in the willow */
  put(2.68, 0.33, () => k.wave(0.04, () => k.lit(-3, () => { for (let i = 0; i < 27; i++) {
    const a = i / 9 * PI2 + 0.2 * (i % 3), y = 2.35 - 0.42 * Math.floor(i / 9) - 0.12 * (i % 3); k.ball(-0.1 + Math.cos(a) * 1.42, y, Math.sin(a) * 1.42, 0.05, '#ffe2a0', { detail: 0 });
  } })), 0.5, 0.95);
  for (const [a, t, y] of [[0.2, 0.1, 0.9], [0.55, 0.5, 1.1], [1.05, 0.62, 0.8], [1.2, 0.3, 1.2], [1.95, 0.55, 0.9], [2.45, 0.12, 1], [2.75, 0.7, 1.3], [3.25, 0.5, 0.8], [3.5, 0.12, 1.1], [4.75, 0.6, 1], [5.35, 0.08, 0.9], [5.4, 0.55, 1.2], [5.95, 0.4, 0.8], [6.15, 0.6, 1.1]])
    put(a, t, () => k.mark(0, y, 0, '#c8f06a', 0.14, 0));
}
