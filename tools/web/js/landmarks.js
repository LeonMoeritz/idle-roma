/* Modelling helpers, then the eight attractions of Rome. Each builder takes a Kit and a stage 1-5 and models
   that stage from scratch: ruin, repaired, restored, grand, imperial. The richer the stage, the closer to antiquity;
   each has materials of its own (RO, TONES). People walk by data/rome.json: whatever stands on the ground stays where it is.
   Local frame: front faces +z, ground at y = 0.
   `out` collects the moving extras: water jets, flames, label height. */

/* ---------- helpers ---------- */
function arcPts(cx, cz, rx, rz, a0, a1, n) {
  const p = [];
  for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n; p.push([cx + Math.cos(a) * rx, cz + Math.sin(a) * rz]); }
  return p;
}
function rim(k, pts, y, h, t, color, over = 1.06) {
  for (let i = 0; i < pts.length - 1; i++) {
    const [x0, z0] = pts[i], [x1, z1] = pts[i + 1], L = Math.hypot(x1 - x0, z1 - z0);
    k.box((x0 + x1) / 2, y, (z0 + z1) / 2, L * over, h, t, color, { ry: -Math.atan2(z1 - z0, x1 - x0) });
  }
}
function pool(k, cx, cz, rx, rz, a0, a1, y, n = 14, rings = 4) {
  const P = (i, j) => { const a = a0 + (a1 - a0) * i / n, r = j / rings; return [cx + Math.cos(a) * rx * r, y, cz + Math.sin(a) * rz * r]; };
  const sw = k.sway, gl = k.glow, ao = k.ao, jt = k.jitter; k.sway = -0.05; k.glow = 0.22; k.ao = false; k.jitter = 0;
  for (let i = 0; i < n; i++) for (let j = 0; j < rings; j++)
    k.quad(P(i, j), P(i + 1, j), P(i + 1, j + 1), P(i, j + 1), j === rings - 1 ? '#5ccdf1' : C.water);
  /* loose ripples, drawn out along the rim */
  for (let i = 0; i < rx * rz * 1.1; i++) {
    const a = a0 + (a1 - a0) * (0.06 + 0.88 * k.rand()), q = 0.3 + k.rand() * 0.55, l = 0.1 + k.rand() * 0.12, h = 0.05 + k.rand() * 0.05, E = (b, o) => [cx + Math.cos(b) * (rx * q + o), y + 0.1, cz + Math.sin(b) * (rz * q + o)];
    k.quad(E(a - l, 0), E(a, h), E(a + l, 0), E(a, -h), C.waterLight);
  }
  k.sway = sw; k.glow = gl; k.ao = ao; k.jitter = jt;
}
/* Flat ring between two ellipses, with an inner riser of height h. */
function ellRing(k, a0, b0, a1, b1, y, h, color, n = 30, from = 0, to = 1, side) {
  for (let i = Math.round(n * from); i < Math.round(n * to); i++) {
    const t = i / n * Math.PI * 2, u = (i + 1) / n * Math.PI * 2, ct = Math.cos(t), st = Math.sin(t), cu = Math.cos(u), su = Math.sin(u);
    k.quad([ct * a0, y, st * b0], [cu * a0, y, su * b0], [cu * a1, y, su * b1], [ct * a1, y, st * b1], color);
    if (h) k.quad([ct * a1, y - h, st * b1], [cu * a1, y - h, su * b1], [cu * a1, y, su * b1], [ct * a1, y, st * b1], side || color);
  }
}
function windows(k, x0, x1, n, y, z, w, h, o = {}) {
  for (let i = 0; i < n; i++) {
    const x = n === 1 ? (x0 + x1) / 2 : x0 + (x1 - x0) * i / (n - 1);
    k.box(x, y - 0.08, z, w + 0.22, h + 0.2, 0.1, o.frame || C.marble);
    if (o.lit) k.lit(0.55, () => k.box(x, y, z + 0.04, w, h, 0.08, '#ffd87a')); else k.lit(k.inner && dusk(0.03, 0.6), () => k.box(x, y, z + 0.04, w, h, 0.08, o.glass || C.dark));
    if (o.hood) k.gable(x, y + h + 0.1, z + 0.05, w + 0.34, 0.24, 0.2, o.hood);
  }
}
function ringDo(n, rx, rz, fn, cx = 0, cz = 0, a0 = 0, a1 = Math.PI * 2) {
  for (let i = 0; i < n; i++) { const a = a0 + (a1 - a0) * i / n; fn(cx + Math.cos(a) * rx, cz + Math.sin(a) * rz, Math.atan2(Math.cos(a), Math.sin(a)), i, a); }
}
function domeRibs(k, x, y, z, r, h, n, color, w = 0.16, rings = 5) {
  for (let i = 0; i < n; i++) {
    const a = i / n * Math.PI * 2;
    k.at(x, y, z, a, () => {
      for (let j = 0; j < rings; j++) {
        const p = j / rings * Math.PI / 2, q = (j + 1) / rings * Math.PI / 2;
        const z0 = Math.cos(p) * r, y0 = Math.sin(p) * h, z1 = Math.cos(q) * r, y1 = Math.sin(q) * h, L = Math.hypot(z1 - z0, y1 - y0);
        k.box(0, y0, z0, w, L * 1.04, w, color, { rx: Math.atan2(z1 - z0, y1 - y0) });
      }
    });
  }
}
function obelisk(k, x, y, z, h, color, tip) {
  k.box(x, y, z, 1.3, 0.3, 1.3, C.travLight); k.box(x, y + 0.3, z, 0.9, 0.7, 0.9, C.marble);
  k.box(x, y + 1, z, 0.6, h, 0.6, color, { taper: 0.66 }); k.cyl(x, y + 1 + h, z, 0, 0.29, 0.5, 4, tip || color, { ry: Math.PI / 4 });
  if (tip) k.ball(x, y + 1.65 + h, z, 0.16, tip, { detail: 0 });
}
function cross(k, x, y, z, h, color) { k.box(x, y, z, h * 0.14, h, h * 0.14, color); k.box(x, y + h * 0.58, z, h * 0.6, h * 0.14, h * 0.14, color); }
function brazier(k, x, z, out, y = 0.1, metal = C.goldDark) {
  k.cyl(x, y, z, 0.14, 0.3, 1.0, 6, C.marble); k.cyl(x, y + 1, z, 0.45, 0.2, 0.3, 8, metal);
  out.flames.push([x, y + 1.25, z]);
}
function gardenBed(k, x, z, w, d, n, colors, y = 0.1) {
  KERB(k, x, z, w, d, y + 0.24, C.travDark, 0.12); k.box(x, y - 0.04, z, w - 0.2, 0.22, d - 0.2, '#6b4a34'); FLOWERS(k, x, y + 0.18, z, w - 0.35, d - 0.35, colors, 0.17);
}
/* Plot outlines: rounded at the front (rf) and back (rb), so no two pieces of ground share a square edge. */
const PLOTS = {
  trevi: { w: 16, d: 13, rf: 5.5, rb: 2.5, tone: 'trevi' }, steps: { w: 18, d: 17, rf: 5, rb: 1.6, tone: 'steps' }, pantheon: { w: 15, d: 18, rf: 2.8, rb: 6.8, tone: 'pantheon' }, forum: { w: 21, d: 15, rf: 3.4, rb: 4.5, tone: 'forum' },
  colosseum: { w: 27, d: 24.8, rf: 9.6, rb: 12, tone: 'colosseum' }, castel: { w: 17, d: 18.4, rf: 3.2, rb: 2.6, tone: 'castel' }, circus: { w: 35.4, d: 17, rf: 5, rb: 5.5, tone: 'circus' }, peter: { w: 21, d: 27, rf: 6, rb: 4, tone: 'peter' }
};
/* Same number of points for every inset, so two outlines can be joined into a band. A plot with `free` has no
   straight edge: 24 numbers, one every 15 degrees, say how far its outline swings inwards there. Nothing of the sight may stand outside. */
