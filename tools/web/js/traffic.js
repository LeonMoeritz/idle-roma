/* Traffic. Cars, vans, Vespas and the tour bus drive on the right, keep their distance,
   take turns at junctions, give way on the roundabout, keep crossings clear and stop for people. */

const CAR_KINDS = {
  cinque: { len: 2.3, speed: 5.4, colors: ['#ff6b57', '#7fd6c2', '#fff3dc', '#ffc629', '#8ec5ff', '#f58ab0', '#a5d867'],
    body: (k) => { k.box(0, 0.3, 0, 1.22, 0.42, 2.2, '#fff', { taper: 0.95 }); k.box(0, 0.68, 0.72, 1.08, 0.12, 0.66, '#fff', { taper: 0.9 }); k.box(0, 0.7, -0.22, 1.1, 0.52, 1.36, '#fff', { taper: 0.8 }); },
    trim: (k) => { glass(k, 0.74, -0.22, 1.13, 0.34, 1.39, 0.87); wheels(k, 0.62, 0.68, 0.26); lights(k, 0.42, 1.08, -1.08); k.box(0, 0.3, 1.1, 1.16, 0.1, 0.1, '#e8e4ea'); k.box(0, 0.3, -1.1, 1.16, 0.1, 0.1, '#e8e4ea'); } },
  berlina: { len: 2.9, speed: 5.9, colors: ['#e8483f', '#3d8bea', '#ffffff', '#5b6472', '#2f9e57', '#c98a3a'],
    body: (k) => { k.box(0, 0.28, 0, 1.3, 0.46, 2.8, '#fff', { taper: 0.96 }); k.box(0, 0.74, -0.12, 1.16, 0.5, 1.6, '#fff', { taper: 0.78 }); },
    trim: (k) => { glass(k, 0.77, -0.12, 1.19, 0.33, 1.64, 0.85); wheels(k, 0.66, 0.9, 0.28); lights(k, 0.46, 1.38, -1.38); k.box(0, 0.3, 1.4, 1.2, 0.12, 0.08, '#4a4a55'); k.box(0, 0.3, -1.4, 1.2, 0.12, 0.08, '#4a4a55'); } },
  taxi: { len: 2.9, speed: 6.3, colors: ['#ffffff'],
    body: (k) => { k.box(0, 0.28, 0, 1.3, 0.46, 2.8, '#fff', { taper: 0.96 }); k.box(0, 0.74, -0.12, 1.16, 0.5, 1.6, '#fff', { taper: 0.78 }); },
    trim: (k) => { glass(k, 0.77, -0.12, 1.19, 0.33, 1.64, 0.85); wheels(k, 0.66, 0.9, 0.28); lights(k, 0.46, 1.38, -1.38); for (const d of [-0.64, 0.64]) { k.box(d, 0.48, 0, 0.05, 0.1, 2.3, C.red); k.box(d, 0.38, 0, 0.05, 0.1, 2.3, C.gold); } k.lit(0.6, () => k.box(0, 1.25, -0.12, 0.62, 0.2, 0.26, C.gold)); } },
  van: { len: 3.3, speed: 4.8, colors: ['#ffb52e', '#7fd6c2', '#fff3dc', '#ee9b7a'],
    body: (k) => { k.box(0, 0.3, 0, 1.4, 0.5, 3.2, '#fff'); k.box(0, 0.8, -0.35, 1.38, 0.95, 2.4, '#fff', { taper: 0.95 }); k.box(0, 0.8, 1.02, 1.3, 0.14, 0.9, '#fff', { taper: 0.9 }); },
    trim: (k) => { k.lit(-1, () => k.box(0, 1.02, 0.83, 1.16, 0.5, 0.12, '#3a4a66')); for (const d of [-0.69, 0.69]) { k.lit(-1, () => k.box(d, 1.05, 0.45, 0.06, 0.45, 0.6, '#3a4a66')); k.box(d, 0.95, -0.6, 0.05, 0.5, 1.2, C.cream); k.ball(d * 1.02, 1.2, -0.6, 0.17, C.red, { detail: 0, sx: 0.3 }); } wheels(k, 0.7, 1.02, 0.31); lights(k, 0.5, 1.58, -1.6); } },
  ape: { len: 2.3, speed: 3.9, colors: ['#8ec5ff', '#a5d867', '#ff6b57'],
    body: (k) => { k.box(0, 0.26, 0.62, 1, 0.5, 0.84, '#fff'); k.box(0, 0.76, 0.6, 0.98, 0.56, 0.76, '#fff', { taper: 0.84 }); k.box(0, 0.4, -0.52, 1.24, 0.42, 1.36, '#fff'); },
    trim: (k) => { glass(k, 0.82, 0.6, 1.0, 0.34, 0.8, 0.9); k.box(0, 0.62, -0.52, 1.08, 0.24, 1.2, C.woodDark); for (let i = 0; i < 14; i++) k.ball((k.rand() - 0.5) * 0.9, 0.9 + k.rand() * 0.14, -0.52 + (k.rand() - 0.5), 0.16, i % 4 ? '#ff9a2e' : C.leaf, { detail: 0 }); for (const x of [-0.66, 0.48]) k.cyl(x, 0.24, -0.62, 0.24, 0.24, 0.18, 9, C.iron, { rz: -Math.PI / 2 }); k.cyl(-0.08, 0.22, 0.86, 0.22, 0.22, 0.16, 9, C.iron, { rz: -Math.PI / 2 }); k.lit(0.7, () => k.ball(0, 0.56, 1.05, 0.12, '#fff3bd', { detail: 0 })); } }
};
function glass(k, y, z, w, h, d, taper) { k.lit(-1, () => { k.box(0, y, z, w, h, d * 0.8, '#3a4a66', { taper }); k.box(0, y, z, w * 0.86, h, d, '#3a4a66', { taper }); }); }   // -1: glass, mirrors the sky by day
function wheels(k, x, z, r) { for (const a of [-z, z]) for (const d of [-1, 1]) { k.cyl(d * x - 0.11, r, a, r, r, 0.22, 10, C.iron, { rz: -Math.PI / 2 }); k.cyl(d * (x + 0.06) - 0.07, r, a, r * 0.5, r * 0.5, 0.14, 8, '#e8e4ea', { rz: -Math.PI / 2 }); } }
function lights(k, x, f, b) { k.lit(0.7, () => { for (const d of [-x, x]) k.box(d, 0.46, f, 0.22, 0.2, 0.1, '#fff3bd'); }); k.lit(0.25, () => { for (const d of [-x, x]) k.box(d, 0.48, b, 0.2, 0.16, 0.1, C.red); }); }

