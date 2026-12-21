/* The underground car park in the middle of each city. Like the station it opens first and then wins five stars.
   Own frame: the street lies at +z. Cars come from +x, so they go down on the right half of the ramp and up on the left. */
const PARK = { w: 16, d: 8.8, ramp: -4.3, half: 2.6, top: 3.9, foot: -2.7, deep: 2.75, lane: 1.3, door: 4.4, run: 3.3 };

/* Close to the middle of town, at a calm piece of street, open towards the camera. */
function placeParking(free, markBox, veils, zebras) {
  const mid = PIAZZA ? [PIAZZA.x, PIAZZA.z] : [MAP.x, MAP.z], list = [];
  for (const e of Streets.edges) {
    if (e.outer || e.ring || e.bridge || (e.a + e.b).includes('gate')) continue; const n = e.pts.length - 1;
    for (let i = 3; i < n - 2; i++) for (const s of [1, -1]) {
      const p = e.pts[i], o = s * (4 + PARK.d / 2), x = p[0] + p[2] * o, z = p[1] + p[3] * o, ry = Math.atan2(-p[2] * s, -p[3] * s), front = Math.sin(ry) + Math.cos(ry); if (front < 0.1 || !free(x, z, PARK.w + 0.2, PARK.d, ry) || veils(x, z, 4)) continue;
      const at = (a, b) => [x + Math.cos(ry) * a + Math.sin(ry) * b, z - Math.sin(ry) * a + Math.cos(ry) * b], g = at(PARK.ramp, PARK.d / 2 + 3); if (zebras.some((q) => Math.hypot(q[0] - g[0], q[1] - g[1]) < 6.1)) continue;
      const near = Streets.nearest(...g), bend = Math.abs(p[2] * e.pts[i + 3][3] - p[3] * e.pts[i + 3][2]) + Math.abs(p[2] * e.pts[i - 3][3] - p[3] * e.pts[i - 3][2]); if (bend > 0.35 || near.d > 1.6) continue;
      const d = e.len * i / n + PARK.ramp * (s > 0 ? -1 : 1); if (d < streetEnd(e, 0) + 6 || d > e.len - streetEnd(e, 1) - 6) continue;
      list.push({ x, z, ry, e, i, s, at, score: Math.hypot(x - mid[0], z - mid[1]) + bend * 25 - front * 4 });
    }
  }
  const q = list.sort((a, b) => a.score - b.score)[0]; if (!q) { console.warn('no place for the car park'); return null; }
  markBox(q.x, q.z, PARK.w + 0.4, PARK.d + 0.4, q.ry);
  return Object.assign(q, { id: 'parking', name: 'Underground parking', kind: 'parking', box: [0, 0, PARK.w, PARK.d], tall: [2.4, 3.2, 4.2, 4.6, 5, 5.4, 6.2], node: 'parking', glow: '#dfeaff', costs: [5e4, 8e5, 2.5e7, 1e9, 5e10, 2.5e12], text: 'Guests leave their cars below the city.', build: buildParking,
    ramp: q.at(PARK.ramp, PARK.top), stand: q.at(PARK.door, PARK.d / 2 + 1.05), hole: [[PARK.ramp - PARK.half, PARK.foot], [PARK.ramp + PARK.half, PARK.foot], [PARK.ramp + PARK.half, PARK.top], [PARK.ramp - PARK.half, PARK.top]].map(([a, b]) => q.at(a, b)) });
}
/* Is this spot in front of the ramp? Nothing may stand there. */
const atRamp = (q, x, z) => { if (!q) return false; const dx = x - q.x, dz = z - q.z, c = Math.cos(q.ry), s = Math.sin(q.ry); return Math.abs(c * dx - s * dz - PARK.ramp) < 4.6 && s * dx + c * dz > 0 && s * dx + c * dz < PARK.d / 2 + 5; };