function plotOutline(p, inset = 0) { const out = squareOutline(p, inset); return p.free ? out.map(([x, z]) => { const q = 1 - freeEdge(p, x, z) / (Math.hypot(x, z) || 1); return [x * q, z * q]; }) : out; }
function freeEdge(p, x, z) { const n = p.free.length, a = (Math.atan2(z / p.d, x / p.w) / 6.283185 + 1) * n, i = Math.floor(a), t = a - i, f = p.free; return f[i % n] + (f[(i + 1) % n] - f[i % n]) * t * t * (3 - 2 * t); }
function squareOutline({ w, d, rf, rb }, inset = 0) {
  const out = [], hw = w / 2, hd = d / 2, side = (x0, z0, x1, z1) => { const n = Math.max(2, Math.round(Math.hypot(x1 - x0, z1 - z0) / 1.6)); return [x0, z0, x1, z1, n]; };
  const corner = (cx, cz, r, a0) => { for (let i = 0; i <= 6; i++) { const a = a0 + i / 6 * Math.PI / 2, q = Math.max(0.2, r - inset); out.push([cx + Math.sign(cx) * Math.max(0, inset - r + 0.2) * -1 + Math.cos(a) * q, cz + Math.sign(cz) * Math.max(0, inset - r + 0.2) * -1 + Math.sin(a) * q]); } };
  const line = (s) => { const a = out.at(-1), [x0, z0, x1, z1, n] = s; s.from = out.length; for (let i = 1; i < n; i++) out.push([x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n]); return a; };
  corner(hw - rf, hd - rf, rf, 0); line(side(hw - rf, hd - inset, -hw + rf, hd - inset));
  corner(-hw + rf, hd - rf, rf, Math.PI / 2); line(side(-hw + inset, hd - rf, -hw + inset, -hd + rb));
  corner(-hw + rb, -hd + rb, rb, Math.PI); line(side(-hw + rb, -hd + inset, hw - rb, -hd + inset));
  corner(hw - rb, -hd + rb, rb, Math.PI * 1.5); line(side(hw - inset, -hd + rb, hw - inset, hd - rf));
  return out;
}
const freePlots = {};
function inPlot(p, x, z, inset = 0) {
  const { w, d, rf, rb } = p;
  if (p.free) { const key = [w, d, p.free, inset], O = freePlots[key] || (freePlots[key] = plotOutline(p, inset)); let on = false; for (let i = 0, j = O.length - 1; i < O.length; j = i++) if (O[i][1] > z !== O[j][1] > z && x < (O[j][0] - O[i][0]) * (z - O[i][1]) / (O[j][1] - O[i][1]) + O[i][0]) on = !on; return on; }
  const hw = w / 2, hd = d / 2, r = z > 0 ? rf : rb, ax = Math.abs(x), az = Math.abs(z); if (ax > hw - inset || az > hd - inset) return false;
  return !(ax > hw - r && az > hd - r) || Math.hypot(ax - hw + r, az - hd + r) < r - inset;
}
function bandOn(k, A, B, y, color, fn) { for (let i = 0; i < A.length; i++) { const j = (i + 1) % A.length; if (fn && !fn(i)) continue; k.quad([A[i][0], y, A[i][1]], [A[j][0], y, A[j][1]], [B[j][0], y, B[j][1]], [B[i][0], y, B[i][1]], color); } }
/* Paving colours by city: field and line run from stage 1 to 5. */
const TONES = {
  warm: { field: ['#e6cc9c', '#efdab2', '#f4e2bf', '#f8e8cb', '#fbeed4'], line: ['#dcbf8d', '#d9a877', C.goldDark], side: C.travDark, top: [C.travLight, C.marble], old: ['#f3dfb8', '#d9bd8a', '#e9d2a4'], fine: ['#fff4dc', '#ecd5ab', '#f9e6c4'], tooth: ['#e6c08f', '#f0b45c'], weed: ['#93c84d', '#a7d65f'] },
  paris: { field: ['#d9cfbd', '#e2d9c8', '#ebe3d4', '#f1eadd', '#f6f0e5'], line: ['#c9bca5', '#b9c4d3', C.goldDark], side: '#b5a890', top: ['#efe8da', C.marble], old: ['#e8dfce', '#c9bda7', '#dcd2bf'], fine: ['#fbf6ec', '#ddd3c1', '#f3ecdf'], tooth: ['#b9c4d3', '#8fa6c4'], weed: ['#8cc653', '#a3d468'] },
  sand: { field: ['#e8c284', '#edcb90', '#f2d6a2', '#f6dfb2', '#fae8c4'], line: ['#d8ab68', '#c98d5a', C.goldDark], side: '#c4935a', top: ['#f3d9a6', '#fdf0d2'], old: ['#f2d49c', '#d9ad6c', '#e6bf84'], fine: ['#fdeac4', '#e8c893', '#f7dcae'], tooth: ['#d98a5a', '#2f9fb0'], weed: ['#e2b877', '#f1d199'] },
  zen: { field: ['#bdbba8', '#cbc9ba', '#d6d4c8', '#dfddd3', '#e8e6de'], line: ['#a3a294', '#c2594a', '#c9402f'], side: '#8d8b80', top: ['#dddbd0', '#f2f0ea'], old: ['#cfcdbd', '#a9a795', '#c2c0b0'], fine: ['#efede6', '#c9c7bc', '#e2e0d6'], tooth: ['#d98f80', '#e0604c'], weed: ['#7fb457', '#97c667'] }
};
/* What ancient Rome was built of. No bright gold, no flags, no street lamps: bronze, painted marble, brick and linen. */
const RO = {
  honey: '#dfb980', honeyLight: '#ecd3a2', honeyDark: '#b98f5c', chalk: '#ece5d6', chalkShade: '#cfc6b3', chalkDark: '#a49a88', white: '#f6f1e6',
  brick: '#b9694a', brickLight: '#c98262', brickDark: '#8f4c37', tile: '#b0603f', tileDark: '#8c4a33', tufa: '#a98462', tufaDark: '#806248', peperino: '#97928a', peperinoDark: '#726d68', basalt: '#7d7a7c',
  granite: '#a9a5a2', pink: '#c78f7e', porphyry: '#7d3b45', giallo: '#dcb163', red: '#a43c2e', blue: '#3f749c', turquoise: '#4f9e9b',
  bronze: '#a9864a', bronzeDark: '#6f5733', gilt: '#cf9b40', patina: '#6b9c88', lead: '#7d8c98', leadDark: '#637280',
  linen: ['#ecdfc2', '#e0cfa9', '#f3e9d3'], timber: '#94683f', timberDark: '#674529', timberLight: '#b38556', sand: '#dcb67a', earth: '#c48a58', shadow: '#4f382c', moss: '#7d9a55', box: '#3b804a'
};
/* Every sight of Rome stands on paving of its own. `sectile`: a band of cut stone in two colours; `fence`: see BORDERS. */
Object.assign(TONES, {
  trevi: { field: ['#c3bdb0', '#c7c2b7', '#cbc7bd', '#cfccc4', '#d3d0c9'], line: ['#a7a59d', '#8f9c98', RO.turquoise], side: '#918b7f', top: ['#d8d3c6', RO.chalk], old: ['#d2ccbe', '#aaa598', '#bcb6a8'], fine: ['#dedbd3', '#b8b6b0', '#c4c5c0'], sectile: ['#e6e2d8', '#7fa9a3'], weed: ['#86a457', '#9ab56a'], fence: 'rail', stone: RO.chalk, dark: RO.chalkDark },
  steps: { field: ['#cda283', '#d2a78a', '#d6ae92', '#dab59a', '#ddbba1'], line: ['#b98266', '#e8dcc6', '#efe5d2'], side: '#a47358', top: ['#e3cdb5', '#ecdcc6'], old: ['#dab597', '#ba8a6c', '#c89a7b'], fine: ['#e3c4ac', '#c99b80', '#d3a88e'], sectile: ['#efe4d0', '#bd7f63'], weed: ['#88a854', '#9cba66'], fence: 'rail', stone: RO.chalk, dark: RO.brick },
  pantheon: { field: ['#d9c9ac', '#dfd0b4', '#e4d7be', '#e8ddc8', '#ece3d1'], line: ['#c1a67b', RO.porphyry, RO.porphyry], side: '#ab9878', top: ['#e6dac2', RO.white], old: ['#e5d7bb', '#c2b08e', '#d3c2a0'], fine: ['#f2ead9', RO.giallo, '#d9b7a4'], sectile: [RO.giallo, '#8f5159'], weed: ['#8fae58', '#a3be6c'], fence: 'lattice', stone: RO.white, dark: '#bba98a' },
  forum: { field: ['#a8a09a', '#a7a19d', '#aaa5a2', '#adaaa8', '#b1aeac'], line: ['#d8cebc', '#e4dccd', '#ece6da'], side: '#7e7873', top: ['#cfc6b7', RO.chalk], old: ['#bab1a8', '#8d8783', '#9d9691'], fine: ['#bfbcb9', '#918e8f', '#a09d9d'], sectile: [RO.chalk, '#6f7078'], weed: ['#86a457', '#9ab56a'], fence: 'lattice', stone: RO.chalk, dark: RO.basalt },
  colosseum: { field: ['#dcc496', '#e0c99e', '#e4cfa7', '#e7d4b0', '#ead9b8'], line: ['#c2a068', '#b88f5b', '#a87c4c'], side: '#ae8d5c', top: ['#e9d6ae', '#f0e2c4'], old: ['#e8d2a5', '#c7a870', '#d6bb88'], fine: ['#f0e0bd', '#d3b683', '#dfc698'], sectile: ['#f1e4c8', '#c49a63'], weed: ['#93ad55', '#a8bf6a'], fence: 'cippi', stone: RO.honeyLight, dark: RO.honeyDark },
  castel: { field: ['#a9b27a', '#b0b683', '#bdbb92', '#c9c5a6', '#d1cdb3'], line: ['#8f9468', '#a8a48e', RO.chalk], side: '#84805f', top: ['#cdc9b4', RO.chalk], old: ['#bcc08e', '#959f66', '#a5ab76'], fine: ['#dbd8c6', '#b4b594', '#c3c2a6'], sectile: [RO.white, '#8d9a72'], weed: ['#86a457', '#97b562'], fence: 'hedge', stone: RO.chalk, dark: RO.peperino },
  circus: { field: ['#c99b6b', '#cfa274', '#d3a97d', '#d7b088', '#dab691'], line: ['#a87648', '#94633a', '#e2cda6'], side: '#94673f', top: ['#dcb98d', '#e4c9a2'], old: ['#d8ae80', '#b58657', '#c49668'], fine: ['#e0bf97', '#c39768', '#cfa679'], sectile: ['#e6d2ae', '#a5663f'], weed: ['#9aac55', '#aebf69'], fence: 'wood', stone: RO.timberLight, dark: RO.timberDark },
  peter: { field: ['#c2c0bb', '#c8c7c4', '#cdcdcb', '#d2d3d2', '#d7d8d8'], line: ['#a5a6a7', '#eeede8', '#f3f2ee'], side: '#8d8e90', top: ['#d9d8d4', '#e9e9e6'], old: ['#d0cec9', '#a9a8a6', '#bab9b6'], fine: ['#dededd', '#b9bcbf', '#c6c8ca'], sectile: ['#f0efeb', '#9aa6b0'], weed: ['#86a457', '#9ab56a'], fence: 'rail', stone: '#e6e4de', dark: '#a3a5a6' }
});
/* Oil lamp on a bronze stand: gives the light a street lamp would. */
function torch(k, x, z, h = 2.3, y = 0.1) {
  k.cyl(x, y, z, 0.12, 0.2, 0.3, 6, RO.chalkShade); k.cyl(x, y + 0.3, z, 0.05, 0.07, h - 0.3, 5, RO.bronzeDark); k.cyl(x, y + h, z, 0.27, 0.1, 0.2, 7, RO.bronze);
  k.lit(0.8, () => k.cyl(x, y + h + 0.18, z, 0, 0.15, 0.34, 5, '#ffc46b')); return k.mark(x, y + h + 0.3, z);
}
/* A standard as the legions carried it: cloth hanging from a crossbar, a bronze disc on top. */
function vexillum(k, x, y, z, h, color, o = {}) {
  const w = o.w || 0.85, c = o.cloth || 1; k.cyl(x, y, z, 0.05, 0.06, h, 5, RO.timberDark); k.cyl(x, y + h + 0.02, z - 0.04, 0.17, 0.17, 0.08, 8, RO.gilt, { rx: Math.PI / 2 });
  return k.at(x, y + h - 0.22, z, o.ry || 0, () => { k.box(0, 0, 0.05, w + 0.2, 0.07, 0.07, RO.bronze); const f = (px, py) => 0.004 + -py * 0.05; k.quad([-w / 2, -c, 0.08], [w / 2, -c, 0.08], [w / 2, 0, 0.08], [-w / 2, 0, 0.08], color, f); k.quad([-w / 2, -c - 0.12, 0.08], [w / 2, -c - 0.12, 0.08], [w / 2, -c, 0.08], [-w / 2, -c, 0.08], RO.giallo, f); });
}
function stoneBench(k, x, z, color = RO.chalk, ry = 0) { return k.at(x, 0.1, z, ry, () => { k.box(0, 0.32, 0, 1.5, 0.12, 0.5, color); for (const d of [-0.55, 0.55]) k.box(d, 0, 0, 0.18, 0.34, 0.42, RO.chalkShade); }); }
/* A clay jar with something green in it. */
function dolium(k, x, y, z, s = 1, leaf = RO.box) { return k.at(x, y, z, 0, () => { k.cyl(0, 0, 0, 0.3, 0.17, 0.28, 7, RO.tile); k.cyl(0, 0.28, 0, 0.2, 0.3, 0.16, 7, RO.tile); k.cyl(0, 0.42, 0, 0.26, 0.22, 0.07, 7, RO.tileDark); k.wave(0.015, () => k.ball(0, 0.78, 0, 0.36, leaf, { detail: 0 })); }, s); }
/* Shallow niches in a wall that faces +z, with somebody of stone in each. */
function niches(k, x0, x1, n, y, z, w, h, frame, back, figure) { for (let i = 0; i < n; i++) { const x = n === 1 ? (x0 + x1) / 2 : x0 + (x1 - x0) * i / (n - 1); k.arch(x, y, z, w + 0.3, h + 0.25, 0.2, w, h, frame, { seg: 4 }); k.box(x, y, z - 0.09, w, h, 0.06, back); if (figure) k.statue(x, y, z - 0.02, h * 0.5, figure, { base: false }); } }
/* Bronze shield hung on a wall. */
function shield(k, x, y, z, r, color = RO.bronze) { k.cyl(x, y, z, r, r, 0.08, 9, color, { rx: Math.PI / 2 }); k.ball(x, y, z + 0.08, r * 0.35, RO.gilt, { detail: 0 }); }
/* One calm paving colour, loose flagstones at odd angles, and inlaid bands that get richer with each stage. */
function plaza(k, id, s) {
  const p = PLOTS[id], T = TONES[p.tone || 'warm'], R = k.rand, at = (i) => plotOutline(p, i), field = T.field[s - 1], line = T.line[Math.max(0, s - 3)];
  k.ao = false; const j = k.jitter; k.jitter = 0;
  if (T.soft) {      // the paving of the town goes on, and from stage 3 a fine line of light follows the beds round it
    k.slab(at(0), 0.12, 0.12, T.soft, T.side); if (s >= 3) k.lit(0.2, () => bandOn(k, at(1.3), at(1.38), 0.128, line)); k.jitter = j; k.ao = true; return;
  }
  k.slab(at(0), 0.12, 0.12, T.top[s >= 4 ? 1 : 0], T.side); k.slab(at(0.32), 0.126, 0, field);
  const stones = s >= 3 ? T.fine : T.old;
  for (let i = 0; i < p.w * p.d * (T.star && s >= 3 ? 0 : s >= 3 ? 0.2 : 0.28); i++) {
    const x = (R() - 0.5) * p.w, z = (R() - 0.5) * p.d, r = 0.35 + R() * 0.5, n = 4 + Math.floor(R() * 3), a = R() * 6; if (!inPlot(p, x, z, r + (s >= 4 ? 2.2 : 0.6))) continue;
    const grassy = s === 1 && R() < 0.3, q = []; for (let m = 0; m < n; m++) { const u = a + m / n * 6.2832, l = r * (grassy ? 1.5 : 1) * (0.85 + R() * 0.3); q.push([x + Math.cos(u) * l * 1.25, z + Math.sin(u) * l]); }
    k.slab(q, grassy ? 0.136 : 0.131, 0, grassy ? T.weed[i % 2] : stones[Math.floor(R() * 3)]);
  }
  if (s >= 3) bandOn(k, at(0.85), at(1.08), 0.134, line);
  if (s >= 4) {
    const A = at(1.3), B = at(2.15); if (!T.plain) bandOn(k, at(2.3), at(2.44), 0.134, line);
    for (let i = 0; i < A.length && !T.plain; i++) { const m = (i + 1) % A.length, e = [(B[i][0] + B[m][0]) / 2, (B[i][1] + B[m][1]) / 2]; if (T.sectile) { k.quad([A[i][0], 0.134, A[i][1]], [A[m][0], 0.134, A[m][1]], [B[m][0], 0.134, B[m][1]], [B[i][0], 0.134, B[i][1]], T.sectile[i % 2]); continue; } if (Math.hypot(A[i][0] - A[m][0], A[i][1] - A[m][1]) < 0.25) continue; k.slab([A[i], A[m], e], 0.134, 0, T.tooth[s - 4]); }
  }
  k.jitter = j; k.ao = true;
}
/* Something that turns: windmill sails, a beacon. The game animates it, portraits draw it standing still. */
function spinner(k, out, x, y, z, ry, speed, fn) { if (out.spin) out.spin.push({ x, y, z, ry, speed, fn }); else k.at(x, y, z, ry, fn); }
/* A roof or base with sloping sides: w x d at the bottom, drawn in by inset at the top. */
function mansard(k, x, y, z, w, d, h, inset, color, top = color) {
  const W = w / 2, D = d / 2, U = W - inset, V = D - inset, A = [[-W, -D], [W, -D], [W, D], [-W, D]], B = [[-U, -V], [U, -V], [U, V], [-U, V]];
  return k.at(x, y, z, 0, () => { for (let i = 0; i < 4; i++) { const j = (i + 1) % 4; k.quad([A[i][0], 0, A[i][1]], [A[j][0], 0, A[j][1]], [B[j][0], h, B[j][1]], [B[i][0], h, B[i][1]], color); } k.slab(B, h, 0, top); });
}
/* Block letters, 5 cells high, centred on x and facing +z. */
const FONT = { C: '111 100 100 100 111', S: '111 100 111 001 111', D: '110 101 101 101 110', M: '10001 11011 10101 10001 10001', O: '111 101 101 101 111', U: '101 101 101 101 111', Q: '111 101 101 111 001', L: '100 100 100 100 111', A: '010 101 111 101 101', P: '111 101 111 100 100', F: '111 100 110 100 100', I: '1 1 1 1 1', N: '1001 1101 1011 1001 1001', R: '110 101 110 101 101', G: '111 100 101 101 111', E: '111 100 110 100 111', T: '111 010 010 010 010', Y: '101 101 010 010 010', X: '101 101 010 101 101', ' ': '0 0 0 0 0' };
function lettering(k, text, x, y, z, cell, color) {
  const rows = [...text].map((c) => FONT[c].split(' ')), total = rows.reduce((a, r) => a + r[0].length + 1, -1); let u = x - total * cell / 2;
  for (const r of rows) { r.forEach((bits, j) => { for (let i = 0; i < bits.length;) { if (bits[i] === '0') { i++; continue; } let n = 1; while (bits[i + n] === '1') n++; k.box(u + (i + n / 2) * cell, y + (4 - j) * cell, z, n * cell, cell, cell * 0.8, color); i += n; } }); u += (r[0].length + 1) * cell; }
}
/* A four-sided pyramid with its sides square to the plot. */
function pyramid(k, x, y, z, w, h, color, o = {}) { const r = w * Math.SQRT1_2; return k.cyl(x, y, z, o.top ? o.top * Math.SQRT1_2 : 0, r, h, 4, color, { ry: Math.PI / 4 }); }

