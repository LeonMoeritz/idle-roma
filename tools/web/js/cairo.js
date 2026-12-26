/* Cairo: five attractions, the street plan, flat-roofed houses, the green Nile and the desert beyond.
   Stages: buried, dug out, restored, grand, golden. */
Object.assign(PLOTS, {
  sphinx: { w: 17, d: 15, rf: 4.5, rb: 3.5, tone: 'sand' }, khan: { w: 17, d: 14, rf: 4, rb: 2.5, tone: 'sand' }, simbel: { w: 21, d: 15, rf: 4.5, rb: 3, tone: 'sand' },
  citadel: { w: 21, d: 19, rf: 5, rb: 5, tone: 'sand' }, giza: { w: 33, d: 27, rf: 8, rb: 6, tone: 'sand' }
});
const EG = { stone: '#ecc081', stoneD: '#cf9a5a', stoneL: '#f8dda8', pale: '#fdf1d8', sand: '#efcd8e', sandD: '#dcae68', blue: '#2b6fc2', turq: '#2fa8b8', red: '#cf4a33', rock: '#c98a52', rockD: '#a86d40', wood: '#8a5230' };
const dune = (k, x, z, r, h, c = EG.sand, y = 0.05) => k.ball(x, y, z, r, c, { sy: h / r, sz: 0.72, ry: x * 1.7 + z });
function camel(k, x, y, z, s, ry, cloth) {
  return k.at(x, y, z, ry, () => { const c = '#d6a262', d = '#b98148', trim = cloth === EG.blue ? C.gold : '#e9d9b0';
    k.loft([[0, 1.32, -0.86, 0.12, 0.14], [0, 1.36, -0.68, 0.28, 0.3], [0, 1.34, -0.1, 0.33, 0.36], [0, 1.32, 0.5, 0.29, 0.34], [0, 1.4, 0.84, 0.15, 0.22]], c);
    if (!cloth) k.loft([[0, 1.56, -0.5, 0.1, 0.06, 1.57], [0, 1.66, -0.1, 0.24, 0.42, 0], [0, 1.6, 0.36, 0.1, 0.1, 0]], d);
    k.loft([[0, 1.34, 0.72, 0.16, 0.2, 0.5], [0, 1.38, 1.08, 0.12, 0.15, 0.3], [0, 1.78, 1.32, 0.095, 0.12, 1.2], [0, 2.3, 1.36, 0.09, 0.11, 1.3]], c);
    k.loft([[0, 2.42, 1.24, 0.1, 0.11], [0, 2.42, 1.42, 0.125, 0.14], [0, 2.34, 1.68, 0.085, 0.09], [0, 2.3, 1.8, 0.07, 0.065]], c);
    for (const e of [-1, 1]) { k.cyl(e * 0.1, 2.5, 1.26, 0.01, 0.04, 0.13, 4, d); k.box(e * 0.118, 2.44, 1.46, 0.03, 0.05, 0.05, C.dark); }
    for (const e of [-1, 1]) for (const f of [1, -1]) { const o = e * f * 0.1, a = [e * 0.2, 1.3, f * 0.56], b = [e * 0.19, 0.68, f * 0.56 + o * 0.6 + (f > 0 ? 0.03 : 0.08)], h = [e * 0.19, 0.08, f * 0.56 + o]; k.beam(a, b, 0.2, c); k.beam(b, h, 0.12, c); k.box(b[0], b[1] - 0.07, b[2], 0.16, 0.14, 0.16, d); k.box(h[0], 0, h[2] + 0.03, 0.2, 0.09, 0.26, d); }
    k.beam([0, 1.4, -0.92], [0, 0.95, -1.02], 0.06, d); k.box(0, 0.84, -1.02, 0.1, 0.16, 0.09, d);
    if (cloth) { for (const e of [-1, 1]) { k.box(e * 0.35, 1.02, -0.08, 0.05, 0.62, 0.9, cloth, { rz: e * -0.06 }); k.box(e * 0.375, 1.04, -0.08, 0.03, 0.08, 0.9, trim, { rz: e * -0.06 }); for (let i = 0; i < 4; i++) k.box(e * 0.38, 0.92, -0.42 + i * 0.23, 0.04, 0.12, 0.05, trim); } for (const e of [-1, 1]) k.quad([e * 0.36, 1.64, -0.53], [e * 0.36, 1.64, 0.37], [0, 2.12, 0.14], [0, 2.12, -0.34], cloth); k.quad([-0.36, 1.64, 0.37], [0.36, 1.64, 0.37], [0, 2.12, 0.14], [0, 2.12, 0.14], cloth); k.quad([-0.36, 1.64, -0.53], [0.36, 1.64, -0.53], [0, 2.12, -0.34], [0, 2.12, -0.34], cloth); k.box(0, 2.02, -0.1, 0.34, 0.12, 0.44, trim); k.box(0, 1.98, -0.36, 0.1, 0.32, 0.08, C.woodDark); k.box(0, 1.98, 0.16, 0.1, 0.32, 0.08, C.woodDark); k.cyl(0, 2.1, 1.35, 0.14, 0.14, 0.05, 6, trim); }
  }, s);
}
/* Egyptian obelisk with bands of carving */
function needle(k, x, z, h, color, tip, y = 0.1) { k.box(x, y, z, 1, 0.4, 1, EG.stoneD); k.box(x, y + 0.4, z, 0.62, h, 0.62, color, { taper: 0.62 }); for (let i = 0; i < 4; i++) k.box(x, y + 0.7 + i * h * 0.2, z + 0.31 - i * 0.024, 0.2, h * 0.12, 0.04, EG.stoneD); pyramid(k, x, y + 0.4 + h, z, 0.39, 0.5, tip || color); }
function lotus(k, x, y, z, r, h, color, cap) { k.cyl(x, y, z, r * 1.3, r * 1.4, h * 0.07, 8, color); k.cyl(x, y + h * 0.07, z, r * 0.9, r, h * 0.72, 8, color); k.cyl(x, y + h * 0.62, z, r * 1.02, r * 1.02, h * 0.06, 8, cap); k.cyl(x, y + h * 0.78, z, r * 1.6, r * 0.85, h * 0.16, 8, cap); k.box(x, y + h * 0.94, z, r * 2.2, h * 0.06, r * 2.2, color); }

/* ---------- 1 Great Sphinx, 17 x 13 ---------- */
function sphinxHead(k, y, z, u, s) {
  const skin = s >= 4 ? '#f3cf93' : EG.stone, cloth = s >= 5 ? C.gold : s === 4 ? '#f3c65c' : EG.stoneD, line = s >= 5 ? EG.blue : s === 4 ? EG.turq : '#bd8a4e';
  k.at(0, y, z, 0, () => {
    k.box(0, -0.5, -0.35, 1.5, 1.4, 1.3, skin); k.box(0, 0.5, 0, 1.75, 1.9, 1.7, skin, { taper: 0.94 }); k.box(0, 2.1, -0.1, 2.1, 0.7, 2, cloth, { taper: 0.78 }); k.box(0, 0.55, -0.35, 2.7, 1.7, 1.15, cloth, { taper: 0.82 }); for (const d of [-1, 1]) { k.box(d * 1.2, -0.75, 0.1, 0.66, 1.6, 0.85, cloth, { taper: 0.86 }); for (let i = 0; i < 4; i++) { k.box(d * 1.2, -0.6 + i * 0.4, 0.5, 0.64, 0.14, 0.1, line); if (s >= 3) k.box(d * (1.22 - i * 0.04), 0.75 + i * 0.36, 0.2, 0.34, 0.13, 0.12, line); } }
    if (s >= 3) for (let i = 0; i < 4; i++) k.box(0, 2.14 + i * 0.15, 0.9 - i * 0.07, 1.9 - i * 0.12, 0.07, 0.08, i % 2 ? line : cloth);
    for (const d of [-0.42, 0.42]) { k.box(d, 1.42, 0.84, 0.42, 0.18, 0.08, s >= 4 ? '#ffffff' : EG.stoneD); k.box(d, 1.42, 0.88, 0.17, 0.18, 0.06, C.dark); k.box(d, 1.66, 0.85, 0.5, 0.09, 0.09, s >= 4 ? C.dark : EG.stoneD); }
    if (s >= 3) k.box(0, 1, 0.88, 0.3, 0.5, 0.26, skin, { taper: 0.6 }); else k.box(0, 1.1, 0.83, 0.34, 0.3, 0.08, '#bd8a4e'); k.box(0, 0.74, 0.86, 0.62, 0.13, 0.08, s >= 4 ? '#b5563e' : '#b98349');
    if (s >= 4) { k.box(0, -0.5, 0.82, 0.36, 1.1, 0.34, s >= 5 ? C.gold : EG.stoneD, { taper: 1.25 }); k.box(0, 2.3, 0.95, 0.2, 0.5, 0.2, C.gold); k.ball(0, 2.9, 1.02, 0.17, s >= 5 ? EG.red : C.gold, { detail: 0 }); }
  }, u);
}
function buildSphinx(k, s, out) {
  plaza(k, 'sphinx', s);
  if (s === 1) { dune(k, 0, -1.6, 6, 2.6); dune(k, -4.6, -2.8, 4, 1.4, EG.sandD); dune(k, 4.4, -0.6, 3.6, 1.2, EG.sandD); dune(k, 0.6, 2.4, 3.4, 0.9); sphinxHead(k, 2.7, -0.8, 1, 1); k.rubble(-2.6, 3, 1.6, 7, EG.stoneD); k.box(4.6, 0.1, 3.2, 1.3, 0.7, 0.9, EG.stoneD, { ry: 0.4 }); k.palm(-6.4, 1, 0.9); camel(k, 5.8, 0.1, 1.4, 0.75, -2.2); out.h = 7.6; return; }
  const st = s >= 4 ? '#f2cd90' : EG.stone, dk = s >= 4 ? '#d9a868' : EG.stoneD, y = s >= 3 ? 0.6 : 0.1; if (s >= 3) { k.box(0, 0.1, -0.2, 6, 0.28, 11.2, dk); k.box(0, 0.38, -0.2, 5.5, 0.24, 10.7, s >= 4 ? EG.pale : EG.stoneL); }
  k.box(0, y, -2.4, 3.6, 2.7, 5.4, st, { taper: 0.86 }); for (let i = 0; i < 3; i++) k.box(0, y + 0.7 + i * 0.6, -2.4, 3.66 - i * 0.14, 0.13, 5.5 - i * 0.2, dk); k.box(0, y, 0.8, 3, 3.6, 1.9, st, { taper: 0.8 }); for (const d of [-1, 1]) { k.ball(d * 1.65, y + 1, -3.7, 1.5, st, { sy: 0.95, sx: 0.75 }); k.box(d * 2, y, -2.6, 0.9, 0.7, 2.6, dk); k.box(d * 1.25, y, 3.1, 1.05, 0.95, 4.2, st); k.box(d * 1.25, y, 5.1, 1.15, 0.7, 0.6, dk); for (const e of [-0.28, 0, 0.28]) k.box(d * 1.25 + e, y, 5.42, 0.2, 0.5, 0.14, st); }
  sphinxHead(k, y + 3.55, 1, 1, s); out.h = y + 8;
  if (s === 2) { dune(k, -5.4, -2.6, 3.4, 1.8); dune(k, 5.2, -3.2, 3.6, 2); dune(k, 0, -5.2, 3.6, 1.6, EG.sandD); dune(k, -2.2, 3.4, 1.8, 0.8, EG.sandD); k.palm(6.8, 1.6, 1); k.box(5, 0.1, 2.4, 1.2, 0.8, 0.9, EG.wood); k.cyl(4.2, 0.1, 3.2, 0.5, 0.5, 0.6, 8, C.ochre); return; }
  /* tail, stele between the paws, palms */
  k.box(2.1, y, -4.2, 0.35, 0.35, 2.6, dk); k.box(0, y, 2.3, 1.1, 2, 0.35, s >= 5 ? C.gold : EG.stoneL); k.box(0, y + 0.4, 2.5, 0.7, 1.2, 0.04, s >= 4 ? EG.turq : dk); for (const d of [-1, 1]) { k.palm(d * 6.8, -3.4, 1.1); k.palm(d * 7, 2.6, 0.9); }
  if (s >= 4) { for (const d of [-1, 1]) for (let i = 0; i < 3; i++) miniSphinx(k, d * 4.2, 0.1, 5.2 - i * 2.6, 0.62, s >= 5 ? C.gold : EG.stoneL, d * -1.57); for (let i = 0; i < 5; i++) k.box(0, y + 2.72, -0.4 - i * 1, 3.1, 0.06, 0.3, i % 2 ? EG.turq : C.gold); for (const d of [-1, 1]) { k.box(d * 1.25, y + 0.95, 2.2, 1.1, 0.08, 0.35, EG.turq); k.box(d * 1.25, y + 0.95, 3.4, 1.1, 0.08, 0.35, C.gold); } k.box(0, y + 3.02, 1.78, 2.2, 0.34, 0.14, C.gold); k.box(0, y + 2.66, 1.8, 1.9, 0.3, 0.14, EG.turq); }
  if (s >= 5) { for (const d of [-1, 1]) { needle(k, d * 6, 4.9, 4.2, EG.stoneL, C.gold); brazier(k, d * 4.2, 3.9, out, 0.1); pool(k, d * 5.8, 0.2, 1.1, 2, 0, 6.283, 0.28, 10, 3); rim(k, arcPts(d * 5.8, 0.2, 1.2, 2.1, 0, 6.283, 10), 0.1, 0.26, 0.28, C.gold); k.ball(d * 1.65, y + 1, -3.7, 1.54, C.gold, { sy: 0.2, sx: 0.78 }); } for (const z of [3.3, 5.3]) k.box(0, 0.64, z, 1.3, 0.04, 0.2, C.gold); out.h = y + 8.6; }
}
function miniSphinx(k, x, y, z, s, c, ry = 0) { return k.at(x, y, z, ry, () => { k.box(0, 0, 0, 1.3, 0.5, 2.6, EG.stoneD); k.box(0, 0.5, -0.3, 0.8, 0.7, 1.6, c); for (const d of [-1, 1]) k.box(d * 0.3, 0.5, 0.8, 0.28, 0.3, 0.9, c); k.box(0, 1.1, 0.5, 0.95, 0.8, 0.5, c, { taper: 0.75 }); k.box(0, 1.15, 0.66, 0.48, 0.55, 0.42, '#f3cf93'); }, s); }

