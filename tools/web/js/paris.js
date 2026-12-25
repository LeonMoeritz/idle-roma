/* Paris: five attractions, the street plan, Haussmann houses and the lavender country around it.
   Stages: old, repaired, restored, grand, royal. */
Object.assign(PLOTS, {
  moulin: { w: 15, d: 13, rf: 4, rb: 3, tone: 'paris' }, arc: { w: 15, d: 12, rf: 4.5, rb: 4.5, tone: 'paris' }, dame: { w: 14, d: 24, rf: 3, rb: 6.4, tone: 'paris' },
  louvre: { w: 27, d: 21, rf: 5, rb: 3, tone: 'paris' }, eiffel: { w: 23, d: 23, rf: 6.5, rb: 6.5, tone: 'paris' }
});
const PA = { stone: '#efe1c4', stoneD: '#d5c29d', stoneL: '#faf1dc', zinc: '#7f92ab', zincD: '#647891', iron: '#93705a', ironD: '#745644', bleu: '#2c55b8', rouge: '#d4303a', copper: '#6fb7a2' };
const tricolore = (k, x, y, z, h, w = 1.5, ry = 0) => { k.cyl(x, y, z, 0.05, 0.07, h, 5, C.iron); k.ball(x, y + h, z, 0.12, C.gold, { detail: 0 }); k.at(x, y + h - w * 0.68, z, ry, () => [PA.bleu, '#ffffff', PA.rouge].forEach((c, i) => { const a = i * w / 3, b = (i + 1) * w / 3, f = (q) => 0.02 + q * 0.12; k.quad([a, 0, 0], [b, 0, 0], [b, w * 0.62, 0], [a, w * 0.62, 0], c, f); })); };

/* A windmill: of the stage before the theatre, and of the country around the town. */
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
/* A plain palace wing, for the chateau in the country: walls, rows of windows on the given sides, slate roof with dormers. */
function wing(k, x, z, w, d, h, s, o = {}) {
  const st = s >= 4 ? '#fbeed2' : PA.stone, tr = s >= 5 ? '#f1d18a' : PA.stoneD, rh = o.rh || 1.6; k.box(x, 0.1, z, w, h, d, st); k.box(x, 0.1, z, w + 0.24, 0.45, d + 0.24, PA.stoneD); k.box(x, 0.1 + h * 0.5, z, w + 0.2, 0.14, d + 0.2, tr); k.box(x, 0.1 + h, z, w + 0.4, 0.22, d + 0.4, tr); mansard(k, x, 0.32 + h, z, w + 0.2, d + 0.2, rh, 0.75, o.roof || PA.zinc, PA.zincD);
  const face = (ry, len, dep, cx = 0) => k.at(x, 0, z, ry, () => { const n = Math.max(1, Math.round(len / 1.5)); for (let i = 0; i < n; i++) { const wx = -len / 2 + (i + 0.5) * len / n; k.arch(wx, 0.55, dep / 2 + 0.03, 1, h * 0.42, 0.14, 0.62, h * 0.38, st, { back: '#5c5560', seg: 4 }); k.box(wx, 0.1 + h * 0.58, dep / 2 + 0.02, 0.72, h * 0.3 + 0.16, 0.08, C.marble); const L = s >= 4 && (i * 7 + cx) % 3 === 0; k.lit(L ? 0.5 : 0, () => k.box(wx, 0.18 + h * 0.58, dep / 2 + 0.06, 0.5, h * 0.3, 0.08, L ? '#ffd87a' : '#56637c')); if (s >= 3 && i % 2 === 0) { k.box(wx, 0.5 + h, dep / 2 - 0.2, 0.6, 0.8, 0.5, st); k.gable(wx, 1.3 + h, dep / 2 - 0.2, 0.8, 0.35, 0.6, PA.zincD); k.box(wx, 0.62 + h, dep / 2 + 0.07, 0.34, 0.5, 0.05, '#56637c'); } } });
  for (const f of o.faces || ['f']) f === 'f' ? face(0, w, d) : f === 'b' ? face(Math.PI, w, d, 1) : f === 'r' ? face(Math.PI / 2, d, w, 2) : face(-Math.PI / 2, d, w, 3);
  if (s >= 5) for (const a of [-1, 1]) k.box(x, 0.3 + h + rh, z + a * (d / 2 - 0.7), w - 1.3, 0.12, 0.12, C.gold);
}

