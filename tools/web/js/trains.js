/* The trains of each city: single vehicles that scripts/rail.gd puts on the track one behind the other.
   A vehicle stands with its middle at z = 0 and its front towards +z; y = 0 is the top of the rail, the doors are as high as a platform (0.43).
   Each one is there three times: closed, `_open` (without the leaves of its doors) and `_doors` (only the leaves, which slide back along it).
   TRAINS says what a city has: `sets` = trains of vehicles, front first; `cars` = how long each is, how it is built and painted. Only the vehicles change?
   `node tools/browser.js trains <city>`, then `_b.gd -- trains <city>` (a copy of tools/build_models.gd); lengths and doors go to data/trains.json. */
const RAILCAR = { half: 0.95, floor: 0.43, door: 0.62, tall: 1.36,
  /* half of a cross-section from the skirt to the middle of the roof; between two points lies one band of faces: skirt, wall, windows, eaves, shoulder, roof */
  round: [[0.8, 0.14], [0.95, 0.34], [0.95, 0.98], [0.935, 1.62], [0.85, 1.88], [0.56, 2.06], [0, 2.12]],
  square: [[0.86, 0.2], [0.95, 0.3], [0.95, 0.98], [0.95, 1.66], [0.9, 1.88], [0.6, 2.08], [0, 2.16]],
  high: [[0.8, 0.14], [0.95, 0.34], [0.95, 1.1], [0.94, 1.98], [0.84, 2.24], [0.54, 2.38], [0, 2.42]] };