/* ---------- 2 Khan el-Khalili market, 17 x 14 ---------- */
const CLOTH = ['#e0483a', '#2fa8b8', '#f0a92e', '#8a4a96', '#3f9a5c', '#e87f9c'];
function stall(k, x, z, ry, i, fine) {
  k.at(x, 0.1, z, ry, () => {
    const c = CLOTH[i % 6]; k.box(0, 0, 0, 2.6, 0.8, 1, EG.wood); k.box(0, 0.8, 0, 2.8, 0.1, 1.2, '#b57a48'); for (const d of [-1.25, 1.25]) for (const [e, h] of [[-0.8, 2.6], [0.8, 2.1]]) k.cyl(d, 0, e, 0.06, 0.07, h, 5, EG.wood); for (let j = 0; j < 6; j++) { const a = -1.45 + j * 2.9 / 6, b = a + 2.9 / 6; k.quad([a, 2.7, -0.95], [b, 2.7, -0.95], [b, 2.05, 1.15], [a, 2.05, 1.15], j % 2 ? '#fff3dc' : c); if (fine) k.raw([a, 2.05, 1.15, b, 2.05, 1.15, (a + b) / 2, 1.75, 1.16], j % 2 ? '#fff3dc' : c); }
    for (let j = 0; j < 5; j++) { const px = -1 + j * 0.5, t = (i + j) % 4; if (t === 0) k.cyl(px, 0.9, 0.1, 0.02, 0.22, 0.4, 8, ['#e2a024', '#c8472c', '#8a9a3c'][(i + j) % 3]); else if (t === 1) k.ball(px, 1.08, 0.1, 0.2, c, { detail: 0 }); else if (t === 2) { k.cyl(px, 0.9, 0.1, 0.1, 0.17, 0.35, 7, C.goldDark); k.cyl(px, 1.25, 0.1, 0.15, 0.06, 0.14, 7, C.gold); } else k.box(px, 0.9, 0.1, 0.36, 0.26, 0.5, CLOTH[(i + j) % 6]); } if (fine) k.lantern(0.9, 1.65, 0.9, 0.17, '#ffb13c');
  });
}
const rug = (k, x, z, w, d, c, ry = 0) => k.at(x, 0.13, z, ry, () => { k.box(0, 0, 0, w, 0.05, d, c); k.box(0, 0.02, 0, w * 0.78, 0.05, d * 0.78, C.gold); k.box(0, 0.04, 0, w * 0.62, 0.05, d * 0.62, c); });
function dome(k, x, y, z, r, color, tip = C.gold) { k.dome(x, y, z, r, r * 1.15, 12, color); k.cyl(x, y + r * 1.1, z, 0.03, 0.06, r * 0.5 + 0.3, 5, tip); k.ball(x, y + r * 1.3, z, 0.1, tip, { detail: 0 }); k.torus(x, y + r * 1.6 + 0.35, z, 0.16, 0.045, 8, tip, { rx: Math.PI / 2 }); }
function minaret(k, x, z, h, s, y = 0.1) {
  const a = s >= 5 ? EG.pale : EG.stoneL, b = s >= 5 ? C.gold : EG.stoneD; k.box(x, y, z, 1.5, h * 0.42, 1.5, a); k.box(x, y + h * 0.42, z, 1.9, 0.22, 1.9, b); k.cyl(x, y + h * 0.43, z, 0.58, 0.66, h * 0.28, 8, a); for (let i = 1; i < 4; i++) k.box(x, y + h * 0.1 * i, z, 1.56, 0.12, 1.56, b); k.cyl(x, y + h * 0.71, z, 0.95, 0.55, 0.3, 8, b); k.rail(x - 0.6, z + 0.6, x + 0.6, z + 0.6, y + h * 0.73, 0.28, a, { gap: 0.3, post: 0.07, cap: 0.07, capW: 0.08 }); k.cyl(x, y + h * 0.73, z, 0.36, 0.42, h * 0.14, 8, a); k.cyl(x, y + h * 0.87, z, 0.6, 0.36, 0.2, 8, b); k.ball(x, y + h * 0.94, z, 0.42, b, { sy: 1.3 }); k.cyl(x, y + h, z, 0.02, 0.05, 0.7, 5, C.gold);
}
function buildKhan(k, s, out) {
  plaza(k, 'khan', s);
  if (s === 1) {
    for (const [x, z, w, c, r] of [[-3.4, -2.6, 4.6, '#b98a64', 0.3], [3.6, -3, 3.8, '#a5715a', -0.4]]) k.at(x, 0.1, z, r, () => { pyramid(k, 0, 0.9, 0, w, 1.9, c); k.box(0, 0, 0, w * 0.82, 0.95, w * 0.82, '#9a7350'); k.box(0, 0, w * 0.42, 1.1, 1.3, 0.08, C.dark); k.cyl(0, 2.6, 0, 0.04, 0.04, 0.7, 5, EG.wood); for (const d of [-1, 1]) k.beam([d * w / 2, 0.9, w / 2], [d * (w / 2 + 0.8), 0, w / 2 + 0.8], 0.04, EG.wood); });
    rug(k, -0.4, 1.8, 2.4, 1.6, '#a5503e', 0.3); for (const [x, z] of [[0.6, -1], [1.2, -0.4], [-6.4, 0.4]]) { k.cyl(x, 0.1, z, 0.26, 0.36, 0.6, 8, '#b9693f'); k.cyl(x, 0.7, z, 0.3, 0.18, 0.15, 8, '#b9693f'); } camel(k, 5.8, 0.1, 1.4, 0.8, -0.8, '#a5503e'); dune(k, -6.6, -4.8, 2.6, 1); dune(k, 7, -5, 2.2, 0.9, EG.sandD); k.palm(0.4, -5.2, 1); out.h = 5.4; return;
  }
  if (s === 2) { stall(k, -4.8, -2.6, 0.2, 0); stall(k, -0.6, -3.2, 0, 1); stall(k, 3.8, -2.6, -0.2, 2); rug(k, -3, 1.2, 2.2, 1.5, EG.red, 0.2); rug(k, 2.6, 1.4, 2.2, 1.5, EG.blue, -0.3); for (const x of [-7, 6.8]) k.palm(x, -4.4, 1.1); camel(k, 6.2, 0.1, 1.6, 0.8, -0.8, CLOTH[0]); k.box(-6.4, 0.1, 1, 1, 0.8, 0.9, EG.wood); k.box(-6.2, 0.9, 1, 0.8, 0.6, 0.8, C.ochre); k.box(0, 0.1, -5.4, 13, 2, 0.6, EG.stoneD); out.h = 5; return; }
  /* market hall: striped walls, a big gate, carved wooden bays */
  const w1 = s >= 4 ? '#fae6bd' : EG.stoneL, w2 = s >= 4 ? '#e08b5e' : EG.stoneD, H = [0, 0, 0, 4, 5.4, 5.8][s], W = [0, 0, 0, 13, 14.4, 14.6][s];
  k.box(0, 0.1, -4, W, H, 4, w1); for (let i = 0; i < (s >= 4 ? 5 : 4); i++) k.box(0, 0.4 + i * 1.05, -4, W + 0.06, 0.4, 4.06, w2); merlonRow(k, -W / 2, -2.1, W / 2, -2.1, H + 0.1, Math.round(W / 0.8), w1); merlonRow(k, -W / 2, -5.9, W / 2, -5.9, H + 0.1, Math.round(W / 0.8), w1);
  const gh = H + 1.3; k.arch(0, 0.1, -1.95, 4.6, gh, 1, 2.7, gh - 1.8, w1, { back: '#5a2f2a', seg: 8 }); for (let i = 0; i < 5; i++) for (const d of [-1, 1]) k.box(d * 1.85, 0.5 + i * 1.05, -1.95, 0.92, 0.45, 1.06, w2); k.box(0, gh + 0.1, -1.95, 5, 0.3, 1.3, s >= 5 ? C.gold : w2); merlonRow(k, -2.3, -1.6, 2.3, -1.6, gh + 0.4, 6, w1); k.arch(0, 0.1, -1.4, 3.3, gh - 1.3, 0.12, 2.7, gh - 1.8, s >= 5 ? C.gold : EG.turq, { seg: 8 });
  for (const d of [-1, 1]) for (let i = 0; i < 2; i++) { const x = d * (3.5 + i * 2.1); k.arch(x, 0.12, -1.94, 1.6, 2.4, 0.14, 1.1, 2, EG.wood, { back: '#4a2a24', seg: 6 }); k.box(x, H * 0.58, -1.7, 1.25, 1.5, 0.75, EG.wood); k.lit(s >= 4 ? 0.5 : 0, () => { for (const e of [-0.3, 0.3]) k.box(x + e, H * 0.58 + 0.35, -1.31, 0.36, 0.8, 0.05, s >= 4 ? '#ffca5c' : '#4a2a24'); }); k.box(x, H * 0.58 + 1.5, -1.65, 1.45, 0.14, 0.95, '#6b3c22'); k.gable(x, H * 0.58 + 1.6, -1.8, 1.3, 0.35, 0.7, '#6b3c22'); }
  out.h = H + 3; stall(k, -5.4, 1.2, 0.9, 0, true); stall(k, 5.4, 1.2, -0.9, 1, true);
  if (s === 3) { dome(k, -4.4, H + 0.1, -4, 1.3, EG.turq); rug(k, 0, 1.6, 2.2, 1.5, EG.red); k.palm(7.4, -2, 1); return; }
  for (const [x, r] of [[-4.6, 1.6], [4.6, 1.6], [0, 2.2]]) { k.cyl(x, H + 0.1, -4, r * 1.04, r * 1.04, x ? 0.6 : 1.4, 12, w1); if (!x) k.lit(0.5, () => ringDo(8, r * 1.05, r * 1.05, (a, b, q) => k.box(a, H + 0.5, b, 0.36, 0.7, 0.08, '#ffca5c', { ry: q }), 0, -4)); dome(k, x, H + (x ? 0.7 : 1.5), -4, r, s >= 5 ? (x ? EG.turq : C.gold) : x ? '#e6b04a' : EG.turq); } out.h = H + 6;
  stall(k, -2.9, 3.8, 0.35, 3, true); stall(k, 2.9, 3.8, -0.35, 4, true); rug(k, 0, 0.8, 2, 1.4, EG.red); /* strings of lanterns */
  for (const [a, b] of [[[-2.3, gh, -1.4], [-6.2, 3.2, 3.2]], [[2.3, gh, -1.4], [6.2, 3.2, 3.2]]]) { k.cyl(b[0], 0.1, b[2], 0.07, 0.09, 3.2, 5, EG.wood); let p = a; for (let i = 1; i <= 6; i++) { const t = i / 6, q = [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t - Math.sin(t * Math.PI) * 0.9, a[2] + (b[2] - a[2]) * t]; k.beam(p, q, 0.04, C.dark); if (i < 6) k.lantern(q[0], q[1] - 0.3, q[2], 0.2, ['#ffb13c', '#ff6a4a', '#58d0e0'][i % 3]); p = q; } }
  if (s >= 5) { minaret(k, -7, -5.2, 14, 5); out.h = 13; for (const d of [-1, 1]) { k.palm(d * 7.4, -0.6, 1.1); brazier(k, d * 2.5, -0.5, out); } camel(k, 6.8, 0.1, 4, 0.75, -0.8, CLOTH[0]); rug(k, -2.4, 1.6, 1.5, 1, EG.blue, 0.4); rug(k, 2.4, 1.6, 1.5, 1, '#8a4a96', -0.4); }
}