/* ---------- what the five sights are made of. Each has a stone, a roof, paving and a fence of its own (`rail`, see border.js), as in the real city ---------- */
const PS = {
  arc: '#dcd4c2', arcL: '#ebe5d6', arcD: '#b0a895', dame: '#eadfc3', dameL: '#f7f0dd', dameD: '#c2b594', dameS: '#4a4540', lead: '#8b99a5', leadD: '#6d7b88',
  honey: '#e2c08a', honeyL: '#f0d9ae', honeyD: '#c39d68', slate: '#4d5a70', slateD: '#3d485c', pane: '#4b5870', brown: '#8a6549', brownD: '#674a37', plaster: '#eadfcb', rouge: '#c4232e', rougeD: '#8e1a24', tile: '#a8483a', bronze: '#5f8a78'
};
Object.assign(TONES, {
  /* dark setts of the boulevard */
  moulin: { field: ['#99949a', '#8f8b93', '#87838c', '#7f7b85', '#7a7680'], line: ['#a9a4a8', '#b9b2b2', '#c9bfb8'], side: '#6d6a72', top: ['#b7b1b0', '#c9c2bd'], old: ['#a6a1a5', '#85818a', '#96919a'], fine: ['#8d8992', '#726e79', '#837f89'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'rope' },
  /* grey granite of the Etoile with its star */
  arc: { field: ['#bdb8b0', '#b9b5af', '#b2afab', '#aba9a7', '#a8a6a5'], line: ['#cfcac0', '#dad5cb', '#e2ddd3'], side: '#8c8883', top: ['#cdc8bf', '#d9d5cd'], old: ['#c8c3ba', '#a5a099', '#b2ada6'], fine: ['#bbb8b3', '#9c9a98', '#a5a3a1'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'chain', star: true },
  /* pale flagstones of the parvis */
  dame: { field: ['#cfc8ba', '#d3cdc1', '#d8d3c8', '#dcd7cd', '#dfdbd2'], line: ['#bcb5a7', '#aaa498', '#9d978c'], side: '#a29b8d', top: ['#dcd6ca', '#e6e1d7'], old: ['#dcd5c7', '#beb6a6', '#c9c2b3'], fine: ['#e6e2d9', '#ccc6ba', '#d5d0c5'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'iron' },
  /* the wide sandy court of the palace */
  louvre: { field: ['#d9c6a3', '#dcccad', '#dfd1b6', '#e2d6be', '#e4d9c3'], line: ['#c9b389', '#c2a97c', '#b89c6c'], side: '#b39c74', top: ['#eadbbd', '#f1e5cb'], old: ['#e2d1b0', '#c9b48e', '#d4c09b'], fine: ['#ebe0ca', '#d3c4a6', '#dccfb4'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'stone' },
  /* gravel and lawns of the Champ de Mars */
  eiffel: { field: ['#d5c096', '#d8c59e', '#dbc9a5', '#ddcdab', '#dfd0b0'], line: ['#b7a27a', '#a99570', '#a08c68'], side: '#a8946e', top: ['#cfc7b5', '#dad3c3'], old: ['#dfcca5', '#c6b085', '#d0bb90'], fine: ['#e5d7b8', '#d3c09a', '#dccba8'], plain: true, weed: ['#8cc653', '#a3d468'], rail: 'garden' }
});
for (const id of ['moulin', 'arc', 'dame', 'louvre', 'eiffel']) PLOTS[id].tone = id;

/* An arch standing on y = 0, from its right foot over the top to its left one: pointed as in a cathedral, or round. */
function archLine(w, h, pointed, seg = 3) {
  const r = w / 2, p = [[r, 0]], rise = pointed ? w * 0.866 : r, y = h - rise;
  if (pointed) { for (let i = 0; i <= seg; i++) { const a = i / seg * Math.PI / 3; p.push([-r + Math.cos(a) * w, y + Math.sin(a) * w]); } for (let i = seg - 1; i >= 0; i--) { const a = i / seg * Math.PI / 3; p.push([r - Math.cos(a) * w, y + Math.sin(a) * w]); } } else for (let i = 0; i <= seg * 2; i++) { const a = i / seg / 2 * Math.PI; p.push([Math.cos(a) * r, y + Math.sin(a) * r]); }
  p.push([-r, 0]); return p;
}
/* Glass or a dark opening of that shape: flat, facing +z. */
function archPane(k, x, y, z, w, h, color, pointed = true, seg = 3) { const p = archLine(w, h, pointed, seg), a = []; for (let i = 0; i < p.length - 1; i++) a.push(x, y, z, x + p[i][0], y + p[i][1], z, x + p[i + 1][0], y + p[i + 1][1], z); return k.raw(a, color); }
/* The moulding round it: t wide, standing out d from the wall at z. */
function archBand(k, x, y, z, w, h, t, d, color, pointed = true, seg = 3) {
  const P = archLine(w, h, pointed, seg), Q = archLine(w + t * 2, h + t, pointed, seg), a = [], f = (p, e) => [x + p[0], y + p[1], z + e], q = (A, B, C, D) => a.push(...A, ...B, ...C, ...A, ...C, ...D);
  for (let i = 0; i < P.length - 1; i++) { const j = i + 1; q(f(P[i], d), f(Q[i], d), f(Q[j], d), f(P[j], d)); q(f(Q[i], d), f(Q[i], 0), f(Q[j], 0), f(Q[j], d)); q(f(P[i], 0), f(P[i], d), f(P[j], d), f(P[j], 0)); } return k.raw(a, color);
}
/* Joints between the stones of a wall that faces +z, drawn by shaders/panes.gdshaderinc. */
const ashlar = (k, x, y, z, w, h, color) => k.pane(PANE.stone, [x, y + h / 2, z], [w / 2, 0, 0], [0, h / 2, 0], color);
/* The four sides of something w x d: fn(length of the side, how far it is from the middle, which one). */
function sides(k, x, z, w, d, fn) { [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]].forEach(([ry, len, dep], i) => k.at(x, 0, z, ry, () => fn(len, dep / 2, i))); }
/* A stone balustrade along x. */
function balusters(k, x0, x1, y, z, h, color, gap = 0.34) { const L = x1 - x0, n = Math.max(1, Math.round(L / gap)); for (let i = 0; i < n; i++) k.box(x0 + (i + 0.5) * L / n, y, z, 0.1, h, 0.1, color); k.box((x0 + x1) / 2, y + h, z, L, 0.1, 0.2, color); }
/* Carved stone: a crowd in low relief on a wall that faces +z. */
function relief(k, x, y, z, w, h, n, color, back) {
  k.box(x, y, z, w, h, 0.06, back); for (let i = 0; i < n; i++) { const q = x - w / 2 + (i + 0.5) * w / n, t = h * (0.5 + 0.28 * k.rand()), b = w / n, a = (k.rand() - 0.5) * 0.5; k.box(q, y + 0.03, z + 0.05, b * 0.95, t, 0.12, i % 3 ? color : back, { taper: 0.55, rz: a }); k.box(q - Math.sin(a) * t, y + t * 0.98, z + 0.08, Math.min(0.17, b * 0.5), Math.min(0.17, h * 0.2), 0.12, color); if (b > 0.2 && i % 2) k.box(q - Math.sin(a) * t * 0.7, y + t * 0.7, z + 0.09, 0.07, h * 0.36, 0.08, color, { rz: a > 0 ? -1 : 1 }); }
}
/* Flat pieces of paving: corners as [x, z]. */
function inlay(k, pts, color, y = 0.139) { const a = k.ao, j = k.jitter; k.ao = false; k.jitter = 0.012; k.slab(pts, y, 0, color); k.ao = a; k.jitter = j; }
/* One of the city's old lamps with two arms. */
function candelabra(k, x, z, h = 3) { const c = '#33463f'; k.cyl(x, 0.1, z, 0.13, 0.22, 0.5, 6, c); k.cyl(x, 0.6, z, 0.05, 0.08, h - 0.6, 5, c); k.box(x, h - 0.28, z, 0.9, 0.06, 0.06, c); for (const [d, y] of [[-0.42, h - 0.2], [0.42, h - 0.2], [0, h + 0.1]]) { k.lit(0.8, () => k.cyl(x + d, y, z, 0.15, 0.09, 0.28, 6, '#ffe9b8')); k.cyl(x + d, y + 0.28, z, 0.02, 0.18, 0.12, 6, c); } k.mark(x, h + 0.2, z); }

/* ---------- 1 Moulin Rouge, 15 x 13: a low theatre on the boulevard, squeezed in between houses, with the red mill on its roof ---------- */
function latticeSails(k, R, spar, bulbs) {
  for (let i = 0; i < 4; i++) k.at(0, 0, 0, 0, () => {
    k.box(0, 0, 0, 0.15, R, 0.12, spar); for (const x of [-0.42, 0.42]) k.box(x, R * 0.2, 0, 0.06, R * 0.8, 0.06, spar); for (let j = 0; j < 9; j++) k.box(0, R * (0.2 + j * 0.099), 0.02, 0.9, 0.055, 0.06, spar);
    if (bulbs) k.lit(0.95, () => { for (let j = 0; j < 7; j++) for (const x of [-0.42, 0.42]) k.ball(x, R * (0.24 + j * 0.12), 0.09, 0.065, '#fff2c0', { detail: 0 }); });
  }, 1, 0, i * Math.PI / 2 + 0.3);
  k.cyl(0, 0, -0.15, 0.24, 0.3, 0.42, 8, PS.rougeD, { rx: Math.PI / 2 });
}
/* The mill itself: boarded, slimmer towards the top, a gallery round its foot and a pointed cap. */
function redMill(k, out, y, z, h, s) {
  const r = h * 0.27, n = 8, red = s >= 3 ? PS.rouge : '#a94743', dark = s >= 3 ? PS.rougeD : '#7d3835', trim = '#efe0c6', R = (t) => r * (1 - 0.36 * t);
  k.cyl(0, y - 0.1, z, r * 1.5, r * 1.5, 0.22, 10, dark); ringDo(12, r * 1.42, r * 1.42, (x, q) => k.box(x, y + 0.12, z + q, 0.07, 0.42, 0.07, trim)); k.torus(0, y + 0.56, z, r * 1.42, 0.05, 12, trim);
  for (let i = 0; i < n; i++) k.cyl(0, y + 0.1 + (h - 0.1) * i / n, z, R((i + 1) / n), R(i / n) * 1.05, (h - 0.1) / n, 10, i % 2 ? red : s >= 3 ? '#b81f2a' : '#9c403d');
  k.cyl(0, y + h, z, R(1) * 1.2, R(1) * 1.28, 0.16, 10, trim); k.cyl(0, y + h + 0.16, z, R(1) * 0.5, R(1) * 1.2, h * 0.17, 10, dark); k.cyl(0, y + h * 1.17 + 0.16, z, 0, R(1) * 0.5, h * 0.12, 10, dark);
  for (const [t, a] of [[0.14, 0.5], [0.14, -0.5], [0.46, 0.62], [0.46, -0.62]]) k.at(0, y + h * t, z, a * 1.3, () => { const q = R(t + 0.08) * 0.97; k.box(0, -0.06, q, 0.46, h * 0.13 + 0.12, 0.12, trim); k.lit(s >= 4 ? 0.5 : -0.05, () => k.box(0, 0, q + 0.05, 0.32, h * 0.13, 0.06, s >= 4 ? '#ffd87a' : PS.pane)); });
  k.cyl(0, y + h * 0.9, z + R(0.9) * 0.6, 0.16, 0.2, r * 0.75, 6, dark, { rx: Math.PI / 2 }); spinner(k, out, 0, y + h * 0.9, z + R(0.9) * 0.6 + r * 0.75, 0, s === 2 ? 0.35 : 0.5, (q) => latticeSails(q, h * 0.8, s >= 3 ? '#d02a34' : C.woodDark, s >= 4)); out.h = y + h * 1.9;
}
/* A house of the boulevard, its front at z: shop below, tall windows, zinc roof. */
function townhouse(k, x, z, w, d, floors, s, o = {}) {
  const fh = 1.32, wall = o.wall || PS.plaster, h = 1.5 + floors * fh, zc = z - d / 2, n = o.n || 2; k.box(x, 0.1, zc, w, h, d, wall); k.box(x, 0.1, zc, w + 0.08, 1.4, d + 0.08, o.shop || '#5b2a2e');
  for (let i = 0; i < n; i++) { const q = x - w / 2 + (i + 0.5) * w / n; k.lit(s >= 4 ? 0.45 : -0.05, () => k.box(q, 0.32, z + 0.03, w / n - 0.26, 0.9, 0.06, s >= 4 ? '#ffcf7a' : PS.pane)); }
  for (let f = 0; f < floors; f++) { const y = 1.72 + f * fh; k.box(x, y - 0.16, zc, w + 0.14, 0.09, d + 0.14, '#f7efdf'); for (let i = 0; i < n; i++) { const q = x - w / 2 + (i + 0.5) * w / n; k.box(q, y, z, 0.6, 0.98, 0.08, '#f7efdf'); k.lit(dusk(0.02, 0.5), () => k.box(q, y, z + 0.03, 0.4, 0.88, 0.06, PS.pane)); k.pane(PANE.rail, [q, y + 0.16, z + 0.13], [0.3, 0, 0], [0, 0.16, 0], '#3a3f4c'); } }
  k.box(x, h + 0.1, zc, w + 0.3, 0.14, d + 0.3, '#f7efdf'); mansard(k, x, h + 0.24, zc, w + 0.1, d + 0.1, 1.1, 0.42, '#8794a5', '#75828f'); for (let i = 0; i < n; i++) { const q = x - w / 2 + (i + 0.5) * w / n; k.box(q, h + 0.36, z - 0.26, 0.5, 0.66, 0.5, '#f7efdf'); k.lit(dusk(0.02, 0.5), () => k.box(q, h + 0.44, z + 0.0, 0.3, 0.44, 0.06, PS.pane)); }
  k.box(x + (o.chimney || 1) * (w / 2 - 0.25), h + 0.3, zc - d * 0.1, 0.36, 1.7, 1.3, '#c98d6c'); for (const q of [-0.4, 0, 0.4]) k.cyl(x + (o.chimney || 1) * (w / 2 - 0.25), h + 2, zc - d * 0.1 + q, 0.08, 0.1, 0.26, 5, C.terra);
}
function buildMoulin(k, s, out) {
  plaza(k, 'moulin', s);
  if (s === 1) {
    mill(k, out, -1.2, 0.1, -1.8, 4.4, { wall: '#b7a188', trim: '#8d7560', cap: '#7b6655' });
    k.at(-1.2, 4.3, -0.4, 0, () => { k.box(0, 0, 0, 0.16, 2.8, 0.14, C.woodDark); k.box(0.4, 1, 0, 0.7, 0.07, 0.07, C.woodDark); k.box(0.36, 1.7, 0, 0.6, 0.07, 0.07, C.woodDark); }, 1, 0, 0.5); k.at(-1.2, 4.3, -0.4, 0, () => k.box(0, 0, 0, 0.16, 2, 0.14, C.woodDark), 1, 0, 2.1); k.box(1.6, 0.16, 0.6, 0.16, 0.14, 2.6, C.woodDark, { ry: 1 });
    k.box(3, 0.1, -2.6, 3.4, 1.7, 2.8, '#c9b394'); k.gable(3, 1.8, -2.6, 3.8, 1.1, 3.1, '#8a6a4f'); k.box(3, 0.1, -1.15, 0.9, 1.2, 0.1, C.woodDark); k.rubble(-4.6, 0.4, 1.6, 8, '#a9977f'); k.bush(5.6, -3.6, 1.3); k.bush(-5, -3.8, 1.5); k.tree(-5.6, -1.6, 0.9); out.h = 7.4; return;
  }
  const W = [0, 0, 7, 11, 12.4, 12.8][s], T = s === 2 ? 6.6 : 7.2, H = s === 2 ? 2.4 : 2.9, wall = s === 2 ? '#c9b196' : PS.rouge, zf = -0.1;
  /* the theatre: one floor, with a hipped roof of red tiles that carries the mill */
  k.box(0, 0.1, -2.6, T, H, 5, wall); k.box(0, 0.1 + H, -2.6, T + 0.4, 0.16, 5.4, '#efe0c6'); mansard(k, 0, H + 0.26, -2.6, T + 0.5, 5.5, 1.15, 1.5, s === 2 ? '#8f5546' : PS.tile, s === 2 ? '#7d4a3e' : '#8f3b30');
  if (s === 2) { k.box(0, 0.1, zf + 0.02, 1.3, 1.7, 0.16, C.woodDark); windows(k, -2.4, 2.4, 2, 0.9, zf - 0.02, 0.9, 1, { frame: '#e8d3ae', glass: PS.pane }); k.box(0, 1.9, 0.4, 2.2, 0.1, 1.1, '#a94743', { rx: 0.35 }); redMill(k, out, H + 1.4, -2.6, 3.8, s); return; }
  /* doors of glass under a canopy, and the name above it in lights */
  for (let i = 0; i < 6; i++) { const x = -2.75 + i * 1.1; k.box(x, 0.1, zf, 0.98, 1.72, 0.14, '#e7c27a'); k.lit(s >= 4 ? 0.5 : -0.03, () => k.box(x, 0.2, zf + 0.05, 0.8, 1.5, 0.1, s >= 4 ? '#ffd58a' : '#6b3a3c')); k.box(x, 0.2, zf + 0.09, 0.05, 1.5, 0.06, '#e7c27a'); }
  k.box(0, 1.95, 0.95, T - 0.3, 0.16, 1.9, PS.rougeD); k.box(0, 1.84, 1.92, T - 0.2, 0.44, 0.1, '#f4ead6'); for (let i = 0; i < 12; i++) k.box(-T / 2 + 0.4 + i * (T - 0.8) / 11, 1.86, 1.98, 0.3, 0.4, 0.04, i % 2 ? PS.rouge : '#f4ead6'); for (const x of [-1, 1]) k.cyl(x * W * 0.27, 0.1, 1.8, 0.06, 0.08, 1.8, 6, '#c9a25a');
  k.box(0, H - 0.36, 0.5, T + 0.2, 1.5, 0.24, '#f6ecd9'); k.box(0, H - 0.46, 0.5, T + 0.36, 0.12, 0.34, '#c9a25a'); k.box(0, H + 1.12, 0.5, T + 0.36, 0.12, 0.34, '#c9a25a'); for (const x of [-1, 1]) k.beam([x * 2.6, H + 0.6, 0.42], [x * 2.6, H + 0.4, -0.5], 0.1, '#6d5a4a');
  k.lit(s >= 4 ? 0.6 : 0.2, () => lettering(k, 'MOULIN ROUGE', 0, H - 0.06, 0.68, (T - 0.7) / 48, '#e01f2c'));
  if (s >= 4) k.lit(0.95, () => { for (let i = 0; i < 17; i++) { const x = -T / 2 + i * T / 16; k.ball(x, 1.78, 1.98, 0.07, '#fff2c0', { detail: 0 }); k.ball(x, H + 1.28, 0.62, 0.07, '#fff2c0', { detail: 0 }); } });
  redMill(k, out, H + 1.42, -2.6, [0, 0, 0, 4.3, 4.8, 5.1][s], s);
  /* the neighbours: a tall narrow house on one side, a lower dance hall on the other */
  const w = (W - T) / 2 - 0.05, x = T / 2 + w / 2 + 0.03; townhouse(k, -x, zf + 0.1, w, 5, 3, s, { n: s === 3 ? 1 : 2, shop: '#2f4a42', chimney: -1 }); townhouse(k, x, zf + 0.1, w, 5, s >= 4 ? 1 : 0, s, { n: s === 3 ? 1 : 2, wall: '#e3cdb0' });
  k.box(x, 1.42, 0.42, w, 0.07, 0.9, PS.rouge, { rx: 0.35 }); k.box(-x, 1.42, 0.42, w, 0.07, 0.9, '#2f6b52', { rx: 0.35 });
  candelabra(k, -5.6, 3.4); candelabra(k, 5.6, 3.4);
  if (s >= 4) for (const d of [-1, 1]) { /* columns with posters */ k.cyl(d * 4.9, 0.1, 1.6, 0.5, 0.55, 2.1, 10, '#2c4f42'); k.cyl(d * 4.9, 0.6, 1.6, 0.53, 0.53, 1.25, 10, d > 0 ? '#f0cf83' : '#e7a08c'); k.box(d * 4.9, 0.8, 2.08, 0.5, 0.8, 0.1, d > 0 ? PS.rouge : '#35549a'); k.cyl(d * 4.9, 2.2, 1.6, 0.62, 0.72, 0.16, 10, '#2c4f42'); k.dome(d * 4.9, 2.36, 1.6, 0.56, 0.6, 10, '#2c4f42', { rings: 3 }); k.cyl(d * 4.9, 2.94, 1.6, 0, 0.09, 0.3, 5, '#2c4f42'); }
  if (s >= 5) { /* strings of lights from the cap of the mill down to the roofs, carpet on the pavement */
    const y = out.h - 4.9; for (const d of [-1, 1]) for (const z of [-0.6, -4.6]) { const A = [d * 0.5, y, -2.6], B = [d * (W / 2 - 0.3), d < 0 ? 6.9 : 4.3, z]; let p = A; for (let i = 1; i <= 9; i++) { const t = i / 9, q = A.map((v, j) => v + (B[j] - v) * t - (j === 1 ? Math.sin(t * Math.PI) * 0.7 : 0)); k.beam(p, q, 0.03, '#5a4a45'); k.lit(0.95, () => k.ball(...q, 0.09, i % 2 ? '#fff2c0' : '#ff9a7a', { detail: 0 })); p = q; } }
    k.box(0, 0.13, 3.1, 2.6, 0.04, 3.8, '#a51d28');
  }
}

/* ---------- 2 Arc de Triomphe, 15 x 12: one block of grey limestone, a great vault and two small ones across it, carved all over ---------- */
/* One of the four groups of figures on the piers. */
function triumph(k, x, z, w, ry, s) {
  k.at(x, 0, z, ry, () => { k.box(0, 0.7, 0, w * 0.92, 0.55, 0.62, PS.arcL); k.box(0, 1.25, 0, w, 0.12, 0.74, PS.arcD); k.box(0, 1.37, -0.14, w * 0.8, 1.5, 0.3, PS.arcD, { taper: 0.6 });
    for (const [a, y, b, q] of [[-0.36, 0, 0.12, 0.72], [0.36, 0, 0.12, 0.72], [0, 0, 0.2, 0.82], [-0.2, 0.55, 0, 0.72], [0.22, 0.6, 0, 0.7]]) k.statue(a * w, 1.37 + y, b, q, a ? PS.arcL : '#ece7dc', { base: false, ry: a * -1.2, pose: y ? 'raise' : '' }); if (s >= 4) k.statue(0, 2.55, 0.02, 0.92, '#ece7dc', { base: false, pose: 'raise', wings: PS.arcL }); });
}
function buildArc(k, s, out) {
  plaza(k, 'arc', s); const st = PS.arc, li = PS.arcL, da = PS.arcD;
  if (s === 1) {
    for (const [x, z, h] of [[-2.9, 1.1, 3.4], [2.9, 1.1, 2.2], [-2.9, -1.3, 2.5], [2.9, -1.3, 4]]) { k.box(x, 0.1, z, 2.2, h, 1.7, st); k.box(x, 0.1, z, 2.5, 0.5, 2, da); k.box(x - 0.5, h + 0.1, z, 0.9, 0.4, 1.3, da); }
    for (const x of [1.4, 4.4]) for (const z of [-2.8, 0.2]) k.cyl(x, 0.1, z, 0.07, 0.07, 4.8, 5, C.woodDark); for (const y of [1.6, 3.2]) { k.box(2.9, y, -2.6, 3.4, 0.1, 0.8, C.wood); k.box(4.4, y, -1.3, 0.8, 0.1, 3.2, C.wood); } k.beam([1.4, 0.2, -2.8], [4.4, 3.2, -2.8], 0.08, C.woodDark);
    k.rubble(-0.2, 2.6, 2, 10, da); for (const [x, z] of [[5.6, 2.6], [5.2, 3.6], [6, 3.3]]) k.box(x, 0.1, z, 1, 0.7, 0.8, li, { ry: x }); k.box(5.6, 0.8, 3.1, 1, 0.7, 0.8, st, { ry: 0.3 }); k.bush(-5.6, -2.8, 1.3); k.bush(-5.4, 2.4, 1); out.h = 5.4; return;
  }
  /* the star in the paving */
  if (s >= 3) { const E = (a, r) => [Math.cos(a) * 6.1 * r, Math.sin(a) * 4.75 * r]; for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * Math.PI * 2, h = Math.PI / 12; inlay(k, [E(a - h, 0.72), E(a, 1), E(a + h, 0.72), E(a, 0.3)], i % 2 ? '#c9c4bb' : '#d6d1c8'); } }
  const W = [0, 0, 8.2, 9.2, 9.8, 10][s], D = [0, 0, 3.8, 4.4, 4.7, 4.8][s], A = [0, 0, 5.8, 7, 7.7, 7.9][s], ow = W * 0.35, pier = (W - ow) / 2, px = ow / 2 + pier / 2, spring = A * 0.84 - ow / 2, so = D * 0.4, sh = spring - 0.5;
  for (const d of [-1, 1]) { k.box(d * px, 0.1, 0, pier + 0.5, 0.35, D + 0.5, da); k.box(d * px, 0.45, 0, pier + 0.28, 0.3, D + 0.28, st);
    k.arch(d * px, 0.1, 0, D, spring, pier, so, sh, st, { ry: Math.PI / 2, seg: 6 }); k.box(d * px, spring - 0.12, 0, pier + 0.26, 0.24, D + 0.26, li); }      // each pier has a passage through it
  k.arch(0, 0.1 + spring, 0, W, A - spring, D, ow, ow / 2, st, { seg: 10 }); out.h = A + 2;
  for (const z of [1, -1]) k.at(0, 0, 0, z > 0 ? 0 : Math.PI, () => { archBand(k, 0, 0.1 + spring, D / 2, ow, ow / 2, 0.34, 0.1, li, false, 5); k.box(0, spring + ow / 2 + 0.02, D / 2 + 0.08, 0.36, 0.62, 0.3, da, { taper: 1.25 }); });
  for (const d of [-1, 1]) k.at(0, 0, 0, d * Math.PI / 2, () => archBand(k, 0, 0.75, W / 2, so, sh - 0.65, 0.2, 0.08, li, false, 3));
  if (s === 2) { /* no top yet, and still half in timber */
    k.box(0, A + 0.1, 0, W + 0.3, 0.3, D + 0.3, li); for (const x of [-W / 2 - 0.35, -W / 4, -1.2]) k.cyl(x, 0.1, -D / 2 - 0.5, 0.06, 0.06, A + 1.6, 5, C.woodDark); for (const y of [2.2, 4.2, 6.1]) k.box(-W / 4 - 0.4, y, -D / 2 - 0.5, W / 2, 0.09, 0.6, C.wood); k.box(2, A + 0.4, 0.2, 1.4, 0.7, 1, st); k.box(-2.4, A + 0.4, -0.4, 1, 0.5, 1.2, da); candelabra(k, -5.8, 3.4); candelabra(k, 5.8, 3.4); return;
  }
  /* entablature with its procession, cornice, attic with shields */
  k.box(0, A + 0.1, 0, W + 0.24, 0.22, D + 0.24, li); k.box(0, A + 0.32, 0, W, 0.78, D, st); k.box(0, A + 1.1, 0, W + 0.5, 0.16, D + 0.5, li); k.box(0, A + 1.26, 0, W + 0.9, 0.2, D + 0.9, li); k.box(0, A + 1.46, 0, W - 0.2, 1.35, D - 0.2, st); k.box(0, A + 2.81, 0, W + 0.24, 0.2, D + 0.24, li); out.h = A + 4.4;
  sides(k, 0, 0, W, D, (len, q) => {
    relief(k, 0, A + 0.38, q, len - 0.1, 0.64, Math.round(len * (s >= 4 ? 3 : 2)), li, da); const n = Math.round(len / 0.34); for (let i = 0; i < n; i++) k.box(-len / 2 + (i + 0.5) * len / n, A + 0.98, q + 0.14, 0.16, 0.13, 0.2, da);
    const m = Math.round(len / 1.02); for (let i = 0; i <= m; i++) k.box(-len / 2 + 0.2 + i * (len - 0.4) / m, A + 1.46, q - 0.06, 0.16, 1.35, 0.12, li); for (let i = 0; i < m; i++) { const x = -len / 2 + 0.2 + (i + 0.5) * (len - 0.4) / m; k.cyl(x, A + 2.12, q - 0.1, 0.27, 0.27, 0.12, 8, li, { rx: Math.PI / 2 }); k.box(x, A + 2.0, q + 0.02, 0.16, 0.24, 0.05, da); }
    const p = Math.round(len / 0.5); for (let i = 0; i < p; i++) k.box(-len / 2 + (i + 0.5) * len / p, A + 3.01, q, 0.24, 0.24, 0.16, li, { taper: 0.6 }); });
  k.box(0, A + 3.01, 0, W - 1.6, 0.1, D - 1.6, '#a9adb0');
  /* battles in stone above the piers, joints between the blocks */
  for (const z of [1, -1]) k.at(0, 0, 0, z > 0 ? 0 : Math.PI, () => { for (const d of [-1, 1]) { ashlar(k, d * px, 0.75, D / 2 + 0.012, pier - 0.02, spring - 0.9, st); k.box(d * (px + 0.16), spring + 0.3, D / 2, pier - 0.5, 1.4, 0.08, li); relief(k, d * (px + 0.16), spring + 0.4, D / 2 + 0.05, pier - 0.7, 1.2, 7, li, da); k.at(d * ow * 0.44, spring + ow * 0.36, D / 2 + 0.02, 0, () => k.statue(0, 0, 0, 0.62, li, { base: false, wings: st }), 1, 0, d * 0.5); } });
  for (const d of [-1, 1]) k.at(0, 0, 0, d * Math.PI / 2, () => { k.box(0, spring + 0.3, W / 2, D * 0.62, 1.4, 0.08, li); relief(k, 0, spring + 0.4, W / 2 + 0.05, D * 0.56, 1.2, 7, li, da); });
  candelabra(k, -5, 3.8, 2.8); candelabra(k, 5, 3.8, 2.8);
  if (s >= 4) {
    for (const z of [1, -1]) for (const d of [-1, 1]) triumph(k, d * px, z * (D / 2 + 0.28), pier * 0.84, z > 0 ? 0 : Math.PI, s);
    /* the flame that never goes out, in its bronze star */
    k.cyl(0, 0.1, 1, 0.95, 1, 0.08, 16, '#6e6a66'); ringDo(12, 0.62, 0.62, (x, z, ry) => k.box(x, 0.18, 1 + z, 0.12, 0.05, 0.5, '#8a6a3c', { ry })); k.cyl(0, 0.18, 1, 0.26, 0.34, 0.16, 10, C.iron); out.flames.push([0, 0.4, 1]);
    for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283; k.cyl(Math.cos(a) * 6.5, 0.1, Math.sin(a) * 5.1, 0.13, 0.19, 0.62, 7, li); k.dome(Math.cos(a) * 6.5, 0.72, Math.sin(a) * 5.1, 0.15, 0.12, 7, li, { rings: 2 }); } for (const d of [-1, 1]) candelabra(k, d * 5, -3.8, 2.8);
  }
  if (s >= 5) { /* the great flag under the vault, roses of stone on its underside, wreaths */
    [PA.bleu, '#f6f4ee', PA.rouge].forEach((c, i) => { const w = ow * 0.24, x = (i - 1.5) * w; k.quad([x, 2.2, -0.4], [x + w, 2.2, -0.4], [x + w, A * 0.76, -0.4], [x, A * 0.76, -0.4], c, (u, v) => Math.max(0.004, (A * 0.76 - v) * 0.02)); });
    for (let i = 1; i < 6; i++) { const a = i / 6 * Math.PI, r = ow / 2 - 0.04; for (const z of [-1.7, -0.85, 0, 0.85, 1.7]) k.box(Math.cos(a) * r, 0.1 + spring + Math.sin(a) * r, z, 0.42, 0.06, 0.42, da, { rz: a - Math.PI / 2 }); }
    for (const d of [-1, 1]) { k.torus(d * 0.56, 0.3, 1.62, 0.17, 0.06, 9, '#4f8a4a', { rx: 0.8 }); k.box(d * 0.56, 0.2, 1.78, 0.16, 0.1, 0.05, d > 0 ? PA.rouge : PA.bleu); gardenBed(k, d * 5.6, 0, 0.7, 3, 10, [PA.rouge, '#fff', '#5f7fd8']); }
  }
}

/* ---------- 3 Notre-Dame, 14 x 24: pale limestone and lead, two square towers without spires, flying buttresses, the thin spire over the crossing ---------- */
function roseWindow(k, x, y, z, r, night) {
  k.cyl(x, y, z - 0.06, r * 1.2, r * 1.2, 0.14, 18, PS.dameL, { rx: Math.PI / 2 }); k.lit(night, () => k.cyl(x, y, z + 0.03, r, r, 0.08, 18, '#3c4a80', { rx: Math.PI / 2 }));
  k.lit(night, () => ringDo(12, r * 0.74, r * 0.74, (a, b, q, i) => k.cyl(x + a, y + b, z + 0.06, r * 0.13, r * 0.13, 0.07, 6, i % 2 ? '#8a3f63' : '#5c78b4', { rx: Math.PI / 2 }))); k.cyl(x, y, z + 0.07, r * 0.24, r * 0.24, 0.08, 10, PS.dameL, { rx: Math.PI / 2 }); k.lit(night, () => k.cyl(x, y, z + 0.1, r * 0.15, r * 0.15, 0.07, 8, '#8a3f63', { rx: Math.PI / 2 }));
  for (let i = 0; i < 12; i++) { const a = (i + 0.5) / 12 * Math.PI * 2; k.beam([x + Math.cos(a) * r * 0.2, y + Math.sin(a) * r * 0.2, z + 0.13], [x + Math.cos(a) * r, y + Math.sin(a) * r, z + 0.13], r * 0.06, PS.dameL); }
}
/* A deep portal: arches one inside the other, saints in the reveals, the tympanum over two doors. */
function portal(k, x, z, w, h, s) {
  for (let i = 0; i < 3; i++) archBand(k, x, 0.1, z, w - 0.3 - i * 0.3, h - i * 0.15, 0.15, 0.42 - i * 0.12, i % 2 ? PS.dameD : PS.dameL, true, 3);
  const q = w - 0.9, t = h - 0.3, y = 0.1 + t - q * 0.866; archPane(k, x, 0.1, z + 0.04, q, t, PS.dameD); k.box(x, 0.1, z + 0.03, q - 0.04, y - 0.16, 0.08, s >= 3 ? '#7a3a2c' : C.woodDark); k.box(x, 0.1, z + 0.08, 0.08, y - 0.1, 0.08, PS.dameL); k.box(x, y - 0.1, z + 0.07, q, 0.1, 0.12, PS.dameL); if (s >= 4) { k.box(x, y + 0.04, z + 0.07, 0.14, 0.34, 0.08, PS.dameL); for (const d of [-1, 1]) k.box(x + d * 0.22, y + 0.02, z + 0.07, 0.11, 0.22, 0.08, PS.dameL); }
}
function buildDame(k, s, out) {
  plaza(k, 'dame', s); const st = s === 2 ? '#c9bda6' : s === 3 ? '#d1c6b0' : PS.dame, li = s === 2 ? '#d6ccb8' : PS.dameL, da = PS.dameD, night = s >= 4 ? -1.75 : -1.35, dark = PS.dameS;
  if (s === 1) {
    const tr = da; k.box(0, 0.1, -3, 9, 0.2, 14, '#bdb39f'); [[-4, 5.2], [-1.4, 3.4], [1.2, 4.4], [3.8, 2], [6.4, 1.2]].forEach(([z, h], i) => { k.arch(-3.9, 0.2, z - 5.4, 2.5, h, 0.6, 1.1, h * 0.7, i % 2 ? st : tr, { ry: Math.PI / 2, seg: 4 }); if (i % 4 !== 2) k.arch(3.9, 0.2, z - 5.4, 2.5, h * 0.7, 0.6, 1.1, h * 0.5, i % 2 ? tr : st, { ry: Math.PI / 2, seg: 4 }); });
    k.box(-2.9, 0.1, 3.2, 2.8, 4.6, 2.8, st); k.box(-3.4, 4.7, 3.5, 1.5, 1, 1.6, tr); k.box(2.9, 0.1, 3.2, 2.8, 2.4, 2.8, tr); k.box(-2.9, 0.1, 4.65, 1, 1.9, 0.12, C.dark); for (const z of [-1, -4, -7]) for (const d of [-1, 1]) k.column(d * 1.8, 0.3, z, 0.28, 1 + k.rand() * 2, li); k.rubble(1.6, 0.6, 2.2, 12, tr); k.bush(5.4, 4, 1.2); k.bush(-5.4, -5.4, 1.4); k.bush(4.6, -9, 1.3); k.tree(-4.6, -9.2, 1.1); out.h = 7; return;
  }
  const N = [0, 0, 5, 6, 6.6, 6.8][s], G = N + 1.9, T = [0, 0, 7.4, 11.4, 13.2, 13.6][s], L = 12, zc = -1.85, fz = zc + L / 2, pz = fz + 0.95, cz = -4, back = zc - L / 2, a0 = N * 0.46;
  k.box(0, 0.1, zc, 10, 0.2, L + 2.4, da);
  /* aisles with their chapels, the high nave, steep roofs of lead */
  k.box(0, 0.2, zc, 8.8, a0, L, st); k.box(0, 0.2 + a0, zc, 9, 0.14, L + 0.1, li); mansard(k, 0, 0.34 + a0, zc, 8.6, L, 0.75, 1.7, PS.leadD); k.box(0, 0.2, zc, 5, N, L, st); k.box(0, N + 0.12, zc, 5.36, 0.2, L + 0.2, li);
  k.gable(0, N + 0.32, zc - 0.4, 5.1, 3, L - 0.8, PS.lead); k.box(0, N + 3.26, zc - 0.4, 0.14, 0.2, L - 0.9, PS.leadD);
  /* the round choir, with its own ring of chapels */
  const flat = { sz: 0.86 }; k.cyl(0, 0.2, back, 4.3, 4.3, a0, 14, st, flat); k.cyl(0, 0.2 + a0, back, 4.42, 4.42, 0.14, 14, li, flat); k.cyl(0, 0.34 + a0, back, 2.45, 4.25, 0.75, 14, PS.leadD, flat); k.cyl(0, 0.2, back, 2.5, 2.5, N, 14, st); k.cyl(0, N + 0.12, back, 2.68, 2.68, 0.2, 14, li); k.cyl(0, N + 0.32, back, 0, 2.55, 3, 14, PS.lead);
  const win = (w, h, y, x, z, ry) => k.at(x, 0, z, ry, () => { archBand(k, 0, y, 0, w, h, 0.1, 0.09, li, true, 2); k.lit(night, () => archPane(k, 0, y, 0.03, w, h, s >= 3 ? ['#41558c', '#5a4478', '#3d6f7e'][Math.floor(k.rand() * 3)] : '#3c4152', true, 2)); if (s >= 3) k.box(0, y, 0.05, 0.05, h * 0.86, 0.04, li); });
  const bays = [1.6, 0.1, -1.4, -6.1, -7.3]; for (const d of [-1, 1]) for (const z of bays) { win(0.72, N * 0.38, N * 0.58, d * 2.5, z, d * Math.PI / 2); win(0.95, a0 * 0.72, 0.2 + a0 * 0.18, d * 4.4, z, d * Math.PI / 2); }
  for (const a of [-1.1, -0.55, 0, 0.55, 1.1]) { win(0.7, N * 0.38, N * 0.58, Math.sin(a) * 2.44, back - Math.cos(a) * 2.44, Math.PI - a); win(0.9, a0 * 0.7, 0.2 + a0 * 0.2, Math.sin(a) * 4.24, back - Math.cos(a) * 3.64, Math.PI - a); }
  /* transept: gables to both sides, each with a rose */
  k.box(0, 0.2, cz, 9.4, N, 3, st); k.box(0, N + 0.12, cz, 9.5, 0.2, 3.2, li); k.at(0, N + 0.32, cz, Math.PI / 2, () => k.gable(0, 0, 0, 3.1, 2.7, 9.2, PS.lead));
  for (const d of [-1, 1]) k.at(d * 4.7, 0, cz, d * Math.PI / 2, () => { k.gable(0, N + 0.32, -0.06, 3.3, 2.9, 0.24, li); roseWindow(k, 0, N * 0.7, 0.03, 1.02, night); archBand(k, 0, 0.2, 0, 1.1, a0 * 0.8, 0.2, 0.16, li, true, 3); archPane(k, 0, 0.2, 0.04, 1.1, a0 * 0.8, '#6b3a2c'); for (const e of [-1.5, 1.5]) { k.box(e, 0.2, 0, 0.36, N + 0.6, 0.36, li); k.cyl(e, N + 0.8, 0, 0, 0.24, 1, 4, li, { ry: Math.PI / 4 }); } });
  /* west front: three storeys of one wall, held by four buttresses */
  k.box(0, 0.2, fz - 0.35, 8.9, s === 2 ? N + 0.6 : G - 0.1, 2.5, st);
  const g0 = N * (s === 2 ? 0.54 : 0.44), bx = [-4.25, -1.55, 1.55, 4.25]; for (const x of bx) k.box(x, 0.2, fz + 0.72, 0.42, (s === 2 ? N + 0.4 : G) - 0.2, 0.5, st), k.box(x, 0.2, fz + 0.9, 0.46, g0 - 0.3, 0.8, li);
  for (const [x, w] of [[-2.9, 2.1], [0, 2.4], [2.9, 2.1]]) portal(k, x, fz + 0.9, w, g0 - (x ? 0.3 : 0.1), s);
  if (s === 2) { k.box(0, g0, fz - 0.3, 9.1, 0.18, 2.8, li); roseWindow(k, 0, N * 0.81, pz - 0.02, 1, night); for (const d of [-1, 1]) { const x = d * 2.9; k.box(x, N + 0.8, fz - 0.4, 2.9, T - N - 0.8, 2.6, st); for (const e of [-0.55, 0.55]) archPane(k, x + e, N + 1.1, fz + 0.92, 0.6, T - N - 1.4, dark); k.hip(x, T, fz - 0.4, 3.1, 0.9, 2.9, PS.leadD); } for (const x of [-4.8, -4.2]) k.cyl(x, 0.1, fz - 1, 0.06, 0.06, T + 0.4, 5, C.woodDark); for (const y of [2.2, 4.4, 6.4]) k.box(-4.75, y, fz - 0.5, 0.7, 0.08, 2.4, C.wood); out.h = T + 2; candelabra(k, -5.4, 8); candelabra(k, 5.4, 8); k.tree(-5.4, -7, 1); return; }
  /* the gallery of the kings, 28 of them */
  k.box(0, g0, fz - 0.3, 9.1, 0.12, 2.86, li); k.box(0, g0 + 0.12, fz + 0.92, 8.9, 0.68, 0.06, da); for (let i = 0; i < 28; i++) { const x = -4.05 + i * 0.3; k.box(x, g0 + 0.14, pz + 0.08, 0.15, 0.4, 0.13, li, { taper: 0.75 }); k.box(x, g0 + 0.54, pz + 0.08, 0.1, 0.12, 0.1, '#f1ecdf'); } k.box(0, g0 + 0.76, fz - 0.3, 9.1, 0.14, 2.86, li);
  /* the rose between two pairs of tall windows */
  const ry = (g0 + 0.9 + N) / 2 + 0.1; archBand(k, 0, g0 + 0.9, pz - 0.06, 2.6, N - g0 - 0.8, 0.12, 0.1, li, false, 6); roseWindow(k, 0, ry, pz, Math.min(1.14, (N - g0 - 1) / 2), night); for (const d of [-1, 1]) { archBand(k, d * 2.9, g0 + 0.95, pz - 0.05, 1.8, N - g0 - 0.95, 0.1, 0.12, li, true, 4); for (const e of [-0.42, 0.42]) { archBand(k, d * 2.9 + e, g0 + 1, pz - 0.05, 0.6, (N - g0) * 0.6, 0.08, 0.09, li, true, 3); archPane(k, d * 2.9 + e, g0 + 1, pz - 0.02, 0.6, (N - g0) * 0.6, dark); } }
  /* the open gallery across both towers, and the walk of the gargoyles on top */
  k.box(0, N, fz - 0.3, 9.1, 0.14, 2.9, li); k.box(0, N + 0.14, pz - 0.04, 8.9, 1.5, 0.05, dark); for (let i = 0; i <= 26; i++) { const x = -4.4 + i * 8.8 / 26; k.cyl(x, N + 0.14, pz + 0.1, 0.05, 0.05, 1.1, 5, li); if (i < 26) archBand(k, x + 0.169, N + 1.05, pz + 0.04, 0.24, 0.36, 0.05, 0.1, li, true, 1); } k.box(0, N + 1.46, pz, 9, 0.24, 0.3, li); k.box(0, G - 0.2, fz - 0.3, 9.16, 0.16, 2.96, li);
  sides(k, 0, fz - 0.3, 8.9, 2.6, (len, q, i) => { if (i !== 2) balusters(k, -len / 2, len / 2, G - 0.04, q, 0.3, li, 0.26); });
  /* the towers: two tall openings to every side, flat on top */
  for (const d of [-1, 1]) {
    const x = d * 2.9, h = T - G, z = fz - 0.42; k.box(x, G - 0.1, z, 2.42, h, 2.24, st); for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(x + a * 1.17, G - 0.1, z + b * 1.08, 0.42, h + 0.1, 0.42, li);
    sides(k, x, z, 2.42, 2.24, (len, q) => { for (const e of [-0.46, 0.46]) { archPane(k, e, G + 0.15, q + 0.015, 0.56, h - 0.62, dark); archBand(k, e, G + 0.15, q, 0.56, h - 0.62, 0.13, 0.13, li, true, 3); for (let i = 1; i < 6; i++) k.box(e, G + 0.15 + i * (h - 1.1) / 6, q + 0.05, 0.54, 0.06, 0.08, '#6f675c', { rx: 0.5 }); } });
    k.box(x, T - 0.1, z, 2.98, 0.2, 2.8, li); sides(k, x, z, 2.8, 2.62, (len, q) => balusters(k, -len / 2, len / 2, T + 0.1, q, 0.32, li, 0.24)); k.box(x, T + 0.1, z, 2.3, 0.14, 2.1, PS.leadD);
  }
  out.h = T + 2.4; candelabra(k, -5.6, 8.6); candelabra(k, 5.6, 8.6);
  if (s < 4) return;
  /* the spire, with the apostles in green copper climbing up to it */
  const sy = N + 2.9; k.cyl(0, sy, cz, 0.62, 0.95, 0.7, 8, PS.leadD); ringDo(8, 0.5, 0.5, (x, z) => k.box(x, sy + 0.6, cz + z, 0.12, 1.3, 0.12, PS.lead)); k.cyl(0, sy + 0.6, cz, 0.3, 0.3, 1.3, 6, '#4d5964'); k.cyl(0, sy + 1.9, cz, 0.46, 0.66, 0.22, 8, PS.lead); ringDo(8, 0.42, 0.42, (x, z) => k.box(x, sy + 2.1, cz + z, 0.09, 0.9, 0.09, PS.lead)); k.cyl(0, sy + 2.1, cz, 0.24, 0.24, 0.9, 6, '#4d5964'); k.cyl(0, sy + 3, cz, 0, 0.5, 5, 8, PS.lead); ringDo(8, 0.5, 0.5, (x, z) => k.cyl(x, sy + 2.95, cz + z, 0, 0.1, 0.6, 4, PS.leadD)); for (let i = 1; i < 6; i++) ringDo(4, 0.5 * (1 - i / 6) + 0.05, 0.5 * (1 - i / 6) + 0.05, (x, z) => k.box(x, sy + 3 + i * 0.8, cz + z, 0.1, 0.1, 0.1, PS.leadD));
  k.box(0, sy + 7.9, cz, 0.05, 0.7, 0.05, C.goldDark); k.box(0, sy + 8.2, cz, 0.36, 0.06, 0.05, C.goldDark); k.ball(0, sy + 8.68, cz, 0.12, C.goldDark, { detail: 0 }); out.h = Math.max(out.h, sy + 9.4);
  for (const a of [Math.PI / 4, 3 * Math.PI / 4, -Math.PI / 4, -3 * Math.PI / 4]) for (let i = 0; i < 3; i++) { const r = 1 + i * 0.42; k.statue(Math.sin(a) * r, sy - 0.1 - i * 0.62, cz + Math.cos(a) * r, 0.46, PS.bronze, { base: false, ry: a }); }
  /* flying buttresses: thin arcs of stone from the piers outside to the nave */
  const fly = (x, z, u, v) => { const q = (t) => [x + (u - x) * t, 0, z + (v - z) * t], B = N * 0.72; k.box(x, 0.2, z, 0.44, B, 0.44, st, { ry: Math.atan2(x - u, z - v) }); k.box(x, B + 0.2, z, 0.56, 0.12, 0.56, li, { ry: Math.atan2(x - u, z - v) }); k.cyl(x, B + 0.32, z, 0, 0.3, 1.15, 4, li, { ry: Math.atan2(x - u, z - v) + Math.PI / 4 }); let p = null; for (let i = 0; i <= 5; i++) { const t = i / 5, c = q(t); c[1] = B * 0.8 + N * 0.27 * Math.sin(t * 1.45); if (p) k.beam(p, c, 0.17, li); p = c; } k.beam([x, B + 0.1, z], [u, N * 1.0, v], 0.15, li); };
  for (const d of [-1, 1]) for (const z of [2.35, 0.85, -0.65, -2.1, -5.4, -6.7, -7.85]) fly(d * 5.05, z, d * 2.5, z);
  for (const a of [-1.38, -0.83, -0.28, 0.28, 0.83, 1.38]) { const x = Math.sin(a), z = -Math.cos(a); fly(x * 4.75, back + z * 3.85, x * 2.5, back + z * 2.5); }
  for (const d of [-1, 1]) { gardenBed(k, d * 5.6, 6.2, 1.2, 3, 9, ['#ffffff', '#e9b3c2', '#cfd8f0']); }
  if (s >= 5) { /* gargoyles along the towers, the bronze star of kilometre zero */
    for (const d of [-1, 1]) for (const e of [-1.35, 1.35]) for (const y of [G - 0.05, T]) k.beam([d * 2.9 + e, y, pz], [d * 2.9 + e * 1.15, y - 0.06, pz + 0.5], 0.12, li);
    for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, r = i % 2 ? 0.55 : 0.95; inlay(k, [[0, 8], [Math.cos(a - 0.4) * 0.25, 8 + Math.sin(a - 0.4) * 0.25], [Math.cos(a) * r, 8 + Math.sin(a) * r], [Math.cos(a + 0.4) * 0.25, 8 + Math.sin(a + 0.4) * 0.25]], i % 2 ? '#a9854c' : '#8f6d3a'); }
  }
}

