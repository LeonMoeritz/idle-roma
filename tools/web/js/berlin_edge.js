/* What Berlin has around its middle: the houses at the edge of town (BERLIN_THEME.outer, models outer0 to outer7) and what lies on the Spree (BERLIN_THEME.harbour).
   The houses: plot 6.5 x 5.85 m, front at +z, drawn hundreds of times: 150 to 600 triangles each. scripts/main.gd (_outer) takes one with an even number for a low house (3.35 m to its eaves)
   and one with an odd number for a tall one (4.9 m), and stretches it a little: what is higher than that here stays higher there. */
const BE_FH = 1.5;
/* walls all round with their windows: bays along the front and the back, o.side along the sides; o.skip(side, floor, bay) leaves one out */
function beWalls(k, w, d, h, color, o = {}) {
  const at = boxPlan(w, d), F = sidesOf(k, at), fh = o.fh || BE_FH, n = Math.round((h - 0.2) / fh);
  for (const s in F) {
    const W = F[s], main = s === 'front', side = s === 'start' || s === 'end', bays = side ? o.side ?? 2 : o.bays || 5; W.wall(W.len / 2, 0, h, W.len, 0, side && o.fire ? o.fire : color); if (o.base) W.pane(PANE.stone, W.len / 2, 0.01, o.foot || 1.4, W.len, 0.02, o.base);
    for (let l = o.from ?? 0; l < n; l++) for (let i = 0; i < bays; i++) { if (o.skip && o.skip(s, l, i)) continue; const t = (i + 0.5) / bays * W.len, y = l * fh + (l ? 0.38 : 0.5); W.window(t, y, y + (o.wh || 0.95), o.ww || 0.64, o.trim || '#d9d1be'); if (main && o.brow && l) W.ledge(t, y + 0.99, 0.82, 0.1, 0.07, o.trim); }
    if (o.cornice) W.ledge(W.len / 2, h - 0.16, W.len + 0.24, 0.15, 0.18, o.trim);
  }
  return { at, F };
}
/* a flat roof of tar with an edge, the hut over the stairs and what else stands there */
function beFlat(k, w, d, h, edge, hut = true) {
  k.box(0, h, 0, w + 0.08, 0.24, d + 0.08, edge); k.box(0, h + 0.24, 0, w - 0.3, 0.012, d - 0.3, '#77736d'); if (!hut) return;
  k.box(-w * 0.2, h + 0.24, -d * 0.15, 1.3, 0.75, 1.2, '#c9c5bb'); k.box(-w * 0.2, h + 0.99, -d * 0.15, 1.42, 0.07, 1.32, '#8f8b84'); k.box(w * 0.22, h + 0.24, d * 0.12, 0.7, 0.4, 0.7, '#aeb1b0'); k.cyl(w * 0.3, h + 0.24, -d * 0.25, 0.03, 0.04, 1.5, 4, BLN.iron); k.box(w * 0.3, h + 1.5, -d * 0.25, 0.6, 0.04, 0.04, BLN.iron);
}
/* the ground floor of an old house: a door, shops with their awnings, a few names sprayed on it */
function beShops(k, W, cloth, R, tags = 2) {
  W.window(0.6, 0.04, 1.42, 0.8, '#5a3a28', PANE.door, 0.05); for (const t of [2.2, 4.6]) { k.lit(dusk(0.02, 0.4), () => W.pane(PANE.shop, t, 0.05, 1.44, 2.1, 0.06, cloth)); W.awning(t, 1.5, 2.1, 0.7, cloth); } for (let i = 0; i < tags; i++) berlinTag(k, W.at, [1.18, 3.4][i], 0.7, 0.34, 0.4, R, 0.07);
}
/* the tenement of 1900: stucco, a bay that stands out, balconies, a roof of tiles over half of it */
function beAltbau(k, h, wall, roof, o = {}) {
  const w = 6.3, d = 5.2, trim = o.trim || '#d9d1be', R = diceFor(k, 1, 2), { at, F } = beWalls(k, w, d, h, wall, { base: o.base || '#8f8676', trim, brow: true, cornice: true, side: o.fire ? 0 : 2, fire: o.fire, skip: (s, l, i) => s === 'front' && (l === 0 || o.bay && i === 2 || o.bal && (i === 0 || i === 4)) }), W = F.front, n = Math.round((h - 0.2) / BE_FH); beShops(k, W, o.cloth || '#4a6650', R);
  W.ledge(w / 2, 1.5, w + 0.04, 0.12, 0.1, trim); for (const t of [1.5, 3.9, 5.6]) berlinStreak(k, W.at, t, h - 0.2, 0.4, 0.8 + R() * 0.7, shadeHex(wall, 0.86));
  if (o.bay) { const y = 1.6, H = h - y - 0.25; k.box(0, y, d / 2 + 0.2, 1.5, H, 0.44, shadeHex(wall, 1.05)); k.hip(0, h - 0.25, d / 2 + 0.2, 1.7, 0.5, 0.7, shadeHex(roof, 0.9), {}); for (let l = 1; l < n; l++) { W.window(w / 2, l * BE_FH + 0.38, l * BE_FH + 1.33, 1.1, trim, PANE.window, 0.45); W.ledge(w / 2, l * BE_FH + 0.2, 1.56, 0.48, 0.07, trim); } }
  if (o.bal) for (let l = 1; l < n; l++) for (const i of [0, 4]) { const t = (i + 0.5) / 5 * w, y = l * BE_FH + 0.3; W.window(t, y - 0.04, y + 1.02, 0.8, trim); W.balcony(t, y - 0.06, 1.15, 0.46, 0.42, '#4a4f55', trim); if ((l + i) % 3) W.flowers(t, y + 0.1, 0.8, 0.42, ['#e0344c', '#f4d35e'][l % 2]); }
  const s = shadeHex(roof, 0.9); pitched(k, at, w, d, h + 0.02, 1.35, { color: roof, edge: '#5f4038', ridge: shadeHex(roof, 0.84), over: 0.24, ends: [0.1, 0.1], hip: [0, 0], wall: o.fire || wall }); for (const t of [1.5, 4.8]) dormer(k, W, t, h + 0.26, 0.62, 0.6, -0.3, -1.2, { wall: trim, roof: s });
  smoke(k, -1.7, h + 0.7, -0.7, 0.42, 1, '#8a5a49', '#8f8b84', 0); smoke(k, 2.2, h + 0.7, -0.6, 0.42, 0.9, '#8a5a49', '#8f8b84', 0); return F;
}
const beTree = (k, x, z, r, y, c = '#8fa84e') => { k.cyl(x, 0, z, 0.07, 0.12, y, 5, '#6b5140'); k.wave(0.015, () => { k.ball(x, y + r * 0.6, z, r, c, { detail: 0 }); k.ball(x + r * 0.6, y + r * 0.35, z + r * 0.3, r * 0.7, shadeHex(c, 0.88), { detail: 0 }); }); };
const beHedge = (k, x, z, w, d, h = 0.6) => k.wave(0.004, () => k.box(x, 0, z, w, h, d, '#6f8f42'));
BERLIN_THEME.outer = [
  /* 0: allotments: two huts, beds, an apple tree, a flag, a hedge around it all */
  { h: 3.35, build(k) {
    k.box(0, 0, 0, 6.4, 0.04, 5.7, '#8fa655'); beHedge(k, 0, -2.75, 6.4, 0.3, 0.75); beHedge(k, -3.05, 0, 0.3, 5.4); beHedge(k, 3.05, 0, 0.3, 5.4); for (const x of [-2, 2]) beHedge(k, x, 2.75, 2.4, 0.3, 0.5); k.box(0, 0.04, 0.3, 0.7, 0.02, 4.9, '#c9b98e');
    for (const [x, z, w, c, r] of [[-1.6, -1.2, 2.2, '#5f7f58', '#8e5344'], [1.7, -1.1, 2, '#c9ae78', '#5f6a78']]) { k.box(x, 0, z, w, 1.5, 1.9, c); k.gable(x, 1.5, z, w + 0.35, 0.8, 2.3, r, { ry: 0 }); k.at(x, 0, z + 0.95, 0, () => { k.lit(dusk(), () => k.pane(PANE.window, [0.45, 0.85, 0.03], [0.32, 0, 0], [0, 0.32, 0], '#f1e7d2')); k.pane(PANE.door, [-0.45, 0.62, 0.03], [0.32, 0, 0], [0, 0.6, 0], '#7a4a2c'); }); k.box(x, 0.04, z + 1.45, w, 0.06, 1, '#a8835a'); }
    for (let i = 0; i < 3; i++) { k.box(-1.75, 0.04, 0.95 + i * 0.55, 1.7, 0.1, 0.36, '#6d5340'); k.pane(PANE.flowers, [-1.75, 0.27, 0.98 + i * 0.55], [0.85, 0, 0], [0, 0.14, -0.05], ['#e0344c', '#f4d35e', '#f0a02a'][i]); }
    beTree(k, 1.8, 1.4, 0.75, 1.25); k.cyl(2.65, 0, 0.4, 0.03, 0.05, 3.3, 5, '#e4e0d6'); ['#e8b820', '#cf2f2f', BLN.black].forEach((c, i) => k.box(2.18, 2.4 + i * 0.24, 0.4, 0.9, 0.24, 0.02, c)); k.cyl(0.85, 0.04, 1.7, 0.28, 0.28, 0.5, 8, '#4f86a8');
  } },
  /* 1: a tenement with a bay, ochre */
  { h: 6.2, build(k) { beAltbau(k, 6.2, '#c9ae78', '#8e5344', { bay: true, cloth: '#a83a34' }); } },
  /* 2: a workshop of brick in a yard: teeth of glass on its roof, a chimney, whatever people have sprayed on it */
  { h: 3.35, build(k) {
    const w = 6.3, d = 5, h = 3.1, wall = '#96604e', R = diceFor(k, 1, 3), { F } = beWalls(k, w, d, h, wall, { base: '#7c4e40', foot: 0.5, bays: 4, side: 3, trim: '#c2ae8c', from: 1, wh: 0.9, ww: 1.05, fh: 1.5 }), W = F.front;
    k.pane(PANE.boards, W.at(1.5, 0.95, 0.04), [0.9, 0, 0], [0, 0.93, 0], '#4a6650'); for (const t of [3.6, 5.2]) W.window(t, 0.45, 1.45, 1.1, '#c2ae8c'); berlinTag(k, W.at, 1.5, 0.85, 1.5, 0.62, R, 0.07); berlinTag(k, W.at, 4.5, 0.26, 1.2, 0.3, R, 0.07); berlinTag(k, F.start.at, 2.4, 0.7, 1.9, 0.6, R, 0.05); W.ledge(w / 2, 1.62, w, 0.07, 0.1, '#7c4e40');
    for (let i = 0; i < 3; i++) { const x = -w / 2 + (i + 0.5) * w / 3, a = w / 6, z = d / 2; k.raw([x - a, h, z, x + a, h, z, x - a, h + 1, z, x + a, h, -z, x - a, h, -z, x - a, h + 1, -z], wall); roofOf(k, PANE.zinc, [[x + a, h, z], [x + a, h, -z], [x - a, h + 1, -z], [x - a, h + 1, z]], '#706761'); k.lit(dusk(), () => k.pane(PANE.window, [x - a - 0.01, h + 0.5, 0], [0, 0, d / 2 - 0.2], [0, 0.42, 0], '#aeb1b0')); }
    k.box(-2.5, 0, -2.75, 0.8, 0.7, 0.8, '#8a5646'); k.cyl(-2.5, 0.7, -2.75, 0.26, 0.4, 6, 8, '#8a5646'); k.cyl(-2.5, 6.3, -2.75, 0.32, 0.32, 0.22, 8, '#6e4436'); for (const x of [2, 2.6]) k.box(x, 0, 2.72, 0.5, 0.75, 0.4, x > 2.3 ? '#3f6f4c' : '#3a4a78');
  } },
  /* 3: slabs of concrete, six low floors, a colour for every balcony */
  { h: 6.8, build(k) {
    const w = 6.4, d = 4.6, fh = 1.1, h = fh * 6 + 0.2, c = ['#c96a4a', '#d9b25a', '#6f9aa8'], { F } = beWalls(k, w, d, h, '#c0b8a7', { base: '#97948c', foot: 1, trim: '#cfccc3', fh, wh: 0.62, ww: 0.86, bays: 4, side: 1, skip: (s, l, i) => s === 'front' && (i === 1 || i === 2) }), W = F.front;
    for (let l = 1; l < 6; l++) { for (const n in F) F[n].ledge(F[n].len / 2, l * fh + 0.12, F[n].len, 0.025, 0.05, '#8d897f'); const y = l * fh + 0.28; for (const i of [1, 2]) { const t = (i + 0.5) / 4 * w; W.window(t, y - 0.06, y + 0.74, 1.05, '#cfccc3'); W.balcony(t, y - 0.06, 1.5, 0.5, 0.44, c[(l + i) % 3], '#b9b6ad', PANE.plain); if ((l * 2 + i) % 5 === 0) k.at(...W.at(t + 0.35, y + 0.55, 0.6), 0, () => k.cyl(0, 0, 0, 0.2, 0.2, 0.05, 8, '#d6d4cd', { rx: 1.1 })); } }
    W.window(w / 2, 0.03, 0.98, 0.9, '#34506a', PANE.door, 0.05); W.ledge(w / 2, 1.02, 1.7, 0.7, 0.08, '#aaa69e'); berlinTag(k, W.at, 1.6, 0.4, 1.1, 0.42, diceFor(k, 1, 4), 0.06); for (const n of ['start', 'end']) { const S = F[n]; S.pane(PANE.plain, S.len * 0.86, 0.9, h - 0.2, 0.5, 0.03, c[0]); berlinStreak(k, S.at, S.len * 0.3, h - 0.05, 0.6, 2, '#a59d8d'); } beFlat(k, w, d, h, '#aeb1b0'); beHedge(k, -2, 2.6, 2.2, 0.35, 0.4); beHedge(k, 2, 2.6, 2.2, 0.35, 0.4);
  } },
  /* 4: a house of the thirties in its garden, roof down to the first floor */
  { h: 3.2, build(k) {
    const w = 5, d = 4, h = 2.9, { at, F } = beWalls(k, w, d, h, '#cfc6b2', { base: '#96604e', foot: 0.7, trim: '#e4d8c0', bays: 3, side: 2, skip: (s, l, i) => l > 0 || s === 'front' && i === 0 }), W = F.front; W.window(0.85, 0.04, 1.45, 0.8, '#2f5a48', PANE.door, 0.05); W.ledge(0.85, 1.5, 1.2, 0.6, 0.09, '#8e5344');
    pitched(k, at, w, d, h + 0.02, 1.9, { color: '#9a6350', edge: '#5f4038', ridge: '#7d4d40', over: 0.32, ends: [0.26, 0.26], hip: [0.2, 0.2], wall: '#cfc6b2' }); dormer(k, W, w / 2, h + 0.35, 1, 0.62, -0.3, -1.3, { wall: '#e4d8c0', roof: '#8e5344' }); smoke(k, 0.9, h + 1.1, -0.5, 0.42, 1.1, '#8a5a49', '#8f8b84', 0);
    beHedge(k, -1.4, 2.7, 3.4, 0.3, 0.55); beHedge(k, 2.3, 2.7, 1.6, 0.3, 0.55); beTree(k, 2.75, -1.6, 0.7, 1.7, '#7f9b4a'); W.flowers(4.2, 0.45, 0.8, 0.04, '#e0344c');
  } },
  /* 5: grey with the soot of a hundred winters, balconies; the neighbour is gone and a picture covers the wall where it stood */
  { h: 6.2, build(k) { const F = beAltbau(k, 6.2, '#a89c86', '#66676c', { bal: true, fire: '#9d7a68', cloth: '#3f6272', trim: '#c2b8a4', base: '#7f776a' }); for (const [n, t] of [['start', 2], ['end', 5]]) { const S = F[n], [x, , z] = S.at(0, 0, 0.01); k.at(x, 0, z, S.ry, () => berlinMural(k, t, 0.6, 1.7, 0, 3.9, 3.9)); berlinTag(k, S.at, 2.4, 0.8, 2.2, 0.8, diceFor(k, 2, t), 0.03); } } },
  /* 6: two floors of today: a white box over one of wood, grass on the roof */
  { h: 3.35, build(k) {
    const w = 6.1, h = 3.3; k.box(0, 0, -0.35, 5.5, 1.55, 4, '#a67b52'); for (let i = 0; i < 9; i++) k.box(-2.5 + i * 0.62, 0.02, 1.66, 0.05, 1.5, 0.04, '#8a6240'); k.box(0, 1.55, -0.1, w, h - 1.55, 4.9, '#e4e0d6'); k.box(0, h, -0.1, w + 0.04, 0.16, 4.94, '#b9b6ad'); k.box(0, h + 0.16, -0.1, w - 0.3, 0.05, 4.6, '#8fa655');
    k.at(0, 0, 1.65, 0, () => { k.lit(dusk(), () => k.pane(PANE.window, [1.2, 0.76, 0.05], [1.3, 0, 0], [0, 0.68, 0], '#4a4f55')); k.pane(PANE.door, [-1.6, 0.72, 0.05], [0.42, 0, 0], [0, 0.7, 0], '#3a4048'); }); k.at(0, 0, 2.35, 0, () => { for (const [x, u] of [[-1.7, 0.95], [1.1, 1.5]]) k.lit(dusk(), () => k.pane(PANE.window, [x, 2.45, 0.04], [u, 0, 0], [0, 0.6, 0], '#4a4f55')); });
    for (const e of [0, 1]) k.at(0, 0, -0.1, e ? Math.PI / 2 : -Math.PI / 2, () => { for (const x of [-1.2, 1]) k.lit(dusk(), () => k.pane(PANE.window, [x, 2.45, w / 2 + 0.03], [0.5, 0, 0], [0, 0.5, 0], '#4a4f55')); }); k.at(0, 0, -2.55, Math.PI, () => { for (const x of [-1.6, 0.2, 1.8]) k.lit(dusk(), () => k.pane(PANE.window, [x, 2.45, 0.04], [0.6, 0, 0], [0, 0.5, 0], '#4a4f55')); });
    for (const x of [-1.6, 0, 1.6]) k.box(x, h + 0.3, -0.7, 1.3, 0.05, 1.7, '#2f4260', { rx: 0.35 }); k.box(1.2, 0, 2.2, 2.9, 0.08, 1, '#a8835a'); beHedge(k, -2.75, 2.6, 0.8, 0.4, 0.7); beTree(k, -2.85, 1.9, 0.5, 1.1, '#93a84f');
  } },
  /* 7: built last year into a gap: boxes of concrete that slide past each other, large panes, plants up there */
  { h: 6.4, build(k) {
    const fh = 1.55; k.box(0, 0, -0.1, 6, 1.6, 4.9, '#5f6266'); k.at(0, 0, 2.35, 0, () => { k.lit(dusk(0.02, 0.4), () => { k.pane(PANE.shop, [-1.2, 0.78, 0.05], [1.5, 0, 0], [0, 0.72, 0], '#3f6272'); k.pane(PANE.shop, [1.75, 0.78, 0.05], [1, 0, 0], [0, 0.72, 0], '#3f6272'); }); k.pane(PANE.door, [0.55, 0.72, 0.05], [0.32, 0, 0], [0, 0.7, 0], '#c96a4a'); });
    [[0.12, 6.1, 5.2, '#cdc8bd'], [-0.16, 5.9, 4.9, '#b9ae99'], [0.2, 5.7, 5.1, '#cdc8bd']].forEach(([x, w, d, c], l) => { const y = 1.6 + l * fh; k.box(x, y, 0, w, fh, d, c); k.box(x, y + fh - 0.05, 0, w + 0.1, 0.1, d + 0.1, '#9a958b'); for (const e of [0, 1]) k.at(x, y, 0, e * Math.PI, () => { for (let i = 0; i < 3; i++) k.lit(dusk(), () => k.pane(PANE.window, [(i - 1) * 1.9 + (l % 2 ? 0.25 : -0.2), 0.76, d / 2 + 0.03], [i === l ? 0.85 : 0.55, 0, 0], [0, 0.55, 0], '#3a4048')); });
      for (const e of [-1, 1]) k.at(x, y, 0, e * Math.PI / 2, () => k.lit(dusk(), () => k.pane(PANE.window, [0.7, 0.76, w / 2 + 0.03], [0.5, 0, 0], [0, 0.5, 0], '#3a4048'))); const b = l % 2 ? 1.75 : -1.8; k.box(x + b, y + 0.02, d / 2 + 0.35, 1.7, 0.1, 0.8, '#9a958b'); k.lit(0, () => k.pane(PANE.rail, [x + b, y + 0.36, d / 2 + 0.74], [0.85, 0, 0], [0, 0.25, 0], '#4a4f55')); if (l !== 1) k.wave(0.01, () => k.ball(x + b + 0.5, y + 0.45, d / 2 + 0.4, 0.28, '#7f9b4a', { detail: 0 })); });
    const T = 1.6 + fh * 3; k.box(0.2, T + 0.05, 0, 5.4, 0.03, 4.8, '#a8835a'); k.box(-0.9, T, -0.9, 2.4, 1.15, 2, '#5f6266'); k.at(-0.9, T, 0.1, 0, () => k.lit(dusk(), () => k.pane(PANE.window, [0, 0.58, 0.03], [1, 0, 0], [0, 0.45, 0], '#3a4048'))); k.wave(0.015, () => { for (const [x, z, r] of [[1.9, 1.4, 0.42], [2.2, -1.5, 0.5], [-2, 1.7, 0.36]]) k.ball(x, T + r * 0.9, z, r, '#7f9b4a', { detail: 0 }); });
  } }
];

