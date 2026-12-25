/* Where people can walk. Both maps below are worked out from the finished models, so anything that
   gets built blocks the way by itself:
   - the town: pavements, forecourts and zebra crossings, minus everything that stands on them
   - one map per attraction and look, with several floors, so stairs, terraces and seats work too */

const BODY = 0.3;                 // half a person's width, plus a little air
const HEAD = 1.3;                 // room needed above a floor
const DIRS = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [1, -1], [-1, 1], [-1, -1]];

/* Calls fn(points, n, i) for the slice of every triangle between two heights; points = x, y, z, x, y, z, ... */
function eachSlice(geo, lo, hi, fn) {
  const P = geo.attributes.position.array, A = new Float64Array(30), B = new Float64Array(30);
  const cut = (from, n, to, h, s) => { let m = 0; for (let i = 0; i < n; i++) { const a = i * 3, b = (i + 1) % n * 3, u = s * (from[a + 1] - h), v = s * (from[b + 1] - h); if (u >= 0) { to[m++] = from[a]; to[m++] = from[a + 1]; to[m++] = from[a + 2]; } if ((u < 0) !== (v < 0)) { const t = u / (u - v); to[m++] = from[a] + (from[b] - from[a]) * t; to[m++] = h; to[m++] = from[a + 2] + (from[b + 2] - from[a + 2]) * t; } } return m / 3; };
  for (let i = 0; i < P.length; i += 9) {
    const a = P[i + 1], b = P[i + 4], c = P[i + 7], y0 = a < b ? a < c ? a : c : b < c ? b : c, y1 = a > b ? a > c ? a : c : b > c ? b : c; if (y1 < lo || y0 > hi) continue;
    for (let j = 0; j < 9; j++) A[j] = P[i + j]; if (y0 >= lo && y1 <= hi) { fn(A, 3, i / 3); continue; }
    let n = cut(A, 3, B, lo, 1); if (n) n = cut(B, n, A, hi, -1); if (n) fn(A, n, i / 3);
  }
}
/* Distance from a point to a slice seen from above, 0 inside it. */
function sliceDistance(A, n, x, z) {
  let best = 1e9, inside = n > 2, turn = 0;
  for (let i = 0; i < n; i++) {
    const a = i * 3, b = (i + 1) % n * 3, ux = A[b] - A[a], uz = A[b + 2] - A[a + 2], px = x - A[a], pz = z - A[a + 2], l = ux * ux + uz * uz, t = l ? Math.max(0, Math.min(1, (px * ux + pz * uz) / l)) : 0, dx = px - ux * t, dz = pz - uz * t, c = ux * pz - uz * px;
    best = Math.min(best, dx * dx + dz * dz); if (c > 1e-9 || c < -1e-9) { if (turn && c > 0 !== turn > 0) inside = false; turn = c; }
  }
  return inside && turn ? 0 : Math.sqrt(best);
}
/* Cheapest ways from one node to all others. next(n, push) lists the neighbours with whole-number costs. */
function spread(start, dist, prev, next) {
  const ring = Array.from({ length: 512 }, () => []); let left = 1, at = 0; dist[start] = 0; ring[0].push(start);
  while (left) {
    const b = ring[at & 511]; if (!b.length) { at++; continue; } const n = b.pop(); left--; if (dist[n] !== at) continue;
    next(n, (m, cost) => { const d = at + Math.min(511, cost); if (d < dist[m]) { dist[m] = d; prev[m] = n; ring[d & 511].push(m); left++; } });
  }
}

