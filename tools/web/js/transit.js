/* Roma Termini and Fiumicino airport. s = -1 is the empty site, 0 to 5 the stars they have.
   Both are modelled in the frame of their own plot, with the front facing +z (station) or -z (airport). */
const TR = { glass: '#9fd8ea', pane: '#2c4a63', steel: '#e9eef2', dark: '#4a5566', stone: '#f6e3bd', trim: '#fff6e4', green: '#2f8f5b', red: '#c9372f' };

/* What is different from city to city: colours, the middle of the station's front, liveries, the green (or sand) around the runway */
const TR_ROME = { stone: TR.stone, base: '#a5402f', roof: C.terra, main: TR.green, accent: TR.red, flag: '#2f9e57', slope: '#8ebe4c', edge: '#9fb662', court: ['#ead6b0', '#c9ae86', '#f4e4c4'], meadow: ['#8cc049', '#99c954', '#8ab947', '#98c852', '#8cbe48', '#96c751', '#8cc049', '#9bc956'],
  train: [C.white, TR.red], livery: [[TR.green, TR.red], ['#2f62c9', C.gold], ['#7d2f86', C.pink]], fleet: [[TR.green, TR.red], ['#2f62c9', C.gold], ['#d9703a', C.white]], tree: (k, x, z) => k.tree(x, z, 0.95, 0.04) };
const TR_LOOK = {
  paris: { ...TR_ROME, meadow: ['#7fb548', '#84b94d', '#7cb146', '#82b84b', '#7fb449', '#81b74c', '#7db247', '#83b84c'], stone: PA.stone, base: PA.stoneD, roof: PA.zinc, main: PA.bleu, accent: PA.rouge, flag: PA.bleu, court: ['#e2d6bf', '#bdb29d', '#f3ead8'], train: ['#dfe5ee', PA.bleu], livery: [[PA.bleu, PA.rouge], ['#7a86a0', PA.bleu], ['#2f8f7a', C.gold]], fleet: [[PA.bleu, PA.rouge], ['#e0562f', C.white], ['#2f8f7a', C.gold]],
    centre(k, s, H, W) {   // a great round window under a zinc roof, statues along the top
      for (const e of [-1, 1]) mansard(k, e * W * 0.33, H + 0.35, 3.4, W * 0.27, 4.8, 1.1, 0.5, PA.zinc, PA.zincD);
      k.box(0, 0.04, 3.5, 6.6, H + 1.5, 5.2, PA.stoneL); k.arch(0, 0.1, 6.2, 6.6, H + 1.4, 0.3, 4.4, H + 0.9, PA.stone, { back: '#53617c', seg: 8 }); for (const x of [-1.1, 0, 1.1]) k.box(x, 2.3, 6.24, 0.1, H - 1.6 - Math.abs(x) * 0.5, 0.1, PA.stoneL); k.box(0, 2.2, 6.24, 4.4, 0.16, 0.14, PA.stoneL);
      mansard(k, 0, H + 1.54, 3.5, 6.9, 5.5, 1.5, 0.6, PA.zinc, PA.zincD); k.cyl(0, H + 2.1, 6.3, 0.72, 0.72, 0.16, 14, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 2.1, 6.42, 0.09, 0.5, 0.05, C.dark); k.box(0.16, H + 2.1, 6.42, 0.38, 0.09, 0.05, C.dark);
      if (s >= 3) for (const x of [-2.9, 2.9]) k.statue(x, H + 1.54, 6, 0.8, PA.stoneL, { base: false }); } },
  berlin: { ...TR_ROME, meadow: ['#8abf4e', '#93c758', '#86b94a', '#91c456', '#8abd4c', '#90c354', '#8abf4e', '#94c859'], stone: BLN.greyL, base: BLN.greyD, roof: BLN.slate, main: '#2f6f8a', accent: BLN.red, flag: BLN.red, court: ['#d8cfbf', '#a9a294', '#eee8dc'], train: ['#fbfcfd', BLN.red], sleek: true, livery: [[BLN.yellow, BLN.red], ['#2f6f8a', C.white], ['#3f7a4a', BLN.yellow]], fleet: [[BLN.yellow, BLN.red], ['#2f6f8a', C.white], [BLN.red, C.white]],
    centre(k, s, H, W) {   // a hall of glass between two slabs, a barrel of glass across the tracks
      for (const e of [-1, 1]) { k.box(e * W * 0.3, H + 0.35, 3.4, 2.2, 2.6, 4.6, BLN.steelD); for (let i = 0; i < 3; i++) k.lit(-0.5, () => k.box(e * W * 0.3, H + 0.7 + i * 0.75, 5.72, 1.9, 0.44, 0.08, BLN.pane)); k.box(e * W * 0.3, H + 2.95, 3.4, 2.4, 0.16, 4.8, BLN.steel); }
      k.box(0, 0.04, 3.5, 6.2, H + 0.5, 5.1, BLN.greyL); k.lit(-0.6, () => k.box(0, 0.5, 6.1, 5.4, H - 0.5, 0.1, '#7fa6ba')); for (const x of [-2.7, -1.35, 0, 1.35, 2.7]) k.box(x, 0.1, 6.18, 0.12, H + 0.1, 0.12, BLN.steel); k.box(0, H * 0.55, 6.18, 5.5, 0.12, 0.12, BLN.steel);
      k.cyl(0, H + 0.5, 1.1, 3.05, 3.05, 4.9, 20, '#a9cbd9', { rx: Math.PI / 2 }); for (const z of [1.15, 2.7, 4.3, 5.95]) k.torus(0, H + 0.5, z, 3.08, 0.08, 20, BLN.steel, { rx: Math.PI / 2 }); k.cyl(0, H + 1.7, 6.04, 0.72, 0.72, 0.14, 14, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 1.7, 6.16, 0.09, 0.5, 0.05, C.dark); k.box(0.16, H + 1.7, 6.16, 0.38, 0.09, 0.05, C.dark); } },
  cairo: { ...TR_ROME, stone: EG.stoneL, base: EG.stoneD, roof: EG.rock, main: EG.turq, accent: C.gold, flag: EG.red, slope: '#e0bd7c', edge: '#dcb878', court: ['#ecd09a', '#cfa668', '#f6e2b4'], meadow: ['#e6c384', '#efcf94', '#e2bd7a', '#ecca8c', '#e4c080', '#eecd90', '#e6c384', '#f0d29a'], train: ['#f4ead2', EG.blue], livery: [[EG.blue, C.gold], [EG.turq, C.white], [EG.red, C.gold]], fleet: [[EG.blue, C.gold], [EG.turq, C.white], [EG.red, C.gold]], tree: (k, x, z) => k.palm(x, z, 0.8, 0.04),
    centre(k, s, H, W) {   // striped stone, a pointed doorway and a turquoise dome between two small towers
      k.box(0, 0.04, 3.6, 5.2, H + 1.2, 5.3, EG.pale); for (let y = 0.5; y < H + 0.9; y += 0.8) k.box(0, y, 3.6, 5.26, 0.26, 5.36, EG.rock); k.box(0, H + 1.2, 3.6, 5.7, 0.3, 5.8, EG.stoneD);
      k.arch(0, 0.1, 6.34, 3.8, H + 0.7, 0.2, 2.3, 3, EG.pale, { back: C.dark }); k.cyl(0, H + 0.3, 6.5, 0.62, 0.62, 0.12, 14, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 0.3, 6.6, 0.08, 0.42, 0.05, C.dark); k.box(0.14, H + 0.3, 6.6, 0.32, 0.08, 0.05, C.dark);
      k.cyl(0, H + 1.5, 3.6, 2, 2.1, 0.5, 12, EG.pale); dome(k, 0, H + 2, 3.6, 1.95, s >= 5 ? C.gold : EG.turq);
      for (const e of [-1, 1]) { const x = e * (W / 2 - 1); k.box(x, H + 0.35, 3.4, 1.9, 0.9, 1.9, EG.pale); dome(k, x, H + 1.25, 3.4, 0.85, EG.turq); } } },
  shanghai: { ...TR_ROME, stone: '#dfe4e9', base: '#9aa3b0', roof: '#c6ced8', main: '#c8282a', accent: '#19b4d8', flag: '#c8282a', court: ['#b9bdc4', '#9aa0a8', '#d2d5da'], train: ['#f4f6f8', '#c8282a'], sleek: true, livery: [['#1f7a5f', C.white], ['#c8282a', C.white], ['#2f6fc0', C.white]], fleet: [['#1f7a5f', C.white], ['#c8282a', C.white], ['#2f6fc0', C.white]], tree: (k, x, z) => k.palm(x, z, 0.9, 0.04),
    centre(k, s, H, W) {   // a hall of glass under a wave of steel, a line of light along its edge
      k.box(0, 0.04, 3.6, 6.4, 0.3, 5.4, '#9aa3b0'); facade(k, PANE.tower, 6.2, 5.2, 0.34, H + 1.9, '#5d86a8', { z: 3.6 }); k.lit(-0.3, () => k.box(0, 0.34, 6.24, 2.4, 2.2, 0.08, '#cfeaf4')); const n = 8, L = W * 0.5 + 0.4, y = (t) => H + 1.9 + 1.5 * Math.cos(t * 2.6) * (1 - 0.25 * t * t);
      for (let i = 0; i < n; i++) { const a = -1 + 2 * i / n, b = -1 + 2 * (i + 1) / n, P = (t, z, d) => [t * L, y(t) + d, z]; k.quad(P(a, 7.3, 0.22), P(b, 7.3, 0.22), P(b, 0.2, 0.22), P(a, 0.2, 0.22), i % 2 ? '#e6ebf0' : '#d6dde4'); k.quad(P(a, 7.3, 0), P(b, 7.3, 0), P(b, 7.3, 0.22), P(a, 7.3, 0.22), '#f4f7f9'); k.quad(P(a, 0.2, 0), P(b, 0.2, 0), P(b, 7.3, 0), P(a, 7.3, 0), '#aab3bf'); SHINE(k, 1.5, () => k.beam(P(a, 7.36, 0.08), P(b, 7.36, 0.08), 0.09, '#19e3ff')); }
      for (const x of [-L * 0.8, L * 0.8]) for (const z of [6.6, 1]) k.beam([x, 0.1, z], [x * 0.92, y(0.8), z], 0.16, '#c6ced8'); if (s >= 3) neon(k, 0, H + 1.35, 6.3, 4.4, 0.8, '#ff2f8e'); if (s >= 5) SHINE(k, 1.4, () => k.box(0, y(0) + 0.24, 3.6, 5, 0.05, 0.3, '#ff2f8e')); } },
  kyoto: { ...TR_ROME, timber: KY.wood, stone: KY.plaster, base: KY.wood, roof: KY.tile, main: KY.red, accent: KY.red, flag: KY.red, court: ['#dcd8cb', '#a9a89c', '#eeeae0'], train: ['#fbfcfd', '#2f5fb8'], sleek: true, livery: [[KY.red, C.white], ['#2f5fb8', C.white], ['#f0a0b8', C.white]], fleet: [[KY.red, C.white], ['#2f5fb8', C.white], ['#f0a0b8', C.white]], tree: (k, x, z) => k.blossom(x, z, 0.9, 0.04),
    centre(k, s, H, W) {   // a timber hall with two tiled roofs, red posts and lanterns
      for (const e of [-1, 1]) k.jroof(e * W * 0.33, H + 0.35, 3.4, W * 0.3, 6.4, 1.1, KY.tile);
      k.box(0, 0.04, 3.6, 5.6, H + 0.4, 5.2, KY.plaster); for (const x of [-2.8, -1.4, 1.4, 2.8]) k.box(x, 0.04, 6.24, 0.26, H + 0.4, 0.22, KY.red); k.box(0, H - 0.3, 6.24, 5.8, 0.26, 0.24, KY.red); k.box(0, 0.1, 6.24, 2.3, 2.3, 0.1, C.dark);
      k.jroof(0, H + 0.44, 3.6, 7.4, 7.2, 1, KY.tile); k.box(0, H + 1.2, 3.6, 3.6, 1.1, 3.2, KY.plaster); k.jroof(0, H + 2.2, 3.6, 5.6, 5.2, 1.4, s >= 5 ? C.gold : KY.tile); if (s >= 2) for (const x of [-2.1, 2.1]) k.lantern(x, 2.6, 6.7, 0.32);
      if (s >= 3) k.torii(0, 8.9, 5.4, 4, KY.red); } }
};
/* Rome: the ground of the station is that of the town (trGround): paving from the street up to the doors and along the hall, gravel under the tracks up to the ring avenue.
   front = where the forecourt meets the pavement of the street; it reaches a little over it, past the line of grass that lies between the two. The other cities keep their slabs. */
TR_LOOK.rome = { ...TR_ROME, ground: { pave: '#d8bd92', gravel: '#b3a294', earth: ['#cdaa74', '#c39d69'], back: -18.9, side: 10.2, wide: 12.6,
  front: [[12.6, 8.4], [9.4, 9], [7.4, 9.5], [5.7, 10.2], [4.5, 12.2], [3.4, 11.5], [2.4, 10.9], [1.2, 10.3], [0, 10], [-1.2, 10.1], [-2.4, 10.5], [-6, 12.2], [-9.4, 13.6], [-10.2, 12.2], [-11.2, 10.2], [-12.6, 9.2]] } };
const trLook = () => TR_LOOK[CITY.id] || TR_ROME;
/* Flat, empty ground for railways and airports, as points: hills, fields and woods stay away from them */
function transitKeep() {
  const out = []; for (const t of TRANSIT[CITY.id] || []) { const box = t.kind === 'train' && !t.line && !t.rail ? [-9, 9, -300, 4] : t.kind === 'plane' ? [-60, 32, -4, 44] : null; if (box) for (let a = box[0]; a <= box[1]; a += 5) for (let b = box[2]; b <= box[3]; b += 5) out.push(toWorld(t, a, b)); } return out;
}

