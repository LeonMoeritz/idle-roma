/* Street plans. Every city lists nodes and curved streets; cars and people both follow the
   curves worked out here. Each gate also gets a country road that runs off into the landscape. */

/* Half widths: edge of the pavement, kerb, edge of the carriageway; off = middle of a lane. */
const ROAD = { walk: 3, kerb: 2.1, lane: 1.92, off: 0.95 };
/* Two more kinds of street beside the usual one: wide = how much further from the middle all of these lie, front = from the middle to the houses (else 4).
   `main`: a strip of green between the two directions, room for buses and taxis at the kerb; `alley`: one lane, one way, houses close on both sides.
   `grand` (a main street with lanes: 2 in the plan): two lanes each way; `off` = the middle between the two, which tools/two_lanes.py takes apart. */
const KINDS = { main: { wide: 0.86, front: 6 }, grand: { wide: 2, front: 6.6, off: 2.25 }, alley: { wide: -0.74, front: 2.75 } }, MEDIAN = 0.72;
let WATER_Y = -0.85;      // `level` of a river in the plan of its city

/* The plan in use. The town is a rounded blob (superellipse) cut by a winding river. */
let MAP, RIVER, RIVER_HALF, BRIDGES, NODES, STREETS, ENTRANCES, BUS_ROUTE, RINGS, PIAZZA, TAILS, Streets;
const edgeOf = (x, z) => ((Math.abs(x - MAP.x) / MAP.a) ** MAP.p + (Math.abs(z - MAP.z) / MAP.b) ** MAP.p) ** (1 / MAP.p);   // 1 = the edge of town
const onLand = (x, z, m = 0) => (Math.abs(x - MAP.x) / (MAP.a - m)) ** MAP.p + (Math.abs(z - MAP.z) / (MAP.b - m)) ** MAP.p < 1;
/* A smaller stream that runs into the river: points x, z, half its width, height of the water. inStream = is a spot within pad of it. */
let STREAM = null, MOUTH = null;
const streamAt = (x, z) => { let best = null; for (let i = 0; i < STREAM.length - 1; i++) { const [ax, az, aw, ay] = STREAM[i], [bx, bz, bw, by] = STREAM[i + 1], ux = bx - ax, uz = bz - az, t = Math.max(0, Math.min(1, ((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz))), d = Math.hypot(x - ax - ux * t, z - az - uz * t), w = aw + (bw - aw) * t; if (!best || d - w < best.d) best = { d: d - w, y: ay + (by - ay) * t }; } return best; };
const inStream = (x, z, pad = 0) => !!STREAM && streamAt(x, z).d < pad;
const riverX = (z) => RIVER.x + RIVER.amp * Math.sin(RIVER.freq * (z + RIVER.phase));
const riverTilt = (z) => Math.atan(RIVER.amp * RIVER.freq * Math.cos(RIVER.freq * (z + RIVER.phase)));

/* How far from the middle of bridge n the last pillar of its parapet stands, which is at the wall of the quay: `end()` in tools/waterside.py, with the same numbers.
   e = which end (-1, 1), d = which side. What a city puts on those pillars stands 3.27 to the side and 1.04 high. */
function bridgeEnd(n, e, d) { const b = BRIDGES[n], u = [Math.cos(b.ry), -Math.sin(b.ry)]; let s = RIVER_HALF; for (let i = 0; i < 30; i++) { const x = b.x + u[0] * e * s - u[1] * d * 3.27, z = b.z + u[1] * e * s + u[0] * d * 3.27; s -= 0.7 * e * (x - riverX(z) - e * RIVER_HALF) / u[0]; } return s + 0.1; }

/* Handy points for writing a plan. */
const ringAt = (c, deg) => [c.x + c.r * Math.cos(deg * Math.PI / 180), c.z + c.r * Math.sin(deg * Math.PI / 180)];
function riverPoints(r, zs) {
  const X = (z) => r.x + r.amp * Math.sin(r.freq * (z + r.phase)), T = (z) => Math.atan(r.amp * r.freq * Math.cos(r.freq * (z + r.phase))), reach = r.half + 3.2;
  const bridges = zs.map((z) => ({ x: X(z), z, ry: T(z) }));
  return { bridges, west: (z) => [X(z) - r.half - 3.8, z], east: (z) => [X(z) + r.half + 3.7, z], end: (i, side) => { const b = bridges[i]; return [b.x + Math.cos(b.ry) * reach * side, b.z - Math.sin(b.ry) * reach * side]; } };
}

/* p: { map?, river, bridges, piazza, rings, nodes, streets, entrances, bus } */
function usePlan(p) {
  MAP = p.map || { x: 2, z: 0, a: 78, b: 66, p: 2.8 }; RIVER = p.river; RIVER_HALF = p.river.half; WATER_Y = p.river.level ?? -0.85; BRIDGES = p.bridges; PIAZZA = p.piazza; RINGS = p.rings || []; NODES = Object.assign({}, p.nodes); STREETS = p.streets.slice(); ENTRANCES = p.entrances; BUS_ROUTE = p.bus; TAILS = []; STREAM = p.stream || null; MOUTH = p.mouth || null;
  /* country roads */
  for (const id of Object.keys(p.nodes)) if (id.startsWith('gate')) {
    const s = p.streets.find((q) => q.pts[0] === id || q.pts.at(-1) === id), g = NODES[id], v = s.pts.map((n) => { const [x, z] = typeof n === 'string' ? NODES[n] : n; return new THREE.Vector3(x, 0, z); }); if (s.pts[0] === id) v.reverse();
    /* goes on exactly the way the street in town arrives and is then steered like a car: never more than five degrees in three metres, so there is no kink anywhere */
    const t = (v.length > 2 ? new THREE.CatmullRomCurve3(v, false, 'centripetal') : new THREE.LineCurve3(v[0], v[1])).getTangent(1), dir = Math.atan2(t.z, t.x), rad = Math.atan2(g[1] - MAP.z, g[0] - MAP.x), wrap = (a) => Math.atan2(Math.sin(a), Math.cos(a)), q = wrap(rad - dir);
    const room = (x, z) => (x - riverX(z)) * bank, bank = Math.sign(g[0] - riverX(g[1])), first = Math.min(room(g[0], g[1]), RIVER_HALF + 7), pts = [id], bend = (id.length * 1.7 + g[0] * 0.13 + g[1] * 0.07) % 6.28, STEP = 3, FAR = 60, END = 279; let [x, z] = g, a = dir;
    const T = p.tracks, beside = (x, z) => ((z - T[0][1]) * (T[1][0] - T[0][0]) - (x - T[0][0]) * (T[1][1] - T[0][1])) / Math.hypot(T[1][0] - T[0][0], T[1][1] - T[0][1]), side = T && Math.sign(beside(g[0], g[1])), least = T && Math.min(45, Math.abs(beside(g[0], g[1])) - 1), along = T && Math.atan2(T[1][1] - T[0][1], T[1][0] - T[0][0]);
    for (let l = STEP; l <= END; l += STEP) {
      const k = Math.min(1, l / 40), want = room(g[0], g[1]) > 60 ? 0 : first + (RIVER_HALF + 7 + l * 0.08 - first) * Math.min(1, l / 45);
      let to = dir + q * k + Math.sin(bend + l / 26) * (l > 50 ? 0.26 : 0.08) * k; const nx = x + Math.cos(to) * 9, nz = z + Math.sin(to) * 9;
      if (room(nx, nz) < want) { const s = Math.sign(Math.sin(a)) || 1, h = Math.atan2(s, (riverX(z + s * 4) - riverX(z - s * 4)) / 8); to = h - s * bank * Math.min(0.5, 0.06 * (want - room(x, z))); }      /* stay on this side of the river: along its bank, and a little away from it */
      const gap = T && side * beside(x + Math.cos(to) * 9, z + Math.sin(to) * 9); if (T && gap < least && Math.cos(to - along) > 0) to = along + side * Math.min(0.5, 0.05 * (least - gap));      /* never onto the railway (`tracks` of the plan: from the station into the distance) */
      if (l > 4) a += Math.max(-0.087, Math.min(0.087, wrap(to - a)));
      x += Math.cos(a) * STEP; z += Math.sin(a) * STEP; if (l === FAR) { NODES['far' + id] = [x, z]; pts.push('far' + id); } else pts.push([x, z]);
    }
    STREETS.push({ name: 'Country road', pave: 0, outer: true, pts });
  }
  /* lanes and streets for people only (`foot` = from the middle to the houses): an end may be any point, which then becomes a node of its own */
  STREETS.forEach((s, i) => { if (s.foot) { s = STREETS[i] = { ...s, pts: s.pts.slice() }; for (const j of [0, s.pts.length - 1]) if (typeof s.pts[j] !== 'string') { NODES['lane' + i + (j ? 'b' : 'a')] = s.pts[j]; s.pts[j] = 'lane' + i + (j ? 'b' : 'a'); } } });
  Streets = makeStreets();
}

/* Roads on pillars: `air: 3.8` on a street lifts it that high between its two ends; `hill: [from, to, more]` even higher in its middle, from so far to so far from either end. First it runs level with the ground, then the ramp. */
const DECK = { flat: 9.5, ramp: 19, half: 2.62, foot: 13.5 };      /* foot: so far the street on the ground goes on, underneath */
const deckAt = (e, d) => { const t = Math.max(0, Math.min(1, (Math.min(d, e.len - d) - DECK.flat) / (e.ramp || DECK.ramp))); const u = e.hill ? Math.max(0, Math.min(1, (Math.min(d, e.len - d) - e.hill[0]) / (e.hill[1] - e.hill[0]))) : 0; return e.air * t * t * (3 - 2 * t) + (u && e.hill[2] * u * u * (3 - 2 * u)); };
/* Turns the plan into edges between nodes. Every sample is [x, z, rx, rz], where r points to
   the right-hand side of the travel direction a > b. Rings are one-way, centre on the driver's left. */
function makeStreets() {
  const STEP = 1.2, edges = [], deg = {}, meet = {}, find = {};      // deg: how many streets for cars meet at a node, meet: with those for people only
  const add = (a, b, dense, o) => {
    const cum = [0]; for (let i = 1; i < dense.length; i++) cum.push(cum[i - 1] + Math.hypot(dense[i][0] - dense[i - 1][0], dense[i][1] - dense[i - 1][1]));
    const e = Object.assign({ a, b, len: cum.at(-1) }, o), n = Math.max(2, Math.round(e.len / STEP)); e.pts = [];
    for (let i = 0, j = 0; i <= n; i++) { const d = e.len * i / n; while (j < dense.length - 2 && cum[j + 1] < d) j++; const t = Math.min(1, (d - cum[j]) / (cum[j + 1] - cum[j] || 1)); e.pts.push(dense[j].map((v, q) => v + (dense[j + 1][q] - v) * t)); }
    edges.push(e); for (const n of [a, b]) { meet[n] = (meet[n] || 0) + 1; deg[n] = (deg[n] || 0) + (e.foot ? 0 : 1); } find[a + '>' + b] = { e, pts: e.pts }; find[b + '>' + a] = { e, back: true, pts: e.pts.slice().reverse().map((p) => [p[0], p[1], -p[2], -p[3]]) };
  };
  for (const s of STREETS) {
    const o = { street: s.name, pave: s.pave, ring: s.ring || null, rank: s.rank || 2, bridge: !!s.bridge, oneway: !!s.ring || !!s.alley, main: !!s.main, twin: s.main && s.lanes === 2, alley: !!s.alley, wide: s.main ? KINDS[s.lanes === 2 ? 'grand' : 'main'].wide : s.alley ? KINDS.alley.wide : 0, front: s.main ? KINDS[s.lanes === 2 ? 'grand' : 'main'].front : s.alley ? KINDS.alley.front : s.outer || s.bridge || s.ring ? 4 : s.front || 4, outer: !!s.outer, air: s.air || 0, ...(s.hill ? { hill: s.hill, ramp: s.ramp } : {}), foot: s.foot || 0 };
    if (s.ring) {
      s.pts.forEach((a, i) => {
        const b = s.pts[(i + 1) % s.pts.length], ang = (n) => Math.atan2(NODES[n][1] - s.c.z, NODES[n][0] - s.c.x), t0 = ang(a); let t1 = ang(b); while (t1 >= t0) t1 -= Math.PI * 2;
        const d = []; for (let q = 0; q <= 40; q++) { const t = t0 + (t1 - t0) * q / 40; d.push([s.c.x + Math.cos(t) * s.c.r, s.c.z + Math.sin(t) * s.c.r, Math.cos(t), Math.sin(t)]); } add(a, b, d, o);
      }); continue;
    }
    const ctl = s.pts.map((p) => typeof p === 'string' ? NODES[p] : p), v = ctl.map((p) => new THREE.Vector3(p[0], 0, p[1])), c = v.length > 2 ? new THREE.CatmullRomCurve3(v, false, 'centripetal') : new THREE.LineCurve3(v[0], v[1]);
    const N = ctl.length - 1, SUB = 24, dense = []; for (let i = 0; i <= N * SUB; i++) { const p = c.getPoint(i / (N * SUB)); dense.push([p.x, p.z, 0, 0]); }
    dense.forEach((p, i) => { const q = dense[Math.max(0, i - 1)], r = dense[Math.min(dense.length - 1, i + 1)], l = Math.hypot(r[0] - q[0], r[1] - q[1]) || 1; p[2] = -(r[1] - q[1]) / l; p[3] = (r[0] - q[0]) / l; });
    let from = 0; s.pts.forEach((p, i) => { if (!i || typeof p !== 'string') return; add(s.pts[from], p, dense.slice(from * SUB, i * SUB + 1), o); from = i; });
    if (s.outer) TAILS.push(dense.slice(from * SUB).filter((p, i) => i % (SUB * 2) === 0));
  }
  /* Cut t0 off the start and t1 off the end. */
  const cut = (pts, t0, t1) => {
    const cum = [0]; for (let i = 1; i < pts.length; i++) cum.push(cum[i - 1] + Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][1] - pts[i - 1][1]));
    const L = cum.at(-1), at = (d) => { let j = 0; while (j < pts.length - 2 && cum[j + 1] < d) j++; const t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1); return pts[j].map((v, q) => v + (pts[j + 1][q] - v) * t); };
    if (t0 + t1 > L - 0.4) { const m = L / 2; t0 = m - 0.2; t1 = m - 0.2; }
    return [at(t0), ...pts.filter((p, i) => cum[i] > t0 + 0.15 && cum[i] < L - t1 - 0.15), at(L - t1)];
  };
  const link = (a, b) => find[a + '>' + b];
  /* Crossings at junctions: e.cross = how far from either end of a street, or 0. Where streets meet at a sharp
     angle they move back until both ends lie on a pavement instead of in the other street. */
  /* On the ground there are only the two ends of a road on pillars, up to where its ramp begins; `roads` has all of it, for the cars. */
  for (const n in NODES) { deg[n] ??= 0; meet[n] ??= 0; }
  const walks = edges.filter((e) => e.foot); for (const e of walks) edges.splice(edges.indexOf(e), 1);
  const roads = edges.slice(), decks = roads.filter((e) => e.air); for (const e of decks) { edges.splice(edges.indexOf(e), 1); for (const end of [0, 1]) { const n = end ? e.b : e.a, tip = n + '^' + (end ? e.a : e.b), pts = cut(e.pts, end ? e.len - DECK.foot : 0, end ? 0 : e.len - DECK.foot).map((p) => [...p]); if (end) pts.reverse(); if (end) for (const p of pts) { p[2] *= -1; p[3] *= -1; } NODES[tip] = pts.at(-1).slice(0, 2); deg[tip] = 1; edges.push({ ...e, a: n, b: tip, len: DECK.foot, air: 0, stub: true, pts }); } }
  const town = edges.filter((e) => !e.outer);
  /* how much wider than usual the streets are that meet the street e at the junction n */
  const wider = (n, e) => Math.max(0, ...roads.filter((q) => q !== e && (q.a === n || q.b === n)).map((q) => q.wide));
  for (const e of town) e.cross = [e.a, e.b].map((n, end) => {
    if (e.ring || deg[n] < 3 || e.len < 9) return 0;
    const more = wider(n, e); for (let at = 2.95 + more; at < Math.min(11, e.len / 2 - 0.8); at += 0.15) { const p = cut(e.pts, end ? e.len - at : at, 0.01)[0]; if ([-1, 1].every((s) => { const x = p[0] + p[2] * (2.6 + e.wide) * s, z = p[1] + p[3] * (2.6 + e.wide) * s; return town.every((q) => q === e || q.pts.every((o) => Math.hypot(o[0] - x, o[1] - z) > 2.45 + q.wide)) && Math.hypot(NODES[n][0] - x, NODES[n][1] - z) > 3.1; })) return at; }
    return 2.95 + more;
  });
  for (const e of decks) e.cross = [e.a, e.b].map((n, i) => town.find((q) => q.a === n && q.b === n + '^' + (i ? e.a : e.b)).cross[0]);
  /* The green strip of a main street: from where to where along it. It leaves room for the crossings (tools/crossings.py) and ends well before a junction. */
  const strips = (e) => { const A = deg[e.a] > 2 ? 11.6 : meet[e.a] > 2 ? 3.2 : 0, B = deg[e.b] > 2 ? 11.6 : meet[e.b] > 2 ? 3.2 : 0; return e.main && e.len - A - B > 3 ? [[A, e.len - B]] : []; };
  /* Where vehicles stand along a main street: [side, from where along it, how many, what]. Buses in the longer pieces, taxis in between. */
  const bays = (e) => {
    const out = [], R = rng(71), knot = (d) => { const p = cut(e.pts, Math.max(0.01, d), 0.01)[0]; return Math.min(...Object.keys(NODES).map((n) => Math.hypot(NODES[n][0] - p[0], NODES[n][1] - p[1]) - (deg[n] > 2 ? 10.6 : meet[n] > 2 ? 5.6 : -99))); };
    for (const s of [1, -1]) for (let d = 1.5, k = s > 0 ? 0 : 1; d < e.len - 4;) { const bus = k % 2 === 0, m = bus ? 4.1 : 2.5; let n = bus ? 3 : 4; while (n > 1 && !(d + n * m + 1.6 < e.len - 1.5 && [0, 0.25, 0.5, 0.75, 1].every((t) => knot(d + (n * m + 1.6) * t) > 0))) n--; if (n < 2) { d += 0.5; continue; } out.push([s, d, n, bus ? 'bus' : 'taxi']); d += n * m + 1.6 + 3.4 + R() * 2; k++; }
    return out;
  };
  for (const e of edges) if (e.main) e.bays = e.twin ? [] : bays(e);
  /* stand of a street in the plan: [node, metres from it along the street (minus: before it), how many, what] = where taxis wait, on its right */
  for (const s of STREETS) for (const [n, d, m, what] of s.stand || []) { const e = edges.find((q) => q.street === s.name && (d < 0 ? q.b : q.a) === n); (e.bays = e.bays || []).push([1, d < 0 ? e.len + d : d, m, what]); }
  /* Nearest point on any street: how far, as if they were all as wide as usual, and where. */
  const nearest = (x, z, by = 'wide') => { let best = 1e9, hit = null; for (const e of edges) { const w = by === 'wide' ? e.wide : e.front - 4; for (const p of e.pts) { const d = Math.hypot(p[0] - x, p[1] - z) - w; if (d < best) { best = d; hit = p; } } } return { d: best, x: hit[0], z: hit[1] }; };
  /* the same with the streets for people, as far off as if their houses stood 4 m from the middle too; e = which one it is, or null for a street */
  const around = (x, z) => { const q = nearest(x, z, 'front'); for (const e of walks) for (const p of e.pts) { const d = Math.hypot(p[0] - x, p[1] - z) + 4 - e.foot; if (d < q.d) { q.d = d; q.x = p[0]; q.z = p[1]; q.e = e; } } return q; };
  return { edges, roads, decks, walks, deg, meet, link, cut, nearest, around, wider, strips };
}