/* ---------- 3 Abu Simbel, 21 x 15 ---------- */
function colossus(k, x, y, z, u, s, broken) {
  const st = s >= 4 ? '#f3cf93' : EG.stone, dk = s >= 4 ? '#dcae6c' : EG.stoneD, g = s >= 5 ? C.gold : s === 4 ? '#f0bf52' : dk, b = s >= 4 ? EG.blue : '#bd8a4e';
  k.at(x, y, z, 0, () => {
    k.box(0, 0, -0.1, 1.9, 2, 1.7, dk); k.box(0, 0, -0.6, 2, 3.4, 0.6, dk); for (const d of [-1, 1]) { k.box(d * 0.42, 0, 1.05, 0.56, 1.9, 0.6, st); k.box(d * 0.42, 0, 1.35, 0.6, 0.32, 0.9, dk); k.box(d * 0.42, 1.75, 0.5, 0.66, 0.5, 1.6, st); } k.box(0, 1.8, 0.5, 1.4, 0.36, 1.5, g); if (broken) { k.box(0, 2.1, -0.1, 1.4, 0.8, 0.9, st, { rz: 0.1 }); return; }
    k.box(0, 2.1, -0.1, 1.5, 1.7, 0.95, st, { taper: 1.12 }); for (const d of [-1, 1]) { k.box(d * 0.95, 2.3, -0.1, 0.4, 1.5, 0.6, st); k.box(d * 0.82, 2.15, 0.5, 0.36, 0.34, 1.2, st); } k.box(0, 3.5, 0.1, 1.5, 0.34, 0.9, b);
    k.box(0, 3.75, 0, 0.9, 1.05, 0.85, st); k.box(0, 3.7, -0.15, 1.5, 1.15, 0.7, g, { taper: 0.78 }); for (const d of [-1, 1]) { k.box(d * 0.56, 3.35, 0.12, 0.34, 0.9, 0.5, g); k.box(d * 0.56, 3.55, 0.39, 0.32, 0.12, 0.05, b); k.box(d * 0.56, 3.85, 0.39, 0.32, 0.12, 0.05, b); k.box(d * 0.2, 4.3, 0.43, 0.2, 0.1, 0.05, C.dark); } k.box(0, 3.95, 0.44, 0.13, 0.28, 0.12, st); k.box(0, 3.3, 0.46, 0.2, 0.5, 0.2, g); k.cyl(0, 4.75, -0.05, 0.62, 0.5, 0.8, 8, s >= 4 ? EG.red : st); k.cyl(0, 5.2, -0.1, 0.12, 0.42, 0.8, 8, s >= 4 ? '#fff8e8' : st); k.box(0, 4.75, 0.45, 0.12, 0.35, 0.12, C.gold);
  }, u);
}
function cliff(k, s) {
  mansard(k, 0, 0.1, -4.2, 20, 6.4, 5.4, 1, EG.rock, EG.rockD); mansard(k, -0.4, 5.3, -4.6, 17.4, 5, 3.6, 1.1, EG.rockD, EG.rock); mansard(k, 1, 8.8, -5, 12, 3.6, 1.6, 0.9, EG.rock, EG.sandD); for (const [x, y, z, r, c] of [[-8.6, 0.6, -2, 2, 0], [8.8, 0.8, -2.2, 2.2, 1], [-8.8, 3.4, -4.4, 2.2, 1], [8.4, 3.6, -4.6, 2.2, 0], [-6, 7.6, -5, 1.8, 0], [7, 7.4, -5, 1.6, 1], [9.4, 0.4, 0.6, 1.2, 0], [-9.2, 0.3, 0.6, 1.1, 1]]) k.ball(x, y, z, r, c ? EG.rockD : EG.rock, { detail: 0, sy: 0.9, ry: x }); for (let i = 1; i < 4; i++) k.box(0, i * 1.5, -4.2, 19.6 - i * 0.6, 0.14, 6.2 - i * 0.55, EG.rockD);
}
function buildSimbel(k, s, out) {
  plaza(k, 'simbel', s); cliff(k, s); out.h = 11.6;
  if (s === 1) { dune(k, -2, 0.4, 6.6, 3.6); dune(k, 4.6, 0.8, 5.2, 2.4, EG.sandD); dune(k, -7, 2, 3.4, 1.2, EG.sandD); k.at(1.6, 1.9, -0.4, 0.1, () => { k.box(0, 0, 0, 1.2, 1.3, 1.1, EG.stone); k.box(0, 0, -0.2, 2, 1.5, 0.9, EG.stoneD, { taper: 0.78 }); k.cyl(0, 1.3, -0.05, 0.75, 0.62, 0.7, 8, EG.stone); for (const d of [-0.28, 0.28]) k.box(d, 0.75, 0.56, 0.26, 0.12, 0.06, C.dark); k.box(0, 0.35, 0.58, 0.18, 0.4, 0.14, EG.stone); }); k.rubble(4, 4.2, 2, 8, EG.rockD); k.palm(-8, 4.6, 1); camel(k, -4.6, 0.1, 5, 0.75, 2); return; }
  const W = 13.8, H = 7.2, st = s >= 4 ? '#f0c684' : EG.stone; k.box(0, 0.1, -1.6, W, H, 1.6, st, { taper: 0.95 }); k.box(0, 0.1, 0.4, W, 0.7, 3, EG.stoneD); out.h = 11.8;
  if (s === 2) { colossus(k, -5, 0.8, 0.2, 1.05, 2); colossus(k, -1.9, 0.8, 0.2, 1.05, 2, true); dune(k, 4.6, 0.8, 4.6, 3.4); dune(k, 1.6, 2.2, 2.6, 1.2, EG.sandD); k.box(1.6, 0.8, -0.75, 1.5, 2.6, 0.1, C.dark); for (const x of [5.6, 8]) { k.cyl(x, 0.1, 3.4, 0.06, 0.06, 4, 5, EG.wood); } k.box(6.8, 3.2, 3.2, 3, 0.12, 0.9, C.wood); k.beam([5.6, 0.2, 3.4], [8, 3.2, 3.4], 0.07, EG.wood); k.palm(-8.4, 4.4, 1); return; }
  for (const x of [-5.1, -2.15, 2.15, 5.1]) colossus(k, x, 0.8, 0.2, 1.05, s, s === 3 && x === -2.15); k.box(0, 0.8, -0.72, 1.7, 3.1, 0.12, s >= 5 ? C.gold : EG.stoneL); k.box(0, 0.8, -0.64, 1.1, 2.6, 0.12, '#3f2723'); k.box(0, H - 0.1, -1.5, W * 0.98, 0.5, 1.9, EG.stoneL); if (s >= 4) k.lit(0.5, () => k.box(0, 0.8, -0.58, 0.8, 2.2, 0.06, '#ffb13c'));
  if (s >= 4) { for (let i = 0; i < 17; i++) { const x = -6.2 + i * 0.775; k.box(x, H + 0.4, -1.2, 0.42, 0.6, 0.5, s >= 5 ? C.gold : '#e0a95c'); k.ball(x, H + 1.1, -1.2, 0.2, s >= 5 ? C.gold : '#e0a95c', { detail: 0 }); } for (let i = 0; i < 26; i++) k.box(-6.3 + i * 0.505, H - 0.02, -0.52, 0.26, 0.34, 0.06, i % 3 === 0 ? EG.red : i % 3 === 1 ? EG.blue : C.gold); k.statue(0, 4.5, -0.6, 1.2, s >= 5 ? C.gold : EG.stoneL, { base: false }); k.ball(0, 6.5, -0.6, 0.35, EG.red, { detail: 1 }); for (const x of [-3.6, 3.6]) for (let i = 0; i < 4; i++) k.box(x, 1.6 + i * 1.2, -0.74, 0.5, 0.7, 0.06, i % 2 ? EG.red : EG.turq); for (const d of [-1, 1]) { k.palm(d * 8.8, 3.4, 1.1); miniSphinx(k, d * 2.6, 0.1, 4.6, 0.75, s >= 5 ? C.gold : EG.stoneL); } }
  else { k.palm(-8.8, 3.4, 1.1); k.palm(8.8, 3.6, 1); }
  if (s >= 5) { for (const d of [-1, 1]) { needle(k, d * 7.4, 3.8, 5, EG.stoneL, C.gold); brazier(k, d * 1.3, 2.4, out, 0.1); brazier(k, d * 4.8, 5.4, out); } k.box(0, 0.13, 4.8, 1.8, 0.05, 4.6, EG.blue); for (const x of [-6.9, 6.9]) k.box(x, 0.8, -0.72, 0.3, H - 1, 0.1, C.gold); }
}