/* Rounded/chamfered rectangle outline in XZ for forecourts, aprons, and clearings. */
/* Paved ground whose edge runs out in a slope: no step that would show as a dark line. pts at the height y, `out` further at yb. */
function trPaved(k, pts, y, out, yb, col) {
  const n = pts.length, turn = Math.sign(pts.reduce((t, p, i) => { const q = pts[(i + 1) % n]; return t + p[0] * q[1] - q[0] * p[1]; }, 0));
  const N = (a, b) => { const l = Math.hypot(b[0] - a[0], b[1] - a[1]); return [turn * (b[1] - a[1]) / l, -turn * (b[0] - a[0]) / l]; };
  const O = pts.map((p, i) => { const a = N(pts[(i + n - 1) % n], p), b = N(p, pts[(i + 1) % n]), f = out / Math.max(0.4, 1 + a[0] * b[0] + a[1] * b[1]); return [p[0] + (a[0] + b[0]) * f, p[1] + (a[1] + b[1]) * f]; });
  k.slab(pts, y, 0, col); for (let i = 0; i < n; i++) { const j = (i + 1) % n; k.quad([pts[i][0], y, pts[i][1]], [pts[j][0], y, pts[j][1]], [O[j][0], yb, O[j][1]], [O[i][0], yb, O[i][1]], col); }
}
function trChamfer(cx, cz, w, d, c, flatTop = false, flatBot = false) {
  const hw = w / 2, hd = d / 2, ct = flatTop ? 0 : c, cb = flatBot ? 0 : c, pts = [];
  if (ct) pts.push([cx - hw + ct, cz - hd], [cx + hw - ct, cz - hd], [cx + hw, cz - hd + ct]);
  else pts.push([cx - hw, cz - hd], [cx + hw, cz - hd]);
  if (cb) pts.push([cx + hw, cz + hd - cb], [cx + hw - cb, cz + hd], [cx - hw + cb, cz + hd], [cx - hw, cz + hd - cb]);
  else pts.push([cx + hw, cz + hd], [cx - hw, cz + hd]);
  if (ct) pts.push([cx - hw, cz - hd + ct]);
  return pts;
}
/* Irregular low-poly organic patch in XZ, optionally clipped flat against one edge (minZ or maxZ). */
function trBlob(cx, cz, rx, rz, n, seed, wob = 0.22, clip = null) {
  const r = rng(seed), pts = [];
  for (let i = 0; i < n; i++) {
    const a = i / n * Math.PI * 2, q = 1 + (r() - 0.5) * 2 * wob;
    let x = cx + Math.cos(a) * rx * q, z = cz + Math.sin(a) * rz * q;
    if (clip && clip.minZ != null && z < clip.minZ) z = clip.minZ;
    if (clip && clip.maxZ != null && z > clip.maxZ) z = clip.maxZ;
    pts.push([x, z]);
  }
  return pts;
}