/* ---------- 1 Trevi Fountain, 16 x 13: a nymphaeum of pale stone, moss and turquoise mosaic ---------- */
function buildTrevi(k, s, out) {
  plaza(k, 'trevi', s);
  const stone = s >= 4 ? RO.chalk : s >= 3 ? '#ded6c6' : RO.chalkShade, dark = RO.chalkDark, H = [0, 2, 3.4, 5, 6, 6.6][s], W = [0, 7, 9, 11.5, 13, 14][s];
  out.h = H + (s >= 4 ? 3.4 : 1.6);
  if (s === 1) {
    pool(k, 0, 0.6, 2.6, 2.6, 0, Math.PI * 2, 0.42, 12); rim(k, arcPts(0, 0.6, 2.75, 2.75, 0, Math.PI * 2, 12), 0.1, 0.5, 0.42, stone);
    k.ball(0, 0.5, 0.6, 0.8, RO.peperino, { sy: 0.8 }); k.ball(0.5, 0.4, 0.9, 0.5, RO.moss); k.ball(-0.2, 1.1, 0.5, 0.45, stone);
    [[-3, 1.6], [-2, 2.1], [-1, 1.2], [0, 0.7], [1, 1.5], [2, 0.5], [3, 1.1]].forEach(([x, h]) => { k.box(x, 0.1, -3.8, 1.02, h, 0.9, k.rand() < 0.5 ? stone : dark); if (h > 1.4) k.box(x, h + 0.08, -3.8, 0.9, 0.1, 0.8, RO.moss); });
    k.column(-4.6, 0.1, -3.4, 0.3, 1.5, stone); k.rubble(3.6, -2.6, 1.8, 9, stone); k.bush(-5.8, -3.6, 1.2); k.bush(5.4, -4, 1.4); k.tree(6.2, -2, 1);
    out.jets.push([0, 1.3, 0.6, 0, 0, 1.1, 5]);
    return;
  }
  const rx = [0, 0, 4.4, 5.6, 6.2, 6.5][s], rz = [0, 0, 3.9, 4.5, 4.8, 5][s], cz = -2.5;
  pool(k, 0, cz, rx, rz, 0, Math.PI, 0.45, 16, 5);
  rim(k, arcPts(0, cz, rx + 0.15, rz + 0.15, 0, Math.PI, 16), 0.1, 0.55, 0.5, stone);
  if (s >= 4) rim(k, arcPts(0, cz, rx + 0.15, rz + 0.15, 0, Math.PI, 16), 0.65, 0.1, 0.7, RO.chalkShade);
  k.box(0, 0, -4.3, W + 0.3, 0.9, 2.5, dark);
  /* the wall the aqueduct ends in: one great niche, small ones with nymphs beside it */
  const mosaic = s >= 5 ? RO.turquoise : s >= 4 ? '#79a9a4' : '#8d8a7e', sw = (W - 4.4) / 2, wall = s >= 4 ? '#ddd3c0' : s >= 3 ? '#cfc4ae' : '#beb29c';
  k.arch(0, 0.9, -3.9, 4.4, H - 0.9, 1.5, 2.6, Math.min(H - 1.5, 4.4), stone, { back: mosaic });
  for (const d of [-1, 1]) {
    const x = d * (2.2 + sw / 2);
    k.box(x, 0.9, -4.2, sw, H - 0.9, 1.5, wall);
    if (s === 2) { niches(k, x, x, 1, 1.35, -3.4, 0.8, 1.4, stone, RO.shadow); k.box(x, 0.9, -3.4, sw, 0.22, 0.2, stone); k.box(x + 0.3, H, -4.1, sw * 0.5, 0.12, 1.3, RO.moss); }
    if (s >= 3) {
      niches(k, x - sw * 0.24, x + sw * 0.24, 2, 1.4, -3.38, 0.72, 1.6, stone, mosaic, s >= 4 ? RO.white : null);
      const y = H - 1.55; k.box(x, y - 0.42, -3.42, sw, 0.16, 0.2, stone); k.box(x, y, -3.42, sw * 0.82, 0.86, 0.1, stone); for (let i = 0; i < 5; i++) k.box(x + (i - 2) * sw * 0.15, y + 0.12, -3.36, 0.2, 0.5 + (i % 2) * 0.1, 0.08, s >= 5 ? RO.white : RO.chalkShade);
    }
  }
  const cols = s === 2 ? [2.3] : s === 3 ? [1.85, 2.9] : [1.85, 2.9, W / 2 - 0.35], shaft = s >= 5 ? '#b9c4b4' /* cipollino */ : s >= 4 ? '#c9cbbf' : stone;
  for (const c of cols) for (const d of [-1, 1]) k.column(d * c, 0.9, -3.0, 0.25, H - 0.9, shaft, { cap: RO.white });
  k.box(0, H, -3.95, W + 0.5, 0.34, 2.3, stone); if (s >= 3) k.box(0, H + 0.34, -4, W + 0.2, 0.16, 2, RO.chalkShade);
  if (s === 2) { k.box(-2.6, H + 0.3, -4, 1.6, 0.6, 1.2, stone); k.rubble(4.9, -2.2, 1, 5, stone); k.tree(6.6, -3.6, 1); k.bush(-6.3, -4, 1.4); }
  if (s === 3) { k.gable(0, H + 0.5, -4, 5, 1.1, 1.8, stone); }
  if (s >= 4) {
    k.box(0, H + 0.5, -4.1, 5.2, 1.5, 1.4, stone); k.box(0, H + 0.72, -3.4, 4.2, 1, 0.12, RO.chalkShade); k.ao = false; lettering(k, 'AQUA', 0, H + 0.98, -3.32, 0.11, RO.bronzeDark); k.ao = true; k.gable(0, H + 2, -4.05, 5.6, 1.1, 1.7, stone); k.gable(0, H + 2.14, -3.98, 4, 0.75, 1.7, mosaic);
    for (const d of [-1, 1]) { k.box(d * (W / 4 + 1.3), H + 0.5, -4.3, W / 2 - 2.6, 0.5, 1.2, wall); for (const c of [2.9, W / 2 - 0.35]) k.statue(d * c, H + 0.5, -3.4, 0.85, RO.white, { pose: c > 3 ? 'raise' : null, baseColor: RO.chalkShade }); }
    k.statue(0, H + 3.05, -3.9, 0.62, s >= 5 ? RO.bronze : RO.white, { base: false, staff: RO.bronzeDark });
    torch(k, -7.1, 1.2); torch(k, 7.1, 1.2);
  }
  /* rocks grown over with moss, cascades, statues */
  const rocks = [0, 0, 6, 13, 19, 22][s];
  for (let i = 0; i < rocks; i++) { const t = i / (rocks - 1) * 2 - 1, r = 0.45 + k.rand() * 0.45; k.ball(t * rx * 0.86, 0.45 + (1 - Math.abs(t)) * 0.45, -2.5 + k.rand() * 0.7, r, i % 4 === 1 ? RO.moss : i % 3 ? '#bdb5a4' : RO.peperino, { detail: 0, ry: k.rand() * 6, sy: 0.85 }); }
  if (s >= 3) {
    for (const [y, r, z] of [[1.75, 1.15, -2.6], [1.15, 1.9, -2.4]]) { k.box(0, 0.3, z - 0.2, r * 2, y - 0.35, 1.2, RO.peperino); pool(k, 0, z, r, r * 0.75, 0, Math.PI, y, 8, 2); rim(k, arcPts(0, z, r, r * 0.75, 0, Math.PI, 8), y - 0.28, 0.32, 0.2, stone); }
    k.lit(0.3, () => k.wave(0.012, () => { for (const [x, y, z, w, h] of [[0, 1.2, -1.72, 1.1, 0.6], [-0.9, 0.4, -1.05, 0.6, 0.75], [0.9, 0.4, -1.05, 0.6, 0.75], [0, 0.4, -0.96, 0.8, 0.75]]) k.box(x, y, z, w, h, 0.07, C.waterLight, { rx: -0.12 }); }));
    k.statue(0, 1.7, -2.75, s >= 4 ? 1.35 : 1.1, RO.white, { base: false, staff: RO.bronze });
  }
  if (s >= 4) for (const d of [-1, 1]) k.horse(d * 2.1, 0.75, -1.5, 0.9, RO.white, { rear: 1, ry: d * 0.6, mane: s >= 5 ? RO.patina : RO.chalkShade });
  const J = { 2: [[0, 1.5, -2.6, 0, 1.2, 0.6, 6]], 3: [[-2.6, 1, -2, 0, 1.1, 1, 5], [2.6, 1, -2, 0, 1.1, 1, 5]] }[s] || [[-3.4, 1, -2, 0.3, 1.1, 1.2, 5], [3.4, 1, -2, -0.3, 1.1, 1.2, 5], [-1.4, 1.4, -1.9, -0.3, 1.1, 1.1, 5], [1.4, 1.4, -1.9, 0.3, 1.1, 1.1, 5]];
  out.jets.push(...J);
  if (s >= 5) {
    out.jets.push([-4.6, 0.5, -0.6, 0, 0, 2.2, 6], [4.6, 0.5, -0.6, 0, 0, 2.2, 6]);
    for (const d of [-1, 1]) { shield(k, d * 2.38, H - 0.72, -3.1, 0.3, RO.patina); }
    k.lit(0.4, () => { for (let i = 0; i < 26; i++) { const a = k.rand() * Math.PI, r = 0.45 + k.rand() * 0.5; k.cyl(Math.cos(a) * rx * r, 0.5, cz + Math.sin(a) * rz * r, 0.08, 0.08, 0.03, 6, i % 3 ? RO.bronze : '#d8d6cf'); } });
  }
}

/* ---------- 2 Spanish Steps, 18 x 17: rose plaster and brick terraces, green with the gardens that were on this hill in antiquity ---------- */
const STEPS_H = [0, 1.5, 2.3, 3, 3.4, 3.6], STEPS_W = [0, 3, 5, 7.4, 8.4, 9];
function stepsY(s, z) { const t = Math.min(1, Math.max(0, (3.6 - z) / 7.2)); return Math.round(t * 14) / 14 * STEPS_H[s]; }
function buildSteps(k, s, out) {
  plaza(k, 'steps', s);
  const T = STEPS_H[s], W = STEPS_W[s], n = [0, 7, 11, 14, 16, 18][s], z0 = 3.6, z1 = -3.6, dz = (z0 - z1) / n, HW = 8.4;
  const stone = s >= 4 ? '#f0e7d6' : s >= 2 ? '#e2d6c0' : '#cfc0a6', worn = s >= 4 ? '#dccfb8' : '#c4b397', wall = s >= 4 ? '#c1785a' : s >= 3 ? '#b87256' : '#a96f55';
  out.h = T + [0, 4.4, 6, 8, 9.4, 10][s];
  /* hill behind and beside the stairs */
  k.box(0, 0.1, -5.9, HW * 2, T, 4.8, s >= 2 ? wall : C.dirt); k.box(0, T + 0.06, -5.9, HW * 2 + 0.2, 0.1, 5, s >= 3 ? '#d9b79c' : C.grass);
  for (const d of [-1, 1]) for (let i = 0; i < 3; i++) {
    const w = HW - W / 2 - 0.1, h = T * (0.3 + i * 0.28), z = 2 - i * 2.3, x = d * (W / 2 + 0.1 + w / 2);
    k.box(x, 0.1, z, w, h, 2.4, s >= 2 ? wall : C.dirt, s >= 2 ? {} : { taper: 0.94 }); k.box(x, 0.1 + h, z, w - (s >= 3 ? 0.3 : 0), 0.1, s >= 3 ? 2.1 : 2.35, '#86ab52');
    if (s >= 3) { k.box(x, 0.1 + h - 0.12, z + 1.2, w + 0.1, 0.22, 0.2, stone); if (h > 1.3) for (const e of [-0.28, 0.28]) k.box(x + e * w, 0.1 + h - 1, z + 1.2, w * 0.3, 0.7, 0.06, RO.brickDark); }
    if (s === 1) k.bush(x + (k.rand() - .5) * 2, z, 1, h + 0.1);
    else if (s < 4) (i % 2 ? k.tree(x, z, 0.75, h + 0.1) : k.bush(x, z, 1.1, h + 0.1));
    else {
      /* clipped box, azaleas between it, and a vine over the middle terrace */
      k.box(x, h + 0.2, z + 0.85, w - 0.6, 0.34, 0.3, RO.box); k.wave(0.02, () => { for (let q = 0; q < 8; q++) k.ball(x + (q / 7 - 0.5) * (w - 0.9), h + 0.36, z + (k.rand() - .5) * 0.7, 0.28, q % 3 ? ['#c9607f', '#d98a9d', '#b84a6c'][(q + i) % 3] : RO.box, { detail: 0 }); });
      if (i === 1) k.cypress(x + d * 0.9, z - 0.8, 0.8, h + 0.1);
      if (i === 2 && s >= 5) { for (const e of [-1, 1]) for (const q of [-0.8, 0.5]) k.cyl(x + e * (w / 2 - 0.5), h + 0.15, z + q, 0.08, 0.1, 1.5, 6, stone); for (let q = 0; q < 5; q++) k.box(x + (q / 4 - 0.5) * (w - 0.9), h + 1.65, z - 0.15, 0.1, 0.1, 1.8, RO.timber); k.wave(0.02, () => { for (let q = 0; q < 5; q++) k.ball(x + (q / 4 - 0.5) * (w - 1), h + 1.8, z - 0.15 + (q % 2 - 0.5) * 0.6, 0.42, q % 2 ? RO.box : '#7da552', { detail: 0, sy: 0.55 }); }); }
    }
  }
  /* flights: one straight run early, then a split upper flight round a terrace wall */
  for (let i = 0; i < n; i++) {
    const h = T * (i + 1) / n, z = z0 - dz * (i + 0.5), up = i / n > 0.5, c = i % 2 ? stone : worn;
    if (s >= 3 && up) { for (const d of [-1, 1]) k.box(d * W * 0.33, 0.1, z, W * 0.34, h, dz + 0.02, c); }
    else k.box(0, 0.1, z, W + (s >= 3 ? (1 - i / n * 2) * 1.5 : 0), h, dz + 0.02, c);
  }
  if (s >= 3) {
    const zc = z0 - (z0 - z1) * 0.52; k.box(0, 0.1, (zc + z1) / 2, W * 0.32, T, zc - z1, wall); k.rail(-W * 0.15, zc - 0.1, W * 0.15, zc - 0.1, T + 0.1, 0.45, stone, { gap: 0.45 });
    for (const d of [-1, 1]) { k.rail(d * (W / 2 + 0.2), -3.7, d * (HW - 0.2), -3.7, T + 0.1, 0.5, stone, { gap: 0.6 }); k.box(d * (W / 2 + 0.1), 0.1, 3.4, 0.7, 1.2, 0.7, stone); k.ball(d * (W / 2 + 0.1), 1.55, 3.4, 0.32, worn); }
    obelisk(k, 0, T + 0.1, -4.6, [0, 0, 0, 2.2, 2.6, 2.8][s], '#b9806c', s >= 5 ? RO.bronze : null);
  } else for (const d of [-1, 1]) k.box(d * (W / 2 + 0.05), 0.1, 3.3, 0.4, 0.7, 0.5, stone);
  /* church of Trinita dei Monti */
  const y = T + 0.12, cz = -6.7;
  if (s === 1) { k.box(0, y, cz, 2.8, 2, 2.4, '#c79a7c'); k.gable(0, y + 2, cz, 3.2, 1, 2.7, RO.tileDark); k.box(0, y, cz + 1.2, 0.7, 1.2, 0.1, RO.shadow); cross(k, 0, y + 3, cz + 1.1, 0.7, RO.timberDark); k.cypress(-5, -6, 1.1, T); k.cypress(5.6, -6.6, 0.9, T); return; }
  const cw = [0, 0, 3.8, 5.2, 5.8, 6][s], ch = [0, 0, 2.8, 3.6, 4.2, 4.4][s], face = s >= 4 ? '#dfa988' : '#d3a083';
  k.box(0, y, cz, cw, ch, 3, face); k.gable(0, y + ch, cz - 0.2, cw + 0.4, 1.2, 3, RO.tile); k.box(0, y + ch - 0.05, cz + 1.5, cw + 0.2, 0.28, 0.3, stone);
  k.arch(0, y, cz + 1.55, 1.7, 2.1, 0.3, 1, 1.7, stone, { back: RO.timberDark });
  if (s === 2) { k.box(1.6, y, cz - 0.4, 1.2, 4.4, 1.2, face); k.cyl(1.6, y + 4.4, cz - 0.4, 0, 1, 1, 4, RO.tile, { ry: Math.PI / 4 }); k.box(1.6, y + 3.2, cz + 0.2, 0.5, 0.8, 0.1, RO.shadow); niches(k, -1.2, -1.2, 1, y + 1.2, cz + 1.56, 0.5, 0.9, stone, RO.shadow); }
  else {
    for (const d of [-1, 1]) {
      const x = d * (cw / 2 - 0.1), th = ch + (s >= 4 ? 1.6 : 1.2);
      k.box(x, y, cz + 0.8, 1.5, th, 1.5, face); k.box(x, y + th, cz + 0.8, 1.8, 0.22, 1.8, stone);
      k.arch(x, y + ch + 0.05, cz + 1.56, 1.1, th - ch - 0.1, 0.12, 0.6, th - ch - 0.3, stone, { back: RO.shadow });
      k.cyl(x, y + th + 0.2, cz + 0.8, 0.7, 0.7, 0.45, 8, face); k.dome(x, y + th + 0.65, cz + 0.8, 0.8, 0.9, 8, RO.peperino); cross(k, x, y + th + 1.5, cz + 0.8, 0.7, RO.bronzeDark);
      for (const e of [-0.65, 0.65]) k.box(x + e, y, cz + 1.56, 0.2, th, 0.14, stone);
      niches(k, x, x, 1, y + 1.2, cz + 1.6, 0.56, 1.3, stone, s >= 5 ? RO.brickDark : RO.shadow, s >= 5 ? RO.white : null);
    }
    k.arch(0, y + ch - 1.3, cz + 1.52, 1.3, 1.05, 0.14, 0.9, 0.9, stone, { back: RO.shadow });
  }
  if (s === 3 || s === 2) { k.umbrellaPine(-6.6, -6.4, 0.95, T); k.umbrellaPine(6.6, -6.6, 1.05, T); }
  if (s >= 4) {
    k.umbrellaPine(-7, -7, 1, T); k.umbrellaPine(7.1, -7, 1.1, T);
    for (const d of [-1, 1]) for (let i = 0; i < 6; i++) { const z = 3 - i * 1.15; dolium(k, d * (W / 2 - 0.15 + (s >= 3 && i < 3 ? 0.35 : 0)), stepsY(s, z) + 0.12, z, 0.75, i % 2 ? RO.box : '#c9607f'); }
    /* Fontana della Barcaccia */
    pool(k, 0, 6, 1.9, 1.05, 0, Math.PI * 2, 0.38, 12, 3); rim(k, arcPts(0, 6, 2, 1.15, 0, Math.PI * 2, 14), 0.1, 0.42, 0.24, stone); k.cyl(0, 0.1, 6, 0.3, 0.45, 0.9, 8, stone); for (const d of [-1, 1]) k.box(d * 1.95, 0.2, 6, 0.3, 0.75, 0.5, worn, { rz: d * -0.35 });
    out.jets.push([0, 1, 6, 0, 0, 0.9, 5]);
    torch(k, -8.2, 5); torch(k, 8.2, 5);
  }
  if (s >= 5) for (const d of [-1, 1]) k.statue(d * (W / 2 + 0.9), T + 0.1, -4.4, 1, RO.white, { pose: 'raise' });
}

