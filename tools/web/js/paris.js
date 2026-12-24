/* Paris: five attractions, the street plan, Haussmann houses and the lavender country around it.
   Stages: old, repaired, restored, grand, royal. */
Object.assign(PLOTS, {
  moulin: { w: 15, d: 13, rf: 4, rb: 3, tone: 'paris' }, arc: { w: 15, d: 12, rf: 4.5, rb: 4.5, tone: 'paris' }, dame: { w: 14, d: 24, rf: 3, rb: 6.4, tone: 'paris' },
  louvre: { w: 27, d: 21, rf: 5, rb: 3, tone: 'paris' }, eiffel: { w: 23, d: 23, rf: 6.5, rb: 6.5, tone: 'paris' }
});
const PA = { stone: '#efe1c4', stoneD: '#d5c29d', stoneL: '#faf1dc', zinc: '#7f92ab', zincD: '#647891', iron: '#93705a', ironD: '#745644', bleu: '#2c55b8', rouge: '#d4303a', copper: '#6fb7a2' };
const tricolore = (k, x, y, z, h, w = 1.5, ry = 0) => { k.cyl(x, y, z, 0.05, 0.07, h, 5, C.iron); k.ball(x, y + h, z, 0.12, C.gold, { detail: 0 }); k.at(x, y + h - w * 0.68, z, ry, () => [PA.bleu, '#ffffff', PA.rouge].forEach((c, i) => { const a = i * w / 3, b = (i + 1) * w / 3, f = (q) => 0.02 + q * 0.12; k.quad([a, 0, 0], [b, 0, 0], [b, w * 0.62, 0], [a, w * 0.62, 0], c, f); })); };

/* ---------- 1 Moulin Rouge, 15 x 13 ---------- */
function sails(k, R, cloth, spar, bulbs) {
  for (let i = 0; i < 4; i++) k.at(0, 0, 0, 0, () => {
    k.box(0, 0, 0, 0.17, R, 0.14, spar); if (cloth) k.box(0.44, R * 0.24, 0, 0.8, R * 0.74, 0.05, cloth); for (let j = 0; j < 5; j++) k.box(0.44, R * (0.24 + j * 0.18), 0.04, 0.88, 0.08, 0.08, spar); k.box(0.86, R * 0.24, 0.03, 0.08, R * 0.74, 0.08, spar);
    if (bulbs) k.lit(0.95, () => { for (let j = 0; j < 7; j++) k.ball(0, R * (0.16 + j * 0.135), 0.12, 0.11, '#fff2a8', { detail: 0 }); });
  }, 1, 0, i * Math.PI / 2 + 0.3);
  k.cyl(0, 0, -0.2, 0.3, 0.34, 0.5, 8, C.gold, { rx: Math.PI / 2 });
}
function mill(k, out, x, y, z, h, o) {
  const r = h * 0.3; k.cyl(x, y, z, r * 0.72, r, h, 8, o.wall, { ry: 0.39 }); for (const [q, t] of [[0, 1.05], [0.46, 0.93], [0.94, 0.82]]) k.cyl(x, y + h * q, z, r * t, r * t * 1.03, h * 0.06, 8, o.trim, { ry: 0.39 });
  k.dome(x, y + h, z, r * 0.8, r * 0.8, 8, o.cap || o.trim); k.ball(x, y + h + r * 0.85, z, 0.16, C.gold, { detail: 0 });
  for (const q of [0.2, 0.62]) k.lit(o.lit || 0, () => k.box(x, y + h * q, z + r * (0.9 - q * 0.22), r * 0.42, h * 0.15, 0.16, o.lit ? '#ffd87a' : C.dark));
  if (o.sail !== undefined) spinner(k, out, x, y + h * 0.97, z + r * 1.05, 0, o.speed || 0.5, (q) => sails(q, h * (o.reach || 0.78), o.sail, o.spar, o.bulbs));
}
function buildMoulin(k, s, out) {
  plaza(k, 'moulin', s); const red = s >= 4 ? '#dc2a36' : s >= 3 ? '#cf2f39' : '#b9474a';
  if (s === 1) {
    mill(k, out, -1.2, 0.1, -1.8, 4.4, { wall: '#b7a188', trim: '#8d7560', cap: '#7b6655' });
    k.at(-1.2, 4.3, -0.4, 0, () => { k.box(0, 0, 0, 0.16, 2.8, 0.14, C.woodDark); k.box(0.4, 1, 0, 0.7, 0.07, 0.07, C.woodDark); k.box(0.36, 1.7, 0, 0.6, 0.07, 0.07, C.woodDark); }, 1, 0, 0.5); k.at(-1.2, 4.3, -0.4, 0, () => k.box(0, 0, 0, 0.16, 2, 0.14, C.woodDark), 1, 0, 2.1); k.box(1.6, 0.16, 0.6, 0.16, 0.14, 2.6, C.woodDark, { ry: 1 });
    k.box(3, 0.1, -2.6, 3.4, 1.7, 2.8, '#c9b394'); k.gable(3, 1.8, -2.6, 3.8, 1.1, 3.1, '#8a6a4f'); k.box(3, 0.1, -1.15, 0.9, 1.2, 0.1, C.woodDark); k.rubble(-4.6, 0.4, 1.6, 8, '#a9977f'); k.bush(5.6, -3.6, 1.3); k.bush(-5, -3.8, 1.5); k.tree(-5.6, -1.6, 0.9); out.h = 7.4; return;
  }
  const W = [0, 0, 7, 11, 12.4, 12.8][s], H = [0, 0, 2.6, 3.4, 4.2, 4.4][s], wall = s >= 4 ? '#fbe6c6' : '#f2dcb8', mh = [0, 0, 4, 4.6, 5.2, 5.8][s];
  k.box(0, 0.1, -2.6, W, H, 5, wall); k.box(0, 0.1, -2.6, W + 0.2, 0.5, 5.2, PA.stoneD);
  if (s === 2) { k.gable(-2.2, H, -2.6, 2.6, 1, 5.2, PA.zinc); k.gable(2.2, H, -2.6, 2.6, 1, 5.2, PA.zinc); k.box(0, 0.1, -0.05, 1.2, 1.7, 0.16, C.woodDark); windows(k, -2.5, 2.5, 2, 0.9, -0.08, 0.8, 1, { frame: '#e8d3ae' }); k.box(0, 1.95, 0.4, 2, 0.1, 1.1, red, { rx: 0.35 }); }
  else {
    /* red show front with the big sign */
    k.box(0, 0.1, -0.1, W * 0.62, H + 0.5, 0.5, red); k.box(0, H - 1.05, 0.2, W * 0.6, 1.3, 0.16, '#3b121c'); k.lit(0.9, () => lettering(k, 'MOULIN ROUGE', 0, H - 0.85, 0.32, W * 0.58 / 48, s >= 4 ? '#fff0a0' : '#ffdf8e'));
    k.box(0, H + 0.6, -0.1, W * 0.62 + 0.4, 0.22, 0.8, s >= 5 ? C.gold : '#f7d9a0');
    for (const x of [-1.3, 0, 1.3]) k.arch(x, 0.12, 0.2, 1.2, 2.1, 0.2, 0.86, 1.7, s >= 5 ? C.gold : '#f7d9a0', { back: '#4a1722', seg: 5 });
    k.box(0, 2.15, 1, W * 0.6, 0.18, 1.9, red); k.box(0, 2.02, 1.95, W * 0.6 + 0.1, 0.42, 0.12, s >= 4 ? C.gold : '#f7d9a0'); for (const x of [-1, 1]) k.cyl(x * W * 0.27, 0.1, 1.8, 0.08, 0.1, 2, 6, C.gold);
    if (s >= 4) k.lit(0.95, () => { for (let i = 0; i < 15; i++) k.ball(-W * 0.29 + i * W * 0.58 / 14, 2.23, 2.04, 0.1, '#fff2a8', { detail: 0 }); });
    for (const d of [-1, 1]) { const x = d * W * 0.405, w = W * 0.19; for (let f = 0; f < (s >= 4 ? 2 : 1); f++) windows(k, x - w * 0.22, x + w * 0.22, 2, 0.9 + f * 1.75, -0.08, 0.5, 1.05, { frame: C.marble, lit: s >= 4 && (f || d > 0) }); mansard(k, x, H + 0.1, -2.6, w + 0.5, 5.4, 1.5, 0.5, PA.zinc, PA.zincD); k.box(x, H + 0.45, -0.15, 0.7, 0.75, 0.6, C.marble); k.box(x, H + 0.55, 0.17, 0.42, 0.5, 0.06, '#ffd87a'); }
    k.box(0, H + 0.1, -2.8, W * 0.62, 0.5, 4.8, PA.zincD);
  }
  const top = s === 2 ? H + 0.1 : H + 0.6; k.cyl(0, top - 0.1, -2.6, mh * 0.34, mh * 0.36, 0.35, 8, s >= 4 ? C.gold : '#e7cfa2', { ry: 0.39 });
  mill(k, out, 0, top, -2.6, mh, { wall: red, trim: s >= 5 ? C.gold : s >= 3 ? '#f7d9a0' : '#8c3136', sail: s >= 5 ? '#ff5a52' : s >= 4 ? '#ef4a48' : '#f3e2c4', spar: s >= 4 ? '#a81f2d' : C.woodDark, speed: s === 2 ? 0.35 : 0.55, bulbs: s >= 4, lit: s >= 3 ? 0.6 : 0 }); out.h = top + mh * 1.35;
  if (s >= 3) { k.lamp(-5.6, 3.4); k.lamp(5.6, 3.4); for (const d of [-1, 1]) { k.pot(d * 2.5, 0.12, 2.6, 1.2, C.pink); } }
  if (s >= 4) { /* poster columns and cafe tables */ for (const d of [-1, 1]) { k.cyl(d * 4.9, 0.1, 1.6, 0.5, 0.55, 2.1, 8, '#2f6b52'); k.cyl(d * 4.9, 0.75, 1.6, 0.54, 0.54, 1, 8, d > 0 ? '#ffd87a' : '#f6b0a0'); k.cyl(d * 4.9, 2.2, 1.6, 0.35, 0.72, 0.25, 8, '#2f6b52'); k.dome(d * 4.9, 2.45, 1.6, 0.36, 0.45, 8, '#2f6b52'); } tricolore(k, -W / 2 + 0.6, H + 1.5, -1, 2, 1.1); tricolore(k, W / 2 - 0.6, H + 1.5, -1, 2, 1.1); }
  if (s >= 5) { for (const d of [-1, 1]) { k.statue(d * 3.9, 0.12, 3.6, 1, C.gold, { wings: C.gold, pose: 'raise', ry: d * -0.3 }); brazier(k, d * 6.2, 1, out); gardenBed(k, d * 5.2, -5.4, 2.6, 1, 8, [C.pink, '#ffffff', '#ff4f5e']); } k.box(0, 0.13, 3.4, 2, 0.05, 3.2, C.red); }
}

