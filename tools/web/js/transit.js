/* Roma Termini and Fiumicino airport. s = -1 is the empty site, 0 to 5 the stars they have.
   Both are modelled in the frame of their own plot, with the front facing +z (station) or -z (airport). */
const TR = { glass: '#9fd8ea', steel: '#e9eef2', dark: '#4a5566', stone: '#f6e3bd', trim: '#fff6e4', green: '#2f8f5b', red: '#c9372f' };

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
  kyoto: { ...TR_ROME, stone: KY.plaster, base: KY.wood, roof: KY.tile, main: KY.red, accent: KY.red, flag: KY.red, court: ['#dcd8cb', '#a9a89c', '#eeeae0'], train: ['#fbfcfd', '#2f5fb8'], sleek: true, livery: [[KY.red, C.white], ['#2f5fb8', C.white], ['#f0a0b8', C.white]], fleet: [[KY.red, C.white], ['#2f5fb8', C.white], ['#f0a0b8', C.white]], tree: (k, x, z) => k.blossom(x, z, 0.9, 0.04),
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
  const out = []; for (const t of TRANSIT[CITY.id] || []) { const box = t.kind === 'train' && !t.line ? [-9, 9, -300, 4] : t.kind === 'plane' ? [-60, 32, -4, 44] : null; if (box) for (let a = box[0]; a <= box[1]; a += 5) for (let b = box[2]; b <= box[3]; b += 5) out.push(toWorld(t, a, b)); } return out;
}