/* ---------- 4 Louvre, 27 x 21: honey-coloured palace under steep slate, domed pavilions, and the clear glass pyramid in the court ---------- */
function pyramidOfGlass(k, x, z, w, h, s, n) {
  k.box(x, 0.1, z, w + 0.36, 0.14, w + 0.36, '#8d8f93'); const q = w / 2, P = (a, b, u, t) => { const r = q * (1 - t); return [x + a[0] * r + (b[0] - a[0]) * r * u, 0.24 + h * t, z + a[1] * r + (b[1] - a[1]) * r * u]; }, night = s >= 4 ? 0.02 : 0.2;
  const tint = ['#9fc4d4', '#b4d3de', '#8bb3c7', '#c6dee6', '#a9cbd8'], K = [[-1, 1], [1, 1], [1, -1], [-1, -1]];
  for (let f = 0; f < 4; f++) {
    const a = K[f], b = K[(f + 1) % 4], V = (i, j) => P(a, b, j === n ? 0.5 : i / (n - j), j / n), up = (p) => { const o = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; return [p[0] + o[0] * 0.03, p[1] + 0.02, p[2] + o[1] * 0.03]; };
    k.lit(-night, () => { for (let j = 0; j < n; j++) for (let i = 0; i < n - j; i++) { k.raw([...V(i, j), ...V(i + 1, j), ...V(i, j + 1)], tint[Math.floor(k.rand() * 5)]); if (i < n - j - 1) k.raw([...V(i + 1, j), ...V(i + 1, j + 1), ...V(i, j + 1)], tint[Math.floor(k.rand() * 5)]); } });
    const bar = '#eef3f4'; rod(k, V(0, 0), V(0, n), 0.075, bar); for (let i = 1; i < n; i++) { rod(k, up(V(i, 0)), up(V(0, i)), 0.035, bar); rod(k, up(V(i, 0)), up(V(i, n - i)), 0.035, bar); }
  }
}
/* Water between low granite edges, any three corners. */
function pondOfThree(k, A, B, D, y = 0.3) {
  const n = 5, sw = k.sway, gl = k.glow, ao = k.ao, P = (i, j) => { const u = i / n, v = j / n; return [A[0] + (B[0] - A[0]) * u + (D[0] - A[0]) * v, y, A[1] + (B[1] - A[1]) * u + (D[1] - A[1]) * v]; }, tri = (a, b, c, q) => { const up = (c[2] - a[2]) * (b[0] - a[0]) - (c[0] - a[0]) * (b[2] - a[2]); k.raw(up > 0 ? [...a, ...c, ...b] : [...a, ...b, ...c], q); };
  k.sway = -0.03; k.glow = 0.22; k.ao = false; for (let j = 0; j < n; j++) for (let i = 0; i < n - j; i++) { tri(P(i, j), P(i + 1, j), P(i, j + 1), '#4f9dbb'); if (i < n - j - 1) tri(P(i + 1, j), P(i + 1, j + 1), P(i, j + 1), '#5cabc6'); } k.sway = sw; k.glow = gl; k.ao = ao;
  rim(k, [A, B, D, A], 0.1, 0.3, 0.22, '#9b9a99', 1.02);
}
/* One wing: arcade, entablature, tall windows between pilasters, balustrade, slate with dormers. `tall`: a pavilion, one floor more and a dome. */
function palace(k, x, z, w, d, h, s, o = {}) {
  const st = s === 2 ? '#d0b388' : PS.honey, li = s === 2 ? '#dfc79f' : PS.honeyL, da = PS.honeyD, a = h * 0.44, n0 = o.tall ? 1.36 : 1.5, top = h + (o.tall ? 1.35 : 0);
  k.box(x, 0.1, z, w, top, d, st); k.box(x, 0.1, z, w + 0.2, 0.3, d + 0.2, da); k.box(x, 0.1 + a, z, w + 0.2, 0.16, d + 0.2, li); k.box(x, 0.1 + h, z, w + 0.34, 0.18, d + 0.34, li); if (o.tall) k.box(x, 0.1 + top, z, w + 0.4, 0.2, d + 0.4, li);
  sides(k, x, z, w, d, (len, q, f) => {
    if (!(o.faces || [0]).includes(f)) return; const n = Math.max(2, Math.round(len / n0));
    for (let i = 0; i < n; i++) {
      const u = -len / 2 + (i + 0.5) * len / n, y = 0.1 + a + 0.34, wh = h - a - 0.72; archPane(k, u, 0.4, q + 0.02, 0.76, a - 0.5, '#5d5147', false, 3); archBand(k, u, 0.4, q, 0.76, a - 0.5, 0.11, 0.08, li, false, 3);
      k.box(u, y - 0.08, q + 0.02, 0.76, wh + 0.16, 0.1, li); k.lit(dusk(0.02, 0.6), () => k.pane(PANE.window, [u, y + wh / 2, q + 0.085], [0.29, 0, 0], [0, wh / 2, 0], PS.pane)); if (s >= 3) i % 2 ? k.gable(u, y + wh + 0.08, q + 0.06, 0.86, 0.2, 0.2, li) : k.box(u, y + wh + 0.1, q + 0.06, 0.82, 0.1, 0.2, li);
      if (o.tall) { k.box(u, h + 0.42, q + 0.02, 0.62, 0.84, 0.1, li); k.lit(dusk(0.02, 0.6), () => k.pane(PANE.window, [u, h + 0.84, q + 0.085], [0.24, 0, 0], [0, 0.36, 0], PS.pane)); }
    }
    for (let i = 0; i <= n; i++) { const u = Math.max(-len / 2 + 0.12, Math.min(len / 2 - 0.12, -len / 2 + i * len / n)); if (o.tall) for (const [y, e] of [[0.4, a - 0.3], [a + 0.26, h - a - 0.16]]) k.cyl(u, y, q + 0.1, 0.09, 0.11, e, 6, li); else k.box(u, a + 0.26, q + 0.01, 0.16, h - a - 0.16, 0.12, li); }
    if (o.tall || s < 3) return; balusters(k, -len / 2, len / 2, h + 0.28, q + 0.02, 0.24, li, 0.42); if (s >= 4 && o.men) for (let i = 0; i <= n; i++) k.statue(-len / 2 + 0.2 + i * (len - 0.4) / n, a + 0.26, q + 0.22, 0.52, '#eadfc6', { base: false });      // the great men of France stand on the arcade
  });
  /* the roof */
  const y = 0.3 + top, W = w - 0.1, D = d - 0.1;
  if (o.tall) { /* a square dome, bulging as they were built under Napoleon III */
    const H = o.dome || 2.4; let p = [0, 0]; for (const [t, i] of [[0.34, 0.16], [0.66, 0.44], [0.88, 0.82], [1, 1.15]]) { mansard(k, x, y + H * p[0], z, W - p[1] * 2, D - p[1] * 2, H * (t - p[0]), i - p[1], PS.slate, PS.slateD); p = [t, i]; }
    k.box(x, y + H, z, W - 2.1, 0.14, D - 2.1, '#8a96a3'); sides(k, x, z, W - 2.3, D - 2.3, (len, q) => { const m = Math.max(3, Math.round(len / 0.3)); for (let i = 0; i <= m; i++) k.cyl(-len / 2 + i * len / m, y + H + 0.14, q, 0, 0.06, 0.34, 4, s >= 5 ? '#c9a25a' : '#8a96a3'); });
    sides(k, x, z, W, D, (len, q, f) => { if (!(o.faces || [0]).includes(f)) return; k.box(0, y - 0.06, q - 0.12, len * 0.4, 1.1, 0.4, st); archPane(k, 0, y + 0.06, q + 0.095, len * 0.2, 0.86, PS.pane, false, 3); k.box(0, y + 1.04, q - 0.1, len * 0.48, 0.14, 0.54, li); k.gable(0, y + 1.18, q - 0.1, len * 0.48, 0.5, 0.5, li); });
    for (const e of [-1, 1]) k.box(x + e * (W / 2 - 0.62), y + 0.6, z, 0.4, H * 0.86, 0.8, li); return;
  }
  const H = 1.55; mansard(k, x, y, z, W, D, H, 0.95, PS.slate, PS.slateD); k.box(x, y + H, z, W > D ? W - 1.9 : 0.16, 0.12, W > D ? 0.16 : D - 1.9, '#8a96a3');
  sides(k, x, z, W, D, (len, q, f) => { if (!(o.faces || [0]).includes(f)) return; const n = Math.max(1, Math.round(len / 2.1)); for (let i = 0; i < n; i++) { const u = -len / 2 + (i + 0.5) * len / n; if (Math.abs(u) > len / 2 - 0.9) continue; k.box(u, y + 0.12, q - 0.52, 0.56, 0.74, 0.62, li); k.lit(dusk(0.02, 0.5), () => k.box(u, y + 0.24, q - 0.22, 0.32, 0.5, 0.06, PS.pane)); k.gable(u, y + 0.86, q - 0.5, 0.7, 0.28, 0.7, PS.slateD); } });
  if (s >= 3) for (const e of [-0.3, 0.3]) { const X = W > D; k.box(x + (X ? e * W : 0), y + 0.6, z + (X ? 0 : e * D), X ? 0.4 : 1.1, 1.5, X ? 1.1 : 0.4, st); k.box(x + (X ? e * W : 0), y + 2.1, z + (X ? 0 : e * D), X ? 0.5 : 1.2, 0.12, X ? 1.2 : 0.5, da); }
}
function buildLouvre(k, s, out) {
  plaza(k, 'louvre', s);
  if (s === 1) {
    const st = '#cdb488', tr = '#ac946c'; k.cyl(-6.5, 0.1, -4, 2.4, 2.8, 5.4, 12, st); k.cyl(-6.5, 5.5, -4, 2.75, 2.5, 0.4, 12, tr); merlons(k, 9, 2.5, 5.9, st, -6.5, -4, 0.8, 0.8); k.box(-6.5, 1.6, -1.45, 0.5, 1.1, 0.2, C.dark); k.box(-6.4, 3.5, -1.6, 0.5, 0.9, 0.2, C.dark);
    [[-2.4, 3.4], [0, 2.8], [2.4, 1.7], [4.8, 2.6], [7.2, 1.1]].forEach(([x, h], i) => k.box(x, 0.1, -4.6, 2.42, h, 1.2, i % 2 ? tr : st)); k.cyl(10, 0.1, -4.4, 1.9, 2.2, 2, 10, st); k.box(-9.6, 0.1, 1.2, 1, 1.5, 4.4, tr); k.rubble(3, -1.6, 3, 14, tr); k.rubble(9, 1.6, 2, 8, st);
    k.cyl(1, 0.1, 3, 0.9, 0.9, 0.7, 10, tr); k.cyl(1, 0.6, 3, 0.7, 0.7, 0.22, 10, C.dark); for (const d of [-0.8, 0.8]) k.box(1 + d, 0.7, 3, 0.12, 1.4, 0.12, C.woodDark); k.gable(1, 2, 3, 2.1, 0.7, 1.4, '#8a6a4f'); for (const [x, z, q] of [[-11, -6, 1.4], [5, -7.4, 1.6], [11, 5, 1.2], [-4, 5.5, 1]]) k.bush(x, z, q); k.tree(8, -7.4, 1.1); out.h = 7.4; return;
  }
  const H = [0, 0, 3, 3.5, 3.9, 4][s], bz = -7;
  if (s === 2) { palace(k, 0, bz, 15, 4.4, H, s, { faces: [0, 2] }); palace(k, 0, bz + 0.5, 4.6, 5.2, H, s, { tall: true, dome: 1.8, faces: [0] }); for (const x of [-9.5, 9.5]) { k.tree(x, -6, 1.1); k.bush(x * 1.08, -2, 1.2); } gardenBed(k, -5, 2, 5, 2.4, 14, [C.pink, '#fff']); gardenBed(k, 5, 2, 5, 2.4, 14, [C.pink, '#fff']); candelabra(k, -10.5, 5); candelabra(k, 10.5, 5); out.h = H + 4.4; return; }
  const G = s >= 4; if (G) for (const d of [-1, 1]) palace(k, d * 5.6, bz, 6.8, 4.4, H, s, { faces: [0, 2], men: true }); else palace(k, 0, bz, 22, 4.4, H, s, { faces: [0, 2] });
  for (const d of [-1, 1]) palace(k, d * 10.2, G ? -1.55 : -0.6, 4, G ? 7.9 : 9.2, H, s, { faces: G ? [1, 3] : [0, 1, 3], men: true });      // the rest is inside the pavilions out.h = H + 4;
  if (s === 3) { palace(k, 0, bz + 0.4, 5.4, 5.4, H, s, { tall: true, dome: 2, faces: [0, 2] }); pyramidOfGlass(k, 0, 1.6, 5, 3, s, 6); for (const x of [-6, 6]) { gardenBed(k, x, 1, 2, 5, 14, ['#ffffff', '#f3d9a0', C.pink]); candelabra(k, x, 6); } k.statue(0, 0.1, 7, 1, '#eadfc6'); out.h = H + 5; return; }
  /* pavilions: Sully in the middle, Richelieu and Denon in the wings, two more at the back */
  for (const [x, z, w, d, dome, faces] of [[0, bz + 0.4, 6, 5.4, 3.1, [0, 2]], [-10.2, bz, 4.6, 4.8, 2.2, [0, 2, 3]], [10.2, bz, 4.6, 4.8, 2.2, [0, 1, 2]], [-10.2, 3.6, 4.5, 4.2, 2.4, [0, 1, 3]], [10.2, 3.6, 4.5, 4.2, 2.4, [0, 1, 3]]]) palace(k, x, z, w, d, H + (x ? 0 : 0.5), s, { tall: true, dome, faces });
  tricolore(k, 0, H + 5, bz + 0.4, 2.2, 1.4); out.h = H + 7.4;
  k.box(0, 0.1, -3.9, 2, 2.6, 0.3, PS.honeyL); archPane(k, 0, 0.1, -3.74, 1.3, 2.2, '#4a4038', false, 4); archBand(k, 0, 0.1, -3.75, 1.3, 2.2, 0.16, 0.14, '#f5e6c6', false, 4);
  const pw = s >= 5 ? 7.6 : 7; pyramidOfGlass(k, 0, 2.2, pw, pw * 0.62, s, 8);
  /* three-cornered pools round it, as Pei drew them */
  for (const d of [-1, 1]) { const x = d * (pw / 2 + 0.42); pondOfThree(k, [x, 0.7], [x, 6.1], [d * 7, 3.4]); out.jets.push([d * 5.1, 0.35, 3.4, 0, 0, s >= 5 ? 1.7 : 1.1, 6]); }
  /* the king on his horse, cast in lead */
  k.box(-4, 0.1, 7.6, 1.1, 0.95, 1.9, '#e9e1d0'); k.box(-4, 1.05, 7.6, 1.24, 0.12, 2.04, '#cfc5af'); k.horse(-4, 1.17, 7.6, 1, '#6f7a80', { rear: true, mane: '#59646a' }); k.box(-4, 2.3, 7.45, 0.34, 0.6, 0.3, '#66727a', { taper: 0.8 }); k.ball(-4, 3.02, 7.45, 0.16, '#6f7a80', { detail: 0 }); candelabra(k, -9, 7.6); candelabra(k, 9, 7.6);
  if (s >= 5) for (const d of [-1, 1]) { pyramidOfGlass(k, d * 6.6, -0.4, 1.5, 1, s, 3); gardenBed(k, d * 6, -2.4, 3.4, 1.2, 12, ['#ffffff', '#f3d9a0', '#d9a0b0']); }
}