function buildPaths(world) {
  /* ---------- the town ---------- */
  const S = 0.25, X0 = MAP.x - MAP.a - 3, Z0 = MAP.z - MAP.b - 3, W = Math.ceil((2 * MAP.a + 6) / S), H = Math.ceil((2 * MAP.b + 6) / S), N = W * H, town = Streets.edges.filter((e) => !e.outer);
  const cell = (x, z) => { const i = Math.floor((x - X0) / S), j = Math.floor((z - Z0) / S); return i < 0 || j < 0 || i >= W || j >= H ? -1 : j * W + i; }, cx = (c) => X0 + (c % W + 0.5) * S, cz = (c) => Z0 + (Math.floor(c / W) + 0.5) * S;
  const EDGE = ROAD.kerb + 0.15, road = new Float32Array(N).fill(99), lane = new Uint16Array(N), yard = new Uint8Array(N), zeb = new Uint8Array(N), ok = new Uint8Array(N);   // ok: 0 no, 1 tight, 2 comfortable, 3 crossing
  const around = (x0, z0, x1, z1, fn) => { const a = Math.max(0, Math.floor((x0 - X0) / S)), b = Math.min(W - 1, Math.floor((x1 - X0) / S)), c = Math.max(0, Math.floor((z0 - Z0) / S)), d = Math.min(H - 1, Math.floor((z1 - Z0) / S)); for (let j = c; j <= d; j++) for (let i = a; i <= b; i++) fn(j * W + i, X0 + (i + 0.5) * S, Z0 + (j + 0.5) * S); };

  /* how far every spot is from the middle of the nearest street, and on which pavement it lies */
  Streets.edges.forEach((e) => {
    const n = town.indexOf(e), M = 4.2 + Math.max(0, e.front - 4);
    for (let i = 0; i < e.pts.length - 1; i++) {
      const [ax, az, nx, nz] = e.pts[i], [bx, bz] = e.pts[i + 1], ux = bx - ax, uz = bz - az, l = ux * ux + uz * uz || 1;
      around(Math.min(ax, bx) - M, Math.min(az, bz) - M, Math.max(ax, bx) + M, Math.max(az, bz) + M, (c, x, z) => {
        const t = Math.max(0, Math.min(1, ((x - ax) * ux + (z - az) * uz) / l)), dx = x - ax - ux * t, dz = z - az - uz * t, d = Math.hypot(dx, dz) - e.wide; if (d >= road[c]) return; road[c] = d;
        lane[c] = n < 0 ? 0 : 1 + n * 2 + (dx * nx + dz * nz > 0 ? 1 : 0); ok[c] = n >= 0 && d >= EDGE && d <= (e.bridge ? 2.95 : e.pave ? e.front - 0.2 - e.wide : ROAD.walk) ? 1 : 0;
      });
    }
  });
  for (const id in NODES) if (Streets.deg[id] > 2) { const [x, z] = NODES[id], r = 4.4 + 1.5 * Streets.wider(id); around(x - r, z - r, x + r, z + r, (c, a, b) => { if (Math.hypot(a - x, b - z) < r && road[c] >= EDGE) ok[c] = 1; }); }
  for (const e of Streets.walks) for (const p of e.pts) around(p[0] - e.foot, p[1] - e.foot, p[0] + e.foot, p[1] + e.foot, (c, x, z) => { if (road[c] >= EDGE && !ok[c] && Math.hypot(x - p[0], z - p[1]) < e.foot - 0.15 && onLand(x, z, 0.6)) { ok[c] = 1; if (road[c] > 4) lane[c] = 0; } });
  if (PIAZZA) around(PIAZZA.x - PIAZZA.r, PIAZZA.z - PIAZZA.r, PIAZZA.x + PIAZZA.r, PIAZZA.z + PIAZZA.r, (c, x, z) => { if (Math.hypot(x - PIAZZA.x, z - PIAZZA.z) < PIAZZA.r) ok[c] = 0; });
  /* roads on pillars: nobody walks through a ramp or a pillar, but under the bridge between them */
  for (const e of Streets.decks) { e.pts.forEach((p, i) => { const h = deckAt(e, i / (e.pts.length - 1) * e.len); if (h > 0.02 && h < 2.3) around(p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4, (c, x, z) => { if (Math.hypot(x - p[0], z - p[1]) < DECK.half + 0.5) ok[c] = 0; }); }); for (const q of deckPillars(e)) around(q.x - 1.2, q.z - 1.2, q.x + 1.2, q.z + 1.2, (c, x, z) => { if (Math.hypot(x - q.x, z - q.z) < 1) ok[c] = 0; }); }
  /* the open ground between each attraction and its street */
  for (const l of LANDMARKS) { const { x, z, nx, nz } = fenceOf(l).exit; for (let o = -1.3; o <= 1.3; o += 0.12) for (let d = 0.5; d < 6; d += 0.12) { const [a, b] = toWorld(l, x + nx * d - nz * o, z + nz * d + nx * o), c = cell(a, b); if (c < 0 || road[c] < EDGE) break; if (onLand(a, b, 2)) { ok[c] = 1; if (road[c] > 4) lane[c] = 0; } } }
  for (const l of LANDMARKS) for (let o = -6.5; o <= 6.5; o += 0.12) for (let d = 0.2; d < 10; d += 0.12) {
    const [x, z] = toWorld(l, l.gate[0] + l.q[0] * d + l.q[1] * o, l.gate[1] + l.q[1] * d + l.q[0] * o), c = cell(x, z); if (c < 0 || road[c] < EDGE) break; if (onLand(x, z, 2)) { ok[c] = 1; if (road[c] > 4) lane[c] = 0; }
  }
  for (const l of LANDMARKS) { const R = Math.hypot(l.w, l.d) / 2 + 0.6, c0 = Math.cos(l.ry), s0 = Math.sin(l.ry), P = PLOTS[l.id]; around(l.x - R, l.z - R, l.x + R, l.z + R, (c, x, z) => { const dx = x - l.x, dz = z - l.z; if (inPlot(P, c0 * dx - s0 * dz, s0 * dx + c0 * dz, -0.25)) { ok[c] = 0; yard[c] = 1; } }); }
  for (const [x, z, r] of CITY.theme.stands ? CITY.theme.stands() : []) around(x - r, z - r, x + r, z + r, (c, a, b) => { if (Math.hypot(a - x, b - z) < r) ok[c] = 0; });      // stairs of a footbridge
  for (let c = 0; c < N; c++) if (ok[c] && lane[c] && !town[(lane[c] - 1) >> 1].bridge && Math.abs(cx(c) - riverX(cz(c))) < RIVER_HALF + 0.5) ok[c] = 0;
  if (STREAM) for (let c = 0; c < N; c++) if (ok[c] && road[c] > ROAD.walk && inStream(cx(c), cz(c), 0.35)) ok[c] = 0;
  world.zebras.forEach((p, i) => around(p[0] - 4, p[1] - 4, p[0] + 4, p[1] + 4, (c, x, z) => { const dx = x - p[0], dz = z - p[1], across = Math.abs(dx * p[2] + dz * p[3]); const off = Math.abs(dx * p[3] - dz * p[2]); if (off < 0.6 && across < EDGE + 0.4 + (p.wide || 0)) ok[c] = 3; if (off < 1.1 && across < ROAD.kerb + (p.wide || 0) && road[c] < EDGE) zeb[c] = i + 1; }));
  /* take away whatever stands there between knee and head height */
  for (const m of world.solid) eachSlice(m.geometry, 0.34, 1.6, (A, n) => {
    let x0 = A[0], x1 = x0, z0 = A[2], z1 = z0; for (let i = 3; i < n * 3; i += 3) { if (A[i] < x0) x0 = A[i]; else if (A[i] > x1) x1 = A[i]; if (A[i + 2] < z0) z0 = A[i + 2]; else if (A[i + 2] > z1) z1 = A[i + 2]; }
    around(x0 - BODY, z0 - BODY, x1 + BODY, z1 + BODY, (c, x, z) => { if ((ok[c] || yard[c] === 1) && sliceDistance(A, n, x, z) < BODY) { ok[c] = 0; if (yard[c]) yard[c] = 2; } });   // yard: 1 = plot of an attraction, 2 = something from the town reaches in
  });
  const OFF = DIRS.map(([a, b]) => b * W + a);
  /* keep the one big network; leftover corners nobody can get to are not for walking */
  { const part = new Int32Array(N), todo = []; let n = 0, big = 0, most = 0; for (let s = 0; s < N; s++) { if (!ok[s] || part[s]) continue; part[s] = ++n; todo.push(s); let count = 0; while (todo.length) { const c = todo.pop(); count++; for (let i = 0; i < 4; i++) { const m = c + OFF[i]; if (ok[m] && !part[m]) { part[m] = n; todo.push(m); } } } if (count > most) { most = count; big = n; } } for (let c = 0; c < N; c++) if (part[c] !== big) ok[c] = 0; }
  for (let c = 0; c < N; c++) if (ok[c] === 1 && OFF.every((o) => ok[c + o])) ok[c] = 2;

  /* People come from the gates of the town. Each gate has a few favourite sets of pavements, so not everybody takes the same side. */
  const KINDS = 3, trees = {}, near = (x, z, R = 5) => { let best = -1, bd = R; around(x - R, z - R, x + R, z + R, (c, a, b) => { if (!ok[c] || ok[c] === 3) return; const d = Math.hypot(a - x, b - z) + (ok[c] === 1 ? 0.2 : 0); if (d < bd) { bd = d; best = c; } }); return best; };
  function tree(node, kind) {
    const key = node + kind; if (trees[key]) return trees[key];
    let s = 7; for (const ch of key) s = s * 31 + ch.charCodeAt(0) | 0; const R = rng(s), like = [10, ...town.flatMap(() => { const a = R() < 0.5; return kind ? [a ? 10 : 15, a ? 15 : 10] : [10, 10]; })], dist = new Int32Array(N).fill(1e9), prev = new Int32Array(N).fill(-1);
    const stop = node === 'parking' ? world.parking : world.stops.find((q) => q.node === node); let start; if (stop) start = near(...stop.stand, 3); else { const e = town.find((q) => q.a === node || q.b === node), p = e.a === node ? e.pts[0] : e.pts.at(-1), side = kind % 2 ? 1 : -1, [x, z] = NODES[node]; start = near(x + p[2] * 2.5 * side, z + p[3] * 2.5 * side, 8); }
    if (start >= 0) spread(start, dist, prev, (n, push) => { for (let i = 0; i < 8; i++) { const m = n + OFF[i], k = ok[m]; if (!k) continue; if (i > 3 && (!ok[n + OFF[DIRS[i][0] > 0 ? 0 : 1]] || !ok[n + OFF[DIRS[i][1] > 0 ? 2 : 3]])) continue; const c = k === 3 ? 24 : like[lane[m]] + (k === 1 ? 5 : 0); push(m, i > 3 ? Math.round(c * 1.41) : c); } });
    return (trees[key] = { start, prev, dist });
  }
  /* Is the straight line clear? Comfortable stretches stay comfortable. */
  const clear = (x0, z0, x1, z1, min = 1) => { const n = Math.ceil(Math.hypot(x1 - x0, z1 - z0) / 0.1); for (let i = 0; i <= n; i++) if (ok[cell(x0 + (x1 - x0) * i / n, z0 + (z1 - z0) * i / n)] < min) return false; return true; };
  const routes = {};
  /* Way from a gate of the town to any walkable spot, as [x, y, z] points; null when there is none. */
  function route(node, kind, x, z) {
    const goal = ok[cell(x, z)] ? cell(x, z) : near(x, z, 6), key = node + kind + '>' + goal; if (key in routes) return routes[key];
    const t = tree(node, kind); if (goal < 0 || t.start < 0 || t.dist[goal] > 1e8) return (routes[key] = null);
    const cells = []; for (let c = goal; c >= 0; c = t.prev[c]) cells.push(c); cells.reverse(); const out = [[cx(cells[0]), 0.12, cz(cells[0])]];
    for (let i = 0; i < cells.length - 1;) {
      let j = i + 1, min = 2; for (let q = i + 1; q < Math.min(cells.length, i + 46); q++) { min = Math.min(min, ok[cells[q]] || 2, ok[cells[i]]); if (clear(cx(cells[i]), cz(cells[i]), cx(cells[q]), cz(cells[q]), min)) j = q; else if (q - j > 8) break; }
      out.push([cx(cells[j]), 0.12, cz(cells[j])]); i = j;
    }
    return (routes[key] = out);
  }
  /* Everybody keeps a little to the right of that line, each by their own amount, wherever there is room. */
  function stroll(pts, wob) {
    const out = [pts[0]];
    for (let i = 1; i < pts.length; i++) {
      const a = out.at(-1), p = pts[i], n = pts[i + 1]; if (!n) { out.push(p); break; } const dx = n[0] - a[0], dz = n[2] - a[2], l = Math.hypot(dx, dz) || 1; let q = p;
      for (const k of [1, 0.6, 0.3]) { const x = p[0] - dz / l * wob * k, z = p[2] + dx / l * wob * k; if (clear(a[0], a[2], x, z) && clear(x, z, n[0], n[2])) { q = [x, p[1], z]; break; } }
      out.push(q);
    }
    return out;
  }

  /* ---------- the attractions ---------- */
  const sites = {};
  function site(l, s) { const key = l.id + s; return sites[key] || (sites[key] = makeSite(l, s)); }
  function makeSite(l, s) {
    const P = PLOTS[l.id], M = 1.5, hw = P.w / 2 + M, hd = P.d / 2 + M, nx = Math.ceil(2 * hw / S), nz = Math.ceil(2 * hd / S), step = l.climb || 0.32, knee = Math.max(0.42, step + 0.1), top = (l.tall || 1) + HEAD, spans = Array.from({ length: nx * nz }, () => [-1, 0.1]);
    const at = (x, z) => { const i = Math.floor((x + hw) / S), j = Math.floor((z + hd) / S); return i < 0 || j < 0 || i >= nx || j >= nz ? -1 : j * nx + i; }, px = (c) => (c % nx + 0.5) * S - hw, pz = (c) => (Math.floor(c / nx) + 0.5) * S - hd;
    /* 1. which heights of every little square are filled */
    const A1 = new Float64Array(48), A2 = new Float64Array(48);
    const trim = (from, n, to, k, h, sg) => { let m = 0; for (let i = 0; i < n; i++) { const a = i * 3, b = (i + 1) % n * 3, u = sg * (from[a + k] - h), v = sg * (from[b + k] - h); if (u >= 0) { to[m++] = from[a]; to[m++] = from[a + 1]; to[m++] = from[a + 2]; } if ((u < 0) !== (v < 0)) { const t = u / (u - v); for (let q = 0; q < 3; q++) to[m++] = from[a + q] + (from[b + q] - from[a + q]) * t; } } return m / 3; };
    const fill = (geo, wet) => eachSlice(geo, 0.05, top, (A, n, v) => {
      let x0 = A[0], x1 = x0, z0 = A[2], z1 = z0, y0 = A[1], y1 = y0; for (let i = 3; i < n * 3; i += 3) { const x = A[i], y = A[i + 1], z = A[i + 2]; if (x < x0) x0 = x; if (x > x1) x1 = x; if (z < z0) z0 = z; if (z > z1) z1 = z; if (y < y0) y0 = y; if (y > y1) y1 = y; }
      const water = wet && wet[v * 2] < 0, put = (c, lo, hi) => water ? spans[c].push(lo - 0.1, hi + 1.2) : spans[c].push(lo, hi), i0 = Math.max(0, Math.floor((x0 + hw) / S)), i1 = Math.min(nx - 1, Math.floor((x1 + hw) / S)), j0 = Math.max(0, Math.floor((z0 + hd) / S)), j1 = Math.min(nz - 1, Math.floor((z1 + hd) / S));
      if (i0 === i1 && j0 === j1) return put(j0 * nx + i0, y0, y1);
      /* the plane it lies in gives the height over every square, unless it stands upright */
      let ax = 0, ay = 0, az = 0; for (let a = 0; a < n; a++) { const p = a * 3, q = (a + 1) % n * 3; ax += (A[p + 1] - A[q + 1]) * (A[p + 2] + A[q + 2]); ay += (A[p + 2] - A[q + 2]) * (A[p] + A[q]); az += (A[p] - A[q]) * (A[p + 1] + A[q + 1]); }
      const flat = Math.abs(ay) > 0.03 * Math.hypot(ax, ay, az), gx = flat ? -ax / ay : 0, gz = flat ? -az / ay : 0, tilt = (Math.abs(gx) + Math.abs(gz)) * S / 2;
      for (let j = j0; j <= j1; j++) {
        const n1 = trim(A, n, A1, 2, j * S - hd, 1), n2 = n1 && trim(A1, n1, A2, 2, (j + 1) * S - hd, -1); if (!n2) continue; let u0 = 1e9, u1 = -1e9, lo = 1e9, hi = -1e9;
        for (let q = 0; q < n2 * 3; q += 3) { if (A2[q] < u0) u0 = A2[q]; if (A2[q] > u1) u1 = A2[q]; if (A2[q + 1] < lo) lo = A2[q + 1]; if (A2[q + 1] > hi) hi = A2[q + 1]; }
        for (let i = Math.max(i0, Math.floor((u0 + hw) / S)), e = Math.min(i1, Math.floor((u1 + hw) / S)); i <= e; i++) { if (!flat) { put(j * nx + i, lo, hi); continue; } const y = A[1] + gx * ((i + 0.5) * S - hw - A[0]) + gz * ((j + 0.5) * S - hd - A[2]); put(j * nx + i, Math.min(hi, Math.max(lo, y - tilt)), Math.max(lo, Math.min(hi, y + tilt))); }
      }
    });
    const g = view.model(l, s).geo, F = fenceOf(l), past = pastFence(l, BODY); fill(g, g.attributes.aFx.array);
    { const c = Math.cos(l.ry), q = Math.sin(l.ry), G = world.carpets[l.id].geometry.attributes.position.array, B = new Float32Array(G.length); for (let i = 0; i < G.length; i += 3) { const dx = G[i] - l.x, dz = G[i + 2] - l.z; B[i] = c * dx - q * dz; B[i + 1] = G[i + 1]; B[i + 2] = q * dx + c * dz; } fill({ attributes: { position: { array: B } } }); }
    /* 2. floors: the top of something, with room for a person above */
    const first = new Int32Array(nx * nz + 1), nodeC = [], nodeY = [], solid = spans.map((v) => { const p = []; for (let i = 0; i < v.length; i += 2) p.push([v[i], v[i + 1]]); p.sort((a, b) => a[0] - b[0]); const m = [p[0]]; for (const q of p) { const t = m.at(-1); if (q[0] <= t[1] + 0.12) t[1] = Math.max(t[1], q[1]); else m.push(q); } return m; });
    const NEAR = []; for (let a = -2; a <= 2; a++) for (let b = -2; b <= 2; b++) if (Math.hypot(a, b) * S < BODY + 0.08) NEAR.push([a, b]);
    for (let c = 0; c < solid.length; c++) {
      first[c] = nodeC.length; const i = c % nx, j = Math.floor(c / nx), x = px(c), z = pz(c); if (!past(x, z) || l.keep && l.keep(x, z)) continue; const w = cell(...toWorld(l, x, z)); if (yard[w] !== 1 && !ok[w]) continue;
      solid[c].forEach(([, y], k) => {
        const up = solid[c][k + 1]; if (y > top - HEAD || up && up[0] - y < HEAD) return;
        for (const [a, b] of NEAR) { const u = i + a, v = j + b; if (u < 0 || v < 0 || u >= nx || v >= nz) continue; for (const [lo, hi] of solid[v * nx + u]) if (hi > y + knee && lo < y + HEAD) return; }
        nodeC.push(c); nodeY.push(y);
      });
    }
    first[solid.length] = nodeC.length; const n = nodeC.length;
    /* 3. which floors can be reached from each other */
    const link = new Int32Array(n * 8).fill(-1), cosy = new Uint8Array(n);
    const on = (c, y, d) => { let best = -1; for (let m = first[c]; m < first[c + 1]; m++) if (Math.abs(nodeY[m] - y) <= d && (best < 0 || Math.abs(nodeY[m] - y) < Math.abs(nodeY[best] - y))) best = m; return best; };
    for (let m = 0; m < n; m++) { const c = nodeC[m], i = c % nx, j = Math.floor(c / nx); let all = 1; DIRS.forEach(([a, b], k) => { const u = i + a, v = j + b, t = u < 0 || v < 0 || u >= nx || v >= nz ? -1 : on(v * nx + u, nodeY[m], step); if (t < 0 || k > 3 && (link[m * 8 + (a > 0 ? 0 : 1)] < 0 || link[m * 8 + (b > 0 ? 2 : 3)] < 0)) { all = 0; return; } link[m * 8 + k] = t; }); cosy[m] = all; }
    const ways = (start) => { const t = { dist: new Int32Array(n).fill(1e9), prev: new Int32Array(n).fill(-1) }; if (start >= 0) spread(start, t.dist, t.prev, (m, push) => { for (let k = 0; k < 8; k++) { const q = link[m * 8 + k]; if (q < 0) continue; const dy = Math.abs(nodeY[q] - nodeY[m]); push(q, (k > 3 ? 14 : 10) + (cosy[q] ? 0 : 5) + Math.round(dy * 25) + (dy > 0.33 ? 60 : 0)); } }); return t; };
    const find = (x, z, y, d = 0.5, R = 1) => { let best = -1, bd = R; for (let a = -R; a <= R; a += S) for (let b = -R; b <= R; b += S) { const c = at(x + a, z + b); if (c < 0) continue; const m = on(c, y, d), e = Math.hypot(a, b); if (m >= 0 && e < bd) { bd = e; best = m; } } return best; };
    const gate = [l.gate[0] + l.q[0] * 0.3, l.gate[1] + l.q[1] * 0.3], from = ways(find(gate[0], gate[1], 0.12, 0.2, 1.2)), reached = (m) => m >= 0 && from.dist[m] < 1e8;
    /* 4. the way out: the exit gate, which has to join up with the town */
    const exits = []; for (const d of [0.9, 0.7, 1.05]) for (const o of [0, 0.25, -0.25]) if (!exits.length) { const x = F.exit.x + F.exit.nx * d - F.exit.nz * o, z = F.exit.z + F.exit.nz * d + F.exit.nx * o, c = at(x, z), m = c < 0 ? -1 : on(c, 0.12, 0.2), [wx, wz] = toWorld(l, x, z); if (reached(m) && ok[cell(wx, wz)] && route(ENTRANCES[0], 0, wx, wz)) exits.push(Object.assign({ x: wx, z: wz, node: m }, ways(m))); }
    /* Turns a chain of floors into points, straightened where the line stays on the same kind of ground. */
    const lead = (tree, m) => { const c = []; for (; m >= 0; m = tree.prev[m]) c.push(m); return c.reverse(); };
    function points(chain) {
      const see = (a, b, min, log) => { const ax = px(nodeC[a]), az = pz(nodeC[a]), bx = px(nodeC[b]), bz = pz(nodeC[b]), L = Math.hypot(bx - ax, bz - az), k = Math.ceil(L / 0.08); let m = a; for (let i = 1; i <= k; i++) { const x = ax + (bx - ax) * i / k, z = az + (bz - az) * i / k, c = at(x, z); if (c === nodeC[m]) continue; const q = on(c, nodeY[m], step); if (q < 0 || min && !cosy[q] || !log && Math.abs(nodeY[q] - nodeY[m]) > 0.33) return false; if (log) log(x, z, nodeY[m], nodeY[q], (bx - ax) / L, (bz - az) / L); m = q; } return m === b; };
      const out = [], put = (x, y, z) => { const [a, b] = toWorld(l, x, z); out.push([a, y + 0.01, b]); }; put(px(nodeC[chain[0]]), nodeY[chain[0]], pz(nodeC[chain[0]]));
      for (let i = 0; i < chain.length - 1;) {
        let j = i + 1, min = 1; for (let q = i + 1; q < Math.min(chain.length, i + 40); q++) { min = Math.min(min, cosy[chain[q]], cosy[chain[i]]); if (see(chain[i], chain[q], min)) j = q; else if (q - j > 6) break; }
        see(chain[i], chain[j], 0, (x, z, y0, y1, ux, uz) => { const dy = Math.abs(y1 - y0); if (dy < 0.03) return; const r = dy > 0.33 ? 0.16 : 0.06; put(x - ux * r, y0, z - uz * r); put(x + ux * r, y1, z + uz * r); });
        put(px(nodeC[chain[j]]), nodeY[chain[j]], pz(nodeC[chain[j]])); i = j;
      }
      return out;
    }
    /* 5. good places to stand and look. Where a wall is in the way, people use the door and come out at their seat. */
    const R = rng(11 + s), spots = [], door = l.door && find(...l.door, 0.2, 0.4, 0.8), add = (m, x, z, inner) => spots.push({ m, x, z, y: nodeY[m], inner });
    for (let i = 0; i < 700 && spots.length < 70; i++) { const [x, y, z] = l.spot(s, R), c = at(x, z); let m = c < 0 ? -1 : on(c, y, 0.6); if (m < 0) continue; if (reached(m)) add(m, x, z, false); else if (l.door && reached(door) && y > 0.5) add(m, x, z, true); }
    for (let i = 0; i < 900 && spots.length < 24; i++) { const m = Math.floor(R() * n); if (reached(m) && cosy[m] && nodeY[m] < 0.5 && from.dist[m] > 60 && inPlot(P, px(nodeC[m]), pz(nodeC[m]), 0.8)) add(m, px(nodeC[m]), pz(nodeC[m]), false); }
    const memo = {}, place = (q) => { const [a, b] = toWorld(l, q.x, q.z); return [a, q.y + 0.01, b]; };
    return {
      spots, exits, ok: spots.length > 0 && exits.length > 0, debug: { nx, nz, hw, hd, first, nodeY, from }, place, world: (q) => toWorld(l, q.x, q.z),
      /* from the head of the queue to a spot, and from a spot to one of the exits; [.., .., .., 1] = step inside here */
      enter(q) { const i = spots.indexOf(q); return memo['in' + i] || (memo['in' + i] = [...this.walk(from, q.inner ? door : q.m, q.inner), place(q)]); },
      leave(q, e) { const i = spots.indexOf(q) + 'x' + e; return memo[i] || (memo[i] = [...(q.inner ? [[...place(q), 1]] : [place(q)]), ...this.walk(exits[e], q.inner ? door : q.m, false).reverse()]); },
      walk(tree, m, hide) { const p = points(lead(tree, m)).map((v) => v.slice()); if (hide) p.at(-1)[3] = 1; return p; }
    };
  }
  return { tree, grid: { S, X0, Z0, W, H, ok, lane }, route, stroll, site, kinds: KINDS, near, road: (x, z) => { const c = cell(x, z); return c < 0 ? 99 : road[c]; }, zebra: (x, z) => { const c = cell(x, z); return c < 0 ? 0 : zeb[c]; }, stand: (x, z) => { const c = cell(x, z); return c >= 0 && (ok[c] === 1 || ok[c] === 2); } };
}