/* Rounded/chamfered rectangle outline in XZ for forecourts, aprons, and clearings. */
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
  for (let i = 0; i < n; i++) { const x = (i + 0.5) / n * W - W / 2; if (Math.abs(x) < 2.6) continue; k.box(x, 0.1, 5.93, 1.25, 1.9, 0.12, TR.trim); k.lit(dusk(0.02, 0.3), () => k.box(x, 0.12, 5.98, 0.95, 1.7, 0.12, '#4b6f86')); if (H > 4) k.lit(dusk(0.02, 0.6), () => k.box(x, 2.9, 5.93, 0.9, 0.8, 0.12, '#4b6f86')); }
  for (const e of [-1, 1]) for (const z of [1.9, 3.4, 4.9]) for (let y = 1; y < H - 1; y += 1.7) k.lit(dusk(0.02, 0.6), () => k.box(e * W / 2, y, z, 0.12, 0.9, 0.8, '#4b6f86')); if (L.centre) L.centre(k, s, H, W); else { for (const x of [-1, 1]) k.box(x * W * 0.32, H + 0.35, 3.4, W * 0.22, 0.4, 3, TR.glass);
  k.box(0, 0.04, 3.6, 4.2, H + 1.3, 5.3, '#e9b26c'); k.gable(0, H + 1.34, 3.6, 4.6, 1, 5.5, gold ? C.gold : C.terra); k.cyl(0, H + 0.4, 6.24, 0.78, 0.78, 0.14, 16, TR.trim, { rx: Math.PI / 2 }); k.box(0, H + 0.4, 6.42, 0.09, 0.55, 0.05, C.dark); k.box(0.17, H + 0.4, 6.42, 0.42, 0.09, 0.05, C.dark); k.box(0, 0.1, 6.24, 2.4, 2.2, 0.12, C.dark); }
  if (s >= 3) for (let i = 0; i < 12; i++) { const a = (i / 12 - 0.5) * W, b = ((i + 1) / 12 - 0.5) * W; k.quad([a, 3.3, 6], [b, 3.3, 6], [b, 2.75, 8.6], [a, 2.75, 8.6], i % 2 ? TR.steel : TR.trim); if (i % 3 === 1) k.cyl(a, 0.04, 8.2, 0.09, 0.09, 2.8, 5, TR.dark); }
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
function buildPlane(k, main = TR.green, tail = TR.red) {   // nose towards +z, wheels at y = 0
  const g = { rx: Math.PI / 2 }; k.cyl(0, 1.15, -3.1, 0.62, 0.62, 6, 10, C.white, g); k.ball(0, 1.15, 2.9, 0.62, C.white, { sz: 1.7 }); k.cyl(0, 1.15, -5, 0.62, 0.16, 1.9, 10, C.white, g); k.ball(0, 1.42, 3.2, 0.36, TR.dark, { sz: 1.2 });
  for (const s of [-1, 1]) {
    k.box(s * 0.6, 0.95, -0.1, 0.05, 0.16, 5.6, main); for (let i = 0; i < 8; i++) k.lit(-1.4, () => k.box(s * 0.61, 1.28, -2.2 + i * 0.6, 0.05, 0.2, 0.26, '#7fb8cc'));
    k.quad([s * 0.4, 0.95, 1.1], [s * 5, 1.25, -1.6], [s * 5, 1.25, -2.4], [s * 0.4, 0.95, -1.3], '#eef2f5'); k.box(s * 5, 1.2, -2, 0.08, 0.6, 0.6, main); k.cyl(s * 2, 0.62, -0.9, 0.32, 0.32, 1.3, 8, main, g); k.quad([s * 0.1, 1.4, -3.4], [s * 1.9, 1.55, -4.4], [s * 1.9, 1.55, -4.9], [s * 0.1, 1.4, -4.5], '#dfe6ec'); k.cyl(s * 0.5, 0.18, -0.6, 0.18, 0.18, 0.16, 7, TR.dark, { rz: Math.PI / 2 });
  }
  k.box(0, 1.5, -4.1, 0.12, 1.7, 1.2, main, { rx: -0.35 }); k.box(0, 2.3, -4.4, 0.14, 0.7, 1.05, tail, { rx: -0.35 }); k.cyl(0, 0.18, 2.3, 0.16, 0.16, 0.14, 7, TR.dark, { rz: Math.PI / 2 });
}
function buildTrain(k) {   // three cars, the front at z = 0 pointing to +z
  const L = trLook(), [body, band] = L.train;
  for (let c = 0; c < 3; c++) k.at(0, 0, -c * 5.1 - 2.4, c === 2 ? Math.PI : 0, () => {
    k.box(0, 0.45, 0, 1.9, 1.75, 4.8, body); k.box(0, 0.4, 0, 1.96, 0.5, 4.86, band); k.box(0, 2.2, 0, 1.6, 0.16, 4.5, '#aab4bf'); k.box(0, 0.2, 0, 1.5, 0.3, 4, TR.dark); for (const s of [-1, 1]) for (let i = 0; i < 4; i++) k.lit(-1.5, () => k.box(s * 0.95, 1.25, -1.65 + i * 1.1, 0.08, 0.6, 0.75, '#7fb8cc'));
    if (c === 1) { k.beam([0, 2.3, 0.5], [0, 3.4, 0], 0.07, TR.dark); k.box(0, 3.4, 0, 1.3, 0.07, 0.12, TR.dark); return; }
    if (L.sleek) { /* the long nose of a bullet train */ k.ao = false; const P = [[2.4, 0.95, 2.2], [3.3, 0.85, 1.75], [4.1, 0.6, 1.05]]; for (let i = 0; i < 2; i++) { const [z, w, y] = P[i], [q, v, h] = P[i + 1]; for (const e of [-1, 1]) { const a = [e * w, 0.4, z], b = [e * v, 0.4, q], c = [e * v, h, q], d = [e * w, y, z]; e > 0 ? k.raw([...a, ...c, ...b, ...a, ...d, ...c], i ? band : body) : k.raw([...a, ...b, ...c, ...a, ...c, ...d], i ? band : body); } k.quad([-w * 0.96, y, z], [w * 0.96, y, z], [v * 0.96, h, q], [-v * 0.96, h, q], i ? body : TR.dark); k.quad([-w, y - 0.02, z], [w, y - 0.02, z], [v, h - 0.02, q], [-v, h - 0.02, q], body); } k.box(0, 0.4, 4.05, 1.2, 0.62, 0.1, band); k.ao = true; k.lit(-2, () => { for (const x of [-0.4, 0.4]) k.box(x, 0.7, 4.12, 0.22, 0.16, 0.06, '#fff2c4'); }); return; }
    k.box(0, 0.45, 2.5, 1.7, 1.1, 0.5, band, { taper: 0.8 }); k.box(0, 1.35, 2.42, 1.5, 0.7, 0.16, TR.dark); k.lit(-2, () => { for (const x of [-0.55, 0.55]) k.box(x, 0.75, 2.75, 0.24, 0.18, 0.06, '#fff2c4'); });
  });
}
/* the frame sits in the middle of the terminal; the apron lies behind it, then the taxiway and the runway at z = 27 */
function buildAirport(k, s) {
  const L = trLook();
  k.ao = false;
  /* Soft organic mowed-meadow variation integrated directly over the flat Tuscan terrain (no rectangular grass slab). */
  const meadows = [
    [-22, 18, 16, 9, 81, '#8cc049'], [-4, 19, 14, 8, 82, '#99c954'], [15, 20, 12, 7.5, 83, '#8ab947'],
    [-34, 6, 10, 6.5, 84, '#98c852'], [18, 3, 9.5, 6, 85, '#8cbe48'], [-14, 34, 18, 5.5, 86, '#96c751'],
    [-40, 29, 11, 6, 87, '#8cc049'], [16, 33, 10, 5.5, 88, '#9bc956']
  ];
  for (const [mx, mz, rx, rz, sd] of meadows) k.slab(trBlob(mx, mz, rx, rz, 10, sd, 0.24), 0.012 + (sd % 3) * 0.004, 0, L.meadow[sd - 81]);
  if (s < 0) {
    /* Unopened site: organic construction clearing + softly graded dirt airstrip instead of harsh rectangles. */
    k.slab(trBlob(0, 0.2, 16.5, 7.2, 16, 91, 0.18, { minZ: -6.6 }), 0.049, 0, '#bc9059');
    k.slab(trBlob(-2.5, 0.4, 11.8, 4.8, 12, 92, 0.22, { minZ: -6.0 }), 0.053, 0, '#ae824d');
    k.slab(trBlob(-7.5, 0.8, 4.6, 2.5, 9, 93, 0.22), 0.056, 0, '#d4ba8b');
    k.slab(trBlob(6.2, -0.6, 4.2, 2.2, 8, 94, 0.24), 0.056, 0, '#ceb180');
    /* Unpaved dirt airstrip with tapered gravel verge and subtle longitudinal wheel ruts. */
    k.slab(trChamfer(-15, 27, 77, 10.6, 2.6), 0.024, 0, '#b5a27a');
    k.slab(trChamfer(-15, 27, 73, 8.2, 1.8), 0.04, 0, '#c8b07b');
    for (const dz of [-1.8, 1.8]) k.slab(trChamfer(-15, 27 + dz, 66, 1.55, 0.7), 0.048, 0, '#b89e6d');
    k.slab(trBlob(-26, 27.4, 9.5, 2.0, 10, 102, 0.18), 0.046, 0, '#bfa674');
    k.slab(trBlob(4, 26.6, 8.2, 1.9, 10, 103, 0.18), 0.046, 0, '#bfa674');
    k.ao = true;
    k.rubble(-8, 0, 3.4, 9, C.trav); buildScaffold(k, 5);
    for (const y of [0.35, 0.75]) k.box(0, y, -6.6, 29, 0.14, 0.1, y > 0.5 ? C.red : C.white);
    k.cyl(24, 0, 20, 0.07, 0.1, 3.2, 5, C.white); k.wave(0.05, () => k.cyl(24.8, 3, 20, 0.12, 0.32, 1.5, 7, '#ff8a3c', { rz: Math.PI / 2 }));
    return;
  }
  /* Runway with tapered compacted-gravel verge so dark tarmac blends naturally into the meadow. */
  k.slab(trChamfer(-15, 27, 81.5, 11.4, 2.8), 0.036, 0, '#b2a68f');
  k.slab(trChamfer(-15, 27, 79.4, 9.6, 1.6), 0.055, 0, '#9a938d');
  k.box(-15, 0.055, 27, 78, 0.065, 8.4, '#77727e');
  /* Chamfered apron concrete pad + taxiway links with flared joints and subtle panel variation. */
  k.slab(trChamfer(-6, 11, 61.6, 12.2, 2.4), 0.038, 0, '#b8b0a3');
  k.slab(trChamfer(-6, 11, 59.8, 10.6, 1.8), 0.105, 0.06, '#c9c3bd', '#a9a29a');
  for (const [px, pz, pw, pd, col] of [[-24, 11, 14, 8.6, '#d3cdc6'], [-4, 10.8, 15, 8.8, '#c2bcb6'], [14, 11.2, 13, 8.2, '#d1cbc4']]) k.slab(trChamfer(px, pz, pw, pd, 0.9), 0.114, 0, col);
  for (const x of [-31, 18]) {
    k.slab([[x - 4.4, 15.6], [x + 4.4, 15.6], [x + 3.1, 18], [x + 3.1, 21.2], [x + 4.6, 23.2], [x - 4.6, 23.2], [x - 3.1, 21.2], [x - 3.1, 18]], 0.102, 0.05, '#a8a2a4', '#948e8e');
  }
  k.ao = true;
  k.cyl(24, 0, 20, 0.07, 0.1, 3.2, 5, C.white); k.wave(0.05, () => k.cyl(24.8, 3, 20, 0.12, 0.32, 1.5, 7, '#ff8a3c', { rz: Math.PI / 2 }));
  for (let x = -46; x <= 16; x += 6) k.box(x, 0.12, 27, 3, 0.04, 0.36, C.white); for (const x of [-52, 22]) for (let i = 0; i < 6; i++) k.box(x, 0.12, 24.2 + i * 1.12, 2.6, 0.04, 0.5, C.white); for (let x = -52; x <= 23; x += 7.5) for (const z of [22.4, 31.6]) k.lit(-2.2, () => k.box(x, 0.04, z, 0.24, 0.24, 0.24, '#ffe9a3')); for (let x = -30; x <= 20; x += 5) k.box(x, 0.12, 15.6, 2.4, 0.04, 0.16, C.gold);
  /* terminal: longer and higher with every star */
  const W = [12, 17, 22, 27, 32, 35][s], H = [2.8, 3.1, 3.5, 3.9, 4.4, 4.8][s], gold = s >= 5, trim = gold ? C.gold : L.main, n = Math.round(W / 1.6), N = 14;
  k.slab(trChamfer(0, -0.7, W + 2.8, 13.4, 1.8, true, true), 0.1, 0.08, L.court[0], L.court[1]);
  k.slab(trChamfer(0, -4.6, W + 0.6, 4.2, 1.2, true, false), 0.106, 0, L.court[2]);
  k.box(0, 0.1, 0, W, H, 7.4, s < 2 ? L.stone : TR.steel); k.box(0, 0.1, 0, W + 0.1, 0.45, 7.5, s < 2 ? L.base : '#8fa3b5');
  for (let i = 0; i < n; i++) for (const z of [-3.72, 3.72]) k.lit(dusk(0.02, 0.25), () => k.box((i + 0.5) / n * W - W / 2, 0.75, z, W / n - 0.3, H - 1.5, 0.12, i % 2 ? '#5f97b0' : '#6ea6bd'));
  if (s < 2) L.sleek ? k.jroof(0, H + 0.1, 0, W + 1.6, 9.4, 1.6, L.roof) : k.hip(0, H + 0.1, 0, W + 1, 1.3, 8.6, L.roof); else for (let i = 0; i < N; i++) {
    const f = (j) => [(j / N - 0.5) * (W + 1.6), H + 0.5 + Math.abs(Math.sin(j / N * Math.PI * (s >= 4 ? 4 : 3))) * (0.7 + s * 0.12)], [a, y] = f(i), [b, q] = f(i + 1);
    k.quad([a, y, -5], [b, q, -5], [b, q, 4.8], [a, y, 4.8], gold && i % 2 ? '#ffd968' : i % 2 ? '#ffffff' : '#dfe8ee'); for (const z of [4.8, -5]) k.beam([a, y, z], [b, q, z], 0.22, trim); k.quad([a, H, 3.6], [b, H, 3.6], [b, q, 3.6], [a, y, 3.6], TR.glass); k.quad([b, H, -3.6], [a, H, -3.6], [a, y, -3.6], [b, q, -3.6], TR.glass);
  }
  k.box(0, 0.1, -4.4, 3.4, 2.4, 1.6, L.main); k.box(0, 0.12, -5.22, 2.2, 1.9, 0.12, TR.dark); for (const x of [-W / 2 - 0.2, W / 2 + 0.2]) k.lamp(x, -6, 2.7, 0.08);
  for (let x = 3.6; x < W / 2; x += 3.4) for (const e of [-1, 1]) { k.box(e * x, 0.1, -6.3, 1.7, 0.36, 0.6, C.travLight); k.box(e * x, 0.46, -6.3, 1.5, 0.3, 0.44, '#5f9f55'); }
  /* control tower */
  const th = 5.6 + s * 0.9, tx = -W / 2 - 4; k.cyl(tx, 0, 0.5, 0.8, 1.15, th, 9, C.white); k.cyl(tx, th * 0.5, 0.5, 1, 1.04, 0.5, 9, L.accent); k.cyl(tx, th, 0.5, 1.9, 1, 0.7, 9, TR.steel); k.lit(-1.5, () => k.cyl(tx, th + 0.7, 0.5, 2, 1.75, 1, 9, '#7fc4dc')); k.cyl(tx, th + 1.7, 0.5, 1.2, 2.1, 0.4, 9, trim); k.cyl(tx, th + 2.1, 0.5, 0.04, 0.07, 1.7, 5, TR.dark); k.lit(-2.5, () => k.ball(tx, th + 3.8, 0.5, 0.17, '#ff5a4a', { detail: 0 }));
  /* parked planes and the bridges that lead to them */
  const stand = [-1, -13, 11], livery = L.livery; for (let i = 0; i < Math.min(3, Math.ceil(s / 2 + 0.5)); i++) { const x = stand[i]; if (Math.abs(x) > W / 2 + 3) continue; k.at(x, 0.12, 10.6, Math.PI, () => buildPlane(k, ...livery[i])); if (s >= 3) { k.box(x + 1.6, 1.1, 5.4, 0.9, 1, 3.6, TR.steel); k.box(x + 1.6, 1.4, 5.4, 0.96, 0.4, 3.4, TR.glass); k.cyl(x + 1.6, 0, 6.9, 0.1, 0.14, 1.1, 5, TR.dark); } }
  if (s >= 1) for (let i = 0; i < 2 + s; i++) { const x = 19 + (i % 3) * 1.9, z = 7 + Math.floor(i / 3) * 1.8; k.box(x, 0.2, z, 1.4, 0.5, 0.9, i ? C.gold : L.main); k.box(x - 0.3, 0.7, z, 0.5, 0.45, 0.8, TR.dark); }
  if (s >= 4) for (const x of [-W / 2 + 2, W / 2 - 2]) k.flag(x, 0.1, -6.2, 5.4, L.flag, { stripe: C.white, w: 1.5, fh: 0.9 });
  k.mark(0, 2.4, -6, '#ffd08a', 1.5); k.mark(-6, 3, 9, '#fff0cc', 2); k.mark(9, 3, 9, '#fff0cc', 1.8);
}
/* x, z, ry = middle of the plot and the way it is turned; box = the ground it takes: middle in the own frame, width, depth;
   costs = opening, then each of the five stars (of station and airport only the opening counts, see HUB_STAR_COSTS in economy.gd); node = the street node where its passengers appear */