/* ---------- 2 Arc de Triomphe, 15 x 12 ---------- */
function buildArc(k, s, out) {
  plaza(k, 'arc', s); const st = s >= 4 ? '#fdf3de' : s === 3 ? PA.stoneL : PA.stone, tr = s >= 4 ? '#e9d3a8' : PA.stoneD;
  if (s === 1) {
    for (const [x, z, h] of [[-2.9, 1.1, 3.4], [2.9, 1.1, 2.2], [-2.9, -1.3, 2.5], [2.9, -1.3, 4]]) { k.box(x, 0.1, z, 2.2, h, 1.7, PA.stone); k.box(x, 0.1, z, 2.5, 0.5, 2, PA.stoneD); k.box(x - 0.5, h + 0.1, z, 0.9, 0.4, 1.3, PA.stoneD); }
    for (const x of [1.4, 4.4]) for (const z of [-2.8, 0.2]) k.cyl(x, 0.1, z, 0.07, 0.07, 4.8, 5, C.woodDark); for (const y of [1.6, 3.2]) { k.box(2.9, y, -2.6, 3.4, 0.1, 0.8, C.wood); k.box(4.4, y, -1.3, 0.8, 0.1, 3.2, C.wood); } k.beam([1.4, 0.2, -2.8], [4.4, 3.2, -2.8], 0.08, C.woodDark);
    k.rubble(-0.2, 2.6, 2, 10, PA.stoneD); for (const [x, z] of [[5.6, 2.6], [5.2, 3.6], [6, 3.3]]) k.box(x, 0.1, z, 1, 0.7, 0.8, PA.stoneL, { ry: x }); k.box(5.6, 0.8, 3.1, 1, 0.7, 0.8, PA.stone, { ry: 0.3 }); k.bush(-5.6, -2.8, 1.3); k.bush(-5.4, 2.4, 1); out.h = 5.4; return;
  }
  const W = [0, 0, 8.2, 9.2, 9.8, 10][s], D = [0, 0, 3.8, 4.6, 5, 5][s], A = [0, 0, 5.6, 6.8, 7.4, 7.6][s], ow = W * 0.36, pier = (W - ow) / 2, px = ow / 2 + pier / 2;
  for (const d of [-1, 1]) k.box(d * px, 0.1, 0, pier + 0.5, 0.7, D + 0.5, tr);
  k.arch(0, 0.1, 0, W, A, D, ow, A * 0.82, st, { seg: 8 }); k.box(0, A + 0.05, 0, W + 0.5, 0.35, D + 0.5, tr); out.h = A + 2;
  for (const d of [-1, 1]) k.arch(d * (W / 2 + 0.02), 0.8, 0, D * 0.8, A * 0.72, 0.22, D * 0.36, A * 0.52, tr, { ry: d * Math.PI / 2, back: '#8d7a60', seg: 6 });
  if (s === 2) { k.box(0, A + 0.4, 0, W, 0.5, D, st); k.lamp(-5.8, 3.4); k.lamp(5.8, 3.4); return; }
  /* frieze, attic and mouldings */
  k.box(0, A + 0.4, 0, W + 0.1, 0.8, D + 0.1, st); for (const z of [D / 2 + 0.08, -D / 2 - 0.08]) for (let i = 0; i < 12; i++) k.box(-W / 2 + (i + 0.5) * W / 12, A + 0.5, z, 0.34, 0.58, 0.1, tr); k.box(0, A + 1.2, 0, W + 0.9, 0.3, D + 0.9, tr); k.box(0, A + 1.5, 0, W - 0.1, 1.5, D - 0.1, st); k.box(0, A + 3, 0, W + 0.5, 0.3, D + 0.5, tr); out.h = A + 4.6;
  for (const z of [1, -1]) { k.arch(0, 0.1, z * (D / 2 + 0.04), ow + 0.7, A * 0.87, 0.14, ow, A * 0.82, tr, { seg: 8 }); for (const d of [-1, 1]) { k.box(d * px, A * 0.52, z * D / 2, pier * 0.72, 0.16, 0.2, tr); k.box(d * px, A * 0.6, z * D / 2, pier * 0.72, A * 0.24, 0.14, tr); } }
  for (let i = 0; i < 10; i++) for (const z of [1, -1]) { const x = -W / 2 + (i + 0.5) * W / 10; k.cyl(x, A + 2.2, z * (D / 2 - 0.05) - (z < 0 ? 0.1 : 0), 0.3, 0.3, 0.12, 8, s >= 5 ? C.gold : tr, { rx: Math.PI / 2 }); }
  if (s >= 4) { /* sculpture groups, flame, chains */
    for (const z of [1, -1]) for (const d of [-1, 1]) { const x = d * px, f = z > 0 ? 0 : Math.PI; k.box(x, 0.8, z * (D / 2 + 0.35), pier * 0.8, 0.3, 0.8, tr); k.statue(x, 1.1, z * (D / 2 + 0.4), 1.05, C.marble, { base: false, pose: 'raise', wings: C.marbleShade, ry: f }); for (const e of [-0.65, 0.65]) k.statue(x + e, 1.1, z * (D / 2 + 0.3), 0.72, C.marbleShade, { base: false, ry: f + e }); }
    k.cyl(0, 0.1, 1, 0.9, 1, 0.14, 12, C.goldDark); k.cyl(0, 0.2, 1, 0.4, 0.5, 0.2, 10, C.iron); out.flames.push([0, 0.55, 1]);
    for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283, x = Math.cos(a) * 6.5, z = Math.sin(a) * 5.1; k.cyl(x, 0.1, z, 0.16, 0.2, 0.7, 6, PA.stoneL); k.ball(x, 0.88, z, 0.17, s >= 5 ? C.gold : PA.stoneD, { detail: 0 }); } for (const d of [-1, 1]) for (const z of [-4, 4]) k.lamp(d * 5, z * 0.95, 2.8);
  }
  if (s >= 5) { /* golden four-horse chariot on the roof and a great flag under the vault */
    const y = A + 3.3; k.box(0, y, 0, 4.4, 0.5, 3.2, C.marble); for (let i = 0; i < 4; i++) k.horse(-1.35 + i * 0.9, y + 0.5, 0.9, 1.05, C.gold, { mane: C.goldDark, rear: i % 3 === 0 }); k.box(0, y + 0.5, -0.9, 1.5, 0.9, 0.9, C.goldDark); k.statue(0, y + 0.9, -0.9, 1.35, C.gold, { base: false, wings: C.gold, pose: 'raise' }); for (const d of [-1, 1]) for (const z of [-1, 1]) k.statue(d * (W / 2 - 0.5), y, z * (D / 2 - 0.5), 0.9, C.gold, { pose: 'raise', ry: d * 0.8 + (z < 0 ? Math.PI : 0) });
    [PA.bleu, '#ffffff', PA.rouge].forEach((c, i) => { const w = ow * 0.26, x = (i - 1.5) * w; k.quad([x, 1.5, D / 2 - 0.4], [x + w, 1.5, D / 2 - 0.4], [x + w, A * 0.74, D / 2 - 0.4], [x, A * 0.74, D / 2 - 0.4], c, (u, v) => Math.max(0.004, (A * 0.74 - v) * 0.02)); }); for (const z of [1, -1]) k.torus(0, A * 0.9, z * (D / 2 + 0.1), 0.42, 0.12, 10, C.gold, { rx: Math.PI / 2 }); out.h = A + 7.2;
    gardenBed(k, -5.4, 0, 0.9, 3, 8, [PA.rouge, '#fff', '#6f8fe8']); gardenBed(k, 5.4, 0, 0.9, 3, 8, [PA.rouge, '#fff', '#6f8fe8']);
  }
}

