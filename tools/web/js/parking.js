/* The underground car park in the middle of each city. Like the station it opens first and then wins five stars.
   Own frame: the street lies at +z. Cars come from +x, so they go down on the right half of the ramp and up on the left. */
const PARK = { w: 16, d: 8.8, ramp: -4.3, half: 2.6, top: 3.9, foot: -2.7, deep: 2.75, lane: 1.3, door: 4.4, run: 3.3 }, PARK_BELOW = { ...PARK };
/* A city can build the same plot in its own style: `carPark` in its theme, see buildCarPark(); the ramp and the drive stay as they are, the cars follow them (scripts/parking.gd).
   A city can have a building above the ground instead: `garage` in its theme says where (`at`), how large (`size`, as PARK), what it is called and how it is built. */

/* Close to the middle of town, at a calm piece of street, open towards the camera. */
function placeParking(free, markBox, veils, zebras) {
  const own = CITY.theme.garage, style = own || CITY.theme.carPark; for (const n in PARK) delete PARK[n]; Object.assign(PARK, PARK_BELOW, own ? own.size : style ? style.size : null);
  const mid = own ? own.at : PIAZZA ? [PIAZZA.x, PIAZZA.z] : [MAP.x, MAP.z], list = [];
  for (const e of Streets.edges) { if (e.stub || e.alley || e.main) continue; const feet = underMetro(e) && window.metro ? window.metro.feet : [];
    if (e.outer || e.ring || e.bridge || (e.a + e.b).includes('gate')) continue; const n = e.pts.length - 1;
    for (let i = 3; i < n - 2; i++) for (const s of [1, -1]) {
      const p = e.pts[i], o = s * (4 + PARK.d / 2), x = p[0] + p[2] * o, z = p[1] + p[3] * o, ry = Math.atan2(-p[2] * s, -p[3] * s), front = Math.sin(ry) + Math.cos(ry); if (front < 0.1 || !free(x, z, PARK.w + 0.2, PARK.d, ry) || (!own && veils(x, z, 4))) continue;
      const at = (a, b) => [x + Math.cos(ry) * a + Math.sin(ry) * b, z - Math.sin(ry) * a + Math.cos(ry) * b], g = at(PARK.ramp, PARK.d / 2 + 3); if (zebras.some((q) => Math.hypot(q[0] - g[0], q[1] - g[1]) < 6.1)) continue;
      if (feet.some((q) => { const u = q[0] - x, v = q[1] - z, a = Math.cos(ry) * u - Math.sin(ry) * v, b = Math.sin(ry) * u + Math.cos(ry) * v; return b < PARK.d / 2 + 6 && b > -PARK.d / 2 - 1 && (Math.abs(a - PARK.ramp) < PARK.half + 0.8 || Math.abs(a - PARK.door) < 1.6 || Math.abs(a) < PARK.w / 2 && b < PARK.d / 2 + 0.5); })) continue;      // no foot of the line over the street in the drive or before the door
      const near = Streets.nearest(...g), bend = Math.abs(p[2] * e.pts[i + 3][3] - p[3] * e.pts[i + 3][2]) + Math.abs(p[2] * e.pts[i - 3][3] - p[3] * e.pts[i - 3][2]); if (bend > 0.35 || near.d > 1.6) continue;
      const d = e.len * i / n + PARK.ramp * (s > 0 ? -1 : 1); if (d < streetEnd(e, 0) + 6 || d > e.len - streetEnd(e, 1) - 6) continue;
      list.push({ x, z, ry, e, i, s, at, score: Math.hypot(x - mid[0], z - mid[1]) + bend * 25 - front * 4 });
    }
  }
  const q = list.sort((a, b) => a.score - b.score)[0]; if (!q) { console.warn('no place for the car park'); return null; }
  markBox(q.x, q.z, PARK.w + 0.4, PARK.d + 0.4, q.ry);
  return Object.assign(q, { id: 'parking', name: own ? own.name : 'Underground parking', kind: 'parking', box: [0, 0, PARK.w, PARK.d], tall: style ? style.tall : [2.4, 3.2, 4.2, 4.6, 5, 5.4, 6.2], node: 'parking', glow: '#dfeaff', costs: [5e4, 8e5, 2.5e7, 1e9, 5e10, 2.5e12], text: own ? own.text : 'Guests leave their cars below the city.', build: (k, s) => own ? own.build(k, s, q) : style && s >= 0 ? buildCarPark(k, s, q, style) : buildParking(k, s, q),
    stand: q.at(PARK.door, PARK.d / 2 + 1.05), grid: parkGrid(q) });
}
/* The ground between the plot and the road, in the frame of the plot. Its outer edge follows the street, also in a bend:
   drive = the tarmac from the ramp to the road, widening like a real junction; walk = the paving on both sides of it.
   Both are lists of four-cornered pieces. The town's own ground is cut away below them, so no two surfaces lie on each other. */
