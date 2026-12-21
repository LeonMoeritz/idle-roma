/* Small places that fill the open ground between the houses, so that every spot has a purpose. Each city has its own list
   (theme.spots): n = how many at most, w, d = size in metres, front to +z, gap = distance between two of a kind,
   tall = would hide an attraction behind it, make(k, r) = builds it around the middle. */
const LOW_WALL = (k, w, d, col, h = 0.42) => { for (const [x, z, a, b] of [[0, -d / 2 + 0.15, w - 0.1, 0.24], [-w / 2 + 0.15, 0, 0.24, d - 0.1], [w / 2 - 0.15, 0, 0.24, d - 0.1], [-w * 0.31, d / 2 - 0.15, w * 0.34, 0.24], [w * 0.31, d / 2 - 0.15, w * 0.34, 0.24]]) k.box(x, 0.02, z, a, h, b, col); };
const BED = (k, w, d, col, wall) => { k.box(0, 0.02, 0, w - 0.2, 0.08, d - 0.2, col); if (wall) LOW_WALL(k, w, d, wall === true ? C.trav : wall); };
/* the same colour for the same house, however often the town is built */
const shadeOf = (k, list) => { const e = k.m.elements; return list[Math.abs(Math.floor(e[12] * 3.7 + e[14] * 5.3)) % list.length]; };
/* a handful that several cities share, in their own colours */
const SPOT = {
  tables: (n, gap, floor, cloths, o = {}) => ({ n, w: 5.4, d: 3.6, gap, make(k, r) {
    k.box(0, 0.02, 0, 5.2, 0.09, 3.4, floor); const c = cloths[Math.floor(r() * cloths.length)], top = o.top || '#fffaf0', seat = o.seat || C.wood;
    for (const x of [-1.6, 0, 1.6]) { const z = x ? 0.45 : -0.6; k.cyl(x, 0.11, z, 0.05, 0.05, 1.95, 5, C.woodDark); k.cyl(x, 0.62, z, 0.48, 0.48, 0.07, 9, top); k.cyl(x, 1.75, z, 0, 1.02, 0.5, 8, c); for (const [a, b] of [[0.75, 0], [-0.75, 0.1]]) { k.box(x + a, 0.11, z + b, 0.34, 0.4, 0.34, seat); k.box(x + a * 1.2, 0.5, z + b, 0.07, 0.42, 0.34, C.woodDark); } }
    for (const x of [-2.35, 2.35]) k.pot(x, 0.1, 1.3, 0.8, o.pot || C.pink); } }),
  market: (n, gap, cloths, goods) => ({ n, w: 6, d: 3.4, gap, make(k, r) { for (const x of [-1.6, 1.6]) { const c = cloths[Math.floor(r() * cloths.length)]; for (const a of [-1.2, 1.2]) for (const b of [-0.7, 0.7]) k.box(x + a, 0.05, b, 0.1, b > 0 ? 1.7 : 2.1, 0.1, C.woodDark); for (let i = 0; i < 6; i++) k.box(x - 1.25 + i * 0.5, 1.86, 0, 0.5, 0.08, 1.8, i % 2 ? '#fbf3e2' : c, { rx: 0.24 }); k.box(x, 0.05, 0.1, 2.3, 0.62, 1, C.wood); goods.forEach((q, i) => { k.box(x - 0.84 + i * 0.56, 0.67, 0.15, 0.48, 0.12, 0.8, C.woodDark); k.ball(x - 0.84 + i * 0.56, 0.8, 0.15, 0.24, q, { detail: 0, sy: 0.6, sz: 1.4 }); }); } k.box(0, 0.05, -0.5, 0.6, 0.5, 0.5, C.wood, { ry: 0.3 }); } }),
  plot: (n, gap, soil, wall, greens) => ({ n, w: 5, d: 4.2, gap, make(k) { BED(k, 5, 4.2, soil, wall); for (let i = 0; i < 4; i++) for (let j = 0; j < 6; j++) k.ball(-1.9 + j * 0.76, 0.24, -1.35 + i * 0.9, 0.24, greens[i % greens.length], { detail: 0, sy: 0.8 }); } }),
  tree: (n, gap, rim, tree, flowers) => ({ n, w: 2.8, d: 2.8, gap, tall: true, make(k, r) { k.cyl(0, 0.02, 0, 1.2, 1.25, 0.3, 10, rim); k.cyl(0, 0.3, 0, 1.05, 1.05, 0.05, 10, '#7f9f4a'); tree(k, r); const c = flowers[Math.floor(r() * flowers.length)]; for (let i = 0; i < 6; i++) k.ball(Math.cos(i * 1.05) * 0.8, 0.42, Math.sin(i * 1.05) * 0.8, 0.17, c, { detail: 0 }); } }),
  bed: (n, gap, rim, flowers, other) => ({ n, w: 2.8, d: 1.8, gap, make(k, r) { if (other && r() < 0.45) return other(k, r); k.box(0, 0.02, 0, 2.5, 0.3, 1.4, rim); k.box(0, 0.3, 0, 2.3, 0.05, 1.2, '#7f9f4a'); for (let i = 0; i < 9; i++) k.ball(-0.95 + (i % 5) * 0.47, 0.44, i < 5 ? -0.3 : 0.3, 0.2, flowers[i % flowers.length], { detail: 0 }); } })
};
function fillTown(spots, kitAt, { free, markBox, veils, atDoor }) {
  const r = rng(404), done = [];
  for (const [t, S] of spots.entries()) for (let i = 0, n = 0; i < 16000 && n < S.n; i++) {
    const m = i < 9000 ? 1 : 0.84, w = S.w * m, d = S.d * m;   // a little smaller where nothing else fits
    const x = MAP.x + (r() - 0.5) * 2 * MAP.a, z = (r() - 0.5) * 2 * MAP.b, e = Streets.nearest(x, z); if (e.d > 24 || e.d < d / 2 + 4.1 || edgeOf(x, z) > 0.965) continue;
    const ry = Math.atan2(e.x - x, e.z - z); if (!free(x, z, w + 0.4, d + 0.4, ry) || S.tall && veils(x, z, 6) || atDoor(x, z)) continue;
    if (done.some((q) => q[2] === t && Math.hypot(q[0] - x, q[1] - z) < S.gap)) continue;
    const k = kitAt(x, z); k.at(x, 0, z, ry, () => S.make(k, r), m); markBox(x, z, w + 0.5, d + 0.5, ry); done.push([x, z, t]); n++;
  }
  window.filled = spots.map((q, t) => done.filter((d) => d[2] === t).length);
}