/* ---------- 3 Notre-Dame, 14 x 24 ---------- */
function buildDame(k, s, out) {
  plaza(k, 'dame', s); const st = s >= 4 ? '#f8ebd0' : s === 3 ? '#f0dfbe' : '#dccbaa', tr = s >= 4 ? '#dcc79e' : '#c4b18e', roof = s >= 5 ? '#5f87a3' : PA.zinc, glow = s >= 4 ? 0.5 : 0;
  if (s === 1) {
    k.box(0, 0.1, -3, 9, 0.2, 14, '#c9b896'); [[-4, 5.2], [-1.4, 3.4], [1.2, 4.4], [3.8, 2], [6.4, 1.2]].forEach(([z, h], i) => { k.arch(-3.9, 0.2, z - 5.4, 2.5, h, 0.6, 1.1, h * 0.7, i % 2 ? st : tr, { ry: Math.PI / 2, seg: 4 }); if (i % 4 !== 2) k.arch(3.9, 0.2, z - 5.4, 2.5, h * 0.7, 0.6, 1.1, h * 0.5, i % 2 ? tr : st, { ry: Math.PI / 2, seg: 4 }); });
    k.box(-2.9, 0.1, 3.2, 2.8, 4.6, 2.8, st); k.box(-3.4, 4.7, 3.5, 1.5, 1, 1.6, tr); k.box(2.9, 0.1, 3.2, 2.8, 2.4, 2.8, tr); k.box(-2.9, 0.1, 4.65, 1, 1.9, 0.12, C.dark); for (const z of [-1, -4, -7]) for (const d of [-1, 1]) k.column(d * 1.8, 0.3, z, 0.28, 1 + k.rand() * 2, PA.stoneL); k.rubble(1.6, 0.6, 2.2, 12, tr); k.bush(5.4, 4, 1.2); k.bush(-5.4, -5.4, 1.4); k.bush(4.6, -9, 1.3); k.tree(-4.6, -9.2, 1.1); out.h = 7; return;
  }
  const N = [0, 0, 4.6, 6, 6.8, 7][s], T = [0, 0, 6.6, 9.2, 10.4, 11][s], L = 13.5, zc = -2.6;
  k.box(0, 0.1, zc, 10, 0.3, L + 2.4, tr);
  if (s >= 3) { k.box(0, 0.2, zc, 8.8, N * 0.52, L, st); mansard(k, 0, 0.2 + N * 0.52, zc, 9.1, L + 0.2, 1, 1.5, PA.zincD); }
  k.box(0, 0.2, zc, 5, N, L, st); k.box(0, N + 0.1, zc, 5.4, 0.25, L + 0.3, tr); k.gable(0, N + 0.35, zc, 5.4, 2.5, L + 0.2, roof);
  /* round choir at the back */
  k.cyl(0, 0.2, zc - L / 2, 2.5, 2.5, N, 12, st); k.cyl(0, N + 0.2, zc - L / 2, 0, 2.75, 2.5, 12, roof); if (s >= 3) k.cyl(0, 0.2, zc - L / 2, 4.2, 4.3, N * 0.5, 12, st), k.cyl(0, 0.2 + N * 0.5, zc - L / 2, 2.4, 4.45, 0.9, 12, PA.zincD);
  /* tall side windows */
  const glass = ['#4f7fd6', '#c84a7a', '#e0a93c', '#4fa98c']; for (const d of [-1, 1]) for (let i = 0; i < 6; i++) { const z = zc + L / 2 - 2.6 - i * 2; k.lit(glow, () => k.box(d * 2.52, N * (s >= 3 ? 0.66 : 0.3), z, 0.12, N * (s >= 3 ? 0.26 : 0.5), 0.75, s >= 3 ? glass[i % 4] : C.dark)); if (s >= 3) k.lit(glow, () => k.box(d * 4.42, 0.9, z, 0.1, N * 0.28, 0.85, glass[(i + 2) % 4])); }
  /* west front */
  const fz = zc + L / 2; k.box(0, 0.2, fz + 0.2, 3.6, N + (s >= 3 ? 1.3 : 0.6), 1.2, st);
  for (const d of [-1, 1]) {
    const x = d * 2.95; k.box(x, 0.2, fz - 0.4, 2.9, T, 2.9, st); for (const y of s >= 3 ? [N * 0.42, N * 0.78, N + 1.2] : [N * 0.6]) k.box(x, y, fz - 0.4, 3.15, 0.22, 3.15, tr); k.box(x, T + 0.2, fz - 0.4, 3.25, 0.3, 3.25, tr);
    if (s === 2) { k.box(x, T * 0.62, fz + 1.08, 0.7, 1.6, 0.1, C.dark); k.hip(x, T + 0.5, fz - 0.4, 3.2, 1, 3.201, roof); continue; }
    for (const [ry, ax, az] of [[0, 0, 1], [Math.PI / 2, 1, 0], [-Math.PI / 2, -1, 0], [Math.PI, 0, -1]]) for (const e of [-0.6, 0.6]) k.arch(x + ax * 1.5 + (az ? e : 0), N + 1.5, fz - 0.4 + az * 1.5 + (ax ? e : 0), 1.05, T - N - 1.5, 0.16, 0.55, T - N - 1.9, tr, { ry, back: '#4c3a3a', seg: 4 });
    for (const a of [-1, 1]) for (const b of [-1, 1]) { k.box(x + a * 1.35, T + 0.5, fz - 0.4 + b * 1.35, 0.4, 0.7, 0.4, st); k.cyl(x + a * 1.35, T + 1.2, fz - 0.4 + b * 1.35, 0, 0.26, s >= 4 ? 1 : 0.5, 4, s >= 5 ? C.gold : tr); } merlonRow(k, x - 1, fz + 1.1, x + 1, fz + 1.1, T + 0.5, 4, tr);
  }
  out.h = T + 2; const pz = fz + 1.1;
  if (s === 2) { k.arch(0, 0.2, pz - 0.15, 2, 2.6, 0.3, 1.3, 2.1, tr, { back: C.woodDark, seg: 5 }); k.cyl(0, N * 0.78, pz - 0.35, 0.85, 0.85, 0.14, 12, C.dark, { rx: Math.PI / 2 }); k.lamp(-5.4, 8); k.lamp(5.4, 8); k.tree(-5.4, -7, 1); return; }
  for (const x of [-2.95, 0, 2.95]) { const big = !x; k.arch(x, 0.2, pz + 0.02, 2.3, N * 0.4, 0.5, big ? 1.6 : 1.4, N * 0.35, tr, { seg: 5, back: s >= 5 ? '#b3362f' : C.woodDark }); k.gable(x, 0.2 + N * 0.36, pz + 0.12, 2, 0.7, 0.4, st); if (s >= 5) k.ball(x, 0.2 + N * 0.36 + 0.85, pz + 0.12, 0.14, C.gold, { detail: 0 }); }
  if (s >= 4) for (let i = 0; i < 13; i++) k.statue(-3.9 + i * 0.65, N * 0.45, pz + 0.12, 0.42, i % 2 ? C.marble : tr, { base: false });
  /* rose window */
  const ry = N * 0.82 + 0.2; k.cyl(0, ry, pz - 0.38, 1.35, 1.35, 0.14, 16, tr, { rx: Math.PI / 2 }); k.lit(glow + 0.15, () => { k.cyl(0, ry, pz - 0.3, 1.12, 1.12, 0.12, 16, '#5b74d8', { rx: Math.PI / 2 }); ringDo(10, 0.76, 0.76, (x, z, r, i) => k.cyl(x, ry + z, pz - 0.2, 0.22, 0.22, 0.08, 6, ['#ff7aa5', '#ffd45c'][i % 2], { rx: Math.PI / 2 })); k.cyl(0, ry, pz - 0.2, 0.36, 0.36, 0.1, 8, '#ffd45c', { rx: Math.PI / 2 }); });
  /* crossing: transept and spire */
  const cz = zc - 1.4; k.box(0, 0.2, cz, 9.4, N, 3, st); k.at(0, N + 0.3, cz, Math.PI / 2, () => k.gable(0, 0, 0, 3.3, 2.4, 9.6, roof)); for (const d of [-1, 1]) { k.lit(glow, () => k.cyl(d * 4.7, N * 0.72, cz, 0.85, 0.85, 0.1, 12, '#7a68d8', { rz: -d * Math.PI / 2 })); k.arch(d * 4.72, 0.2, cz, 2, N * 0.45, 0.2, 1, N * 0.36, tr, { ry: d * Math.PI / 2, back: C.woodDark, seg: 4 }); }
  k.lamp(-5.6, 8.6); k.lamp(5.6, 8.6);
  if (s >= 4) {
    const sy = N + 2.5; k.cyl(0, sy, cz, 0.7, 0.85, 1.4, 8, PA.zincD); k.cyl(0, sy + 1.4, cz, 0, 0.75, s >= 5 ? 6.4 : 5, 8, s >= 5 ? '#5f87a3' : PA.zincD); k.ball(0, sy + (s >= 5 ? 7.8 : 6.4), cz, 0.2, C.gold, { detail: 0 }); out.h = sy + 8; ringDo(8, 0.85, 0.85, (x, z) => k.cyl(x, sy + 1.2, cz + z, 0, 0.12, 0.9, 4, s >= 5 ? C.gold : PA.zinc));
    /* flying buttresses */
    for (const d of [-1, 1]) for (const z of [zc + 4.4, zc + 2.4, zc + 0.5, zc - 3.6, zc - 5.6]) { k.box(d * 5.1, 0.2, z, 0.8, N * 0.72, 0.5, st); k.cyl(d * 5.1, 0.2 + N * 0.72, z, 0, 0.36, 1.1, 4, s >= 5 ? C.gold : tr, { ry: 0.785 }); k.beam([d * 5.1, N * 0.62, z], [d * 2.5, N * 0.95, z], 0.28, tr); k.beam([d * 5.1, N * 0.42, z], [d * 2.5, N * 0.75, z], 0.2, tr); }
    for (const a of [-1, -0.55, 0.55, 1]) { const x = Math.sin(a) * 5, z = zc - L / 2 - Math.cos(a) * 5; k.box(x, 0.2, z, 0.5, N * 0.6, 0.5, st, { ry: a }); k.beam([x, N * 0.55, z], [x * 0.5, N * 0.9, zc - L / 2 - Math.cos(a) * 2.5], 0.24, tr); k.cyl(x, 0.2 + N * 0.6, z, 0, 0.32, 1, 4, tr); } gardenBed(k, -5.6, 6.2, 1.2, 3, 9, [C.pink, '#fff', '#ffd45c']); gardenBed(k, 5.6, 6.2, 1.2, 3, 9, [C.pink, '#fff', '#ffd45c']);
  }
  if (s >= 5) { for (let i = 0; i < 12; i++) k.cyl(0, N + 2.8, zc + L / 2 - 1 - i * 1.1, 0, 0.1, 0.5, 4, C.gold); cross(k, 0, N + 2.7, fz + 0.5, 1.5, C.gold); for (const d of [-1, 1]) { k.statue(d * 1.5, N + 1.5, pz - 0.5, 0.8, C.gold, { base: false, wings: C.gold, pose: 'raise' }); k.blossom(d * 5.2, -11, 0.8); } k.box(0, 0.13, 7.6, 2.2, 0.05, 6, PA.bleu); }
}