function vespaMesh(color, helmet) {
  const q = new Kit(63); q.box(0, 0.22, -0.28, 0.34, 0.4, 0.75, color); q.box(0, 0.2, 0.1, 0.36, 0.08, 0.6, color); q.box(0, 0.25, 0.42, 0.4, 0.62, 0.08, color, { rx: -0.2 }); q.box(0, 0.62, -0.28, 0.28, 0.1, 0.6, C.dark); for (const z of [-0.45, 0.5]) q.cyl(-0.06, 0.18, z, 0.19, 0.19, 0.12, 8, C.iron, { rz: -Math.PI / 2 }); q.box(0, 0.88, 0.38, 0.6, 0.06, 0.08, C.iron); q.lit(0.8, () => q.ball(0, 0.8, 0.47, 0.1, '#fff3bd', { detail: 0 }));
  q.box(0, 0.7, -0.2, 0.36, 0.45, 0.26, C.white); q.ball(0, 1.32, -0.18, 0.22, '#f3c39b'); q.dome(0, 1.34, -0.18, 0.26, 0.24, 8, helmet); for (const d of [-1, 1]) { q.box(d * 0.22, 0.88, 0.05, 0.1, 0.1, 0.55, C.white); q.box(d * 0.15, 0.4, 0, 0.14, 0.32, 0.16, C.blue); } return q.mesh();
}
function busMesh() {   // a city bus: doors on its right (-x), a lit number in front
  const k = new Kit(64); k.box(0, 0.35, 0, 1.62, 0.75, 4.7, C.red); k.lit(-1, () => k.box(0, 1.1, 0, 1.6, 0.85, 4.66, '#3a4a66')); k.box(0, 1.95, 0, 1.64, 0.32, 4.7, C.red); k.box(0, 2.27, 0, 1.4, 0.1, 4.4, '#f4f1ea'); k.box(0, 2.37, -0.9, 0.9, 0.2, 1.3, '#dfe3e8'); k.box(0, 0.62, 0, 1.66, 0.14, 4.74, C.gold);
  for (const x of [-0.81, 0.81]) for (let i = 0; i < 5; i++) { const z = -2.25 + i * 1.125; k.box(x, 1.1, z, 0.05, 0.85, 0.14, C.red); if (i < 4) k.lit(-0.5, () => k.box(x, 1.16, z + 0.56, 0.03, 0.7, 0.92, '#8fcbe0')); } for (const z of [0.65, -1.05]) { k.box(-0.83, 0.42, z, 0.05, 1.45, 0.78, '#dfe3e8'); k.box(-0.85, 0.6, z, 0.05, 1.2, 0.62, '#3a4a66'); }
  k.lit(-1, () => k.box(0, 1.1, 2.34, 1.4, 0.8, 0.06, '#8fcbe0')); k.lit(-1.5, () => k.box(0, 2, 2.36, 1.1, 0.22, 0.06, C.gold)); for (const z of [-1.5, 1.55]) for (const x of [-0.84, 0.64]) k.cyl(x, 0.38, z, 0.38, 0.38, 0.2, 10, C.iron, { rz: -Math.PI / 2 });
  k.lit(0.7, () => { for (const x of [-0.55, 0.55]) k.box(x, 0.5, 2.36, 0.26, 0.2, 0.06, '#fff3bd'); }); k.lit(0.25, () => { for (const x of [-0.55, 0.55]) k.box(x, 0.55, -2.36, 0.24, 0.18, 0.06, '#ff5a4a'); }); return k.mesh();
}