/* noses, each ring: how far in front of the straight part, how wide (1 = all), how high, how high its lower edge is */
const NOSE = {
  ice: [[0, 1, 1, 0.14], [0.45, 0.99, 0.985, 0.14], [0.95, 0.94, 0.86, 0.14], [1.4, 0.84, 0.66, 0.14], [1.75, 0.68, 0.48, 0.15], [1.98, 0.42, 0.35, 0.18]],
  tgv: [[0, 1, 1, 0.14], [0.4, 0.98, 0.97, 0.14], [0.95, 0.92, 0.78, 0.14], [1.4, 0.82, 0.55, 0.14], [1.72, 0.66, 0.42, 0.14], [1.86, 0.46, 0.33, 0.18]],
  arrow: [[0, 1, 1, 0.14], [0.5, 0.97, 0.95, 0.14], [1.05, 0.86, 0.76, 0.14], [1.6, 0.68, 0.53, 0.14], [2.05, 0.46, 0.38, 0.16], [2.26, 0.24, 0.29, 0.2]],
  duck: [[0, 1, 1, 0.14], [0.4, 0.99, 0.98, 0.14], [0.85, 0.96, 0.84, 0.14], [1.35, 0.92, 0.62, 0.14], [2.0, 0.9, 0.48, 0.14], [2.6, 0.8, 0.38, 0.14], [2.98, 0.56, 0.29, 0.16]],
  comet: [[0, 1, 1, 0.14], [0.45, 0.99, 0.97, 0.14], [0.9, 0.95, 0.83, 0.14], [1.4, 0.87, 0.61, 0.14], [1.85, 0.72, 0.45, 0.14], [2.12, 0.46, 0.33, 0.17]],
  taurus: [[0, 1, 1, 0.14], [0.3, 0.98, 0.97, 0.14], [0.72, 0.93, 0.66, 0.14], [0.92, 0.86, 0.52, 0.16], [0.98, 0.74, 0.4, 0.22]],
  flat: [[0, 1, 1, 0.2], [0.2, 0.97, 0.96, 0.2], [0.42, 0.92, 0.7, 0.2], [0.5, 0.9, 0.56, 0.2], [0.52, 0.84, 0.42, 0.24]]
};
const GLASS = '#5d7886', PANEL = '#262c34';
/* A ring of a vehicle: the cross-section made narrower and lower, both sides, from the left skirt over the roof to the right one */
function railRing(P, z, w, h, low) {
  const y0 = P[0][1], top = P[P.length - 1][1], end = y0 + (top - y0) * h, f = (y) => low + (y - y0) / (top - y0) * (end - low), right = P.map(([x, y]) => [x * w, f(y), z]); return [...right.slice(0, -1).map(([x, y]) => [-x, y, z]), ...right.reverse()];
}
/* The hull between rings: paint(i, band) = colour behind ring i; a colour in a list glows like glass */
function railHull(k, rings, paint, close = true) {
  const n = rings[0].length, m = n - 1, mid = (r) => [0, (r[0][1] + r[(n - 1) / 2][1]) / 2, r[0][2]];
  for (let i = 0; i + 1 < rings.length; i++) for (let j = 0; j < m; j++) { const band = Math.min(j, m - 1 - j), c = paint(i, band), A = rings[i], B = rings[i + 1], a = mid(A), b = mid(B), f = () => trFace(k, [A[j], A[j + 1], B[j + 1], B[j]], Array.isArray(c) ? c[0] : c, a.map((v, q) => (v + b[q]) / 2)); Array.isArray(c) ? k.lit(c[1], f) : f(); }
  for (let i = 0; i + 1 < rings.length; i++) { const A = rings[i], B = rings[i + 1]; trFace(k, [A[0], A[m], B[m], B[0]], '#2f343b', [0, 9, A[0][2]]); }
  if (close) { const E = rings[rings.length - 1]; trFace(k, E, paint(rings.length - 2, 1), [0, E[0][1], E[0][2] - 1]); }
}
/* A flat piece on the side e of a vehicle, from z0 to z1 and y0 to y1, so far off its wall */
function railPatch(k, P, e, z0, z1, y0, y1, col, off = 0.012) {
  const x = (y) => { let i = 0; while (i + 2 < P.length && P[i + 1][1] < y) i++; const [a, u] = P[i], [b, v] = P[i + 1]; return e * (a + (b - a) * Math.max(0, Math.min(1, (y - u) / (v - u))) + off); };
  const ys = [y0, ...P.map((p) => p[1]).filter((y) => y > y0 + 0.02 && y < y1 - 0.02), y1];
  for (let i = 0; i + 1 < ys.length; i++) trFace(k, [[x(ys[i]), ys[i], z0], [x(ys[i]), ys[i], z1], [x(ys[i + 1]), ys[i + 1], z1], [x(ys[i + 1]), ys[i + 1], z0]], col, [0, ys[i], (z0 + z1) / 2]);
}
function railBogie(k, z, bare) {      // two axles; `bare`: seen as a whole, else the skirt covers half of it
  k.box(0, 0.12, z, 1.5, 0.16, 1.15, '#33383f'); for (const e of [-1, 1]) { if (bare) k.box(e * 0.8, 0.16, z, 0.08, 0.13, 1.2, '#4a5058'); for (const a of [-0.36, 0.36]) { k.cyl(e * 0.72 + 0.05, 0.17, z + a, 0.17, 0.17, 0.1, 9, '#59616a', { rz: Math.PI / 2 }); if (bare) k.cyl(e * 0.785 + 0.02, 0.17, z + a, 0.08, 0.08, 0.04, 6, '#9aa4ae', { rz: Math.PI / 2 }); } }
}
function railArm(k, z, y) {      // the arm that takes the current from the wire
  k.box(0, y, z, 0.9, 0.05, 0.7, '#6a737c'); for (const e of [-1, 1]) k.cyl(e * 0.32, y + 0.03, z - 0.22, 0.05, 0.06, 0.12, 6, '#a8685a'); const j = [0, y + 0.42, z - 0.42]; k.beam([0, y + 0.08, z + 0.25], j, 0.055, '#3a4048'); k.beam(j, [0, y + 0.92, z + 0.18], 0.045, '#3a4048'); for (const d of [-0.07, 0.07]) k.box(0, y + 0.92, z + 0.18 + d, 1.05, 0.035, 0.045, '#3a4048');
}
/* One vehicle. what: 0 = closed, 1 = open, without the leaves of its doors, 2 = only those */
function buildRailcar(k, T, c, what) {
  const P = RAILCAR[c.shape || T.shape || 'round'], L = c.len, nose = c.nose && NOSE[c.nose], reach = nose ? nose[nose.length - 1][0] : 0, back = -L / 2 + 0.09, front = L / 2 - (nose ? reach + 0.03 : 0.09), O = { ...T.paint, ...c.paint }, own = [k.ao, k.jitter]; k.ao = false; k.jitter = 0.008;
  const [y0, y1] = [RAILCAR.floor, RAILCAR.floor + RAILCAR.tall], half = RAILCAR.door / 2, doors = c.doors || [];
  const leaves = () => { for (const z of doors) for (const e of [-1, 1]) { railPatch(k, P, e, z - half, z + half, y0, y1, O.door, 0.034); k.lit(-1.5, () => railPatch(k, P, e, z - half + 0.13, z + half - 0.13, y0 + 0.55, y1 - 0.18, GLASS, 0.046)); } }; if (what === 2) { leaves(); [k.ao, k.jitter] = own; return; }
  const bands = [O.skirt, O.wall, O.band, O.eaves, O.roof, O.roof], S = [[back, 1, 1, P[0][1]], ...(nose ? nose.map(([z, ...q]) => [front + z, ...q]) : [[front, 1, 1, P[0][1]]])];
  const R = S.map(([z, w, h, low]) => railRing(P, z, w, h, low)); railHull(k, R, (i, b) => { if (!i) return bands[b]; const N = O.nose || {}, at = i - 1; if (b >= 4 && (c.pane || [0, 2]).includes(at)) return b === 4 && !c.wide ? PANEL : ['#33454f', -0.98]; return (N[b] && N[b][at]) || N.all || bands[b]; });
  trFace(k, railRing(P, back, 1, 1, P[0][1]), O.end || '#454c55', [0, 1, 0]); if (!nose) trFace(k, railRing(P, front, 1, 1, P[0][1]), O.end || '#454c55', [0, 1, 0]);
  for (const z of nose ? [back - 0.05] : [back - 0.05, front + 0.05]) k.box(0, 0.34, z, 1.3, 1.5, 0.1, '#23282e');      // bellows to the next one
  const near = (z, r) => doors.some((d) => Math.abs(d - z) < half + r), z1 = front - (nose ? c.cab || 0.25 : 0.2), z0 = back + 0.2;
  for (const e of [-1, 1]) {
    for (const [a, b, col, from] of O.lines || []) railPatch(k, P, e, from == null ? back : from, front, a, b, col, 0.007);
    if (c.rows !== 0) for (const [a, b] of c.rows || [[1.1, 1.52]]) { const wide = c.pitch || 0.62, free = [[z0, z1]]; for (const d of doors) { const f = free.pop(); if (d - half > f[0]) free.push([f[0], d - half - 0.1]); free.push([d + half + 0.1, f[1]]); }
      for (const [u, v] of free) { const n = Math.floor((v - u) / wide); if (n < 1) continue; const s = (v - u) / n; for (let i = 0; i < n; i++) k.lit(-1.45, () => railPatch(k, P, e, u + i * s + 0.05, u + (i + 1) * s - 0.05, a, b, GLASS, 0.014)); } }
    for (const z of doors) { railPatch(k, P, e, z - half - 0.05, z + half + 0.05, y0 - 0.04, y1 + 0.05, '#3b424a', 0.018); if (what === 1) { k.lit(-1.2, () => railPatch(k, P, e, z - half, z + half, y0, y1, '#c9b288', 0.026)); railPatch(k, P, e, z - 0.02, z + 0.02, y0, y1 - 0.1, '#8d7b5c', 0.03); } k.box(e * 0.97, y0 - 0.08, z, 0.1, 0.05, RAILCAR.door + 0.06, '#8c959e'); }
    if (nose && c.rows !== 0 && !c.blind) k.lit(-0.98, () => railPatch(k, P, e, front - 0.3, front - 0.04, 1.12, 1.5, '#33454f', 0.02));
    for (const [x, y, w] of c.lamps || []) { const z = railFront(R, x * 0.95, y + 0.05); k.lit(-2.3, () => k.box(e * x, y, z - 0.03, w, 0.1, 0.12, '#fff4cf')); k.lit(-2.1, () => k.box(e * x, y - 0.1, railFront(R, x * 0.95, y - 0.07) - 0.03, w * 0.7, 0.05, 0.11, '#ff4438')); }
  }
  if (nose) k.box(0, 0.17, front + reach - 0.03, 0.34, 0.14, 0.12, '#2f343b');
  const top = P[P.length - 1][1]; for (const z of c.boxes || []) k.box(0, top - 0.07, z, 0.95, 0.13, 0.95, O.kit || '#8d959e', { taper: 0.92 }); if (c.arm != null) railArm(k, c.arm, top - 0.02);
  for (const z of c.wheels || [back + 0.95, front - (nose ? 0.35 : 0.95)]) railBogie(k, z, c.bare); if (c.under) k.box(0, 0.13, 0, 1.45, 0.24, L * 0.36, '#3f464e');
  if (what === 0) leaves(); if (c.more) c.more(k, front, back); [k.ao, k.jitter] = own;
}
Object.assign(FONT, { B: '110 101 110 101 111' });
/* a word on both sides; the letters of FONT are blocks */
function railWord(k, text, y, z, cell, col, off = 0.95) { for (const e of [-1, 1]) k.at(e * off, 0, z, e * Math.PI / 2, () => { lettering(k, text.replaceAll('Ö', 'O'), 0, y, 0, cell, col); [...text].forEach((c, i) => { if (c === 'Ö') for (const d of [-1, 1]) k.box((i - (text.length - 1) / 2) * 4 * cell + d * cell * 0.85, y + 5.6 * cell, 0, cell, cell * 0.9, cell * 0.8, col); }); }); }
/* how far in front the hull is at x, y: that is where a lamp sits */
function railFront(rings, x, y) {
  let best = -99; const n = rings[0].length, try_ = (a, b, c) => { const d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1]); if (Math.abs(d) < 1e-6) return; const u = ((x - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (y - a[1])) / d, v = ((b[0] - a[0]) * (y - a[1]) - (x - a[0]) * (b[1] - a[1])) / d; if (u >= -0.001 && v >= -0.001 && u + v <= 1.001) best = Math.max(best, a[2] + u * (b[2] - a[2]) + v * (c[2] - a[2])); };
  for (let i = 0; i + 1 < rings.length; i++) for (let j = 0; j + 1 < n; j++) { const [a, b, c, d] = [rings[i][j], rings[i][j + 1], rings[i + 1][j + 1], rings[i + 1][j]]; try_(a, b, c); try_(a, c, d); } const E = rings.at(-1); for (let i = 1; i + 1 < n; i++) try_(E[0], E[i], E[i + 1]); return best;
}