/* ---------- 4 Louvre, 27 x 21 ---------- */
function glassPyramid(k, x, z, w, h, lit, frame = '#f4fbff') {
  k.box(x, 0.1, z, w + 0.5, 0.2, w + 0.5, C.marble); k.lit(lit, () => pyramid(k, x, 0.3, z, w, h, lit > 0.4 ? '#ffe9a6' : '#8fd8f2'));
  const q = w / 2 + 0.02, P = (a, b, t) => [x + a * q * (1 - t), 0.3 + h * t + 0.02, z + b * q * (1 - t)]; for (const [a, b, c, d] of [[-1, 1, 1, 1], [1, 1, 1, -1], [1, -1, -1, -1], [-1, -1, -1, 1]]) { k.beam(P(a, b, 0), P(a, b, 1), 0.09, frame); for (let i = 1; i < 5; i++) { const t = i / 5, L = P(a, b, t), M = P(c, d, t); k.beam(L, M, 0.05, frame); const e = [0, 1, 2].map((n) => P(a, b, 0)[n] * (1 - t) + P(c, d, 0)[n] * t); k.beam(e, M, 0.05, frame); k.beam(e, P(a, b, 1 - t), 0.05, frame); } }
}
/* A palace wing: walls, rows of windows on the given sides, slate roof with dormers. */
function wing(k, x, z, w, d, h, s, o = {}) {
  const st = s >= 4 ? '#fbeed2' : PA.stone, tr = s >= 5 ? '#f1d18a' : PA.stoneD, rh = o.rh || 1.6; k.box(x, 0.1, z, w, h, d, st); k.box(x, 0.1, z, w + 0.24, 0.45, d + 0.24, PA.stoneD); k.box(x, 0.1 + h * 0.5, z, w + 0.2, 0.14, d + 0.2, tr); k.box(x, 0.1 + h, z, w + 0.4, 0.22, d + 0.4, tr); mansard(k, x, 0.32 + h, z, w + 0.2, d + 0.2, rh, 0.75, o.roof || PA.zinc, PA.zincD);
  const face = (ry, len, dep, cx = 0) => k.at(x, 0, z, ry, () => { const n = Math.max(1, Math.round(len / 1.5)); for (let i = 0; i < n; i++) { const wx = -len / 2 + (i + 0.5) * len / n; k.arch(wx, 0.55, dep / 2 + 0.03, 1, h * 0.42, 0.14, 0.62, h * 0.38, st, { back: '#5c5560', seg: 4 }); k.box(wx, 0.1 + h * 0.58, dep / 2 + 0.02, 0.72, h * 0.3 + 0.16, 0.08, C.marble); const L = s >= 4 && (i * 7 + cx) % 3 === 0; k.lit(L ? 0.5 : 0, () => k.box(wx, 0.18 + h * 0.58, dep / 2 + 0.06, 0.5, h * 0.3, 0.08, L ? '#ffd87a' : '#56637c')); if (s >= 3 && i % 2 === 0) { k.box(wx, 0.5 + h, dep / 2 - 0.2, 0.6, 0.8, 0.5, st); k.gable(wx, 1.3 + h, dep / 2 - 0.2, 0.8, 0.35, 0.6, PA.zincD); k.box(wx, 0.62 + h, dep / 2 + 0.07, 0.34, 0.5, 0.05, '#56637c'); } } });
  for (const f of o.faces || ['f']) f === 'f' ? face(0, w, d) : f === 'b' ? face(Math.PI, w, d, 1) : f === 'r' ? face(Math.PI / 2, d, w, 2) : face(-Math.PI / 2, d, w, 3);
  if (s >= 5) for (const a of [-1, 1]) k.box(x, 0.3 + h + rh, z + a * (d / 2 - 0.7), w - 1.3, 0.12, 0.12, C.gold);
}
function buildLouvre(k, s, out) {
  plaza(k, 'louvre', s);
  if (s === 1) {
    const st = '#cdbb9a', tr = '#b3a07f'; k.cyl(-6.5, 0.1, -4, 2.4, 2.8, 5.4, 12, st); k.cyl(-6.5, 5.5, -4, 2.75, 2.5, 0.4, 12, tr); merlons(k, 9, 2.5, 5.9, st, -6.5, -4, 0.8, 0.8); k.box(-6.5, 1.6, -1.45, 0.5, 1.1, 0.2, C.dark); k.box(-6.4, 3.5, -1.6, 0.5, 0.9, 0.2, C.dark);
    [[-2.4, 3.4], [0, 2.8], [2.4, 1.7], [4.8, 2.6], [7.2, 1.1]].forEach(([x, h], i) => k.box(x, 0.1, -4.6, 2.42, h, 1.2, i % 2 ? tr : st)); k.cyl(10, 0.1, -4.4, 1.9, 2.2, 2, 10, st); k.box(-9.6, 0.1, 1.2, 1, 1.5, 4.4, tr); k.rubble(3, -1.6, 3, 14, tr); k.rubble(9, 1.6, 2, 8, st);
    k.cyl(1, 0.1, 3, 0.9, 0.9, 0.7, 10, tr); k.cyl(1, 0.6, 3, 0.7, 0.7, 0.22, 10, C.dark); for (const d of [-0.8, 0.8]) k.box(1 + d, 0.7, 3, 0.12, 1.4, 0.12, C.woodDark); k.gable(1, 2, 3, 2.1, 0.7, 1.4, '#8a6a4f'); for (const [x, z, q] of [[-11, -6, 1.4], [5, -7.4, 1.6], [11, 5, 1.2], [-4, 5.5, 1]]) k.bush(x, z, q); k.tree(8, -7.4, 1.1); out.h = 7.4; return;
  }
  const H = [0, 0, 3, 3.5, 4.1, 4.3][s], bz = -7; wing(k, 0, bz, s === 2 ? 15 : 22, 4.4, H, s, { faces: ['f', 'b'] }); out.h = H + 3;
  if (s === 2) { wing(k, 0, bz + 0.5, 5, 5.2, H + 0.7, s, { rh: 2 }); k.box(0, 0.1, -3.82, 1.4, 2, 0.16, C.woodDark); for (const x of [-9.5, 9.5]) { k.tree(x, -6, 1.1); k.bush(x * 1.08, -2, 1.2); } gardenBed(k, -5, 2, 5, 2.4, 14, [C.pink, '#fff']); gardenBed(k, 5, 2, 5, 2.4, 14, [C.pink, '#fff']); k.lamp(-10.5, 5); k.lamp(10.5, 5); return; }
  for (const d of [-1, 1]) wing(k, d * 10.2, -0.6, 4, 9.2, H, s, { faces: [d > 0 ? 'l' : 'r', d > 0 ? 'r' : 'l', 'f'] });
  if (s === 3) { glassPyramid(k, 0, 1.6, 5, 3.4, 0.2); for (const x of [-6, 6]) { gardenBed(k, x, 1, 2, 5, 14, [C.pink, '#fff', '#ffd45c']); k.lamp(x, 6); } k.statue(0, 0.1, 7, 1, C.marble); return; }
  /* pavilions with tall domed roofs on the corners and in the middle */
  for (const [x, z, w, d, h] of [[0, bz + 0.4, 6, 5.4, H + 1.6], [-10.2, bz, 4.8, 5, H + 1], [10.2, bz, 4.8, 5, H + 1], [-10.2, 3.6, 4.6, 4.2, H + 0.8], [10.2, 3.6, 4.6, 4.2, H + 0.8]]) {
    wing(k, x, z, w, d, h, s, { rh: 2.2, faces: x ? ['f', x > 0 ? 'l' : 'r', x > 0 ? 'r' : 'l', 'b'] : ['f', 'b'] }); if (x) { mansard(k, x, h + 2.52, z, w - 1.5, d - 1.5, 0.9, 1.1, PA.zinc, s >= 5 ? C.gold : PA.zincD); k.box(x, h + 2.48, z, w - 1.4, 0.14, d - 1.4, s >= 5 ? C.gold : PA.stoneL); } else k.box(0, h + 2.5, z, w - 1.2, 0.3, d - 1.2, s >= 5 ? C.gold : PA.stoneL); if (!x) { mansard(k, 0, h + 2.8, z, w - 1.4, d - 1.4, 1.4, 1.1, PA.zinc, PA.zincD); tricolore(k, 0, h + 4.1, z, 2.2, 1.4); out.h = h + 6.4; } else if (s >= 5) k.statue(x, h + 3.4, z, 0.9, C.gold, { base: false, wings: C.gold, pose: 'raise' });
  }
  for (const x of [-2.2, -1.1, 0, 1.1, 2.2]) k.column(x, 0.1, -3.4, 0.2, H * 0.9, C.marble, { cap: s >= 5 ? C.gold : C.marble }); k.box(0, H * 0.9 + 0.1, -3.5, 5.4, 0.35, 0.9, PA.stoneL); k.gable(0, H * 0.9 + 0.45, -3.5, 5.4, 1.1, 0.9, PA.stoneL);
  glassPyramid(k, 0, 2.2, s >= 5 ? 7.6 : 7, s >= 5 ? 5.4 : 4.8, s >= 5 ? 0.45 : 0.22, s >= 5 ? C.goldDark : '#f4fbff'); for (const [x, z] of [[-5.6, 3.4], [5.6, 3.4]]) { pool(k, x, z, 1.5, 2.6, 0, 6.283, 0.3, 12, 3); rim(k, arcPts(x, z, 1.6, 2.7, 0, 6.283, 12), 0.1, 0.28, 0.3, C.marble); out.jets.push([x, 0.4, z, 0, 0, s >= 5 ? 2 : 1.3, 6]); }
  k.box(-4, 0.1, 7.6, 1.2, 1, 2, PA.stoneL); k.horse(-4, 1.1, 7.6, 1, s >= 5 ? C.gold : '#8fa39b', { rear: true, mane: s >= 5 ? C.goldDark : '#6f857c' }); k.lamp(-9, 7.6); k.lamp(9, 7.6); for (const x of [4.2, 5.6]) k.cyl(x, 0.1, 7.6, 0, 0.6, 1.9, 8, C.cypress);
  if (s >= 5) { for (const d of [-1, 1]) { gardenBed(k, d * 6, -2.4, 3.4, 1.2, 12, [PA.rouge, '#fff', '#6f8fe8']); brazier(k, d * 3.4, 8.8, out); } glassPyramid(k, 6.6, -0.4, 1.5, 1.1, 0.45, C.goldDark); glassPyramid(k, -6.6, -0.4, 1.5, 1.1, 0.45, C.goldDark); }
}

