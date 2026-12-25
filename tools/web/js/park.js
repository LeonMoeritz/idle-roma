/* Parks with a pond with soft banks instead of a basin, a gravel walk that winds round it and out to the streets, and trees in groups:
   the one of Rome with a small round temple on the shore, the one of Paris after the Buttes-Chaumont. px, pz = the middle.
   The ground (parkGround) is one net of triangles: rings from the shore to the edge of the lawn (PARK_RINGS), and columns that bend as
   they run outwards. Nobody walks here, so nothing depends on where things stand; to change only a park, see "Only the park" in PORTING.md. */
const PARK_RINGS = [0, 0.05, 0.13, 0.2, 0.28, 0.4, 0.53, 0.66, 0.79, 0.9, 1], PARK_WATER = 0.13;
/* Lawn, walks, banks and water. shore(a), edge(a) = where the water and the lawn end in the direction a; mid = the middle of the pond;
   ways = the columns that lead out to the streets; hills(a, t) = how much higher than the banks; y = how high the ground of the town lies here.
   Gives back put(), which runs fn at a place of the park, and afloat(), the same on the water. */
function parkGround(k, px, pz, { shore, edge, mid, ways, hills, y = 0 }) {
  const PI2 = Math.PI * 2, n = 72, r = k.rand, ao = k.ao, jt = k.jitter, still = -0.02, [mx, mz] = mid, water = PARK_WATER + y;      // -0.02: calm water, see `wet` in shaders/lowpoly.gdshaderinc
  /* a place in the park: a = which way from the pond, t = 0 at the water, 1 at the edge of the lawn */
  const spot = (a, t) => { const [x0, z0] = shore(a), [x1, z1] = edge(a + 0.3 * t * t * Math.sin(a * 2 + 1.2)); return [x0 + (x1 - x0) * t, z0 + (z1 - z0) * t]; };
  const mound = (a, t) => { const up = Math.min(1, t / 0.13), out = Math.min(1, (1 - t) / 0.45); return 0.02 + (t < 0.05 ? 0.02 : 0) + (0.24 * up * up * (3 - 2 * up) + hills(a, t)) * out * (2 - out) + y; };
  const P = (i, j) => { const a = i / n * PI2, t = PARK_RINGS[j], [x, z] = spot(a, t); return [px + x, mound(a, t), pz + z]; };
  /* ---- lawn, banks and walks ---- */
  const lawn = ['#7db045', '#82b64a', '#86bb49', '#8dc24c', '#95c853'];
  k.ao = false; k.jitter = 0.018;
  for (let i = 0; i < n; i++) for (let j = 0; j < PARK_RINGS.length - 1; j++) {
    const walk = j === 3 || j > 3 && ways.includes(i), tone = Math.min(4, Math.floor((Math.sin(i * 0.31 + j * 0.8) + Math.sin(i * 0.13 - j * 1.1 + 2) + 2) * 1.05 + r() * 0.8));
    const c = walk ? (r() < 0.5 ? '#dcc79c' : '#d5bf92') : j === 0 ? (r() < 0.5 ? '#a08b66' : '#ac976f') : j === 1 ? ['#7a9a48', '#87a350', '#6f9444'][Math.floor(r() * 3)] : lawn[tone];
    const [A, B, D, E] = [P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1)];
    if ((i + j) % 2 && !walk) k.quad(A, B, D, E, c); else k.quad(B, D, E, A, c);
  }
  k.rim = Array.from({ length: n }, (_, i) => { const p = P(i, PARK_RINGS.length - 1); return [p[0], p[2]]; });      // the edge of the lawn, for tools/park_swap.gd
  /* ---- the water: deep and dark in the middle, clear and green over the sand at the shore; it neither glows nor glitters ---- */
  const deep = [['#3d7f7c', '#41847f'], ['#41827e'], ['#4f9187', '#54968b'], ['#659f8d', '#6ba491'], ['#86ae92', '#8cb397']], rings = [0, 0.3, 0.55, 0.76, 0.91, 1.03];
  k.jitter = 0; k.wave(still, () => { for (let i = 0; i < n; i += 2) for (let j = 0; j < 5; j++) {
    const W = (q, u) => { const a = q / n * PI2, [x, z] = shore(a), s = rings[u] * (u && u < 5 ? 1 + 0.05 * Math.sin((q % n) * 1.9 + u * 2.3) : 1); return [px + mx + (x - mx) * s, water, pz + mz + (z - mz) * s]; };
    k.quad(W(i, j), W(i + 2, j), W(i + 2, j + 1), W(i, j + 1), deep[j][j < 2 ? 0 : Math.floor(r() * 2)]);
  } });
  k.ao = ao; k.jitter = jt;
  const put = (a, t, fn, ry = 0, s = 1) => { const [x, z] = spot(a, t); k.at(px + x, mound(a, t), pz + z, ry, fn, s); };
  const afloat = (x, z, fn, ry = 0) => k.at(px + mx + x, water, pz + mz + z, ry, fn);
  return { spot, put, afloat };
}