/* ---------- 4 Saladin Citadel, 21 x 19 ---------- */
function buildCitadel(k, s, out) {
  plaza(k, 'citadel', s); const st = s >= 4 ? '#f7e0b4' : s === 3 ? EG.stoneL : EG.stone, dk = s >= 4 ? '#ddb47c' : EG.stoneD, X = 8.6, Z0 = -7.6, Z1 = 4.4;
  const tower = (x, z, h, r) => { k.cyl(x, 0.1, z, r, r * 1.12, h, 10, st); for (let i = 1; i < 4; i++) k.cyl(x, 0.1 + h * i * 0.24, z, r * 1.1 - i * r * 0.025, r * 1.1 - i * r * 0.02, 0.14, 10, dk); if (s < 2) return; k.cyl(x, 0.1 + h, z, r * 1.22, r, 0.35, 10, dk); merlons(k, 8, r * 1.08, h + 0.45, st, x, z, 0.5, 0.6); if (s >= 4) k.flag(x, h + 0.4, z, 2, s >= 5 ? C.gold : EG.red, { w: 1, fh: 0.6, stripe: '#fff' }); };
  const wall = (x0, z0, x1, z1, h) => { const L = Math.hypot(x1 - x0, z1 - z0); k.box((x0 + x1) / 2, 0.1, (z0 + z1) / 2, L, h, 1, st, { ry: -Math.atan2(z1 - z0, x1 - x0) }); k.box((x0 + x1) / 2, h * 0.5, (z0 + z1) / 2, L, 0.16, 1.08, dk, { ry: -Math.atan2(z1 - z0, x1 - x0) }); if (s >= 2) merlonRow(k, x0, z0, x1, z1, h + 0.1, Math.round(L / 0.95), st); };
  if (s === 1) { tower(-X, Z1, 2.6, 1.5); tower(X, Z0, 4, 1.5); for (const [x, h] of [[-6, 1.4], [-3.6, 2.2], [4.6, 1.1], [6.8, 1.9]]) k.box(x, 0.1, Z1, 2.3, h, 1, st); for (const [z, h] of [[-5, 2.6], [-2.4, 1.6], [1.4, 0.9]]) k.box(-X, 0.1, z, 1, h, 2.5, dk); for (const [x, h] of [[-5, 1.8], [-1, 2.8], [3, 2.4]]) k.box(x, 0.1, Z0, 3.8, h, 1, dk); dune(k, 0, -2.6, 4.4, 1.6); dune(k, 5, -0.6, 3, 1, EG.sandD); k.dome(-2.6, 0.1, -2, 1.5, 1.2, 10, EG.stoneD, { cut: 0.5 }); k.rubble(2, 1.4, 2.6, 14, dk); k.palm(-4.8, 1.6, 1); k.palm(6.8, 6.6, 1); out.h = 6; return; }
  const h = [0, 0, 2.8, 3.2, 3.5, 3.7][s]; for (const [x, z] of [[-X, Z0], [X, Z0], [-X, Z1], [X, Z1]]) tower(x, z, h + 1.4, 1.5); wall(-X, Z0, X, Z0, h); wall(-X, Z0, -X, Z1, h); wall(X, Z0, X, Z1, h); wall(-X, Z1, -2.6, Z1, h); wall(2.6, Z1, X, Z1, h);
  for (const d of [-1, 1]) { k.cyl(d * 2.5, 0.1, Z1 + 0.3, 1, 1.15, h + 1.6, 10, st); k.cyl(d * 2.5, h + 1.7, Z1 + 0.3, 1.25, 1, 0.3, 10, dk); merlons(k, 7, 1.1, h + 2, st, d * 2.5, Z1 + 0.3, 0.45, 0.5); } k.arch(0, 0.1, Z1, 3.6, h + 1, 1.2, 2, h * 0.86, dk, { back: EG.wood, seg: 7 }); merlonRow(k, -1.4, Z1 + 0.3, 1.4, Z1 + 0.3, h + 1.1, 3, st); out.h = h + 5;
  if (s === 2) { k.box(0, 0.1, -3, 6, 2.6, 5, st); k.box(0, 2.7, -3, 6.4, 0.3, 5.4, dk); k.dome(0, 3, -3, 1.6, 1.2, 10, EG.stoneD); for (const x of [-2, 2]) k.box(x, 0.8, -0.48, 0.8, 1.1, 0.1, C.dark); k.box(0, 0.1, -0.46, 1.1, 1.8, 0.1, EG.wood); k.palm(-5.8, -1, 1); k.palm(5.8, 1.4, 1); return; }
  /* the great domed mosque inside the walls */
  const mz = -2.8, bh = s >= 4 ? 5.4 : 4.6, dm = s >= 5 ? '#cfe0ea' : s >= 4 ? '#b9cbd6' : '#a9b7bf', tr = s >= 5 ? C.gold : dk, wl = s >= 4 ? EG.pale : EG.stoneL;
  k.box(0, 0.1, mz, 9.6, 0.6, 8.8, dk); k.box(0, 0.5, mz, 8.4, bh, 7.6, wl); k.box(0, 0.5 + bh, mz, 8.8, 0.3, 8, tr); for (const y of [0.45, 0.72]) k.box(0, bh * y, mz, 8.5, 0.14, 7.7, dk);
  for (const [ry, w, dd] of [[0, 8.4, 7.6], [Math.PI / 2, 7.6, 8.4], [Math.PI, 8.4, 7.6], [-Math.PI / 2, 7.6, 8.4]]) k.at(0, 0, mz, ry, () => { for (let i = 0; i < 5; i++) { const x = (i - 2) * w / 5.4; k.arch(x, 0.5, dd / 2 + 0.04, 1.3, bh * 0.44, 0.14, 0.9, bh * 0.38, wl, { back: i === 2 && !ry ? EG.wood : '#6a5a5c', seg: 6 }); k.lit(s >= 4 ? 0.5 : 0, () => k.arch(x, bh * 0.58, dd / 2 + 0.03, 0.9, 1.2, 0.1, 0.6, 1, wl, { back: s >= 4 ? '#ffca5c' : '#6a5a5c', seg: 5 })); } });
  const dy = 0.8 + bh; k.cyl(0, dy, mz, 2.9, 3, 1, 14, wl); k.lit(s >= 4 ? 0.5 : 0, () => ringDo(12, 2.93, 2.93, (a, b, q) => k.box(a, dy + 0.2, b, 0.4, 0.6, 0.1, s >= 4 ? '#ffca5c' : '#6a5a5c', { ry: q }), 0, mz)); k.dome(0, dy + 1, mz, 3, 2.9, 16, dm, { rings: 6 }); if (s >= 5) domeRibs(k, 0, dy + 1, mz, 3.02, 2.92, 12, C.gold, 0.1, 6); k.cyl(0, dy + 3.8, mz, 0.05, 0.12, 1.3, 6, C.gold); k.ball(0, dy + 4.2, mz, 0.2, C.gold, { detail: 0 }); k.torus(0, dy + 5.2, mz, 0.26, 0.06, 8, C.gold, { rx: Math.PI / 2 }); out.h = dy + 6;
  for (const x of [-3.3, 3.3]) for (const z of [-3, 3]) { k.cyl(x, dy, mz + z, 0.75, 0.8, 0.8, 8, wl); k.dome(x, dy + 0.8, mz + z, 0.82, 0.85, 8, dm); k.ball(x, dy + 1.75, mz + z, 0.1, C.gold, { detail: 0 }); } k.palm(-6.6, 2.4, 0.9); k.palm(6.6, 2.4, 0.9);
  if (s === 3) return;
  /* half domes and two pencil minarets */
  for (const [x, z] of [[0, 3.9], [0, -3.9], [4.3, 0], [-4.3, 0]]) { k.cyl(x * 0.94, dy - 0.2, mz + z * 0.9, 1.9, 1.9, 0.5, 12, wl); k.dome(x * 0.94, dy + 0.3, mz + z * 0.9, 1.9, 1.4, 12, dm); }
  for (const d of [-1, 1]) { const x = d * 5.4, z = mz + 4.2, mh = s >= 5 ? 16 : 14; k.box(x, 0.1, z, 1.7, bh * 0.8, 1.7, wl); k.cyl(x, bh * 0.8, z, 0.5, 0.66, mh * 0.4, 10, wl); k.cyl(x, bh * 0.8 + mh * 0.4, z, 0.9, 0.5, 0.35, 10, tr); k.cyl(x, bh * 0.8 + mh * 0.42, z, 0.4, 0.46, mh * 0.24, 10, wl); k.cyl(x, bh * 0.8 + mh * 0.65, z, 0.74, 0.4, 0.3, 10, tr); k.cyl(x, bh * 0.8 + mh * 0.67, z, 0.34, 0.36, 0.7, 10, wl); k.cyl(x, bh * 0.8 + mh * 0.71, z, 0, 0.46, 2.4, 10, s >= 5 ? C.gold : dm); out.h = bh * 0.8 + mh * 0.71 + 3; }
  for (const d of [-1, 1]) { k.lamp(d * 6.6, 7.4); k.palm(d * 8, 7, 0.9); }
  if (s >= 5) { for (const d of [-1, 1]) { gardenBed(k, d * 5.2, 6.6, 2.4, 1.2, 10, [EG.red, '#fff', C.gold]); brazier(k, d * 2.6, 6.4, out); k.lantern(d * 1.35, 2.9, Z1 + 0.9, 0.24, '#ffb13c'); } k.box(0, 0.13, 7, 2, 0.05, 4, EG.red); for (const [x, z] of [[-X, Z0], [X, Z0], [-X, Z1], [X, Z1]]) k.cyl(x, h + 1.5, z, 1.35, 1.35, 0.12, 10, C.gold); }
}