/* Cuts a hole into a finished mesh, seen from above: everything inside the convex outline goes. */
function cutHole(geo, outline) {
  const names = ['position', 'color', 'aFx'], size = names.map((n) => geo.attributes[n].itemSize), src = names.map((n) => geo.attributes[n].array), width = size.reduce((a, b) => a + b), out = names.map(() => []);
  const cx = outline.reduce((a, p) => a + p[0], 0) / outline.length, cz = outline.reduce((a, p) => a + p[1], 0) / outline.length, x0 = Math.min(...outline.map((p) => p[0])), x1 = Math.max(...outline.map((p) => p[0])), z0 = Math.min(...outline.map((p) => p[1])), z1 = Math.max(...outline.map((p) => p[1]));
  const lines = outline.map((a, i) => { const b = outline[(i + 1) % outline.length]; let nx = b[1] - a[1], nz = a[0] - b[0]; if (nx * (cx - a[0]) + nz * (cz - a[1]) > 0) { nx = -nx; nz = -nz; } return (v) => nx * (v[0] - a[0]) + nz * (v[2] - a[1]); });   // > 0 outside
  const emit = (poly) => { for (let i = 1; i < poly.length - 1; i++) for (const v of [poly[0], poly[i], poly[i + 1]]) { let o = 0; names.forEach((_, k) => { for (let j = 0; j < size[k]; j++) out[k].push(v[o++]); }); } };
  const half = (poly, f, sg) => { const r = []; poly.forEach((a, i) => { const b = poly[(i + 1) % poly.length], u = sg * f(a), v = sg * f(b); if (u >= 0) r.push(a); if ((u > 0 && v < 0) || (u < 0 && v > 0)) { const t = u / (u - v); r.push(a.map((q, j) => q + (b[j] - q) * t)); } }); return r.length > 2 ? r : null; };
  for (let i = 0; i < src[0].length / 3; i += 3) {
    let tri = [0, 1, 2].map((k) => { const v = []; names.forEach((_, n) => { for (let j = 0; j < size[n]; j++) v.push(src[n][(i + k) * size[n] + j]); }); return v; });
    if (Math.max(...tri.map((v) => v[0])) < x0 || Math.min(...tri.map((v) => v[0])) > x1 || Math.max(...tri.map((v) => v[2])) < z0 || Math.min(...tri.map((v) => v[2])) > z1) { emit(tri); continue; }
    for (const f of lines) { const o = half(tri, f, 1); if (o) emit(o); tri = half(tri, f, -1); if (!tri) break; }
  }
  const g = new THREE.BufferGeometry(); names.forEach((n, k) => g.setAttribute(n, new THREE.Float32BufferAttribute(out[k], size[k]))); g.computeVertexNormals(); g.computeBoundingSphere(); return g;
}

/* a white P on a blue board, facing +z */
function signP(k, x, y, z, r, gold) {
  k.box(x, y - r, z, r * 2, r * 2, 0.16, gold ? C.gold : '#ffffff'); k.lit(0.25, () => { k.box(x, y - r * 0.9, z, r * 1.8, r * 1.8, 0.22, '#2468d8'); const b = (dx, dy, w, h) => k.box(x + dx * r, y + dy * r, z, w * r, h * r, 0.28, '#ffffff'); b(-0.3, -0.65, 0.26, 1.3); b(0.05, 0.4, 0.6, 0.25); b(0.05, -0.12, 0.6, 0.25); b(0.32, -0.02, 0.24, 0.6); });
}
function parkedCar(k, x, z, ry, color) { k.at(x, 0.12, z, ry, () => { k.box(0, 0.28, 0, 1.3, 0.46, 2.6, color, { taper: 0.96 }); k.box(0, 0.74, -0.12, 1.16, 0.46, 1.5, color, { taper: 0.78 }); glass(k, 0.77, -0.12, 1.19, 0.3, 1.54, 0.85); wheels(k, 0.66, 0.85, 0.28); }); }