/* ---------- 5 Eiffel Tower, 23 x 23: brown lattice on four curved legs; at night it stands in golden light ---------- */
/* A bar of the lattice: its two ends are always inside something else, so they are left out. */
function rod(k, a, b, t, color) { const u = cached('rod', () => new THREE.CylinderGeometry(Math.SQRT1_2, Math.SQRT1_2, 1, 4, 1, true).rotateY(Math.PI / 4).translate(0, 0.5, 0)), d = new THREE.Vector3(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length(); return k.raw(u, color, new THREE.Matrix4().compose(new THREE.Vector3(...a), new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.divideScalar(L)), new THREE.Vector3(t, L, t))); }
/* Half the width of the tower at a height (its corners run in one curve), and how wide a leg is there. */
const EIFFEL = [[0.9, 7.75, 3.1], [3.6, 6.25, 2.6], [6.7, 4.95, 2.15], [10, 3.8, 1.7], [13.2, 2.95, 1.4], [16, 2.3, 1.22], [18.6, 1.84, 1.08], [22, 1.42], [26, 1.06], [30.6, 0.82]];
function eiffelAt(y, c = 1) { const E = EIFFEL; let i = 0; while (i < E.length - 2 && E[i + 1][0] < y) i++; const t = (y - E[i][0]) / (E[i + 1][0] - E[i][0]); return E[i][c] + ((E[i + 1][c] ?? E[i][c]) - E[i][c]) * t; }
/* The middle of a leg at a height: there the lift runs. A leg reaches from the corner (w) t inwards. */
const legAt = (a, b, y) => { const q = eiffelAt(y) - eiffelAt(y, 2) / 2; return [a * q, y, b * q]; };
/* The lifts, as `move` of the look (scripts/lifts.gd runs them). pts = the track of a cabin, stops = the points of it where it waits, stay = for
   how many seconds, speed in metres per second, off = seconds it is ahead. ways = for those with guests, one list for every stop: how they get from
   the cabin to a good view (on the ground: to the open space under the tower). Everything in the frame of the sight. */