function parkGrid(q) {
  const c = Math.cos(q.ry), n = Math.sin(q.ry), D = PARK.d / 2, HW = PARK.w / 2, line = (o) => q.e.pts.map((p) => { const x = p[0] + p[2] * o * q.s - q.x, z = p[1] + p[3] * o * q.s - q.z; return [c * x - n * z, n * x + c * z]; }).filter((p) => Math.abs(p[0]) < 14 && p[1] > 0).sort((a, b) => a[0] - b[0]);
  const along = (L) => (x) => { let i = 0; while (i < L.length - 2 && L[i + 1][0] < x) i++; const a = L[i], b = L[i + 1]; return a[1] + (b[1] - a[1]) * (x - a[0]) / (b[0] - a[0]); }, kerb = along(line(ROAD.walk)), road = along(line(ROAD.lane));
  const z = (x, u) => u < 1 ? D + (Math.max(D + 0.05, kerb(x)) - D) * u : kerb(x) + (road(x) - kerb(x)) * (u - 1), wide = (u) => PARK.half + 1.35 * (u / 2) ** 2.2, y = (u) => 0.1 + 0.012 * u;   // u: 0 = edge of the plot, 1 = edge of the pavement, 2 = the road
  const drive = [], walk = [], edges = [], put = (list, x, u, v) => list.push([[x(u, 0), u], [x(u, 1), u], [x(v, 1), v], [x(v, 0), v]].map(([a, b]) => [a, y(b), z(a, b)]));
  for (let r = 0; r < 10; r++) for (let k = 0; k < 6; k++) put(drive, (u, e) => PARK.ramp - wide(u) + 2 * wide(u) * (k + e) / 6, r / 5, (r + 1) / 5);
  for (let r = 0; r < 5; r++) for (const [m, from, to] of [[1, () => -HW, (u) => Math.max(-HW, PARK.ramp - wide(u))], [6, (u) => PARK.ramp + wide(u), () => HW]]) for (let k = 0; k < m; k++) put(walk, (u, e) => from(u) + (to(u) - from(u)) * (k + e) / m, r / 5, (r + 1) / 5);
  for (const s of [-1, 1]) for (let r = 0; r < 10; r++) edges.push([r / 5, (r + 1) / 5].map((u) => { const x = PARK.ramp + s * wide(u); return [x, y(u), z(x, u), s]; }));
  const plot = [[-HW, -D], [HW, -D], [HW, D], [-HW, D]].map(([a, b]) => q.at(a, b));
  return { drive, walk, edges, cut: [plot, ...[...drive, ...walk].map((p) => p.map((v) => q.at(v[0], v[2])))] };
}

/* Is this spot in front of the ramp? Nothing may stand there. */
const atRamp = (q, x, z) => { if (!q) return false; const dx = x - q.x, dz = z - q.z, c = Math.cos(q.ry), s = Math.sin(q.ry); return Math.abs(c * dx - s * dz - PARK.ramp) < 4.6 && s * dx + c * dz > 0 && s * dx + c * dz < PARK.d / 2 + 5; };