/* ---------- the Spree: house boats, a beach bar on sand, a pool in the river, a barge with a club in it, rafts, swans ---------- */
/* a home of today that floats: a box with a wall of glass, a deck of wood round it; the bank at +x */
function beFloat(k, i) {
  const c = ['#e4e0d6', '#5a5f66', '#a8623f', '#8fa3a8'][i % 4], t = ['#a67b52', '#c98a4a', '#e4e0d6', '#f0e6d0'][i % 4]; k.box(0, -0.2, 0, 2.5, 0.55, 7.4, '#6d6a63'); k.box(0, 0.35, 0, 2.6, 0.08, 7.5, '#b08a5e'); k.box(0.1, 0.43, -0.9, 1.9, 1.35, 4.6, c); k.box(0.1, 1.78, -0.9, 2.1, 0.09, 4.8, t);
  k.lit(-0.25, () => { k.box(-0.86, 0.6, -0.9, 0.04, 0.95, 3.4, '#ffe3a6'); k.box(0.1, 0.5, 1.41, 1.3, 1.1, 0.04, '#ffe3a6'); }); for (let j = 0; j < 4; j++) k.box(-0.89, 0.55, -2.6 + j * 1.13, 0.05, 1.05, 0.07, '#4a4f55'); for (let j = 0; j < 5; j++) k.box(-1.22, 0.43, 1.6 + j * 0.5, 0.04, 0.45, 0.04, '#e4e0d6'); k.box(-1.22, 0.86, 2.6, 0.05, 0.05, 2.1, '#e4e0d6');
  if (i % 2) { hbParasol(k, 0.1, 0.43, 2.7, '#f1e7d2', '#c8452f'); hbMan(k, -0.55, 0.3, 2.4, i); } else { k.box(0.2, 0.45, 2.6, 0.6, 0.25, 1.3, '#f1e7d2'); k.cyl(-0.6, 0.43, 3.2, 0.2, 0.15, 0.3, 7, '#c8703a'); k.ball(-0.6, 0.98, 3.2, 0.34, '#7f9b4a', { detail: 0 }); }
  k.box(0.1, 1.95, -1.4, 1.5, 0.05, 1.2, '#2f4260', { rz: 0.2 }); for (const z of [-2.9, 0.6]) { k.box(-0.4, 1.87, z, 0.8, 0.16, 0.3, '#8a5a38'); k.ball(-0.4, 2.12, z, 0.2, '#93a84f', { detail: 0 }); } hbBulbs(k, [0.1, 1.95, 1.4], [0, 1.75, 3.5], 5, 0.1); k.cyl(0, 0.43, 3.55, 0.03, 0.03, 1.35, 5, '#8a8f96'); k.mark(-0.9, 1.2, -0.5, '#ffcf8a', 0.7);
}
/* an old barge of the Spree, somebody lives in it; bicycles and pots on its hatches */
function beKahn(k, i) {
  const c = ['#2f4a58', '#6a2f2a', '#3a4a38'][i % 3]; hbHull(k, { L: 9.5, W: 2, H: 0.7, bow: 0.35, back: 0.15, stern: 0.85, deck: 0.55, sharp: 3.4, lean: 0.25, cols: ['#2c2c2c', '#a8573d', c, '#d9d1be'], inner: '#a8835a' }); k.box(0, 0.56, 0.7, 1.4, 0.35, 4.6, '#8a6a4a'); for (let j = 0; j < 5; j++) k.box(0, 0.9, -1.2 + j * 0.95, 1.5, 0.05, 0.88, j % 2 ? '#9a7a56' : '#a98860');
  k.box(0, 0.56, -2.9, 1.35, 1.2, 1.4, '#d9d1be'); k.box(0, 1.76, -2.9, 1.55, 0.08, 1.6, c); k.lit(-0.25, () => { k.box(0, 1.15, -2.19, 1, 0.4, 0.03, '#ffe3a6'); for (const d of [-1, 1]) k.box(d * 0.69, 1.15, -2.9, 0.03, 0.4, 0.9, '#ffe3a6'); }); for (const [x, z, q] of [[-0.4, 2.4, '#e85d8a'], [0.4, 1.7, '#f4d35e'], [-0.4, 0.1, '#7f9b4a']]) { k.box(x, 0.95, z, 0.45, 0.16, 0.26, '#a8573d'); k.ball(x, 1.2, z, 0.19, q, { detail: 0 }); }
  k.cyl(0.4, 1.84, -3.2, 0.07, 0.07, 0.55, 6, '#3a3f45'); for (const e of [-0.32, 0.32]) k.torus(0.35, 1.25, 0.6 + e, 0.22, 0.03, 8, '#33333d', { rz: Math.PI / 2 }); k.beam([0.35, 1.25, 0.28], [0.35, 1.55, 0.6], 0.04, '#d5342f'); k.beam([0.35, 1.55, 0.6], [0.35, 1.25, 0.92], 0.04, '#d5342f'); hbBulbs(k, [0, 1.9, -2.2], [0, 1.6, 3.5], 7, 0.15); k.beam([0, 0.8, 3.5], [0, 1.65, 3.5], 0.05, '#4a4f56'); k.mark(0, 1.3, -1.5, '#ffcf8a', 0.7);
}
const bePalm = (k, x, y, z, s = 1) => { k.cyl(x, y, z, 0.24, 0.18, 0.36, 7, '#c8703a'); k.cyl(x, y + 0.3, z, 0.05, 0.09, 1.3 * s, 5, '#8a6a4a'); k.wave(0.03, () => { for (let i = 0; i < 6; i++) { const a = i / 6 * Math.PI * 2; k.beam([x, y + 0.3 + 1.3 * s, z], [x + Math.cos(a) * 0.55, y + 0.4 + 1.3 * s, z + Math.sin(a) * 0.55], 0.14, '#6f9a45'); k.beam([x + Math.cos(a) * 0.55, y + 0.4 + 1.3 * s, z + Math.sin(a) * 0.55], [x + Math.cos(a) * 0.85, y + 1.3 * s, z + Math.sin(a) * 0.85], 0.1, '#86b04a'); } }); };
const beLounger = (k, x, y, z, ry, c) => k.at(x, y, z, ry, () => { k.box(0, 0.14, 0.15, 0.46, 0.05, 0.75, c); k.box(0, 0.3, -0.36, 0.46, 0.05, 0.6, shadeHex(c, 1.08), { rx: 0.75 }); for (const e of [-0.2, 0.2]) k.box(e, 0, 0.1, 0.05, 0.15, 0.6, '#a8835a'); });
/* the beach: sand on a pontoon, deck chairs that look at the water, palms in pots, a bar made of a container */
function beBeach(k, i) {
  k.box(0, -0.2, 0, 2.8, 0.6, 13, '#6d5a45'); k.box(0, 0.4, 0, 2.7, 0.1, 12.9, '#ecd9a4'); for (const x of [-1.38, 1.38]) k.box(x, 0.4, 0, 0.1, 0.2, 13, '#a8835a'); for (const z of [-6.45, 6.45]) k.box(0, 0.4, z, 2.8, 0.2, 0.1, '#a8835a');
  k.box(0.35, 0.5, -4.6, 1.7, 1.5, 2.8, '#2f86a8'); k.box(0.35, 2, -4.6, 1.8, 0.08, 2.9, '#e4e0d6'); k.lit(-0.25, () => k.box(-0.51, 1.15, -4.6, 0.04, 0.62, 2.1, '#ffe0a0')); k.box(-0.68, 1.02, -4.6, 0.34, 0.07, 2.3, '#a8835a'); for (let j = 0; j < 6; j++) k.box(-0.85, 1.92, -5.65 + j * 0.42, 0.75, 0.06, 0.42, j % 2 ? '#fbf6ea' : '#f6b81e', { rz: 0.2 }); for (const z of [-5.2, -4]) { k.cyl(-1.05, 0.5, z, 0.15, 0.15, 0.42, 7, '#a8573d'); hbMan(k, -1.05, 0.62, z, i++); }
  for (let j = 0; j < 4; j++) beLounger(k, j % 2 ? -0.75 : -0.6, 0.5, -1.9 + j * 1.45, -Math.PI / 2, ['#e8453c', '#f6b81e', '#2f86d8', '#35a86b'][j]); for (const [z, a] of [[-1.2, '#c8452f'], [1.7, '#f6b81e']]) hbParasol(k, 0.3, 0.5, z, '#fbf6ea', a); hbMan(k, 0.75, 0.42, 0.3, i); hbMan(k, 0.3, 0.42, 3.1, i + 1);
  for (const [x, z, s] of [[0.95, -2.7, 1], [0.95, 3.9, 1.15], [-0.95, 5.9, 0.9]]) bePalm(k, x, 0.5, z, s); k.cyl(0.1, 0.5, 5, 0.5, 0.5, 0.35, 8, '#a8835a'); k.cyl(0.1, 0.85, 5, 0.45, 0.45, 0.03, 8, '#fbf6ea'); for (const z of [-2.9, 1.6, 6.3]) { k.box(1.25, 0.5, z, 0.06, 2.3, 0.06, '#8a6a4a'); k.box(-1.25, 0.5, z, 0.06, 2, 0.06, '#8a6a4a'); hbBulbs(k, [1.25, 2.75, z], [-1.25, 2.45, z], 5, 0.12); } for (const x of [-1.25, 1.25]) { hbBulbs(k, [x, x > 0 ? 2.75 : 2.45, -2.9], [x, x > 0 ? 2.75 : 2.45, 1.6], 7, 0.16); hbBulbs(k, [x, x > 0 ? 2.75 : 2.45, 1.6], [x, x > 0 ? 2.75 : 2.45, 6.3], 7, 0.16); }
  for (const z of [-4.4, 0, 4]) k.mark(0, 1.6, z, '#ffbe6a', 1.05);
}
/* the bathing ship: a tub full of blue water in the brown river */
function beBath(k) {
  k.box(0, -0.2, 0, 2.7, 0.75, 9.6, '#3a4a58'); k.box(1.05, 0.55, 0, 0.6, 0.1, 9.6, '#c9a06a'); k.box(-1.22, 0.55, 0, 0.26, 0.1, 9.6, '#c9a06a'); for (const z of [-4.55, 4.55]) k.box(-0.17, 0.55, z, 1.84, 0.1, 0.5, '#c9a06a'); k.lit(-0.35, () => k.box(-0.17, 0.55, 0, 1.84, 0.04, 8.6, '#4fd0e8')); for (const x of [-0.62, 0.02]) k.box(x, 0.59, 0, 0.05, 0.012, 7.8, '#e6f8fb');
  for (const [x, z, c] of [[-0.35, -2.2, '#e8453c'], [0.3, 0.7, '#f6b81e'], [-0.5, 2.6, '#fbf6ea']]) { k.ball(x, 0.68, z, 0.14, '#e8b48c', { detail: 0 }); k.ball(x, 0.73, z, 0.13, c, { detail: 0 }); for (const e of [-0.2, 0.2]) k.beam([x + e * 0.4, 0.6, z], [x + e, 0.64, z + 0.24], 0.07, '#e8b48c'); } for (const z of [-3, 3.4]) { k.beam([0.76, 0.6, z], [0.76, 1.1, z], 0.04, '#dfe6ec'); k.beam([0.76, 0.6, z + 0.3], [0.76, 1.1, z + 0.3], 0.04, '#dfe6ec'); }
  hbMan(k, 1.05, 0.6, -1, 1); beLounger(k, 1.02, 0.65, 1.6, 0, '#fbf6ea'); k.mark(-0.2, 0.9, -2.4, '#7fe6ff', 0.9); k.mark(-0.2, 0.9, 2.4, '#7fe6ff', 0.9);
}
/* a barge with a club in it: painted all over, coloured light at night */
function beClub(k) {
  hbHull(k, { L: 11.5, W: 2.2, H: 0.85, bow: 0.3, back: 0.1, stern: 0.9, deck: 0.7, sharp: 4, lean: 0.2, cols: ['#26262e', '#f0719a', '#33333d', '#f6b81e'], inner: '#6d6a63' }); k.box(0, 0.7, -0.8, 1.6, 1.2, 6.6, '#3a3440'); k.box(0, 1.9, -0.8, 1.8, 0.09, 6.8, '#d9d1be');
  const R = rng(1990); for (const e of [-1, 1]) k.at(0, 0, -0.8, e * Math.PI / 2, () => { k.lit(-0.6, () => { for (let j = 0; j < 5; j++) k.box(-2.4 + j * 1.2, 1.42, 0.82, 0.55, 0.32, 0.03, ['#ff5fa8', '#5fd0ff', '#ffd36a', '#7fff9f', '#c08aff'][j]); }); berlinTag(k, berlinFlat(0.81), -1.6, 1.05, 1.8, 0.5, R, 0.015); berlinTag(k, berlinFlat(0.81), 1.3, 1.05, 1.9, 0.5, R, 0.015); });
  for (let j = 0; j < 3; j++) { hbMan(k, j % 2 ? 0.45 : -0.4, 1.82, -2.6 + j * 1.5, j); } k.box(0.4, 1.98, -3.3, 0.7, 0.75, 0.5, '#26262e'); k.box(-0.4, 1.98, -3.3, 0.7, 0.75, 0.5, '#26262e'); k.beam([0, 0.8, 4.6], [0, 3, 4.6], 0.06, '#4a4f56'); hbBulbs(k, [0, 3, 4.6], [0, 2.9, -4], 12, 0.35, '#ffd36a'); k.beam([0, 1.98, -4], [0, 2.9, -4], 0.06, '#4a4f56'); [['#ff6fb0', -2.8], ['#6fc8ff', 0], ['#ffc27a', 3]].forEach(([c, z]) => k.mark(0, 1.6, z, c, 1.1));
}
/* a raft for a day out: a hut of boards on barrels, or a small boat with pedals */
function beRaft(k, i) {
  if (i % 2) { for (const x of [-0.5, 0.5]) k.box(x, -0.1, 0, 0.36, 0.42, 2.4, '#f6f3ec', { taper: 0.9 }); k.box(0, 0.3, 0, 1.2, 0.12, 1.7, ['#e8453c', '#2f86d8', '#f6b81e'][i % 3]); for (const x of [-0.28, 0.28]) k.box(x, 0.42, -0.35, 0.42, 0.42, 0.12, '#f6f3ec'); k.box(0, 0.42, 0.55, 0.9, 0.26, 0.4, '#f6f3ec'); return; }
  for (const x of [-0.6, 0.6]) k.cyl(x, 0.08, -1.7, 0.24, 0.24, 3.4, 7, '#3f6272', { rx: Math.PI / 2 }); k.box(0, 0.28, 0, 1.7, 0.09, 3.6, '#a8835a'); k.box(0, 0.37, -0.5, 1.2, 1.05, 1.5, '#c98a4a'); k.gable(0, 1.42, -0.5, 1.5, 0.45, 1.9, '#8e5344', { ry: 0 }); k.lit(-0.25, () => k.box(0, 0.75, 0.27, 0.5, 0.4, 0.03, '#ffe0a0')); hbMan(k, 0.35, 0.28, 1, i); k.box(-0.4, 0.37, 1.2, 0.4, 0.28, 0.4, '#d5342f');
}
const beSwans = (k, n, r) => { for (let j = 0; j < n; j++) { const x = (r() - 0.5) * 1.3, z = j * 0.75, s = j > 1 ? 0.6 : 1, c = j > 1 ? '#b9b0a2' : '#fbfaf5'; k.ball(x, 0.15, z, 0.27 * s, c, { detail: 0, sy: 0.65 }); k.beam([x, 0.22, z - 0.2 * s], [x, 0.22 + 0.42 * s, z - 0.28 * s], 0.08 * s, c); k.ball(x, 0.22 + 0.46 * s, z - 0.33 * s, 0.09 * s, c, { detail: 0 }); k.box(x, 0.2 + 0.44 * s, z - 0.46 * s, 0.05, 0.05, 0.1, '#f08030'); } };
BERLIN_THEME.harbour = (k) => {
  const H = RIVER_HALF, on = hbOn(k), r = rng(61); let n = 0; const wall = (e) => e > 0 ? 0 : Math.PI, raft = (z, e, len) => { for (let j = 0; j < len; j += 2) on(z - len / 2 + 1 + j, e * (H - 0.3), 0, () => { k.box(0, 0.08, 0, 0.56, 0.14, 2.06, '#a8835a'); if (j % 4 === 0) hbPost(k, -e * 0.32, 0.8); }, 0); };
  on(26, -(H - 1.6), Math.PI, (q) => beBeach(q, 0)); on(27, H - 1.75, 0, beBath); on(-9, H - 1.6, 0, (q) => beBeach(q, 2)); on(-11, -(H - 1.6), 0, beClub);
  for (const [z, e, what] of [[-41, 1, 'f'], [-65.5, 1, 'f'], [-40, -1, 'k'], [-70.3, -1, 'k'], [56, 1, 'k'], [55, -1, 'f'], [63.5, -1, 'f'], [68, 1, 'k'], [-74, 1, 'f'], [-83, 1, 'k'], [-78, -1, 'f'], [84, -1, 'k'], [90, 1, 'f'], [99, 1, 'f']]) { raft(z, e, 8); on(z, e * (H - (what === 'f' ? 1.95 : 1.7)), what === 'f' ? wall(e) : n % 2 ? Math.PI : 0, (q) => (what === 'f' ? beFloat : beKahn)(q, n)); n++; }
  for (const [z, e, c] of [[17, 1, 2], [36.5, -1, 1], [-20, -1, 2], [1, -1, 1], [-63.4, -1, 1], [74, -1, 2], [37, 1, 1]]) { raft(z, e, c * 2 + 2); for (let j = 0; j < c; j++) on(z + (j - (c - 1) / 2) * 4, e * (H - 1.5), n % 2 ? 0 : Math.PI, (q) => beRaft(q, n + j)); n++; }
  for (const [z, e, c] of [[-19, 1, 5], [14.5, -1, 2], [40, 1, 2], [60, 1, 6], [-33.5, -1, 2]]) on(z, e * (H - 2), 0, () => beSwans(k, c, r), 0);
};