/* Flat ground in facets of about `size` metres, cut along the outline pts; paved = it gets the stones, the soft shade and the soft edges of the ground in town (kind 21, tools/town_ground.py). */
function trGround(k, pts, y, color, size, seed, paved, jitter = 0.035) {
  const r = rng(seed), own = [k.rand, k.jitter], from = k.tags.length, xs = pts.map((p) => p[0]), zs = pts.map((p) => p[1]), x0 = Math.min(...xs) - size, z0 = Math.min(...zs) - size, n = Math.ceil((Math.max(...xs) - x0) / size) + 1, m = Math.ceil((Math.max(...zs) - z0) / size) + 1;
  const at = []; for (let j = 0; j <= m; j++) for (let i = 0; i <= n; i++) at.push([x0 + (i + (r() - 0.5) * 0.6) * size, z0 + (j + (r() - 0.5) * 0.6) * size]);
  const cut = (list, a, b) => { const out = [], s = (p) => (b[0] - a[0]) * (p[1] - a[1]) - (b[1] - a[1]) * (p[0] - a[0]); list.forEach((p, i) => { const q = list[(i + 1) % list.length], u = s(p), v = s(q); if (u >= 0) out.push(p); if (u >= 0 !== v >= 0) out.push([p[0] + (q[0] - p[0]) * u / (u - v), p[1] + (q[1] - p[1]) * u / (u - v)]); }); return out; };
  const face = (a, b, c) => { let q = pts; for (const [e, f] of [[a, b], [b, c], [c, a]]) if (q.length) q = cut(q, e, f); if (q.length > 2 && Math.abs(q.reduce((t, p, i) => { const o = q[(i + 1) % q.length]; return t + p[0] * o[1] - o[0] * p[1]; }, 0)) > 0.004) k.slab(q, y, 0, color); };
  k.rand = r; k.jitter = jitter;
  for (let j = 0; j < m; j++) for (let i = 0; i < n; i++) { const a = at[j * (n + 1) + i], b = at[j * (n + 1) + i + 1], c = at[(j + 1) * (n + 1) + i + 1], d = at[(j + 1) * (n + 1) + i]; if (r() < 0.5) { face(a, b, c); face(a, c, d); } else { face(a, b, d); face(b, c, d); } }
  if (paved) for (let i = from; i < k.tags.length; i++) k.tags[i] = 21 * 1048576;
  [k.rand, k.jitter] = own;
}
/* embankment and three tracks, running out to the horizon */
function buildRails(k) {
  const far = -300, start = 0.6;
  /* Blended gravel bed extending cleanly beneath the station platforms. */
  k.quad([-8.4, 0.06, start], [8.4, 0.06, start], [8.4, 0.06, far], [-8.4, 0.06, far], '#b3a294');
  for (let z = start; z > far + 10; z -= 14) {
    k.quad([-8.2, 0.068, z - 2], [-3.2, 0.068, z - 2], [-3.2, 0.068, z - 10], [-8.2, 0.068, z - 10], z % 28 === 0 ? '#a89789' : '#bfb0a1');
    k.quad([3.0, 0.068, z - 5], [8.1, 0.068, z - 5], [8.1, 0.068, z - 13], [3.0, 0.068, z - 13], z % 28 === 0 ? '#bfb0a1' : '#a89789');
  }
  /* Tapered grassy embankment slopes matching the Tuscan meadow palette. */
  for (const s of [-1, 1]) {
    k.quad([s * 8.4, 0.06, start], [s * 8.4, 0.06, far], [s * 11.4, -1.6, far], [s * 11.4, -1.6, start], trLook().slope);
    k.quad([s * 8.4, 0.062, start], [s * 9.3, -0.25, start], [s * 9.3, -0.25, far], [s * 8.4, 0.062, far], '#a19584');
  }
  for (const x of [-5, 0, 5]) { for (const r of [-0.62, 0.62]) k.box(x + r, 0.12, (far + 1) / 2, 0.12, 0.14, -far + 1, '#6d6a78'); for (let z = 0; z > -130; z -= 1.3) k.quad([x - 1, 0.115, z], [x + 1, 0.115, z], [x + 1, 0.115, z - 0.42], [x - 1, 0.115, z - 0.42], '#86604a'); }
  for (let z = -22; z > -130; z -= 16) { for (const x of [-7.6, 7.6]) k.cyl(x, 0, z, 0.08, 0.12, 4.4, 5, TR.dark); k.box(0, 4.3, z, 15.4, 0.14, 0.14, TR.dark); }
}
function buildScaffold(k, x) { for (const a of [-3, 0, 3]) for (const z of [-1, 1]) k.cyl(x + a, 0, z, 0.08, 0.08, 3.4, 5, C.wood); for (const y of [1.2, 2.4]) k.box(x, y, 0, 6.6, 0.12, 2.4, C.ochre); }
/* A window of the station: frame, sill and glazing bars before the pane, with lattice in Japan. y = its sill */
function trWindow(k, x, y, w, h, L, awning) {
  const frame = L.timber || TR.trim;
  k.box(x, y - 0.08, 0.05, w + 0.24, h + 0.18, 0.08, frame); k.lit(dusk(0.02, 0.6), () => k.box(x, y, 0.08, w, h, 0.06, '#4b6f86'));
  if (L.timber) { for (let i = 1; i < 4; i++) k.box(x + (i / 4 - 0.5) * w, y, 0.12, 0.05, h, 0.05, frame); for (const q of [0.33, 0.7]) k.box(x, y + h * q, 0.12, w, 0.05, 0.05, frame); }
  else { k.box(x, y, 0.12, 0.06, h, 0.05, frame); k.box(x, y + h * 0.66, 0.12, w, 0.06, 0.05, frame); k.box(x, y - 0.14, 0.13, w + 0.34, 0.09, 0.24, TR.trim); k.box(x, y + h + 0.08, 0.1, w + 0.3, 0.1, 0.18, TR.trim); }
  if (awning) k.quad([x - w / 2 - 0.12, y + h + 0.04, 0.1], [x - w / 2 - 0.12, y + h - 0.3, 0.62], [x + w / 2 + 0.12, y + h - 0.3, 0.62], [x + w / 2 + 0.12, y + h + 0.04, 0.1], L.timber ? KY.tile : L.main);
}
function buildTermini(k, s) {
  const L = trLook(), G = L.ground;
  k.ao = false;
  if (G) trGround(k, [[-8, G.back], [8, G.back], [8, 0.7], [-8, 0.7]], 0.101, G.gravel, 1.7, 71, false, 0.03);
  if (s < 0) {
    if (G) {      // trodden earth that peters out between the stones
      trGround(k, trBlob(0, 4.4, 12.2, 4.9, 22, 41, 0.12, { maxZ: 9.3 }), 0.054, G.earth[0], 1.6, 72, true); trGround(k, trBlob(-0.6, 4.2, 8.6, 3.2, 18, 42, 0.16), 0.07, G.earth[1], 1.5, 73, true);
    } else {
    /* Organic construction clearing flush along the street fence, layered above city paving (0.048) and below ballast (0.06). */
    k.slab(trBlob(0, 2.6, 12.6, 7.6, 16, 41, 0.16, { maxZ: 9.6 }), 0.049, 0, '#bc9059');
    k.slab(trBlob(-1.5, 2.4, 9.2, 5.4, 14, 42, 0.2, { maxZ: 9.2 }), 0.053, 0, '#ae824d');
    k.slab(trBlob(-5.5, 4.8, 3.4, 2.2, 9, 43, 0.22), 0.056, 0, '#d6bc8e');
    k.slab(trBlob(6.2, 3.8, 2.8, 2.1, 8, 44, 0.22), 0.056, 0, '#cfb282');
    }
    k.ao = true;
    /* rubble and scaffold stand in the clearing between the street fence and where the tracks begin (z < 0.6) */
    k.rubble(-7, 5.4, 2.6, 9, C.trav); k.rubble(7, 5, 2.4, 8, C.travDark); k.at(0, 0, 5.2, 0, () => buildScaffold(k, 0));
    for (const x of [-11.4, -5.7, 0, 5.7, 11.4]) k.box(x, 0, 9.6, 0.2, 1, 0.2, C.wood);
    for (const y of [0.35, 0.75]) k.box(0, y, 9.6, 23, 0.14, 0.1, y > 0.5 ? C.red : C.white);
    return;
  }
  const H = 3 + Math.min(3, s) * 0.55 + (s > 3 ? 0.6 : 0), W = 15 + Math.min(4, s) * 2.2, gold = s >= 5, metal = gold ? C.gold : TR.steel;
  const long = 14 + s;
  if (G) { const o = [[-G.side, G.back], [-G.side, 0.8], [-G.wide, 1.6]].concat(G.front.slice().reverse(), [[G.wide, 1.6], [G.side, 0.8], [G.side, G.back]]);
    trGround(k, o, 0.086, G.pave, 2.1, 74, true, 0.045);
  } else {
  /* Shaped travertine forecourt hugging the head house and meeting the street sidewalk cleanly. */
  const pW = W + 3.6;
  k.slab(trChamfer(0, 5.5, pW, 8.2, 2.2, false, true), 0.052, 0.05, L.court[0], L.court[1]);
  k.slab(trChamfer(0, 5.7, pW - 1.2, 7.2, 1.8, false, true), 0.058, 0, L.court[2]);
  for (let i = -3; i <= 3; i++) k.slab(trBlob(i * (pW / 8.5), 7.6 + (i % 2) * 0.45, 1.2, 0.65, 6, 60 + i, 0.2), 0.064, 0, i % 2 ? L.court[0] : '#fbf6ea');
  /* Narrow travertine footing beside the track platforms so meadow grass meets the station edge naturally. */
  k.slab(trChamfer(0, 1.2 - long / 2, 19.6, long + 1.2, 1.4, false, true), 0.044, 0.04, '#c8b8a2', L.edge);
  }
  k.ao = true;
  /* head house: a travertine front with a clock in the middle */
  k.box(0, 0.04, 3.4, W, H, 5, L.stone); k.box(0, 0.04, 3.4, W + 0.2, 0.5, 5.2, L.base); k.box(0, H, 3.4, W + 0.6, 0.35, 5.6, gold ? C.gold : TR.trim); const n = Math.round(W / 1.9);
  if (gold) k.box(0, H - 0.22, 3.4, W + 0.36, 0.22, 5.36, TR.trim);
  const face = (wide, cx, cz, ry, bays, low) => k.at(cx, 0, cz, ry, () => {      // one side of it: what stands out of the wall, and its windows
    const at = (i) => (i / bays - 0.5) * wide;
    if (L.timber) { for (let i = 0; i <= bays; i++) k.box(at(i), 0.5, 0.02, 0.16, H - 0.5, 0.12, L.timber); for (const y of [2.42, H - 0.2]) k.box(0, y, 0.03, wide, 0.16, 0.14, L.timber); }
    else { for (const x of [-wide / 2 + 0.18, wide / 2 - 0.18]) for (let y = 0.5; y < H - 0.4; y += 0.62) k.box(x, y, 0.02, 0.5, 0.42, 0.12, TR.trim); if (H > 4) k.box(0, 2.46, 0.04, wide, 0.14, 0.2, TR.trim); }
    for (let i = 0; i < bays; i++) { const x = (at(i) + at(i + 1)) / 2; if (low && Math.abs(x) < 2.6) continue; trWindow(k, x, 0.62, Math.min(1.1, wide / bays - 0.5), 1.45, L, low); if (H > 4) trWindow(k, x, 2.86, Math.min(0.9, wide / bays - 0.6), H - 3.35, L, false); }
  });
  face(W, 0, 5.9, 0, n, true); for (const e of [-1, 1]) face(5, e * W / 2, 3.4, e * Math.PI / 2, 3, false);
  if (L.centre) L.centre(k, s, H, W); else { for (const x of [-1, 1]) k.box(x * W * 0.32, H + 0.35, 3.4, W * 0.22, 0.4, 3, TR.glass);
  k.box(0, 0.04, 3.6, 4.2, H + 1.3, 5.3, '#e9b26c'); k.gable(0, H + 1.34, 3.6, 4.6, 1, 5.5, gold ? C.gold : C.terra); k.cyl(0, H + 0.4, 6.24, 0.78, 0.78, 0.14, 16, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 0.4, 6.42, 0.09, 0.55, 0.05, C.dark); k.box(0.17, H + 0.4, 6.42, 0.42, 0.09, 0.05, C.dark); k.box(0, 0.1, 6.24, 2.4, 2.2, 0.12, C.dark); }
  if (s >= 3) k.box(0, 2.66, 8.6, W + 0.1, 0.18, 0.12, L.timber || L.main);
  if (s >= 3) for (let i = 0; i < 12; i++) { const a = (i / 12 - 0.5) * W, b = ((i + 1) / 12 - 0.5) * W; k.quad([a, 3.3, 6], [b, 3.3, 6], [b, 2.75, 8.6], [a, 2.75, 8.6], L.timber ? (i % 2 ? KY.tile : '#4d5e7c') : i % 2 ? TR.steel : TR.trim); if (i % 2) k.beam([a, 3.24, 6], [a, 2.69, 8.6], 0.1, L.timber || TR.dark); if (i % 3 === 1) k.cyl(a, 0.04, 8.2, 0.09, 0.09, 2.8, 5, TR.dark); }
  const lx = Math.min(11.6, W / 2 + 1.1); for (const x of [-lx, lx]) { k.lamp(x, 8.6, 2.8, 0.04); if (s >= 2) L.tree(k, x, 5.6); }
  /* platforms beside the tracks, under shelters at first, later under one glass hall */
  for (const x of [-7.6, -2.5, 2.5, 7.6]) { const wd = Math.abs(x) > 5 ? 1.6 : 2.6; k.box(x, 0.04, 1 - long / 2, wd, 0.62, long, '#d9c9ae'); k.box(x, 0.64, 1 - long / 2, wd + 0.1, 0.05, long + 0.1, TR.trim); k.lamp(x, 1.6 - long, 2, 0.66); }
  if (s < 2) for (const x of [-2.5, 2.5]) { const l = 6 + s * 3; for (let z = 0; z <= l; z += 3) k.cyl(x, 0.66, -z, 0.09, 0.09, 2.2, 5, L.main); k.gable(x, 2.8, -l / 2, 3.2, 0.7, l + 1, L.roof); }
  else {
    const l = [0, 0, 7.5, 11, 12.5, 13.5][s], r = 9.4, up = [0, 0, 4.4, 5.2, 6.4, 7.4][s], N = 10, bays = Math.round(l / 1.8), P = (i, z, g = 0) => { const a = Math.PI * i / N; return [-Math.cos(a) * (r + g), 0.9 + Math.sin(a) * (up + g), z]; }, at = (b) => 0.9 - b * l / bays;
    for (let b = 0; b < bays; b++) for (let i = 0; i < N; i++) if (i !== 4 && i !== 5) k.lit(-1.25, () => k.quad(P(i, at(b)), P(i + 1, at(b)), P(i + 1, at(b + 1)), P(i, at(b + 1)), i % 2 ? TR.glass : '#b8e4f0'));   // open along the top, so the trains can be seen
    for (let b = 0; b <= bays; b++) for (let i = 0; i < N; i++) k.beam(P(i, at(b), 0.08), P(i + 1, at(b), 0.08), b === 0 || b === bays ? 0.24 : 0.13, metal); for (const i of [2, 4, 6, 8]) k.beam(P(i, 0.9, 0.1), P(i, 0.9 - l, 0.1), 0.15, metal); for (const x of [-r, r]) k.box(x, 0.04, 0.9 - l / 2, 0.5, 1, l, TR.stone);
  }
  if (s >= 4) for (const x of [-W / 2 + 0.8, W / 2 - 0.8]) k.flag(x, H + 0.35, 5, 2.4, L.flag, { stripe: C.white }); if (gold) for (const x of [-4.4, 4.4]) k.statue(x, H + 0.35, 5.2, 1.1, C.gold, { pose: 'raise', wings: C.gold });
  k.mark(0, 2.6, 8.5, '#ffd08a', 1.5); if (s >= 2) k.mark(0, 4, -4, '#ffe2ae', 2);
}
/* A face that looks away from the point c, whatever the order of its corners. */
function trFace(k, P, col, c) {
  const [a, b, d] = [P[0], P[1], P[P.length - 1]], u = [0, 1, 2].map((i) => b[i] - a[i]), v = [0, 1, 2].map((i) => d[i] - a[i]);
  const n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], out = n.reduce((t, e, i) => t + e * (P.reduce((q, r) => q + r[i], 0) / P.length - c[i]), 0), Q = out < 0 ? [...P].reverse() : P, t = [];
  for (let i = 1; i < Q.length - 1; i++) t.push(...Q[0], ...Q[i], ...Q[i + 1]);
  k.raw(t, col);
}
/* A round body along z: rings = [z, height of its middle, radius], colour(i, a) = of the face behind ring i whose middle stands at the angle a (90 = top). */
function trHull(k, x, rings, seg, colour) {
  for (let i = 0; i < rings.length - 1; i++) for (let j = 0; j < seg; j++) {
    const P = (q, e) => { const [z, y, r] = rings[q], a = e / seg * Math.PI * 2; return [x + Math.cos(a) * r, y + Math.sin(a) * r, z]; }, m = [x, (rings[i][1] + rings[i + 1][1]) / 2, (rings[i][0] + rings[i + 1][0]) / 2], col = colour(i, (j + 0.5) / seg * 360);
    const f = () => trFace(k, [P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j)], col, m); if (col === TR.pane) k.lit(-0.9, f); else f();
  }
}
/* A wing: a, b = [x, y, front, back] at its root and its tip, thick there and thin here. up = it stands (the fin): then the thickness goes along x. */
function trWing(k, a, b, ta, tb, col, up) {
  const P = (q, t, f) => up ? [q[0] + t, q[1], f] : [q[0], q[1] + t, f], A = [P(a, ta, a[2] - 0.12), P(a, ta, a[3]), P(a, -ta, a[3]), P(a, -ta, a[2] - 0.12), P(a, 0, a[2])], B = [P(b, tb, b[2] - 0.08), P(b, tb, b[3]), P(b, -tb, b[3]), P(b, -tb, b[2] - 0.08), P(b, 0, b[2])];
  const c = [0, 1, 2].map((i) => (A[0][i] + A[2][i] + B[0][i] + B[2][i]) / 4);
  for (let i = 0; i < 5; i++) trFace(k, [A[i], A[(i + 1) % 5], B[(i + 1) % 5], B[i]], col, c);
  trFace(k, B, col, c);
}
const trWheel = (k, x, z, r, w) => { k.cyl(x + w / 2, r, z, r, r, w, 9, TR.dark, { rz: Math.PI / 2 }); k.cyl(x + w / 2 + 0.012, r, z, r * 0.5, r * 0.5, w + 0.024, 6, '#c9d2da', { rz: Math.PI / 2 }); };
function buildPlane(k, main = TR.green, tail = TR.red) {   // nose towards +z, wheels at y = 0: the main ones at z = -0.6 (WHEELS in scripts/flight.gd)
  const grey = '#cfd7de', steel = '#aab6c1', ao = k.ao; k.ao = false;
  trHull(k, 0, [[4.36, 0.98, 0.03], [4.2, 1, 0.21], [3.84, 1.05, 0.39], [3.36, 1.1, 0.53], [2.6, 1.15, 0.62], [-3, 1.15, 0.62], [-4.1, 1.23, 0.55], [-5.5, 1.42, 0.37], [-6.75, 1.6, 0.15], [-6.95, 1.63, 0.05]], 14, (i, a) =>
    i === 2 && a > 38 && a < 142 ? TR.pane : i >= 6 ? main : a > 205 && a < 335 ? grey : C.white);
  k.box(0, 0.5, -0.35, 1.0, 0.42, 3.4, grey, { taper: 0.9 });      // where the wings go through
  for (const e of [-1, 1]) {
    for (const [z, d] of [[1.55, 5.2]]) k.box(e * (z > 0 ? 0.6 : 0.575), 0.98, z - 1.5 * (z > 0), 0.05, 0.11, d + (z > 0 ? 0.8 : 0), main);
    const on = (z, w, a0, a1, n, r, col) => { for (let i = 0; i < n; i++) { const Q = (t, q) => { const a = (a0 + (a1 - a0) * t / n) * Math.PI / 180; return [e * Math.cos(a) * r, 1.15 + Math.sin(a) * r, q]; }; trFace(k, [Q(i, z - w), Q(i, z + w), Q(i + 1, z + w), Q(i + 1, z - w)], col, [0, 1.15, z]); } };   // lies on the hull, from one angle to the other
    for (let i = 0; i < 13; i++) if (i !== 1 && i < 12) k.lit(-1.4, () => on(2.35 - i * 0.42, 0.085, 6, 24, 1, 0.632, '#5f9ab2'));
    for (const z of [1.92, -2.7]) { on(z, 0.17, -24, 42, 3, 0.63, '#93a0ac'); on(z, 0.14, -21, 39, 3, 0.638, '#f8fafb'); k.lit(-1.4, () => on(z, 0.06, 10, 24, 1, 0.645, '#5f9ab2')); }
    // wing, its flaps and the turned up tip
    trWing(k, [e * 0.42, 0.86, 1.25, -0.95], [e * 5, 1.3, -1.72, -2.2], 0.13, 0.045, '#eef2f5'); trWing(k, [e * 0.7, 0.88, -0.72, -1.3], [e * 4.6, 1.26, -2.0, -2.42], 0.07, 0.03, steel);
    trWing(k, [e * 5, 1.27, -1.72, -2.25], [e * 5.16, 1.92, -2.28, -2.52], 0.05, 0.025, main, true);
    k.lit(-2.4, () => { k.ball(e * 5.03, 1.34, -1.78, 0.07, e > 0 ? '#ff5a4a' : '#5be08a', { detail: 0 }); k.box(e * 0.72, 0.84, 1.03, 0.16, 0.1, 0.08, '#fff6da'); });
    // engine: a bright lip, the fan in the dark, the hot end
    trHull(k, e * 1.95, [[0.72, 0.68, 0.27], [0.8, 0.68, 0.33], [0.62, 0.68, 0.38], [-0.25, 0.68, 0.37], [-0.72, 0.7, 0.26], [-0.7, 0.7, 0.16], [-1.08, 0.71, 0.04]], 10, (i) => i < 2 ? '#e8edf1' : i < 4 ? main : i === 4 ? TR.dark : steel);
    k.cyl(e * 1.95, 0.68, 0.64, 0.3, 0.3, 0.03, 10, '#2e3743', { rx: Math.PI / 2 }); for (let i = 0; i < 4; i++) { const a = i * Math.PI / 4 + 0.2, u = Math.cos(a) * 0.27, v = Math.sin(a) * 0.27; k.beam([e * 1.95 - u, 0.68 - v, 0.68], [e * 1.95 + u, 0.68 + v, 0.68], 0.06, '#77838f', 0.02); } k.cyl(e * 1.95, 0.68, 0.68, 0, 0.09, 0.13, 6, C.white, { rx: Math.PI / 2 });
    k.box(e * 1.95, 0.9, -0.3, 0.1, 0.11, 1.0, grey);
    trWing(k, [e * 0.2, 1.55, -5.35, -6.45], [e * 1.95, 1.74, -6.3, -6.8], 0.06, 0.03, '#eef2f5');
    k.beam([e * 0.62, 0.8, -0.5], [e * 0.72, 0.2, -0.6], 0.09, steel); k.box(e * 0.86, 0.36, -0.58, 0.03, 0.34, 0.42, grey); for (const x of [0.62, 0.8]) trWheel(k, e * x, -0.6, 0.2, 0.1);
  }
  trWing(k, [0, 1.62, -4.05, -6.55], [0, 2.55, -5.35, -6.72], 0.1, 0.065, main, true); trWing(k, [0, 2.55, -5.35, -6.72], [0, 3.38, -6.3, -6.95], 0.065, 0.035, tail, true);
  k.lit(-2.4, () => { k.ball(0, 1.8, 0.3, 0.08, '#ff5a4a', { detail: 0 }); k.ball(0, 1.63, -6.98, 0.06, '#fff6da', { detail: 0 }); });
  k.beam([0, 0.75, 2.2], [0, 0.17, 2.3], 0.08, steel); for (const x of [-0.07, 0.07]) trWheel(k, x, 2.3, 0.16, 0.08); k.box(0, 1.76, 1.3, 0.04, 0.16, 0.3, steel); k.ao = ao;
}
/* What drives about on an apron. All stand on y = 0 with their front towards +z. */
function apronWheels(k, w, zs, r = 0.17) { for (const z of zs) for (const e of [-1, 1]) trWheel(k, e * w, z, r, 0.13); }
function apronTug(k, col) {   // low, heavy, with an open cab
  k.box(0, 0.16, 0, 0.78, 0.3, 1.5, col); k.box(0, 0.46, 0.45, 0.7, 0.14, 0.56, col, { taper: 0.9 }); k.box(0, 0.1, 0.78, 0.8, 0.2, 0.1, TR.dark); k.box(0, 0.1, -0.78, 0.8, 0.2, 0.1, TR.dark); k.box(0, 0.3, 0, 0.8, 0.05, 1.52, C.white);
  k.box(0, 0.46, -0.22, 0.42, 0.16, 0.3, TR.dark); k.box(0, 0.6, -0.36, 0.42, 0.26, 0.07, TR.dark); k.beam([0, 0.55, 0.16], [0, 0.76, 0.02], 0.035, TR.dark); k.torus(0, 0.76, 0.02, 0.1, 0.022, 7, TR.dark, { rx: -0.9 });
  for (const x of [-0.33, 0.33]) { k.beam([x, 0.46, 0.2], [x, 1.08, 0.1], 0.04, TR.dark); k.beam([x, 0.46, -0.6], [x, 1.08, -0.55], 0.04, TR.dark); } k.box(0, 1.08, -0.22, 0.78, 0.05, 0.82, C.white); k.lit(0.5, () => k.cyl(0, 1.13, -0.4, 0.05, 0.06, 0.1, 6, '#ffa52e'));
  k.lit(-2.2, () => { for (const x of [-0.26, 0.26]) k.box(x, 0.34, 0.82, 0.13, 0.09, 0.04, '#fff2c4'); }); apronWheels(k, 0.37, [0.48, -0.48]); k.beam([0, 0.2, -0.75], [0, 0.18, -1.05], 0.05, TR.dark);
}
const BAGS = ['#c25b4a', '#3f6fa8', '#d9a441', '#57606b', '#4f8f6a', '#8a5a8f', '#a9744a'];
function apronCart(k, col, n) {   // luggage under a roof
  k.box(0, 0.24, 0, 0.74, 0.07, 1.1, '#8a96a3'); for (const x of [-0.34, 0.34]) for (const z of [-0.5, 0.5]) k.beam([x, 0.3, z], [x, 0.98, z], 0.035, '#8a96a3'); k.box(0, 0.98, 0, 0.8, 0.05, 1.16, col); apronWheels(k, 0.34, [0.34, -0.34], 0.12); k.beam([0, 0.24, 0.55], [0, 0.2, 0.82], 0.04, TR.dark);
  for (let i = 0; i < n; i++) k.box(-0.18 + (i % 2) * 0.36, 0.31 + (i > 5 ? 0.24 : 0), -0.34 + Math.floor(i % 6 / 2) * 0.34, 0.3, 0.2 + (i * 7 % 3) * 0.03, 0.26, BAGS[(i * 3 + n) % 7], { ry: (i * 5 % 7 - 3) * 0.05 });
}
function apronCab(k, z, col) {   // of a lorry, its front at z
  k.box(0, 0.24, z - 0.36, 0.86, 0.42, 0.72, col); k.lit(-0.7, () => k.box(0, 0.66, z - 0.4, 0.8, 0.38, 0.6, '#5f9ab2', { taper: 0.88 })); k.box(0, 1.03, z - 0.42, 0.74, 0.05, 0.56, C.white); k.box(0, 0.14, z - 0.02, 0.9, 0.16, 0.1, TR.dark); k.box(0, 0.4, z + 0.005, 0.5, 0.12, 0.02, TR.dark);
  for (const x of [-0.41, 0.41]) k.box(x, 0.68, z - 0.42, 0.03, 0.34, 0.05, C.white); k.lit(-2.2, () => { for (const x of [-0.33, 0.33]) k.box(x, 0.4, z + 0.01, 0.14, 0.11, 0.03, '#fff2c4'); }); k.lit(0.5, () => k.cyl(0, 1.08, z - 0.4, 0.05, 0.06, 0.09, 6, '#ffa52e'));
}
function apronTanker(k, col) {
  k.box(0, 0.22, -0.1, 0.66, 0.12, 2.9, TR.dark); apronCab(k, 1.45, col); trHull(k, 0, [[0.6, 0.78, 0.05], [0.56, 0.78, 0.36], [0.42, 0.78, 0.43], [-1.42, 0.78, 0.43], [-1.56, 0.78, 0.36], [-1.6, 0.78, 0.05]], 12, (i, a) => i === 2 && (a < 22 || a > 338 || (a > 158 && a < 202)) ? col : '#eef2f5');
  for (const z of [0.25, -0.5, -1.25]) k.cyl(0, 0.78, z, 0.445, 0.445, 0.05, 12, '#b9c4ce', { rx: Math.PI / 2 }); k.box(0, 1.2, -0.5, 0.3, 0.05, 1.5, '#8a96a3'); for (const z of [0, -0.95]) k.cyl(0, 1.22, z, 0.1, 0.12, 0.08, 7, '#8a96a3');
  for (const e of [-1, 1]) { k.box(e * 0.42, 0.26, -0.55, 0.14, 0.22, 0.7, col); k.beam([e * 0.24, 0.3, -1.62], [e * 0.24, 1.2, -1.58], 0.03, '#8a96a3'); } for (let i = 0; i < 4; i++) k.box(0, 0.42 + i * 0.2, -1.61, 0.48, 0.03, 0.03, '#8a96a3'); apronWheels(k, 0.38, [1.0, -0.75, -1.18], 0.2);
}
function apronStairs(k, col) {   // steps on a lorry, up to the door of a plane behind it
  k.box(0, 0.22, 0, 0.7, 0.12, 2.6, TR.dark); apronCab(k, 1.3, col); for (let i = 0; i < 9; i++) k.box(0, 0.34 + i * 0.09, 0.4 - i * 0.17, 0.62, 0.05, 0.2, i % 2 ? '#dfe6ec' : '#c3ced8'); k.box(0, 1.12, -1.25, 0.72, 0.06, 0.4, '#dfe6ec');
  for (const e of [-1, 1]) { trFace(k, [[e * 0.33, 0.3, 0.5], [e * 0.33, 0.42, 0.5], [e * 0.33, 1.18, -1.05], [e * 0.33, 0.98, -1.05]], col, [0, 0.7, -0.2]); k.beam([e * 0.33, 0.75, 0.45], [e * 0.33, 1.5, -1.0], 0.035, C.white); k.beam([e * 0.33, 1.5, -1.0], [e * 0.33, 1.5, -1.42], 0.035, C.white); for (const [z, y] of [[0.4, 0.36], [-0.3, 0.72], [-1.0, 1.12], [-1.4, 1.12]]) k.beam([e * 0.33, y, z], [e * 0.33, y + 0.4, z], 0.03, C.white); k.beam([e * 0.28, 0.3, -1.0], [e * 0.28, 1.1, -1.2], 0.06, '#8a96a3'); }
  apronWheels(k, 0.36, [0.88, -0.8], 0.19);
}
function apronFollowMe(k) {   // the little car that shows a plane its way, with a board on its roof
  k.box(0, 0.2, 0, 0.84, 0.3, 1.8, '#f6c21f'); k.box(0, 0.5, -0.12, 0.76, 0.3, 1.0, '#5f9ab2', { taper: 0.82 }); k.box(0, 0.79, -0.12, 0.62, 0.04, 0.8, '#f6c21f'); k.box(0, 0.83, -0.12, 0.7, 0.3, 0.08, TR.dark); k.lit(-1.6, () => k.box(0, 0.88, -0.17, 0.6, 0.2, 0.03, '#ffd54a'));
  for (let i = 0; i < 6; i++) for (const e of [-1, 1]) k.box(e * 0.425, 0.3, -0.72 + i * 0.29, 0.012, 0.13, 0.145, i % 2 ? TR.dark : '#f6c21f'); k.box(0, 0.16, 0.9, 0.8, 0.14, 0.08, TR.dark); k.box(0, 0.16, -0.9, 0.8, 0.14, 0.08, TR.dark); k.lit(-2.2, () => { for (const x of [-0.3, 0.3]) k.box(x, 0.36, 0.905, 0.15, 0.09, 0.03, '#fff2c4'); }); apronWheels(k, 0.38, [0.55, -0.55]);
}
function apronPush(k, col) {   // pushes planes back: flat enough to get under a nose, the wheel of which stands in the fork at its back (scripts/flight.gd)
  k.box(0, 0.13, 0.3, 0.96, 0.27, 1.5, col); for (const e of [-1, 1]) { k.box(e * 0.33, 0.1, -0.78, 0.28, 0.2, 0.75, col); k.box(e * 0.33, 0.3, -0.78, 0.2, 0.02, 0.6, TR.dark); k.box(e * 0.485, 0.2, 0.3, 0.012, 0.07, 1.4, C.white); }
  for (let i = 0; i < 6; i++) k.box(-0.4 + i * 0.16, 0.15, 1.055, 0.08, 0.16, 0.02, i % 2 ? TR.dark : '#f6c21f'); k.box(0, 0.4, 0.05, 0.56, 0.03, 0.7, TR.dark); k.box(0.24, 0.4, 0.72, 0.36, 0.06, 0.4, TR.dark); k.box(0.24, 0.42, 0.62, 0.26, 0.14, 0.2, '#4f79a8'); k.ball(0.24, 0.6, 0.64, 0.075, '#e8b48f', { detail: 0 }); k.dome(0.24, 0.61, 0.64, 0.085, 0.07, 6, '#f6c21f', { rings: 2 });
  k.lit(0.5, () => k.cyl(-0.3, 0.4, 0.8, 0.05, 0.06, 0.09, 6, '#ffa52e')); k.lit(-2.2, () => { for (const x of [-0.33, 0.33]) k.box(x, 0.32, 1.05, 0.15, 0.07, 0.03, '#fff2c4'); }); apronWheels(k, 0.44, [0.72, -0.82], 0.15);
}
function apronTrain(k, col, carts) { apronTug(k, col); for (let i = 0; i < carts; i++) k.at(0, 0, -1.75 - i * 1.42, 0, () => apronCart(k, i % 2 ? col : C.white, 4 + (i * 3 + carts) % 5)); }
/* The number at the end of a runway, 2.6 m high, made of bars; to = which way (along x) the plane goes that reads it. */
function runwayNumber(k, text, x, to) {
  const on = { 0: 'abcdef', 2: 'abged', 7: 'abc', 9: 'abcdfg' }, bars = { a: [1.15, 0, 1], d: [-1.15, 0, 1], g: [0, 0, 1], b: [0.575, 0.5, 0], c: [-0.575, 0.5, 0], e: [-0.575, -0.5, 0], f: [0.575, -0.5, 0] };
  [...text].forEach((n, i) => { for (const q of on[n]) { const [up, side, flat] = bars[q]; k.box(x + to * up, 0.12, 27 + to * ((i - 0.5) * 1.9 + side), flat ? 0.3 : 1.45, 0.04, flat ? 1.3 : 0.3, C.white); } });
}
/* ---------- The terminals. W long (x), 7.4 deep, H high, their front with the door at z = -3.7, planes at the back. Nothing solid stands in front of the door,
   so that one sees who comes out. ---------- */