function eiffelLifts(s, out) {
  if (!out.move) return;
  const G = 0.15, ONE = 7.27, TWO = 13.62, cars = [], leg = (a, b, two, off) => {
    const ys = two ? [G, 0.9, 3.6, 6.7, ONE, 10, TWO] : [G, 0.9, 3.6, 6.7, ONE], c1 = 3.72, ways = [[[[a * 5.1, G, b * 6.3], [a * 3.6, G, b * 6.2]]], []];
    for (const x of [-1.9, -1.1, -0.3, 0.5]) ways[1].push([[a * 2.35, ONE, b * c1], [a * 2.35, ONE, b * 4.55], [-a * x, ONE, b * 4.72]]);
    for (const z of [-1.7, -0.9, -0.1, 0.7]) ways[1].push([[a * c1, ONE, b * 2.35], [a * 4.55, ONE, b * 2.35], [a * 4.72, ONE, -b * z]]);
    if (two) ways.push([-0.9, -0.1, 0.7].flatMap((q) => [[[a * 1.35, TWO, b * 2.35], [-a * q, TWO, b * 2.62]], [[a * 2.35, TWO, b * 1.35], [a * 2.62, TWO, -b * q]]]));
    cars.push({ pts: ys.map((y) => legAt(a, b, y)), stops: two ? [0, 4, 6] : [0, 4], stay: two ? [4.5, 3, 3.5] : [4.5, 4], speed: 2.1, off, ry: 0, ways });
  };
  leg(1, 1, s >= 4, 0); if (s >= 3) leg(-1, 1, false, 7.5);
  /* the other way round: these two carry nobody the game knows, but they never stand still for long */
  if (s >= 4) for (const [b, off] of [[1, 4], [-1, 14]]) { const l = b > 0 ? 1 : -1; cars.push({ pts: [G, 0.9, 3.6, 6.7, ONE].map((y) => legAt(l, -1, y)), stops: [0, 4], stay: [4, 3.5], speed: 1.9, off, ry: 0 }); }
  out.move.push({ mode: 'lift', n: cars.length, sec: 1, pts: [], cars, fn: (q) => liftCabin(q, 1.06, 1.42, s) });
  if (s >= 4) { const up = (x, off) => ({ pts: [[x, 14.72, 0], [x, 30.25, 0]], stops: [0, 1], stay: [3, 3], speed: 2.6, off, ry: 0 }), T = 2 * (3 + 15.53 / 2.6); out.move.push({ mode: 'lift', n: 2, sec: 1, pts: [], cars: [up(-0.33, 0), up(0.33, T / 2)], fn: (q) => { q.ao = false; q.box(0, 0, 0, 0.44, 0.08, 0.5, '#8a3f35'); q.box(0, 0.62, 0, 0.44, 0.08, 0.5, '#8a3f35'); q.lit(-1.8, () => q.box(0, 0.08, 0, 0.38, 0.54, 0.44, '#e8cf96')); q.box(0, 0.3, 0, 0.42, 0.05, 0.48, '#d9a93a'); } }); }
}
/* A cabin, open at the sides, so that those inside can be seen; y = 0 is its floor. */
function liftCabin(q, w, h, s) {
  const paint = '#d9a93a', deep = '#a8432f', e = w / 2; q.ao = false; q.box(0, -0.14, 0, w * 0.7, 0.08, w * 0.7, '#3b3431'); q.box(0, -0.06, 0, w, 0.07, w, deep); q.box(0, h, 0, w + 0.06, 0.09, w + 0.06, deep); q.box(0, h + 0.09, 0, w * 0.6, 0.07, w * 0.6, '#3b3431');
  for (const a of [-1, 1]) for (const b of [-1, 1]) q.box(a * (e - 0.035), 0, b * (e - 0.035), 0.07, h, 0.07, paint);
  sides(q, 0, 0, w, w, (len, z) => { q.box(0, 0.02, z - 0.02, len - 0.1, 0.3, 0.035, paint); q.box(0, 0.32, z - 0.02, len, 0.04, 0.05, deep); q.box(0, h - 0.14, z - 0.02, len, 0.14, 0.035, paint); });
  q.lit(-2.2, () => q.box(0, h - 0.05, 0, w * 0.6, 0.05, w * 0.6, '#ffe2a4'));
}
function buildEiffel(k, s, out) {
  plaza(k, 'eiffel', s); const iron = s >= 5 ? '#9d6f47' : s === 4 ? '#93694c' : PS.brown, dark = s >= 5 ? '#795337' : s === 4 ? '#714f3a' : PS.brownD, rail = s >= 5 ? '#ad7d50' : iron, gold = s >= 5 ? '#c98f3a' : dark, shine = s >= 5 ? -1.6 : s === 4 ? -1.25 : 0;
  /* lawns between the piers; gravel in the middle, where people walk */
  if (s >= 2) for (let f = 0; f < 4; f++) { const T = (x, z) => [[x, z], [z, -x], [-x, -z], [-z, x]][f]; if (f) inlay(k, [T(-3.4, 8), T(3.4, 8), T(2.8, 10.2), T(-2.8, 10.2)], '#8fbf5a'); }
  if (s === 1) for (const a of [-1, 1]) for (const b of [-1, 1]) { k.box(a * 6.3, 0.1, b * 6.3, 4.2, 0.55, 4.2, '#cbbf9f'); k.box(a * 6.3, 0.65, b * 6.3, 3.9, 0.35, 3.9, '#ddd3b8', { taper: 0.9 }); }
  /* every leg stands on four blocks of masonry, one under each post; between them the lift waits on the ground */
  else for (const a of [-1, 1]) for (const b of [-1, 1]) {
    k.box(a * 6.2, 0.1, b * 6.2, 4.5, 0.035, 4.5, '#c3b797');
    for (const u of [0, 1]) for (const v of [0, 1]) { const x = a * (7.7 - u * 3.05), z = b * (7.7 - v * 3.05), n = u && v ? 0.8 : 1; k.box(x, 0.1, z, 1.12 * n, 0.3, 1.12 * n, '#b8ac8c'); k.box(x, 0.4, z, 1 * n, 0.52, 1 * n, '#ddd3b8', { taper: 0.82 }); k.box(x, 0.92, z, 0.7 * n, 0.1, 0.7 * n, '#a99d7e'); }
  }
  if (s === 1) {
    for (const [a, b, n] of [[-1, 1, 3], [1, 1, 1], [1, -1, 2], [-1, -1, 2]]) for (let i = 0; i < n; i++) { const x = a * (7.4 - (i % 2) * 2), z = b * (7.4 - (i > 1 ? 2 : 0)); k.beam([x, 1.0, z], [x - a * 0.9, 3.6 + i * 0.5, z - b * 0.9], 0.3, iron); if (i) k.beam([x, 1.1, z], [x - a * 2.2, 3.2, z - b * 0.8], 0.14, dark); }
    for (let i = 0; i < 6; i++) k.box(-0.6, 0.1 + Math.floor(i / 3) * 0.3, -1 + (i % 3) * 0.5, 5, 0.26, 0.3, i % 2 ? iron : dark, { ry: 0.1 + i * 0.02 }); k.cyl(3.4, 0.1, 2.6, 0.7, 0.7, 0.5, 10, C.wood); k.box(0.4, 0.1, 3, 1.6, 0.9, 1, C.ochre); k.box(-3, 0.1, -5, 0.4, 7, 0.4, C.woodDark); k.beam([-5, 6.6, -5], [1.6, 7.4, -5], 0.3, C.wood); k.beam([1.2, 7.2, -5], [1.2, 4, -5], 0.06, C.iron); k.beam([0.2, 4, -5], [2.2, 4, -5], 0.3, iron); k.box(-4.8, 5.8, -5, 1, 0.9, 0.9, C.greyDark); k.bush(0, 9, 1.2); k.bush(-9.4, 0, 1.2); out.h = 8; return;
  }
  const end = [0, 0, 6.7, 13.2, 31, 31][s];
  k.lit(shine, () => {
    /* four legs of four posts each, with crosses on every side */
    const Y = [0.9, 2.3, 3.6, 5.1, 6.7, 8.3, 10, 11.6, 13.2, 14.6, 16, 17.3, 18.6].filter((y) => y <= end);
    for (const a of [-1, 1]) for (const b of [-1, 1]) for (let i = 0; i < Y.length - 1; i++) {
      const P = (u, v, e) => { const y = Y[i + e], w = eiffelAt(y), t = eiffelAt(y, 2); return [a * (w - u * t), y, b * (w - v * t)]; }, th = 0.25 - i * 0.012, m = 0.105 - i * 0.004;
      for (const [u, v] of [[0, 0], [1, 0], [0, 1], [1, 1]]) if (i < 9 || !(u && v)) rod(k, P(u, v, 0), P(u, v, 1), u || v ? th * 0.8 : th, iron);
      for (const [p, q] of [[[0, 0], [1, 0]], [[0, 0], [0, 1]], ...(i < 8 ? [[[1, 1], [1, 0]], [[1, 1], [0, 1]]] : [])]) { if (!(p[0] && p[1] && (i === 0 || i === 4 && s >= 3 || i === 8))) { rod(k, P(...p, 0), P(...q, 1), m, dark); rod(k, P(...q, 0), P(...p, 1), m, dark); } rod(k, P(...p, 1), P(...q, 1), m * 1.1, iron); }
    }
    /* the track of the lift in every leg, and stairs that wind up two of them */
    { const Q = [0.14, 1.9, 3.6, 5.2, 6.7, 8.3, 10, 11.6, 13.2].filter((y) => y <= end); for (const a of [-1, 1]) for (const b of [-1, 1]) for (let i = 0; i < Q.length - 1; i++) {
      const T = (y, e) => { const p = legAt(a, b, y); return [p[0] + a * 0.36 + e * a * 0.24, y - 0.3, p[2] + b * 0.36 - e * b * 0.24]; }; for (const e of [-1, 1]) rod(k, T(Q[i], e), T(Q[i + 1], e), 0.07, dark); rod(k, T(Q[i + 1], -1), T(Q[i + 1], 1), 0.05, dark);
      if (b < 0 && i > 0) { const c0 = legAt(a, b, Q[i]), c1 = legAt(a, b, Q[i + 1]), f = eiffelAt(Q[i], 2) * 0.32 * (i % 2 ? 1 : -1); k.beam([c0[0] - f, Q[i], c0[2] + 0.5], [c1[0] + f, Q[i + 1], c1[2] + 0.5], 0.07, rail, 0.34); }
    } }
    /* the great arches: two bows with a lattice between them, leaning with the legs */
    for (let f = 0; f < 4; f++) k.at(0, 0, 0, f * Math.PI / 2, () => { const n = 14, P = (i, q) => { const a = Math.PI * i / n, y = 1.9 + Math.sin(a) * (3.95 + q * 0.55), x = -Math.cos(a) * (4.25 + q * 0.45); return [x, y, eiffelAt(y) - 0.02]; }; for (let i = 0; i < n; i++) { rod(k, P(i, 0), P(i + 1, 0), 0.15, rail); rod(k, P(i, 1), P(i + 1, 1), 0.13, iron); rod(k, P(i, 0), P(i + 1, 1), 0.06, dark); rod(k, P(i, 1), P(i + 1, 0), 0.06, dark); const [x, y] = P(i, 1); if (i > 2 && i < n - 1 && i !== n / 2) { const top = [x, 6.42, eiffelAt(6.42) - 0.02]; rod(k, P(i, 1), top, 0.055, iron); if (i > 3 && 6.42 - y > 0.25) rod(k, P(i, 1), [P(i - 1, 1)[0], 6.42, top[2]], 0.045, dark); } } });
  });
  /* a platform: a lattice girder all round, an arcade over it, an open middle */
  const deck = (y, w, h, open) => k.lit(shine, () => { const q = w / 2; sides(k, 0, 0, w, w, () => {
    const t = (w - open) / 2; k.box(0, y + h - 0.12, q - t / 2, w - 0.02, 0.12, t, dark); k.box(0, y, q - 0.08, w, 0.13, 0.16, iron); k.box(0, y + h - 0.02, q + 0.1, w + 0.4, 0.12, 0.44, rail);
    k.box(0, y + 0.13, q - 0.14, w - 0.2, h - 0.25, 0.05, '#4f3a2e'); const n = Math.round(w / 0.62); for (let i = 0; i < n; i++) { const a = -q + i * w / n, b = a + w / n; rod(k, [a, y + 0.1, q - 0.05], [b, y + h - 0.1, q - 0.05], 0.055, iron); rod(k, [b, y + 0.1, q - 0.05], [a, y + h - 0.1, q - 0.05], 0.055, iron); }
    for (let i = 0; i <= n; i += 2) { const x = -q + i * w / n; rod(k, [x, y - 0.02, q - 0.1], [x, y + h - 0.02, q + 0.26], 0.06, dark); }
    const m = Math.round(w / 0.44), g = 0.62; for (let i = 0; i <= m; i++) k.box(-q - 0.15 + i * (w + 0.3) / m, y + h + 0.1, q + 0.18, 0.055, g, 0.055, iron); k.box(0, y + h + 0.42, q + 0.18, w + 0.4, 0.05, 0.05, iron); k.box(0, y + h + 0.1 + g, q + 0.1, w + 0.5, 0.09, 0.36, rail); }); });
  deck(6.4, 10.2, 0.85, 4.4); out.h = 9; for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(a * 3.72, 7.245, b * 3.72, 1.3, 0.012, 1.3, '#352820');
  if (s === 2) { /* half built: wooden cranes climb inside the legs */
    for (const a of [-1, 1]) for (const b of [-1, 1]) for (const [u, v] of [[0, 0], [1, 0], [0, 1]]) k.beam([a * (4.95 - u * 2.1), 6.7, b * (4.95 - v * 2.1)], [a * (4.4 - u * 1.9), 8.2 + u * 0.8 - v * 0.6, b * (4.4 - v * 1.9)], 0.18, iron); k.box(3.4, 7.2, 3.4, 0.3, 4.4, 0.3, C.woodDark); k.beam([1.2, 11.2, 3.4], [6, 11.6, 3.4], 0.24, C.wood); k.beam([5.6, 11.4, 3.4], [5.6, 9, 3.4], 0.05, C.iron); k.box(5.6, 8.5, 3.4, 1.2, 0.4, 0.4, iron); out.h = 12.4; for (const x of [-9.4, 9.4]) candelabra(k, x, 9); k.tree(-9.6, 0, 1.1); k.tree(9.6, -1, 1.1); return;
  }
  /* glass pavilions between the legs of the first floor */
  for (let f = 0; f < 4; f++) k.at(0, 0, 0, f * Math.PI / 2, () => { k.box(0, 7.25, 3.3, 3.6, 0.9, 1.4, s >= 4 ? '#8a3f35' : dark); k.lit(s >= 4 ? -1.7 : 0, () => k.box(0, 7.4, 4.02, 3.3, 0.6, 0.06, s >= 4 ? '#d8b070' : PS.pane)); k.box(0, 8.15, 3.3, 3.9, 0.1, 1.7, iron); });
  deck(12.9, 6.1, 0.7, 2.2); out.h = 15.6; for (const d of [-1, 1]) { gardenBed(k, d * 9.4, 2, 1.5, 6, 12, ['#ffffff', '#f3d9a0', C.pink]); candelabra(k, d * 9, 9); k.plane(d * 9.4, -4.4, 1.05); k.plane(d * 4, -9.6, 1); }
  if (s >= 3) eiffelLifts(s, out); if (s >= 4) k.box(2.17, 13.595, 2.17, 1.2, 0.012, 1.2, '#352820');
  if (s === 3) { for (const a of [-1, 1]) for (const b of [-1, 1]) for (const [u, v] of [[0, 0], [1, 0], [0, 1]]) k.beam([a * (2.95 - u * 1.4), 13.2, b * (2.95 - v * 1.4)], [a * (2.45 - u * 1.25), 15.2 - u * 0.5, b * (2.45 - v * 1.25)], 0.16, iron); k.box(0.9, 13.6, 0.9, 0.24, 3.6, 0.24, C.woodDark); k.beam([-0.9, 16.9, 0.9], [3, 17.3, 0.9], 0.18, C.wood); k.beam([2.7, 17.2, 0.9], [2.7, 15.4, 0.9], 0.05, C.iron); tricolore(k, -1.6, 13.6, -1.6, 3.4, 1.5); out.h = 18; return; }
  /* above the second floor the legs grow into one mast of lattice */
  k.lit(shine, () => {
    k.box(0, 13.7, 0, 3.2, 0.9, 3.2, dark); k.box(0, 14.6, 0, 3.7, 0.1, 3.7, iron); const Y = [18.6, 20.4, 22.1, 23.7, 25.2, 26.6, 27.9, 29.1, 30.2, 31]; for (let i = 0; i < Y.length - 1; i++) { const a = eiffelAt(Y[i]), b = eiffelAt(Y[i + 1]); sides(k, 0, 0, 0, 0, () => { rod(k, [-a, Y[i], a], [-b, Y[i + 1], b], 0.17 - i * 0.006, iron); rod(k, [-a, Y[i], a], [b, Y[i + 1], b], 0.075, dark); rod(k, [a, Y[i], a], [-b, Y[i + 1], b], 0.075, dark); k.box(0, Y[i + 1] - 0.05, b, b * 2, 0.09, 0.09, iron); if (i < 5) rod(k, [0, Y[i], a], [0, Y[i + 1], b], 0.06, iron); }); }
    sides(k, 0, 0, 3.9, 3.9, (len, q) => k.box(0, 18.45, q - 0.55, len, 0.16, 1.1, iron)); for (const x of [-0.6, 0, 0.6]) rod(k, [x, 14.7, 0], [x * 0.92, 30.8, 0], 0.07, dark); for (let y = 16.4; y < 30; y += 1.7) k.box(0, y, 0, 1.2, 0.05, 0.05, dark);      // the tracks of the two upper lifts
    /* top: gallery, cabin, lantern, aerials */
    k.box(0, 30.8, 0, 1.9, 0.3, 1.9, dark, { taper: 1.25 }); k.box(0, 31.1, 0, 2.5, 0.12, 2.5, rail); sides(k, 0, 0, 2.4, 2.4, (len, q) => { for (let i = 0; i <= 6; i++) k.box(-len / 2 + i * len / 6, 31.2, q, 0.05, 0.6, 0.05, iron); k.box(0, 31.8, q, len, 0.07, 0.07, iron); });
    k.box(0, 32.1, 0, 1.9, 0.14, 1.9, iron); k.box(0, 32.24, 0, 1.1, 0.5, 1.1, dark); k.cyl(0, 32.74, 0, 0.62, 0.68, 0.12, 10, rail); k.dome(0, 33.2, 0, 0.5, 0.42, 10, iron, { rings: 3 }); k.cyl(0, 33.5, 0, 0.13, 0.2, 0.9, 6, dark); k.cyl(0, 34.4, 0, 0.05, 0.1, 2.3, 6, iron); for (const [y, r] of [[34.6, 0.34], [35.1, 0.26], [35.6, 0.2]]) for (const a of [0, Math.PI / 2]) k.box(0, y, 0, r * 2, 0.05, 0.05, dark, { ry: a });
  });
  k.lit(-1.9, () => { k.box(0, 31.22, 0, 1.6, 0.88, 1.6, '#caa56a'); k.cyl(0, 32.86, 0, 0.42, 0.42, 0.36, 10, '#f2dfae'); }); out.h = 36.8;
  k.mark(0, 33, 0, '#ffd890', 1.2);
  /* after dark two beams of light turn over the town from here (shaders/searchlight.gdshader) */
  k.box(0, 33.48, 0, 0.5, 0.1, 0.5, dark); for (const d of [-1, 1]) { k.cyl(0, 33.72, d * 0.02, 0.2, 0.16, 0.34, 8, dark, { rx: d * Math.PI / 2 }); } out.beacon = [0, 33.72, 0];
  if (s >= 5) {
    /* the sparkle of every full hour: small bulbs down the edges; the names of the 72 scientists in gold; clipped trees */
    out.sparks = []; k.lit(-2.4, () => { for (let y = 1.6, i = 0; y < 30.4; y += 0.95, i++) { const w = eiffelAt(y) + 0.1; for (const a of [-1, 1]) for (const b of [-1, 1]) { k.box(a * w, y, b * w, 0.09, 0.09, 0.09, '#d9c9a0'); const h = k.rand() - 0.5, v = y + h * 0.9, q = eiffelAt(v) + 0.12, t = (v < 18 ? eiffelAt(v, 2) : 2 * q) * k.rand(); out.sparks.push(i % 2 ? [a * q, v, b * (q - t)] : [a * (q - t), v, b * q]); } } });
    sides(k, 0, 0, 10.2, 10.2, (len, q) => { for (let i = 0; i < 18; i++) k.box(-len / 2 + (i + 0.5) * len / 18, 6.24, q + 0.0, 0.34, 0.1, 0.05, gold); });
    for (const d of [-1, 1]) { for (const z of [8.8, -8.8]) { k.box(d * 2.4, 0.1, z, 0.7, 0.3, 0.7, '#cbbf9f'); k.wave(0.01, () => { k.cyl(d * 2.4, 0.4, z, 0, 0.55, 1.9, 8, '#4c7f45'); }); } k.blossom(d * 8.8, 5.6 + d, 0.9); }
  } else for (const d of [-1, 1]) for (const z of [-1, 1]) k.cyl(d * 2.4, 0.1, z * 8.8, 0, 0.6, 1.8, 8, '#4c7f45');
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
  { n: 14, w: 6.2, d: 5.2, gap: 18, make(k, r) { const f = [[C.pink, '#ffffff'], ['#8f7ad0', '#ffffff'], [PA.rouge, '#ffe3a8']][Math.floor(r() * 3)], box = '#4f8f50';
    KERB(k, 0, 0, 6.0, 5.0, 0.16, PA.stoneL, 0.2); for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(a * 1.425, -0.04, b * 1.175, 2.85, 0.13, 2.35, '#e3d3b0');      // a frame of stone all round, gravel in it. In four pieces: it follows the ground better, and no soil goes under
    for (const a of [-1, 1]) for (const b of [-1, 1]) { KERB(k, a * 1.42, b * 1.16, 2.0, 1.5, 0.36, box, 0.16); k.box(a * 1.42, 0, b * 1.16, 1.7, 0.23, 1.2, '#6b4a34'); FLOWERS(k, a * 1.42, 0.23, b * 1.16, 1.56, 1.06, a * b > 0 ? f : [f[1], f[0]], 0.16); k.cyl(a * 2.62, 0.09, b * 2.12, 0, 0.34, 1.25, 7, box); }
    k.cyl(0, 0.05, 0, 0.62, 0.7, 0.2, 8, PA.stoneL); k.cyl(0, 0.25, 0, 0.26, 0.2, 0.34, 7, PA.stoneD); k.cyl(0, 0.59, 0, 0.42, 0.28, 0.2, 8, PA.stoneL); k.wave(0.01, () => k.ball(0, 1.05, 0, 0.42, '#5f9f55')); for (let i = 0; i < 6; i++) bloom(k, Math.cos(i * 1.05) * 0.36, 0.86, Math.sin(i * 1.05) * 0.36, 0.12, f[0]); } },
  SPOT.tables(20, 14, '#cdbfa6', ['#c8323a', '#2f6b52', '#f3e8d0', '#35549a'], { seat: '#b58a5c' }),
  /* flower market */
  { n: 8, w: 5.6, d: 3.2, gap: 26, make(k, r) { const c = ['#4f8a6a', '#c8574a'][Math.floor(r() * 2)]; for (const x of [-2.2, 2.2]) for (const z of [-1, 0.9]) k.cyl(x, 0.05, z, 0.05, 0.05, z > 0 ? 1.9 : 2.2, 5, C.iron); for (let i = 0; i < 8; i++) k.box(-2.1 + i * 0.6, 2.02, 0, 0.6, 0.08, 2.4, i % 2 ? '#fbf3e2' : c, { rx: 0.15 }); [C.pink, '#ffffff', '#f2c14e', '#8f7ad0', PA.rouge, '#ffb08a'].forEach((q, i) => { const x = -1.9 + i * 0.76; for (const [z, y] of [[-0.5, 0.45], [0.35, 0.05]]) { k.cyl(x, y, z, 0.24, 0.18, 0.4, 7, '#8b95a3'); k.ball(x, y + 0.52, z, 0.3, z > 0 ? q : [C.gold, C.pink, '#ffffff'][i % 3], { detail: 0 }); } }); k.box(0, 0.05, -0.5, 4.6, 0.4, 0.7, C.wood); } },
  /* green book stalls */
  { n: 8, w: 4.6, d: 2.2, gap: 22, make(k) { for (const x of [-1.1, 1.1]) { k.box(x, 0.05, 0, 1.9, 0.75, 0.9, '#3f7a5c'); k.box(x, 0.8, -0.5, 1.9, 0.75, 0.12, '#356a50', { rx: -0.25 }); ['#c8574a', '#e0b25a', '#5b7fb8', '#f3e8d0', '#8a5a7a'].forEach((q, i) => k.box(x - 0.72 + i * 0.36, 0.8, 0.05, 0.26, 0.2 + (i % 2) * 0.08, 0.5, q)); } } },
  /* a newspaper kiosk */
  { n: 7, w: 3, d: 3, gap: 30, tall: true, make(k) { k.cyl(0, 0.05, 0, 1, 1.05, 0.2, 8, PA.stoneD); k.cyl(0, 0.25, 0, 0.92, 0.92, 1.7, 8, '#3f7a5c'); k.box(0, 0.95, 0.86, 0.9, 0.7, 0.12, '#f6ead2'); k.cyl(0, 1.95, 0, 1.2, 1.2, 0.14, 8, '#2f6148'); k.dome(0, 2.09, 0, 0.9, 0.6, 8, '#3f7a5c', { rings: 3 }); k.ball(0, 2.8, 0, 0.14, C.gold, { detail: 0 }); } },
  /* a gravel court for boules, with a bench */
  { n: 8, w: 5.6, d: 3, gap: 26, make(k) { FLOOR(k, 5.6, 3, 0.09, '#e2c79c'); for (const z of [-1.35, 1.35]) k.box(0, 0.05, z, 5.4, 0.16, 0.12, C.wood); for (const x of [-2.65, 2.65]) k.box(x, 0.05, 0, 0.12, 0.16, 2.7, C.wood); [[0.8, 0.2], [1.1, -0.3], [1.5, 0.3], [-1.6, 0.1]].forEach(([x, z], i) => k.ball(x, 0.2, z, 0.13, i === 3 ? PA.rouge : '#9aa4b5', { detail: 0 })); k.bench(-0.8, -0.95, 0, 0.08); } },
  SPOT.tree(38, 7.5, PA.stoneL, (k, r) => r() < 0.4 ? k.poplar(0, 0, 0.8, 0.3) : r() < 0.7 ? k.tree(0, 0, 0.95, 0.3) : k.blossom(0, 0, 0.8, 0.3), [C.pink, '#fff3e0', '#8f7ad0']),
  SPOT.bed(34, 8, PA.stoneL, [C.pink, '#fff3e0', '#8f7ad0'], (k, r) => { if (r() < 0.5) { k.bench(0, 0, 0, 0.05); k.pot(1.15, 0.05, 0, 0.9, PA.rouge); k.pot(-1.15, 0.05, 0, 0.9, '#ffffff'); } else for (const x of [-0.8, 0, 0.8]) { k.box(x, 0.05, 0, 0.5, 0.42, 0.5, '#8f7355'); k.ball(x, 0.8, 0, 0.36, '#5f9f55', { detail: 1 }); } })
];
const PARIS_ROOFS = ['#8294ac', '#93a1b4', '#6f809b', '#8a90a8', '#a3adb8', '#7a8b9c'];
/* Houses wall to wall as in Haussmann's streets: pale stone, one height, dormers in zinc roofs, iron balconies, red and blue awnings; see blocks.js */
const PARIS_BLOCKS = {
  walls: ['#efe5cf', '#e6d8bb', '#f3ecdc', '#eadfc8', '#f6eedd'], base: ['#d5c29d', '#cbb892', '#d9c9a8', '#4f6478', '#7c3f40'], ridge: PA.zincD, trim: '#fdf8ea', shutters: ['#e4d8c0', '#dcd3c2', '#cfd3d6'], cloth: [PA.rouge, PA.bleu, '#2f6f5b', '#f7efe0'],
  roofs: [['#8294ac', '#7787a0'], ['#6f809b', '#66768f'], ['#93a1b4', '#8896aa'], ['#8a90a8', '#7f859d']], mansard: true, floors: [3, 3, 4], court: '#e6dac3', flat: 0, build: (...a) => parisHouse(...a)
};
/* The car park: pale stone, a zinc roof with dormers, green iron and glass over the ramp like an entrance of the Metro. See buildCarPark(). */
const PARIS_CAR_PARK = {
  tall: [2.4, 2.6, 4.6, 4.7, 4.8, 6.2, 6.3], pave: '#c8bda9', tar: '#7c7e80', stone: PA.stone, stoneD: PA.stoneD, trim: PA.stoneL, iron: '#2f4f45', ticket: '#2f5a4a', flower: PA.rouge, pot: '#6b7280', car: '#f3efe6',
  mouth(k, s, L, X, Rr, z0, z1) {
    const g = this.iron, h = 2.35, n = 5; for (const x of [L, X, Rr]) { k.cyl(x, 0.63, z0, 0.06, 0.09, h - 0.6, 6, g); k.beam([x, h - 0.5, z0], [x, h + 0.42, z1 + 0.45], 0.08, g); }
    for (let i = 0; i < n; i++) { const a = L - 0.25 + i * (Rr - L + 0.5) / n, b = a + (Rr - L + 0.5) / n; k.lit(-1.15, () => k.quad([a, h + 0.55, z1 + 0.55], [b, h + 0.55, z1 + 0.55], [b, h - 0.1, z0 - 0.15], [a, h - 0.1, z0 - 0.15], i % 2 ? '#b2cfd8' : '#a1c3cf')); }
    for (let i = 0; i <= n; i++) { const a = L - 0.25 + i * (Rr - L + 0.5) / n; k.beam([a, h - 0.07, z0 - 0.15], [a, h + 0.58, z1 + 0.55], 0.07, g); } k.box(X, h - 0.16, z0 - 0.15, Rr - L + 0.6, 0.12, 0.1, g); k.box(X, h + 0.47, z1 + 0.55, Rr - L + 0.6, 0.16, 0.1, g);
    // (glass bluer than green, or the shader takes it for a meadow)
    if (s >= 4) for (const x of [L - 0.1, Rr + 0.1]) { k.cyl(x, 0.63, z1 + 0.3, 0.04, 0.07, 1.5, 6, g); k.lit(0.8, () => k.ball(x, 2.25, z1 + 0.3, 0.17, '#ffb35c', { detail: 0, sy: 1.25 })); k.mark(x, 2.25, z1 + 0.3, '#ffb55e', 0.6); }
    for (const x of [L - 0.14, Rr + 0.14]) k.pane(PANE.rail, [x, 0.86, 0.5], [0, 0, 3], [0, 0.24, 0], PA.stone);
  },
  house(k, s, w, d, h, tall) {
    const F = sidesOf(k, boxPlan(w, d)), wall = '#eadfc6', trim = '#fdf6e4';
    for (const n in F) {
      const V = F[n], l = V.len, front = n === 'front'; V.pane(PANE.stone, l / 2, 0, tall ? 2.3 : h, l, 0, shadeHex(wall, 0.95)); if (tall) { V.wall(l / 2, 2.3, h, l, 0, wall); V.ledge(l / 2, 2.25, l + 0.02, 0.13, 0.13, trim); } V.ledge(l / 2, h - 0.18, l + 0.3, 0.18, 0.2, trim);
      for (const t of [l * 0.17, l * 0.83]) { if (front && l < 3.2) continue; V.window(t, 0.6, 1.75, front ? 0.55 : 0.68, trim); if (s >= 3) V.flowers(t, 0.6, 0.55, 0.05, PARIS_FLOWERS[0], '#3f4252'); }
      if (tall) for (const t of front ? [0.2, 0.5, 0.8] : [0.28, 0.72]) { V.window(l * t, 2.55, 3.65, 0.85, '#dfe3e6', PANE.shutters, 0.04); V.pane(PANE.rail, l * t, 2.55, 2.92, 0.62, 0.12, wall); }
    }
    F.front.window(w / 2, 0.02, 1.8, 1.25, this.ticket, PANE.door, 0.09); k.arch(0, 0, d / 2 + 0.05, 1.6, 2.02, 0.24, 1.18, 1.78, trim); F.front.awning(w / 2, 2.2, 1.9, 0.6, this.ticket, 0.22);
    mansard(k, 0, h + 0.02, 0, w + 0.24, d + 0.24, 1.05, 0.5, PA.zinc, PA.zincD);
    for (const n of ['front', 'start', 'end']) { const V = F[n], m = n === 'front' && w > 3.5 ? 2 : 1; for (let i = 0; i < m; i++) dormer(k, V, (i + 0.5) / m * V.len, h + 0.16, 0.6, 0.62, 0, -0.5, { wall: trim, roof: PA.zincD }); }
    if (s >= 5) stack(k, w * 0.3, h + 0.8, -0.4, 0, 1, 0.75, wall, trim, C.terra);
  },
  first(k, x, z) { k.poplar(x, z, 0.55, 0.1); },
  garden(k, s) {
    k.at(0.2, 0.1, -1.2, Math.PI / 2, () => { k.box(0, 0.32, 0, 1.5, 0.08, 0.46, this.ticket); k.box(0, 0.5, -0.24, 1.5, 0.3, 0.06, this.ticket); for (const e of [-0.6, 0.6]) k.box(e, 0, 0, 0.08, 0.34, 0.42, C.iron); });
    for (const x of [0.6, 3.6]) { k.cyl(x, 0.1, -3.2, 0.07, 0.11, 1.3, 6, C.wood); k.wave(0.015, () => k.box(x, 1.3, -3.2, 1.25, 1.15, 1.25, '#4c9145', { taper: 0.94 })); }
    parkBed(k, 2.1, -3, PA.stone, PA.stoneL, PA.rouge); potted(k, 7.3, 0.1, -0.6, 1.6, C.leaf, this.pot); if (s >= 4) { k.poplar(7.2, -3.4, 0.65, 0.1); potted(k, 7.3, 0.1, 0.6, 1.4, '#6f8fe8', this.pot); }
  },
  /* a Wallace fountain: four pillars of green iron under a small dome */
  water(k) { const g = this.ticket; k.cyl(0, 0, 0, 0.5, 0.56, 0.14, 8, PA.stoneD); k.cyl(0, 0.14, 0, 0.26, 0.34, 0.6, 8, g); k.cyl(0, 0.74, 0, 0.42, 0.3, 0.1, 8, g); k.lit(0.1, () => k.cyl(0, 0.83, 0, 0.32, 0.32, 0.03, 8, C.water)); for (const x of [-0.24, 0.24]) for (const z of [-0.24, 0.24]) k.cyl(x, 0.84, z, 0.045, 0.06, 0.66, 5, g); k.cyl(0, 1.5, 0, 0.44, 0.44, 0.08, 8, g); k.dome(0, 1.58, 0, 0.38, 0.36, 8, g, { rings: 3 }); k.cyl(0, 1.9, 0, 0.01, 0.07, 0.26, 5, g); }
};

const PARIS_THEME = {
  carPark: PARIS_CAR_PARK,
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
  park: parisPark,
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