/* ---------- 5 Great Pyramids, 33 x 27 ---------- */
function stepped(k, x, z, w, h, n, c1, c2, part = 1) { const m = Math.round(n * part); for (let i = 0; i < m; i++) { const q = w * (1 - i / n); k.box(x, 0.1 + i * h / n, z, q, h / n + 0.02, q, i % 2 ? c1 : c2); } if (part === 1) pyramid(k, x, 0.1 + h * (1 - 1 / n), z, w / n, h / n * 1.5, c2); return 0.1 + m * h / n; }
function buildGiza(k, s, out) {
  plaza(k, 'giza', s); const P = [[-6.6, -4.4, 15, 10.6], [8, -5.8, 12, 9], [10.4, 4.6, 7, 5]];
  const blocks = (x, z, n) => { for (let i = 0; i < n; i++) k.box(x + (i % 3) * 1.05, 0.1 + Math.floor(i / 3) * 0.66, z + (i % 2) * 0.1, 0.95, 0.66, 0.8, i % 2 ? EG.stone : EG.stoneL); };
  if (s === 1) { const t = stepped(k, -5.6, -4, 14, 10, 12, EG.stone, EG.stoneD, 0.25); for (let i = 0; i < 8; i++) k.box(-10 + i * 1.3 + (i > 4 ? 2 : 0), t, -5 + (i % 3) * 1.6, 1.1, 0.7, 0.9, EG.stoneL, { ry: i * 0.2 }); mansard(k, 2.6, 0.1, -3, 4, 3, 1, 0.5, EG.sandD); blocks(4.6, 2, 8); dune(k, 9.6, -6, 6, 2.2); dune(k, 11.6, 1.6, 3.6, 1.4, EG.sandD); dune(k, -13, 4.6, 3, 1.2, EG.sandD); k.box(1.4, 0.1, 5.2, 1.6, 0.16, 3, EG.wood); k.box(1.4, 0.26, 5.2, 1.1, 0.9, 1.4, EG.stoneL); k.cyl(-11, 0.1, 6.4, 0.07, 0.07, 3, 5, EG.wood); pyramid(k, -11, 1.4, 6.4, 3.4, 1.5, '#e9d2a4'); camel(k, -7.4, 0.1, 7, 0.95, 2, CLOTH[0]); camel(k, -4.8, 0.1, 8.2, 0.9, 2.4, CLOTH[1]); k.palm(13.8, 7, 1.2); out.h = 5; return; }
  if (s === 2) { stepped(k, 10.4, 4.6, 7, 5, 8, EG.stone, EG.stoneD); const t = stepped(k, -6.6, -4.4, 15, 10.6, 13, EG.stone, EG.stoneD, 0.55); for (let i = 0; i < 6; i++) k.box(-8.6 + i * 0.9, t, -5.4 + (i % 2) * 1.4, 0.9, 0.66, 0.8, EG.stoneL); /* building ramp */ for (let i = 0; i < 9; i++) k.box(1.6, 0.1, -10 + i * 1.5, 2, 5.4 - i * 0.6, 1.52, i % 2 ? EG.sandD : '#d6a865'); k.box(-7, t, -4, 0.2, 2.6, 0.2, EG.wood); k.beam([-7, t + 2.5, -4], [-4.6, t + 2, -3], 0.14, EG.wood); dune(k, 9.6, -6.4, 5.4, 2); blocks(-13.4, 5.4, 9); camel(k, -6, 0.1, 7.6, 0.95, 1.8, CLOTH[0]); camel(k, -3.2, 0.1, 8.2, 0.95, 2, CLOTH[1]); k.palm(-14, -10, 1.2); k.palm(2.4, 8.6, 1.1); out.h = 9; return; }
  if (s === 3) { P.forEach(([x, z, w, h], i) => stepped(k, x, z, w, h, [13, 11, 7][i], EG.stone, i === 1 ? '#dcae6c' : EG.stoneD)); pyramid(k, 8, 7, -5.8, 2.8, 2.25, EG.pale); out.h = 12.6; }
  else { /* smooth white casing, gold capstones */
    P.forEach(([x, z, w, h], i) => { const c = s >= 5 ? '#fff6dc' : '#fbe9c2', e = s >= 5 ? '#f6dc9c' : '#ebcf98', f = 0.8, dx = x, n = 5; k.box(x, 0.1, z, w + 0.8, 0.3, w + 0.8, EG.stoneD); for (let j = 0; j < n; j++) { const a = w * (1 - f * j / n), b = w * (1 - f * (j + 1) / n); pyramid(k, dx, 0.4 + h * f * j / n, z, a, h * f / n, j % 2 ? e : c, { top: b }); if (s >= 5) { const q = b * 1.01; k.box(dx, 0.36 + h * f * (j + 1) / n, z, q, 0.1, q, C.gold); } } k.lit(s >= 5 ? 0.45 : 0.15, () => pyramid(k, x, 0.4 + h * f, z, w * (1 - f) * 1.03, h * (1 - f) * 1.03, C.gold)); k.box(x, 0.4, z + w * 0.47, 1.1, 1.3, 0.8, EG.stoneD); k.box(x, 0.4, z + w * 0.5 + 0.05, 0.6, 1, 0.5, C.dark); }); out.h = 13;
    for (const x of [1.6, -0.2, -2]) pyramid(k, x - 12, 0.1, 5.6 + x * 0.1, 1.7, 1.3, EG.stoneL);
    /* temple with lotus columns at the end of a causeway */
    k.box(-6.6, 0.1, 5.2, 2, 0.14, 5, EG.stoneL); k.box(-6.6, 0.1, 8.2, 6.4, 0.4, 3.4, EG.stoneD); for (let i = 0; i < 5; i++) for (const z of [7, 9.4]) lotus(k, -9.2 + i * 1.3, 0.5, z, 0.26, 2.4, EG.pale, s >= 5 ? C.gold : EG.turq); k.box(-6.6, 2.9, 8.2, 6.6, 0.4, 3.6, EG.stoneL); k.box(-6.6, 3.3, 8.2, 6.9, 0.18, 3.9, s >= 5 ? C.gold : EG.turq); for (let i = 0; i < 12; i++) k.box(-9.6 + i * 0.545, 2.98, 10.02, 0.26, 0.24, 0.04, i % 2 ? EG.red : EG.blue); }
  for (const [x, z, q] of [[14.4, 9, 1.2], [-14.4, 1.6, 1.1], [3.6, 5.4, 1.1], [2, -11.4, 1.1]]) k.palm(x, z, q); camel(k, 3.4, 0.1, 8.4, 0.95, 1.4, CLOTH[0]); camel(k, 0.8, 0.1, 9.2, 0.95, 1.7, CLOTH[1]); if (s >= 4) camel(k, 6, 0.1, 9, 0.95, 1.2, CLOTH[3]);
  if (s >= 5) { for (const d of [-1, 1]) { needle(k, d * 3.2 - 0.6, 10.4, 5.4, EG.stoneL, C.gold); brazier(k, d * 1.8 - 0.6, 11.2, out); } for (let i = 0; i < 4; i++) for (const d of [-1, 1]) miniSphinx(k, 1 + d * 1.9, 0.1, 6.6 - i * 2.4, 0.6, C.gold, d * -1.57); pool(k, -12.6, 8.4, 1.6, 2.2, 0, 6.283, 0.28, 12, 3); rim(k, arcPts(-12.6, 8.4, 1.7, 2.3, 0, 6.283, 12), 0.1, 0.28, 0.3, C.gold); k.box(1, 0.13, 3, 2, 0.04, 10, EG.blue); }
}

const CAIRO_SITES = onLadder([
  { id: 'sphinx', name: 'Great Sphinx', the: 'the Great Sphinx', build: buildSphinx, x: -25, z: 18, w: 17, d: 15, ry: 0, gate: [0, 7.5], q: [0, 1], exit: 4.4, road: 'sphinx', glow: '#ffb566', guideName: 'Amira', fact: 'Nobody will say what happened to the nose.',
    spot: (s, r) => { const d = r() < 0.5 ? -1 : 1; return r() < 0.5 ? [d * (2.3 + r() * 1.2), 0.14, 2.6 + r() * 2.8] : [d * (2.4 + r() * 3.2), 0.14, 4 + r() * 1.4]; }, look: [0, 1] },
  { id: 'khan', name: 'Khan el-Khalili', the: 'Khan el-Khalili', build: buildKhan, x: 57.5, z: -25, w: 17, d: 14, ry: 0, gate: [0, 7], q: [0, 1], exit: 4.6, road: 'khan', glow: '#ffb45a', guideName: 'Karim', fact: 'The first price is a conversation starter.',
    spot: (s, r) => [(r() - 0.5) * (s >= 4 ? 6 : 8), 0.14, 0.6 + r() * 4], look: [0, -3] },
  { id: 'simbel', name: 'Abu Simbel', the: 'Abu Simbel', build: buildSimbel, x: -49, z: -51, w: 21, d: 15, ry: 0, gate: [0, 7.5], q: [0, 1], exit: 4.6, road: 'simbel', glow: '#ffbe74', hours: [5, 22], guideName: 'Nadia', fact: 'Moved uphill, block by block, to stay dry.',
    spot: (s, r) => [(r() - 0.5) * 11, 0.14, 2.7 + r() * 3], look: [0, 0] },
  { id: 'citadel', name: 'Saladin Citadel', the: 'the Saladin Citadel', build: buildCitadel, x: 56, z: 29, w: 21, d: 19, ry: 0, gate: [0, 9.5], q: [0, 1], exit: 4.6, road: 'citadel', glow: '#ffdaa4', hours: [7, 24], guideName: 'Youssef', fact: 'The best sunset in the city, guards included.',
    spot: (s, r) => r() < 0.7 ? [(r() - 0.5) * 9, 0.14, 6 + r() * 2.2] : [(r() - 0.5) * 9, 0.14, 1.8 + r() * 1.4], look: [0, 0] },
  { id: 'giza', name: 'Great Pyramids', the: 'the Great Pyramids', build: buildGiza, x: -60, z: 6, w: 33, d: 27, ry: 0, gate: [0, 13.5], q: [0, 1], exit: 5, road: 'giza', glow: '#ffad58', guideName: 'Layla', fact: 'Two million blocks, and not one instruction sheet.',
    spot: (s, r) => r() < 0.7 ? [-3 + r() * 12, 0.14, 10.2 + r() * 1.8] : [1 + (r() - 0.5) * 2, 0.14, 4 + r() * 5], look: [0, -4] }
]);

/* How high the town lies, see PARIS_HILLS: the Mokattam under the Citadel, and the edge of the desert that carries the Pyramids. */
const CAIRO_HILLS = [[68, 32, 40, 38, 0, 8], [-66, 4, 42, 36, 0, 6], [52, -62, 40, 22, 0, 3]];
/* The streets are those of OpenStreetMap, much simplified: the Nile with a road on both banks, Tahrir Square on the eastern one, from there Ramses Street to
   the station, Al-Azhar Street to the bazaar and Qasr al-Aini to the south, Salah Salem along the hills below the Citadel; on the western bank the
   long straight Pyramids Road out to Giza. */
