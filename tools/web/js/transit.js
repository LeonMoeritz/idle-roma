/* Roma Termini and Fiumicino airport. s = -1 is the empty site, 0 to 5 the stars they have.
   Both are modelled in the frame of their own plot, with the front facing +z (station) or -z (airport). */
const TR = { glass: '#9fd8ea', steel: '#e9eef2', dark: '#4a5566', stone: '#f6e3bd', trim: '#fff6e4', green: '#2f8f5b', red: '#c9372f' };

/* embankment and three tracks, running out to the horizon */
function buildRails(k) {
  const far = -300; k.quad([-8.4, 0.06, -9], [8.4, 0.06, -9], [8.4, 0.06, far], [-8.4, 0.06, far], '#b3a294'); for (const s of [-1, 1]) k.quad([s * 8.4, 0.06, -9], [s * 8.4, 0.06, far], [s * 11, -1.6, far], [s * 11, -1.6, -9], '#9dbd5c');
  for (const x of [-5, 0, 5]) { for (const r of [-0.62, 0.62]) k.box(x + r, 0.12, (far + 1) / 2, 0.12, 0.14, -far + 1, '#6d6a78'); for (let z = 0; z > -130; z -= 1.3) k.quad([x - 1, 0.115, z], [x + 1, 0.115, z], [x + 1, 0.115, z - 0.42], [x - 1, 0.115, z - 0.42], '#86604a'); }
  for (let z = -22; z > -130; z -= 16) { for (const x of [-7.6, 7.6]) k.cyl(x, 0, z, 0.08, 0.12, 4.4, 5, TR.dark); k.box(0, 4.3, z, 15.4, 0.14, 0.14, TR.dark); }
}
function buildScaffold(k, x) { for (const a of [-3, 0, 3]) for (const z of [-1, 1]) k.cyl(x + a, 0, z, 0.08, 0.08, 3.4, 5, C.wood); for (const y of [1.2, 2.4]) k.box(x, y, 0, 6.6, 0.12, 2.4, C.ochre); }
function buildTermini(k, s) {
  k.box(0, -1.4, -0.4, 27, 1.44, 21, s < 0 ? '#b98a55' : '#ead6b0');
  if (s < 0) { k.rubble(-7, 3, 3, 9, C.trav); k.rubble(7, -2, 3, 8, C.travDark); buildScaffold(k, 0); for (const x of [-12.8, -6.4, 0, 6.4, 12.8]) k.box(x, 0, 9.6, 0.2, 1, 0.2, C.wood); for (const y of [0.35, 0.75]) k.box(0, y, 9.6, 25.8, 0.14, 0.1, y > 0.5 ? C.red : C.white); return; }
  const H = 3 + Math.min(3, s) * 0.55 + (s > 3 ? 0.6 : 0), W = 15 + Math.min(4, s) * 2.2, gold = s >= 5, metal = gold ? C.gold : TR.steel;
  /* head house: a travertine front with a clock in the middle */
  k.box(0, 0.04, 3.4, W, H, 5, TR.stone); k.box(0, 0.04, 3.4, W + 0.2, 0.5, 5.2, '#a5402f'); k.box(0, H, 3.4, W + 0.6, 0.35, 5.6, gold ? C.gold : TR.trim); const n = Math.round(W / 1.9);
  for (let i = 0; i < n; i++) { const x = (i + 0.5) / n * W - W / 2; if (Math.abs(x) < 2.6) continue; k.box(x, 0.1, 5.93, 1.25, 1.9, 0.12, TR.trim); k.lit(dusk(0.02, 0.3), () => k.box(x, 0.12, 5.98, 0.95, 1.7, 0.12, '#4b6f86')); if (H > 4) k.lit(dusk(0.02, 0.6), () => k.box(x, 2.9, 5.93, 0.9, 0.8, 0.12, '#4b6f86')); }
  for (const e of [-1, 1]) for (const z of [1.9, 3.4, 4.9]) for (let y = 1; y < H - 1; y += 1.7) k.lit(dusk(0.02, 0.6), () => k.box(e * W / 2, y, z, 0.12, 0.9, 0.8, '#4b6f86')); for (const x of [-1, 1]) k.box(x * W * 0.32, H + 0.35, 3.4, W * 0.22, 0.4, 3, TR.glass);
  k.box(0, 0.04, 3.6, 4.2, H + 1.3, 5.3, '#e9b26c'); k.gable(0, H + 1.34, 3.6, 4.6, 1, 5.5, gold ? C.gold : C.terra); k.cyl(0, H + 0.4, 6.24, 0.78, 0.78, 0.14, 16, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 0.4, 6.42, 0.09, 0.55, 0.05, C.dark); k.box(0.17, H + 0.4, 6.42, 0.42, 0.09, 0.05, C.dark); k.box(0, 0.1, 6.24, 2.4, 2.2, 0.12, C.dark);
  if (s >= 3) for (let i = 0; i < 12; i++) { const a = (i / 12 - 0.5) * W, b = ((i + 1) / 12 - 0.5) * W; k.quad([a, 3.3, 6], [b, 3.3, 6], [b, 2.75, 8.6], [a, 2.75, 8.6], i % 2 ? TR.steel : TR.trim); if (i % 3 === 1) k.cyl(a, 0.04, 8.2, 0.09, 0.09, 2.8, 5, TR.dark); }
  for (const x of [-12.2, 12.2]) { k.lamp(x, 8.8, 2.8, 0.04); if (s >= 2) k.tree(x, 5.6, 0.95, 0.04); }
  /* platforms beside the tracks, under shelters at first, later under one glass hall */
  const long = 14 + s; for (const x of [-7.6, -2.5, 2.5, 7.6]) { const wd = Math.abs(x) > 5 ? 1.6 : 2.6; k.box(x, 0.04, 1 - long / 2, wd, 0.62, long, '#d9c9ae'); k.box(x, 0.64, 1 - long / 2, wd + 0.1, 0.05, long + 0.1, TR.trim); k.lamp(x, 1.6 - long, 2, 0.66); }
  if (s < 2) for (const x of [-2.5, 2.5]) { const l = 6 + s * 3; for (let z = 0; z <= l; z += 3) k.cyl(x, 0.66, -z, 0.09, 0.09, 2.2, 5, TR.green); k.gable(x, 2.8, -l / 2, 3.2, 0.7, l + 1, C.terra); }
  else {
    const l = [0, 0, 7.5, 11, 12.5, 13.5][s], r = 9.4, up = [0, 0, 4.4, 5.2, 6.4, 7.4][s], N = 10, bays = Math.round(l / 1.8), P = (i, z, g = 0) => { const a = Math.PI * i / N; return [-Math.cos(a) * (r + g), 0.9 + Math.sin(a) * (up + g), z]; }, at = (b) => 0.9 - b * l / bays;
    for (let b = 0; b < bays; b++) for (let i = 0; i < N; i++) if (i !== 4 && i !== 5) k.lit(-1.25, () => k.quad(P(i, at(b)), P(i + 1, at(b)), P(i + 1, at(b + 1)), P(i, at(b + 1)), i % 2 ? TR.glass : '#b8e4f0'));   // open along the top, so the trains can be seen
    for (let b = 0; b <= bays; b++) for (let i = 0; i < N; i++) k.beam(P(i, at(b), 0.08), P(i + 1, at(b), 0.08), b === 0 || b === bays ? 0.24 : 0.13, metal); for (const i of [2, 4, 6, 8]) k.beam(P(i, 0.9, 0.1), P(i, 0.9 - l, 0.1), 0.15, metal); for (const x of [-r, r]) k.box(x, 0.04, 0.9 - l / 2, 0.5, 1, l, TR.stone);
  }
  if (s >= 4) for (const x of [-W / 2 + 0.8, W / 2 - 0.8]) k.flag(x, H + 0.35, 5, 2.4, '#2f9e57', { stripe: C.white }); if (gold) for (const x of [-4.4, 4.4]) k.statue(x, H + 0.35, 5.2, 1.1, C.gold, { pose: 'raise', wings: C.gold });
  k.mark(0, 2.6, 8.5, '#ffd08a', 1.5); if (s >= 2) k.mark(0, 4, -4, '#ffe2ae', 2);
}
function buildPlane(k, main = TR.green, tail = TR.red) {   // nose towards +z, wheels at y = 0
  const g = { rx: Math.PI / 2 }; k.cyl(0, 1.15, -3.1, 0.62, 0.62, 6, 10, C.white, g); k.ball(0, 1.15, 2.9, 0.62, C.white, { sz: 1.7 }); k.cyl(0, 1.15, -5, 0.62, 0.16, 1.9, 10, C.white, g); k.ball(0, 1.42, 3.2, 0.36, TR.dark, { sz: 1.2 });
  for (const s of [-1, 1]) {
    k.box(s * 0.6, 0.95, -0.1, 0.05, 0.16, 5.6, main); for (let i = 0; i < 8; i++) k.lit(-1.4, () => k.box(s * 0.61, 1.28, -2.2 + i * 0.6, 0.05, 0.2, 0.26, '#7fb8cc'));
    k.quad([s * 0.4, 0.95, 1.1], [s * 5, 1.25, -1.6], [s * 5, 1.25, -2.4], [s * 0.4, 0.95, -1.3], '#eef2f5'); k.box(s * 5, 1.2, -2, 0.08, 0.6, 0.6, main); k.cyl(s * 2, 0.62, -0.9, 0.32, 0.32, 1.3, 8, main, g); k.quad([s * 0.1, 1.4, -3.4], [s * 1.9, 1.55, -4.4], [s * 1.9, 1.55, -4.9], [s * 0.1, 1.4, -4.5], '#dfe6ec'); k.cyl(s * 0.5, 0.18, -0.6, 0.18, 0.18, 0.16, 7, TR.dark, { rz: Math.PI / 2 });
  }
  k.box(0, 1.5, -4.1, 0.12, 1.7, 1.2, main, { rx: -0.35 }); k.box(0, 2.3, -4.4, 0.14, 0.7, 1.05, tail, { rx: -0.35 }); k.cyl(0, 0.18, 2.3, 0.16, 0.16, 0.14, 7, TR.dark, { rz: Math.PI / 2 });
}
function buildTrain(k) {   // three cars, the front at z = 0 pointing to +z
  for (let c = 0; c < 3; c++) k.at(0, 0, -c * 5.1 - 2.4, c === 2 ? Math.PI : 0, () => {
    k.box(0, 0.45, 0, 1.9, 1.75, 4.8, C.white); k.box(0, 0.4, 0, 1.96, 0.5, 4.86, TR.red); k.box(0, 2.2, 0, 1.6, 0.16, 4.5, '#aab4bf'); k.box(0, 0.2, 0, 1.5, 0.3, 4, TR.dark); for (const s of [-1, 1]) for (let i = 0; i < 4; i++) k.lit(-1.5, () => k.box(s * 0.95, 1.25, -1.65 + i * 1.1, 0.08, 0.6, 0.75, '#7fb8cc'));
    if (c === 1) { k.beam([0, 2.3, 0.5], [0, 3.4, 0], 0.07, TR.dark); k.box(0, 3.4, 0, 1.3, 0.07, 0.12, TR.dark); return; }
    k.box(0, 0.45, 2.5, 1.7, 1.1, 0.5, TR.red, { taper: 0.8 }); k.box(0, 1.35, 2.42, 1.5, 0.7, 0.16, TR.dark); k.lit(-2, () => { for (const x of [-0.55, 0.55]) k.box(x, 0.75, 2.75, 0.24, 0.18, 0.06, '#fff2c4'); });
  });
}
/* the frame sits in the middle of the terminal; the apron lies behind it, then the taxiway and the runway at z = 27 */
function buildAirport(k, s) {
  k.box(-15, -1.5, 17.5, 82, 1.52, 51, '#97c950');
  if (s < 0) { k.box(0, -1.4, 0, 34, 1.44, 13, '#b98a55'); k.rubble(-8, 0, 3.4, 9, C.trav); buildScaffold(k, 5); for (const y of [0.35, 0.75]) k.box(0, y, -6.6, 34, 0.14, 0.1, y > 0.5 ? C.red : C.white); k.box(-15, 0, 27, 74, 0.06, 8.4, '#c9b27a'); }
  k.cyl(24, 0, 20, 0.07, 0.1, 3.2, 5, C.white); k.wave(0.05, () => k.cyl(24.8, 3, 20, 0.12, 0.32, 1.5, 7, '#ff8a3c', { rz: Math.PI / 2 })); if (s < 0) return;
  k.box(-6, 0, 11, 60, 0.12, 10.5, '#c9c3bd'); k.box(-15, 0, 27, 78, 0.12, 8.4, '#77727e'); for (const x of [-31, 18]) k.box(x, 0, 19.5, 6, 0.11, 8, '#a8a2a4');
  for (let x = -46; x <= 16; x += 6) k.box(x, 0.12, 27, 3, 0.04, 0.36, C.white); for (const x of [-52, 22]) for (let i = 0; i < 6; i++) k.box(x, 0.12, 24.2 + i * 1.12, 2.6, 0.04, 0.5, C.white); for (let x = -52; x <= 23; x += 7.5) for (const z of [22.4, 31.6]) k.lit(-2.2, () => k.box(x, 0.02, z, 0.24, 0.24, 0.24, '#ffe9a3')); for (let x = -30; x <= 20; x += 5) k.box(x, 0.12, 15.6, 2.4, 0.04, 0.16, C.gold);
  /* terminal: longer and higher with every star */
  const W = [12, 17, 22, 27, 32, 35][s], H = [2.8, 3.1, 3.5, 3.9, 4.4, 4.8][s], gold = s >= 5, trim = gold ? C.gold : TR.green, n = Math.round(W / 1.6), N = 14; k.box(0, 0, -0.5, W + 2, 0.12, 12.6, '#e9dcc2'); k.box(0, 0.1, 0, W, H, 7.4, s < 2 ? TR.stone : TR.steel); k.box(0, 0.1, 0, W + 0.1, 0.45, 7.5, s < 2 ? '#a5402f' : '#8fa3b5');
  for (let i = 0; i < n; i++) for (const z of [-3.72, 3.72]) k.lit(dusk(0.02, 0.25), () => k.box((i + 0.5) / n * W - W / 2, 0.75, z, W / n - 0.3, H - 1.5, 0.12, i % 2 ? '#5f97b0' : '#6ea6bd'));
  if (s < 2) k.hip(0, H + 0.1, 0, W + 1, 1.3, 8.6, C.terra); else for (let i = 0; i < N; i++) {
    const f = (j) => [(j / N - 0.5) * (W + 1.6), H + 0.5 + Math.abs(Math.sin(j / N * Math.PI * (s >= 4 ? 4 : 3))) * (0.7 + s * 0.12)], [a, y] = f(i), [b, q] = f(i + 1);
    k.quad([a, y, -5], [b, q, -5], [b, q, 4.8], [a, y, 4.8], gold && i % 2 ? '#ffd968' : i % 2 ? '#ffffff' : '#dfe8ee'); for (const z of [4.8, -5]) k.beam([a, y, z], [b, q, z], 0.22, trim); k.quad([a, H, 3.6], [b, H, 3.6], [b, q, 3.6], [a, y, 3.6], TR.glass); k.quad([b, H, -3.6], [a, H, -3.6], [a, y, -3.6], [b, q, -3.6], TR.glass);
  }
  k.box(0, 0.1, -4.4, 3.4, 2.4, 1.6, TR.green); k.box(0, 0.12, -5.22, 2.2, 1.9, 0.12, TR.dark); for (const x of [-W / 2 - 0.2, W / 2 + 0.2]) k.lamp(x, -6, 2.7, 0.08);
  /* control tower */
  const th = 5.6 + s * 0.9, tx = -W / 2 - 4; k.cyl(tx, 0, 0.5, 0.8, 1.15, th, 9, C.white); k.cyl(tx, th * 0.5, 0.5, 1, 1.04, 0.5, 9, TR.red); k.cyl(tx, th, 0.5, 1.9, 1, 0.7, 9, TR.steel); k.lit(-1.5, () => k.cyl(tx, th + 0.7, 0.5, 2, 1.75, 1, 9, '#7fc4dc')); k.cyl(tx, th + 1.7, 0.5, 1.2, 2.1, 0.4, 9, trim); k.cyl(tx, th + 2.1, 0.5, 0.04, 0.07, 1.7, 5, TR.dark); k.lit(-2.5, () => k.ball(tx, th + 3.8, 0.5, 0.17, '#ff5a4a', { detail: 0 }));
  /* parked planes and the bridges that lead to them */
  const stand = [-1, -13, 11], livery = [[TR.green, TR.red], ['#2f62c9', C.gold], ['#7d2f86', C.pink]]; for (let i = 0; i < Math.min(3, Math.ceil(s / 2 + 0.5)); i++) { const x = stand[i]; if (Math.abs(x) > W / 2 + 3) continue; k.at(x, 0.12, 10.6, Math.PI, () => buildPlane(k, ...livery[i])); if (s >= 3) { k.box(x + 1.6, 1.1, 5.4, 0.9, 1, 3.6, TR.steel); k.box(x + 1.6, 1.4, 5.4, 0.96, 0.4, 3.4, TR.glass); k.cyl(x + 1.6, 0, 6.9, 0.1, 0.14, 1.1, 5, TR.dark); } }
  if (s >= 1) for (let i = 0; i < 2 + s; i++) { const x = 19 + (i % 3) * 1.9, z = 7 + Math.floor(i / 3) * 1.8; k.box(x, 0.2, z, 1.4, 0.5, 0.9, i ? C.gold : TR.green); k.box(x - 0.3, 0.7, z, 0.5, 0.45, 0.8, TR.dark); }
  if (s >= 4) for (const x of [-W / 2 + 2, W / 2 - 2]) k.flag(x, 0.1, -6.2, 5.4, '#2f9e57', { stripe: C.white, w: 1.5, fh: 0.9 });
  k.mark(0, 2.4, -6, '#ffd08a', 1.5); k.mark(-6, 3, 9, '#fff0cc', 2); k.mark(9, 3, 9, '#fff0cc', 1.8);
}
/* x, z, ry = middle of the plot and the way it is turned; box = the ground it takes: middle in the own frame, width, depth;
   costs = opening, then each of the five stars; node = the street node where its passengers appear */
const TRANSIT = { rome: [
  { id: 'termini', name: 'Roma Termini', kind: 'train', x: 115.5, z: -13, ry: -Math.PI / 2, box: [0, -0.4, 27, 21], tall: [3, 6, 6.6, 7.2, 7.8, 8.6, 9.6], node: 'termini', glow: '#ffd9a0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11],
    text: 'Trains bring guests from all over Italy.', build: buildTermini },
  { id: 'airport', name: 'Fiumicino Airport', kind: 'plane', x: -84, z: 90, ry: 0, box: [-3, 0, 48, 14], tall: [3, 9, 10, 11, 12, 13, 14], node: 'airport', glow: '#dfeaff', costs: [2.5e5, 5e6, 2e8, 8e9, 3e11, 1e13],
    text: 'Planes bring guests from all over the world.', build: buildAirport }
] };
