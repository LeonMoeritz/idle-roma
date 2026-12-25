/* Small places that fill the open ground between the houses, so that every spot has a purpose. Each city has its own list
   (theme.spots): n = how many at most, w, d = size in metres, front to +z, gap = distance between two of a kind,
   tall = would hide an attraction behind it, make(k, r) = builds it around the middle. */
const LOW_WALL = (k, w, d, col, h = 0.42) => { for (const [x, z, a, b] of [[0, -d / 2 + 0.15, w - 0.1, 0.24], [-w / 2 + 0.15, 0, 0.24, d - 0.1], [w / 2 - 0.15, 0, 0.24, d - 0.1], [-w * 0.31, d / 2 - 0.15, w * 0.34, 0.24], [w * 0.31, d / 2 - 0.15, w * 0.34, 0.24]]) k.box(x, 0.02, z, a, h, b, col); };
/* The ground of a small place. No plate that lies on the street: its corners are round and it runs out in a slope. soft = grass, moss or soil: an edge as it grows. */
const FLOOR = (k, w, d, y, col, soft) => {
  const q = soft ? 0.9 : 0.4, a = w / 2 - 0.12, b = d / 2 - 0.12, pts = [], e = k.m.elements, seed = Math.abs(Math.floor(e[12] * 7.3 + e[14] * 11.9)) + 1, R = rng(seed);
  for (const [cx, cz, t] of [[a - q, b - q, 0], [q - a, b - q, 1], [q - a, q - b, 2], [a - q, q - b, 3]]) for (let i = 0; i < 4; i++) { const g = (t + i / 3) * Math.PI / 2; pts.push([cx + Math.cos(g) * q, cz + Math.sin(g) * q]); }
  if (soft) { const more = []; pts.forEach((p, i) => { const r = pts[(i + 1) % pts.length], l = Math.hypot(r[0] - p[0], r[1] - p[1]), n = Math.max(1, Math.round(l / 0.8)); for (let j = 0; j < n; j++) { const f = 1 - R() * 0.09; more.push([(p[0] + (r[0] - p[0]) * j / n) * f, (p[1] + (r[1] - p[1]) * j / n) * f]); } }); pts.splice(0, pts.length, ...more); }
  trPaved(k, pts, y, soft ? 0.32 : 0.2, -0.04, col);
};
/* A flower: a tuft of leaves, petals like a little bowl, a light middle. s = about its size in metres. */
const bloom = (k, x, y, z, s, col) => { const t = (x * 7.1 + z * 3.7) % 1.3; k.cyl(x, y - s * 0.9, z, s * 0.95, s * 0.25, s * 0.95, 5, C.leaf, { open: true, ry: t }); k.cyl(x, y - s * 0.12, z, s * 0.82, s * 0.2, s * 0.5, 6, col, { ry: t }); k.cyl(x, y + s * 0.36, z, 0, s * 0.34, s * 0.16, 5, col === C.gold ? '#fff3e0' : C.gold, { open: true }); };
/* A frame of stone round soil or grass, w by d outside. */
const KERB = (k, x, z, w, d, h, col, t = 0.16) => { for (const e of [-1, 1]) { k.box(x, -0.04, z + e * (d - t) / 2, w, h + 0.04, t, col); k.box(x + e * (w - t) / 2, -0.04, z, t, h + 0.04, d - 2 * t, col); } };
/* Flowers in rows, each a little out of line, with green between them. */
const FLOWERS = (k, x, y, z, w, d, colors, s = 0.17) => { const n = Math.max(2, Math.round(w / (s * 2.5))), m = Math.max(1, Math.round(d / (s * 2.4))); k.wave(0.015, () => { for (let j = 0; j < m; j++) for (let i = 0; i < n; i++) { const u = Math.sin(i * 5.1 + j * 9.7) * s * 0.3; bloom(k, x + ((i + 0.5) / n - 0.5) * w + u * 0.6, y + s * (0.95 + 0.25 * Math.abs(Math.sin(i * 2.3 + j))), z + ((j + 0.5) / m - 0.5) * d + u, s, colors[(i + j) % colors.length]); } }); };
const BED = (k, w, d, col, wall) => { FLOOR(k, w, d, 0.1, col); if (wall) LOW_WALL(k, w, d, wall === true ? C.trav : wall); };
/* the same colour for the same house, however often the town is built */
const shadeOf = (k, list) => { const e = k.m.elements; return list[Math.abs(Math.floor(e[12] * 3.7 + e[14] * 5.3)) % list.length]; };
/* a handful that several cities share, in their own colours */
const SPOT = {
  tables: (n, gap, floor, cloths, o = {}) => ({ n, w: 5.4, d: 3.6, gap, make(k, r) {
    FLOOR(k, 5.4, 3.6, 0.11, floor); const c = cloths[Math.floor(r() * cloths.length)], top = o.top || '#fffaf0', seat = o.seat || C.wood;
    for (const x of [-1.6, 0, 1.6]) { const z = x ? 0.45 : -0.6; k.cyl(x, 0.11, z, 0.05, 0.05, 1.95, 5, C.woodDark); k.cyl(x, 0.62, z, 0.48, 0.48, 0.07, 9, top); k.cyl(x, 1.75, z, 0, 1.02, 0.5, 8, c); for (const [a, b] of [[0.75, 0], [-0.75, 0.1]]) { k.box(x + a, 0.11, z + b, 0.34, 0.4, 0.34, seat); k.box(x + a * 1.2, 0.5, z + b, 0.07, 0.42, 0.34, C.woodDark); } }
    for (const x of [-2.35, 2.35]) k.pot(x, 0.1, 1.3, 0.8, o.pot || C.pink); } }),
  market: (n, gap, cloths, goods) => ({ n, w: 6, d: 3.4, gap, make(k, r) { for (const x of [-1.6, 1.6]) { const c = cloths[Math.floor(r() * cloths.length)]; for (const a of [-1.2, 1.2]) for (const b of [-0.7, 0.7]) k.box(x + a, 0.05, b, 0.1, b > 0 ? 1.7 : 2.1, 0.1, C.woodDark); for (let i = 0; i < 6; i++) k.box(x - 1.25 + i * 0.5, 1.86, 0, 0.5, 0.08, 1.8, i % 2 ? '#fbf3e2' : c, { rx: 0.24 }); k.box(x, 0.05, 0.1, 2.3, 0.62, 1, C.wood); goods.forEach((q, i) => { k.box(x - 0.84 + i * 0.56, 0.67, 0.15, 0.48, 0.12, 0.8, C.woodDark); k.ball(x - 0.84 + i * 0.56, 0.8, 0.15, 0.24, q, { detail: 0, sy: 0.6, sz: 1.4 }); }); } k.box(0, 0.05, -0.5, 0.6, 0.5, 0.5, C.wood, { ry: 0.3 }); } }),
  plot: (n, gap, soil, wall, greens) => ({ n, w: 5, d: 4.2, gap, make(k) { BED(k, 5, 4.2, soil, wall); for (let i = 0; i < 4; i++) for (let j = 0; j < 6; j++) { const x = -1.9 + j * 0.76, z = -1.35 + i * 0.9, c = greens[i % greens.length]; k.cyl(x, 0.08, z, 0.3, 0.08, 0.26, 6, c, { ry: j }); k.cyl(x, 0.2, z, 0.05, 0.19, 0.24, 5, greens[(i + 1) % greens.length], { ry: j + 0.5 }); } } }),
  tree: (n, gap, rim, tree, flowers) => ({ n, w: 2.8, d: 2.8, gap, tall: true, make(k, r) { k.cyl(0, 0.02, 0, 1.2, 1.25, 0.3, 10, rim); k.cyl(0, 0.3, 0, 1.05, 1.05, 0.05, 10, '#7f9f4a'); tree(k, r); const c = flowers[Math.floor(r() * flowers.length)]; k.wave(0.015, () => { for (let i = 0; i < 7; i++) bloom(k, Math.cos(i * 0.9) * 0.78, 0.5, Math.sin(i * 0.9) * 0.78, 0.17, c); }); } }),
  bed: (n, gap, rim, flowers, other) => ({ n, w: 2.8, d: 1.8, gap, make(k, r) { if (other && r() < 0.45) return other(k, r); KERB(k, 0, 0, 2.5, 1.4, 0.32, rim); k.box(0, 0, 0, 2.2, 0.27, 1.1, '#6b4a34'); FLOWERS(k, 0, 0.27, 0, 2.1, 1.0, flowers); } })
};
function fillTown(spots, kitAt, { free, markBox, veils, atDoor }) {
  const r = rng(404), done = [];
  for (const [t, S] of spots.entries()) for (let i = 0, n = 0; i < (S.tries || 16000) && n < S.n; i++) {
    const m = i < (S.tries || 16000) * 0.56 ? 1 : 0.84, w = S.w * m, d = S.d * m;   // a little smaller where nothing else fits
    const x = MAP.x + (r() - 0.5) * 2 * MAP.a, z = (r() - 0.5) * 2 * MAP.b, e = Streets.around(x, z); if (S.where && !S.where(x, z) || e.d > 24 || e.d < d / 2 + 4.1 || edgeOf(x, z) > 0.965) continue;
    const ry = Math.atan2(e.x - x, e.z - z); if (!free(x, z, w + 0.4, d + 0.4, ry) || S.tall && veils(x, z, 6) || atDoor(x, z)) continue;
    if (done.some((q) => q[2] === t && Math.hypot(q[0] - x, q[1] - z) < S.gap)) continue;
    const k = kitAt(x, z); k.at(x, 0, z, ry, () => S.make(k, r), m); markBox(x, z, w + 0.5, d + 0.5, ry); done.push([x, z, t]); n++;
  }
  window.filled = spots.map((q, t) => done.filter((d) => d[2] === t).length);
}