/* ---------- 5 Eiffel Tower, 23 x 23 ---------- */
function buildEiffel(k, s, out) {
  plaza(k, 'eiffel', s); const iron = s >= 5 ? '#e2a53a' : s === 4 ? '#a87c5c' : PA.iron, dark = s >= 5 ? '#c08428' : PA.ironD, lv = [[0.9, 7.8, 3.2], [3.6, 6.3, 2.75], [6.6, 4.9, 2.3], [9.6, 3.7, 1.75], [12.4, 2.9, 1.5], [17, 1.75, 1.5], [22, 1.05, 1.05], [26.5, 0.6, 0.6]], top = [0, 0, 2, 4, 7, 7][s];
  const corner = (sx, sz) => {
    k.box(sx * 6.4, 0.1, sz * 6.4, 4.2, 0.8, 4.2, '#d9c7a4'); k.box(sx * 6.4, 0.9, sz * 6.4, 3.5, 0.25, 3.5, PA.stoneL); if (s === 1) return;
    for (let i = 0; i < top; i++) {
      const [y0, a0, t0] = lv[i], [y1, a1, t1] = lv[i + 1], P = (u, v, e) => e ? [sx * (a1 - u * t1), y1, sz * (a1 - v * t1)] : [sx * (a0 - u * t0), y0, sz * (a0 - v * t0)], th = 0.34 - i * 0.026;
      for (const [u, v] of [[0, 0], [1, 0], [0, 1], [1, 1]]) if (i < 5 || !(u + v)) k.beam(P(u, v, 0), P(u, v, 1), th, iron);
      for (const [a, b] of [[[0, 0], [1, 0]], [[0, 0], [0, 1]], ...(i < 3 ? [[[1, 1], [1, 0]], [[1, 1], [0, 1]]] : [])]) { const m = 0.14; k.beam(P(...a, 0), P(...b, 1), m, dark); k.beam(P(...b, 0), P(...a, 1), m, dark); k.beam(P(...a, 1), P(...b, 1), m, iron); }
    }
  };
  for (const a of [-1, 1]) for (const b of [-1, 1]) corner(a, b);
  if (s === 1) {
    for (const [a, b, n] of [[-1, 1, 3], [1, 1, 1], [1, -1, 2], [-1, -1, 2]]) for (let i = 0; i < n; i++) { const x = a * (7.4 - (i % 2) * 2), z = b * (7.4 - (i > 1 ? 2 : 0)); k.beam([x, 1.1, z], [x - a * 0.9, 3.6 + i * 0.5, z - b * 0.9], 0.3, iron); if (i) k.beam([x, 1.2, z], [x - a * 2.2, 3.2, z - b * 0.8], 0.14, dark); }
    for (let i = 0; i < 6; i++) k.box(-0.6, 0.1 + Math.floor(i / 3) * 0.3, -1 + (i % 3) * 0.5, 5, 0.26, 0.3, i % 2 ? iron : dark, { ry: 0.1 + i * 0.02 }); k.cyl(3.4, 0.1, 2.6, 0.7, 0.7, 0.5, 10, C.wood); k.box(0.4, 0.1, 3, 1.6, 0.9, 1, C.ochre); k.box(-3, 0.1, -5, 0.4, 7, 0.4, C.red); k.beam([-5, 6.6, -5], [1.6, 7.4, -5], 0.3, C.red); k.beam([1.2, 7.2, -5], [1.2, 4, -5], 0.06, C.iron); k.beam([0.2, 4, -5], [2.2, 4, -5], 0.3, iron); k.box(-4.8, 5.8, -5, 1, 0.9, 0.9, C.greyDark); k.bush(0, 9, 1.2); k.bush(-9.4, 0, 1.2); out.h = 8; return;
  }
  /* arches between the legs, then the platforms */
  for (let f = 0; f < 4; f++) k.at(0, 0, 0, f * Math.PI / 2, () => { const N = 9, P = (i, r, z = 6.2) => { const a = Math.PI * i / N, q = Math.sin(a); return [Math.cos(a) * r, 1.6 + q * (r === 4.7 ? 4.4 : 3.8), z - q * 1.3]; }; for (let i = 0; i < N; i++) { k.beam(P(i, 4.7), P(i + 1, 4.7), 0.2, iron); k.beam(P(i, 4.15), P(i + 1, 4.15), 0.16, iron); k.beam(P(i, 4.7), P(i + 1, 4.15), 0.09, dark); } });
  const deck = (y, w, h, rail) => { k.box(0, y, 0, w, h, w, dark); k.box(0, y + h, 0, w + 0.5, 0.18, w + 0.5, iron); for (let f = 0; f < 4; f++) k.at(0, 0, 0, f * Math.PI / 2, () => { k.rail(-w / 2, w / 2 + 0.1, w / 2, w / 2 + 0.1, y + h + 0.15, 0.45, rail, { gap: 0.8, post: 0.08, cap: 0.08, capW: 0.1 }); const n = Math.round(w / 0.8); for (let i = 0; i < n; i++) k.lit(s >= 4 ? 0.6 : 0, () => k.box(-w / 2 + (i + 0.5) * w / n, y + 0.14, w / 2 + 0.03, 0.42, h - 0.28, 0.06, s >= 4 ? '#ffe08a' : '#5a4136')); }); };
  deck(6.4, 10.2, 0.8, s >= 5 ? C.gold : iron); out.h = 9; k.box(0, 7.3, 0, 5, 1.1, 5, s >= 4 ? '#8a4a3a' : PA.ironD); k.hip(0, 8.4, 0, 5.6, 0.6, 5.601, dark);
  if (s === 2) { for (const a of [-1, 1]) for (const b of [-1, 1]) k.beam([a * 3.6, 7.2, b * 3.6], [a * 3.1, 9.6, b * 3.1], 0.22, iron); k.box(3.4, 7.2, 3.4, 0.3, 4.4, 0.3, C.red); k.beam([1.2, 11.2, 3.4], [6, 11.6, 3.4], 0.24, C.red); k.beam([5.6, 11.4, 3.4], [5.6, 9, 3.4], 0.05, C.iron); k.box(5.6, 8.5, 3.4, 1.2, 0.4, 0.4, iron); out.h = 12.4; for (const x of [-9.4, 9.4]) k.lamp(x, 9); k.tree(-9.6, 0, 1.1); k.tree(9.6, -1, 1.1); return; }
  deck(12.2, 6.2, 0.7, s >= 5 ? C.gold : iron); out.h = 15; for (const d of [-1, 1]) { gardenBed(k, d * 9.4, 2, 1.5, 6, 12, [C.pink, '#fff', '#ffd45c']); k.lamp(d * 9, 9); k.tree(d * 9.4, -4.4, 1.1); k.tree(d * 4, -9.6, 1); }
  if (s === 3) { for (const a of [-1, 1]) for (const b of [-1, 1]) k.beam([a * 2.6, 13, b * 2.6], [a * 2, 15.6, b * 2], 0.2, iron); tricolore(k, 0, 13, 0, 4, 1.8); out.h = 18; return; }
  /* upper shaft, cabin, mast */
  for (let i = 0; i < 9; i++) { const y = 13.4 + i * 1.5, w = 2.6 * (1 - i * 0.087) * 1.12; k.box(0, y, 0, w, 0.12, w, iron); } k.box(0, 26.2, 0, 2.5, 0.35, 2.5, dark); k.lit(0.6, () => k.box(0, 26.55, 0, 1.7, 1, 1.7, '#ffe08a')); k.box(0, 27.5, 0, 2.2, 0.2, 2.2, iron); k.dome(0, 27.7, 0, 0.85, 0.9, 8, iron); k.cyl(0, 28.5, 0, 0.06, 0.16, 2.8, 6, iron); out.h = 31.4;
  tricolore(k, 0, 30, 0, 2, 1.5);
  for (const d of [-1, 1]) for (const z of [-1, 1]) k.cyl(d * 2.4, 0.1, z * 8.8, 0, 0.75, 2.2, 8, C.cypress);
  pool(k, 0, 0, 2.8, 2.8, 0, 6.283, 0.34, 16, 3); rim(k, arcPts(0, 0, 2.95, 2.95, 0, 6.283, 16), 0.1, 0.34, 0.35, C.marble); out.jets.push([0, 0.5, 0, 0, 0, 2.6, 9]);
  if (s >= 5) {
    k.lit(1, () => { for (let i = 0; i < 7; i++) for (const a of [-1, 1]) for (const b of [-1, 1]) for (let j = 0; j < 4; j++) { const [y0, a0] = lv[i], [y1, a1] = lv[i + 1], t = (j + 0.5) / 4, q = a0 + (a1 - a0) * t + 0.12; k.ball(a * q, y0 + (y1 - y0) * t, b * q, 0.16 - i * 0.008, j % 2 ? '#fffbe0' : '#ffe680', { detail: 0 }); } });
    ringDo(8, 2.1, 2.1, (x, z) => out.jets.push([x, 0.5, z, 0, 0, 1.6, 4])); for (const d of [-1, 1]) { k.statue(d * 3.4, 0.1, 9.4, 1.1, C.gold, { wings: C.gold, pose: 'raise' }); brazier(k, d * 5.6, 9.8, out); k.blossom(d * 8.8, 5.6 + d, 0.9); } k.box(0, 0.13, 8, 2.2, 0.05, 5.6, PA.bleu);
  }
}

const PARIS_SITES = onLadder([
  { id: 'moulin', name: 'Moulin Rouge', the: 'the Moulin Rouge', build: buildMoulin, x: 59.5, z: 10, w: 15, d: 13, ry: 1.5, gate: [0, 6.5], q: [0, 1], exit: 4, road: 'moulin', glow: '#ff6a72', guideName: 'Colette', fact: 'The sails have not ground flour for a long time.',
    spot: (s, r) => [(r() - 0.5) * 9.5, 0.14, 2.6 + r() * 2.8], look: [0, -2] },
  { id: 'arc', name: 'Arc de Triomphe', the: 'the Arc de Triomphe', build: buildArc, x: 49, z: -57, w: 15, d: 12, ry: 0.9, gate: [0, 6], q: [0, 1], exit: 4.4, road: 'arc', glow: '#ffcf8c', hours: [8, 24], inRing: true, guideName: 'Armand', fact: 'Twelve avenues meet here. Nobody has right of way.',
    spot: (s, r) => r() < 0.75 ? [(r() - 0.5) * 9, 0.14, 3.7 + r() * 1.2] : [(r() - 0.5) * 2, 0.14, -1.6 + r() * 1.4], look: [0, 0] },
  { id: 'dame', name: 'Notre-Dame', the: 'Notre-Dame', build: buildDame, x: 1.2, z: 53.9, w: 14, d: 24, ry: 1.0, gate: [0, 12], q: [0, 1], exit: 4.4, road: 'dame', glow: '#ffd6a0', hours: [7, 22], guideName: 'Lucie', fact: 'The gargoyles are drain pipes with ambition.',
    spot: (s, r) => [(r() - 0.5) * 8, 0.14, 6.4 + r() * 4.4], look: [0, 0] },
  { id: 'louvre', name: 'Louvre', the: 'the Louvre', build: buildLouvre, x: 22.5, z: 21.5, w: 27, d: 21, ry: 1.35, gate: [0, 10.5], q: [0, 1], exit: -4.6, road: 'louvre', glow: '#ffd08e', hours: [8, 24], guideName: 'Hugo', fact: 'Seeing everything would take you a hundred days.',
    spot: (s, r) => r() < 0.6 ? [(r() - 0.5) * 14, 0.14, 6.8 + r() * 2.6] : [(r() < 0.5 ? -1 : 1) * (7.2 + r() * 0.5), 0.14, -1 + r() * 7], look: [0, 1] },
  { id: 'eiffel', name: 'Eiffel Tower', the: 'the Eiffel Tower', build: buildEiffel, x: -25, z: -46.5, w: 23, d: 23, ry: 0.1, gate: [0, 11.5], q: [0, 1], exit: 4.4, road: 'eiffel', glow: '#ffb03a', guideName: 'Margot', fact: 'It was meant to stand for twenty years.',
    spot: (s, r) => { const a = r() * 6.28, R = 3.5 + r() * 0.7; return r() < 0.5 ? [Math.cos(a) * R, 0.14, Math.sin(a) * R] : [(r() - 0.5) * 11, 0.14, 8.8 + r() * 1.6]; }, look: [0, 0] }
]);