function cairoPlan() {
  const river = { x: -4, amp: 9, freq: 0.04, phase: 8, half: 7, level: -1.5 }, { bridges, end } = riverPoints(river, [-34, 2, 42]), P = { x: 27, z: 0, r: 7.5 }, G = (d) => ringPoint(d, 88, 76);
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 4.15 * Math.hypot(1, L(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1);
  return {
    map: { x: 0, z: 0, a: 88, b: 76, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[24, 9.4, 0.1], [-16.5, 9.8, 0.09]], park: [62, 5], hills: CAIRO_HILLS, balloons: [[-58, 25, 34], [-20, 27, 4], [44, 25, -56]],
    nodes: {
      gateQn: [W(-75)[0], -75], gateNr: [E(-75)[0], -75], gateE: G(-4), gateSE: G(37), gateS: G(70), gateSr: [E(75)[0], 75], gateSW: G(155), gateW: G(192),
      tE: ringAt(P, -22), tN: ringAt(P, -82), tW: ringAt(P, 178), tS: ringAt(P, 96),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1),
      ramses: [41.5, -43], termini: [31, -57.5], abbas: [75, -35], shubra: [52, -56], nile: E(-58), ataba: [43, -14.5], khan: [58, -9.4], salah: [76, -7], citadel: [57, 47], salahS: [75, 41], sayeda: [40, 45], aini: [27, 43],
      simbel: [-48, -34], west: [-75, -17], dokki: [-37, -7], sphinx: [-25, 34.5], haram: [-39, 32.5], giza: [-60, 28.5], faisal: [-76, 27], munib: [-50, 53], airport: [69, -50]
    },
    streets: [
      { name: 'Corniche el-Nil', rank: 1, pave: 9, pts: ['gateNr', E(-68), 'nile', E(-48), 'bE1', E(-22), E(-10), 'bE2', E(14), E(28), 'bE3', E(56), 'gateSr'] },
      { name: 'Sharia el-Nil', rank: 1, pave: 9, pts: ['gateQn', W(-62), W(-48), 'bW1', W(-22), W(-10), 'bW2', W(14), W(28), 'bW3'] },
      { name: 'Sharia Tahrir', rank: 1, pave: 10, pts: ['bE2', 'tW'] },
      { name: 'Sharia Ramses', rank: 1, pave: 10, pts: ['tN', [29.5, -20], [34.5, -32], 'ramses', [57, -40.6], 'abbas'] },
      { name: '26th of July Street', pave: 9, pts: ['bE1', [12, -36.5], [29, -45], 'ramses'] },
      { name: 'Sharia Shubra', pave: 9, pts: ['ramses', 'shubra'] },
      { name: 'Midan Ramses', rank: 1, pave: 10, pts: ['nile', 'termini', 'shubra'] },
      { name: 'Clot Bey Street', pave: 9, pts: ['ramses', [43.5, -29], 'ataba'] },
      { name: 'Al-Azhar Street', rank: 1, pave: 10, pts: ['tE', [38, -8], 'ataba', 'khan', 'salah', 'gateE'] },
      { name: 'Mohamed Ali Street', pave: 9, pts: ['ataba', [46, -3], [44.8, 6], [39.2, 20], [38.6, 32], 'sayeda'] },
      { name: 'Salah Salem', rank: 1, pave: 9, pts: ['abbas', [75.4, -26], [75.6, -17], 'salah', [79, 10], [79, 27], 'salahS', 'gateSE'] },
      { name: 'Citadel Road', pave: 10, pts: ['bE3', 'aini', 'sayeda', 'citadel', 'salahS'] },
      { name: 'Qasr al-Aini Street', rank: 1, pave: 9, pts: ['tS', [25, 21], 'aini', [27, 58], 'gateS'] },
      { name: 'Airport Road', pave: 9, pts: ['shubra', [60.4, -56.6], 'airport', [74.4, -43.4], 'abbas'] },
      { name: 'Arab League Street', rank: 1, pave: 9, pts: ['bW1', [-34, -35.5], 'simbel', [-64, -28], 'west', 'gateW'] },
      { name: 'Sudan Street', pave: 9, pts: ['simbel', [-42, -20], 'dokki', [-38.6, 12], 'haram'] },
      { name: 'Dokki Street', pave: 9, pts: ['bW2', [-24, -3], 'dokki'] },
      { name: 'Pyramids Road', rank: 1, pave: 10, pts: ['bW3', [-14, 38], 'sphinx', 'haram', 'giza', 'faisal', 'gateSW'] },
      { name: 'Desert Road', pave: 9, pts: ['west', [-82.6, -3], [-82.8, 13], 'faisal'] },
      { name: 'Mansouriya Road', pave: 9, pts: ['haram', [-40, 40], [-46, 46], 'munib', [-66, 47.6], 'faisal'] },
      { name: 'Giza Corniche', pave: 9, pts: ['bW3', [-10, 52], [-28, 55], 'munib'] },
      { name: '6th October Bridge', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Qasr el-Nil Bridge', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Giza Bridge', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Midan Tahrir', pave: 10, ring: 'piazza', c: P, pts: ['tE', 'tN', 'tW', 'tS'] }
    ],
    entrances: ['gateQn', 'gateNr', 'gateE', 'gateSE', 'gateS', 'gateSr', 'gateSW', 'gateW', 'termini', 'airport'],
    bus: ['bE2', 'tW', 'tS', 'aini', 'bE3', 'bW3', 'bW2']
  };
}

const CAIRO_WALLS = ['#f3d8a6', '#e6b98a', '#faecce', '#dd9f78', '#f7ead2', '#efc8a8', '#d9ac86'];
/* Cairo: high white sun, dust in the air, copper evenings. Same columns as SKY in night.js. */
const CAIRO_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#fff0c8', 3.0, '#c8dcff', '#f8c890', 1.6, '#ffffff', 0, 0]; return { sun: [-0.55, 1, 0.56], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffd8a0', 2.6, '#d4dcff', '#f4b880', 1.52, '#ffe6c4', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffc470', 3.3, '#d0c6ec', '#f4ae70', 1.48, '#ffd9a4', 0.45, 0], [18.6, '#ffb468', 3.2, '#ccbee0', '#eca068', 1.36, '#ffcc98', 0.55, 0.08], [19.5, '#ff7650', 1.35, '#a894dc', '#925a74', 1.12, '#cf8a90', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const CAIRO_SPOTS = [
  /* camels resting beside a tent */
  { n: 5, w: 7, d: 5, gap: 34, make(k, r) { const c = CLOTH[Math.floor(r() * 5)]; k.box(-1.5, 0.02, -0.6, 3.2, 0.06, 2.6, '#c8503c'); k.box(-1.5, 0.05, -0.6, 2.6, 0.06, 2, '#e8b25a'); for (const a of [-2.9, -0.1]) for (const b of [-1.7, 0.5]) k.cyl(a, 0.05, b, 0.05, 0.05, b > 0 ? 1.7 : 2, 5, EG.wood); for (let i = 0; i < 6; i++) k.box(-2.9 + (i + 0.5) * 0.5, 1.9, -0.6, 0.5, 0.07, 2.5, i % 2 ? '#fff3dc' : c, { rx: 0.13 }); camel(k, 1.9, -0.1, -0.8, 0.85, 0.5, c); camel(k, 2.2, -0.1, 1.3, 0.8, -0.4, CLOTH[2]); k.cyl(-1.5, 0.1, -0.6, 0.45, 0.45, 0.25, 8, '#d9a441'); } },
  /* a palm garden with a water basin */
  { n: 12, w: 6.2, d: 5.4, gap: 20, tall: true, make(k, r) { BED(k, 6.2, 5.4, '#dcc18c', '#e9c88e'); k.box(0, 0.08, 0, 2.6, 0.26, 1.7, EG.stoneL); k.lit(0.1, () => k.box(0, 0.32, 0, 2.2, 0.06, 1.3, '#3fa9c4')); for (const [x, z] of [[-2, -1.5], [2.1, -1.4], [-2.1, 1.4]]) k.palm(x, z, 0.75 + r() * 0.15, 0.1); k.bush(2, 1.4, 0.8, 0.1, '#e87f9c'); } },
  SPOT.market(14, 18, ['#cf4a33', '#2fa8b8', '#8a4a96', '#e0962e'], ['#e0962e', '#c8402e', '#f0cf5a', '#7f9f4a']),
  SPOT.tables(14, 17, '#d2a06a', ['#2f8f9e', '#cf4a33', '#fff3dc', '#e0a23a'], { top: '#e8c47a', pot: '#e87f9c' }),
  /* green beds along little channels */
  SPOT.plot(16, 14, '#a5764a', '#dfb87c', ['#6fae3f', '#8fbf4a', '#5f9a3a', '#a4c95a']),
  /* carpets hung out over poles */
  { n: 12, w: 4.4, d: 2.4, gap: 18, make(k, r) { for (const x of [-1.9, 1.9]) k.cyl(x, 0.05, 0, 0.06, 0.07, 1.9, 5, EG.wood); k.beam([-1.9, 1.85, 0], [1.9, 1.85, 0], 0.09, EG.wood); for (let i = 0; i < 3; i++) { const x = -1.2 + i * 1.2, c = CLOTH[Math.floor(r() * 5)]; k.wave(0.012, () => { k.box(x, 0.6, 0, 0.95, 1.25, 0.07, c); k.box(x, 0.85, 0, 0.6, 0.72, 0.11, '#fbe6bc'); k.box(x, 1.02, 0, 0.3, 0.36, 0.15, c); }); } } },
  /* a potter's yard */
  { n: 10, w: 3.6, d: 2.6, gap: 20, make(k, r) { FLOOR(k, 3.6, 2.6, 0.09, '#dcb47c'); [[-1.1, -0.4, 0.42], [-0.2, -0.6, 0.5], [0.8, -0.4, 0.44], [-0.6, 0.5, 0.34], [0.4, 0.5, 0.3], [1.2, 0.5, 0.36]].forEach(([x, z, s], i) => { const c = ['#c8764a', '#d98d5a', '#b8623c'][i % 3]; k.cyl(x, 0.08, z, s, s * 0.55, s * 1.1, 8, c); k.cyl(x, 0.08 + s * 1.1, z, s * 0.45, s, s * 0.5, 8, c); k.cyl(x, 0.08 + s * 1.6, z, s * 0.58, s * 0.45, s * 0.22, 8, '#e8b27a'); }); } },
  /* leftovers of a temple */
  { n: 8, w: 5.4, d: 3.6, gap: 32, make(k) { FLOOR(k, 5.4, 3.6, 0.12, '#e3bd84'); lotus(k, -1.7, 0.12, -0.7, 0.32, 2.3, EG.pale, EG.turq); lotus(k, 0, 0.12, -0.7, 0.32, 2.3, EG.pale, EG.red); k.box(-0.85, 2.42, -0.7, 2.7, 0.34, 0.8, EG.stoneL); k.cyl(1.7, 0.12, -0.6, 0.34, 0.36, 0.7, 8, EG.pale); k.cyl(1.1, 0.42, 0.9, 0.3, 0.3, 1.5, 8, EG.pale, { rz: Math.PI / 2, ry: 0.4 }); k.box(-1.4, 0.12, 0.9, 0.8, 0.5, 0.6, EG.stoneL, { ry: 0.5 }); } },
  SPOT.tree(38, 7.5, '#f3d9a6', (k, r) => r() < 0.75 ? k.palm(0, 0, 0.8, 0.3) : k.tree(0, 0, 0.8, 0.3, C.gold), ['#e87f9c', '#fff3e0', '#f0a92e']),
  SPOT.bed(30, 8, '#f3d9a6', ['#e87f9c', '#fff3e0', '#f0a92e'], (k, r) => { if (r() < 0.5) { for (const [x, z] of [[-0.8, 0], [0, 0.2], [0.8, -0.1]]) { k.cyl(x, 0.05, z, 0.36, 0.3, 0.5, 8, '#c8a06a'); k.ball(x, 0.6, z, 0.32, ['#e0962e', '#c8402e', '#8a5a30'][Math.floor(r() * 3)], { detail: 0, sy: 0.6 }); } } else { k.pot(-0.7, 0.05, 0, 1.1, '#e87f9c'); k.pot(0.2, 0.05, 0.2, 0.9); k.pot(0.9, 0.05, -0.1, 1, '#f0a92e'); } })
];
const CAIRO_ROOFS = ['#f6e6c2', '#ead2a4', '#e2bf98', '#f1dcb6', '#d8bd98', '#e8c9ac'];
/* Houses wall to wall as in the old town, see blocks.js; between them small mosques, squares around a fountain, and yards with a well, a palm, a loom or a camel */
const CAIRO_BLOCKS = {
  walls: CAIRO_WALLS, base: [EG.stoneD], roofs: [[CAIRO_ROOFS[0], CAIRO_ROOFS[1]]], shutters: [EG.wood], cloth: CLOTH, mansard: true, floors: [1, 2, 2, 3, 3], flat: 0, court: '#e6c691', build: (...a) => inRow(cairoHouse)(...a),
  shrine: [7.6, 8.6, 40, (k, n) => {
    FLOOR(k, 7.6, 8.6, 0.14, '#e6c691'); k.box(0, 0.14, -1.2, 6, 3.1, 5.4, '#f7ead2'); for (let i = 0; i < 6; i++) k.box(0, 0.55 + i * 0.5, -1.2, 6.04, 0.2, 5.44, i % 2 ? '#dd9f78' : '#f7ead2'); k.box(0, 3.24, -1.2, 6.3, 0.22, 5.7, EG.stoneL);
    for (let i = 0; i < 7; i++) for (const z of [-3.95, 1.55]) k.box(-2.7 + i * 0.9, 3.46, z, 0.4, 0.4, 0.16, EG.stoneL); k.cyl(0, 3.4, -1.2, 1.75, 1.8, 0.8, 12, '#f7ead2'); k.dome(0, 4.2, -1.2, 1.85, 2, 12, n % 2 ? EG.turq : '#e8c9ac'); k.cyl(0, 6.15, -1.2, 0.04, 0.06, 0.7, 5, C.gold);
    k.box(0, 0.14, 1.6, 2, 2.9, 0.5, EG.stoneL); k.lit(0.15, () => k.box(0, 0.14, 1.84, 1, 1.9, 0.08, '#2f8f9e')); for (const x of [-2, 2]) k.lit(0.2, () => k.box(x, 0.95, 1.52, 0.6, 1.2, 0.08, '#7a4526'));
    minaret(k, n % 2 ? 2.9 : -2.9, 2.6, 8.4, 4, 0.1); k.palm(n % 2 ? -2.8 : 2.8, 3, 0.8);
  }],
  square: (k, n) => {
    FLOOR(k, 8.2, 7.7, 0.12, '#e6c691'); k.box(0, 0.1, 0, 6.6, 0.04, 6.1, '#f3dcae'); k.cyl(0, 0.12, 0, 1.5, 1.6, 0.5, 8, EG.pale); k.lit(0.1, () => k.cyl(0, 0.57, 0, 1.3, 1.3, 0.07, 8, EG.turq)); k.cyl(0, 0.6, 0, 0.18, 0.28, 1, 8, EG.stoneL); k.cyl(0, 1.6, 0, 0.65, 0.2, 0.2, 8, EG.turq);
    for (const [x, z] of [[-3, -2.7], [3, -2.7], [-3, 2.7], [3, 2.7]]) k.palm(x, z, 0.75 + 0.1 * (n % 3)); for (const e of [-1, 1]) { k.bench(e * 2.9, 0, -e * Math.PI / 2, 0.12); k.pot(e * 2.9, 0.12, e * 1.4, 0.9, '#e87f9c'); }
  },
  yard(k, t, R) {
    k.cyl(0, 0.02, 0, 1.9, 2, 0.07, 9, '#e6c691');
    if (t === 0) { k.cyl(0, 0.08, 0, 0.55, 0.62, 0.6, 9, EG.stoneL); k.cyl(0, 0.64, 0, 0.42, 0.42, 0.06, 9, EG.turq); for (const a of [-0.6, 0.6]) k.beam([a, 0.6, 0], [a, 1.7, 0], 0.1, EG.wood); k.beam([-0.7, 1.7, 0], [0.7, 1.7, 0], 0.12, EG.wood); }
    else if (t === 1) { k.palm(0, 0, 0.85); for (const a of [0.4, 2.5, 4.4]) k.pot(Math.cos(a) * 1.2, 0.08, Math.sin(a) * 1.2, 0.8, R() < 0.5 ? '#e87f9c' : null); }
    else if (t === 2) { for (const a of [-1, 1]) for (const b of [-0.8, 0.8]) k.cyl(a, 0.05, b, 0.06, 0.06, 1.6, 4, EG.wood); const c = CLOTH[Math.floor(R() * 6)]; for (let i = 0; i < 4; i++) k.box(-0.9 + i * 0.6, 1.64, 0, 0.6, 0.05, 1.9, i % 2 ? '#fbeccb' : c); k.box(0, 0.09, 0, 1.6, 0.05, 1.2, CLOTH[Math.floor(R() * 6)]); }
    else { for (let i = 0; i < 5; i++) { const a = i * 1.3, h = 0.5 + 0.12 * (i % 3); k.cyl(Math.cos(a) * 0.9, 0.09, Math.sin(a) * 0.9, 0.16, 0.24, h, 7, i % 2 ? '#c98a52' : '#b8623c'); } k.bush(0, 0, 0.9, 0.05, '#e87f9c'); }
  }
};
/* The car park: sandstone, carved lattices, a parapet and a turquoise dome, cloth against the sun over the ramp. See buildCarPark(). */
const CAIRO_CAR_PARK = {
  tall: [2.4, 2.6, 3.6, 3.7, 3.8, 6.4, 6.6], pave: '#dbbd8a', tar: '#8b8078', stone: EG.stone, stoneD: EG.stoneD, trim: EG.stoneL, iron: '#5a4030', ticket: EG.turq, flower: '#e87f9c', pot: '#b8623c', car: '#f3efe6',
  mouth(k, s, L, X, Rr, z0, z1) {
    const h = 2.3, n = s >= 4 ? 4 : 3; for (const x of [L, X, Rr]) { k.box(x, 0.63, z0, 0.14, h - 0.4, 0.14, EG.wood); k.box(x, 0.63, z1, 0.14, h - 0.63, 0.14, EG.wood); }
    k.box(X, h, z1, Rr - L + 0.5, 0.1, 0.1, EG.wood); k.box(X, h + 0.23, z0, Rr - L + 0.5, 0.1, 0.1, EG.wood);
    for (let i = 0; i < n; i++) { const a = L - 0.2 + i * (Rr - L + 0.4) / n, b = a + (Rr - L + 0.4) / n; k.wave(0.004, () => roofOf(k, PANE.awning, [[a, h + 0.04, z1 + 0.4], [b, h + 0.04, z1 + 0.4], [b, h + 0.42, z0 - 0.3], [a, h + 0.42, z0 - 0.3]], [EG.red, EG.turq, '#e0a23a', EG.blue][i])); }
  },
  house(k, s, w, d, h0, tall) {
    const h = h0 - 0.1, F = sidesOf(k, boxPlan(w, d)), wall = '#efcb92', pale = '#fbeccb', trim = shadeHex(wall, 1.05), wood = CAIRO_WOODS[0]; k.box(0, 0, 0, w + 0.14, 0.2, d + 0.14, EG.stoneD);
    for (const n in F) {
      const V = F[n], l = V.len, front = n === 'front'; V.wall(l / 2, 0, h + 0.42, l, 0, wall); V.pane(PANE.stone, l / 2, 0.18, 1.0, l, 0.03, shadeHex(wall, 0.86)); if (tall) V.ledge(l / 2, 2.35, l + 0.02, 0.07, 0.1, pale); V.ledge(l / 2, h + 0.34, l + 0.1, 0.06, 0.1, pale);
      const p = V.at(l / 2, 0, -0.09); k.box(p[0], h - 0.02, p[2], l, 0.45, 0.16, wall, { ry: V.ry });
      for (const t of [l * 0.18, l * 0.82]) { if (front && l < 3.2) continue; V.window(t, 0.75, 1.75, 0.6, trim, PANE.lattice, 0.05); }
      if (tall) { if (!front) for (const t of [0.28, 0.72]) V.window(l * t, 2.7, 3.6, 0.7, trim, PANE.lattice, 0.05); else for (const t of [0.14, 0.86]) V.window(l * t, 2.7, 3.5, 0.6, trim, PANE.lattice, 0.05); }
    }
    k.box(0, h - 0.06, 0, w - 0.2, 0.06, d - 0.2, '#d9b27a');
    F.front.window(w / 2, 0.1, 1.8, 1.25, CAIRO_DOORS[0], PANE.door, 0.09); k.arch(0, 0, d / 2 + 0.05, 1.7, 2.1, 0.24, 1.18, 1.78, pale); for (const e of [-1, 1]) k.box(e * 0.72, 0, d / 2 + 0.18, 0.16, 1.9, 0.06, EG.turq);
    if (tall) k.at(0, 2.5, d / 2 + 0.24, 0, () => {      // a bay of carved wood
      const Q = sidesOf(k, boxPlan(1.7, 0.5)); for (const m of ['front', 'start', 'end']) { const V = Q[m]; V.wall(V.len / 2, 0, 1.3, V.len, 0, wood); k.lit(dusk(0.05, 0.6), () => { if (m === 'front') for (const e of [-0.41, 0.41]) V.pane(PANE.lattice, V.len / 2 + e, 0.18, 1.2, 0.76, 0.02, wood); else V.pane(PANE.lattice, V.len / 2, 0.18, 1.2, V.len - 0.08, 0.02, wood); }); } k.box(0, 1.3, 0, 1.86, 0.1, 0.66, shadeHex(wood, 0.8)); k.box(0, -0.1, 0, 1.76, 0.1, 0.56, shadeHex(wood, 0.8)); });
    if (tall) { const r = 0.95; k.cyl(0, h, -0.1, r, r * 1.03, 0.6, 12, wall); k.cyl(0, h + 0.55, -0.1, r * 1.08, r * 1.08, 0.1, 12, pale); dome(k, 0, h + 0.65, -0.1, r, EG.turq, C.gold); }
    else if (s >= 2) { potted(k, -w * 0.32, h, 0.7, 1.2, '#8fae4a', this.pot); potted(k, w * 0.32, h, -0.6, 1.2, '#e87f9c', this.pot); }
  },
  first(k, x, z) { potted(k, x + 0.1, 0.1, z, 1.7, '#8fae4a', this.pot); },
  garden(k, s) {
    stoneBench(k, 0.2, -1.2, EG.stoneL, Math.PI / 2); for (const x of [0.6, 3.7]) k.palm(x, -3.3, 0.72, 0.1); parkBed(k, 2.1, -3, EG.stone, EG.stoneL, '#e87f9c'); for (const [z, a] of [[-0.6, 1.6], [0.1, 1.2]]) potted(k, 7.4, 0.1, z, a, '#8fae4a', this.pot);
    if (s >= 4) { k.palm(7.1, -3.4, 0.66, 0.1); potted(k, 6.2, 0.1, -3.6, 1.5, '#e87f9c', this.pot); }
  },
  water(k) { k.cyl(0, 0, 0, 0.8, 0.84, 0.34, 8, EG.stoneL); k.cyl(0, 0.08, 0, 0.86, 0.86, 0.14, 8, EG.turq); k.cyl(0, 0.34, 0, 0.84, 0.84, 0.07, 8, EG.pale); k.lit(0.1, () => k.cyl(0, 0.4, 0, 0.66, 0.66, 0.04, 8, C.water)); k.cyl(0, 0.4, 0, 0.1, 0.16, 0.6, 8, EG.pale); k.cyl(0, 1, 0, 0.32, 0.1, 0.12, 8, EG.turq); }
};