const GLYPH = { A: [[0, 0, 1, 3, 2, 0], [0.4, 1.1, 1.6, 1.1]], B: [[0, 0, 0, 3, 1.6, 3, 1.6, 1.6, 0, 1.6], [1.6, 1.6, 2, 1.4, 2, 0, 0, 0]], C: [[2, 3, 0, 3, 0, 0, 2, 0]], D: [[0, 0, 0, 3, 1.3, 3, 2, 2.2, 2, 0.8, 1.3, 0, 0, 0]], E: [[2, 3, 0, 3, 0, 0, 2, 0], [0, 1.6, 1.6, 1.6]], F: [[2, 3, 0, 3, 0, 0], [0, 1.6, 1.6, 1.6]], G: [[2, 3, 0, 3, 0, 0, 2, 0, 2, 1.5, 1.1, 1.5]], I: [[1, 0, 1, 3]], K: [[0, 0, 0, 3], [2, 3, 0, 1.4, 2, 0]], O: [[0, 0, 0, 3, 2, 3, 2, 0, 0, 0]], P: [[0, 0, 0, 3, 2, 3, 2, 1.5, 0, 1.5]], R: [[0, 0, 0, 3, 2, 3, 2, 1.6, 0, 1.6], [0.9, 1.6, 2, 0]], V: [[0, 3, 1, 0, 2, 3]], X: [[0, 0, 2, 3], [0, 3, 2, 0]] };
/* The three letters of an airport standing on its roof, turned (ry) to where the camera looks from: 0 = to be read from +z; u = a third of their height */
function airLetters(k, text, px, y, pz, ry, u, col) { k.at(px, 0, pz, ry, () => {
  const x = 0, z = 0, dir = 1;
  k.box(x, y - 0.1, z, text.length * 3 * u + 0.2, 0.1, 0.2, TR.steel);
  k.lit(-0.8, () => [...text].forEach((g, i) => { const at = (i - (text.length - 1) / 2) * 3 * u - u; for (const l of GLYPH[g]) for (let j = 0; j + 3 < l.length; j += 2) k.beam([x + dir * (at + l[j] * u), y + l[j + 1] * u + 0.05, z], [x + dir * (at + l[j + 2] * u), y + l[j + 3] * u + 0.05, z], u * 0.46, col, 0.2); }));
}); }
/* A roof drawn as a line [z, y] from the front to the back and led along x, in stripes of two colours, with a rim all round */
function airRoof(k, W, line, a, b, rim, n = Math.round(W / 2.4), bow = () => 0, pane = () => false) {
  for (let i = 0; i < n; i++) { const x = -W / 2 + W * i / n, q = x + W / n, u = bow(x / W * 2), v = bow(q / W * 2); for (let j = 0; j + 1 < line.length; j++) { const [z, y] = line[j], [t, h] = line[j + 1]; const f = pane(i, j, n); k.lit(f ? -0.5 : 0, () => k.quad([x, y + u, z], [q, y + v, z], [q, h + v, t], [x, h + u, t], f ? (j % 2 ? '#7fb4c8' : '#8fc3d4') : i % 2 ? a : b)); } for (const [z, y] of [line[0], line.at(-1)]) k.beam([x, y + u, z], [q, y + v, z], 0.2, rim); }
  for (const x of [-W / 2, W / 2]) for (let j = 0; j + 1 < line.length; j++) k.beam([x, line[j][1] + bow(Math.sign(x)), line[j][0]], [x, line[j + 1][1] + bow(Math.sign(x)), line[j + 1][0]], 0.18, rim);
}
/* The hall behind the glass: a dark core, panes between posts on both long sides, a wide door that stands open */
function airHall(k, W, H, base, frame, pane = ['#5f97b0', '#6ea6bd'], step = 1.6) {
  k.box(0, 0.1, 0, W, H, 7.3, TR.steel); k.box(0, 0.1, 0, W + 0.12, 0.34, 7.44, base); const n = Math.round(W / step);
  for (let i = 0; i < n; i++) for (const z of [-3.7, 3.7]) { const x = (i + 0.5) / n * W - W / 2; if (z < 0 && Math.abs(x) < 1.5) continue; k.lit(dusk(0.02, 0.25), () => k.box(x, 0.46, z, W / n - 0.16, H - 0.6, 0.12, pane[i % 2])); }
  for (const e of [-1, 1]) for (let i = 0; i < 4; i++) k.lit(dusk(0.02, 0.25), () => k.box(e * W / 2, 0.46, -2.7 + i * 1.8, 0.12, H - 0.6, 1.62, pane[i % 2]));
  airDoor(k, frame);
}
function airDoor(k, frame, z = -3.72) { k.lit(-0.9, () => k.box(0, 0.12, z, 2.7, 1.9, 0.14, '#ffe9bd')); k.box(0, 0.12, z - 0.04, 1.5, 1.75, 0.12, '#4a4f5c'); for (const e of [-1, 1]) { k.box(e * 1.45, 0.1, z - 0.06, 0.18, 2.1, 0.26, frame); k.box(e * 0.95, 0.12, z - 0.12, 0.5, 1.72, 0.06, TR.glass); } k.box(0, 2.1, z - 0.06, 3.1, 0.24, 0.3, frame); }
/* Where the camera sees a terminal from behind (`exit` in TRANSIT), its guests come out at the end that is turned towards it: a door of light under a small roof */
function airGable(k, e, W, frame) { k.at(e * W / 2, 0, -0.5, -e * Math.PI / 2, () => airDoor(k, frame, -0.1)); k.box(e * (W / 2 + 0.7), 2.45, -0.5, 1.5, 0.14, 4.2, C.white); k.box(e * (W / 2 + 1.42), 2.38, -0.5, 0.12, 0.26, 4.2, frame); }
/* The control tower at the left end: h high, r = [foot, neck], what it is made of */
function airTower(k, W, s, o) {
  const h = 5.6 + s * 0.9, x = -W / 2 - 4, z = 0.5, n = o.seg || 9;
  k.cyl(x, 0, z, o.neck, o.foot, h, n, o.wall); if (o.bands) for (let i = 1; i < 4; i++) k.cyl(x, h * i / 4, z, o.neck + (o.foot - o.neck) * (1 - i / 4) + 0.06, o.neck + (o.foot - o.neck) * (1 - i / 4) + 0.08, 0.3, n, o.bands);
  k.cyl(x, h, z, 1.9, o.neck, 0.7, n, o.cup || TR.steel); k.lit(-1.5, () => k.cyl(x, h + 0.7, z, 2, 1.75, 1, n, '#7fc4dc')); k.cyl(x, h + 1.7, z, o.cone ? 0.2 : 1.6, 2.15, o.cone ? 1.1 : 0.35, n, o.top); k.cyl(x, h + 2, z, 0.04, 0.07, 1.8, 5, TR.dark); k.lit(-2.5, () => k.ball(x, h + 3.8, z, 0.17, '#ff5a4a', { detail: 0 }));
}
const TERMINAL = {
  /* Fiumicino: a long hall of glass under a white wing that reaches far out over the forecourt, travertine, Leonardo's bronze man, umbrella pines */
  rome(k, L, s, W, H, trim) {
    airHall(k, W, H, C.travDark, C.travLight); airRoof(k, W + 2.4, [[-5.3, H + 1.15], [-3.4, H + 0.6], [-1.2, H + 0.36], [1.2, H + 0.4], [3.2, H + 0.8], [5, H + 1.4]], '#ffffff', '#e3e7e4', trim, Math.max(5, Math.round(W / 1.9) | 1), undefined, (i, j) => i % 2 === 1 && j > 0 && j < 4);
    const n = Math.max(2, Math.round(W / 5.5)); for (let i = 0; i <= n; i++) { const x = -W / 2 + W * i / n; if (Math.abs(x) < 1.4) continue; for (const e of [-0.9, 0.9]) k.beam([x, 0.1, -4.2], [x + e, H + 0.9, -4.8], 0.15, C.white); k.box(x, 0.1, -3.75, 0.5, H + 0.2, 0.3, C.travLight); k.box(x, 0.1, 3.75, 0.5, H + 0.4, 0.3, C.travLight); }
    if (s >= 2) { const x = -W / 2 + 2.6; k.cyl(x, 0.1, -6.2, 0.62, 0.7, 0.5, 9, C.travLight); k.torus(x, 1.72, -6.2, 0.85, 0.05, 18, C.bronze, { rx: Math.PI / 2 }); k.statue(x, 0.6, -6.2, 0.9, C.bronze, { base: false, pose: 'raise' }); }
    if (s >= 1) for (const [x, z] of [[W / 2 + 2.6, -2.6], [W / 2 + 3.2, 1.6]]) k.umbrellaPine(x, z, 0.85, 0.06);
    if (s >= 1) { airLetters(k, 'FCO', 0, H + 1.2, -4.9, Math.PI, 0.6, L.accent); }
    airTower(k, W, s, { foot: 1.15, neck: 0.8, wall: C.white, bands: L.accent, top: trim });
  },
  /* Charles de Gaulle: the round concrete drum of Terminal 1 with its open well, on both sides the long vaults of Terminal 2 with their rows of small windows */
  paris(k, L, s, W, H, trim) {
    const g = '#d8d3c8', d = '#b9b4a9', R = 4.35, n = 20, h = H + 0.75, cz = 0.55;
    for (const e of [-1, 1]) { const len = W / 2 - 3.2, cx = e * (3.2 + len / 2), m = Math.max(2, Math.round(len / 1.15)), A = 8, P = (j) => { const a = Math.PI * j / A; return [-Math.cos(a) * 3.6, 0.1 + Math.sin(a) ** 0.8 * (H + 0.1)]; };
      for (let i = 0; i < m; i++) { const x = cx - len / 2 + len * i / m, q = x + len / m; for (let j = 0; j < A; j++) { const [z, y] = P(j), [t, v] = P(j + 1); if (i % 2 && j > 0 && j < A - 1) k.lit(dusk(0.02, 0.25), () => k.quad([x, y, z], [q, y, z], [q, v, t], [x, v, t], j % 2 ? '#6ea6bd' : '#5f97b0')); else k.quad([x, y, z], [q, y, z], [q, v, t], [x, v, t], i % 4 ? '#e9e5dc' : g); } }
      for (let j = 0; j < A; j++) { const [z, y] = P(j), [t, v] = P(j + 1), x = e * W / 2; k.lit(dusk(0.02, 0.25), () => k.raw(e > 0 ? [x, 0.1, z, x, y, z, x, v, t, x, 0.1, z, x, v, t, x, 0.1, t] : [x, 0.1, z, x, v, t, x, y, z, x, 0.1, z, x, 0.1, t, x, v, t], '#6ea6bd')); k.beam([x, y, z], [x, v, t], 0.2, trim); } }
    k.cyl(0, 0.1, cz, R, R, h, n, '#6b8fa0'); for (let i = 0; i < 3 + (s > 2); i++) k.cyl(0, 0.1 + i * (h - 0.42) / (2 + (s > 2)), cz, R + 0.16, R + 0.16, 0.44, n, i % 2 ? d : g); for (let i = 0; i < n; i++) { const a = (i + 0.5) / n * Math.PI * 2; if (Math.sin(a) < -0.9) continue; k.box(Math.cos(a) * (R + 0.08), 0.1, cz + Math.sin(a) * (R + 0.08), 0.2, h, 0.34, g, { ry: -a }); }
    k.cyl(0, h + 0.1, cz, R + 0.16, R + 0.16, 0.12, n, '#c9c4b8'); k.cyl(0, h + 0.2, cz, 2.0, 2.0, 0.1, 16, '#59616b'); k.torus(0, h + 0.28, cz, 2.05, 0.16, 16, trim); if (s >= 2) for (const a of [0.6, 2.7, 4.7]) k.beam([Math.cos(a) * 1.9, h + 0.36, cz + Math.sin(a) * 1.9], [-Math.cos(a + 0.4) * 1.9, h + 0.36, cz - Math.sin(a + 0.4) * 1.9], 0.3, TR.glass);
    airDoor(k, L.main, -3.86); k.box(0, 2.4, -4.6, 4.2, 0.14, 1.6, '#ffffff'); for (const e of [-1.9, 1.9]) k.cyl(e, 0.1, -5.2, 0.06, 0.06, 2.3, 6, TR.steel);
    if (s >= 1) airLetters(k, 'CDG', 0, h + 0.3, cz + 3.3, 0, 0.56, L.main);
    airGable(k, -1, W, L.main)
    airTower(k, W, s, { foot: 0.95, neck: 0.62, wall: g, bands: d, cup: g, top: trim, cone: true, seg: 12 });
  },
  /* Cairo: sandstone with pointed arches, a gate like that of a temple with the winged sun, pyramids of glass on the roof, palms */
  cairo(k, L, s, W, H, trim) {
    k.box(0, 0.1, 0, W, H, 7.2, EG.stoneL); k.box(0, 0.1, 0, W + 0.2, 0.4, 7.5, EG.stoneD); k.box(0, H + 0.1, 0, W + 0.5, 0.3, 7.8, EG.pale); for (let y = 0.95; y < H - 0.1; y += 0.75) k.box(0, y, 0, W + 0.04, 0.16, 7.26, EG.rock);
    const n = Math.max(2, Math.round((W / 2 - 3.4) / 1.9)), step = (W / 2 - 3.5) / n; for (const e of [-1, 1]) for (let i = 0; i < n; i++) for (const [z, ry] of [[-3.62, Math.PI], [3.62, 0]]) { const x = e * (3.6 + step * (i + 0.5)), t = H * 0.62; k.at(x, 0.5, z, ry, () => k.lit(dusk(0.02, 0.25), () => k.raw([-0.6, 0, 0.09, 0.6, 0, 0.09, 0.6, t * 0.62, 0.09, -0.6, 0, 0.09, 0.6, t * 0.62, 0.09, -0.6, t * 0.62, 0.09, -0.6, t * 0.62, 0.09, 0.6, t * 0.62, 0.09, 0, t, 0.09], i % 2 ? '#3f9fb0' : '#58b4c2'))); }
    for (const e of [-1, 1]) { k.box(e * 2.85, 0.1, -3.4, 2.1, H + 1.5, 1.7, EG.pale, { taper: 0.84 }); k.box(e * 2.85, H + 1.6, -3.4, 2.0, 0.26, 1.7, EG.stoneD); for (let i = 0; i < 3; i++) k.box(e * 2.85, 0.8 + i * (H - 0.3) / 2.6, -4.2 + i * 0.03, 1.1, 0.34, 0.08, i % 2 ? C.gold : EG.turq); }
    k.box(0, H - 0.1, -3.7, 3.8, 1, 0.9, EG.stoneL); k.box(0, H + 0.9, -3.7, 4, 0.24, 1.1, EG.stoneD); k.cyl(0, H + 0.42, -4.16, 0.36, 0.36, 0.14, 12, C.gold, { rx: Math.PI / 2 }); for (const e of [-1, 1]) for (let i = 0; i < 3; i++) k.box(e * (0.72 + i * 0.1), H + 0.52 - i * 0.16, -4.18, 0.9 - i * 0.16, 0.13, 0.08, i % 2 ? C.gold : EG.turq); airDoor(k, EG.turq);
    const m = [1, 1, 2, 2, 3, 3][s]; for (const e of [-1, 1]) for (let i = 0; i < m; i++) { const x = e * (W / 2 - 1.7 - i * 3.5), u = i ? 1.25 : 1.6; if (Math.abs(x) < 3.2) continue; k.box(x, H + 0.4, 0.4, u * 2 + 0.3, 0.16, u * 2 + 0.3, EG.stoneD); k.lit(-0.5, () => k.cyl(x, H + 0.55, 0.4, 0, u * 1.36, u * 1.25, 4, '#7cc7d6', { ry: Math.PI / 4 })); k.ball(x, H + 0.6 + u * 1.25, 0.4, 0.14, C.gold, { detail: 0 }); }
    if (s >= 1) airLetters(k, 'CAI', -W / 2 + 0.5, H + 0.5, 0, -Math.PI / 2, 0.56, EG.turq); if (s >= 1) for (const [x, z] of [[W / 2 + 2.4, -3.4], [W / 2 + 2.8, 1.2]]) k.palm(x, z, 0.9, 0.06);
    airTower(k, W, s, { foot: 1.35, neck: 0.75, wall: EG.pale, bands: EG.turq, cup: C.gold, top: EG.turq, seg: 8 });
  },
  /* Kansai: one long wing of steel, high at the front and running out low towards the planes, its white bows on the outside */
  kyoto(k, L, s, W, H, trim) {
    airHall(k, W, H * 0.8, '#8fa3b5', C.white, ['#6fa3b8', '#86b6c8'], 1.3);
    const w = W + 2.6, line = [[-5.9, H * 0.86], [-4.6, H + 0.55], [-2.6, H + 1.15], [-0.4, H + 1.25], [2.2, H + 0.85], [4.2, H + 0.1], [5.6, H * 0.74]], bow = (u) => -0.5 * u * u, n = Math.max(4, Math.round(w / 3)); airRoof(k, w, line, '#d3dbe1', '#e6ecf0', s >= 5 ? C.gold : C.white, Math.round(w / 1.5), bow);
    for (let i = 0; i <= n; i++) { const x = -w / 2 + w * i / n, u = bow(x / w * 2); for (let j = 0; j + 1 < line.length; j++) k.beam([x, line[j][1] + u + 0.14, line[j][0]], [x, line[j + 1][1] + u + 0.14, line[j + 1][0]], 0.16, C.white); if (Math.abs(x) > 1.8) { k.beam([x, 0.1, -5], [x, line[0][1] + u, -5.8], 0.14, trim); } }
    for (const e of [-1, 1]) for (let j = 1; j + 2 < line.length; j++) { const [z, y] = line[j], [t, v] = line[j + 1], x = e * W / 2, b = H * 0.8, u = bow(W / w) - 0.05; k.raw(e > 0 ? [x, b, z, x, y + u, z, x, v + u, t, x, b, z, x, v + u, t, x, b, t] : [x, b, z, x, v + u, t, x, y + u, z, x, b, z, x, b, t, x, v + u, t], '#86b6c8'); }
    if (s >= 1) airLetters(k, 'KIX', 0, H + 1.4, -2.2, Math.PI, 0.6, L.main); if (s >= 1) { k.blossom(W / 2 + 2.6, -3, 0.85, 0.06); pine(k, W / 2 + 2.8, 1.4, 1, 0.06); } if (s >= 3) k.torii(0, -7.2, 4.6, 3.1, KY.red);
    airTower(k, W, s, { foot: 0.8, neck: 0.7, wall: '#e9eef2', bands: '#c3ced6', top: trim, seg: 6 });
  },
  /* Berlin Brandenburg: strict and flat. A wide thin roof on rows of slender posts, glass between bronze bars, walnut behind it, red letters */
  berlin(k, L, s, W, H, trim) {
    const br = '#6b5a4a'; airHall(k, W, H, '#8d857a', br, ['#5b7f8e', '#688c9a'], 1.1); k.box(0, 0.5, 0, W * 0.8, H - 0.5, 7.2, '#8a5a3a');
    const w = W + 1.2, n = Math.round(w / 2.2); k.box(0, H + 0.22, 0, w, 0.36, 11.4, '#efece4'); k.box(0, H + 0.12, 0, w - 0.5, 0.12, 10.9, '#cfc8ba'); for (let i = 0; i <= n; i++) { const x = -w / 2 + 0.35 + (w - 0.7) * i / n; for (const z of [-5.4, 5.4]) if (z > 0 || Math.abs(x) > 1.3) k.box(x, 0.1, z, 0.16, H + 0.1, 0.16, br); }
    const m = Math.round(W / 2.6); for (let i = 0; i < m; i++) for (const z of [-3.3, 0, 3.3]) { const x = (i + 0.5) / m * W - W / 2; if (s >= 3 && !z && Math.abs(x) < W * 0.24 + 0.8) continue; k.box(x, H + 0.58, z, 1.35, 0.1, 1.35, '#bdb7ab'); k.lit(-0.5, () => k.box(x, H + 0.66, z, 1.1, 0.06, 1.1, '#7fa9b8')); }
    if (s >= 3) { k.box(0, H + 0.58, 0, W * 0.48, 1.1, 2.7, br); k.lit(dusk(0.02, 0.25), () => { for (const z of [-1.37, 1.37]) k.box(0, H + 0.8, z, W * 0.46, 0.66, 0.06, '#688c9a'); }); k.box(0, H + 1.66, 0, W * 0.48 + 0.7, 0.16, 3.3, '#efece4'); }
    if (s >= 1) airLetters(k, 'BER', 0, H + 0.72, 5.2, 0, 0.62, BLN.red);
    airGable(k, 1, W, br)
    if (s >= 1) for (const z of [-2.6, 2.4]) k.poplar(W / 2 + 3.8, z, 0.85, 0.06);
    const h = 5.6 + s * 0.9, x = -W / 2 - 4; k.box(x, 0, 0.5, 1.7, h, 1.7, '#e4dfd4'); for (let i = 1; i < 5; i++) k.box(x, h * i / 5, 0.5, 1.76, 0.2, 1.76, br); k.box(x, h, 0.5, 3, 0.3, 3, '#e4dfd4'); k.lit(-1.5, () => k.box(x, h + 0.3, 0.5, 2.7, 1, 2.7, '#7fc4dc')); k.box(x, h + 1.3, 0.5, 3.2, 0.26, 3.2, trim); k.cyl(x, h + 1.5, 0.5, 0.04, 0.07, 1.8, 5, TR.dark); k.lit(-2.5, () => k.ball(x, h + 3.4, 0.5, 0.17, '#ff5a4a', { detail: 0 }));
  },
  /* Pudong: a seagull that opens its wings, two swinging roofs of steel hung from white masts */
  shanghai(k, L, s, W, H, trim) {
    airHall(k, W, H, '#9aa3b0', C.white, ['#4f86b8', '#68a0cc'], 1.3); const w = W + 2.6, bow = (u) => 0.75 * u * u, n = Math.max(3, Math.round(W / 4.6));
    airRoof(k, w, [[-6.3, H + 1.7], [-4.6, H + 0.95], [-2.6, H + 0.5], [-0.4, H + 0.4]], '#f4f7fa', '#cfdbe6', trim, Math.round(w / 1.8), bow); airRoof(k, w, [[-0.6, H + 1.35], [1.2, H + 0.85], [3.2, H + 0.75], [5.6, H + 1.35]], '#dfe8f0', '#b9cadb', trim, Math.round(w / 1.8), bow);
    for (let i = 0; i <= n; i++) { const x = -W / 2 + W * i / n, u = bow(x / w * 2); k.beam([x, H, -0.5], [x, H + 3 + u, -0.5], 0.16, C.white); k.beam([x, H + 2.9 + u, -0.5], [x, H + 1.35 + u, -5.6], 0.06, C.white); k.beam([x, H + 2.9 + u, -0.5], [x, H + 1.15 + u, 4.9], 0.06, C.white); if (Math.abs(x) > 1.8) k.beam([x, 0.1, -4.8], [x, H + 1.35 + u, -5.7], 0.14, C.white); }
    if (s >= 1) airLetters(k, 'PVG', 0, H + 1.5, 4.9, 0, 0.6, L.main); if (s >= 1) for (const z of [-3, 1.4]) k.tree(W / 2 + 2.6, z, 0.9, 0.06);
    airTower(k, W, s, { foot: 1.2, neck: 0.6, wall: '#eef2f5', bands: '#19b4d8', top: trim, seg: 12 });
  }
};
/* An old biplane, nose towards +z, wheels at y = 0 */
function biplane(k, col, wing) {
  k.loft([[0, 0.62, -2.3, 0.06, 0.12], [0, 0.72, -1.2, 0.22, 0.27], [0, 0.85, 0.1, 0.36, 0.4], [0, 0.88, 1.1, 0.36, 0.38], [0, 0.88, 1.45, 0.2, 0.22]], col, 8);
  for (const [y, w, z] of [[0.62, 5.2, 0.5], [1.78, 5.9, 0.7]]) { k.box(0, y, z, w, 0.09, 1.05, wing); for (const e of [-1, 1]) k.box(e * (w / 2 - 0.45), y - 0.005, z, 0.5, 0.1, 1.06, col); }
  for (const e of [-1, 1]) { for (const z of [0.25, 0.95]) { k.beam([e * 1.9, 0.7, z - 0.05], [e * 2, 1.8, z + 0.1], 0.06, C.wood); k.beam([e * 0.3, 1.15, z], [e * 0.5, 1.8, z + 0.1], 0.05, C.wood); } k.beam([e * 0.2, 0.6, 0.7], [e * 0.55, 0.24, 0.85], 0.07, C.wood); trWheel(k, e * 0.6, 0.85, 0.24, 0.12); }
  k.box(0, 0.72, -2.05, 1.9, 0.06, 0.6, wing); k.box(0, 0.7, -2.2, 0.06, 0.8, 0.6, wing, { taper: 0.7 }); k.box(0, 1.16, -0.25, 0.44, 0.06, 0.6, TR.dark); k.quad([-0.2, 1.18, 0.1], [0.2, 1.18, 0.1], [0.16, 1.42, -0.02], [-0.16, 1.42, -0.02], TR.glass);
  k.cyl(0, 0.88, 1.42, 0.02, 0.13, 0.24, 7, C.gold, { rx: Math.PI / 2 }); k.box(0, 0.12, 1.5, 0.14, 1.52, 0.05, C.wood);
}
/* The plot before there is an airport: a flying field in the grass (in Cairo in the sand) with a wooden hangar, two old planes, a pond, rows of flowers and trees of the city.
   The gardens of the town around it stand at x < -19, z < 5 and x < -35, z < 20: everything here keeps clear of them. */