/* The street plan of the inner city after OpenStreetMap, as a model: turned so that the Seine runs from top to bottom (x = north, z = east),
   with the axes everybody knows and nothing else. The boulevards and quays carry the traffic through town, the other streets link them;
   junctions lie so far apart that a queue does not reach from one to the next. */
/* How high the town lies: [x, z, half as long, half as wide, turned, metres]. Montmartre in the north, the Chaillot hill under the Arc de Triomphe,
   Belleville in the east, the hill of Sainte-Genevieve and Montparnasse on the left bank. */
const PARIS_HILLS = [[66, -4, 62, 52, 0, 13], [44, -70, 60, 44, 0, 7], [66, 56, 46, 30, 0, 8], [-60, 44, 62, 60, 0.4, 11], [-78, -40, 60, 60, 0, 8]];
function parisPlan() {
  const river = { x: -16, amp: 25, freq: 0.029, phase: 77, half: 5.4, level: -1.5 }, { bridges, east, west, end } = riverPoints(river, [-58, -14, 32, 65]), E = { x: 49, z: -57, r: 15 }, G = (d) => { const [x, z] = ringPoint(d, 92, 85); return [x, z - 5]; };
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 3.8) * Math.hypot(1, L(z)), z], N = (z) => quay(z, 1), S = (z) => quay(z, -1);
  const head = end(1, 1), P = { x: head[0] + 9, z: head[1], r: 9 }, ring = (d) => ringAt(P, d);
  return {
    map: { x: 0, z: -5, a: 92, b: 85, p: 2.8 }, river, bridges, piazza: P, rings: [E], boats: [[9, 11.5, 0.1], [-36, 11, 0.08]], park: [-64, 14], hills: PARIS_HILLS, balloons: [[62, 24, -24], [-50, 26, -46], [24, 23, 44]],
    nodes: {
      gateW: G(-70), gateNW: G(-45), gateNE: G(46), gateSE: [N(79)[0], 79], gateIv: [S(77)[0], 77], gateSO: G(186), gateSW: G(-137), gateQs: [S(-86)[0], -86], gateQn: [N(-88)[0], -88],
      /* Place de la Concorde and the Etoile, both in driving order */
      cE: ring(62), cN: ring(4), cW: ring(-56), cQw: ring(-118), cS: head, cQe: ring(122),
      eNW: ringAt(E, -20), eW: ringAt(E, -95), eS: ringAt(E, 195), eSE: ringAt(E, 122), eE: ringAt(E, 66), arc: ringAt(E, 36),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bW3: end(2, -1), bE3: end(2, 1), bW4: end(3, -1), bE4: end(3, 1),
      clichy: [71, -8], moulin: [73, 9], termini: [77, 33], louvre: [41, 18], chatelet: [35, 41], dame: [22, 57], bastille: [10, 70], airport: [38, 70],
      alma: S(-31), eiffel: [-24, -29], ecole: [-48, -31], bac: [-26, 3], odeon: [-43, 17], michel: [-57, 38], montparnasse: [-71, -10], royal: [-80, 30]
    },
    streets: [
      { name: 'Avenue des Champs-Élysées', rank: 1, pave: 10, pts: ['cW', 'eSE'] },
      { name: 'Avenue de la Grande Armée', rank: 1, pave: 9, pts: ['eNW', 'gateNW'] },
      { name: 'Avenue Foch', pave: 9, pts: ['eW', 'gateW'] },
      { name: 'Avenue Kléber', pave: 9, pts: ['eS', [18, -62], 'bE1'] },
      { name: 'Grands Boulevards', rank: 1, pave: 10, pts: ['eE', [67, -26], 'clichy', 'moulin', [76, 21], 'termini', [75, 45], 'gateNE'] },
      { name: 'Rue Royale', pave: 10, pts: ['cN', [48, -12], 'clichy'] },
      { name: 'Rue de Rivoli', rank: 1, pave: 10, pts: ['cE', [37.5, 6], 'louvre', [40.5, 30], 'chatelet', 'dame', 'bastille'] },
      { name: 'Boulevard de Sébastopol', rank: 1, pave: 10, pts: ['bE3', [8, 38], 'chatelet', [54, 41], 'termini'] },
      { name: 'Boulevard Henri IV', pave: 9, pts: ['bE4', [-9, 70], 'bastille'] },
      { name: 'Avenue Gambetta', pave: 9, pts: ['bastille', [24, 72], 'airport', [51, 66], 'gateNE'] },
      { name: 'Voie Georges Pompidou', rank: 1, pave: 8, pts: ['gateQn', N(-78), N(-69), 'bE1', N(-48), N(-38), N(-29), 'cQw'] },
      { name: 'Quai du Louvre', rank: 1, pave: 8, pts: ['cQe', N(3), N(12), N(22), 'bE3', N(43), N(54), 'bE4', 'gateSE'] },
      { name: 'Quai d’Orsay', rank: 1, pave: 8, pts: ['gateQs', S(-76), S(-67), 'bW1', S(-48), S(-38), 'alma', S(-20), 'bW2', S(-3), S(8), S(20), 'bW3', S(43), S(54), 'bW4', 'gateIv'] },
      { name: 'Boulevard Saint-Germain', rank: 1, pave: 9, pts: ['bW2', [-14, -10], 'bac', 'odeon', [-52.5, 26], 'michel'] },
      { name: 'Boulevard Saint-Michel', rank: 1, pave: 9, pts: ['bW3', [-39, 28.5], 'michel', [-69, 37], 'royal'] },
      { name: 'Rue de Grenelle', pave: 9, pts: ['bac', [-34, -12], 'ecole'] },
      { name: 'Avenue Bosquet', pave: 9, pts: ['alma', 'eiffel', 'ecole'] },
      { name: 'Boulevard du Montparnasse', rank: 1, pave: 9, pts: ['ecole', [-62, -23], 'montparnasse', [-79, 8], 'royal', [-78, 47], [-65, 59], 'bW4'] },
      { name: 'Avenue de Suffren', pave: 9, pts: ['ecole', [-56, -43], 'gateSW'] },
      { name: 'Avenue du Maine', pave: 8, pts: ['montparnasse', 'gateSO'] },
      { name: 'Pont d’Iéna', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Pont de la Concorde', pave: 0, bridge: true, pts: ['bW2', 'cS'] },
      { name: 'Pont Saint-Michel', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Pont de Sully', pave: 0, bridge: true, pts: ['bW4', 'bE4'] },
      { name: 'Place de la Concorde', pave: 9, ring: 'piazza', c: P, pts: ['cE', 'cN', 'cW', 'cQw', 'cS', 'cQe'] },
      { name: 'Place de l’Étoile', pave: 5, ring: 'arena', c: E, pts: ['arc', 'eNW', 'eW', 'eS', 'eSE', 'eE'] }
    ],
    entrances: ['gateW', 'gateNW', 'gateNE', 'gateSE', 'gateIv', 'gateSO', 'gateSW', 'gateQs', 'gateQn', 'termini', 'airport'],
    bus: ['cE', 'louvre', 'chatelet', 'bE3', 'bW3', 'michel', 'odeon', 'bac', 'bW2', 'cS', 'cQe']
  };
}

const PARIS_WALLS = ['#f4e6c9', '#ecdab8', '#f8eed8', '#e8d5b5', '#f5ddc4', '#efe3d0'], PARIS_AWN = ['#c8323a', '#2f6b52', '#2c55b8', '#8a4a86'];
/* Paris: soft silver light, long rose evenings. Same columns as SKY in night.js. */
const PARIS_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#fff1da', 3.05, '#c6d6ff', '#e8c8b4', 1.72, '#ffffff', 0, 0]; return { sun: [-0.66, 0.86, 0.5], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffdcb8', 2.6, '#d2dcff', '#e6bca6', 1.58, '#ffe8dc', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd29c', 3.2, '#d2cdf6', '#eeb79c', 1.55, '#ffdfd0', 0.45, 0], [18.6, '#ffc890', 3.2, '#ccc4ea', '#e2ae98', 1.42, '#fbd8c4', 0.55, 0.08], [19.5, '#ff8a86', 1.35, '#aa9ae4', '#8a5a8e', 1.14, '#cf90b4', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const PARIS_SPOTS = [
  /* a merry-go-round */
  { n: 2, w: 5, d: 5, gap: 60, tall: true, make(k) { k.cyl(0, 0.02, 0, 2.3, 2.4, 0.3, 14, '#f6ead2'); k.cyl(0, 0.3, 0, 0.45, 0.45, 2.3, 8, C.gold); for (let i = 0; i < 6; i++) { const a = i * 1.047, x = Math.cos(a) * 1.55, z = Math.sin(a) * 1.55; k.cyl(x, 0.3, z, 0.04, 0.04, 2.3, 5, C.gold); k.horse(x, 0.75 + (i % 2) * 0.25, z, 0.42, ['#fffaf0', '#e8b7a0', '#cfd8ea'][i % 3], { mane: C.gold, ry: -a }); } for (let i = 0; i < 12; i++) { const a = i * 0.5236, b = a + 0.5236, P = (t, q, y) => [Math.cos(t) * q, y, Math.sin(t) * q]; k.raw([...P(0, 0, 3.9), ...P(b, 2.4, 2.7), ...P(a, 2.4, 2.7)], i % 2 ? '#fffaf0' : PA.rouge); k.quad(P(a, 2.4, 2.7), P(b, 2.4, 2.7), P(b, 2.4, 2.35), P(a, 2.4, 2.35), i % 2 ? C.gold : PA.bleu); } k.ball(0, 4, 0, 0.18, C.gold, { detail: 0 }); } },
  /* a formal garden: clipped cones round a bed */
  { n: 14, w: 6.2, d: 5.2, gap: 18, make(k, r) { BED(k, 6.2, 5.2, '#9fcb68'); const f = [[C.pink, '#ffffff'], ['#8f7ad0', '#ffffff'], [PA.rouge, '#ffe3a8']][Math.floor(r() * 3)]; k.box(0, 0.1, 0, 2.9, 0.1, 2.1, '#e9dcc0'); k.box(0, 0.2, 0, 2.5, 0.1, 1.7, '#6f9a45'); for (let i = 0; i < 10; i++) k.ball(-0.95 + (i % 5) * 0.47, 0.38, i < 5 ? -0.4 : 0.4, 0.2, f[i % 2], { detail: 0 }); for (const a of [-1, 1]) { for (const b of [-1, 1]) k.cyl(a * 2.4, 0.1, b * 1.9, 0, 0.42, 1.5, 7, '#4f8f50'); k.box(a * 2.4, 0.1, 0, 0.4, 0.42, 2.4, '#5f9f55'); } } },
  SPOT.tables(20, 14, '#cdbfa6', ['#c8323a', '#2f6b52', '#f3e8d0', '#35549a'], { seat: '#b58a5c' }),
  /* flower market */
  { n: 8, w: 5.6, d: 3.2, gap: 26, make(k, r) { const c = ['#4f8a6a', '#c8574a'][Math.floor(r() * 2)]; for (const x of [-2.2, 2.2]) for (const z of [-1, 0.9]) k.cyl(x, 0.05, z, 0.05, 0.05, z > 0 ? 1.9 : 2.2, 5, C.iron); for (let i = 0; i < 8; i++) k.box(-2.1 + i * 0.6, 2.02, 0, 0.6, 0.08, 2.4, i % 2 ? '#fbf3e2' : c, { rx: 0.15 }); [C.pink, '#ffffff', '#f2c14e', '#8f7ad0', PA.rouge, '#ffb08a'].forEach((q, i) => { const x = -1.9 + i * 0.76; for (const [z, y] of [[-0.5, 0.45], [0.35, 0.05]]) { k.cyl(x, y, z, 0.24, 0.18, 0.4, 7, '#8b95a3'); k.ball(x, y + 0.52, z, 0.3, z > 0 ? q : [C.gold, C.pink, '#ffffff'][i % 3], { detail: 0 }); } }); k.box(0, 0.05, -0.5, 4.6, 0.4, 0.7, C.wood); } },
  /* green book stalls */
  { n: 8, w: 4.6, d: 2.2, gap: 22, make(k) { for (const x of [-1.1, 1.1]) { k.box(x, 0.05, 0, 1.9, 0.75, 0.9, '#3f7a5c'); k.box(x, 0.8, -0.5, 1.9, 0.75, 0.12, '#356a50', { rx: -0.25 }); ['#c8574a', '#e0b25a', '#5b7fb8', '#f3e8d0', '#8a5a7a'].forEach((q, i) => k.box(x - 0.72 + i * 0.36, 0.8, 0.05, 0.26, 0.2 + (i % 2) * 0.08, 0.5, q)); } } },
  /* a newspaper kiosk */
  { n: 7, w: 3, d: 3, gap: 30, tall: true, make(k) { k.cyl(0, 0.05, 0, 1, 1.05, 0.2, 8, PA.stoneD); k.cyl(0, 0.25, 0, 0.92, 0.92, 1.7, 8, '#3f7a5c'); k.box(0, 0.95, 0.86, 0.9, 0.7, 0.12, '#f6ead2'); k.cyl(0, 1.95, 0, 1.2, 1.2, 0.14, 8, '#2f6148'); k.dome(0, 2.09, 0, 0.9, 0.6, 8, '#3f7a5c', { rings: 3 }); k.ball(0, 2.8, 0, 0.14, C.gold, { detail: 0 }); } },
  /* a gravel court for boules, with a bench */
  { n: 8, w: 5.6, d: 3, gap: 26, make(k) { k.box(0, 0.02, 0, 5.4, 0.07, 2.8, '#e2c79c'); for (const z of [-1.35, 1.35]) k.box(0, 0.05, z, 5.4, 0.16, 0.12, C.wood); for (const x of [-2.65, 2.65]) k.box(x, 0.05, 0, 0.12, 0.16, 2.7, C.wood); [[0.8, 0.2], [1.1, -0.3], [1.5, 0.3], [-1.6, 0.1]].forEach(([x, z], i) => k.ball(x, 0.2, z, 0.13, i === 3 ? PA.rouge : '#9aa4b5', { detail: 0 })); k.bench(-0.8, -0.95, 0, 0.08); } },
  SPOT.tree(38, 7.5, PA.stoneL, (k, r) => r() < 0.4 ? k.poplar(0, 0, 0.8, 0.3) : r() < 0.7 ? k.tree(0, 0, 0.95, 0.3) : k.blossom(0, 0, 0.8, 0.3), [C.pink, '#fff3e0', '#8f7ad0']),
  SPOT.bed(34, 8, PA.stoneL, [C.pink, '#fff3e0', '#8f7ad0'], (k, r) => { if (r() < 0.5) { k.bench(0, 0, 0, 0.05); k.pot(1.15, 0.05, 0, 0.9, PA.rouge); k.pot(-1.15, 0.05, 0, 0.9, '#ffffff'); } else for (const x of [-0.8, 0, 0.8]) { k.box(x, 0.05, 0, 0.5, 0.42, 0.5, '#8f7355'); k.ball(x, 0.8, 0, 0.36, '#5f9f55', { detail: 1 }); } })
];
const PARIS_ROOFS = ['#8294ac', '#93a1b4', '#6f809b', '#8a90a8', '#a3adb8', '#7a8b9c'];
/* Houses wall to wall as in Haussmann's streets: pale stone, one height, dormers in zinc roofs, iron balconies, red and blue awnings; see blocks.js */
const PARIS_BLOCKS = {
  walls: ['#efe5cf', '#e6d8bb', '#f3ecdc', '#eadfc8', '#f6eedd'], base: ['#d5c29d', '#cbb892', '#d9c9a8', '#4f6478', '#7c3f40'], ridge: PA.zincD, trim: '#fdf8ea', shutters: ['#e4d8c0', '#dcd3c2', '#cfd3d6'], cloth: [PA.rouge, PA.bleu, '#2f6f5b', '#f7efe0'],
  roofs: [['#8294ac', '#7787a0'], ['#6f809b', '#66768f'], ['#93a1b4', '#8896aa'], ['#8a90a8', '#7f859d']], mansard: true, floors: [3, 3, 4], court: '#e6dac3', flat: 0, build: (...a) => parisHouse(...a)
};
const PARIS_THEME = {
  calm: { trim: '#faf3e4', square: '#c9bba8' }, spots: PARIS_SPOTS, water: ['#3f8fa8', '#4a9bb3', '#58a9bf', '#a2d3dc', '#e6f4f3'],
  grass: '#94ca55', blobs: ['#a4d662', '#83bb48'], pave: '#e6dac3', stones: ['#f2e9d6', '#d5c7ac', '#ebe0ca'], walk: '#f3ead8', slabs: ['#e2d6bf', '#fcf6e9'], kerb: '#bdb29d', tar: '#8b909e', setts: ['#828796', '#979ca9'], bank: '#e0cfae', wall: '#f4e9d2', flowers: [PA.rouge, '#ffffff', '#6f8fe8', C.pink],
  blocks: PARIS_BLOCKS, floors: (R, town) => town && R() < 0.65 ? 3 : 2, houseMax: 96,
  house(k, R, w, d, fl) {
    const wall = PARIS_WALLS[Math.floor(R() * 6)], fh = 1.55, h = fl * fh + 0.35, aw = PARIS_AWN[Math.floor(R() * 4)]; k.box(0, 0.03, 0, w + 1, 0.1, d + 1, '#d8cbb0'); k.box(0, 0.1, 0, w, h, d, wall); k.box(0, 0.1, 0, w + 0.12, fh + 0.05, d + 0.12, R() < 0.3 ? aw : PA.stoneD); for (let f = 1; f <= fl; f++) k.box(0, f === fl ? h : f * fh + 0.2, 0, w + (f === fl ? 0.4 : 0.22), f === fl ? 0.16 : 0.1, d + (f === fl ? 0.4 : 0.22), PA.stoneL);
    houseSides(k, R, w + 0.06, d + 0.06, fl, { fh, ww: 0.42, wh: 0.94, glass: '#53617c', balcony: '#454c60', awning: aw, door: '#2f5a6b', gap: 1.25 });
    const rc = R() < 2 ? shadeOf(k, PARIS_ROOFS) : 0, rh = 1.5; mansard(k, 0, h + 0.24, 0, w + 0.1, d + 0.1, rh, 0.55, rc, PA.zincD); for (const [ry, len, dep] of [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => { const n = Math.round(len / 1.7); for (let i = 0; i < n; i++) { const x = (i + 0.5) / n * len - len / 2; if (Math.abs(x) > len / 2 - 0.6) continue; k.box(x, h + 0.5, dep / 2 - 0.28, 0.52, 0.72, 0.5, C.marble); k.lit(R() < 0.3 ? -0.02 : dusk(), () => k.box(x, h + 0.6, dep / 2 - 0.02, 0.32, 0.5, 0.06, '#53617c')); k.box(x, h + 1.22, dep / 2 - 0.28, 0.68, 0.1, 0.6, PA.zincD); } });
    for (const e of [-1, 1]) { k.box(e * (w / 2 - 0.75), h + rh, 0, 0.35, 0.9, 1.1, wall); for (const q of [-0.3, 0, 0.3]) k.cyl(e * (w / 2 - 0.75), h + rh + 0.9, q, 0.08, 0.1, 0.3, 5, C.terra); }
  },
  gate: (k) => gateArch(k, { wall: PA.stone, trim: PA.stoneL, tower: '#e2cfa8', flag: PA.bleu, stripe: '#ffffff', roof: (q, x) => { q.cyl(x, 5.7, 0, 0, 1.6, 2.3, 8, PA.zinc); } }),
  bridge(k, n, len) { for (const d of [-1, 1]) for (const x of n ? [-len / 2 - 0.35, len / 2 + 0.35] : [-len * 0.36, -len * 0.12, len * 0.12, len * 0.36]) { if (!n) { k.lamp(x, d * 3.2, 2.2, 0.4); continue; } k.box(x, 0, d * 3.3, 1, 3.4, 1, PA.stoneL); k.box(x, 3.4, d * 3.3, 1.3, 0.25, 1.3, C.gold); k.horse(x, 3.6, d * 3.3, 0.75, C.gold, { mane: C.goldDark, rear: true, ry: x > 0 ? -1.57 : 1.57 }); } },
  centre(k) { k.box(0, 0.6, 0, 1.5, 0.8, 1.5, PA.stoneL); k.cyl(0, 1.4, 0, 0.36, 0.46, 4, 10, PA.copper); for (const y of [2.2, 3.4, 4.6]) k.cyl(0, y, 0, 0.48, 0.48, 0.14, 10, C.gold); k.cyl(0, 5.4, 0, 0.62, 0.4, 0.3, 10, PA.copper); k.statue(0, 5.7, 0, 0.85, C.gold, { base: false, wings: C.gold, pose: 'raise' }); },
  pavilion(k) { ringDo(8, 1.2, 1.2, (x, z) => k.cyl(x, 0.45, z, 0.06, 0.08, 1.9, 6, '#f6f1e6')); k.cyl(0, 2.3, 0, 1.45, 1.45, 0.16, 8, '#f6f1e6'); k.cyl(0, 2.45, 0, 0.25, 1.65, 0.9, 8, PA.copper); k.ball(0, 3.4, 0, 0.16, C.gold, { detail: 0 }); },
  parkTree: (k, x, z, i, s) => i % 4 === 0 ? k.blossom(x, z, s) : i % 4 === 1 ? k.poplar(x, z, s) : k.tree(x, z, s * 1.1),
  alley(k) { k.plane(0, 0, 1, 0, ['#6db14a', '#4f9340']); },
  tree(k, x, z, q, s) { if (q < 0.25) k.poplar(x, z, s); else if (q < 0.55) k.tree(x, z, s * 1.05); else if (q < 0.68) k.blossom(x, z, s * 0.9); else if (q < 0.86) { k.cyl(x, 0.02, z, 0.1, 0.12, 0.5, 5, C.wood); k.wave(0.015, () => k.cyl(x, 0.4, z, 0, 0.75 * s, 2.3 * s, 8, C.cypress)); } else k.bush(x, z, s * 1.2, 0.02, q > 0.95 ? '#b48be0' : null); },
  boat(q, i) { const c = i ? PA.bleu : PA.rouge; q.box(0, 0, 0, 2.3, 0.7, 6, C.white, { taper: 1.1 }); q.cyl(0, 0, 3.2, 1.25, 1.1, 0.7, 4, C.white); q.box(0, 0.7, 0, 2.5, 0.12, 6.4, c); q.lit(0.2, () => q.box(0, 0.8, -0.2, 1.9, 0.75, 4.6, '#a9e0f5', { taper: 0.92 })); q.box(0, 1.55, -0.2, 1.9, 0.12, 4.6, C.white); for (let j = 0; j < 6; j++) { const x = j % 2 ? 0.5 : -0.5, z = -1.9 + Math.floor(j / 2) * 1.3; q.box(x, 1.66, z, 0.34, 0.45, 0.24, [C.blue, C.pink, C.gold][j % 3]); q.ball(x, 2.28, z, 0.19, '#f3c39b'); } tricolore(q, 0, 0.7, -3, 1.9, 1, Math.PI / 2); },
  land: {
    haze: '#dfe8f2', hill: 8, peak: 21, seed: 23, road: '#c7bba3', shore: '#d8c9a3', woods: 0.55,
    ground: ['#94ca55', '#a6d664', '#86bd4e', '#bcdc72', '#d6d67c'], high: ['#86b25f', '#95ba6c', '#a5c07c'],
    lakes: [[-175, 10, 14], [96, -78, 12]],
    fields: [['#9b7fd6', '#6fa653', 'rows'], ['#ecca62', '#dcb247', 'wheat'], ['#b79be8', '#78ad5a', 'rows'], ['#8fc04f', '#b59a6b', 'vine'], ['#f4d95e', '#8fbf4a', 'low']], fieldCount: 40,
    trees: [[3, (k) => k.poplar(0, 0, 1.25, 0)], [4, (k) => k.tree(0, 0, 1.4, 0)], [1, (k) => k.blossom(0, 0, 1.2, 0)], [1, (k) => k.bush(0, 0, 1.6, 0)]], treeCount: 720, avenue: 0,
    farm(k, R, i) { const w = 3.6 + R() * 1.6; k.box(0, -0.6, 0, w, 2.5, 3.2, PARIS_WALLS[i % 6]); mansard(k, 0, 1.9, 0, w + 0.4, 3.6, 1.5, 1.2, i % 3 ? '#a8604a' : PA.zinc); for (const x of [-w / 4, w / 4]) { k.lit(dusk(), () => k.box(x, 0.7, 1.62, 0.55, 0.8, 0.08, '#53617c')); for (const e of [-0.42, 0.42]) k.box(x + e, 0.7, 1.64, 0.26, 0.8, 0.08, '#6f8fe8'); } k.box(0, 0, 1.63, 0.7, 1.3, 0.1, '#2f5a6b'); k.box(w * 0.3, 2.6, 0, 0.4, 1.4, 0.5, PA.stoneD); },
    extras(L) {
      const k = L.k;
      for (let i = 0; i < 6; i++) { const p = L.spot(1.06, 1.9, 4); if (p) k.at(p[0], p[1] - 0.2, p[2], 0.78, () => { mill(k, {}, 0, 0, 0, 5.4, { wall: '#fbf3e2', trim: '#d8c6a2', cap: i % 2 ? '#a8604a' : PA.zinc, sail: '#f6ead2', spar: C.woodDark, reach: 0.85 }); }, 1.15); }
      const c = L.spot(1.1, 1.6, 12, 3); if (c) k.at(c[0], c[1] - 0.2, c[2], 0.7, () => { /* a chateau with its garden */ k.box(0, -1.2, 0, 17, 1.4, 12, '#d9cfb8'); wing(k, 0, -2, 10, 4, 3.2, 3, { faces: ['f', 'b'] }); for (const x of [-5.6, 5.6]) for (const z of [-3.4, -0.6]) { k.cyl(x, 0, z, 1.3, 1.4, 4.6, 10, PA.stoneL); k.cyl(x, 4.6, z, 0, 1.75, 2.8, 10, PA.zinc); k.ball(x, 7.4, z, 0.14, C.gold, { detail: 0 }); } gardenBed(k, -3.6, 3, 5, 3, 18, [C.pink, '#fff', PA.rouge], 0.2); gardenBed(k, 3.6, 3, 5, 3, 18, [C.pink, '#fff', PA.rouge], 0.2); for (const x of [-7.4, 7.4]) k.cyl(x, 0.2, 3, 0, 0.8, 2.4, 8, C.cypress); });
      for (let i = 0; i < 26; i++) { const p = L.spot(1.04, 1.8, 1.2); if (!p) continue; i % 3 ? k.cyl(p[0], p[1] + 0.55, p[2], 0.6, 0.6, 1.1, 10, '#ecca62', { rz: Math.PI / 2, ry: i }) : k.at(p[0], p[1], p[2], i, () => { k.box(0, 0.45, 0, 0.6, 0.6, 1.3, '#fffaf0'); k.box(0.12, 0.62, 0.1, 0.5, 0.45, 0.5, '#5d4a48'); k.box(0, 0.75, 0.8, 0.36, 0.4, 0.45, '#fffaf0'); for (const a of [-0.2, 0.2]) for (const b of [-0.45, 0.45]) k.box(a, 0, b, 0.14, 0.5, 0.14, '#5d4a48'); }); }
    }
  }
};

CITIES.push((() => {
  const projects = makeProjects({ gelato: ['Crêpe stands', 'Warm crêpes by every queue.'], lights: ['Cafés and fairy lights', 'The City of Light earns its name.'], vespa: ['Scooter hire', 'Scooters zip along the boulevards.'], boats: ['Seine cruises', 'Glass boats glide between the bridges.'], balloon: ['Balloon rides', 'Where hot-air balloons were invented.'] });
  const goals = makeGoals(PARIS_SITES, projects, 'the empress', 'Royal');
  return {
    id: 'paris', light: PARIS_LIGHT, name: 'Paris', country: 'France', lat: 48.8, lon: 2.3, stars: 6, hero: 'eiffel', tagline: 'Warming up the croissants', text: 'Grand boulevards and one famous tower.', stages: ['Old', 'Repaired', 'Restored', 'Grand', 'Royal'], landmarks: PARIS_SITES, projects, quests: goals, plan: parisPlan, theme: PARIS_THEME,
    traffic: { cinque: 12, berlina: 14, taxi: 7, van: 7, ape: 1, vespa: 6, bus: 1 },
    guideLines: ['Par ici, please!', 'No touching!', 'Follow the flag!', 'Croissant after this.', 'Any questions?', 'Ooh la la.', 'Mind the pigeons!'], touristLines: ['Magnifique!', 'Wow!', 'Selfie time!', 'My feet...', 'So romantic!', 'Baguette next?', 'Bonjour!', 'Photo, please?'],
    vip: { name: 'the empress', cap: 'The empress', from: ['gateNW', 'gateW', 'gateSW'], to: ['gateSE', 'gateIv', 'gateNE'], mid: ['cN', 'moulin', 'bW3'],
      model(k) { k.cyl(0, -0.42, 0, 0.2, 0.52, 0.72, 10, '#7fa8ee'); k.cyl(0, -0.42, 0, 0.46, 0.55, 0.16, 10, C.white); k.box(0, 0.2, 0, 0.46, 0.3, 0.32, '#5f8be0'); k.cyl(0, 0.42, 0, 0.2, 0.3, 0.1, 8, C.white); k.ball(0, 0.96, -0.06, 0.3, '#fdf6ea', { detail: 1, sy: 1.2 }); for (const d of [-1, 1]) k.ball(d * 0.26, 0.74, -0.04, 0.14, '#fdf6ea', { detail: 0 }); k.torus(0, 1.12, -0.02, 0.2, 0.05, 8, C.gold); for (let i = 0; i < 5; i++) k.ball(Math.cos(i * 1.26) * 0.2, 1.2, Math.sin(i * 1.26) * 0.2 - 0.02, 0.06, C.gold, { detail: 0 }); } }
  };
})());