function buildTraffic(scene, people, world) {
  const r = Math.random, pick = (a) => a[Math.floor(r() * a.length)], deg = Streets.deg, gates = Object.keys(NODES).filter((n) => n.startsWith('far')), crossings = Object.keys(NODES).filter((n) => deg[n] > 2);

  /* ---- zebra crossings: at any moment each belongs to the people on it or to a car, never to both ---- */
  const zebras = world.zebras.map((p) => ({ p, busy: false, ask: false, car: false, turn: 0, rest: 0 }));   // turn = seconds people leave to the cars
  const zebrasOn = (pts, cum) => zebras.flatMap((z) => { const [x, y, nx, ny] = z.p, side = (q) => (q[0] - x) * ny - (q[1] - y) * nx; for (let i = 0; i < pts.length - 1; i++) { const a = side(pts[i]), b = side(pts[i + 1]); if (a * b > 0 || a === b) continue; const t = a / (a - b), u = pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t - x, v = pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t - y; if (Math.hypot(u, v) < 2.4) return [{ z, d: cum[i] + (cum[i + 1] - cum[i]) * t }]; }
    for (const i of [0, pts.length - 1]) if (Math.abs(side(pts[i])) < 0.05 && Math.hypot(pts[i][0] - x, pts[i][1] - y) < 2.4) return [{ z, d: cum[i] }]; return []; }).sort((a, b) => a.d - b.d);   // a crossing right where two lanes meet belongs to both

  /* ---- lanes between junctions and the turns that join them ---- */
  const path = (pts, o) => { const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1])); return Object.assign({ pts, cum, len: cum.at(-1), cars: [], zebras: zebrasOn(pts, cum) }, o); };
  const at = (s, d) => { const { pts, cum } = s; d = Math.max(0, Math.min(s.len, d)); let lo = 0, hi = pts.length - 2; while (lo < hi) { const m = (lo + hi + 1) >> 1; cum[m] <= d ? lo = m : hi = m - 1; } const a = pts[lo], b = pts[lo + 1], t = (d - cum[lo]) / (cum[lo + 1] - cum[lo] || 1); return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, b[0] - a[0], b[1] - a[1]]; };
  const lanes = {}, turns = {}, clash = {}, all = [];
  const lane = (a, b) => lanes[a + '>' + b] || (lanes[a + '>' + b] = (() => {
    const l = Streets.link(a, b), off = l.e.ring || l.e.alley ? 0 : l.e.twin ? KINDS.grand.off : ROAD.off + l.e.wide, back = (n) => deg[n] < 3 ? 0 : l.e.ring ? 2.3 : Math.max(4.1 + Streets.wider(n, l.e), ((l.e.cross || [])[n === l.e.b ? 1 : 0] || 0) + 1.15), s = path(Streets.cut(l.pts, back(a), back(b)).map((p) => [p[0] + p[2] * off, p[1] + p[3] * off]), { a, b, ring: l.e.ring, outer: l.e.outer }); all.push(s); return s;
  })());
  const turn = (a, n, b) => turns[a + '>' + n + '>' + b] || (turns[a + '>' + n + '>' + b] = (() => {
    const A = lane(a, n), B = lane(n, b), p = at(A, A.len), q = at(B, 0), u = Math.hypot(p[2], p[3]) || 1, v = Math.hypot(q[2], q[3]) || 1, dx = q[0] - p[0], dz = q[1] - p[1], x = (p[2] * q[3] - p[3] * q[2]) / u / v; let h = Math.hypot(dx, dz) * 0.42, g = h; const pts = [];
    /* turning right, stay in the lane until the corner instead of cutting across the pavement */
    if (x > 0.3) { const i = (dx * q[3] - dz * q[2]) / v / x, j = (p[2] * dz - p[3] * dx) / u / x; if (i > 0 && j > 0 && i < 7 && j < 7) { h = i * 0.85; g = j * 0.85; } }
    for (let i = 0; i <= 10; i++) { const t = i / 10, m = 1 - t, f = (j) => m * m * m * p[j] + 3 * m * m * t * (p[j] + p[j + 2] / u * h) + 3 * m * t * t * (q[j] - q[j + 2] / v * g) + t * t * t * q[j]; pts.push([f(0), f(1)]); }
    const bend = Math.abs(Math.atan2(p[2] * q[3] - p[3] * q[2], p[2] * q[2] + p[3] * q[3])), s = path(pts, { node: n, from: A, to: B, bend, key: a + n + b }); all.push(s); return s;
  })());
  /* Two turns clash when their paths come closer than a car's width. */
  const clashes = (a, b) => { if (a.from === b.from) return false; const key = a.key < b.key ? a.key + b.key : b.key + a.key; if (clash[key] == null) clash[key] = a.pts.some((p) => b.pts.some((q) => Math.hypot(p[0] - q[0], p[1] - q[1]) < 1.75)); return clash[key]; };

  const out = {}; for (const e of Streets.roads) { (out[e.a] = out[e.a] || []).push([e.b, e.len]); if (!e.oneway) (out[e.b] = out[e.b] || []).push([e.a, e.len]); }
  function route(a, b) {
    const dist = { [a]: 0 }, prev = {}, todo = new Set(Object.keys(NODES));
    while (todo.size) { let u = null; for (const n of todo) if (dist[n] != null && (u == null || dist[n] < dist[u])) u = n; if (u == null || u === b) break; todo.delete(u); for (const [v, l] of out[u] || []) { const d = dist[u] + l; if (dist[v] == null || d < dist[v]) { dist[v] = d; prev[v] = u; } } }
    const p = [b]; while (p[0] !== a) { if (!prev[p[0]]) return null; p.unshift(prev[p[0]]); } return p;
  }
  const segments = (ids, loop) => { const s = []; for (let i = 0; i < ids.length - (loop ? 0 : 1); i++) { const a = ids[i], b = ids[(i + 1) % ids.length], c = loop ? ids[(i + 2) % ids.length] : ids[i + 2]; s.push(lane(a, b)); if (c && deg[b] > 2) s.push(turn(a, b, c)); } return s; };
  /* A trip runs from gate to gate, usually through some junction on the way, never turning on the spot. */