function airfield(k, L) {
  const sand = CITY.id === 'cairo', r = rng(57), T = CITY.theme, M = L.meadow, path = sand ? '#f3deae' : '#dcc596', Y = 0.07;
  const grow = (x, z, q, s) => T.tree ? T.tree(k, x, z, q, s) : q < 0.3 ? k.cypress(x, z, s) : q < 0.6 ? k.umbrellaPine(x, z, s) : q < 0.86 ? k.tree(x, z, s * 1.1) : k.bush(x, z, s * 1.2);
  const wild = (pts, step, by) => pts.flatMap((p, i) => { const q = pts[(i + 1) % pts.length], n = Math.max(1, Math.round(Math.hypot(q[0] - p[0], q[1] - p[1]) / step)); return Array.from({ length: n }, (_, j) => [p[0] + (q[0] - p[0]) * j / n + (r() - 0.5) * by, p[1] + (q[1] - p[1]) * j / n + (r() - 0.5) * by]); });
  /* a plane seen from above, on a board that faces along z */
  const sign = (x, y, z, col) => { k.box(x, y - 0.06, z, 1.5, 0.12, 0.05, col); for (const e of [-1, 1]) { k.beam([x + 0.16, y, z], [x - 0.26, y + e * 0.31, z], 0.05, col, 0.17); k.beam([x - 0.6, y, z], [x - 0.78, y + e * 0.17, z], 0.05, col, 0.1); } };
  k.ao = false;
  /* one meadow over the whole plot, a little lighter and darker here and there */
  k.slab(trBlob(-34, 6, 10, 6.5, 10, 84, 0.24), 0.016, 0, M[3]);
  trPaved(k, wild([[-17.4, -6.2], [18.6, -6.2], [20.6, -2], [19.6, 6], [20.6, 12], [24, 19], [24, 34], [18, 38], [-22, 38], [-27.5, 32], [-52, 31.4], [-55, 27], [-52, 22], [-36, 21.6], [-33.6, 17], [-34, 9], [-31, 6], [-19, 6], [-17.8, 2]], 3, 0.8), Y, 0.5, -0.02, M[0]);
  for (const [x, z, a, b, sd, i] of [[-20, 13, 9, 4.4, 81, 1], [2, 16.5, 11, 3.4, 82, 7], [-6, 35, 12, 1.9, 83, 5], [12, 3, 6, 2.6, 85, 2]]) k.slab(trBlob(x, z, a, b, 14, sd, 0.14), Y + 0.012, 0, M[i]);
  /* the strip: mown in lanes, marked with white boards */
  for (let i = 0; i < 4; i++) k.slab(trChamfer(-15, 23.6 + i * 2.2, 74 - (i % 3 ? 0 : 1.6), 2.2, 0.5), Y + 0.026, 0, sand ? (i % 2 ? '#f6e0ae' : '#ead09a') : (i % 2 ? '#a9d668' : '#7fb846'));
  k.ao = true;
  for (let x = -50; x <= 20; x += 7) for (const z of [21.9, 31]) k.gable(x, Y, z, 0.5, 0.34, 1.1, C.white, { ry: Math.PI / 2 });
  for (const [x, e] of [[-51.4, 1], [21.4, -1]]) for (const z of [23.6, 25.8, 28, 30.2]) k.box(x + e * 1.4, Y, z, 1.6, 0.07, 0.36, C.white);
  /* trodden paths: from the gate to the hangar, the tables and the strip */
  k.ao = false;
const walk = (pts, w, y) => { const c = new THREE.CatmullRomCurve3(pts.map(([x, z]) => new THREE.Vector3(x, 0, z))), n = Math.round(c.getLength() / 0.9), A = [], B = []; for (let i = 0; i <= n; i++) { const p = c.getPointAt(i / n), t = c.getTangentAt(i / n), h = w / 2 * (0.92 + r() * 0.16); A.push([p.x - t.z * h, p.z + t.x * h]); B.unshift([p.x + t.z * h, p.z - t.x * h]); } k.slab([...A, ...B], Y + y, 0, path); };
  walk([[0, -6.4], [0.1, -3], [1.6, 1], [2.6, 6], [1.8, 12], [2.6, 17], [2.4, 21.6]], 1.9, 0.034); walk([[2.3, 4.6], [4.6, 6.4], [7.4, 6.1], [9, 3.4]], 2.2, 0.044); walk([[1.2, 0], [-2, 3.2], [-6.4, 5.4], [-11, 5], [-15, 7], [-18.6, 9.6]], 1.4, 0.05);
  k.ao = true;
  /* the hangar: boards under a round roof, open towards the strip */
  k.at(9, Y, 0, 0, () => {
    const W = 8.4, D = 7.4, H = 1.9, n = 10, P = (i) => { const a = Math.PI * i / n; return [-Math.cos(a) * (W / 2 + 0.25), H + Math.sin(a) * 2.3]; };
    k.box(0, 0, 0, W + 0.5, 0.06, D + 0.6, L.court[0]);
    for (const e of [-1, 1]) { k.box(e * W / 2, 0, 0, 0.18, H + 0.1, D, L.timber || C.wood); for (let z = -D / 2 + 0.2; z < D / 2; z += 1.75) k.box(e * (W / 2 + 0.1), 0, z, 0.12, H, 0.16, C.white); }
    k.box(0, 0, -D / 2, W, H + 0.1, 0.18, L.timber || C.wood);
    for (let i = 0; i < n; i++) { const [a, y] = P(i), [b, q] = P(i + 1); k.quad([a, y, -D / 2 - 0.35], [b, q, -D / 2 - 0.35], [b, q, D / 2 + 0.35], [a, y, D / 2 + 0.35], i % 2 ? L.main : C.white); for (const z of [-D / 2 - 0.35, D / 2 + 0.35]) k.beam([a, y, z], [b, q, z], 0.17, C.white);
      const x0 = Math.max(-W / 2, a), x1 = Math.min(W / 2, b); k.quad([x0, H, -D / 2], [x1, H, -D / 2], [x1, q, -D / 2], [x0, y, -D / 2], L.timber || C.wood); }
    k.box(0, H + 0.9, D / 2 + 0.3, 3.4, 0.72, 0.1, C.white); sign(0, H + 1.26, D / 2 + 0.36, L.main);
    k.at(0, 0.06, 2.7, 0, () => biplane(k, L.accent, C.cream));
    for (const [x, c] of [[-3.4, L.accent], [-2.8, L.main]]) k.cyl(x, 0.06, -3, 0.27, 0.27, 0.75, 9, c);
  });
  k.at(-1.6, Y, 12.6, 0.5, () => biplane(k, L.main === C.gold ? C.red : L.main, C.white));
  /* tables under parasols beside a little kiosk */
  k.at(-9.5, Y, -1.4, 0, () => { k.box(0, 0, 0, 3.4, 2.1, 2.2, C.cream); k.box(0, 0, 0, 3.5, 0.3, 2.3, L.base); k.box(0, 0.95, 1.12, 2.3, 0.85, 0.06, TR.dark); k.box(0, 0.85, 1.25, 2.6, 0.1, 0.4, C.wood); k.hip(0, 2.1, 0, 4.2, 1, 3, L.roof);
    for (let i = 0; i < 6; i++) { const x = -1.35 + i * 0.45; k.quad([x, 1.95, 1.12], [x + 0.45, 1.95, 1.12], [x + 0.45, 1.6, 2], [x, 1.6, 2], i % 2 ? C.white : L.accent); } });
  for (const [x, z, c] of [[-12.6, 3, L.accent], [-8.4, 3.6, L.main], [-5, 1.6, C.gold]]) k.at(x, Y, z, x, () => { k.box(0, 0.62, 0, 1.5, 0.08, 0.8, C.ochre); for (const e of [-1, 1]) { k.box(0, 0.34, e * 0.72, 1.5, 0.07, 0.28, C.ochre); k.box(e * 0.5, 0, 0, 0.09, 0.62, 0.5, C.wood); k.box(e * 0.5, 0.26, 0, 0.09, 0.08, 1.6, C.wood); } k.cyl(0, 0, 0, 0.04, 0.05, 2.2, 5, C.white); k.wave(0.01, () => { for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4, b = a + Math.PI / 4; k.quad([0, 2.35, 0], [Math.cos(a) * 1.2, 1.85, Math.sin(a) * 1.2], [Math.cos(b) * 1.2, 1.85, Math.sin(b) * 1.2], [0, 2.35, 0], i % 2 ? C.white : c); } }); });
  /* the pond, with stones and reeds */
  k.ao = false;
  if (sand) k.slab(trBlob(-23, 13, 7.4, 4.6, 16, 95, 0.14), Y + 0.03, 0, '#9cc45a');
  k.slab(trBlob(-23, 13, 5.5, 3.2, 16, 96, 0.08), Y + 0.042, 0, '#d9c18c'); k.slab(trBlob(-23, 13, 4.9, 2.7, 16, 96, 0.08), Y + 0.054, 0, C.water); k.slab(trBlob(-23.6, 13.2, 2.8, 1.3, 12, 97, 0.1), Y + 0.066, 0, '#5ccbee');
  k.ao = true;
  for (let i = 0; i < 26; i++) { const a = i * 0.2417 + r() * 0.1, x = -23 + Math.cos(a) * 5.3, z = 13 + Math.sin(a) * 3.05; if (i % 3) k.ball(x, Y + 0.05, z, 0.2 + r() * 0.2, i % 2 ? '#b9b3a6' : '#a39c90', { detail: 0, sy: 0.7 }); else k.wave(0.05, () => { for (let j = 0; j < 4; j++) { const u = x + (r() - 0.5) * 0.6, v = z + (r() - 0.5) * 0.5, h = 0.7 + r() * 0.5; k.cyl(u, Y, v, 0.012, 0.045, h, 4, C.leaf); if (j < 2) k.cyl(u, Y + h * 0.8, v, 0.05, 0.05, 0.22, 5, C.woodDark); } }); }
  for (const [x, z, a] of [[-24.6, 12.4, 0.4], [-23.4, 13.4, 1.4], [-21.4, 12.8, -0.8]]) k.at(x, Y + 0.05, z, a, () => { k.ball(0, 0.1, 0, 0.2, C.white, { detail: 0, sz: 1.5, sy: 0.8 }); k.ball(0, 0.36, 0.24, 0.11, C.white, { detail: 0 }); k.box(0, 0.32, 0.38, 0.08, 0.05, 0.12, '#ff9a2e'); });
  k.bench(-23, 8.6, 0, Y);
  /* a field in rows: lavender, tulips, or green beans on the Nile */
  const rows = { rome: ['#e8483f', '#ffd23f'], paris: ['#9a6fd8', '#b48be0'], berlin: ['#ffd23f', '#f08a3c'], kyoto: ['#f06a9c', '#ffb3cc'], shanghai: ['#e84a5f', '#ffb347'] }[CITY.id] || ['#7fb548', '#5f9f3f'];
  k.ao = false; k.slab(wild([[8, 9.6], [18.6, 9.6], [18.6, 18], [8, 18]], 2, 0.35), Y + 0.03, 0, C.soil); k.ao = true;
  for (let j = 0; j < 6; j++) k.wave(0.015, () => { const z = 10.5 + j * 1.32; k.box(13.3, Y, z, 9.6, 0.22, 0.5, '#5f9f3f', { taper: 0.94 }); for (let i = 0; i < 16; i++) k.ball(8.8 + i * 0.6, Y + 0.32, z + (r() - 0.5) * 0.12, 0.24 + r() * 0.06, rows[(j >> 1) % 2], { detail: 0 }); });
  /* trees in groups, bushes between them */
  for (const [x, z, q, s] of [[-31.6, 9, 0.1, 1], [-29.6, 7.6, 0.45, 0.9], [-31.8, 12.6, 0.62, 1.05], [-31.4, 17.4, 0.2, 0.95], [-28.8, 18.6, 0.9, 1], [-16.2, 17.8, 0.5, 1.05], [-14, 18.8, 0.95, 1], [-14.6, 8.6, 0.12, 1], [-12.2, 9.8, 0.58, 0.95], [-16, -4.2, 0.4, 0.95], [-15.6, 1, 0.15, 0.95], [-13.8, -4.6, 0.92, 1], [16.6, -4, 0.1, 1], [17.4, -0.8, 0.48, 0.95], [16.6, 3, 0.96, 1.1], [18, 5.6, 0.3, 0.95], [-4.4, -4.6, 0.9, 0.9], [4, -4.8, 0.97, 0.9], [-20, 35.6, 0.2, 1], [-17.4, 36.2, 0.5, 1], [-6, 36, 0.9, 1.1], [-3.4, 35.8, 0.12, 0.95], [10, 36, 0.6, 1.05], [12.6, 35.4, 0.93, 1], [19, 34.6, 0.3, 1]]) k.at(0, Y - 0.02, 0, 0, () => grow(x, z, q, s));
  /* a white fence along the street with a gate, the board that says what is to come, and the wind sock */
  for (const e of [-1, 1]) { k.rail(e * 1.5, -6.05, e * 14.6, -6.05, Y, 0.72, C.white, { gap: 1.2, post: 0.13, cap: 0.1, capW: 0.08 }); k.box(e * 8.05, Y + 0.34, -6.05, 13.1, 0.1, 0.07, C.white); k.box(e * 1.5, 0, -6.05, 0.26, 2.5, 0.26, L.main); }
  k.box(0, 2.5, -6.05, 4, 0.7, 0.16, L.main); for (const e of [-1, 1]) sign(0, 2.85, -6.05 + e * 0.1, C.white);
  k.cyl(19, 0, 20, 0.07, 0.1, 3.4, 5, C.white); k.wave(0.05, () => { for (let i = 0; i < 4; i++) k.cyl(19.1 + i * 0.42, 3.2, 20, 0.28 - i * 0.05, 0.33 - i * 0.05, 0.42, 7, i % 2 ? C.white : '#ff8a3c', { rz: -Math.PI / 2 }); });
  /* who lives here meanwhile */
  if (sand) { camel(k, -9, Y, 14.6, 0.9, 1.1, L.accent); camel(k, -6.4, Y, 17.4, 0.9, -0.6, L.main); }
  else for (const [x, z, a] of [[-9.6, 13.4, 0.6], [-7.8, 15.6, 2.4], [-11, 15.8, -1], [-6.2, 17.8, 1.4]]) k.at(x, Y, z, a, () => { k.ball(0, 0.62, 0, 0.36, '#fbf6ea', { detail: 1, sz: 1.45 }); k.ball(0, 0.8, 0.6, 0.18, '#4a4048', { detail: 0, sz: 1.3 }); k.ball(0, 0.94, 0.5, 0.15, '#fbf6ea', { detail: 0 }); for (const u of [-0.17, 0.17]) for (const v of [-0.28, 0.28]) k.box(u, 0, v, 0.09, 0.4, 0.09, '#4a4048'); });
}
/* the frame sits in the middle of the terminal; the apron lies behind it, then the taxiway and the runway at z = 27 */
function buildAirport(k, s) {
  const L = trLook();
  if (s < 0) return airfield(k, L);
  k.ao = false;
  /* Soft organic mowed-meadow variation integrated directly over the flat Tuscan terrain (no rectangular grass slab). */
  const meadows = [
    [-22, 18, 16, 9, 81, '#8cc049'], [-4, 19, 14, 8, 82, '#99c954'], [15, 20, 12, 7.5, 83, '#8ab947'],
    [-34, 6, 10, 6.5, 84, '#98c852'], [18, 3, 9.5, 6, 85, '#8cbe48'], [-14, 34, 18, 5.5, 86, '#96c751'],
    [-40, 29, 11, 6, 87, '#8cc049'], [16, 33, 10, 5.5, 88, '#9bc956']
  ];
  for (const [mx, mz, rx, rz, sd] of meadows) k.slab(trBlob(mx, mz, rx, rz, 10, sd, 0.24), 0.012 + (sd % 3) * 0.004, 0, L.meadow[sd - 81]);
  /* Runway with tapered compacted-gravel verge so dark tarmac blends naturally into the meadow. */
  k.slab(trChamfer(-15, 27, 81.5, 11.4, 2.8), 0.036, 0, '#b2a68f');
  k.slab(trChamfer(-15, 27, 79.4, 9.6, 1.6), 0.055, 0, '#9a938d');
  trPaved(k, trChamfer(-15, 27, 78, 8.4, 0.5), 0.12, 0.45, 0.05, '#77727e');
  /* Chamfered apron concrete pad + taxiway links with flared joints and subtle panel variation. */
  k.slab(trChamfer(-6, 11, 61.6, 12.2, 2.4), 0.038, 0, '#b8b0a3');
  trPaved(k, trChamfer(-6, 11, 59.8, 10.6, 1.8), 0.105, 0.4, 0.034, '#c9c3bd');
  for (const [px, pz, pw, pd, col] of [[-24, 11, 14, 8.6, '#d3cdc6'], [-4, 10.8, 15, 8.8, '#c2bcb6'], [14, 11.2, 13, 8.2, '#d1cbc4']]) k.slab(trChamfer(px, pz, pw, pd, 0.9), 0.114, 0, col);
  for (const x of [-31, 18]) {   // the links to the runway: a verge of gravel under them, no dark step at their edge
    k.slab([[x - 5.6, 15.4], [x + 5.6, 15.4], [x + 3.9, 18.2], [x + 3.9, 21], [x + 5.6, 23], [x - 5.6, 23], [x - 3.9, 21], [x - 3.9, 18.2]], 0.066, 0, '#b2a68f');
    trPaved(k, [[x - 4.4, 15.6], [x + 4.4, 15.6], [x + 3.1, 18], [x + 3.1, 21.2], [x + 4.6, 23.2], [x - 4.6, 23.2], [x - 3.1, 21.2], [x - 3.1, 18]], 0.102, 0.35, 0.06, '#a8a2a4');
  }
  k.ao = true;
  k.cyl(24, 0, 20, 0.07, 0.1, 3.2, 5, C.white); k.wave(0.05, () => k.cyl(24.8, 3, 20, 0.12, 0.32, 1.5, 7, '#ff8a3c', { rz: Math.PI / 2 }));
  /* white lines along both edges, long bars in two groups at the thresholds, then the number: seen on its own, its end looked like a street with a zebra crossing */
  for (let x = -39; x <= 9; x += 6) k.box(x, 0.12, 27, 3, 0.04, 0.36, C.white); for (const d of [-1, 1]) { k.box(-15, 0.12, 27 + d * 3.85, 77, 0.04, 0.2, C.white); for (const x of [-50.4, 20.4]) for (let i = 0; i < 4; i++) k.box(x, 0.12, 27 + d * (0.75 + i * 0.78), 4.6, 0.04, 0.4, C.white); }
  runwayNumber(k, '09', -45.4, 1); runwayNumber(k, '27', 15.4, -1);
  for (let x = -52; x <= 23; x += 7.5) for (const z of [22.4, 31.6]) { k.cyl(x, 0.04, z, 0.09, 0.13, 0.14, 6, TR.dark); k.lit(-2.2, () => k.dome(x, 0.17, z, 0.1, 0.13, 6, '#ffe9a3', { rings: 2 })); } for (let x = -30; x <= 20; x += 5) k.box(x, 0.12, 15.6, 2.4, 0.04, 0.16, C.gold);
  /* terminal: longer and higher with every star. Every city has the one of its own airport; the door is always in the middle of the front, at z = -3.7 */
  const W = [12, 17, 22, 27, 32, 35][s], H = [2.6, 2.8, 3.0, 3.3, 3.6, 3.9][s], gold = s >= 5, trim = gold ? C.gold : L.main;
  k.slab(trChamfer(0, -0.7, W + 2.8, 13.4, 1.8, true, true), 0.1, 0.08, L.court[0], L.court[1]);
  k.slab(trChamfer(0, -5.4, W + 0.6, 3.4, 1.2, true, false), 0.106, 0, L.court[2]);
  const style = TERMINAL[CITY.id] || TERMINAL.rome; style(k, L, s, W, H, trim);
  for (const x of [-W / 2 - 0.2, W / 2 + 0.2]) k.lamp(x, -6.6, 2.7, 0.08);
  /* what stands in front of it: green in boxes, benches, trolleys for the luggage. The way to the door stays free */
  for (let x = 4.4; x < W / 2; x += 4.6) for (const e of [-1, 1]) { k.box(e * x, 0.1, -6.7, 1.7, 0.36, 0.6, L.court[1]); k.box(e * x, 0.46, -6.7, 1.5, 0.3, 0.44, '#5f9f55'); if (x + 2.3 < W / 2) k.bench(e * (x + 2.3), -6.7, 0, 0.1); }
  if (s >= 1) for (let i = 0; i < 4; i++) k.at(-2.5 - i * 0.24, 0.1, -4.75, 0, () => { k.box(0, 0.14, 0, 0.2, 0.05, 0.62, '#aab6c1'); k.beam([0, 0.16, -0.28], [0, 0.72, -0.36], 0.05, '#aab6c1'); k.box(0, 0.7, -0.36, 0.2, 0.06, 0.06, L.accent); });
  /* parked planes and the bridges that lead to them */
  const stand = [-1, -13, 11], livery = L.livery; for (let i = 0; i < Math.min(3, Math.ceil(s / 2 + 0.5)); i++) { const x = stand[i]; if (Math.abs(x) > W / 2 + 3) continue; k.at(x, 0.12, 10.6, Math.PI, () => buildPlane(k, ...livery[i])); if (s >= 3) { for (const [z, d, w] of [[4.8, 2.6, 0.86], [7.3, 2.9, 0.74]]) { k.box(x + 1.7, 0.95, z, w, 0.88, d, TR.steel); k.box(x + 1.7, 1.2, z, w + 0.05, 0.34, d - 0.3, TR.glass); k.box(x + 1.7, 1.83, z, w + 0.1, 0.06, d + 0.06, trim); for (let q = -1; q < 2; q++) k.box(x + 1.7, 1.18, z + q * d / 3.4, w + 0.09, 0.4, 0.06, TR.steel); }
    k.box(x + 1.2, 0.9, 8.7, 1.1, 0.95, 0.72, L.main); k.box(x + 0.72, 0.86, 8.7, 0.16, 1.05, 0.82, TR.dark); k.cyl(x + 1.7, 0.1, 7.9, 0.1, 0.12, 0.85, 7, '#aab6c1'); k.box(x + 1.7, 0.2, 7.9, 0.9, 0.12, 0.16, '#aab6c1'); for (const e of [-0.42, 0.42]) trWheel(k, x + 1.7 + e, 7.9, 0.17, 0.12); }
    k.box(x, 0.112, 12.6, 0.12, 0.006, 5.6, C.gold); k.box(x, 0.112, 9.0, 1.1, 0.006, 0.12, C.gold); }
  /* what serves them: more with every star. Clear of the way the guests take from the stand at x = -31 to the terminal (_arrive_plane() in scripts/transit.gd). */
  const G = 0.115, serve = (x, z, ry, fn) => k.at(x, G, z, ry, fn);
  if (s >= 1) { serve(20.6, 7.2, Math.PI / 2, () => apronTrain(k, L.main, 2)); serve(21.4, 9.6, Math.PI / 2, () => apronStairs(k, L.accent)); }
  if (s >= 2) serve(4.7, 9.4, Math.PI, () => apronTanker(k, L.main));
  if (s >= 3) { serve(21.6, 11.9, Math.PI / 2, () => apronFollowMe(k)); serve(-6.9, 7.4, 0.12, () => apronTrain(k, '#f6c21f', 3 - (s < 4))); }
  if (s >= 5) serve(18.6, 14.4, Math.PI / 2, () => apronTanker(k, L.accent));
  if (s >= 1) for (const x of [-1, -13, 11].slice(0, Math.min(3, Math.ceil(s / 2 + 0.5)))) if (Math.abs(x) <= W / 2 + 3) for (const [dx, dz] of [[-5.7, 12.9], [5.7, 12.9], [0, 5.9]]) { k.box(x + dx, G, dz, 0.26, 0.03, 0.26, TR.dark); k.cyl(x + dx, G + 0.03, dz, 0.03, 0.11, 0.36, 7, '#ff7a35'); k.cyl(x + dx, G + 0.14, dz, 0.062, 0.084, 0.09, 7, C.white); }
  if (s >= 4) for (const x of [-W / 2 + 0.8, W / 2 - 0.8]) k.flag(x, 0.1, -6.9, 5.4, L.flag, { stripe: C.white, w: 1.5, fh: 0.9 });
  k.mark(0, 2.4, -6, '#ffd08a', 1.5); k.mark(-6, 3, 9, '#fff0cc', 2); k.mark(9, 3, 9, '#fff0cc', 1.8);
}
/* x, z, ry = middle of the plot and the way it is turned; box = the ground it takes: middle in the own frame, width, depth;
   costs = opening, then each of the five stars (of station and airport only the opening counts, all prices the game uses are in data/prices.json); node = the street node where its passengers appear */