const TRANSIT = { rome: [
  { id: 'termini', name: 'Roma Termini', kind: 'train', x: 108.7, z: -13, ry: -Math.PI / 2, box: [0, -0.4, 27, 21], tall: [3, 6, 6.6, 7.2, 7.8, 8.6, 9.6], node: 'termini', glow: '#ffd9a0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11],
    text: 'Trains bring guests from all over Italy.', build: buildTermini },
  { id: 'airport', name: 'Fiumicino Airport', kind: 'plane', x: -84, z: 90, ry: 0, box: [-3, 0, 48, 14], tall: [3, 9, 10, 11, 12, 13, 14], node: 'airport', glow: '#dfeaff', costs: [2.5e5, 5e6, 2e8, 8e9, 3e11, 1e13],
    text: 'Planes bring guests from all over the world.', build: buildAirport }
] };
/* The other cities have a terminus at the eastern edge of town and an airport in the south west. The front of the station is 13.7 metres from the middle of its street, that of the airport 10.6. */
const hubPair = (x, z, ax, az, ry, station, airport) => [
  { id: 'termini', name: station[0], kind: 'train', x: x + 13.7, z, ry: -Math.PI / 2, box: [0, -0.4, 27, 21], tall: [3, 7, 7.6, 8.2, 8.8, 9.6, 10.6], node: 'termini', glow: '#ffd9a0', costs: [5e3, 6e4, 1.5e6, 6e7, 3e9, 1.5e11], text: station[1], build: buildTermini },
  { id: 'airport', name: airport[0], kind: 'plane', x: ax + 10.6 * Math.sin(ry), z: az + 10.6 * Math.cos(ry), ry, box: [-3, 0, 48, 14], tall: [3, 9, 10, 11, 12, 13, 14], node: 'airport', glow: '#dfeaff', costs: [2.5e5, 5e6, 2e8, 8e9, 3e11, 1e13], text: airport[1], build: buildAirport }];