/* What grows and swims in both parks. Places are [a, t, ...] on land and [x, z, ...] on the water. */
function parkLife(k, { put, afloat }) {
  const PI2 = Math.PI * 2, r = k.rand, ao = k.ao;
  const lilies = (list) => { for (const [cx, cz, m] of list) for (let i = 0; i < m; i++) {
    const a = i * 2.4, d = 0.4 * Math.sqrt(i); afloat(cx + Math.cos(a) * d, cz + Math.sin(a) * d * 0.8, () => {
      const q = 0.17 + r() * 0.11, leaf = [[0, 0]]; for (let e = 0; e < 7; e++) leaf.push([Math.cos(e * 0.92) * q, Math.sin(e * 0.92) * q]); k.ao = false; k.slab(leaf, 0.035, 0, i % 2 ? '#5f9a49' : '#6fa852');
      if (i % 3 === 1) { k.ball(0, 0.09, 0, 0.09, i % 2 ? '#f6d3df' : '#fdf6ee', { detail: 0, sy: 0.8 }); k.ball(0, 0.14, 0, 0.035, '#f0c64a', { detail: 0 }); } k.ao = ao;
    }, r() * 6);
  } };
  const reeds = (list) => { for (const [a, m] of list) put(a, 0.015, () => k.wave(0.09, () => { for (let i = 0; i < m; i++) {
    const x = (r() - 0.5) * 1.1, z = (r() - 0.5) * 0.7, h = 0.55 + r() * 0.55; k.cyl(x, 0, z, 0.005, 0.045, h, 3, ['#7c9a44', '#8fa94e', '#6a8b3f'][i % 3], { rx: (r() - 0.5) * 0.4, rz: (r() - 0.5) * 0.4 });
    if (i % 4 === 0) { k.cyl(x, 0, z, 0.012, 0.016, h + 0.12, 3, '#7c9a44'); k.cyl(x, h + 0.05, z, 0.04, 0.04, 0.22, 5, '#7a4d2e'); }
  } })); };
  const stones = (list) => { for (const [a, s] of list) put(a, 0.02 + r() * 0.03, () => k.ball(0, 0, 0, s, r() < 0.5 ? '#a39c8c' : '#b5ad9a', { detail: 0, sy: 0.65, ry: r() * 6, sx: 1.25 })); };
  const ducks = (list) => { for (const [x, z, ry, body, head] of list) afloat(x, z, () => { k.ball(0, 0.07, 0, 0.2, body, { sx: 0.7, sy: 0.6 }); k.ball(0, 0.25, 0.17, 0.085, head, { detail: 0 }); k.box(0, 0.21, 0.27, 0.06, 0.03, 0.1, '#e0a030'); }, ry); };
  const oak = ([a, b, d]) => { k.cyl(0, -0.05, 0, 0.13, 0.24, 1.5, 6, C.wood); k.cyl(0.1, 1, 0, 0.06, 0.1, 0.9, 5, C.wood, { rz: -0.6 }); k.wave(0.03, () => { k.ball(0, 2.15, 0, 1.1, a); k.ball(0.75, 1.85, 0.35, 0.78, b); k.ball(-0.7, 1.95, -0.25, 0.82, b); k.ball(0.1, 1.8, -0.75, 0.7, b); k.ball(-0.15, 2.7, 0.1, 0.72, d); }); };
  const willow = () => { k.cyl(0, -0.05, 0, 0.15, 0.26, 1.7, 6, C.wood, { rz: 0.12 }); k.wave(0.04, () => { k.ball(-0.1, 2.35, 0, 1.0, '#a3c566', { sy: 0.6 }); for (let i = 0; i < 9; i++) { const a = i / 9 * PI2, q = 0.85 + 0.12 * (i % 2); k.ball(-0.1 + Math.cos(a) * q, 1.62 - 0.14 * (i % 3), Math.sin(a) * q, 0.4, ['#a9ca6b', '#93b957', '#9dc261'][i % 3], { sy: 1.9 }); } }); };
  const greens = [['#62a845', '#4f9440', '#79ba52'], ['#74ad45', '#5f9a3f', '#8cbf55'], ['#5a9e4a', '#478a44', '#6fb058']];
  const petals = ['#fff6e6', '#f2c14e', '#e98fb0', '#b79be0'];
  const flowers = (list) => list.forEach(([a, t], g) => { for (let i = 0; i < 9; i++) put(a + (r() - 0.5) * 0.24, t + (r() - 0.5) * 0.16, () => k.wave(0.06, () => { k.ball(0, 0.16 + r() * 0.06, 0, 0.075, petals[(g + (i % 3 ? 0 : 1)) % 4], { detail: 0 }); k.cyl(0, 0, 0, 0.01, 0.07, 0.2, 3, '#6b9a3f'); })); });
  return { lilies, reeds, stones, ducks, oak, willow, greens, flowers };
}