const TRANSIT = { rome: [
  { id: 'termini', name: 'Roma Termini', kind: 'train', x: 108.7, z: -13, ry: -Math.PI / 2, box: [0, -0.4, 27, 21], tall: [3, 6, 6.6, 7.2, 7.8, 8.6, 9.6], node: 'termini', glow: '#ffd9a0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11],
    text: 'Trains bring guests from all over Italy.', build: buildTermini },
  { id: 'airport', name: 'Fiumicino Airport', kind: 'plane', x: -107.6, z: 20, ry: -Math.PI / 2, box: [-3, 0, 48, 14], tall: [3, 9, 10, 11, 12, 13, 14], node: 'airport', glow: '#dfeaff', costs: [2.5e5, 5e6, 2e8, 8e9, 3e11, 1e13],
    text: 'Planes bring guests from all over the world.', build: buildAirport }
] };
/* Every airport lies on another side of its town, near where the real one is; `ry` = the way its runway lies (0 south, 90 degrees east, 180 north, -90 west). In the west and in the north the camera
   sees its front. The gardens and roads out of town keep clear of the runway, and of where planes come in: from +x of its frame, below 6 metres up to x = 55. The station stands where the lines of its own town come in, `side` = the way it looks (0 south, 90 east, -90 west). Its front is 13.7 metres
   from the middle of its street, that of the airport 10.6. */