/* ---------- 3 Pantheon, 15 x 18: red brick, grey and pink granite, roofs of bronze tiles ---------- */
function buildPantheon(k, s, out) {
  plaza(k, 'pantheon', s);
  const R = [0, 4.6, 4.9, 5.3, 5.5, 5.7][s], H = [0, 3, 3.8, 4.5, 4.9, 5.1][s], cz = -2.9, stone = s >= 4 ? RO.white : '#e2d6c0', brick = s >= 4 ? '#bf7050' : RO.brick;
  out.h = [0, 4, 6, 9.4, 10.4, 11.4][s];
  if (s === 1) {
    k.cyl(0, 0.05, cz, R - 0.3, R - 0.3, 0.14, 16, C.grass); k.box(0, 0.1, 3.4, 9, 0.35, 4, '#b7a68a');
    ringDo(16, R, R, (x, z, ry, i) => { const front = Math.sin(i / 16 * Math.PI * 2) > 0.5; if (front || i === 14) return; k.box(x, 0.1, z, 1.9, [2.4, 1, 3, 1.6, 2, .7, 2.6, 3, 3.1, 2.8, 2.2, 1.2, 2.7, 3, 2, 1.4][i], 0.8, i % 2 ? RO.brick : RO.brickDark, { ry }); }, 0, cz);
    [[-3.6, 3.4], [-1.2, 1.5], [1.2, 2.7], [3.6, 0.9]].forEach(([x, h]) => k.column(x, 0.45, 4.6, 0.36, h, RO.granite, { cap: '#d9ccb4' }));
    k.cyl(1.9, 0.5, 6.6, 0.34, 0.34, 1.8, 8, RO.granite, { rz: Math.PI / 2, ry: 0.4 }); k.rubble(-2, 6, 2, 8, RO.brickLight); k.bush(-6, -2, 1.5); k.bush(0.5, cz, 1.6); k.tree(5.8, 2, 1.1); k.tree(-6.4, 5, 0.9);
    return;
  }
  /* rotunda: brick with relieving arches */
  k.cyl(0, 0.1, cz, R + 0.25, R + 0.35, 0.5, 20, stone); k.cyl(0, 0.1, cz, R, R, H, 20, brick);
  for (const y of s >= 3 ? [0.36, 0.68, 1] : [0.5, 1]) k.cyl(0, H * y - 0.15, cz, R + 0.22, R + 0.12, 0.24, 20, y === 1 ? stone : '#d9c6a6');
  if (s >= 3) ringDo(18, R + 0.02, R + 0.02, (x, z, ry, i, a) => { if (Math.sin(a) > 0.75) return; k.arch(x, H * 0.4, z, 1.5, 1.1, 0.16, 1.1, 0.95, RO.brickDark, { ry, seg: 4 }); if (i % 2) k.lit(k.inner, () => k.box(x, H * 0.4 + 0.05, z, 0.42, 0.62, 0.18, RO.shadow, { ry })); }, 0, cz);
  if (s === 2) { k.cyl(0, H + 0.1, cz, 1.2, R + 0.3, 1.3, 16, RO.tileDark); k.cyl(0, H + 1.4, cz, 1.2, 1.2, 0.1, 16, RO.shadow); }
  else {
    const dc = s >= 5 ? '#c08d3f' : s >= 4 ? '#8f7a5a' : '#b5aea1', rc = s >= 5 ? '#a37431' : s >= 4 ? '#7a674b' : '#9b9488';
    for (let i = 0; i < 4; i++) k.cyl(0, H + i * 0.32, cz, R * (0.97 - i * 0.075), R * (1 - i * 0.07), 0.34, 20, i % 2 ? rc : dc);
    k.dome(0, H + 1.1, cz, R * 0.76, R * 0.46, 20, dc, { cut: 0.3, rings: 5 }); k.torus(0, H + 1.1 + R * 0.44, cz, R * 0.235, 0.16, 16, s >= 4 ? RO.bronzeDark : RO.peperino);
    if (s >= 4) domeRibs(k, 0, H + 1.1, cz, R * 0.765, R * 0.46, 14, rc, 0.12, 4);
  }
  /* portico */
  const pw = s >= 3 ? 10.6 : 9, n = s >= 3 ? 8 : 6, ph = [0, 0, 3.4, 4, 4.3, 4.5][s], zf = 5;
  for (let i = 0; i < 3; i++) k.box(0, 0.1, 3.8 + i * 0.15, pw + 0.6 - i * 0.2, 0.15 * (3 - i), 3.6 + i * 0.35, i % 2 ? '#cbbb9d' : stone);
  k.box(0, 0.1, 2, pw - 0.4, ph + 0.7, 1.6, brick); k.arch(0, 0.5, 2.85, 2.6, ph - 0.2, 0.2, 1.7, ph - 1, stone, { back: s >= 4 ? RO.bronze : RO.timberDark });
  if (s >= 4) for (const d of [-1, 1]) niches(k, d * 3.3, d * 3.3, 1, 0.9, 2.9, 1.3, 2.6, stone, RO.porphyry, RO.white);
  for (let i = 0; i < n; i++) { const x = -pw / 2 + 0.6 + (pw - 1.2) * i / (n - 1); k.column(x, 0.5, zf, 0.3, ph, s >= 4 && (i === 0 || i === n - 1) ? RO.pink : RO.granite, { cap: stone }); if (s >= 4 && (i % 2 === 0 || i === n - 1)) k.column(x, 0.5, zf - 1.3, 0.28, ph, RO.pink, { cap: stone }); }
  k.box(0, 0.5 + ph, 3.6, pw + 0.3, 0.6, 3.6, stone); if (s >= 4) { k.box(0, 0.52 + ph, zf + 0.36, pw + 0.3, 0.57, 0.66, stone); k.ao = false; lettering(k, 'M AGRIPPA L F COS', 0, 0.6 + ph, zf + 0.7, 0.085, RO.bronzeDark); k.ao = true; }
  if (s === 2) { k.box(-3, 1.1 + ph, zf, 2.4, 0.5, 0.8, stone); k.tree(-6.4, 6.6, 0.9); k.tree(6.5, 6, 1.1); k.rubble(6, 3, 0.9, 4, RO.brickLight); }
  else {
    k.gable(0, 1.1 + ph, 3.5, pw + 0.8, 1.9, 4, s >= 5 ? '#a37431' : s >= 4 ? '#7a674b' : RO.tileDark); k.gable(0, 1.1 + ph, zf + 0.5, pw + 0.9, 1.95, 0.35, stone); k.gable(0, 1.28 + ph, zf + 0.6, pw - 1, 1.45, 0.25, s >= 4 ? '#d8c9ae' : '#cfc0a4');
    if (s >= 4) { k.torus(0, 1.85 + ph, zf + 0.76, 0.42, 0.09, 10, RO.bronze, { rx: Math.PI / 2 }); k.ball(0, 1.85 + ph, zf + 0.74, 0.2, RO.bronze, { detail: 0 }); for (const d of [-1, 1]) k.box(d * 0.78, 1.8 + ph, zf + 0.76, 0.72, 0.2, 0.06, RO.bronze, { rz: d * -0.28 }); /* the eagle of Jupiter */
      for (const d of [-1, 1]) { k.statue(d * 6.5, 0.1, 6.2, 1.1, s >= 5 ? RO.bronze : RO.white, { staff: s >= 5 ? RO.bronzeDark : null }); torch(k, d * 6.4, 7.8); k.cypress(d * 6.6, 3.2, 0.95); } }
    else { k.cypress(-6.6, 4, 1); k.cypress(6.6, 4, 1); stoneBench(k, -5.6, 7.6); stoneBench(k, 5.6, 7.6); }
  }
  if (s >= 5) {
    for (const x of [-pw / 2, 0, pw / 2]) k.statue(x, (x ? 1.2 : 3) + ph, zf + 0.2, 0.85, RO.bronze, { base: false, pose: 'raise', wings: x ? null : RO.gilt });
    /* garlands of laurel between the columns */
    for (let i = 0; i < n - 1; i++) { const a = -pw / 2 + 0.6 + (pw - 1.2) * i / (n - 1), w = (pw - 1.2) / (n - 1); for (const [p, q, u, v] of [[0.2, 0, 0.5, -0.32], [0.5, -0.32, 0.8, 0]]) k.beam([a + w * p, ph - 0.15 + q, zf + 0.3], [a + w * u, ph - 0.15 + v, zf + 0.3], 0.15, RO.box); }
    brazier(k, -3.6, 7.6, out, 0.1, RO.bronze); brazier(k, 3.6, 7.6, out, 0.1, RO.bronze);
    k.lit(0.9, () => k.cyl(0, H + 1.5, cz, 1, 1, 0.05, 12, '#fff3bd'));
  }
}