const CAIRO_THEME = {
  carPark: CAIRO_CAR_PARK,
  blocks: CAIRO_BLOCKS,
  /* a date palm for a street: a tall bare trunk, eight bent fronds */
  alley(k) {
    k.cyl(0, 0.05, 0, 0.1, 0.17, 2.9, 5, EG.wood, { rz: 0.03 }); k.wave(0.05, () => { for (let i = 0; i < 8; i++) { const a = i * 0.785, h = i % 2 ? 0.32 : 0.12, c = Math.cos(a), s = Math.sin(a), P = (r, y, w) => [c * r - s * w, 2.95 + y, s * r + c * w], l = i % 2 ? '#7fae45' : '#6a9a3c';
      k.quad(P(0.05, 0, -0.06), P(0.05, 0, 0.06), P(0.62, h, 0.2), P(0.62, h, -0.2), l); k.quad(P(0.62, h, -0.2), P(0.62, h, 0.2), P(1.15, h - 0.62, 0.05), P(1.15, h - 0.62, -0.05), l); } k.ball(0.12, 2.8, 0.05, 0.17, '#c8762e', { detail: 0 }); k.ball(-0.12, 2.8, -0.06, 0.15, '#b8622a', { detail: 0 }); });
  },
  calm: { trim: '#fcefd2', square: '#d9ab7c' }, spots: CAIRO_SPOTS, water: ['#2a7fae', '#358bb9', '#429ac4', '#8fcbe0', '#e4f4f8'],
  grass: '#e9c785', blobs: ['#f1d399', '#dfb771'], pave: '#f0d7a6', stones: ['#f8e6c0', '#dfbd84', '#f3dcae'], walk: '#f8e6c2', slabs: ['#ecd2a0', '#fdf2d8'], kerb: '#c79f68', tar: '#a1928c', setts: ['#97887f', '#ab9c95'], bank: '#d9b27a', wall: '#f6dfb3', flowers: [EG.red, C.gold, '#fff', '#e87f9c'],
  floors: (R, town) => town && R() < 0.5 ? 3 : R() < 0.5 ? 2 : 1, houseMax: 98,
  house: (...a) => cairoHouse(...a),
  /* temple pylons */
  gate(k) { for (const d of [-1, 1]) { k.box(d * 5.5, 0, 0, 2.9, 6.6, 2.2, '#efc98a', { taper: 0.8 }); k.box(d * 5.5, 6.6, 0, 2.7, 0.34, 2.1, EG.stoneL); for (let i = 0; i < 3; i++) k.box(d * 5.5, 1.5 + i * 1.6, 0, 2.5 - i * 0.16, 0.26, 2.24 - i * 0.12, [EG.red, EG.blue, EG.turq][i]); k.box(d * 5.5, 2.3, 1.02, 0.7, 1.9, 0.08, EG.stoneD); k.flag(d * 5.5, 6.9, 0, 1.6, EG.red, { w: 0.9, fh: 0.5, land: true, stripe: '#fff' }); } k.box(0, 4.9, 0, 9, 0.9, 1.3, '#efc98a'); k.box(0, 5.8, 0, 9.2, 0.26, 1.5, EG.stoneL); k.lit(0.3, () => k.ball(0, 5.4, 0.7, 0.36, C.gold, { detail: 1 })); for (const d of [-1, 1]) k.box(d * 0.95, 5.2, 0.7, 1.3, 0.3, 0.08, EG.blue); },
  bridge(k, n, len) { for (const d of [-1, 1]) for (const x of [-len / 2 + 1, len / 2 - 1]) { k.box(x, -1.2, d * 3.55, n ? 1.2 : 1.9, 1.25, 1.1, EG.stoneL); n ? needle(k, x, d * 3.55, 2.6, EG.stoneL, C.gold, 0.04) : miniSphinx(k, x, 0.04, d * 3.5, 0.66, '#c58a4a', x > 0 ? 1.57 : -1.57); } if (!n) for (const d of [-1, 1]) for (const x of [-3, 3]) k.lamp(x, d * 3.2, 2.2, 0.4); },
  centre(k) { k.box(0, 0.6, 0, 1.8, 0.5, 1.8, EG.stoneL); k.box(0, 1.1, 0, 1.1, 0.5, 1.1, EG.stoneD); k.box(0, 1.6, 0, 0.8, 5, 0.8, '#e8ae78', { taper: 0.62 }); for (let i = 0; i < 4; i++) for (const r of [0, 1.57, 3.14, 4.71]) k.at(0, 2 + i * 1.1, 0, r, () => k.box(0, 0, 0.4 - i * 0.034, 0.24, 0.7, 0.04, '#c98c58')); pyramid(k, 0, 6.6, 0, 0.5, 0.7, C.gold); },
  pavilion(k) { for (const a of [-1, 1]) for (const b of [-1, 1]) lotus(k, a * 0.95, 0.45, b * 0.95, 0.17, 1.9, EG.pale, EG.turq); k.box(0, 2.35, 0, 2.6, 0.24, 2.6, EG.stoneL); k.box(0, 2.59, 0, 2.9, 0.14, 2.9, EG.turq); pyramid(k, 0, 2.73, 0, 1.5, 0.8, C.gold); },
  parkTree: (k, x, z, i, s) => i % 4 === 3 ? k.bush(x, z, s * 1.1, 0.02, '#e87f9c') : i % 4 === 1 ? k.ball(x, 0.1, z, 0.55 * s, EG.rock, { detail: 0, sy: 0.65 }) : k.palm(x, z, s * 1.15),
  tree(k, x, z, q, s) {
    if (q < 0.2) k.palm(x, z, s);
    else if (q < 0.3) { k.cyl(x, 0, z, 0.07, 0.11, 1.4 * s, 5, '#8a6a4a'); k.wave(0.03, () => { k.ball(x, 1.75 * s, z, 1.05 * s, '#8f9f55', { detail: 0, sy: 0.3 }); k.ball(x + 0.6 * s, 1.6 * s, z + 0.3, 0.6 * s, '#9dab60', { detail: 0, sy: 0.32 }); }); }
    else if (q < 0.55) k.bush(x, z, s * 0.6, 0.02, '#a8a862');
    else if (q < 0.72) { k.ball(x, 0.08, z, 0.5 * s, EG.rock, { detail: 0, sy: 0.6 }); k.ball(x + 0.5 * s, 0.05, z + 0.25, 0.28 * s, EG.rockD, { detail: 0, sy: 0.6 }); }
    else if (q < 0.8) { k.cyl(x, 0, z, 0.2, 0.3, 0.5 * s, 8, '#c8764a'); k.cyl(x, 0.5 * s, z, 0.14, 0.2, 0.16, 8, '#d98d5a'); k.cyl(x + 0.55, 0, z + 0.1, 0.16, 0.24, 0.4 * s, 8, '#b8623c'); }
  },
  boat: boCairo,
  land: {
    haze: '#f4e3c4', hill: 9, peak: 22, seed: 37, road: '#d9b67c', shore: '#c9ae6a', banks: ['#8cc04c', '#9fce5a'], woods: 0.01,
    ground: ['#e9c785', '#f0d296', '#e2bb75', '#f5dba6', '#ebc47c'], high: ['#dba868', '#cf9656', '#e5b878'],
    paint: (x, y, z, rd, m) => rd < 15 || Math.hypot(x + 112, z - 34) < 23 + m * 5 || Math.hypot(x + 30, z + 112) < 19 + m * 5 ? (m < -0.15 ? '#8cc04c' : m < 0.2 ? '#9fce5a' : '#7fb345') : null,
    shape(h, x, z, t, noise) { const w = Math.sin(x * 0.075 + z * 0.05 + noise(x / 34, z / 34) * 7); return h + smooth(0.04, 0.5, t) * (Math.abs(w) ** 0.6 * 4.2 - 1); },
    lakes: [[-112, 34, 12], [-30, -112, 9]],
    fields: [['#8fc650', '#6da63e', 'rows'], ['#ecc95c', '#b9b050', 'wheat'], ['#a9d35f', '#7fb54a', 'low']], fieldCount: 16,
    trees: [[5, (k) => k.palm(0, 0, 1.35, 0)], [1, (k) => k.bush(0, 0, 1.6, 0)], [1, (k) => { k.ball(0, 0, 0, 1.3, EG.rock, { detail: 0, sy: 0.7 }); k.ball(1, 0, 0.4, 0.7, EG.rockD, { detail: 0, sy: 0.7 }); }]], treeCount: 460, avenue: 0,
    treeAt(x, y, z, wood, R) { const rd = Math.abs(x - riverX(z)) - RIVER_HALF, lake = Math.min(Math.hypot(x + 112, z - 34) - 12, Math.hypot(x + 30, z + 112) - 9); if (rd < 17 || lake < 9) return R() < 0.75 ? 0 : 1; const q = R(); return q < 0.035 ? 0 : q < 0.1 ? 2 : undefined; },
    farm(k, R, i) { const w = 3 + R() * 1.4, h = 1.9 + R() * 0.9, c = CAIRO_WALLS[i % 7]; k.box(0, -0.6, 0, w, h + 0.6, 3, c); k.box(0, h, 0, w + 0.2, 0.2, 3.2, '#fbeccb'); k.box(0, 0, 1.52, 0.8, 1.4, 0.1, '#2f8f9e'); for (const x of [-w * 0.32, w * 0.32]) k.lit(dusk(), () => k.box(x, 1, 1.52, 0.45, 0.5, 0.08, '#5c3a30')); if (i % 2) { k.box(w * 0.5 + 0.9, -0.6, -0.3, 1.8, h * 0.7 + 0.6, 2.2, CAIRO_WALLS[(i + 2) % 7]); k.dome(w * 0.5 + 0.9, h * 0.7, -0.3, 0.9, 0.9, 8, '#fbf1da'); } k.palm(-w * 0.5 - 1, 0.8, 1.1); },
    extras(L) {
      const k = L.k;
      for (const [t0, t1, w] of [[1.25, 1.7, 20], [1.3, 1.9, 14], [1.3, 2, 10]]) { const p = L.spot(t0, t1, w * 0.6); if (p) k.at(p[0], p[1] - 2, p[2], 0.45, () => stepped(k, 0, 0, w, w * 0.68, Math.round(w * 0.7), EG.stone, EG.stoneD)); }
      for (let i = 0; i < 9; i++) { const p = L.spot(1.45, 2.8, 7); if (p) k.at(p[0], p[1] - 1.5, p[2], i, () => { /* table mountains */ const w = 9 + i % 3 * 3; mansard(k, 0, 0, 0, w, w * 0.7, 4, 1.3, EG.rock, EG.rockD); mansard(k, 0.4, 3.9, 0, w - 3, w * 0.7 - 3, 2.6, 0.7, EG.rockD, EG.sandD); k.box(0, 2, 0, w - 1.1, 0.3, w * 0.7 - 1.1, EG.rockD); }); }
      for (let c = 0; c < 4; c++) { const p = L.spot(1.08, 1.7, 6, 3.5); if (!p) continue; const a = c * 1.7; for (let i = 0; i < 4; i++) { const x = p[0] + Math.cos(a) * i * 3 - 4, z = p[2] + Math.sin(a) * i * 3; camel(k, x, L.y(x, z), z, 1, Math.atan2(Math.cos(a), Math.sin(a)), CLOTH[(c + i) % 6]); } }
      for (let i = 0; i < 5; i++) { const p = L.spot(1.05, 1.6, 3, 2); if (p) k.at(p[0], p[1], p[2], i * 1.3, () => { pyramid(k, 0, 0.7, 0, 4, 1.9, CLOTH[i]); k.box(0, -0.3, 0, 3.3, 1.1, 3.3, '#f5e3bd'); k.box(0, 0, 1.67, 1, 1.2, 0.06, C.dark); k.cyl(0, 2.5, 0, 0.05, 0.05, 0.8, 5, EG.wood); }); }
    }
  }
};
function j0(R) { return Math.floor(R() * 6); }