/* Cuts holes into a finished mesh, seen from above: everything inside the convex outlines goes. */
function cutHoles(geo, outlines, below = 1e9) {
  const names = ['position', 'color', 'aFx'], size = names.map((n) => geo.attributes[n].itemSize), src = names.map((n) => geo.attributes[n].array), out = names.map(() => []);
  const holes = outlines.filter((o) => Math.abs(o.reduce((a, p, i) => { const q = o[(i + 1) % o.length]; return a + p[0] * q[1] - q[0] * p[1]; }, 0)) > 1e-3).map((o) => {
    const m = [0, 1].map((k) => o.reduce((a, p) => a + p[k], 0) / o.length), box = [0, 1].map((k) => [Math.min(...o.map((p) => p[k])), Math.max(...o.map((p) => p[k]))]);
    const lines = o.map((a, i) => { const b = o[(i + 1) % o.length]; let nx = b[1] - a[1], nz = a[0] - b[0]; if (nx * (m[0] - a[0]) + nz * (m[1] - a[1]) > 0) { nx = -nx; nz = -nz; } const l = Math.hypot(nx, nz); nx /= l; nz /= l; return l < 1e-5 ? null : (v) => nx * (v[0] - a[0]) + nz * (v[2] - a[1]); }).filter(Boolean); return { box, lines };   // > 0 outside
  });
  const misses = (p, [[x0, x1], [z0, z1]]) => p.every((v) => v[0] <= x0) || p.every((v) => v[0] >= x1) || p.every((v) => v[2] <= z0) || p.every((v) => v[2] >= z1), all = [0, 1].map((k) => [Math.min(...holes.map((h) => h.box[k][0])), Math.max(...holes.map((h) => h.box[k][1]))]);
  const emit = (poly) => { for (let i = 1; i < poly.length - 1; i++) for (const v of [poly[0], poly[i], poly[i + 1]]) { let o = 0; names.forEach((_, k) => { for (let j = 0; j < size[k]; j++) out[k].push(v[o++]); }); } };
  const half = (poly, f, sg) => { const r = []; poly.forEach((a, i) => { const b = poly[(i + 1) % poly.length], u = sg * f(a), v = sg * f(b); if (u >= -1e-4) r.push(a); if ((u > 1e-4 && v < -1e-4) || (u < -1e-4 && v > 1e-4)) { const t = u / (u - v); r.push(a.map((q, j) => q + (b[j] - q) * t)); } }); return r.length > 2 && r.some((a) => sg * f(a) > 1e-4) ? r : null; };
  for (let i = 0; i < src[0].length / 3; i += 3) {
    let left = [[0, 1, 2].map((k) => { const v = []; names.forEach((_, n) => { for (let j = 0; j < size[n]; j++) v.push(src[n][(i + k) * size[n] + j]); }); return v; })];
    if (!misses(left[0], all) && Math.min(...left[0].map((v) => v[1])) < below) for (const h of holes) left = left.flatMap((p) => { if (misses(p, h.box)) return [p]; const keep = []; for (const f of h.lines) { const o = half(p, f, 1); if (o) keep.push(o); p = half(p, f, -1); if (!p) break; } return keep; });
    left.forEach(emit);
  }
  const g = new THREE.BufferGeometry(); names.forEach((n, k) => g.setAttribute(n, new THREE.Float32BufferAttribute(out[k], size[k]))); g.computeVertexNormals(); g.computeBoundingSphere(); return g;
}

/* a white P on a blue board, facing +z */
function signP(k, x, y, z, r, gold) {
  k.box(x, y - r, z, r * 2, r * 2, 0.16, gold ? C.gold : '#ffffff'); k.lit(0.25, () => { k.box(x, y - r * 0.9, z, r * 1.8, r * 1.8, 0.22, '#2468d8'); const b = (dx, dy, w, h) => k.box(x + dx * r, y + dy * r, z, w * r, h * r, 0.28, '#ffffff'); b(-0.3, -0.65, 0.26, 1.3); b(0.05, 0.4, 0.6, 0.25); b(0.05, -0.12, 0.6, 0.25); b(0.32, -0.02, 0.24, 0.6); });
}
function parkedCar(k, x, z, ry, color) { k.at(x, 0.1, z, ry, () => { k.box(0, 0.28, 0, 1.3, 0.46, 2.6, color, { taper: 0.96 }); k.box(0, 0.74, -0.12, 1.16, 0.46, 1.5, color, { taper: 0.78 }); glass(k, 0.77, -0.12, 1.19, 0.3, 1.54, 0.85); wheels(k, 0.66, 0.85, 0.28); }, 0.8); }   // 2.08 m long like the berlina on the road: 2.89 m times Glide.SCALE