/* ---------- 4 Roman Forum, 21 x 15: marble painted red and blue, on black basalt ---------- */
function buildForum(k, s, out) {
  plaza(k, 'forum', s);
  const old = '#d3c8b4', stone = s >= 4 ? RO.chalk : s >= 2 ? '#ddd3c1' : old, trim = s >= 5 ? RO.blue : s >= 4 ? RO.red : RO.chalkShade; out.h = [0, 4.6, 6, 7.6, 8.4, 10.6][s];
  /* Temple of Saturn */
  k.at(-5, 0, -2, 0, () => {
    const bh = [0, 0.5, 1, 1.3, 1.5, 1.6][s], w = 8, d = 8.4, ch = [0, 3, 3.4, 3.6, 3.9, 4][s];
    k.box(0, 0.1, 0, w, bh, d, s >= 3 ? stone : RO.tufa); k.box(0, 0.1 + bh, 0, w + 0.2, 0.14, d + 0.2, stone);
    const ns = Math.round(bh / 0.25); for (let i = 0; i < ns; i++) k.box(0, 0.1, d / 2 + 0.2 + i * 0.35, w * 0.7, bh * (ns - i) / (ns + 1), 0.36, i % 2 ? stone : old);
    const y = bh + 0.24, X = [-3.2, -1.07, 1.07, 3.2], Z = [3.6, 1.4, -0.8, -3];
    if (s === 1) {
      const g = { cap: old }; k.column(-3.2, y, 3.6, 0.36, 3, RO.granite, g); k.column(-1.07, y, 3.6, 0.36, 3, RO.pink, g); k.box(-2.1, y + 3, 3.6, 3.2, 0.5, 0.8, old); k.column(1.07, y, 3.6, 0.36, 1.3, RO.granite, g); k.column(3.2, y, 3.6, 0.36, 0.7, RO.pink, g); k.column(-3.2, y, 1.4, 0.36, 1.8, RO.pink, g); k.column(3.2, y, -3, 0.36, 2.2, RO.granite, g);
      k.rubble(0, -0.5, 2.6, 9, old); k.bush(1.4, -2.2, 1.2, y); return;
    }
    if (s === 2) {
      const g = { cap: stone }; X.forEach((x, i) => k.column(x, y, 3.6, 0.36, ch, i % 2 ? RO.pink : RO.granite, g)); k.column(-3.2, y, 1.4, 0.36, ch, RO.pink, g); k.column(3.2, y, 1.4, 0.36, ch, RO.granite, g); k.column(-3.2, y, -0.8, 0.36, 1.6, RO.granite, g); k.column(3.2, y, -3, 0.36, 0.9, RO.granite, g);
      k.box(0, y + ch, 3.6, 7.4, 0.55, 0.9, stone); k.box(-3.2, y + ch, 2.4, 0.9, 0.55, 2.6, stone); k.box(3.2, y + ch, 2.4, 0.9, 0.55, 2.6, stone); k.box(-1.6, y + ch + 0.55, 3.6, 3, 0.5, 0.7, old); k.rubble(0, -1.6, 2.2, 7, old); return;
    }
    const col = (x, z) => { k.column(x, y, z, 0.36, ch, s >= 5 ? RO.chalk : RO.granite, { cap: s >= 5 ? RO.giallo : stone }); if (s >= 5) k.cyl(x, y + 0.24, z, 0.37, 0.385, ch * 0.3, 8, RO.red); };   // the lower third painted, as in Pompeii
    for (const x of X) col(x, 3.6); for (const z of Z.slice(1)) for (const x of [-3.2, 3.2]) col(x, z);
    k.box(0, y, -0.9, 4.6, ch, 5, s >= 4 ? RO.red : '#b8715a'); k.box(0, y, 1.6, 1.9, ch * 0.78, 0.1, stone); k.box(0, y, 1.66, 1.5, ch * 0.72, 0.12, s >= 4 ? RO.bronze : RO.timberDark); if (s >= 4) k.box(0, y, -0.9, 4.7, 0.7, 5.1, '#5e2a2c');
    k.box(0, y + ch, 0.2, 7.8, 0.6, 8, stone); if (s >= 4) { k.box(0, y + ch + 0.16, 4.22, 7.6, 0.3, 0.08, trim); for (let i = 0; i < 9; i++) k.box(-3.4 + i * 0.85, y + ch + 0.16, 4.27, 0.2, 0.3, 0.08, stone); }
    k.gable(0, y + ch + 0.6, 0.1, 8.5, 1.9, 8.2, RO.tile); k.gable(0, y + ch + 0.6, 4.1, 8.6, 1.95, 0.35, stone); k.gable(0, y + ch + 0.78, 4.2, 6.8, 1.4, 0.28, s >= 4 ? RO.blue : RO.chalkShade);
    if (s >= 4) { for (const [x, h] of [[-1.5, 0.45], [-0.75, 0.6], [0, 0.8], [0.75, 0.6], [1.5, 0.45]]) k.statue(x, y + ch + 0.8, 4.3, h * 0.72, s >= 5 ? RO.gilt : RO.white, { base: false }); for (const x of [-4, 0, 4]) k.statue(x, y + ch + (x ? 0.7 : 2.5), 4, s >= 5 ? 0.85 : 0.65, s >= 5 ? RO.bronze : RO.white, { base: false, pose: 'raise' }); for (let i = 0; i < 8; i++) for (const e of [-1, 1]) k.box(e * 4.2, y + ch + 0.6, -3.6 + i * 0.95, 0.12, 0.3, 0.26, RO.giallo); }
  });
  /* Triumphal arch */
  k.at(5.6, 0, -4.4, 0, () => {
    if (s === 1) { k.box(-2, 0.1, 0, 1.3, 2.4, 1.6, old); k.box(2, 0.1, 0, 1.3, 1.1, 1.6, RO.chalkShade); k.rubble(0.5, 1.4, 1.8, 8, old); k.bush(3.4, 0.4, 1.1); return; }
    const w = s >= 4 ? 6.6 : 4.6, h = [0, 0, 3.6, 4.4, 4.8, 5][s];
    if (s === 2) { k.arch(0, 0.1, 0, w, h, 1.7, 2, 2.8, stone); k.box(-1.4, h + 0.1, 0, 1.6, 0.6, 1.4, old); k.rubble(2.8, 1.5, 1, 5, old); return; }
    if (s === 3) k.arch(0, 0.1, 0, w, h, 1.9, 2.2, 3.3, stone);
    else { k.arch(0, 0.1, 0, 2.9, h, 1.9, 2, 3.5, stone); for (const d of [-1, 1]) { k.arch(d * 2.37, 0.1, 0, 1.86, h, 1.9, 1, 2.2, stone); k.box(d * 2.37, 2.7, 0.97, 1.5, 1.4, 0.08, s >= 5 ? '#8a4036' : RO.chalkShade); for (let i = 0; i < 4; i++) for (const y of [2.8, 3.45]) k.box(d * 2.37 - 0.5 + i * 0.33, y, 1.02, 0.16, 0.42, 0.08, RO.white); } }
    for (const x of s >= 4 ? [-3.2, -1.4, 1.4, 3.2] : [-2, 2]) k.column(x, 0.1, 1.15, 0.2, h - 0.1, s >= 4 ? RO.giallo : stone, { cap: stone });
    k.box(0, h + 0.1, 0, w + 0.5, 0.35, 2.7, stone); k.box(0, h + 0.45, 0, w - 0.1, 1.2, 1.8, stone); k.box(0, h + 0.65, 0.92, w - 1.2, 0.75, 0.08, RO.chalkShade); if (s >= 4) { k.ao = false; lettering(k, 'SENATUS', 0, h + 0.82, 0.98, 0.085, RO.bronzeDark); k.ao = true; } k.box(0, h + 1.65, 0, w + 0.2, 0.2, 2.1, stone);
    if (s >= 5) { for (const x of [-0.95, -0.32, 0.32, 0.95]) k.horse(x, h + 1.85, 0.5, 0.75, RO.bronze, { mane: RO.bronzeDark }); k.box(0, h + 2.1, -0.75, 1, 0.8, 0.8, RO.gilt); k.statue(0, h + 2.4, -0.75, 0.8, RO.bronze, { base: false, pose: 'raise' }); for (const d of [-1, 1]) k.statue(d * 2.7, h + 1.85, 0.2, 0.7, RO.bronze, { base: false }); }
  });
  /* Temple of Vesta */
  if (s <= 2) { [[3.4, 1.6, 0.8], [5, 2.6, 1.4], [6.6, 1.4, 0.6]].forEach(([x, z, h]) => k.column(x, 0.1, z, 0.28, h * (s === 2 ? 1.8 : 1), old)); k.cyl(8, 0.4, 1.6, 0.32, 0.32, 1.9, 8, RO.granite, { rz: Math.PI / 2, ry: 0.6 }); k.tree(9.2, -3, 1); k.bush(8.6, 4, 1.1); k.umbrellaPine(0.6, -5.6, 0.95); }
  else k.at(4.4, 0, 2, 0, () => {
    const r = 2.1, h = s >= 4 ? 3 : 2.6; k.cyl(0, 0.1, 0, r + 0.3, r + 0.5, 0.35, 14, stone); k.cyl(0, 0.45, 0, r, r + 0.15, 0.25, 14, old);
    if (s >= 4) { k.cyl(0, 0.7, 0, 1.2, 1.2, h, 12, RO.giallo); k.cyl(0, 0.7, 0, 1.24, 1.24, 0.7, 12, RO.red); }
    ringDo(s >= 4 ? 10 : 8, r - 0.25, r - 0.25, (x, z) => k.column(x, 0.7, z, 0.2, h, RO.white, { cap: stone }));
    k.cyl(0, 0.7 + h, 0, r + 0.15, r + 0.1, 0.35, 14, stone); if (s >= 5) k.cyl(0, 0.78 + h, 0, r + 0.17, r + 0.14, 0.18, 14, RO.blue);
    if (s >= 4) { k.cyl(0, 1.05 + h, 0, 0.35, r + 0.2, 1.1, 14, RO.patina); k.cyl(0, 2.1 + h, 0, 0.42, 0.3, 0.25, 8, RO.bronzeDark); k.lit(0.3, () => k.cyl(0, 2.3 + h, 0, 0, 0.2, 0.4, 6, '#f2a14e')); } else { k.box(0, 0.7, 0, 0.8, 0.8, 0.8, old); }
  });
  if (s >= 3) { k.umbrellaPine(0.4, -6, 1); stoneBench(k, 1, 6.2); stoneBench(k, -5, 6.6); if (s === 3) { k.tree(9.2, 1, 1); k.cypress(9.4, -5, 1); } }
  if (s >= 4) {
    k.cypress(9.7, -6, 1.1); brazier(k, 1.1, 1.6, out, 0.1, RO.bronze); brazier(k, 1.1, 4.6, out, 0.1, RO.bronze); gardenBed(k, 5, 5.9, 4.4, 1, 12, [RO.box, '#7da552', RO.red]); torch(k, -9.9, 6.6); torch(k, 9.9, 6.6);
    const g = s >= 5, hh = g ? 6.4 : 3.2; k.box(8.8, 0.1, 1.4, 1.7, 1, 1.7, stone); k.cyl(8.8, 1.1, 1.4, 0.5, 0.58, hh, 10, RO.white); if (g) for (let i = 0; i < 9; i++) k.torus(8.8, 1.5 + i * 0.66, 1.4, 0.56, 0.06, 10, i % 2 ? RO.red : RO.blue, { rx: 0.22 }); k.box(8.8, 1.1 + hh, 1.4, 1.3, 0.25, 1.3, stone); k.statue(8.8, 1.35 + hh, 1.4, 0.95, g ? RO.bronze : RO.white, { base: false, staff: g ? RO.bronzeDark : null });
  }
  if (s >= 5) { for (const x of [-9.9, 1.2, 10]) vexillum(k, x, 0.1, 3.6, 3.6, x === 1.2 ? RO.porphyry : RO.red); k.statue(-9.6, 0.1, 0, 1.1, RO.white); k.statue(-9.6, 0.1, -4, 1.1, RO.bronze); }
}