TRANSIT.paris = hubPair(77, 33, 38, 70, 0.2, ['Gare du Nord', 'Fast trains bring guests from London, Brussels and all over France.'], ['Charles de Gaulle Airport', 'Planes bring guests from all over the world.']);
TRANSIT.berlin = hubPair(70, -36, -50, 53, -0.1, ['Berlin Hauptbahnhof', 'Trains cross on two levels and bring guests from Hamburg, Munich and Warsaw.'], ['Berlin Brandenburg Airport', 'Opened late. Planes are on time.']);
TRANSIT.cairo = hubPair(70, -36, -50, 53, -0.1, ['Ramses Station', 'Trains bring guests along the Nile, from Alexandria to Aswan.'], ['Cairo International Airport', 'Planes bring guests from all over the world.']);
TRANSIT.kyoto = hubPair(70, 50, -50, 56.4, -0.06, ['Kyoto Station', 'The bullet train brings guests from Tokyo and Osaka.'], ['Kansai Airport', 'Planes bring guests from all over the world.']);
/* Bad Gastein: a line along the edge of the mountain, high above the town, out of one tunnel and into the next (line: where it lies, its single track, where the tunnels begin, where trains stop) */
TRANSIT.gastein = [{ id: 'termini', name: 'Bad Gastein Station', kind: 'train', x: -72, z: -10, ry: Math.PI / 2, box: [0, 7.2, 25, 7.8], tall: [3, 6, 6.6, 8, 8.4, 11, 11.6], node: 'termini', glow: '#ffd9a0', costs: [6e3, 8e4, 2e6, 8e7, 4e9, 2e11], text: 'Trains come through the tunnels from all over the Alps.', build: buildBahnhof,
  line: { x: -70.2, tracks: [0], half: 2.2, portals: [-30, 10], stop: -10, cross: [] } },
  /* no transport at all, but it works the same way: no income, every star makes the town more attractive */
  { id: 'falls', name: 'Gastein Waterfall', kind: 'falls', x: FALLS.x, z: FALLS.z, ry: FALLS.ry, box: [0, 1.5, 14, 17], back: BACK, tall: [11, 11, 11, 11, 11, 11, 11], node: 'falls', glow: '#8fd8ff', costs: [0, 1500, 4e4, 1.2e6, 5e7, 2.5e9], text: 'It thunders from the mountain right through the middle of town.', build: buildFalls,
    walls: (b) => b.at(0, 0, FALLS.road, FALLS_STREET, () => { for (const e of [-1, 1]) b.box(0, 0.1, e * 3.3, 8.2, 1.2, 0.34, C.white); }) }];