/* paving and drive up to the road, with a flat kerb stone along both sides of the drive */
function parkDrive(k, s, q, floor, tar = CITY.theme.tar, laid = (fn) => fn()) {
  const { d: D, ramp: X, half: H, top } = PARK, L = X - H, Rr = X + H, th = CITY.theme, ao = k.ao, up = (p, c) => k.quad(p[3], p[2], p[1], p[0], c);
  const jitter = k.jitter, low = (p) => p.map(([x, y, z]) => [x, y - 0.06, z]); k.ao = false; k.jitter = 0;   // the lower copy closes hairline gaps
  for (const [list, c] of [[q.grid.walk, s < 0 ? th.pave : floor], [q.grid.drive, tar]]) for (const p of list) { list === q.grid.walk ? laid(() => up(p, c)) : up(p, c); up(low(p), c); } if (s >= 0) up([[L, 0.1, top], [Rr, 0.1, top], [Rr, 0.1, D / 2], [L, 0.1, D / 2]], tar); up([[L, 0.05, top + 0.1], [Rr, 0.05, top + 0.1], [Rr, 0.05, D / 2 + 0.25], [L, 0.05, D / 2 + 0.25]], tar);
  for (const [a, b] of q.grid.edges) { const w = 0.22 * a[3], e = [[a[0], a[1] + 0.03, a[2]], [a[0] + w, a[1] + 0.03, a[2]], [b[0] + w, b[1] + 0.03, b[2]], [b[0], b[1] + 0.03, b[2]]]; a[3] > 0 ? up(e, th.kerb) : up([e[1], e[0], e[3], e[2]], th.kerb); }
  k.ao = ao; k.jitter = jitter;
}
/* the ramp: two lanes down to a dark hall */
function parkRamp(k, tar) {
  const { d: D, ramp: X, half: H, top, foot, deep } = PARK, L = X - H, Rr = X + H;
  const from = k.tags.length, slope = (x0, x1, up, col) => k.quad([x0, up, top], [x1, up, top], [x1, up - deep, foot], [x0, up - deep, foot], col); slope(L, Rr, 0.1, tar);
  const on = (x, z, up = 0.03) => [x, 0.1 - deep * (top - z) / (top - foot) + up, z], paint = '#fff3d6', flat = (x0, x1, z0, z1, c, h) => k.quad(on(x0, z1, h), on(x1, z1, h), on(x1, z0, h), on(x0, z0, h), c);
  /* grip strips, edge lines and an arrow for each direction */
  for (let i = 0; i < 9; i++) for (const x of [X - PARK.lane, X + PARK.lane]) flat(x - 0.95, x + 0.95, foot + 0.35 + i * 0.68, foot + 0.47 + i * 0.68, '#77717c', 0.02);
  for (const x of [L + 0.16, Rr - 0.16]) flat(x - 0.06, x + 0.06, foot, top, paint, 0.035);
  for (const [x, d] of [[X + PARK.lane, -1], [X - PARK.lane, 1]]) { const z = 2.1; flat(x - 0.13, x + 0.13, Math.min(z - d * 0.85, z + d * 0.1), Math.max(z - d * 0.85, z + d * 0.1), paint, 0.08); const a = on(x - 0.48, z + d * 0.1, 0.08), b = on(x + 0.48, z + d * 0.1, 0.08), c = on(x, z + d * 0.95, 0.08); k.raw(d > 0 ? [...a, ...c, ...b] : [...a, ...b, ...c], paint); }      // well above the strips: Kit.settle bends what lies closer
  k.box(X - PARK.lane, 0.08, D / 2 - 0.15, H - 0.7, 0.05, 0.2, paint);
  for (let i = 0; i < 5; i++) { const z = foot + 0.5 + i * 1.25; flat(X - 0.07, X + 0.07, z, z + 0.7, paint, 0.035); }
  for (let i = from; i < k.tags.length; i++) k.tags[i] = PANE.plain * 1048576;      // or the shader takes the slope for rock and blends the markings with the ground around
  k.quad([L, -deep - 0.02, foot - 1.2], [Rr, -deep - 0.02, foot - 1.2], [Rr, 0, foot - 1.2], [L, 0, foot - 1.2], '#262833'); k.quad([L, -deep + 0.02, foot], [Rr, -deep + 0.02, foot], [Rr, -deep + 0.02, foot - 1.2], [L, -deep + 0.02, foot - 1.2], '#4b4954');
}
function buildParking(k, s, q) {
  const { w: W, d: D, ramp: X, half: H, top, foot, deep } = PARK, L = X - H, Rr = X + H, th = CITY.theme, gold = s >= 5, floor = ['#c9c2b8', '#d8cdb9', '#e4d5b8', '#ead9b8', '#efdfbf', '#f3e4c4'][Math.max(0, s)];
  parkDrive(k, s, q, floor);
  if (s < 0) {   // the building site: the ramp is still boarded over
    k.box(0, -0.1, 0, W, 0.2, D, '#b98a55'); k.box(X, 0.07, (top + foot) / 2, H * 2 + 0.6, 0.1, top - foot + 0.6, C.wood); for (let i = 0; i < 6; i++) k.box(X, 0.17, foot + 0.3 + i * 1.2, H * 2 + 0.4, 0.05, 0.9, i % 2 ? C.ochre : C.woodDark);
    k.rubble(3.4, -1.4, 2, 9, '#a98a66'); k.box(6.4, 0.06, 2.4, 1.9, 0.9, 1.2, C.gold); k.box(6.9, 0.96, 2.4, 0.9, 0.9, 1.1, '#3a4a66'); k.beam([5.8, 0.9, 2.4], [4.4, 2.2, 2.4], 0.22, C.gold); k.beam([4.4, 2.2, 2.4], [3.6, 0.7, 2.4], 0.18, C.gold); k.box(3.5, 0.3, 2.4, 0.5, 0.5, 0.7, C.iron);
    for (let i = 0; i < 9; i++) { const x = -W / 2 + (i + 0.5) * W / 9; for (const z of [D / 2 - 0.2, -D / 2 + 0.2]) { k.box(x, 0.35, z, W / 9 - 0.12, 0.34, 0.1, i % 2 ? C.red : C.white); k.box(x - W / 18, 0, z, 0.12, 0.9, 0.14, C.wood); } } return;
  }
  const metal = gold ? C.gold : '#e9eef2', wall = '#cfc7bb';
  /* plaza around the ramp */
  const pad = (x0, x1, z0, z1) => k.box((x0 + x1) / 2, -0.15, (z0 + z1) / 2, x1 - x0, 0.25, z1 - z0, floor); pad(Rr, W / 2, -D / 2, D / 2); pad(-W / 2, L, -D / 2, D / 2); pad(L, Rr, -D / 2, foot); 
  if (s >= 2) for (const [x, z, w, d] of [[2.4, 1, 1.9, 1.2], [0.3, -2.6, 1.5, 1.1], [7, 0.4, 1.3, 1.8], [4.6, -0.4, 1.6, 1], [0.4, 2.9, 1.4, 1]]) k.box(x, 0.08, z, w, 0.045, d, gold ? '#ffe3a1' : '#f7ecd6');
  parkRamp(k, th.tar);
  for (const x of [L - 0.14, Rr + 0.14]) { k.box(x, -deep - 0.1, (top + foot) / 2 - 0.6, 0.28, deep + 0.1 + (s ? 0.62 : 0.5), top - foot + 1.2, wall); k.box(x, s ? 0.6 : 0.5, (top + foot) / 2, 0.4, 0.1, top - foot + 0.2, gold ? C.gold : s >= 2 ? C.white : '#b5aca0'); }
  k.box(X, -0.34, foot - 0.1, H * 2 + 0.5, 1.1, 0.34, wall); k.box(X, 0.72, foot - 0.1, H * 2 + 0.7, 0.12, 0.5, gold ? C.gold : '#2468d8'); k.lit(-1.6, () => { k.box(X, -0.2, foot + 0.1, 3.6, 0.16, 0.06, '#fff3c9'); for (const [x, c] of [[X + PARK.lane, '#37d15f'], [X - PARK.lane, '#ff5a4a']]) k.box(x, 0.3, foot + 0.1, 1.1, 0.24, 0.06, c); });
  k.mark(X, 0.4, foot + 1.2, '#dfeaff', 1.1);
  /* a barrier for each lane, standing open, with the ticket machine between them */
  k.box(X, 0.05, top + 0.25, 0.62, 0.17, 1.5, th.kerb); k.box(X, 0.1, top + 0.25, 0.44, 0.17, 1.3, C.white); k.box(X, 0.2, top + 0.2, 0.34, 1, 0.4, C.gold); k.box(X, 0.75, top + 0.42, 0.22, 0.24, 0.04, '#33405a'); k.mark(X, 1.3, top + 0.4, '#ffe2ae', 0.6); for (const [x, sg] of [[L + 0.12, -1], [Rr - 0.12, 1]]) { k.box(x, 0.05, top + 0.2, 0.24, 0.9, 0.3, '#3f4a5a'); for (let i = 0; i < 5; i++) k.box(x + sg * 0.02, 0.9 + i * 0.42, top + 0.2, 0.1, 0.42, 0.1, i % 2 ? C.white : C.red); }
  /* the way down for people: an iron stair first, a glass house later */
  const hx = PARK.door, hw = [2.2, 2.6, 3.2, 3.6, 4, 4.4][s], hh = [1.1, 2.3, 2.7, 2.9, 3.1, 3.4][s], hz = D / 2 - 2.1;
  if (s < 1) { k.box(hx, 0.09, hz, hw, 0.04, 2.6, '#262833'); for (let i = 0; i < 5; i++) k.box(hx, 0.12, hz + 1.1 - i * 0.45, hw - 0.3, 0.03, 0.25, ['#a49d94', '#8b857e', '#716c68', '#575453', '#3e3d40'][i]); for (const x of [-1, 1]) { k.box(hx + x * hw / 2, 0.85, hz, 0.1, 0.1, 2.7, '#3f4a5a'); for (const z of [-1.3, 0, 1.3]) k.box(hx + x * hw / 2, 0.06, hz + z, 0.09, 0.85, 0.09, '#3f4a5a'); } k.box(hx, 0.85, hz - 1.3, hw, 0.1, 0.1, '#3f4a5a'); }
  else {
    k.box(hx, 0.06, hz, hw + 0.3, 0.14, 3.1, C.white); k.lit(-0.15, () => { k.box(hx, 0.2, hz, hw, hh, 2.8, '#9fd8ea'); }); for (const x of [-1, 1]) for (const z of [-1, 1]) k.box(hx + x * hw / 2, 0.2, hz + z * 1.4, 0.16, hh, 0.16, metal); for (const x of [-1, 1]) k.box(hx + x * hw / 2, 0.2 + hh / 2, hz, 0.1, 0.1, 2.8, metal);
    k.box(hx, 0.2, hz + 1.42, 1.3, 2, 0.1, '#33405a'); k.box(hx, 0.2, hz + 1.44, 0.07, 2, 0.12, metal); if (s < 4) k.box(hx, hh + 0.2, hz, hw + 0.6, 0.2, 3.5, gold ? C.gold : '#2468d8'); else { for (let i = 0; i < 8; i++) { const f = (j) => [hx + (j / 8 - 0.5) * (hw + 0.9), hh + 0.2 + Math.sin(j / 8 * Math.PI) * 0.9], [a, y] = f(i), [b, q] = f(i + 1); k.quad([a, y, hz + 1.9], [b, q, hz + 1.9], [b, q, hz - 1.7], [a, y, hz - 1.7], gold ? (i % 2 ? C.gold : '#ffd968') : i % 2 ? '#2468d8' : '#4a86ea'); for (const z of [1.9, -1.7]) k.beam([a, y, hz + z], [b, q, hz + z], 0.16, C.white); } }
    k.mark(hx, 2, hz + 2.2, '#dfeaff', 0.7);
  }
  /* the big P by the road */
  const px = 1, py = [2.1, 2.8, 3.2, 3.5, 3.8, 4.6][s], pr = [0.5, 0.62, 0.7, 0.78, 0.86, 1.05][s]; k.box(px - 0.5, 0.05, D / 2 - 0.7, 0.16, py, 0.16, metal === C.gold ? C.gold : '#3f4a5a'); signP(k, px - 0.5, py, D / 2 - 0.62, pr, gold); k.mark(px - 0.5, py, D / 2 - 0.3, '#9cc2ff', 0.7);
  /* a few bays on top at first; trees, benches and charging points take their place */
  if (s < 2) { for (let i = 0; i < 4; i++) k.box(Rr + 1.1 + i * 2.1, 0.08, -2.8, 0.1, 0.045, 2.8, C.white); parkedCar(k, Rr + 2.15, -2.9, 0, '#e8483f'); if (s) parkedCar(k, Rr + 6.35, -2.9, Math.PI, '#7fd6c2'); }
  if (s >= 1) for (const x of [-W / 2 + 0.7]) for (let i = 0; i < 4; i++) k.bush(x, -3 + i * 1.9, 0.62, 0.05, s >= 3 && i % 2 ? C.pink : null);
  if (s >= 2) { for (const x of [0.9, 7]) k.tree(x, -3.3, 0.8, 0.05); k.bench(4.2, -0.6, 0, 0.06); k.lamp(7.5, 3.6, 2.6, 0.05); k.lamp(-0.8, -0.8, 2.6, 0.05); }
  if (s >= 3) for (const x of [2.9, 5.3]) { k.box(x - 1, 0.06, -4, 0.3, 1.2, 0.3, C.white); k.lit(-1, () => k.box(x - 1, 0.85, -3.83, 0.2, 0.2, 0.06, '#37d15f')); parkedCar(k, x, -2.9, 0, x < 4 ? '#ffffff' : '#8ec5ff'); }
  if (s >= 4) { for (const x of [L - 0.14, Rr + 0.14]) for (let i = 0; i < 3; i++) k.box(x, 0.68, foot + 1.4 + i * 2, 0.5, 0.26, 1.2, '#4fa84a'); for (let i = 0; i <= 5; i++) { const x = L - 0.2 + i * (H * 2 + 0.4) / 5; k.box(x, 0.82, foot - 0.9, 0.14, 1.7, 0.14, metal); } k.box(X, 2.5, foot - 0.9, H * 2 + 0.9, 0.14, 1.7, C.white); k.box(X, 2.64, foot - 0.9, H * 2 + 0.6, 0.12, 1.4, '#6cbf4f'); }
  if (gold) { k.cyl(0.6, 0.06, 0.9, 0.95, 1.05, 0.35, 12, C.travLight); k.lit(0.1, () => k.cyl(0.6, 0.4, 0.9, 0.8, 0.8, 0.05, 12, C.water)); k.cyl(0.6, 0.4, 0.9, 0.1, 0.18, 0.8, 7, C.gold); k.ball(0.6, 1.35, 0.9, 0.26, C.gold, { detail: 0 }); for (const x of [L - 0.6, W / 2 - 0.3]) k.flag(x, 0.06, D / 2 - 0.9, 3.6, '#2468d8', { stripe: C.white }); }
}
/* A bed of flowers in a stone trough */
function parkBed(k, x, z, stone, trim, flower) { k.at(x, 0, z, 0, () => { k.box(0, 0.1, 0, 1.6, 0.4, 0.9, stone); k.box(0, 0.5, 0, 1.72, 0.08, 1, trim); k.wave(0.012, () => { for (let i = 0; i < 4; i++) k.ball(-0.55 + i * 0.37, 0.72, i % 2 ? 0.14 : -0.12, 0.26, i % 2 ? flower : C.leaf, { detail: 0 }); }); }); }
/* The same car park in the style of a town. A = its looks (`carPark` in the theme): colours (`pave` and `tar` as in tools/town_ground.py), and what differs from town to town:
   mouth = the roof over the mouth of the ramp (from 2 stars), house = the one over the stairs (from 1), first = a tree beside the ramp, garden (from 3), water (5).
   The stairs end at PARK.door, as scripts/doors.gd has it. */