/* ---------- 5 Colosseum, 27 x 23: honey-coloured travertine, timber and sails of undyed linen ---------- */
const COL = { a: 12, b: 9.8, n: 30, st: 2.05 };
function buildColosseum(k, s, out) {
  plaza(k, 'colosseum', s);
  const { a, b, n, st } = COL, main = s >= 4 ? RO.honey : s >= 2 ? '#d6b07a' : '#cba673', trim = s >= 4 ? RO.honeyLight : s >= 3 ? '#e3c795' : RO.honeyDark;
  out.h = [0, 4.2, 6.2, 9, 10.2, 12.4][s];
  const ruin = [1, 0.5, 1, 1, 0.35, 0, 0.4, 1, 1, 0.7, 1, 1, 0.5, 0, 0.3, 1, 1, 1, 1, 1, 0.6, 1, 1, 1, 1, 1, 0.5, 1, 0.4, 0.8];
  for (let i = 0; i < n; i++) {
    const t0 = i / n * Math.PI * 2, t1 = (i + 1) / n * Math.PI * 2, tm = (t0 + t1) / 2, x0 = Math.cos(t0) * a, z0 = Math.sin(t0) * b, x1 = Math.cos(t1) * a, z1 = Math.sin(t1) * b;
    const w = Math.hypot(x1 - x0, z1 - z0) * 1.03, ry = Math.atan2(Math.cos(tm) / a, Math.sin(tm) / b), cx = (x0 + x1) / 2, cz = (z0 + z1) / 2, back = Math.sin(tm) < 0.25;
    const lv = s === 1 ? ruin[i] : s === 2 ? (Math.sin(tm) < -0.2 ? 2 : i % 7 === 3 ? 1.4 : 1) : s === 3 ? (i >= 14 && i <= 28 ? (i >= 16 && i <= 26 ? 4 : 3) : 2) : 4;
    k.at(cx, 0.1, cz, ry, () => {
      k.box(0, 0, 0.1, w + 0.1, 0.25, 1.5, RO.honeyDark);
      for (let l = 0; l < Math.ceil(lv); l++) {
        const y = 0.2 + l * st, part = Math.min(1, lv - l);
        if (part < 1) { k.box(-w * 0.2, y, 0, w * 0.55, st * part, 0.9, main); k.box(w * 0.25, y, 0, w * 0.5, st * part * 0.6, 0.9, RO.brickLight); continue; }   // the brick core shows
        if (l === 3) { k.box(0, y, 0, w, st * 0.9, 0.9, main); if (s >= 4 && i % 2) shield(k, 0, y + 0.95, 0.48, 0.42, s >= 5 ? RO.bronze : RO.bronzeDark); else k.box(0, y + 0.6, 0.44, 0.5, 0.6, 0.1, RO.shadow); }
        else {
          k.arch(0, y, 0, w, st, 0.9, w * 0.56, st * 0.78, main, { back: RO.shadow, seg: 5 });
          if (s >= 5 && l > 0) k.statue(0, y, 0.36, 0.62, (i + l) % 3 ? RO.white : RO.bronze, { base: false, pose: i % 4 ? null : 'raise' });
        }
        if (s >= 2) k.box(0, y + st * 0.93, 0.1, w + 0.1, 0.17, 1.12, trim);
        if (s >= 3) l === 3 ? k.box(-w / 2, y, 0.48, 0.2, st * 0.93, 0.14, trim) : k.cyl(-w / 2, y, 0.47, 0.11, 0.14, st * 0.93, 6, trim);   // Doric, Ionic, Corinthian half columns
      }
      if (s >= 4) { k.box(0, 0.2 + st * 3.9, 0.08, w + 0.15, 0.24, 1.25, trim); }
      /* masts of the sailors who worked the awning */
      if (s >= 5) for (const d of [-0.5, 0]) { k.box(d * w, 0.2 + st * 3.62, 0.6, 0.2, 0.16, 0.34, trim); k.cyl(d * w, 0.2 + st * 3.7, 0.64, 0.045, 0.07, 1.75, 5, RO.timberDark); }
    });
    /* velarium: strips of linen between ropes, sagging, pulled out further where the sun comes from */
    if (s >= 5) {
      const sun = 0.5 + 0.5 * Math.sin(tm - 0.5), reach = 0.72 - 0.12 * sun + (i * 7 % 5) * 0.012, top = 9.1, low = 7.75, g = 0.02, P = (e, q, sag) => { const u = t0 + (t1 - t0) * e, r = 1 + (reach - 1) * q; return [Math.cos(u) * a * r, top + (low - top) * q - sag * Math.sin(q * Math.PI), Math.sin(u) * b * r]; }, L = RO.linen[i * 5 % 3];
      for (let q = 0; q < 3; q++) for (const [e0, e1, s0, s1] of [[0.05, 0.5, 0.12, 0.42], [0.5, 0.95, 0.42, 0.12]]) k.quad(P(e0, q / 3, s0), P(e1, q / 3, s1), P(e1, (q + 1) / 3, s1), P(e0, (q + 1) / 3, s0), L, (px, py, pz) => (1 - Math.min(1, Math.hypot(px / a, pz / b))) * 0.09 + g * 0.3);
      const R = (u, q) => [Math.cos(u) * a * q, top + (low - top) * Math.min(1, (1 - q) / 0.36), Math.sin(u) * b * q]; k.beam([Math.cos(t0) * a * 1.045, 9.55, Math.sin(t0) * b * 1.055], R(t0, 0.64), 0.05, RO.timberLight); k.beam(R(t0, 0.64), R(t1, 0.64), 0.07, RO.timberLight);
    }
    if (s >= 4 && back && i % 3 === 0) k.box(cx * 0.9, 0.1, cz * 0.9, 0.5, 5.4, 0.5, main, { ry });
  }
  /* seating bowl: marble for the senators at the bottom, wood for everybody else under the roof */
  const rows = [0, 1, 2, 4, 6, 7][s], seat = (r) => s < 3 ? [RO.honeyLight, RO.honeyDark][r % 2] : s >= 4 && r >= rows - 2 ? [RO.timber, RO.timberLight][r % 2] : s >= 4 && r < 2 ? [RO.white, '#e9e0cd'][r % 2] : ['#e6cf9f', '#d3b47f'][r % 2];
  const ia = 5.6, ib = 3.9;
  for (let r = 0; r < rows; r++) {
    const f = (q) => [ia + (a - 0.5 - ia) * q, ib + (b - 0.5 - ib) * q], [a1, b1] = f(r / rows), [a0, b0] = f((r + 1) / rows), y = 0.5 + (r + 1) / rows * [0, 0.6, 1.5, 3.4, 5.6, 6][s];
    s === 1 ? ellRing(k, a0, b0, a1, b1, 0.5, 0.4, C.grass, n, 0, 1, C.dirt) : ellRing(k, a0, b0, a1, b1, y, 1.2, seat(r), n, 0, 1, s >= 4 && r >= rows - 2 ? RO.timberDark : RO.honeyDark);
  }
  if (s >= 4) ellRing(k, ia + 0.35, ib + 0.35, ia, ib, 1.5, 1.4, RO.white, n, 0, 1, s >= 5 ? RO.porphyry : '#c9a778');
  const sand = arcPts(0, 0, ia, ib, 0, Math.PI * 2, 24).slice(0, -1); k.ao = false; k.slab(sand, s >= 3 ? 0.3 : 0.2, 0, s === 1 ? C.grass : RO.sand); k.ao = true;
  if (s === 1) { k.bush(-2, 1, 1.4); k.bush(3, -1.4, 1.2); k.tree(0.4, -1, 1); k.rubble(0, 0, 5, 14, RO.honeyLight); k.rubble(6, 10, 2, 6, RO.honeyLight); k.tree(-10, 8, 1); k.tree(9.5, -7.5, 1.1); }
  if (s === 2) { k.rubble(1, 1, 3, 7, RO.honeyLight); k.tree(-10, 8, 1); k.cypress(10.2, 8.2, 1); k.cypress(9.5, -7.5, 1.1); }
  if (s === 3 || s === 4) for (let i = 0; i < 7; i++) { const x = -3.3 + i * 1.1, L = Math.sqrt(1 - (x * x) / 22) * 4.2; k.box(x, 0.28, 0, 0.6, 0.06, L, RO.shadow); k.box(x + 0.42, 0.28, 0, 0.16, 0.35, L, RO.brickLight); }
  if (s >= 5) { for (const [x, z] of [[-2.9, -1.3], [-2.9, 1.3], [2.9, -1.3], [2.9, 1.3], [0, -2.4], [0, 2.4]]) { k.box(x, 0.29, z, 0.95, 0.03, 0.75, RO.timberDark); k.box(x, 0.3, z, 0.8, 0.04, 0.6, RO.timber); } for (const d of [-1, 1]) brazier(k, d * 4.6, 0, out, 0.3, RO.bronze); out.fighters = true; }   // trapdoors of the lifts
  if (s >= 3) for (const [x, z] of [[-10.2, 8.2], [10.2, 8.2], [9.5, -7.5], [-9.5, -7.5]]) k.cypress(x, z, s >= 4 ? 1.25 : 1);
  if (s >= 4) { torch(k, -7, 11); torch(k, 7, 11); torch(k, 13, 4); torch(k, 13, -4); }
  if (s >= 5) { k.statue(-5.6, 0.1, 9.9, 1.3, RO.bronze, { staff: RO.bronzeDark, baseColor: RO.honeyLight }); k.statue(5.6, 0.1, 9.9, 1.3, RO.bronze, { staff: RO.bronzeDark, baseColor: RO.honeyLight }); for (const d of [-1, 1]) gardenBed(k, d * 7.9, 9.9, 2.2, 0.9, 8, [RO.box, '#7da552', RO.box]); }
}

/* ---------- 6 Castel Sant'Angelo, 17 x 17: grey peperino first, then white marble, dark cypresses and bronze ---------- */
function merlons(k, n, r, y, color, cx = 0, cz = 0, w = 0.5, h = 0.5) { ringDo(n, r, r, (x, z, ry) => k.box(x, y, z, w, h, 0.35, color, { ry }), cx, cz); }
function merlonRow(k, x0, z0, x1, z1, y, n, color) { for (let i = 0; i < n; i++) { const t = (i + 0.5) / n; k.box(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t, 0.5, 0.45, 0.5, color); } }
/* The castle of the popes is what became of the tomb of Hadrian: the grander the stage, the more of the tomb comes back. */
function buildCastel(k, s, out) {
  plaza(k, 'castel', s);
  const R = [0, 5.4, 5, 4.9, 5, 5.1][s], H = [0, 1.5, 3.8, 4.6, 5, 5.2][s], tomb = s >= 4, drum = tomb ? '#e4ddcf' : s >= 2 ? RO.tufa : RO.peperino, stone = tomb ? RO.white : '#c8c0b0', cz = -0.8;
  out.h = [0, 4.4, 6.4, 9, 13, 14.6][s];
  if (s === 1) {
    k.cyl(0, 0.1, cz, R - 0.5, R, H, 12, RO.peperinoDark); k.dome(0, H, cz, R - 0.6, 0.8, 12, C.grass, { rings: 3 });
    ringDo(12, R - 0.3, R - 0.3, (x, z, ry, i) => { if (i % 3) k.box(x, 0.1, z, 1.6, 1.2 + (i % 4) * 0.5, 0.7, i % 2 ? RO.peperino : RO.tufa, { ry }); }, 0, cz);
    k.umbrellaPine(-1.4, cz - 1, 0.9, H + 0.5); k.tree(1.8, cz + 0.6, 0.9, H + 0.4); k.bush(0, cz + 2, 1.2, H + 0.3); k.rubble(2, 6, 2.4, 10, RO.peperino); k.tree(-6.8, 6, 1); k.bush(6.8, -6, 1.5);
    return;
  }
  const bw = 13.4, bh = [0, 0, 1.2, 2.1, 2.4, 2.5][s], hb = bw / 2, base = tomb ? '#ece6da' : RO.peperino;
  for (const [x, z, w, d] of [[0, cz - hb, bw, 0.8], [-hb, cz, 0.8, bw], [hb, cz, 0.8, bw], [-hb / 2 - 0.7, cz + hb, hb - 1.4, 0.8], [hb / 2 + 0.7, cz + hb, hb - 1.4, 0.8]]) { k.box(x, 0.1, z, w, bh, d, base); k.box(x, bh, z, w + 0.2, 0.2, d + 0.2, stone); }
  if (s >= 3) {
    k.arch(0, 0.1, cz + hb, 3, bh + 0.9, 1.1, 1.6, bh - 0.1, stone, { back: tomb ? RO.bronze : RO.timberDark }); if (!tomb) merlonRow(k, -1.5, cz + hb, 1.5, cz + hb, bh + 1, 4, stone); else k.gable(0, bh + 1, cz + hb, 3.3, 0.7, 1.2, stone);
    for (const [x, z] of [[-hb, -hb], [hb, -hb], [-hb, hb], [hb, hb]]) {
      const th = bh + (tomb ? 0.5 : 0.7);
      if (tomb) { k.box(x, 0.1, z + cz, 2.3, th, 2.3, stone); k.box(x, th, z + cz, 2.6, 0.25, 2.6, RO.chalkShade); k.horse(x, th + 0.25, z + cz, 1.05, RO.bronze, { ry: Math.sign(x) * (z > 0 ? 0.5 : 2.6), mane: RO.bronzeDark }); k.statue(x - Math.sign(x) * 0.7, th + 0.25, z + cz, 0.8, RO.bronze, { base: false }); }   // men leading horses at the four corners
      else { k.cyl(x, 0.1, z + cz, 1.45, 1.7, th, 10, RO.tufaDark); k.cyl(x, th, z + cz, 1.7, 1.5, 0.3, 10, stone); merlons(k, 8, 1.5, th + 0.3, stone, x, z + cz, 0.5, 0.42); }
    }
    if (!tomb) { merlonRow(k, hb, cz - hb + 1.8, hb, cz + hb - 1.8, bh + 0.2, 9, stone); merlonRow(k, -hb + 1.8, cz - hb, hb - 1.8, cz - hb, bh + 0.2, 9, stone); merlonRow(k, -hb, cz - hb + 1.8, -hb, cz + hb - 1.8, bh + 0.2, 9, stone); }
    else for (const [x, z, ry] of [[-4, hb, 0], [4, hb, 0], [hb, -3.2, Math.PI / 2], [hb, 0, Math.PI / 2], [hb, 3.2, Math.PI / 2], [-hb, -3.2, -Math.PI / 2], [-hb, 0, -Math.PI / 2], [-hb, 3.2, -Math.PI / 2]]) k.at(x, 0, z + cz, ry, () => { k.box(0, 0.75, 0.41, 2, 1.1, 0.06, RO.chalkShade); for (const d of [-1.25, 1.25]) k.box(d, 0.1, 0.42, 0.24, bh - 0.1, 0.1, stone); });   // tablets with the names of emperors
  } else { k.rubble(-5, 7, 1, 5, RO.peperino); k.tree(6.4, 7.2, 0.9); }
  /* drum */
  k.cyl(0, 0.1, cz, R + 0.15, R + 0.45, 1.1, 18, stone); k.cyl(0, 0.1, cz, R, R, H, 18, drum); if (s === 3) k.cyl(0, H * 0.55, cz, R + 0.12, R + 0.12, 0.3, 18, stone);
  if (!tomb) ringDo(18, R + 0.02, R + 0.02, (x, z, ry, i) => { if (i % 2) return; k.lit(k.inner, () => k.box(x, H * 0.66, z, 0.35, 0.7, 0.16, RO.shadow, { ry })); }, 0, cz, Math.PI / 18, Math.PI * 2 + Math.PI / 18);
  if (s === 2) { k.cyl(0, H + 0.1, cz, R, R, 0.1, 18, C.grass); k.umbrellaPine(-1.6, cz - 1.4, 0.8, H); k.box(1.2, H, cz, 2.2, 1.5, 2.2, RO.tufaDark); merlons(k, 9, R - 0.2, H + 0.1, RO.peperino, 0, cz, 0.7, 0.45); return; }
  k.cyl(0, H, cz, R + 0.45, R + 0.1, 0.45, 18, stone);
  if (s === 3) {
    /* rooms of the popes and the angel */
    merlons(k, 20, R + 0.2, H + 0.45, stone, 0, cz, 0.62, 0.55); k.box(0, H + 0.4, cz, 5, 1.7, 4.4, '#b98f6b'); const y1 = H + 2.1; k.box(0, y1, cz, 5.4, 0.25, 4.8, stone);
    windows(k, -1.6, 1.6, 4, H + 1, cz + 2.2, 0.4, 0.7, { frame: stone, glass: RO.shadow }); k.at(0, 0, cz, Math.PI / 2, () => windows(k, -1.2, 1.2, 3, H + 1, 2.5, 0.4, 0.7, { frame: stone, glass: RO.shadow }));
    merlonRow(k, -2.5, cz + 2.2, 2.5, cz + 2.2, y1 + 0.25, 6, stone); merlonRow(k, 2.5, cz - 2.2, 2.5, cz + 2.2, y1 + 0.25, 5, stone); k.box(0, y1 + 0.25, cz, 1, 0.5, 1, stone); k.statue(0, y1 + 0.75, cz, 0.9, RO.patina, { base: false, pose: 'raise', wings: '#86b09d' }); torch(k, -3.4, 7.8); torch(k, 3.4, 7.8); k.cypress(7.8, 7.8, 0.9); return;
  }
  /* pilasters all round, statues along the edge, then a hill of earth planted with cypresses */
  const g = s >= 5; ringDo(18, R + 0.05, R + 0.05, (x, z, ry) => k.box(x, 1.2, z, 0.34, H - 1.2, 0.22, stone, { ry }), 0, cz); ringDo(18, R + 0.02, R + 0.02, (x, z, ry, i) => { k.box(x, H * 0.5, z, 0.95, 1.5, 0.1, g ? '#c3cbb8' : RO.chalkShade, { ry }); if (i % 2) k.lit(k.inner, () => k.box(x, H * 0.62, z, 0.3, 0.55, 0.16, RO.shadow, { ry })); }, 0, cz, Math.PI / 18, Math.PI * 2 + Math.PI / 18);
  ringDo(g ? 14 : 9, R + 0.05, R + 0.05, (x, z, ry) => k.statue(x, H + 0.45, z, 0.72, RO.white, { base: false, ry }), 0, cz);
  k.cyl(0, H + 0.4, cz, R - 1.6, R - 0.45, 0.95, 18, '#6f8f4a'); k.cyl(0, H + 1.3, cz, 2.5, R - 1.7, 0.7, 18, '#7d9d54'); ringDo(g ? 13 : 9, R - 1.15, R - 1.15, (x, z) => k.cypress(x, z, 0.52, H + 0.7), 0, cz); if (g) ringDo(8, 2.75, 2.75, (x, z) => k.cypress(x, z, 0.42, H + 1.7), 0, cz, 0.2, 6.48);
  /* the round temple on top */
  const y1 = H + 1.9; k.cyl(0, y1, cz, 1.9, 2.05, 0.35, 12, stone); k.cyl(0, y1 + 0.35, cz, 1.15, 1.15, 1.9, 12, drum); ringDo(10, 1.55, 1.55, (x, z) => k.column(x, y1 + 0.35, z, 0.14, 1.9, stone, { seg: 6 }), 0, cz); k.cyl(0, y1 + 2.25, cz, 1.95, 1.85, 0.3, 12, stone); k.cyl(0, y1 + 2.55, cz, 1.1, 1.7, 0.45, 12, RO.patina);
  const y2 = y1 + 2.95; k.box(0, y2, cz, 2.1, 0.3, 1.9, stone);
  if (g) { for (const x of [-0.72, -0.24, 0.24, 0.72]) k.horse(x, y2 + 0.3, cz + 0.45, 0.62, RO.bronze, { mane: RO.bronzeDark }); k.box(0, y2 + 0.45, cz - 0.55, 0.9, 0.6, 0.6, RO.gilt); k.statue(0, y2 + 0.7, cz - 0.55, 0.95, RO.bronze, { base: false, pose: 'raise', wings: RO.gilt }); }
  else k.statue(0, y2 + 0.3, cz, 1.1, RO.bronze, { base: false, pose: 'raise', wings: RO.patina });
  for (const d of [-1, 1]) { k.statue(d * 2.6, 0.1, 7.7, 0.95, g ? RO.bronze : RO.white, { baseColor: RO.chalk }); torch(k, d * 4.6, 7.9); dolium(k, d * 6.4, 0.14, 7.8, 1.2); }
  if (g) { brazier(k, -1.6, 7.9, out, 0.1, RO.bronze); brazier(k, 1.6, 7.9, out, 0.1, RO.bronze); }
}