function trip() { for (let i = 0; i < 40; i++) { const a = pick(gates), b = pick(gates), one = gates.length === 1, m = pick(crossings); if (a === b && !one) continue; let q; if (one) { const n = pick(crossings), A = route(a, m), B = route(m, n), D = route(n, a); q = A && B && D && [...A, ...B.slice(1), ...D.slice(1)]; } else if (r() < 0.75) { const A = route(a, m), B = route(m, b); q = A && B && [...A, ...B.slice(1)]; } else q = route(a, b); if (q && q.length > 2 && !q.some((n, j) => j > 1 && n === q[j - 2])) return segments(q); } return segments(route(gates[0], crossings[0])); }

  /* ---- fleet ---- */
  const cars = [], M = new THREE.Matrix4(), T0 = new THREE.Matrix4(), Q = new THREE.Quaternion(), UP = new THREE.Vector3(0, 1, 0), V = new THREE.Vector3(), S = new THREE.Vector3(), col = new THREE.Color(), zero = new THREE.Matrix4().makeScale(0, 0, 0), sets = [];
  const group = { vespa: new THREE.Group(), bus: new THREE.Group() }; for (const g in group) { group[g].visible = false; scene.add(group[g]); }
  for (const id in CAR_KINDS) {
    const kind = CAR_KINDS[id], n = TRAFFIC[id] || 0; if (!n) continue;
    const inst = (fn, jitter) => { const k = new Kit(7); k.ao = false; k.jitter = jitter; fn(k); const m = new THREE.InstancedMesh(k.geometry(), MAT, n); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; whiten(m, n); m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return m; };
    const set = { body: inst(kind.body, 0.015), trim: inst(kind.trim, 0.015) }; sets.push(set);
    for (let i = 0; i < n; i++) cars.push({ id, kind, set, i, half: kind.len / 2, max: kind.speed * (0.9 + r() * 0.2), on: true });
  }
  [['#55c7b0', C.red], [C.red, C.white], [C.gold, C.blue], ['#7aa7ff', C.gold], [C.white, C.red], ['#f58ab0', C.white]].slice(0, TRAFFIC.vespa).forEach(([c, h]) => { const mesh = vespaMesh(c, h); group.vespa.add(mesh); cars.push({ id: 'vespa', mesh, half: 0.65, max: 6.6 + r(), on: false }); });
  if (TRAFFIC.bus) { const mesh = busMesh(); group.bus.add(mesh); cars.push({ id: 'bus', mesh, half: 2.35, max: 4.4, on: false, loop: true }); }

  const fleet = cars.filter((c) => c.set).length, beams = makeBeams(scene, cars.length + 6), B0 = new THREE.Matrix4().makeScale(0, 0, 0);
  const holds = {}, first = {}, seg = (c) => c.segs[c.si]; let clock = 0;
  const leave = (c) => { for (const n in holds) holds[n] = holds[n].filter((h) => h.c !== c); const s = c.segs && seg(c); if (s) { const i = s.cars.indexOf(c); if (i >= 0) s.cars.splice(i, 1); } };
  const roomAt = (s, d, half) => s.cars.every((o) => Math.abs(o.d - d) > o.half + half + 1.2);
  function start(c, anywhere) {
    leave(c); c.segs = c.loop ? segments(BUS_ROUTE, true) : trip(); c.si = 0; c.d = 0.1; c.v = 0; c.still = c.blocked = 0; c.gone = 0; c.wait = 0; c.ry = null; c.shown = 0;
    c.total = c.segs.reduce((t, s) => t + s.len, 0); c.done = 0.1;
    if (c.set && c.kind.colors) { c.set.body.setColorAt(c.i, col.set(pick(c.kind.colors))); c.set.body.instanceColor.needsUpdate = true; }
    if (anywhere || c.loop) for (let t = 0; t < 30; t++) { const n = c.segs.length, i = !c.loop && n > 4 && r() < 0.75 ? 2 + Math.floor(r() * (n - 4)) : Math.floor(r() * n), s = c.segs[i], d = r() * s.len; if (s.node || d < c.half + 0.5 || d > s.len - c.half - 0.3 || !roomAt(s, d, c.half)) continue; c.si = i; c.d = d; c.done = d + c.segs.slice(0, i).reduce((a, q) => a + q.len, 0); c.v = c.max * 0.7; c.shown = 1; break; }
    if (!roomAt(seg(c), c.d, c.half)) { c.segs = null; c.wait = 1 + r() * 2; return; }
    seg(c).cars.push(c);
  }
  cars.forEach((c) => { if (c.on) start(c, true); });

  /* ---- service vehicles: driven from stop to stop by services.js, otherwise ordinary traffic ---- */
  const nearestOn = (s, x, z) => { let best = 1e9, d = 0; for (let i = 0; i < s.pts.length - 1; i++) { const [ax, az] = s.pts[i], ux = s.pts[i + 1][0] - ax, uz = s.pts[i + 1][1] - az, t = Math.max(0, Math.min(1, ((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz || 1))), q = Math.hypot(x - ax - ux * t, z - az - uz * t); if (q < best) { best = q; d = s.cum[i] + (s.cum[i + 1] - s.cum[i]) * t; } } return d; };
  /* Shortest way from a place on one lane to a place on another, without turning on the spot. */
  const plans = {};
  function plan(from, to) {
    if (from.a === to.a && from.b === to.b && to.d > from.d + 0.5) return [lane(from.a, from.b)]; const goal = to.a + '>' + to.b, key = from.a + '>' + from.b + '>' + goal; if (key in plans) return plans[key];
    const dist = {}, prev = {}, todo = new Map(), grow = (a, b, d, k) => { for (const [c, len] of out[b] || []) if (c !== a && !c.startsWith('far')) { const q = b + '>' + c; if (dist[q] == null || d + len < dist[q]) { dist[q] = d + len; prev[q] = k; todo.set(q, [b, c]); } } };
    grow(from.a, from.b, 0, null); while (todo.size && !dist.done) { let k = null; for (const q of todo.keys()) if (k == null || dist[q] < dist[k]) k = q; if (k === goal) break; const [a, b] = todo.get(k); todo.delete(k); grow(a, b, dist[k], k); }
    if (dist[goal] == null) return (plans[key] = null); const ids = []; for (let k = goal; k; k = prev[k]) ids.unshift(k.split('>')[1]); return (plans[key] = segments([from.a, from.b, ...ids]));
  }
  const addService = (id, mesh, half) => { const c = { id, mesh, service: true, size: half, half, max: 6.6, on: false, segs: null, v: 0 }; cars.push(c); return c; };
  /* Keep a stretch of lane free for a vehicle that is about to pull out; back = how far behind its place it needs. */
  function claim(c, a, b, d, back = 0) { const s = lane(a, b), h = c.size + back / 2; if (!roomAt(s, d - back / 2, h)) return false; leave(c); Object.assign(c, { segs: [s], si: 0, d: d - back / 2, half: h, v: 0, on: false }); s.cars.push(c); return true; }
  function send(c, segs, d, stop) { leave(c); Object.assign(c, { segs, si: 0, d, stop, half: c.size, v: 0, on: true, arrived: false, still: 0, blocked: 0, gone: 0, shown: 1, done: d, total: segs.reduce((t, s) => t + s.len, 0) }); segs[0].cars.push(c); }
  const roomAhead = (c, m) => seg(c).cars.every((o) => o === c || o.d < c.d || o.d - o.half > c.d + c.half + m);

  const ahead = (c, f) => { let i = c.si, d = c.d + f; while (d > c.segs[i].len) { if (!c.loop && i === c.segs.length - 1) break; d -= c.segs[i].len; i = (i + 1) % c.segs.length; } return at(c.segs[i], d); };
  const next = (c, n = 1) => c.loop ? c.segs[(c.si + n) % c.segs.length] : c.segs[c.si + n];

  function gapAhead(c) {
    let best = 99, s = seg(c), base = -c.d; c.lead = null; const see = (o, d) => { if (d < best) { best = d; c.lead = o; } }; for (const o of s.cars) if (o !== c && o.d > c.d) see(o, o.d - c.d - o.half - c.half);
    for (let n = 1; n < 5; n++) { base += s.len; if (base > 11) break; const q = next(c, n); if (!q) break; for (const o of q.cars) if (o !== c) see(o, o.d + base - o.half - c.half); if (q.node) for (const m of all) if (m.node && m !== q && m.from === s) for (const o of m.cars) if (o.d - o.half < 2.4) best = Math.min(best, o.d + base - o.half - c.half); s = q; }
    /* inside a junction paths fan out, so look at what is physically in front as well */
    if (seg(c).node && c.x != null) { const sn = Math.sin(c.ry), cs = Math.cos(c.ry); for (const o of cars) if (o !== c && o.segs && o.x != null) { const dx = o.x - c.x, dz = o.z - c.z, f = dx * sn + dz * cs, l = Math.abs(dx * cs - dz * sn); if (f > 0.3 && f < c.half + o.half + 2 && l < 1.25 && Math.cos(o.ry - c.ry) > -0.2) best = Math.min(best, f - c.half - o.half); } }
    return best;
  }
  /* A car that has waited for people for a moment gets its turn; after that people come first again for a while. */
  const letGo = (c, list, dt) => { c.blocked += dt; if (c.blocked > (c.service ? 0.3 : 1.2) && list.every((z) => c.service || z.rest <= 0 || z.turn > 0)) { for (const z of list) if (z.turn <= 0) { z.turn = 3; z.rest = 6; } c.blocked = 0; } };
  /* Room to turn in: nobody on a clashing path or on a crossing, space to leave the junction, and the roundabout goes first. */
  function mayEnter(c, t) {
    const h = holds[t.node] = holds[t.node] || []; if (h.some((q) => q.c === c)) return true;
    /* a vehicle on call is next: nobody else gets in its way any more */
    const f = first[t.node]; if (f && f.c !== c && f.until > clock && clashes(f.t, t)) return false; if (c.service) first[t.node] = { c, t, until: clock + 0.3 };
    if (h.some((q) => clashes(q.t, t))) return false;
    if (c.service && c.still > 5) { h.push({ c, t }); for (const { z } of t.zebras) z.car = true; return true; }   // blue light: everybody else waits
    /* keep the junction clear: there must be a place for this car behind it even if everybody there has to stop (on the roundabout it is enough that it moves) */
    const size = c.half * 2 + 0.9, ring = t.to.ring, short = !ring && t.to.len < size, coming = h.filter((q) => q.t.to === t.to && seg(q.c) !== t.to), sum = (a, o) => a + o.half * 2 + 0.9;
    if (ring ? t.to.cars.some((o) => o.d - o.half < size && o.v < 2) : short ? t.to.cars.length || coming.length : t.to.cars.reduce(sum, 0) + coming.map((q) => q.c).reduce(sum, 0) + size > t.to.len + 0.9) return false;
    if (t.zebras.some(({ z }) => z.busy || z.ask && z.turn <= 0)) { if (c.v < 0.4) letGo(c, t.zebras.map((q) => q.z), 0.05); return false; }
    if (!t.from.ring) for (const [a, l] of Object.entries(lanes)) if (l.ring && l.b === t.node && l.cars.some((o) => { const q = next(o); return l.len - o.d < 3.6 && o.v > 0.3 && q && q.node && clashes(q, t); })) return false;
    /* a street too short to wait in: only go when the way through the junction behind it is free as well */
    const on = next(c, 3); if (short && on && on.node && on !== t && !mayEnter(c, on)) return false;
    h.push({ c, t }); for (const { z } of t.zebras) z.car = true; return true;
  }
  function update(t, dt) {
    clock = t; for (const z of zebras) { z.busy = z.ask = z.car = false; z.rest -= dt; }
    /* a car in a junction keeps the crossings on its way until it has passed them */
    for (const n in holds) for (const { c, t: turn } of holds[n]) { const s = seg(c), gone = s === turn ? c.d : s === turn.to ? turn.len + c.d : -9; for (const { z, d } of turn.zebras) if (gone - c.half < d + 0.75 && (c.still < 1.5 || gone + c.half > d - 0.75)) z.car = true; }
    for (const p of people.list) { const i = p.y < 0.2 && !p.hidden ? people.paths.zebra(p.x, p.z) : 0; if (i) zebras[i - 1].busy = true; if (p.asks) zebras[p.asks - 1].ask = true; }
    for (const z of zebras) if (z.turn > 0) z.turn -= dt;
    for (const c of cars) {
      if (!c.on) continue; if (!c.segs) { if ((c.wait -= dt) <= 0) { if (c.set && cars.reduce((n, o) => n + (o.set && o.segs ? 1 : 0), 0) >= fleet * (0.4 + 0.6 * Math.min(1, Game.busy() / 1.1))) c.wait = 2 + r() * 3; else start(c); } continue; }
      const s = seg(c), left = s.len - c.d, nx = next(c); let vmax = c.max * (s.outer ? 1.6 : 1), gap = gapAhead(c), reason = 0;
      if (s.node) vmax = Math.min(vmax, s.bend > 0.5 ? 3.1 : 4.6); else if (nx && nx.node) { if (nx.bend > 0.5 && left < 4) vmax = Math.min(vmax, 3 + left * 0.5); if (left < c.half + 1 + c.v * c.v / 9 && !mayEnter(c, nx)) gap = Math.min(gap, left - c.half + 0.7); }
      const last = c.service && c.si === c.segs.length - 1; if (last) vmax = Math.min(vmax, Math.sqrt(Math.max(0, c.stop - c.d) * 9) + 0.12);
      /* Crossings: stop in front of one when people are on it or have been waiting, and when there is no room behind it. */
      for (let n = -1, base = -c.d; n < 3 && base < 10; n++) {
        const q = n ? next(c, n) : s; if (!q) { if (n < 0) continue; break; } const from = n < 0 ? -c.d - q.len : base;
        for (const { z, d } of q.zebras) {
          const mid = from + d, near = mid - c.half - 0.75, brake = c.v * c.v / 30 + c.v * 0.15; if (mid + c.half + 0.75 < 0) continue; if (near < 0) { z.car = true; continue; } if (near > 8) break;
          if (q.node && !z.busy) continue; const wait = z.busy || z.ask && near > brake + 0.3, jam = c.lead && c.lead.v < 1.5 && gap < near + 2 + c.half * 2;
          if (wait || jam) { if (near + 0.62 < gap) { gap = near + 0.62; reason = wait ? 1 : 0; } if (wait && c.v < 0.4) letGo(c, [z], dt); } else if (near < brake + 0.4) z.car = true;
        }
        if (n >= 0) base += q.len;
      }
      const goal = Math.min(vmax, Math.sqrt(Math.max(0, gap - 0.7) * 11)); c.v += Math.max(-15 * dt, Math.min(4.2 * dt, goal - c.v)); if (gap < 0.3 && reason) c.v = 0; if (c.v > 1) c.blocked = 0;
      c.still = c.v < 0.08 ? c.still + dt : 0; if (c.still > 16 && !c.service) c.gone = c.gone || 0.01;
      const mv = c.v * dt; c.d += mv; c.done += mv; let cur = s; if (last && c.d >= c.stop - 0.03) { c.d = c.stop; c.v = 0; c.on = false; c.arrived = true; }
      while (c.d >= cur.len) {
        if (!c.loop && c.si === c.segs.length - 1) { c.gone = 1; break; }
        cur.cars.splice(cur.cars.indexOf(c), 1); c.d -= cur.len; c.si = c.loop ? (c.si + 1) % c.segs.length : c.si + 1; cur = seg(c); cur.cars.push(c);
      }
      if (!cur.node && c.d > c.half + 0.2) for (const n in holds) if (holds[n].length) holds[n] = holds[n].filter((h) => h.c !== c || h.t === nx || h.t === next(c) || h.t === next(c, 3));
      if (c.gone) { c.gone += dt * 3; if (c.gone >= 1) { leave(c); c.segs = null; c.x = null; c.wait = 0.5 + r() * 3; place(c, 0); continue; } }
      const [x, z] = at(cur, c.d), f = ahead(c, 0.55), b = c.d > 0.55 || c.si ? null : at(cur, 0), ry = Math.atan2(f[0] - x, f[1] - z); c.x = x; c.z = z;
      if (f[0] !== x || f[1] !== z) { if (c.ry == null || b) c.ry = ry; else { let q = ry - c.ry; q = Math.atan2(Math.sin(q), Math.cos(q)); c.ry += q * Math.min(1, dt * 11); } }
      c.shown = Math.min(1, c.shown + dt * 2.5); place(c, c.gone ? 1 - c.gone : c.loop || c.service ? 1 : Math.min(c.shown, (c.total - c.done) / 1.6), t);
    }
    for (const q of sets) { q.body.instanceMatrix.needsUpdate = true; q.trim.instanceMatrix.needsUpdate = true; }
    if ((beams.visible = fxUniforms.uNight.value > 0.03)) { cars.forEach((c, i) => { const on = c.segs && c.x != null && !c.gone && c.shown > 0.5, w = c.half < 0.8 ? 0.55 : 1; beams.setMatrixAt(i, on ? M.compose(V.set(c.x, 0.165, c.z), Q.setFromAxisAngle(UP, c.ry || 0), S.set(w, 1, 1)).multiply(T0.makeTranslation(0, 0, (c.size || c.half) - 0.1)) : B0); }); beams.instanceMatrix.needsUpdate = true; }
  }
  function place(c, size, t = 0) {
    const k = Math.max(0.001, Math.min(1, size)), y = 0.125 + (c.v > 0.5 ? Math.abs(Math.sin(t * 9 + c.half * 7 + (c.i || 0))) * 0.018 : 0);
    if (c.mesh) { c.mesh.position.set(c.x || 0, y, c.z || 0); c.mesh.rotation.y = c.ry || 0; c.mesh.scale.setScalar(k); return; }
    if (size <= 0) { c.set.body.setMatrixAt(c.i, zero); c.set.trim.setMatrixAt(c.i, zero); return; }
    M.compose(V.set(c.x, y, c.z), Q.setFromAxisAngle(UP, c.ry || 0), S.set(k, k, k)); c.set.body.setMatrixAt(c.i, M); c.set.trim.setMatrixAt(c.i, M);
  }
  return {
    cars, update, at, lane, turn, nearest: nearestOn, holds, plan, addService, claim, send, roomAhead, free: (c) => { leave(c); c.segs = null; c.on = false; c.half = c.size; c.x = null; },
    /* Does this crossing belong to the cars right now? */
    taken: (i) => zebras[i - 1].car || zebras[i - 1].turn > 0,
    show(id, on) { if (!group[id] || group[id].visible === on) return; group[id].visible = on; for (const c of cars) if (c.id === id) { c.on = on; if (on) start(c, true); else { if (c.segs) leave(c); c.segs = null; c.x = null; } } }
  };
}