function romePark(k, px, pz) {
  const r = k.rand;
  const G = parkGround(k, px, pz, {
    shore: (a) => { const q = 1 + 0.15 * Math.sin(2 * a + 0.5) + 0.1 * Math.sin(3 * a + 2.4) + 0.035 * Math.sin(5 * a + 1); return [0.7 + Math.cos(a) * 5 * q, 0.7 + Math.sin(a) * 3.35 * q]; },
    edge: (a) => { const q = 0.97 + 0.04 * Math.sin(a * 3 + 0.5) + 0.025 * Math.sin(a * 5 + 1); return [Math.cos(a) * 11.4 * q, Math.sin(a) * 9.1 * q]; },
    mid: [0.7, 0.7], ways: [9, 33, 57], hills: (a, t) => 0.2 * Math.max(0, Math.sin(a * 3 + 0.8) * Math.sin(t * Math.PI))
  }), { spot, put, afloat } = G, { lilies, reeds, stones, ducks, oak, willow, greens, flowers } = parkLife(k, G);
  lilies([[2.9, 1.1, 8], [-2.6, -0.9, 6], [0.4, -1.9, 4]]);
  reeds([[0.25, 12], [0.42, 9], [2.35, 12], [2.55, 8], [3.35, 9], [5.35, 12], [5.6, 8]]);
  stones([[0.1, 0.3], [0.62, 0.22], [1.3, 0.34], [1.37, 0.2], [2.15, 0.26], [2.8, 0.34], [2.9, 0.2], [3.7, 0.22], [4.9, 0.3], [5.05, 0.2], [5.9, 0.28]]);
  ducks([[1.2, 0.35, 0.7, '#8d7a62', '#2f6b4d'], [0.45, 0.8, 1.1, '#b39a78', '#9a8060']]);
  /* ---- the temple stands on the shore, among cypresses ---- */
  put(4.12, 0.1, () => { k.cyl(0, -0.1, 0, 1.75, 1.9, 0.28, 12, C.travDark); k.cyl(0, 0.18, 0, 1.55, 1.6, 0.14, 12, C.travLight); k.at(0, -0.14, 0, 0.3, () => ROME_THEME.pavilion(k)); }, 0, 0.92);
  for (const [a, t, s] of [[3.78, 0.42, 0.95], [4.02, 0.5, 1.15], [4.5, 0.47, 1.05]]) put(a, t, () => k.cypress(0, 0, s, 0));
  /* ---- trees in groups, and glades between them ---- */
  for (const [a, t, s] of [[4.95, 0.62, 1.05], [5.2, 0.84, 0.88], [2.9, 0.68, 1.08], [3.12, 0.88, 0.85], [1.72, 0.84, 0.92]]) put(a, t, () => k.umbrellaPine(0, 0, s, 0));
  [[5.75, 0.66, 0.95], [6.05, 0.86, 0.8], [3.5, 0.8, 0.95], [2.3, 0.82, 0.85], [0.5, 0.8, 0.9], [4.35, 0.84, 0.85]].forEach(([a, t, s], i) => put(a, t, () => oak(greens[i % 3]), r() * 6, s));
  put(2.68, 0.33, willow, 0.5, 0.95);
  /* ---- shrubs along the edge, oleander, and flowers in the grass ---- */
  [[0.15, 0.93, 1.1], [0.95, 0.92, 0.9], [1.4, 0.93, 1], [2.05, 0.92, 0.9], [2.62, 0.93, 1.1], [3.3, 0.94, 0.9], [3.95, 0.92, 1.1], [4.65, 0.93, 1], [5.45, 0.93, 1.1], [5.95, 0.6, 0.7], [3.62, 0.33, 0.75], [4.62, 0.33, 0.7]].forEach(([a, t, s], i) => put(a, t, () => k.bush(0, 0, s, -0.05, i % 4 === 1 ? '#e58aa8' : i % 4 === 3 ? '#5b9443' : null)));
  flowers([[0.75, 0.55], [1.15, 0.5], [2.0, 0.55], [3.25, 0.5], [5.45, 0.6], [6.15, 0.45], [1.5, 0.62]]);
  /* ---- benches beside the walk, looking at the water, and clear of the ways out (`ways` above); the same places are in tools/parks.py ---- */
  for (const [a, t] of [[1.04, 0.36], [1.85, 0.33], [5.2, 0.33]]) { const [x0, z0] = spot(a, 0), [x1, z1] = spot(a, t); put(a, t, () => k.bench(0, 0, 0, 0.02), Math.atan2(x0 - x1, z0 - z1)); }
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


/* The park of Paris, after the Buttes-Chaumont: a rock in the pond with the little temple of the Sibyl on top, a footbridge on ropes over to
   it, a cascade out of the rocks behind, chestnuts, poplars and willows in groups, rowing boats, and a small open-air cafe. */
/* How far the lawn reaches, one number for every ten degrees: the houses round it stand close and at all
   angles, and in the west it ends at the pavement. Do the streets of Paris change, look at this again: the lawn covers whatever lies below it. */
const CASCADE = 4.78;      // the direction of the cascade
const PARIS_LAWN = [7.7, 7.0, 6.7, 6.6, 6.8, 6.8, 7.0, 7.4, 8.0, 8.8, 9.2, 10.5, 11.2, 10.1, 10.7, 9.5, 8.3, 7.6, 7.2, 7.1, 7.2, 7.5, 8.1, 9.1, 10.3, 10.3, 9.9, 10.0, 10.4, 10.4, 10.1, 10.1, 9.5, 9.1, 8.6, 8.1];
function parisPark(k, px, pz) {
  const PI2 = Math.PI * 2, r = k.rand, n = PARIS_LAWN.length, rock = ['#b9ae9a', '#a89d8a', '#c8bda8', '#9a9080'], iron = '#2f5a4a', oakWood = '#8a6a4a', pale = '#f3ecdc';
  const G = parkGround(k, px, pz, {
    shore: (a) => { const q = 1 + 0.12 * Math.sin(2 * a + 2.3) + 0.09 * Math.sin(3 * a + 0.4) + 0.035 * Math.sin(5 * a + 2); return [0.1 + Math.cos(a) * 4.5 * q, 0.1 + Math.sin(a) * 3.9 * q]; },
    edge: (a) => { const u = ((a / PI2 % 1 + 1) % 1) * n, i = Math.floor(u), t = u - i, q = PARIS_LAWN[i % n] * (1 - t) + PARIS_LAWN[(i + 1) % n] * t; return [Math.cos(a) * q, Math.sin(a) * q]; },
    mid: [0.1, 0.1], ways: [2, 38, 62], y: 0.07,
    /* hilly behind the pond, gentle in front of it */
    hills: (a, t) => Math.sin(Math.min(1, t * 1.05) * Math.PI) * (0.85 * Math.max(0, Math.cos(a - 4.5)) ** 3 + 0.22 * Math.max(0, Math.sin(a * 3 + 1.1)))
  }), { spot, put, afloat } = G, { lilies, reeds, stones, ducks, oak, willow, greens, flowers } = parkLife(k, G);
  const stone = (x, y, z, s, o = {}) => k.ball(x, y, z, s, rock[Math.floor(r() * 4)], { detail: 0, ry: r() * 6, sx: 0.9 + r() * 0.35, sy: 0.7 + r() * 0.35, sz: 0.9 + r() * 0.3, ...o });
  const grass = (x, y, z, s) => k.wave(0.02, () => k.ball(x, y, z, s, r() < 0.5 ? '#7fae4a' : '#6b9c42', { detail: 0, sy: 0.55, ry: r() * 6 }));

  /* ---- the rock in the pond, steep on all sides, and the temple on it ---- */
  const TOP = 1.75, ROCK = [-0.9, -0.55];
  afloat(...ROCK, () => {
    k.ao = false; for (const [q, m, y, s] of [[1.45, 11, 0, 0.55], [1.2, 10, 0.42, 0.55], [1, 9, 0.88, 0.5], [0.86, 8, 1.28, 0.42]]) for (let i = 0; i < m; i++) { const a = i / m * PI2 + y * 3; stone(Math.cos(a) * q, y, Math.sin(a) * q * 0.92, s * (0.85 + r() * 0.35)); } k.ao = true;
    k.cyl(0, -0.2, 0, 0.95, 1.4, TOP + 0.12, 9, rock[1]); k.cyl(0, TOP - 0.1, 0, 1.12, 1.18, 0.12, 9, '#84a953');
    for (const [a, q, y, s] of [[0.5, 1.35, 0.55, 0.3], [2.1, 1.25, 1, 0.32], [3.6, 1.3, 0.75, 0.34], [5.2, 1.15, 1.2, 0.28], [1.2, 1.5, 0.35, 0.26]]) grass(Math.cos(a) * q, y, Math.sin(a) * q, s);
    k.at(0, TOP, 0, 0.2, () => {
      k.cyl(0, 0, 0, 1.2, 1.26, 0.12, 12, '#d9cfba'); k.cyl(0, 0.12, 0, 1.08, 1.12, 0.1, 12, pale);
      for (let i = 0; i < 8; i++) { const a = i / 8 * PI2, x = Math.cos(a) * 0.9, z = Math.sin(a) * 0.9; k.cyl(x, 0.22, z, 0.075, 0.095, 1.5, 6, pale); k.cyl(x, 1.66, z, 0.14, 0.09, 0.1, 6, '#e2d8c3'); }
      k.cyl(0, 1.76, 0, 1.08, 1.05, 0.2, 14, '#e8dfcb'); k.cyl(0, 1.96, 0, 1.16, 1.16, 0.08, 14, pale); k.dome(0, 2.04, 0, 1, 0.72, 14, '#8ba59a', { rings: 4 }); k.cyl(0, 2.72, 0, 0.09, 0.14, 0.16, 6, pale); k.ball(0, 2.96, 0, 0.1, '#c9a45a', { detail: 0 });
    }, 0.86);
  });
  /* ---- the footbridge: planks on two ropes between posts, a little lower in the middle ---- */
  { const a0 = -0.42, [ex, ez] = spot(a0, 0.24), A = [ex, 0.42, ez], B = [0.1 + ROCK[0] + 0.98, TOP + 0.18, 0.1 + ROCK[1] - 0.28], m = 16, dx = B[0] - A[0], dz = B[2] - A[2], L = Math.hypot(dx, dz), ry = Math.atan2(dx, dz), sx = dz / L * 0.36, sz = -dx / L * 0.36;
    const P = (t, side = 0, up = 0) => [px + A[0] + dx * t + sx * side, A[1] + (B[1] - A[1]) * t - 0.3 * Math.sin(t * Math.PI) + up, pz + A[2] + dz * t + sz * side], tilt = Math.atan2(B[1] - A[1], L);
    for (let i = 0; i < m; i++) { const [x, y, z] = P((i + 0.5) / m); k.box(x, y, z, 0.8, 0.06, L / m * 0.86, i % 2 ? oakWood : '#9a7955', { ry, rx: -tilt + 0.3 * Math.PI * Math.cos((i + 0.5) / m * Math.PI) / L }); }
    for (const e of [-1, 1]) { for (let i = 0; i < 8; i++) { k.beam(P(i / 8, e, 0.62 - 0.12 * Math.sin(i / 8 * Math.PI)), P((i + 1) / 8, e, 0.62 - 0.12 * Math.sin((i + 1) / 8 * Math.PI)), 0.045, '#d9c7a0'); if (i) k.beam(P(i / 8, e, 0), P(i / 8, e, 0.58), 0.03, '#d9c7a0'); } for (const t of [0, 1]) { const q = P(t, e, -0.35); k.cyl(q[0], q[1], q[2], 0.06, 0.08, 1.15, 6, '#6f5239'); } }
  }
  /* ---- the cascade: water out of the rocks of the hill behind, over two steps into the pond ---- */
  put(CASCADE, 0, () => {
    k.ao = false; for (const [x, y, z, s] of [[-1.25, 0.1, 0.1, 0.55], [1.2, 0.1, 0.15, 0.5], [-1.35, 0.55, -0.7, 0.62], [1.3, 0.6, -0.65, 0.58], [-1.1, 1.1, -1.35, 0.6], [1.05, 1.1, -1.4, 0.62], [-0.45, 1.45, -1.8, 0.6], [0.5, 1.5, -1.85, 0.56], [0, 1, -1.75, 0.7], [-0.6, 0.35, -0.75, 0.5], [0.55, 0.35, -0.75, 0.5], [0, 0.2, -0.7, 0.6], [-1.9, 0.35, -0.4, 0.4], [1.85, 0.4, -0.5, 0.36]]) stone(x, y, z, s);
    const fall = [[1.42, -1.42, 0.34], [1.3, -1.12, 0.38], [0.78, -0.98, 0.4], [0.7, -0.42, 0.5], [0.12, -0.2, 0.56], [0, 0.35, 0.72]], j = k.jitter; k.jitter = 0.05;
    k.wave(-0.026, () => { for (let i = 0; i < 5; i++) { const [y0, z0, w0] = fall[i], [y1, z1, w1] = fall[i + 1]; for (let e = 0; e < 3; e++) { const X = (w, u) => -w + w * 2 * u / 3; k.quad([X(w0, e), y0, z0], [X(w1, e), y1, z1], [X(w1, e + 1), y1, z1], [X(w0, e + 1), y0, z0], i % 2 === 0 ? '#9fd0cf' : e === 1 ? '#e3f4f2' : '#c4e4e2'); } } });
    k.wave(-0.03, () => { for (let i = 0; i < 7; i++) k.ball(-0.6 + i * 0.2, 0.02, 0.32 + (i % 2) * 0.14, 0.12, '#eefaf8', { detail: 0, sy: 0.5 }); });
    k.jitter = j; k.ao = true; for (const [x, y, z, s] of [[-1.7, 0.75, -0.9, 0.4], [1.65, 0.85, -1, 0.38], [0.95, 1.5, -1.9, 0.36], [-0.95, 1.55, -1.95, 0.36]]) grass(x, y, z, s);
    /* the walk goes on through a grotto behind it */
    for (const e of [-1, 1]) { k.ball(e * 1.72, 0.35, -1.15, 0.72, '#40382f', { detail: 1, sx: 0.55, sy: 1.05, sz: 0.62 }); for (const [y, z, s] of [[0.5, -0.5, 0.3], [0.45, -1.85, 0.34], [1.15, -1.5, 0.36], [1.2, -0.85, 0.36]]) stone(e * 1.85, y, z, s); }
  }, Math.atan2(-Math.cos(CASCADE), -Math.sin(CASCADE)));

  /* ---- on the water and along the shore ---- */
  lilies([[2.6, 1.3, 9], [-3.3, 1.3, 7], [0.6, 2.4, 6]]);
  reeds([[0.35, 12], [0.55, 9], [2.45, 12], [2.62, 9], [3.25, 10], [5.05, 9], [1.72, 9]]);
  stones([[0.12, 0.28], [0.8, 0.24], [0.86, 0.34], [1.5, 0.3], [2.1, 0.22], [2.95, 0.34], [3.05, 0.2], [3.6, 0.3], [4.55, 0.32], [4.7, 0.22], [5.35, 0.26], [5.75, 0.3]]);
  ducks([[1.9, 0.1, 2.4, '#fdfbf4', '#fdfbf4'], [2.5, -0.35, 2, '#fdfbf4', '#fdfbf4'], [-2.6, 2, 0.8, '#8d7a62', '#2f6b4d'], [-3.1, 2.4, 1.1, '#b39a78', '#9a8060']]);
  /* two rowing boats at a little landing stage */
  const boat = (c) => { for (const e of [-1, 1]) { k.quad([e * 0.2, 0, -0.75], [e * 0.4, 0.26, -0.85], [e * 0.44, 0.26, 0.45], [e * 0.24, 0, 0.45], c); k.quad([e * 0.24, 0, 0.45], [e * 0.44, 0.26, 0.45], [0, 0.32, 1.15], [0, 0.05, 1], c); k.beam([e * 0.42, 0.25, -0.85], [e * 0.45, 0.25, 0.45], 0.05, pale); k.beam([e * 0.45, 0.25, 0.45], [0, 0.32, 1.17], 0.05, pale); } k.quad([-0.4, 0.26, -0.85], [0.4, 0.26, -0.85], [0.2, 0, -0.75], [-0.2, 0, -0.75], c); k.box(0, 0.03, 0, 0.44, 0.03, 1.5, oakWood); for (const z of [-0.4, 0.3]) k.box(0, 0.15, z, 0.78, 0.04, 0.2, '#b98a5a'); k.beam([0.2, 0.2, -0.6], [0.3, 0.24, 0.7], 0.035, '#d9b98a'); };
  put(1.12, 0, () => k.at(0, 0.1, 0, 0, () => { k.box(0, 0.02, -0.5, 0.8, 0.07, 1.7, oakWood); for (const [x, z] of [[-0.36, -1.25], [0.36, -1.25], [-0.36, -0.3], [0.36, -0.3]]) k.cyl(x, -0.3, z, 0.05, 0.06, 0.62, 5, '#6f5239'); k.at(-0.95, 0, -1, 0.12, () => boat('#b8433a')); k.at(0.95, 0, -0.95, -0.1, () => boat('#2f6f8f')); }), Math.atan2(Math.cos(1.12), Math.sin(1.12)));

  /* ---- trees in groups, and glades between them: the tall ones behind, so that the pond stays in sight ---- */
  const chestnut = () => { k.cyl(0, -0.05, 0, 0.14, 0.24, 1.4, 6, C.wood); k.wave(0.03, () => { k.ball(0, 2.1, 0, 1.15, '#5a9a42'); k.ball(0.7, 1.75, 0.35, 0.75, '#4c893c'); k.ball(-0.7, 1.85, -0.2, 0.8, '#4c893c'); k.ball(0.05, 2.85, 0, 0.8, '#6cad4e'); for (let i = 0; i < 12; i++) { const a = i * 2.4, y = 1.7 + (i % 5) * 0.32, q = 1.2 - Math.max(0, y - 2.2) * 0.45; k.cyl(Math.cos(a) * q, y, Math.sin(a) * q, 0.01, 0.075, 0.3, 4, i % 3 ? '#fff4e4' : '#f6c9cf'); } }); };
  [[4.35, 0.62, 1.1], [3.62, 0.64, 1.05], [2.32, 0.82, 0.85]].forEach(([a, t, s]) => put(a, t, chestnut, r() * 6, s));
  for (const [a, t, s] of [[4.62, 0.83, 1.1], [4.78, 0.88, 1.25], [4.95, 0.83, 1.05], [2.02, 0.86, 0.85]]) put(a, t, () => k.poplar(0, 0, s, -0.03));
  [[2.12, 0.6, 0.8], [4.0, 0.76, 0.95], [5.18, 0.66, 0.85], [5.72, 0.62, 0.85], [0.88, 0.88, 0.7], [5.95, 0.72, 0.9]].forEach(([a, t, s], i) => put(a, t, () => oak(greens[i % 3]), r() * 6, s));
  put(2.95, 0.68, willow, 0.5, 0.72); put(5.24, 0.5, willow, 2, 0.8);
  for (const [a, t, s, c, l] of [[4.08, 0.42, 0.8], [2.62, 0.62, 0.78], [6.2, 0.68, 0.7]]) put(a, t, () => k.blossom(0, 0, s, -0.03));
  for (const [a, t, s] of [[4.2, 0.86, 0.85]]) put(a, t, () => k.fir(0, 0, s, -0.03));
  [[0.42, 0.93, 0.8], [0.56, 0.9, 0.7], [0.95, 0.92, 0.9], [5.86, 0.92, 0.8], [1.75, 0.93, 1], [2.18, 0.94, 0.9], [2.55, 0.93, 0.9], [3.1, 0.93, 0.9], [3.55, 0.93, 0.9], [4.35, 0.94, 1], [4.88, 0.93, 1], [5.02, 0.56, 0.7], [4.42, 0.34, 0.75], [5.14, 0.34, 0.65], [2.3, 0.94, 0.65]].forEach(([a, t, s], i) => put(a, t, () => k.bush(0, 0, s, -0.05, i % 4 === 1 ? '#e79ab4' : i % 4 === 3 ? '#a98bd0' : null)));
  flowers([[0.45, 0.6], [0.9, 0.6], [1.45, 0.6], [1.95, 0.55], [2.4, 0.5], [3.15, 0.55], [3.8, 0.5], [5.35, 0.5], [6.05, 0.4]]);

  /* ---- benches, clear of the ways out (the same places are in tools/parks.py), and a cafe in the open under the trees ---- */
  const bench = () => { for (let i = 0; i < 3; i++) k.box(0, 0.33, -0.16 + i * 0.15, 1.4, 0.05, 0.12, '#3f7a5c'); for (let i = 0; i < 2; i++) k.box(0, 0.5 + i * 0.16, -0.27 - i * 0.03, 1.4, 0.12, 0.045, '#3f7a5c'); for (const d of [-0.56, 0.56]) { k.box(d, 0, 0, 0.07, 0.34, 0.42, iron); k.box(d, 0.3, -0.25, 0.06, 0.48, 0.06, iron); } };
  for (const [a, t] of [[0.72, 0.48], [1.75, 0.38], [2.1, 0.36], [1.08, 0.48], [3.86, 0.36]]) { const [x0, z0] = spot(a, 0), [x1, z1] = spot(a, t); put(a, t, bench, Math.atan2(x0 - x1, z0 - z1)); }
  const table = (c) => { k.cyl(0, 0, 0, 0.04, 0.2, 0.6, 6, iron); k.cyl(0, 0.6, 0, 0.42, 0.42, 0.05, 10, pale); k.cyl(0, 0.6, 0, 0.03, 0.03, 1.35, 5, pale); for (let i = 0; i < 8; i++) { const a = i / 8 * PI2, b = (i + 1) / 8 * PI2, q = 0.98; k.raw([0, 2.25, 0, Math.cos(b) * q, 1.82, Math.sin(b) * q, Math.cos(a) * q, 1.82, Math.sin(a) * q], i % 2 ? c : '#fffaf0'); } for (const a of [0.4, 2.5, 4.6]) k.at(Math.cos(a) * 0.72, 0, Math.sin(a) * 0.72, -a - Math.PI / 2, () => { k.box(0, 0.3, 0, 0.34, 0.05, 0.34, '#c98a4a'); k.box(0, 0.35, -0.16, 0.34, 0.36, 0.04, '#c98a4a'); for (const e of [-0.13, 0.13]) { k.box(e, 0, -0.13, 0.03, 0.3, 0.03, iron); k.box(e, 0, 0.13, 0.03, 0.3, 0.03, iron); } }); };
  put(1.46, 0.76, () => {
    k.cyl(0, -0.12, 0, 2.3, 2.45, 0.23, 14, '#dcc79c');
    k.at(0.9, 0.08, -1.15, -0.65, () => { k.box(0, 0, 0, 1.9, 1, 1.05, '#356b55'); k.box(0, 1, 0.1, 2.1, 0.07, 1.35, '#d9b98a'); for (const x of [-0.92, 0.92]) for (const z of [-0.48, 0.5]) k.box(x, 1.07, z, 0.08, 0.85, 0.08, '#356b55'); k.box(0, 1.07, -0.5, 1.9, 0.85, 0.06, '#c9a878'); k.gable(0, 1.92, 0, 2.4, 0.6, 1.7, '#7c8fa0'); for (let i = 0; i < 6; i++) k.box(-1 + i * 0.4, 1.7, 0.92, 0.4, 0.26, 0.05, i % 2 ? '#fffaf0' : '#c8323a', { rx: 0.35 }); [['#c8323a', -0.5], ['#e0a63a', -0.1], ['#5b8f3f', 0.25], ['#f3ecdc', 0.6]].forEach(([c, x]) => k.cyl(x, 1.07, 0.1, 0.08, 0.06, 0.22, 6, c)); });
    k.at(-0.75, 0.08, -0.35, 0.3, () => table('#2f6b52')); k.at(0.5, 0.08, 1.15, 1.2, () => table('#c8323a'));
  }, Math.PI, 0.92);
  parisParkLights(k, put, afloat, ROCK, TOP);
}

/* After dark: lamps with three globes along the walk, warm light in the temple and under the rock, lanterns in the boats and over the
   tables, the cascade lit from below, and fireflies (a mark smaller than 0.2, as in Rome). */
function parisParkLights(k, put, afloat, ROCK, TOP) {
  const PI2 = Math.PI * 2, iron = '#2f5a4a', warm = '#ffb55e';
  for (const a of [0.34, 1.3, 2.36, 3.52, 4.3, 5.92]) put(a, 0.36, () => {
    k.cyl(0, -0.05, 0, 0.08, 0.18, 0.4, 6, iron); k.cyl(0, 0, 0, 0.04, 0.06, 2, 6, iron); k.box(0, 1.86, 0, 0.62, 0.05, 0.05, iron);
    for (const [x, y] of [[-0.3, 1.9], [0.3, 1.9], [0, 2.02]]) { k.lit(0.8, () => k.ball(x, y + 0.13, 0, 0.13, '#ffe9b8')); k.cyl(x, y - 0.02, 0, 0.09, 0.04, 0.06, 6, iron); } k.mark(0, 2.15, 0, warm, 0.7, 4);
  });
  afloat(ROCK[0], ROCK[1], () => { k.lit(-1.9, () => k.cyl(0, TOP + 0.2, 0, 0.16, 0.2, 0.3, 8, '#ffdc9a')); k.mark(0, TOP + 0.75, 0, '#ffb765', 0.95, 3.6); for (const [x, z] of [[1.75, 1], [-1.2, 1.55]]) { k.lit(-1.7, () => k.ball(x, 0.05, z, 0.1, '#ffd08a', { detail: 0 })); k.mark(x, 0.15, z, '#ffc27a', 0.4, 2.4); } });
  put(CASCADE, 0, () => { for (const x of [-0.8, 0.8]) { k.lit(-1.8, () => k.ball(x, 0.12, 0.45, 0.09, '#bfeeff', { detail: 0 })); } k.mark(0, 0.6, 0.2, '#8fd8e8', 0.7, 3); }, Math.atan2(-Math.cos(CASCADE), -Math.sin(CASCADE)));
  put(1.12, 0, () => { for (const x of [-0.95, 0.95]) { k.lit(-1.9, () => k.cyl(x, 0.2, -0.45, 0.09, 0.08, 0.17, 6, '#ffd9a0')); k.mark(x, 0.35, -0.45, '#ff9f4a', 0.32, 1.7); } }, Math.atan2(Math.cos(1.12), Math.sin(1.12)));
  /* a string of lamps round the tables */
  put(1.46, 0.76, () => { const at = [[-2, 0.4], [-1.1, -1.75], [1.95, 0.2], [0.6, 2.1]]; at.forEach(([x, z], i) => { const [u, v] = at[[2, 0, 3, 1][i] === i ? 0 : (i + 1) % 4]; k.cyl(x, 0, z, 0.035, 0.05, 2.5, 5, iron); if (i === 3) return; for (let e = 0; e < 7; e++) { const t = (e + 0.5) / 7; k.lit(0.9, () => k.ball(x + (u - x) * t, 2.45 - 0.35 * Math.sin(t * Math.PI), z + (v - z) * t, 0.055, '#ffdf9a', { detail: 0 })); } }); k.mark(-0.3, 1.7, 0.4, '#ffc06a', 0.8, 4); }, Math.PI, 0.92);
  for (const [a, t, c] of [[4.3, 0.5, '#ffd08a'], [3.72, 0.54, '#ffd08a'], [4.78, 0.7, '#8fd0b8'], [4.12, 0.32, '#ffb0c8'], [2.42, 0.7, '#ffd08a']]) put(a, t, () => { k.cyl(0, -0.05, 0, 0.13, 0.15, 0.2, 6, iron); k.lit(0.7, () => k.cyl(0, 0.15, 0, 0.1, 0.1, 0.03, 6, c)); k.mark(0, 0.3, 0, c, 0.4, 2.6); });
  for (const [a, t, y] of [[0.2, 0.1, 0.9], [0.75, 0.5, 1.1], [1.2, 0.5, 0.8], [1.8, 0.4, 1.2], [2.1, 0.3, 0.9], [2.6, 0.12, 1], [3.1, 0.6, 1.3], [3.4, 0.2, 0.8], [4.7, 0.4, 1.1], [5.1, 0.3, 1], [5.3, 0.1, 0.9], [5.9, 0.5, 1.1]]) put(a, t, () => k.mark(0, y, 0, '#c8f06a', 0.14, 0));
}