/* ---------- 7 Circus Maximus, 33 x 17: red earth, tufa and timber stands ---------- */
const CIR = { half: 8.6, r: 5.6, inner: 1.5 };
function stadium(half, r, n = 10) {
  const p = []; for (let i = 0; i <= n; i++) { const a = Math.PI / 2 - Math.PI * i / n; p.push([half + Math.cos(a) * r, Math.sin(a) * r]); } for (let i = 0; i <= n; i++) { const a = -Math.PI / 2 - Math.PI * i / n; p.push([-half + Math.cos(a) * r, Math.sin(a) * r]); } return p;
}
function buildCircus(k, s, out) {
  const { half, r, inner } = CIR, stone = s >= 5 ? '#e8d6b4' : s >= 4 ? '#dfc8a0' : '#cdb088', tufa = '#b27a55';
  plaza(k, 'circus', Math.max(2, s)); out.h = [0, 2.6, 4, 5.4, 7, 8.4][s];
  k.ao = false;
  k.slab(stadium(half, r + 0.35), 0.17, 0.1, s >= 3 ? stone : C.grassDark); k.slab(stadium(half, r), 0.2, 0, s === 1 ? '#a9774c' : s >= 4 ? '#c17a4c' : '#bd8052');
  if (s >= 3) for (const q of [2.9, 4.3]) rim(k, stadium(half, q).concat([stadium(half, q)[0]]), 0.2, 0.015, 0.07, s >= 5 ? '#e6d3b0' : '#a3673f', 1);
  k.ao = true;
  /* spina */
  const sp = half - 0.4;
  if (s === 1) { k.slab(stadium(half - 0.6, inner - 0.2), 0.3, 0.1, C.grass, C.dirt); k.tree(-4, 0, 0.9, 0.3); k.bush(1, 0.2, 1.2, 0.3); k.tree(5, 0.1, 1, 0.3); k.rubble(-1, 0, 1, 4, stone); }
  else {
    k.slab(stadium(sp, inner - 0.35), [0, 0, 0.6, 0.8, 0.9, 1][s], 0.9, s >= 3 ? stone : tufa, s >= 5 ? RO.porphyry : tufa);
    const y = [0, 0, 0.6, 0.8, 0.9, 1][s]; for (const d of [-1, 1]) for (const o of [-0.5, 0, 0.5]) k.cyl(d * (sp + 0.4), y, o * 1.1, 0.02, 0.2, 1, 7, s >= 4 ? RO.bronze : stone);
    if (s >= 3) obelisk(k, 0, y, 0, [0, 0, 0, 2, 2.6, 3.4][s], '#b5705c', s >= 5 ? RO.gilt : null); else k.column(0, y, 0, 0.3, 2, stone);
    if (s >= 4) { for (const d of [-1, 1]) { k.statue(d * 2.6, y, 0, 0.9, s >= 5 ? RO.bronze : RO.white, { pose: 'raise' }); for (const o of [-0.35, 0.35]) k.column(d * 5 + o * 2, y, 0, 0.12, 1.3, stone); k.box(d * 5, y + 1.3, 0, 1.3, 0.15, 0.4, stone); for (let i = 0; i < 4; i++) d > 0 ? k.ball(d * 5 - 0.5 + i * 0.33, y + 1.58, 0, 0.14, RO.white, { detail: 0, sy: 1.3 }) : k.box(d * 5 - 0.5 + i * 0.33, y + 1.45, 0, 0.12, 0.16, 0.42, RO.bronze, { rx: -0.5 }); } }   // eggs and dolphins count the laps
    if (s >= 5) for (const d of [-1, 1]) { pool(k, d * 3.9, 0, 0.6, 0.6, 0, Math.PI * 2, y + 0.18, 8, 2); out.jets.push([d * 3.9, y + 0.2, 0, 0, 0, 0.9, 4]); k.horse(d * 6.7, y, 0, 0.8, RO.bronze, { ry: Math.PI / 2 * d, rear: 1, mane: RO.bronzeDark }); }
  }
  /* stands: long back side, west curve, low front side */
  const bleach = (pts, rows, rise, dep, colors, start) => { for (let j = 0; j < rows; j++) for (let i = 0; i < pts.length - 1; i++) { const A = pts[i], B = pts[i + 1], nx = A[2] + B[2], nz = A[3] + B[3], l = Math.hypot(nx, nz) || 1, off = start + dep * (j + 0.5), x0 = A[0] + A[2] * off, z0 = A[1] + A[3] * off, x1 = B[0] + B[2] * off, z1 = B[1] + B[3] * off; k.box((x0 + x1) / 2, 0.1, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.04, 0.4 + rise * (j + 1), dep * 1.02, colors[j % colors.length], { ry: -Math.atan2(z1 - z0, x1 - x0) }); } };
  const backP = [], curve = [], frontP = []; for (let i = 0; i <= 7; i++) { const x = half - 2 * half * i / 7; backP.push([x, -r, 0, -1]); frontP.push([-x, r, 0, 1]); } for (let i = 0; i <= 9; i++) { const a = -Math.PI / 2 - Math.PI * i / 9; curve.push([-half + Math.cos(a) * r, Math.sin(a) * r, Math.cos(a), Math.sin(a)]); }
  if (s === 1) { for (const x of [-6, -1, 4]) stoneBench(k, x, -6.7, stone); for (let i = 0; i < 14; i++) k.box(-9 + i * 1.4, 0.1, -6.1, 0.14, 0.6, 0.14, RO.timber); k.box(0, 0.6, -6.1, 18.4, 0.12, 0.1, RO.timber); k.tree(-14, -6, 1.1); k.umbrellaPine(13.6, -6.4, 1); k.bush(-15, 5, 1.4); k.bush(12, 6.8, 1.2); return; }
  if (s === 2) { for (const g of [-6, 0, 6]) for (let j = 0; j < 3; j++) { k.box(g, 0.1, -6.3 - j * 0.6, 5, 0.35 + j * 0.4, 0.6, j % 2 ? RO.timber : RO.timberLight); } for (const x of [-8.8, -3, 3, 8.8]) vexillum(k, x, 0.1, -8, 2.6, x % 2 ? RO.red : RO.giallo, { w: 0.6, cloth: 0.7 }); k.rail(-9, 6.2, 9, 6.2, 0.1, 0.5, RO.timber, { gap: 1.2 }); k.tree(-14.8, -6, 1); k.umbrellaPine(13.6, -6.6, 1); k.bush(-14.8, 6, 1.4); }
  if (s >= 3) {
    const cols = s >= 4 ? [stone, '#cfae83', RO.timberLight, RO.timber] : [stone, '#b8946b'], rows = s === 3 ? 3 : 4;
    bleach(backP, rows, s >= 4 ? 0.62 : 0.5, 0.56, cols, 0.4); bleach(curve, rows, s >= 4 ? 0.62 : 0.5, 0.56, cols, 0.4); bleach(frontP, 2, 0.3, 0.5, cols, 0.4);
    /* steps up to the stands */
    { const h = 0.4 + (s >= 4 ? 0.62 : 0.5) * rows, n = Math.round(h / 0.26); for (let i = 1; i < n; i++) k.box(half + i * 0.3, 0.1, -r - 0.4 - 0.28 * rows, 0.32, h * (n - i) / n, 0.56 * rows, i % 2 ? stone : cols[1]); k.box(half + 0.35, 0.1, r + 0.9, 0.5, 0.32, 1, stone); }
    if (s >= 4) {
      const o = 0.4 + 0.56 * rows, wallP = (P) => { for (let i = 0; i < P.length - 1; i++) { const A = P[i], B = P[i + 1], x0 = A[0] + A[2] * o, z0 = A[1] + A[3] * o, x1 = B[0] + B[2] * o, z1 = B[1] + B[3] * o, L = Math.hypot(x1 - x0, z1 - z0), m = Math.max(1, Math.round(L / 1.25)); k.at((x0 + x1) / 2, 2.9, (z0 + z1) / 2, -Math.atan2(z1 - z0, x1 - x0), () => { for (let q = 0; q < m; q++) k.arch(-L / 2 + (q + 0.5) * L / m, 0, 0, L / m, 1.5, 0.35, L / m * 0.6, 1.15, tufa, { seg: 4 }); k.box(0, 1.5, 0, L * 1.05, 0.18, 0.7, stone); k.box(0, -0.12, 0, L * 1.05, 0.16, 0.5, stone); k.box(0, -2.8, 0, L * 1.04, 2.8, 0.35, tufa); }); } };
      wallP(backP); wallP(curve);
      for (let i = 0; i < 7; i++) { const x = half - 2 * half * (i + 0.5) / 7; if (s >= 5 && i === 3) continue; k.quad([x - 1.2, 4.5, -r - 2.6], [x + 1.2, 4.5, -r - 2.6], [x + 1.2, 3.7, -r - 0.7], [x - 1.2, 3.7, -r - 0.7], RO.linen[i % 3], () => 0.02); for (const d of [-1.15, 1.15]) k.cyl(x + d, 1, -r - 0.75, 0.05, 0.05, 2.7, 5, RO.timberDark); }
    }
    /* carceres: starting gates at the east end */
    const gx = half + r + 0.8, gates = s >= 4 ? 7 : 5, gw = (r * 2 - 0.6) / gates; k.at(gx, 0.1, 0, -Math.PI / 2, () => { for (let i = 0; i < gates; i++) { const x = -r + 0.3 + (i + 0.5) * gw; if (i === (gates - 1) / 2) { k.arch(x, 0, 0, gw, s >= 4 ? 3.6 : 2.8, 1.1, gw * 0.72, s >= 4 ? 2.8 : 2.1, stone); continue; } k.arch(x, 0, 0, gw, s >= 4 ? 2.4 : 2, 0.9, gw * 0.66, 1.5, stone, { back: RO.timberDark }); if (s >= 4) k.box(x, 1.72, 0.44, gw * 0.5, 0.36, 0.08, [RO.red, RO.blue, '#5c8a4c', RO.white][i % 4]); } k.box(0, s >= 4 ? 2.4 : 2, 0, r * 2 - 0.4, 0.2, 1.1, stone); });
    if (s >= 4) for (const z of [-4.6, 4.6]) vexillum(k, gx, 2.6, z, 2, z > 0 ? RO.blue : RO.red, { ry: -Math.PI / 2 });
    k.cypress(-15.4, 7.4, 1); k.cypress(-15.4, -7.4, 1);
  }
  out.chariots = [0, 0, 1, 2, 3, 4][s];
  if (s >= 5) {
    /* the box of the emperor, built like a temple */
    k.at(0, 0, -r - 1.6, 0, () => { k.box(0, 0.1, 0, 4.6, 2.2, 2.6, stone); k.box(0, 2.3, 0, 4.8, 0.18, 2.8, RO.white); for (const x of [-2, -0.7, 0.7, 2]) k.column(x, 2.5, 1.1, 0.15, 2.2, RO.giallo, { cap: RO.white }); k.box(0, 2.5, -1, 4.2, 2.2, 0.3, RO.porphyry); k.box(0, 4.7, 0, 4.8, 0.3, 2.8, RO.white); k.gable(0, 5, 0, 5, 1.1, 2.9, RO.tile); k.gable(0, 5, 1.4, 5.1, 1.15, 0.2, RO.white); k.gable(0, 5.12, 1.48, 3.8, 0.8, 0.16, RO.porphyry); k.box(0, 2.5, -0.3, 0.9, 1.2, 0.5, RO.bronze); for (const x of [-1.5, 0, 1.5]) shield(k, x, 1.3, 1.34, 0.4); k.statue(0, 6.05, 0.8, 0.75, RO.bronze, { base: false, wings: RO.gilt, pose: 'raise' }); });
    for (const x of [-8.6, -5, 5, 8.6]) vexillum(k, x, 4.5, -r - 2.6, 1.9, x < 0 ? RO.red : RO.porphyry, { w: 0.7, cloth: 0.8 }); brazier(k, 12, 7.4, out, 0.1, RO.bronze); brazier(k, 15.6, 7.4, out, 0.1, RO.bronze); for (const x of [-6, 0, 6]) dolium(k, x, 0.14, 7.8, 1.1);
  }
}