const hubPair = (x, z, ax, az, ry, station, airport, side = -90, exit = 0) => [
  { id: 'termini', name: station[0], kind: 'train', x: x - 13.7 * Math.round(Math.sin(side * Math.PI / 180)), z: z - 13.7 * Math.round(Math.cos(side * Math.PI / 180)), ry: side * Math.PI / 180, box: [0, -0.4, 27, 21], tall: [3, 7, 7.6, 8.2, 8.8, 9.6, 10.6], node: 'termini', glow: '#ffd9a0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11], text: station[1], build: buildTermini },
  { id: 'airport', name: airport[0], kind: 'plane', x: ax + 10.6 * Math.sin(ry), z: az + 10.6 * Math.cos(ry), ry, box: [-3, 0, 48, 14], tall: [3, 9, 10, 11, 12, 13, 14], node: 'airport', glow: '#dfeaff', costs: [2.5e5, 5e6, 2e8, 8e9, 3e11, 1e13], text: airport[1], build: buildAirport, ...(exit ? { exit } : {}) }];
TRANSIT.paris = hubPair(-71, -10, 75.6, 21, Math.PI / 2, ['Gare Montparnasse', 'Fast trains bring guests from Bordeaux, Brittany and the Atlantic.'], ['Charles de Gaulle Airport', 'Planes bring guests from all over the world.'], 90, -1);
TRANSIT.berlin = [{ id: 'termini', name: 'Berlin Hauptbahnhof', kind: 'train', x: 16, z: -51, ry: 0, box: [0, -0.2, 28, 17], tall: [3, 9, 11, 14.5, 15.5, 16.5, 17], node: 'termini', glow: '#ffe6c0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11], text: 'A hall of glass high over the street. Trains from Hamburg and Warsaw meet in it and go on right through the town.', build: (k, s) => buildHauptbahnhof(k, s), rail: true }, hubPair(70, -36, 65.5, 56.5, Math.PI / 4, ['Berlin Hauptbahnhof', 'Trains cross on two levels and bring guests from Hamburg, Munich and Warsaw.'], ['Berlin Brandenburg Airport', 'Opened late. Planes are on time.'], -90, 1)[1]];      // rail: its trains go through the town on the viaduct of the plan (viaduct.js)
TRANSIT.cairo = hubPair(31, -57.5, 69, -50, Math.PI * 0.75, ['Ramses Station', 'Trains bring guests along the Nile, from Alexandria to Aswan.'], ['Cairo International Airport', 'Planes bring guests from all over the world.'], 0);
TRANSIT.kyoto = [{ id: 'termini', name: 'Kyoto Station', kind: 'train', x: -8, z: 63.5, ry: Math.PI, box: [0, -0.9, 28, 18.4], tall: [3, 8, 9.5, 11, 12, 13, 13.5], node: 'termini', glow: '#ffe6c0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11], text: 'The bullet trains from Tokyo and Osaka meet high over the street, in a hall of steel and glass.', build: (k, s) => buildKyotoStation(k, s), rail: true }, hubPair(70, 50, -68, 17, -Math.PI / 2, ['', ''], ['Kansai Airport', 'Planes bring guests from all over the world.'])[1]];
TRANSIT.shanghai = hubPair(95, 61, -62, 67, 0, ['Hongqiao Station', 'Fast trains glide in from all over the country, one every few minutes.'], ['Pudong Airport', 'Planes bring guests from all over the world.']);
/* Bad Gastein: a line along the edge of the mountain, high above the town, out of one tunnel and into the next (line: where it lies, its single track, where the tunnels begin, where trains stop) */
TRANSIT.gastein = [{ id: 'termini', name: 'Bad Gastein Station', kind: 'train', x: -72, z: -10, ry: Math.PI / 2, box: [0, 7.2, 25, 7.8], tall: [3, 6, 6.6, 8, 8.4, 11, 11.6], node: 'termini', glow: '#ffd9a0', costs: [6e3, 8e4, 2e6, 8e7, 4e9, 2e11], text: 'Trains come through the tunnels from all over the Alps.', build: buildBahnhof,
  line: { x: -70.2, tracks: [0], half: 2.2, portals: [-30, 10], stop: -10, cross: [] } },
  /* no transport at all, but it works the same way: no income, every star makes the town more attractive */
  { id: 'falls', name: 'Gastein Waterfall', kind: 'falls', x: FALLS.x, z: FALLS.z, ry: FALLS.ry, box: [0, 1.5, 14, 17], back: BACK, tall: [11, 11, 11, 11, 11, 11, 11], node: 'falls', glow: '#8fd8ff', costs: [0, 1500, 4e4, 1.2e6, 5e7, 2.5e9], text: 'It thunders from the mountain right through the middle of town.', build: buildFalls,
    walls: (b) => b.at(0, 0, FALLS.road, FALLS_STREET, () => { for (const e of [-1, 1]) b.box(0, 0.1, e * 3.3, 8.2, 1.2, 0.34, C.white); }) }];