function buildParking(k, s) {
  const { w: W, d: D, ramp: X, half: H, top, foot, deep } = PARK, L = X - H, Rr = X + H;
  if (s < 0) {   // the building site: the ramp is still boarded over
    k.box(0, 0.02, 0, W, 0.06, D, '#b98a55'); k.box(X, 0.07, (top + foot) / 2, H * 2 + 0.6, 0.1, top - foot + 0.6, C.wood); for (let i = 0; i < 6; i++) k.box(X, 0.17, foot + 0.3 + i * 1.2, H * 2 + 0.4, 0.05, 0.9, i % 2 ? C.ochre : C.woodDark);
    k.rubble(3.4, -1.4, 2, 9, '#a98a66'); k.box(6.4, 0.06, 2.4, 1.9, 0.9, 1.2, C.gold); k.box(6.9, 0.96, 2.4, 0.9, 0.9, 1.1, '#3a4a66'); k.beam([5.8, 0.9, 2.4], [4.4, 2.2, 2.4], 0.22, C.gold); k.beam([4.4, 2.2, 2.4], [3.6, 0.7, 2.4], 0.18, C.gold); k.box(3.5, 0.3, 2.4, 0.5, 0.5, 0.7, C.iron);
    for (let i = 0; i < 9; i++) { const x = -W / 2 + (i + 0.5) * W / 9; for (const z of [D / 2 - 0.2, -D / 2 + 0.2]) { k.box(x, 0.35, z, W / 9 - 0.12, 0.34, 0.1, i % 2 ? C.red : C.white); k.box(x - W / 18, 0, z, 0.12, 0.9, 0.14, C.wood); } } return;
  }
  const gold = s >= 5, metal = gold ? C.gold : '#e9eef2', wall = '#cfc7bb', open = 0.06, floor = ['#c9c2b8', '#d8cdb9', '#e4d5b8', '#ead9b8', '#efdfbf', '#f3e4c4'][s];
  /* plaza around the ramp */
  const pad = (x0, x1, z0, z1) => k.box((x0 + x1) / 2, -0.05, (z0 + z1) / 2, x1 - x0, 0.05 + open, z1 - z0, floor); pad(Rr, W / 2, -D / 2, D / 2); pad(-W / 2, L, -D / 2, D / 2); pad(L, Rr, -D / 2, foot); 
  if (s >= 2) for (const [x, z, w, d] of [[2.4, 1, 1.9, 1.2], [0.3, -2.6, 1.5, 1.1], [7, 0.4, 1.3, 1.8], [4.6, -0.4, 1.6, 1], [0.4, 2.9, 1.4, 1]]) k.box(x, 0.062, z, w, 0.012, d, gold ? '#ffe3a1' : '#f7ecd6');
  /* lowered kerb: the drive between the ramp and the road */
  k.quad([L + 0.1, 0.14, D / 2 - 0.05], [Rr - 0.1, 0.14, D / 2 - 0.05], [Rr + 0.9, 0.14, D / 2 + 1.95], [L - 0.9, 0.14, D / 2 + 1.95], '#8f8a96'); k.quad([L, 0.03, top], [Rr, 0.03, top], [Rr - 0.1, 0.14, D / 2 - 0.05], [L + 0.1, 0.14, D / 2 - 0.05], '#8f8a96');
  /* the ramp: two lanes down to a dark hall */
  const slope = (x0, x1, up, col) => k.quad([x0, up, top], [x1, up, top], [x1, up - deep, foot], [x0, up - deep, foot], col); slope(L, Rr, 0.02, '#8a8590');
  for (let i = 0; i < 5; i++) { const f = (t) => [top + (foot - top) * t, -deep * t + 0.05], [z0, y0] = f(0.1 + i * 0.18), [z1, y1] = f(0.2 + i * 0.18); k.quad([X - 0.07, y0, z0], [X + 0.07, y0, z0], [X + 0.07, y1, z1], [X - 0.07, y1, z1], '#fff3d6'); }
  k.quad([L, -deep - 0.02, foot - 1.2], [Rr, -deep - 0.02, foot - 1.2], [Rr, 0, foot - 1.2], [L, 0, foot - 1.2], '#262833'); k.quad([L, -deep + 0.02, foot], [Rr, -deep + 0.02, foot], [Rr, -deep + 0.02, foot - 1.2], [L, -deep + 0.02, foot - 1.2], '#4b4954');
  for (const x of [L - 0.14, Rr + 0.14]) { k.box(x, -deep - 0.1, (top + foot) / 2 - 0.6, 0.28, deep + 0.1 + (s ? 0.62 : 0.5), top - foot + 1.2, wall); k.box(x, s ? 0.6 : 0.5, (top + foot) / 2, 0.4, 0.1, top - foot + 0.2, gold ? C.gold : s >= 2 ? C.white : '#b5aca0'); }
  k.box(X, -0.34, foot - 0.1, H * 2 + 0.5, 1.1, 0.34, wall); k.box(X, 0.72, foot - 0.1, H * 2 + 0.7, 0.12, 0.5, gold ? C.gold : '#2468d8'); k.lit(-1.6, () => { k.box(X, -0.2, foot + 0.1, 3.6, 0.16, 0.06, '#fff3c9'); for (const [x, c] of [[X + PARK.lane, '#37d15f'], [X - PARK.lane, '#ff5a4a']]) k.box(x, 0.3, foot + 0.1, 1.1, 0.24, 0.06, c); });
  k.mark(X, 0.4, foot + 1.2, '#dfeaff', 1.1);
  /* a barrier for each lane, standing open, with the ticket machine between them */
  k.box(X, 0.05, top + 0.2, 0.34, 1.1, 0.4, C.gold); for (const [x, sg] of [[L + 0.12, -1], [Rr - 0.12, 1]]) { k.box(x, 0.05, top + 0.2, 0.24, 0.9, 0.3, '#3f4a5a'); for (let i = 0; i < 5; i++) k.box(x + sg * 0.02, 0.9 + i * 0.42, top + 0.2, 0.1, 0.42, 0.1, i % 2 ? C.white : C.red); }
  /* the way down for people: an iron stair first, a glass house later */
  const hx = PARK.door, hw = [2.2, 2.6, 3.2, 3.6, 4, 4.4][s], hh = [1.1, 2.3, 2.7, 2.9, 3.1, 3.4][s], hz = D / 2 - 2.1;
  if (s < 1) { k.box(hx, 0.07, hz, hw, 0.02, 2.6, '#262833'); for (let i = 0; i < 5; i++) k.box(hx, 0.075, hz + 1.1 - i * 0.45, hw - 0.3, 0.03, 0.25, ['#a49d94', '#8b857e', '#716c68', '#575453', '#3e3d40'][i]); for (const x of [-1, 1]) { k.box(hx + x * hw / 2, 0.85, hz, 0.1, 0.1, 2.7, '#3f4a5a'); for (const z of [-1.3, 0, 1.3]) k.box(hx + x * hw / 2, 0.06, hz + z, 0.09, 0.85, 0.09, '#3f4a5a'); } k.box(hx, 0.85, hz - 1.3, hw, 0.1, 0.1, '#3f4a5a'); }
  else {
    k.box(hx, 0.06, hz, hw + 0.3, 0.14, 3.1, C.white); k.lit(-0.15, () => { k.box(hx, 0.2, hz, hw, hh, 2.8, '#9fd8ea'); }); for (const x of [-1, 1]) for (const z of [-1, 1]) k.box(hx + x * hw / 2, 0.2, hz + z * 1.4, 0.16, hh, 0.16, metal); for (const x of [-1, 1]) k.box(hx + x * hw / 2, 0.2 + hh / 2, hz, 0.1, 0.1, 2.8, metal);
    k.box(hx, 0.2, hz + 1.42, 1.3, 2, 0.1, '#33405a'); k.box(hx, 0.2, hz + 1.44, 0.07, 2, 0.12, metal); if (s < 4) k.box(hx, hh + 0.2, hz, hw + 0.6, 0.2, 3.5, gold ? C.gold : '#2468d8'); else { for (let i = 0; i < 8; i++) { const f = (j) => [hx + (j / 8 - 0.5) * (hw + 0.9), hh + 0.2 + Math.sin(j / 8 * Math.PI) * 0.9], [a, y] = f(i), [b, q] = f(i + 1); k.quad([a, y, hz + 1.9], [b, q, hz + 1.9], [b, q, hz - 1.7], [a, y, hz - 1.7], gold ? (i % 2 ? C.gold : '#ffd968') : i % 2 ? '#2468d8' : '#4a86ea'); for (const z of [1.9, -1.7]) k.beam([a, y, hz + z], [b, q, hz + z], 0.16, C.white); } }
    k.mark(hx, 2, hz + 2.2, '#dfeaff', 0.7);
  }
  /* the big P by the road */
  const px = 1, py = [2.1, 2.8, 3.2, 3.5, 3.8, 4.6][s], pr = [0.5, 0.62, 0.7, 0.78, 0.86, 1.05][s]; k.box(px - 0.5, 0.05, D / 2 - 0.7, 0.16, py, 0.16, metal === C.gold ? C.gold : '#3f4a5a'); signP(k, px - 0.5, py, D / 2 - 0.62, pr, gold); k.mark(px - 0.5, py, D / 2 - 0.3, '#9cc2ff', 0.7);
  /* a few bays on top at first; trees, benches and charging points take their place */
  if (s < 2) { for (let i = 0; i < 4; i++) k.box(Rr + 1.1 + i * 2.1, 0.062, -2.8, 0.1, 0.01, 2.8, C.white); parkedCar(k, Rr + 2.15, -2.9, 0, '#e8483f'); if (s) parkedCar(k, Rr + 6.35, -2.9, Math.PI, '#7fd6c2'); }
  if (s >= 1) for (const x of [-W / 2 + 0.7]) for (let i = 0; i < 4; i++) k.bush(x, -3 + i * 1.9, 0.62, 0.05, s >= 3 && i % 2 ? C.pink : null);
  if (s >= 2) { for (const x of [0.9, 7]) k.tree(x, -3.3, 0.8, 0.05); k.bench(4.2, -0.6, 0, 0.06); k.lamp(7.5, 3.6, 2.6, 0.05); k.lamp(-0.8, -0.8, 2.6, 0.05); }
  if (s >= 3) for (const x of [2.9, 5.3]) { k.box(x - 1, 0.06, -4, 0.3, 1.2, 0.3, C.white); k.lit(-1, () => k.box(x - 1, 0.85, -3.83, 0.2, 0.2, 0.06, '#37d15f')); parkedCar(k, x, -2.9, 0, x < 4 ? '#ffffff' : '#8ec5ff'); }
  if (s >= 4) { for (const x of [L - 0.14, Rr + 0.14]) for (let i = 0; i < 3; i++) k.box(x, 0.68, foot + 1.4 + i * 2, 0.5, 0.26, 1.2, '#4fa84a'); for (let i = 0; i <= 5; i++) { const x = L - 0.2 + i * (H * 2 + 0.4) / 5; k.box(x, 0.82, foot - 0.9, 0.14, 1.7, 0.14, metal); } k.box(X, 2.5, foot - 0.9, H * 2 + 0.9, 0.14, 1.7, C.white); k.box(X, 2.64, foot - 0.9, H * 2 + 0.6, 0.12, 1.4, '#6cbf4f'); }
  if (gold) { k.cyl(0.6, 0.06, 0.9, 0.95, 1.05, 0.35, 12, C.travLight); k.lit(0.1, () => k.cyl(0.6, 0.4, 0.9, 0.8, 0.8, 0.05, 12, C.water)); k.cyl(0.6, 0.4, 0.9, 0.1, 0.18, 0.8, 7, C.gold); k.ball(0.6, 1.35, 0.9, 0.26, C.gold, { detail: 0 }); for (const x of [L - 0.6, W / 2 - 0.3]) k.flag(x, 0.06, D / 2 - 0.9, 3.6, '#2468d8', { stripe: C.white }); }
}