const TIP = (c) => ({ 4: { 2: c, 3: c }, 5: { 2: c, 3: c } });      // the front below the pane
const CITY_RAIL = { skirt: '#3a3f46', wall: '#a3242c', band: '#e2a63c', eaves: '#e2a63c', roof: '#8d9298', door: '#b52c33', lines: [[0.98, 1.05, '#23282f']], nose: { 1: { 0: '#3a3f46', 1: '#a3242c', 2: '#23282f', 3: '#e2a63c', 4: '#8d9298' } } };
const TRAINS = {
  /* red Alpine express: an engine at one end, a car with a cab at the other, so it runs both ways */
  gastein: { sets: [['loco', 'coach', 'coach', 'cab']], paint: { skirt: '#7c1424', wall: '#b3152c', band: '#343a42', eaves: '#c8202f', roof: '#7a828b', door: '#d9343c', lines: [[0.98, 1.05, '#ef4a3c'], [0.36, 0.44, '#4d545d']] }, cars: {
    loco: { len: 4.7, shape: 'square', nose: 'taurus', bare: true, rows: 0, pane: [1], wide: true, lamps: [[0.56, 0.66, 0.22]], arm: -0.9, boxes: [0.5], under: true, wheels: [-1.3, 0.95], paint: { band: '#b3152c', eaves: '#c8202f', roof: '#565e67', lines: [[0.36, 0.5, '#4d545d'], [1.56, 1.64, '#e8ebee']], nose: TIP('#c8202f') },
      more(k, front, back) { railWord(k, 'ÖBB', 0.8, -0.35, 0.115, '#ffffff', 0.95); for (const e of [-1, 1]) { for (const z of [back + 0.45, front - 0.75]) k.box(e * 0.95, 1.12, z, 0.03, 0.34, 0.42, '#3a2a30'); for (let i = 0; i < 3; i++) k.box(e * 0.95, 0.56 + i * 0.08, 1.05, 0.03, 0.04, 0.7, '#6d1220'); }
        const r = back, P = RAILCAR.square; k.lit(-0.98, () => k.box(0, 1.2, r - 0.01, 1.4, 0.5, 0.04, '#33454f')); } },
    coach: { len: 5, bare: true, doors: [-1.6, 1.6], boxes: [-0.9, 0.9], under: true },
    cab: { len: 5, nose: 'taurus', bare: true, pane: [1], wide: true, lamps: [[0.56, 0.66, 0.22]], doors: [-1.6], boxes: [-0.4], cab: 0.55, under: true, paint: { nose: TIP('#c8202f') } } } },
  /* white, a black ribbon of windows, one red line */
  berlin: { sets: [['head', 'mid', 'head'], ['city', 'inner', 'city']], paint: { skirt: '#b9c0c7', wall: '#f7f9fa', band: '#23282f', eaves: '#f7f9fa', roof: '#cfd5da', door: '#eef1f3', lines: [[0.76, 0.87, '#e2001a']], nose: { 2: { 1: '#f7f9fa', 2: '#f7f9fa', 3: '#f7f9fa', 4: '#f7f9fa' }, 4: { 0: '#dfe4e8', 3: '#f7f9fa', 4: '#f7f9fa' }, 5: { 0: '#dfe4e8', 3: '#f7f9fa', 4: '#f7f9fa' } } }, cars: {
    head: { len: 6.1, nose: 'ice', pane: [1, 2], wide: true, doors: [-2.1], lamps: [[0.42, 0.74, 0.24]], boxes: [-1.4], cab: 0.5 },
    mid: { len: 5.2, doors: [-1.7, 1.7], boxes: [0.9], arm: -0.7 },
    /* the train of the city railway: crimson below, ochre above, as ever */
    city: { len: 5.2, shape: 'square', nose: 'flat', pane: [1], wide: true, bare: true, doors: [-1.7, 0.6], lamps: [[0.56, 0.62, 0.22]], boxes: [-0.6], cab: 0.5, paint: CITY_RAIL }, inner: { len: 5.2, shape: 'square', bare: true, doors: [-1.7, 0, 1.7], boxes: [-0.85, 0.85], paint: CITY_RAIL } } },
  /* silver with plum and blue, two decks of windows between two low engines */
  paris: { sets: [['head', 'deck', 'deck', 'head']], paint: { skirt: '#5c636d', wall: '#d5dae0', band: '#c3cad2', eaves: '#aeb6c0', roof: '#7f8893', door: '#8b2148', lines: [[0.34, 0.46, '#8b2148']] }, cars: {
    head: { len: 4.2, nose: 'tgv', rows: 0, pane: [1], wide: true, lamps: [[0.5, 0.66, 0.26]], arm: -1.2, boxes: [-0.3], wheels: [-1.25, 0.3], paint: { wall: '#d5dae0', band: '#8b2148', eaves: '#5b2a63', roof: '#5f6772', nose: { 1: { 1: '#c9cfd6', 2: '#2b3a78', 3: '#2b3a78', 4: '#2b3a78' }, 2: { 1: '#5b2a63', 2: '#2b3a78', 3: '#2b3a78', 4: '#2b3a78' }, 3: { 1: '#5b2a63', 2: '#2b3a78', 3: '#2b3a78' }, 4: { 2: '#2b3a78', 3: '#2b3a78', 4: '#2b3a78' }, 5: { 2: '#2b3a78', 3: '#2b3a78', 4: '#2b3a78' } } },
      more(k) { for (const e of [-1, 1]) for (let i = 0; i < 4; i++) k.box(e * 0.95, 0.72, -1.3 + i * 0.36, 0.03, 0.34, 0.2, '#8d96a1'); } },
    deck: { len: 4.55, shape: 'high', doors: [-1.37, 1.37], rows: [[0.68, 0.98], [1.42, 1.76]], pitch: 0.58, boxes: [0], paint: { band: '#d5dae0', lines: [[1.12, 1.32, '#8b2148'], [1.32, 1.37, '#e8a33d'], [0.34, 0.46, '#5b2a63']] } } } },
  /* the red arrow: a long pointed face, red below and silver above */
  rome: { sets: [['head', 'mid', 'head']], paint: { skirt: '#8f1a22', wall: '#c8202c', band: '#2a2f36', eaves: '#c4cad1', roof: '#9aa3ac', door: '#b7bec6', lines: [[0.94, 1.02, '#e9edf0']], nose: { 2: { 0: '#c8202c', 1: '#c8202c', 2: '#c8202c', 3: '#c8202c', 4: '#c8202c' }, 3: { 0: '#c4cad1', 1: '#c8202c', 2: '#c8202c', 3: '#c8202c', 4: '#c8202c' }, 4: { 0: '#aab2bb', 3: '#c8202c', 4: '#c8202c' }, 5: { 0: '#aab2bb', 3: '#c8202c', 4: '#c8202c' } } }, cars: {
    head: { len: 6.1, nose: 'arrow', pane: [1, 2], wide: true, doors: [-2.1], lamps: [[0.4, 0.68, 0.24]], boxes: [-1.3], cab: 0.55 },
    mid: { len: 5.2, doors: [-1.7, 1.7], boxes: [0.9], arm: -0.7 } } },
  /* the bullet train: a very long flat beak, small windows, two blue lines below them */
  kyoto: { sets: [['head', 'mid', 'head']], paint: { skirt: '#c9d2dc', wall: '#fafcfd', band: '#fafcfd', eaves: '#fafcfd', roof: '#e3e9ee', door: '#eef3f6', lines: [[0.74, 0.88, '#1c4fae'], [0.66, 0.695, '#1c4fae']] }, cars: {
    head: { len: 6.6, nose: 'duck', pane: [1], wide: false, doors: [-2.4], rows: [[1.16, 1.44]], pitch: 0.42, lamps: [[0.56, 0.72, 0.26]], cab: 0.45, wheels: [-2.25, 0.1] },
    mid: { len: 4.6, doors: [-1.4, 1.4], rows: [[1.16, 1.44]], pitch: 0.42, arm: 0, boxes: [1.1] } } },
  /* a heavy diesel engine and coaches in blue, white and gold along the Nile */
  cairo: { sets: [['loco', 'coach', 'coach', 'coach']], paint: { skirt: '#34506e', wall: '#2467a8', band: '#f2ecdc', eaves: '#f2ecdc', roof: '#b9b4a6', door: '#1d4f86', lines: [[0.96, 1.04, '#e0a526']] }, cars: {
    loco: { len: 4.8, shape: 'square', nose: 'flat', bare: true, rows: 0, pane: [1], wide: true, wheels: [-1.35, 1.1], under: true, lamps: [[0.58, 0.72, 0.22]], paint: { wall: '#2467a8', band: '#2467a8', eaves: '#f2ecdc', roof: '#6d7681', lines: [[0.62, 0.86, '#e0a526'], [0.86, 0.92, '#f2ecdc'], [0.36, 0.48, '#c9302c']], nose: TIP('#2467a8') },
      more(k, front, back) { for (const e of [-1, 1]) { k.lit(-0.98, () => k.box(e * 0.95, 1.14, front - 0.42, 0.03, 0.4, 0.5, '#33454f')); for (let i = 0; i < 5; i++) k.box(e * 0.95, 1.12, back + 0.55 + i * 0.44, 0.04, 0.42, 0.3, '#1b4a7c'); } for (const z of [-1.3, -0.35]) { k.cyl(0, 2.14, z, 0.34, 0.36, 0.07, 10, '#50585f'); k.cyl(0, 2.21, z, 0.26, 0.26, 0.02, 8, '#2f343b'); } k.box(0.3, 2.12, 0.5, 0.18, 0.2, 0.26, '#3a4047'); k.lit(-2.3, () => k.box(0, 1.98, front + 0.18, 0.3, 0.1, 0.08, '#fff4cf')); } },
    coach: { len: 4.25, shape: 'square', bare: true, doors: [-1.22, 1.22], boxes: [0], under: true } } },
  /* red and gold round a black face */
  hongkong: { sets: [['head', 'mid', 'head']], paint: { skirt: '#8d959e', wall: '#e9ecef', band: '#1f242b', eaves: '#c8202c', roof: '#a7afb8', door: '#dfe3e7', lines: [[0.62, 0.8, '#c8202c'], [0.8, 0.84, '#e0a93a']], nose: { 1: { 1: '#c8202c', 2: '#c8202c', 3: '#c8202c', 4: '#c8202c' }, 2: { 0: '#c8202c', 1: '#1f242b', 2: '#1f242b', 3: '#c8202c', 4: '#c8202c' }, 3: { 0: '#c8202c', 1: '#1f242b', 2: '#1f242b', 3: '#1f242b', 4: '#c8202c' }, 4: { 0: '#c8202c', 3: '#1f242b', 4: '#c8202c' }, 5: { 0: '#c8202c', 3: '#1f242b', 4: '#c8202c' } } }, cars: {
    head: { len: 6.1, nose: 'comet', pane: [1, 2], wide: true, doors: [-2.1], lamps: [[0.5, 0.7, 0.26]], boxes: [-1.4], cab: 0.5 },
    mid: { len: 5.2, doors: [-1.7, 1.7], boxes: [0.9], arm: -0.7 } } }
};
const trainsOf = () => TRAINS[CITY.id];
/* every vehicle of this city as [name, kit], and what scripts/rail.gd has to know about them */
function railModels() {
  const T = trainsOf(), out = []; let i = 0; for (const n in T.cars) for (const [w, end] of [[0, ''], [1, '_open'], [2, '_doors']]) { const c = T.cars[n]; if (w && !(c.doors || []).length) continue; const k = new Kit(500 + i++); buildRailcar(k, T, c, w); out.push([`train_${n}${end}`, k]); }
  return out;
}
const railData = () => { const T = trainsOf(); return { sets: T.sets, cars: Object.fromEntries(Object.entries(T.cars).map(([n, c]) => [n, { len: c.len, doors: c.doors || [] }])) }; };