function buildCarPark(k, s, q, A) {
  const { w: W, d: D, ramp: X, half: H, top, foot, deep, door: hx } = PARK, L = X - H, Rr = X + H, { pave, tar, trim } = A, zf = D / 2 - 0.68;
  const laid = (fn) => { const n = k.tags.length; fn(); for (let i = n; i < k.tags.length; i++) k.tags[i] = 21 * 1048576; };      // the ground of the town, see tools/town_ground.py
  parkDrive(k, s, q, pave, tar, laid);
  const { ao, jitter } = k; k.ao = false; k.jitter = 0.03;
  const floor = (x0, x1, z0, z1) => { const n = Math.max(1, Math.round((x1 - x0) / 2.2)), m = Math.max(1, Math.round((z1 - z0) / 2.2)), at = (i, j) => [x0 + (x1 - x0) * i / n, 0.1, z0 + (z1 - z0) * j / m]; for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) laid(() => k.quad(at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j), pave)); };
  floor(Rr, W / 2, -D / 2, D / 2); floor(-W / 2, L, -D / 2, D / 2); floor(L, Rr, -D / 2, foot - 1.2); k.ao = ao; k.jitter = jitter;
  /* the ramp between its walls; the ground goes on over its mouth */
  parkRamp(k, tar);
  const len = top - foot + 1.2, mid = (top + foot) / 2 - 0.6;
  for (const x of [L - 0.14, Rr + 0.14]) { k.box(x, -deep - 0.1, mid, 0.28, deep + 0.62, len, A.stoneD); k.box(x, 0.52, mid, 0.42, 0.12, len + 0.14, trim); }
  k.box(X, -0.42, foot - 0.62, H * 2, 0.94, 1.16, A.stoneD); k.box(X, 0.52, foot - 0.62, H * 2 + 0.1, 0.11, 1.3, trim);
  k.lit(-1.6, () => { for (const [x, c] of [[X + PARK.lane, '#37b85f'], [X - PARK.lane, '#e0503f']]) k.box(x, 0.12, foot - 0.03, 0.7, 0.2, 0.06, c); });
  for (const e of [-1, 1]) { const x = X + e * (H + 0.14); k.box(x, 0.05, top + 0.16, 0.5, 0.95, 0.5, A.stone); k.box(x, 1, top + 0.16, 0.62, 0.12, 0.62, trim); for (let i = 0; i < 6; i++) k.box(x - e * 0.14, 1.12 + i * 0.36, top + 0.16, 0.09, 0.36, 0.09, i % 2 ? C.redDark : C.white); }
  k.box(X, 0.05, top + 0.25, 0.62, 0.17, 1.5, CITY.theme.kerb); k.box(X, 0.2, top + 0.2, 0.36, 0.95, 0.36, A.ticket); k.box(X, 1.15, top + 0.2, 0.46, 0.08, 0.46, trim); k.box(X, 0.78, top + 0.39, 0.2, 0.2, 0.04, '#26332d'); k.mark(X, 1.3, top + 0.4, '#ffe2ae', 0.6);
  if (s >= 2) A.mouth(k, s, L, X, Rr, foot - 1.1, foot - 0.14);
  /* the stairs: open at first, then in a little house that grows with its stars */
  if (s < 1) {
    const hz = zf - 1.35; k.box(hx, 0.105, hz, 2.2, 0.03, 2.6, '#3a3230'); for (let i = 0; i < 5; i++) k.box(hx, 0.13, hz + 1.1 - i * 0.45, 2, 0.03, 0.25, ['#cdbb9a', '#ab9b80', '#857966', '#635a4e', '#463f3a'][i]);
    for (const e of [-1, 1]) { k.box(hx + e * 1.2, 0.05, hz, 0.24, 0.7, 2.8, A.stone); k.box(hx + e * 1.2, 0.75, hz, 0.36, 0.1, 2.9, trim); } k.box(hx, 0.05, hz - 1.32, 2.6, 0.7, 0.24, A.stone); k.box(hx, 0.75, hz - 1.32, 2.76, 0.1, 0.36, trim);
  } else {
    const w = [0, 3, 3.3, 3.6, 3.8, 4.1][s], d = 3, h = [0, 2.45, 2.55, 2.65, 4.05, 4.15][s];
    k.at(hx, 0.08, zf - d / 2, 0, () => A.house(k, s, w, d, h, s >= 4));
    for (const e of [-1, 1]) potted(k, hx + e * 1.05, 0.1, zf + 0.28, 1.1, s >= 3 && e > 0 ? A.flower : C.leaf, A.pot); k.mark(hx, 2, zf + 0.7, '#ffd9a0', 0.7);
  }
  /* the sign by the road, no larger than the others in town */
  const px = 0.3, py = 2.35; k.cyl(px, 0.1, D / 2 - 0.6, 0.05, 0.07, py, 6, A.iron); signP(k, px, py + 0.1, D / 2 - 0.6, 0.42); k.mark(px, py, D / 2 - 0.3, '#9cc2ff', 0.5);
  if (A.above) return A.above(k, s, X, foot);      // a building over the ramp that grows with its stars takes the place of the little square
  /* the little square around it */
  if (s < 3) for (const [x, c] of s ? [[0.2, '#e8483f'], [2.1, A.car || '#7fd6c2']] : [[0.2, '#e8483f']]) parkedCar(k, x, -2.9, 0, c);
  if (s >= 1) A.first(k, -W / 2 + 0.36, -0.4);
  if (s >= 2) { k.lamp(7.5, 3.6, 2.6, 0.1); k.lamp(1.4, -0.6, 2.6, 0.1); }
  if (s >= 3) A.garden(k, s);
  if (s >= 5) k.at(0.5, 0.1, 1.5, 0, () => A.water(k));
}