/* ---------- 8 St Peter's Basilica, 21 x 27: cool grey stone under roofs of lead ---------- */
function buildPeter(k, s, out) {
  plaza(k, 'peter', s);
  const stone = s >= 4 ? '#e8e6e0' : '#d9d6ce', wall = s >= 4 ? '#d3d0c8' : s >= 2 ? '#c6c2b8' : '#b7b1a5', shade = '#b3b1ab', roof = s >= 3 ? '#8b8f92' : '#94614c', hole = '#474b52'; out.h = [0, 6, 8, 12.4, 14, 15.4][s];
  if (s === 1) {
    k.box(0, 0.1, -7, 5, 3, 8, shade); k.gable(0, 3.1, -7, 5.6, 1.6, 8.5, '#7f5140'); k.box(0, 0.1, -2.95, 1.1, 1.7, 0.12, RO.timberDark); k.cyl(0, 2.9, -2.95, 0.45, 0.45, 0.12, 8, hole, { rx: Math.PI / 2 }); cross(k, 0, 4.6, -3, 0.8, RO.timberDark);
    k.box(3.9, 0.1, -4.6, 1.8, 5, 1.8, '#a39e93'); k.box(3.9, 4, -3.68, 0.7, 0.8, 0.1, hole); k.cyl(3.9, 5.1, -4.6, 0, 1.4, 1.1, 4, '#7f5140', { ry: Math.PI / 4 }); k.box(-3.4, 0.1, -7.5, 1.8, 1.8, 5, '#a39e93');
    k.cypress(-6, -3, 1.2); k.cypress(-7.8, -5, 1); k.tree(7.6, -2, 1.2); k.rubble(-5, 3, 2.4, 8, shade); k.bush(7, 5, 1.4); k.bush(-8, 8, 1.2); k.umbrellaPine(7.8, -10, 1.1); pool(k, 0, 5, 1.2, 1.2, 0, 6.2832, 0.35, 8, 2); rim(k, arcPts(0, 5, 1.3, 1.3, 0, 6.2832, 8), 0.1, 0.4, 0.25, shade); return;
  }
  const dc = s >= 5 ? '#7391a3' : RO.lead, rc = s >= 4 ? '#c9ced1' : RO.leadDark;
  const bigDome = (x, y, z, r, dr, dh) => {
    k.cyl(x, y, z, r, r, dr, 16, wall); ringDo(12, r + 0.08, r + 0.08, (px, pz, ry) => { k.box(px, y, pz, 0.26, dr, 0.3, stone, { ry }); }, x, z); if (r > 2) ringDo(12, r + 0.02, r + 0.02, (px, pz, ry) => k.lit(k.inner, () => k.box(px, y + dr * 0.25, pz, 0.45, dr * 0.5, 0.12, hole, { ry })), x, z, Math.PI / 12, Math.PI * 2 + Math.PI / 12);
    k.cyl(x, y + dr, z, r + 0.28, r + 0.2, 0.3, 16, stone); k.dome(x, y + dr + 0.3, z, r, dh, 16, dc, { rings: 6 }); domeRibs(k, x, y + dr + 0.3, z, r, dh, r > 2 ? 12 : 8, rc, r > 2 ? 0.2 : 0.12);
    const t = y + dr + dh + 0.2, l = r * 0.24; k.cyl(x, t, z, l, l * 1.15, r * 0.4, 8, stone); k.cyl(x, t + r * 0.4, z, 0, l * 1.2, r * 0.3, 8, RO.leadDark); k.ball(x, t + r * 0.74, z, r * 0.1, RO.gilt); cross(k, x, t + r * 0.78, z, r * 0.28, RO.gilt);
  };
  if (s === 2) {
    k.box(0, 0.1, -7.6, 7, 4.2, 8.6, wall); k.gable(0, 4.3, -7.6, 7.5, 1.7, 8.9, roof); for (const d of [-1, 1]) { k.box(d * 4.4, 0.1, -7.6, 2, 2.6, 8, wall); k.box(d * 4.4, 2.6, -7.6, 2.4, 0.3, 8.4, '#7f5140', { rz: d * -0.2 }); }
    k.box(0, 0.1, -2.6, 8, 0.4, 2.2, stone); for (const x of [-2.9, -1, 1, 2.9]) k.column(x, 0.5, -2, 0.28, 3.4, stone); k.box(0, 3.9, -2.4, 7, 0.45, 1.6, stone); k.gable(0, 4.35, -2.4, 7.4, 1.3, 1.6, stone); k.box(0, 0.5, -3.25, 1.4, 2.2, 0.1, RO.timberDark); bigDome(0, 4.6, -9.6, 1.7, 1, 1.7);
    k.cypress(-7.4, -3, 1.2); k.cypress(7.4, -3, 1.2); k.tree(-8, 4, 1.1); k.tree(8, 4, 1.1); stoneBench(k, -5, 6); stoneBench(k, 5, 6); pool(k, 0, 5, 1.6, 1.6, 0, 6.2832, 0.42, 10, 3); rim(k, arcPts(0, 5, 1.75, 1.75, 0, 6.2832, 10), 0.1, 0.48, 0.28, stone); k.cyl(0, 0.1, 5, 0.2, 0.4, 1, 8, stone); out.jets.push([0, 1.1, 5, 0, 0, 0.9, 5]); return;
  }
  const fw = s >= 4 ? 15 : 13.4, fh = s >= 4 ? 5 : 4.6, zf = -2.4;
  k.box(0, 0.1, -7.6, 9, 5, 9.6, wall); k.hip(0, 5.1, -7.8, 9.4, 1.1, 10, roof); k.box(0, 0.1, -9, 14, 3.8, 5, wall); k.hip(0, 3.9, -9, 14.4, 1, 5.4, roof); bigDome(0, 5.6, -8.8, 3.1, 1.9, 3.6);
  if (s >= 4) for (const d of [-1, 1]) bigDome(d * 4.9, 4.3, -5.4, 1.15, 0.8, 1.2);
  for (let i = 0; i < 4; i++) k.box(0, 0.1, zf + 1.6 + i * 0.32, fw * 0.8, 0.14 * (4 - i), 0.5 + i * 0.1, i % 2 ? shade : stone);
  k.box(0, 0.1, zf, fw, fh, 2, wall); k.box(0, fh, zf, fw + 0.4, 0.4, 2.5, stone); k.box(0, fh + 0.4, zf, fw - 0.2, 1.2, 1.9, wall); k.box(0, fh + 1.6, zf, fw + 0.2, 0.25, 2.2, stone);
  const n = s >= 4 ? 8 : 6; for (let i = 0; i < n; i++) k.column(-fw / 2 + 0.6 + (fw - 1.2) * i / (n - 1), 0.3, zf + 1.15, 0.32, fh - 0.2, stone, { cap: s >= 4 ? '#f3f1ec' : stone });
  for (let i = 0; i < n - 1; i++) { const x = -fw / 2 + 0.6 + (fw - 1.2) * (i + 0.5) / (n - 1), mid = i === (n - 2) / 2; k.box(x, 0.3, zf + 1.02, mid ? 1.2 : 0.75, mid ? 2.6 : 1.9, 0.1, mid && s >= 5 ? RO.bronze : RO.bronzeDark); windows(k, x, x, 1, 3.1, zf + 1.02, 0.6, 0.85, { hood: stone, frame: stone, glass: hole }); windows(k, x, x, 1, fh + 0.65, zf + 0.96, 0.5, 0.6, { frame: stone, glass: hole }); }
  k.gable(0, fh + 0.4, zf + 1.1, 5.6, 1.5, 0.4, stone); k.gable(0, fh + 0.55, zf + 1.22, 4.2, 1.05, 0.3, s >= 5 ? '#5f7f94' : shade); if (s >= 5) { k.torus(0, fh + 0.95, zf + 1.42, 0.3, 0.07, 10, RO.gilt, { rx: Math.PI / 2 }); for (const d of [-1, 1]) k.statue(d * 0.75, fh + 0.6, zf + 1.4, 0.36, '#f3f1ec', { base: false }); }
  obelisk(k, 0, 0.14, 6, s >= 4 ? 4 : 3, '#ad7766', RO.bronze);
  if (s === 3) { for (const [x, z] of [[-9, -1], [9, -1], [-9, 4], [9, 4], [-9, 9], [9, 9]]) k.cypress(x, z, 1.1); stoneBench(k, -5, 9.6); stoneBench(k, 5, 9.6); torch(k, -6, 2); torch(k, 6, 2); return; }
  for (let i = 0; i < 9; i++) k.statue(-fw / 2 + 0.7 + (fw - 1.4) * i / 8, fh + 1.85, zf + 0.5, i === 4 ? 0.95 : 0.7, '#f1efea', { base: false, pose: i % 2 ? 'raise' : null, staff: i === 4 ? RO.bronzeDark : null });
  /* Bernini's colonnade */
  for (const d of [-1, 1]) {
    const c = 13, a0 = -1.02, a1 = 1.02, P = (i, r) => { const a = a0 + (a1 - a0) * i / c; return [d * (2.6 + Math.cos(a) * r), 6 + Math.sin(a) * r * 0.98]; };
    for (let i = 0; i <= c; i++) for (const r of [6, 7.3]) { const [x, z] = P(i, r); k.column(x, 0.1, z, 0.23, 2.8, stone, { seg: 7 }); }
    for (let i = 0; i < c; i++) { const [x0, z0] = P(i, 6.65), [x1, z1] = P(i + 1, 6.65), ry = -Math.atan2(z1 - z0, x1 - x0); k.box((x0 + x1) / 2, 2.9, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.16, 0.42, 2, stone, { ry }); k.box((x0 + x1) / 2, 3.32, (z0 + z1) / 2, Math.hypot(x1 - x0, z1 - z0) * 1.12, 0.18, 1.7, shade, { ry }); if (i % 2 === 0) { const [sx, sz] = P(i + 0.5, 6.1); k.statue(sx, 3.45, sz, 0.55, '#f1efea', { base: false, ry: -d * 0.9 }); } }
    pool(k, d * 4.3, 6, 1.05, 1.05, 0, 6.2832, 0.5, 10, 3); rim(k, arcPts(d * 4.3, 6, 1.15, 1.15, 0, 6.2832, 10), 0.1, 0.55, 0.24, stone); k.cyl(d * 4.3, 0.1, 6, 0.16, 0.3, 1.1, 8, stone); k.cyl(d * 4.3, 1.2, 6, 0.6, 0.2, 0.22, 10, s >= 5 ? RO.patina : stone); out.jets.push([d * 4.3, 1.4, 6, 0, 0, 1.3, 7]);
    torch(k, d * 2.6, 11.6); k.cypress(d * 9.4, -2.4, 1.2); k.cypress(d * 9.6, -5, 1.3);
  }
  if (s >= 5) {
    for (const d of [-1, 1]) { for (const z of [1.2, 9, 11.4]) dolium(k, d * 1.5, 0.14, z, 1); }
    /* rays of pale stone in the paving, from the obelisk to the colonnades */
    k.ao = false; for (let i = 0; i < 16; i++) { const a = i / 16 * Math.PI * 2, r = i % 2 ? 2 : 2.7; k.box(Math.cos(a) * (r / 2 + 1), 0.13, 6 + Math.sin(a) * (r / 2 + 1), 0.2, 0.02, r, i % 2 ? '#8f979e' : '#f0efeb', { ry: Math.PI / 2 - a }); } k.ao = true;
  }
}

/* ---------- building site shown before an attraction is bought ---------- */
function buildSite(k, l, out) {
  const p = PLOTS[l.id], { w, d } = p, O = plotOutline(p, 0.3); out.h = 4.4;
  k.ao = false; k.slab(plotOutline(p), 0.12, 0.12, C.dirt, C.soil); k.slab(plotOutline(p, 0.7), 0.15, 0, '#cfa06a');
  for (let i = 0; i < w * d * 0.12; i++) { const x = (k.rand() - 0.5) * w, z = (k.rand() - 0.5) * d, r = 0.5 + k.rand(); if (inPlot(p, x, z, r + 0.8)) k.slab(arcPts(x, z, r * 1.3, r, 0, 5.4, 6), 0.156, 0, i % 3 ? '#dbb07a' : '#bd8d58'); } k.ao = true;
  /* fence along the outline, open where the queue will start */
  let last = null, n = 0; for (let i = 0; i <= O.length; i++) { const q = O[i % O.length]; if (last && i < O.length && Math.hypot(q[0] - last[0], q[1] - last[1]) < 1.7) continue; k.box(q[0], 0.1, q[1], 0.16, 1.1, 0.16, C.woodDark); if (last) { const mx = (q[0] + last[0]) / 2, mz = (q[1] + last[1]) / 2, L = Math.hypot(q[0] - last[0], q[1] - last[1]); if (Math.hypot(mx - l.gate[0], mz - l.gate[1]) > 1.6) k.box(mx, 0.55, mz, L - 0.1, 0.45, 0.08, TONES[p.tone].fence ? (n++ % 2 ? RO.timber : RO.timberLight) : n++ % 2 ? C.white : C.red, { ry: -Math.atan2(q[1] - last[1], q[0] - last[0]) }); } last = q; }
  for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) { const x = -2.4 + i * 2.4, z = -1.6 + j * 1.8; k.cyl(x, 0.1, z, 0.07, 0.07, 3.6, 5, C.ochre); }
  for (const y of [1.3, 2.5, 3.5]) { k.box(0, y, -0.7, 5.2, 0.12, 2, C.wood); k.box(0, y + 0.45, 0.2, 5, 0.08, 0.08, C.ochre); } k.box(-1.2, 0.1, -0.8, 1, 2.8, 0.14, C.ochre, { rz: 0.5 });
  k.column(w / 2 - 4, 0.1, -d / 2 + 3.2, 0.34, 1.4, C.trav); k.column(w / 2 - 5.6, 0.1, -d / 2 + 3, 0.34, 0.8, C.trav); k.rubble(-w / 2 + 3.8, d / 2 - 3.6, 1.6, 10, C.trav);
  for (const [x, y, z] of [[w / 2 - 3.8, 0.1, d / 2 - 3.6], [w / 2 - 5, 0.1, d / 2 - 3.4], [w / 2 - 4.3, 1, d / 2 - 3.5]]) { k.box(x, y, z, 1, 0.9, 1, C.ochre); k.box(x, y + 0.35, z, 1.06, 0.18, 1.06, C.wood); }
  k.at(-w / 2 + 3.6, 0.1, -d / 2 + 3.4, 0.7, () => { k.box(0, 0, 0, 1.6, 0.3, 1.6, C.woodDark); k.cyl(0, 0.3, 0, 0.14, 0.2, 4, 6, C.ochre); k.box(1.1, 4, 0, 4, 0.2, 0.2, C.ochre); k.box(-1.1, 3.6, 0, 0.6, 0.6, 0.6, C.grey); k.cyl(2.6, 2.4, 0, 0.03, 0.03, 1.6, 4, C.iron); k.box(2.6, 1.8, 0, 0.8, 0.6, 0.8, C.travLight); });
  if (l.wild) l.wild(k);      // what lies behind it as long as nothing is built
}