CITIES.push((() => {
  const projects = makeProjects({ gelato: ['Juice stands', 'Mango and sugar cane on ice.'], lights: ['Lanterns and tea houses', 'Mint tea under glowing lamps.'], vespa: ['Scooter hire', 'Scooters squeeze through the bazaar.'], boats: ['Nile feluccas', 'White sails drift along the river.'], balloon: ['Balloon rides', 'Sunrise flights over the pyramids.'] });
  const goals = makeGoals(CAIRO_SITES, projects, 'the pharaoh', 'Golden');
  return {
    id: 'cairo', light: CAIRO_LIGHT, name: 'Cairo', country: 'Egypt', lat: 30, lon: 31, stars: 16, hero: 'giza', tagline: 'Sweeping up the sand', text: 'Desert wonders on the banks of the Nile.', stages: ['Buried', 'Dug out', 'Restored', 'Grand', 'Golden'], landmarks: CAIRO_SITES, projects, quests: goals, plan: cairoPlan, theme: CAIRO_THEME,
    traffic: { cinque: 9, berlina: 13, taxi: 9, van: 6, ape: 8, vespa: 6, bus: 1 },
    guideLines: ['This way, habibi!', 'No climbing!', 'Follow the flag!', 'Tea after this.', 'Any questions?', 'Mind the camel!', 'Drink some water!'], touristLines: ['Incredible!', 'Wow!', 'Selfie time!', 'So hot...', 'So old!', 'Falafel next?', 'Is that sand?', 'Photo, please?'],
    vip: { name: 'the pharaoh', cap: 'The pharaoh', from: ['gateNr', 'gateQn', 'airport'], to: ['gateS', 'gateSE', 'gateSW'], mid: ['tN', 'sphinx', 'bW1'],
      model(k) { k.box(0, -0.4, 0, 0.5, 0.42, 0.38, '#ffffff', { taper: 0.86 }); k.box(0, -0.35, 0.2, 0.18, 0.4, 0.04, C.gold); k.box(0, 0.02, 0, 0.46, 0.42, 0.3, '#c98d5e', { taper: 1.08 }); k.cyl(0, 0.36, 0, 0.26, 0.36, 0.12, 8, C.gold); k.torus(0, 0.36, 0, 0.34, 0.05, 8, EG.turq); k.box(0, 0.5, -0.12, 0.74, 0.52, 0.34, C.gold, { taper: 0.8 }); for (const d of [-1, 1]) { k.box(d * 0.3, 0.3, 0.08, 0.16, 0.5, 0.2, C.gold); for (let i = 0; i < 3; i++) k.box(d * 0.3, 0.36 + i * 0.15, 0.19, 0.15, 0.06, 0.02, EG.blue); } k.box(0, 0.94, 0, 0.5, 0.14, 0.46, C.gold); k.box(0, 0.98, 0.24, 0.08, 0.2, 0.08, EG.red); k.cyl(0.42, -0.4, 0.14, 0.03, 0.03, 1.5, 5, C.gold); } }
  };
})());
