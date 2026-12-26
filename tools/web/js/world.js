/* The town itself: ground, river, curved streets, houses and trees, in the style of CITY.theme.
   The countryside around it is in land.js. */

function buildWorld(scene) {
  const T = CITY.theme, plan = CITY.plan(), R = rng(77), PI2 = Math.PI * 2, town = Streets.edges.filter((e) => !e.outer);
  const inRiver = (x, z, pad = 0.9) => Math.abs(x - riverX(z)) < RIVER_HALF + pad || inStream(x, z, pad);

  /* ---- what is already taken: a fine raster, so curved and turned things can be packed closely ---- */
  window.folk = [];
  const area = MAP.a * MAP.b / 5148, G = { s: 0.5, x: Math.floor(MAP.x - MAP.a - 8), z: Math.floor(-MAP.b - 8), w: Math.ceil(MAP.a * 4 + 34), h: Math.ceil(MAP.b * 4 + 32) }, used = new Uint8Array(G.w * G.h);
  const cell = (x, z) => { const i = Math.round((x - G.x) / G.s), j = Math.round((z - G.z) / G.s); return i < 0 || j < 0 || i >= G.w || j >= G.h ? -1 : j * G.w + i; }, mark = (x, z) => { const c = cell(x, z); if (c >= 0) used[c] = 1; };
  const markDisc = (x, z, r) => { for (let a = -r; a <= r; a += G.s) for (let b = -r; b <= r; b += G.s) if (a * a + b * b <= r * r) mark(x + a, z + b); };
  const overBox = (x, z, w, d, ry, fn) => { const c = Math.cos(ry), s = Math.sin(ry), nx = Math.ceil(w / 0.45), nz = Math.ceil(d / 0.45); for (let i = 0; i <= nx; i++) for (let j = 0; j <= nz; j++) { const a = (i / nx - 0.5) * w, b = (j / nz - 0.5) * d; if (fn(x + c * a + s * b, z - s * a + c * b)) return true; } return false; };
  const markBox = (x, z, w, d, ry) => overBox(x, z, w, d, ry, (a, b) => { mark(a, b); });
  const free = (x, z, w, d, ry = 0) => !overBox(x, z, w, d, ry, (a, b) => !onLand(a, b, 2.4) || inRiver(a, b) || used[cell(a, b)]);
  for (const l of LANDMARKS) {
    markBox(l.x, l.z, l.w + 1, l.d + 1, l.ry); const [gx, gz] = toWorld(l, l.gate[0] + l.q[0] * 3, l.gate[1] + l.q[1] * 3); markBox(gx, gz, 7, 7, l.ry);
  }
  for (const l of LANDMARKS) if (l.hill) markBox(...toWorld(l, 0, -l.d / 2 - 5), l.w + 4, 12, l.ry);
  for (const l of LANDMARKS) if (l.mount) markBox(...toWorld(l, 0, l.mount.foot - 24), l.mount.half * 2 - 6, 50, l.ry);
  for (const t of TRANSIT[CITY.id] || []) if (t.line) { const q = t.line; markBox(q.x - 0.5, 0, 8.5, MAP.b * 2 + 8, 0); q.cross = []; for (const e of Streets.edges) for (let i = 1; i < e.pts.length; i++) { const [a, b] = [e.pts[i - 1], e.pts[i]]; if ((a[0] - q.x) * (b[0] - q.x) < 0) q.cross.push(a[1] + (b[1] - a[1]) * (q.x - a[0]) / (b[0] - a[0])); } q.cross.sort((a, b) => a - b); }
  for (const t of TRANSIT[CITY.id] || []) if (t.back) markBox(...toWorld(t, 0, t.back.foot - 20), 27, 42, t.ry);
  for (const t of TRANSIT[CITY.id] || []) markBox(...toWorld(t, t.box[0], t.box[1]), t.box[2] + 1, t.box[3] + 1, t.ry);
  for (const t of TRANSIT[CITY.id] || []) if (t.field) markBox(...toWorld(t, t.field[0], t.field[1]), t.field[2], t.field[3], t.ry);   // an airfield inside the town
  for (const e of Streets.edges) for (const p of e.pts) markDisc(p[0], p[1], e.front - 0.55);
  for (const e of Streets.decks) for (const p of e.pts) markDisc(p[0], p[1], DECK.half + 1.7);
  for (const e of Streets.walks) for (const p of e.pts) markDisc(p[0], p[1], e.foot - 0.55);
  const via = plan.viaduct ? viaductLine(plan.viaduct) : null; if (via) viaductRoom(via, markDisc);
  for (const [x, z, r] of T.stands ? T.stands() : []) markDisc(x, z, r + 0.7);
  if (PIAZZA) markDisc(PIAZZA.x, PIAZZA.z, PIAZZA.r); for (const r of RINGS) markDisc(r.x, r.z, r.r);
  /* Things on the camera side of an attraction would hide it. */
  const veils = (x, z, reach) => LANDMARKS.some((l) => { const c = Math.cos(l.ry), s = Math.sin(l.ry); for (let t = 0; t <= reach; t += 1) { const dx = x - 0.707 * t - l.x, dz = z - 0.707 * t - l.z; if (Math.abs(c * dx - s * dz) < l.w / 2 && Math.abs(s * dx + c * dz) < l.d / 2) return true; } return false; });

  /* ---- ground ---- */
  const g = new Kit(5); g.ao = false; g.jitter = 0;
  const meet = (d) => { let z = 0; while (edgeOf(riverX(z + d * 0.2), z + d * 0.2) < 1) z += d * 0.2; return z; }, zN = meet(-1), zS = meet(1), zs = Array.from({ length: 37 }, (_, i) => zN + (zS - zN) * i / 36);
  const bankE = zs.map((z) => [riverX(z) + RIVER_HALF, z]), bankW = zs.map((z) => [riverX(z) - RIVER_HALF, z]), rim0 = Array.from({ length: RIM }, (_, i) => rimPoint(i));
  const isE = (p) => p[0] > (p[1] > 0 ? bankE.at(-1) : bankE[0])[0] + 1.4, isW = (p) => p[0] < (p[1] > 0 ? bankW.at(-1) : bankW[0])[0] - 1.4;
  /* both outlines run with growing angle: east = from north round to south, west = from south round to north */
  const turn = rim0.findIndex((p) => p[1] < 0 && isE(p)), order = [...rim0.slice(turn), ...rim0.slice(0, turn)];
  for (const poly of [[...order.filter(isE), ...bankE.slice().reverse()], [...order.filter(isW), ...bankW]]) g.slab(poly, 0, 0, T.grass);
  /* Downtown is paved from wall to wall, so no scraps of lawn are left between the streets; the park and the trees have green of their own. */
  const paved = T.calm && !T.verge; if (paved) {
    const wide = (z, s) => { const m = 0.93 + 0.012 * Math.sin(z * 0.31 + s) + 0.008 * Math.sin(z * 0.83 + s * 2), q = 1 - (Math.abs(z) / (MAP.b * m)) ** MAP.p; return q > 0 ? MAP.x + s * MAP.a * m * q ** (1 / MAP.p) : null; };
    for (const s of [1, -1]) for (let z = -MAP.b; z < MAP.b; z += 1) { const A = wide(z, s), B = wide(z + 1, s), a = riverX(z) + s * RIVER_HALF, b = riverX(z + 1) + s * RIVER_HALF; if (A !== null && B !== null && (A - a) * s > 0 && (B - b) * s > 0) g.quad([a, 0.012, z], [A, 0.012, z], [B, 0.012, z + 1], [b, 0.012, z + 1], T.pave); }
    if (plan.park && !T.park) { const [px, pz] = plan.park, p = []; for (let i = 0; i < 22; i++) { const a = i / 22 * PI2, q = 1 + 0.07 * Math.sin(i * 2.3); let x = px + Math.cos(a) * 11.5 * q; const z = pz + Math.sin(a) * 9.2 * q; while (inRiver(x, z, 0.8)) x += px > riverX(z) ? 0.2 : -0.2; p.push([x, z]); } g.slab(p, 0.022, 0, T.grass); }
  }
  if (T.gravel) T.gravel(g, bankE, bankW); else { g.jitter = 0.03; for (const bank of [bankE, bankW]) for (let i = 0; i < bank.length - 1; i++) { const n = STREAM ? 12 : 1, at = (q) => [0, 1].map((j) => bank[i][j] + (bank[i + 1][j] - bank[i][j]) * q / n); for (let q = 0; q < n; q++) { const A = at(q), B = at(q + 1); if (inStream((A[0] + B[0]) / 2, (A[1] + B[1]) / 2)) continue; g.quad([A[0], 0, A[1]], [B[0], 0, B[1]], [B[0], -2.4, B[1]], [A[0], -2.4, A[1]], T.bank); } } }
  g.jitter = 0;
  const blob = (x, z, r, y, color, n = 9, flat = 0.8) => { const p = [], a0 = R() * 6; for (let j = 0; j < n; j++) { const a = a0 + j / n * PI2, q = r * (0.76 + R() * 0.44); p.push([x + Math.cos(a) * q, z + Math.sin(a) * q * flat]); } if (p.every(([a, b]) => onLand(a, b, 0.5) && !inRiver(a, b, 0.45)) && !T.calm) g.slab(p, y, 0, color); };   // calm = no loose patches (the dice are thrown all the same, so everything else keeps its place)
  /* Layered soft meadow patches across the town so green spaces feel lush and cohesive with the hills. */
  for (let i = 0; i < 230 * area; i++) {
    const c = T.blobs[i % T.blobs.length], y = 0.006 + (i % 3) * 0.004;
    blob(MAP.x + (R() - 0.5) * (MAP.a * 2 - 2), (R() - 0.5) * (MAP.b * 2 - 2), 2.2 + R() * 6.5, y, c, 10, 0.65 + R() * 0.4);
  }

  /* Paving spreads from the streets and thins out towards the edge of town, so the blocks have no straight sides. */
  const reach = (x, z, dx, dz, max) => { let d = 1; while (d < max && onLand(x + dx * d, z + dz * d, 1.8) && !inRiver(x + dx * d, z + dz * d, 0.35)) d += 0.25; return Math.min(d, max); };
  const ribbon = (pts, a, b, y, color) => { for (let i = 0; i < pts.length - 1; i++) { const P = pts[i], Q = pts[i + 1], f = (p, o) => [p[0] + p[2] * o, y, p[1] + p[3] * o], at = (o, j) => typeof o === 'function' ? o(j) : o; g.quad(f(P, at(a, i)), f(Q, at(a, i + 1)), f(Q, at(b, i + 1)), f(P, at(b, i)), color); } };
  town.forEach((e, n) => {
    if (!e.pave) return; const wob = (i, s) => T.verge || e.pave * (0.86 + 0.18 * Math.sin(i * 0.42 + n * 2 + s) + 0.08 * Math.sin(i * 1.3 + s * 3)), lim = [1, -1].map((s) => e.pts.map((p, i) => s * reach(p[0], p[1], p[2] * s, p[3] * s, wob(i, s))));
    e.lim = lim; ribbon(e.pts, (i) => lim[1][i], (i) => lim[0][i], 0.03, T.pave);
  });
  for (const c of RINGS) g.slab(arcPts(c.x, c.z, c.r - 2.6, c.r - 2.6, 0, PI2, 40).slice(0, -1), 0.034, 0, T.pave);
  for (const l of LANDMARKS) { const P = PLOTS[l.id], big = { w: P.w + 4, d: P.d + 4, rf: P.rf + 2, rb: P.rb + 2 }; if (!l.inRing) g.slab(plotOutline(big).map(([x, z]) => toWorld(l, x, z)).map(([x, z]) => { while (inRiver(x, z, 0.3)) x += x > riverX(z) ? 0.2 : -0.2; return [x, z]; }), 0.034, 0, T.pave); }
  /* a square of small setts around each sight; the rest of the paving stays plain (lines along the streets looked like stray shadows) */
  if (T.calm) {
    for (const l of LANDMARKS) {
      const P = PLOTS[l.id], out = (m) => plotOutline({ w: P.w + m, d: P.d + m, rf: P.rf + m / 2, rb: P.rb + m / 2 }).map(([x, z]) => toWorld(l, x, z)).map(([x, z]) => { while (inRiver(x, z, 0.3)) x += x > riverX(z) ? 0.2 : -0.2; return [x, z]; });
      if (l.inRing) { const c = RINGS[0]; g.slab(arcPts(c.x, c.z, c.r - 2.9, c.r - 2.9, 0, PI2, 40).slice(0, -1), 0.05, 0, T.calm.trim); g.slab(arcPts(c.x, c.z, c.r - 3.2, c.r - 3.2, 0, PI2, 40).slice(0, -1), 0.058, 0, T.calm.square); }
      else { g.slab(out(3.4), 0.05, 0, T.calm.trim); g.slab(out(2.7), 0.058, 0, T.calm.square); }
    }
  }
  /* the corner between a bridge and its street is paved as well */
  for (const e of town) if (e.bridge) for (const [p, s] of [[e.pts[0], 1], [e.pts.at(-1), -1]]) { const side = Math.sign(p[0] - riverX(p[1])), P = []; for (let i = 0; i < 18; i++) { const a = i / 18 * PI2; let x = p[0] + side * 1.5 + Math.cos(a) * (T.verge ? 4.9 : 6.6), z = p[1] + Math.sin(a) * (T.verge ? 4.9 : 6.6); const lim = riverX(z) + side * (RIVER_HALF + 0.3); if ((x - lim) * side < 0) x = lim; P.push([x, z]); } g.slab(P, 0.032, 0, T.pave); }
  /* loose flagstones, worn travertine patches, and soft stone breakup in the paving */
  for (const e of town) if (e.pave > 5) for (const p of e.pts) for (const s of [1, -1]) {
    if (R() < 0.32) continue;
    const o = s * (3.4 + R() * (e.pave - 4.0));
    blob(p[0] + p[2] * o, p[1] + p[3] * o, 0.45 + R() * 1.05, 0.038 + R() * 0.01, T.stones[Math.floor(R() * T.stones.length)], 6, 0.65 + R() * 0.3);
  }
  /* subtle paving-edge stone scatter so the town perimeter feathers gently into the Tuscan grass */
  for (const e of town) if (e.pave >= 8 && !e.ring) for (let i = 2; i < e.pts.length - 2; i += 4) for (const s of [1, -1]) {
    if (R() < 0.45) continue;
    const p = e.pts[i], d = e.pave + 0.6 + R() * 1.4, x = p[0] + p[2] * d * s, z = p[1] + p[3] * d * s;
    if (onLand(x, z, 1.4) && !inRiver(x, z, 1.2) && edgeOf(x, z) > 0.85) blob(x, z, 0.6 + R() * 0.9, 0.022, T.blobs[Math.floor(R() * T.blobs.length)], 7, 0.75);
  }

  /* ---- streets: all pavements first, then all carriageways slightly higher, so crossings join up by themselves ---- */
  const cross = Object.keys(NODES).filter((n) => Streets.deg[n] > 2);
  /* Where streets meet at a wide angle, a straight-edged corner closes the gap on the outside; everywhere else their edges simply run into each other. */
  const arms = {}; for (const e of town) for (const [n, P, Q] of [[e.a, e.pts[0], e.pts[1]], [e.b, e.pts.at(-1), e.pts.at(-2)]]) { const s = (Q[0] - P[0]) * P[3] - (Q[1] - P[1]) * P[2] > 0 ? 1 : -1; (arms[n] = arms[n] || []).push(Math.atan2(-P[2] * s, P[3] * s)); }
  const joins = Object.keys(NODES).filter((n) => (arms[n] || []).length > 1);   // also where a street meets its bridge at an angle
  const corners = (w, y, color) => { for (const n of joins) { const [x, z] = NODES[n], A = arms[n].slice().sort((a, b) => a - b), at = (a, r) => [x + Math.cos(a) * r, z + Math.sin(a) * r]; A.forEach((a, i) => { const b = i + 1 < A.length ? A[i + 1] : A[0] + PI2, over = b - a - Math.PI; if (over < 0.0005) return; const c = T.round ? Array.from({ length: 9 }, (_, q) => at(a + Math.PI / 2 + over * (q + 1) / 10, w)) : over < 1.75 ? [at((a + b) / 2, w / Math.cos(over / 2))] : []; g.slab([at((a + b) / 2 + Math.PI, 0.15), at(a + Math.PI / 2 - 0.06, w), at(a + Math.PI / 2, w), ...c, at(b - Math.PI / 2, w), at(b - Math.PI / 2 + 0.06, w)], y, 0, color); }); } };
  /* `round`: the kerb turns the corner in a curve, this many metres wide; more where a street only bends */
  const lines = {}; for (const e of town) for (const [n, L] of [[e.a, e.pts], [e.b, e.pts.slice().reverse()]]) { const s = (L[1][0] - L[0][0]) * L[0][3] - (L[1][1] - L[0][1]) * L[0][2] > 0 ? 1 : -1; (lines[n] = lines[n] || []).push([Math.atan2(-L[0][2] * s, L[0][3] * s), L]); }
  const foot = (L, x, z) => { let best = null; for (let i = 0; i < L.length - 1; i++) { const [ax, az] = L[i], ux = L[i + 1][0] - ax, uz = L[i + 1][1] - az, t = Math.max(0, Math.min(1, ((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz || 1))), px = ax + ux * t, pz = az + uz * t, d = Math.hypot(x - px, z - pz); if (!best || d < best.d) best = { d, nx: (x - px) / (d || 1), nz: (z - pz) / (d || 1), px, pz }; } return best; };
  /* The arc touches the edges of both streets where they really run: they may bend away from the corner, as at a roundabout. */
  const curves = (w, y, color) => { if (T.round) for (const n of joins) { const [x, z] = NODES[n], A = lines[n].slice().sort((a, b) => a[0] - b[0]); A.forEach(([a, La], i) => { const [b0, Lb] = A[(i + 1) % A.length], b = i + 1 < A.length ? b0 : b0 + PI2, h = (b - a) / 2; if (h < 0.3 || h > 1.5) return;
    const r = Math.min((A.length > 2 ? T.round : T.round + 1.6), 3.6 * Math.tan(h)) + ROAD.lane - w; if (r < 0.2) return; const m = (a + b) / 2, D = (w + r) / Math.sin(h); let cx = x + Math.cos(m) * D, cz = z + Math.sin(m) * D, p, q;
    for (let k = 0; k < 30; k++) { p = foot(La, cx, cz); q = foot(Lb, cx, cz); const e = w + r - p.d, f = w + r - q.d, det = p.nx * q.nz - p.nz * q.nx; if (Math.abs(det) < 0.05) break; cx += (e * q.nz - f * p.nz) / det * 0.7; cz += (f * p.nx - e * q.nx) / det * 0.7; }
    if (Math.abs(p.d - w - r) > 0.02 || Math.abs(q.d - w - r) > 0.02) return; const u = Math.atan2(-p.nz, -p.nx); let v = Math.atan2(-q.nz, -q.nx) - u; v = Math.atan2(Math.sin(v), Math.cos(v));
    const P = [[p.px, p.pz]]; for (let k = 0; k <= 8; k++) P.push([cx + Math.cos(u + v * k / 8) * r, cz + Math.sin(u + v * k / 8) * r]); P.push([q.px, q.pz]); if (Math.hypot(p.px - q.px, p.pz - q.pz) > 0.1) P.push([x, z]);
    for (let k = 0; k < P.length; k++) { const c = [x + Math.cos(m) * w * 0.6, z + Math.sin(m) * w * 0.6], s = P[k], t = P[(k + 1) % P.length], o = (s[0] - c[0]) * (t[1] - c[1]) - (s[1] - c[1]) * (t[0] - c[0]); if (Math.abs(o) > 1e-4) g.slab(o > 0 ? [c, s, t] : [c, t, s], y, 0, color); } }); } };
  /* the edges run evenly beside the middle: made a little uneven, they looked like a mistake */
  const strip_ = (e, w, y, c) => ribbon(e.pts, () => -w - e.wide, () => w + e.wide, y, c);
  for (const e of town) { strip_(e, ROAD.walk, 0.1, T.walk); for (const s of [-1, 1]) for (let i = 0; i < e.pts.length - 1; i++) { const P = e.pts[i], Q = e.pts[i + 1], w = s * (ROAD.walk + e.wide); g.quad([P[0] + P[2] * w, 0.1, P[1] + P[3] * w], [Q[0] + Q[2] * w, 0.1, Q[1] + Q[3] * w], [Q[0] + Q[2] * w, 0, Q[1] + Q[3] * w], [P[0] + P[2] * w, 0, P[1] + P[3] * w], T.kerb); } }
  corners(ROAD.walk, 0.1, T.walk); curves(ROAD.walk, 0.1, T.walk); for (const e of town) strip_(e, ROAD.kerb, 0.112, T.kerb); corners(ROAD.kerb, 0.112, T.kerb); curves(ROAD.kerb, 0.112, T.kerb);
  for (const e of town) strip_(e, ROAD.lane, 0.124, T.tar); corners(ROAD.lane, 0.124, T.tar); curves(ROAD.lane, 0.124, T.tar);
  const onStreet = (p, t, o, len, wid, y, color) => { const dx = p[3], dz = -p[2], x = p[0] + p[2] * o, z = p[1] + p[3] * o, a = len / 2, b = wid / 2; g.quad([x - dx * a - p[2] * b, y, z - dz * a - p[3] * b], [x + dx * a - p[2] * b, y, z + dz * a - p[3] * b], [x + dx * a + p[2] * b, y, z + dz * a + p[3] * b], [x - dx * a + p[2] * b, y, z - dz * a + p[3] * b], color); };
  const zebras = [], zebra = (p, arm) => { zebras.push(p); if (arm) p.arm = arm; for (let i = 0; i < 5; i++) onStreet(p, 0, -1.5 + i * 0.75, 1.15, 0.4, 0.14, '#fffaf0'); };
  for (const e of town) {
    const n = e.pts.length, A = Streets.deg[e.a] > 2, B = Streets.deg[e.b] > 2, step = e.len / (n - 1), gap = (i) => Math.min(A ? i * step : 99, B ? (n - 1 - i) * step : 99);
    e.pts.forEach((p, i) => {
      if (gap(i) < 4.4) return; if (!e.ring && i % 2 && !T.round) onStreet(p, 0, 0, 1.05, 0.13, 0.138, '#fff3d6');
      /* a few darker setts and lighter slabs so long stretches are not one flat colour */
      if (R() < 0.45) onStreet(p, 0, (R() - 0.5) * 3, 0.55 + R() * 0.7, 0.35 + R() * 0.45, 0.13, T.setts[R() < 0.5 ? 0 : 1]); if (!e.bridge) for (const s of [-1, 1]) if (R() < 0.4) onStreet(p, 0, s * 2.55, 0.65 + R() * 0.3, 0.75, 0.106, T.slabs[R() < 0.5 ? 0 : 1]);
    });
    if (e.ring) continue; [e.cross[0], e.cross[1] && e.len - e.cross[1]].forEach((at, end) => { if (at) { const p = Streets.cut(e.pts, at, 0.01)[0]; p.wide = e.wide; zebra(p, [e, end]); } });
  }
  /* where a street for people crosses a wide one, or an alley for cars, there is a crossing as well */
  for (const n in NODES) if (Streets.deg[n] === 2 && Streets.meet[n] > 2) { const e = town.find((q) => q.b === n && (q.main || q.alley)); if (e) { const p = e.pts.at(-1).slice(); p.wide = e.wide; zebra(p); } }
  for (const l of LANDMARKS) { const e = town.find((q) => q.b === l.road); if (e && Streets.deg[l.road] < 3) zebra(e.pts.at(-1)); }
  const parkRoom = () => { if (T.parkCells) for (const [x, z] of T.parkCells(...plan.park)) markDisc(x, z, 1.3); else markDisc(...plan.park, T.parkR || 9.5); };
  if (plan.park) parkRoom();   // no car park in the pond
  const parking = placeParking(free, markBox, veils, zebras), ground = g.mesh({ cast: false }); if (parking) ground.geometry = cutHoles(ground.geometry, parking.grid.cut); if (STREAM) ground.geometry = cutHoles(ground.geometry, streamPlan().cells, 0.09); scene.add(ground);

  /* ---- river: long strips along the current, with loose ripples instead of tiles ---- */
  const w = new Kit(9); w.ao = false; w.glow = 0.18; w.jitter = 0;
  const W = T.water || ['#2dabdc', '#33b6e6', C.water, C.waterLight, '#c8f1fc'], strip = [W[0], W[1], W[2], W[2], W[1], W[0]], zr = []; for (let z = -310; z <= 310; z += Math.abs(z) < 72 ? 1.5 : 4) zr.push(z);
  for (let i = 0; i < zr.length - 1; i++) for (let j = 0; j < 6; j++) { const f = (q) => (q / 3 - 1) * RIVER_HALF, a = zr[i], b = zr[i + 1]; w.quad([riverX(a) + f(j), WATER_Y, a], [riverX(b) + f(j), WATER_Y, b], [riverX(b) + f(j + 1), WATER_Y, b], [riverX(a) + f(j + 1), WATER_Y, a], STREAM && j > 3 && Math.abs((a + b) / 2 - STREAM.at(-1)[1]) < STREAM.at(-1)[2] + (j === 4 ? 1.6 : 0) ? W[2] : strip[j], () => -0.05); }
  if (!T.rapids) for (let i = 0; i < 260; i++) { const z = (R() - 0.5) * (i < 120 ? 128 : 340), o = (R() - 0.5) * RIVER_HALF * 1.65, l = 0.5 + R() * 0.9, h = 0.07 + R() * 0.09, P = (q, s) => [riverX(z + q) + o + s, WATER_Y + 0.12, z + q]; w.quad(P(-l, 0), P(0, h), P(l, 0), P(0, -h), i % 3 ? W[3] : W[4], () => -0.05); }
  if (T.rapids) T.rapids(w, W);
  if (STREAM) buildStream(w, W, R);
  scene.add(w.mesh({ cast: false }));

  /* ---- city ---- */
  const k = new Kit(21), len = RIVER_HALF * 2 + 2.8, open = RIVER_HALF * 2 + 0.5;   // railings leave the corners open for the quay pavements
  const nearBridge = (x, z) => BRIDGES.some((b) => { const dx = x - b.x, dz = z - b.z; return Math.abs(Math.sin(b.ry) * dx + Math.cos(b.ry) * dz) < 3.6 && Math.hypot(dx, dz) < RIVER_HALF + 4.4; });
  /* where the river has a level of its own, its walls and bridges are made by tools/waterside.py */
  const flat = CITY.plan().river.level != null;
  if (!T.gravel && !flat) for (const [bank, d] of [[bankE, 0.06], [bankW, -0.06]]) for (let i = 0; i < bank.length - 1; i++) for (let q = 0; q < 2; q++) { const za = bank[i][1] + (bank[i + 1][1] - bank[i][1]) * q / 2, zb = bank[i][1] + (bank[i + 1][1] - bank[i][1]) * (q + 1) / 2, t = (z) => bank[i][0] + (bank[i + 1][0] - bank[i][0]) * (z - bank[i][1]) / (bank[i + 1][1] - bank[i][1]) + d; if (nearBridge(t(za), za) || nearBridge(t(zb), zb) || inStream(t(za), za, 0.4) || inStream(t(zb), zb, 0.4)) continue; rim(k, [[t(za), za], [t(zb), zb]], 0, 0.5, 0.45, T.wall); }
  BRIDGES.forEach((b, n) => k.at(b.x, 0, b.z, b.ry, () => {
    if (flat) return T.bridge(k, n, open); k.box(0, -0.42, 0, len, 0.48, 6.8, T.wall); const spans = len > 14 ? 4 : 3, sp = len / spans;
    for (const d of [-1, 1]) { for (let i = 0; i < spans; i++) k.arch((i - (spans - 1) / 2) * sp, -2.3, d * 3.2, sp, 2, 0.5, sp * 0.68, 1.75, T.bank); if (T.rail) T.rail(k, d, open); else k.rail(-open / 2, d * 3.2, open / 2, d * 3.2, 0.06, 0.5, C.marble, { gap: 0.6 }); } T.bridge(k, n, open);
  }));
  /* city gates where visitors and traffic arrive, each turned to face its street */
  const otherStreet = (e, x, z) => town.some((q) => q !== e && q.pts.some((s) => Math.hypot(s[0] - x, s[1] - z) < 4.6));      // where two streets leave through one gate, a tower would stand on the other
  for (const id in NODES) if (id.startsWith('gate')) {
    const e = town.find((q) => q.a === id || q.b === id), p = e.a === id ? e.pts[0] : e.pts.at(-1); markDisc(p[0], p[1], 7.4); if (Math.abs(p[0] - riverX(p[1])) * Math.cos(riverTilt(p[1])) > RIVER_HALF + 8.5 && ![-5.5, 5.5].some((d) => otherStreet(e, p[0] + p[2] * d, p[1] + p[3] * d))) k.at(p[0], 0, p[1], Math.atan2(p[3], -p[2]), () => T.gate(k)); /* none on a quay: half of it would stand in the river */
  }
  /* a round garden with a fountain in the middle of the roundabout */
  if (PIAZZA) k.at(PIAZZA.x, 0, PIAZZA.z, 0, () => {
    k.cyl(0, 0, 0, 3.75, 3.85, 0.3, 20, T.wall); k.cyl(0, 0.05, 0, 3.5, 3.5, 0.32, 20, C.grass); k.cyl(0, 0.3, 0, 2, 2.1, 0.5, 14, T.bank); pool(k, 0, 0, 1.8, 1.8, 0, PI2, 0.83, 14, 2); rim(k, arcPts(0, 0, 1.95, 1.95, 0, PI2, 14), 0.5, 0.45, 0.26, C.marble);
    T.centre(k); k.wave(0.02, () => ringDo(22, 2.8, 2.8, (x, z, r, i) => bloom(k, x, 0.58, z, 0.28, (T.flowers || [C.pink, C.white, C.gold, '#ff4f88'])[i % 4])));
  });
  if (plan.built) for (let i = 0; i < 11; i++) R();      // houses stand there instead (dress() of the theme); the rest of the town keeps its place
  /* a park with a pond and a pavilion; a city can have one of its own (`park` of the theme, js/park.js). It throws the dice as often as the common one, so everything after it keeps its place. */
  else if (plan.park && T.park) { const dice = k.rand; parkRoom(); for (let i = 0; i < 11; i++) R(); k.rand = rng(66); const g = k.glows.length; T.park(k, ...plan.park); k.parkGlows = k.glows.slice(g); k.rand = dice; }
  else if (plan.park) {
    const [px, pz] = plan.park; markDisc(px, pz, 9.5); pool(k, px, pz, 6, 4, 0, PI2, 0.22, 18, 5); rim(k, arcPts(px, pz, 6.2, 4.2, 0, PI2, 18), 0, 0.34, 0.6, T.wall);
    k.at(px, 0, pz, 0, () => { k.cyl(0, 0, 0, 1.6, 1.8, 0.45, 8, C.grassDark); T.pavilion(k); });
    for (let i = 0; i < 11; i++) { const a = i / 11 * PI2 + 0.2, q = i % 2 ? 1 : 1.12; T.parkTree(k, px + Math.cos(a) * 9 * q, pz + Math.sin(a) * 6.8 * q, i, 0.85 + R() * 0.3); }
    for (const a of [0.9, 2.2, 3.9]) k.bench(px + Math.cos(a) * 7.4, pz + Math.sin(a) * 5.4, Math.atan2(-Math.cos(a), -Math.sin(a)), 0);
  }
  if (STREAM) streamBanks(k, T);
  const dressFrom = k.pos.length; if (T.dress) T.dress(k, { free, markDisc, markBox, R, veils });

  /* Keep room for food carts by the queues and cafe tables along the streets. */
  const carts = [], cafes = [], homes = [], extraKits = [], transit = []; let houses = 0;
  for (const l of LANDMARKS) for (const o of [4.2, -4.2, 5.6, -5.6, 7, -7]) { if (Math.abs(o + l.exit) < 2.3) continue; /* not in front of the exit */ const [x, z] = toWorld(l, l.gate[0] + l.q[0] * 2.4 + l.q[1] * o, l.gate[1] + l.q[1] * 2.4 + l.q[0] * o); if (Streets.nearest(x, z).d < 4.1 || !onLand(x, z, 3) || inRiver(x, z, 1.5) || LANDMARKS.some((m) => Math.hypot(m.x - x, m.z - z) < m.d / 2 - 1)) continue; carts.push([x, z, l.ry]); markDisc(x, z, 1.5); break; }
  /* fire brigade, police, hospital and street cleaning get their places before the houses do (models in services.js) */
  const stations = placeStations(free, markBox, veils, zebras), atDoor = (x, z) => atRamp(parking, x, z) || stations.some((q) => { const dx = x - q.x, dz = z - q.z, c = Math.cos(q.ry), s = Math.sin(q.ry); return Math.abs(c * dx - s * dz - STATION.door) < 1.9 && s * dx + c * dz > 0 && s * dx + c * dz < (Streets.walks.length ? 9 : 99); });
  const stops = placeStops(free, markBox, atDoor, zebras), lights = placeLights(), nearLight = (x, z) => lights.some((j) => j.arms.some((a) => a.post && Math.hypot(a.post.x - x, a.post.z - z) < 3));
  for (const e of town) if (e.pave >= 8 && !e.ring) for (let i = 9; i < e.pts.length - 6; i += 15) for (const s of [1, -1]) { const p = e.pts[i], x = p[0] + p[2] * 4.6 * s, z = p[1] + p[3] * 4.6 * s; if (cafes.length < 14 && free(x, z, 2.4, 2.4)) { cafes.push([x, z]); markDisc(x, z, 1.4); break; } }

  /* houses: rows along both sides of every street, turned to face it, then a second row behind */
  const housesFrom = k.pos.length, houseKits = [];
  if (T.blocks) { const b = buildBlocks({ look: T.blocks, R, town: [...town, ...Streets.walks], used, cell, mark, markDisc, markBox, inRiver, free, veils, atDoor, spots: T.spots }); houses = b.houses; homes.push(...b.homes); extraKits.push(...b.kits); houseKits.push(...b.kits); }
  /* height of the finished roof above a spot: the house is the last thing added to the model */
  const roofAt = (from, x, z) => { const P = k.pos; let best = 0; for (let i = from; i < P.length; i += 9) { const ax = P[i], az = P[i + 2], bx = P[i + 3] - ax, bz = P[i + 5] - az, cx = P[i + 6] - ax, cz = P[i + 8] - az, D = bx * cz - cx * bz; if (Math.abs(D) < 1e-6) continue; const u = ((x - ax) * cz - cx * (z - az)) / D, v = (bx * (z - az) - (x - ax) * bz) / D; if (u < 0 || v < 0 || u + v > 1) continue; best = Math.max(best, P[i + 1] + u * (P[i + 4] - P[i + 1]) + v * (P[i + 7] - P[i + 1])); } return best; };
  const home = homesOf(R);
  const put = (x, z, w1, d1, ry, where) => {
    if (!free(x, z, w1 + 0.5, d1 + 0.5, ry) || veils(x, z, 7)) return false;
    /* houses between the camera and their street stay low, so the traffic behind them can be seen */
    const shy = Math.sin(ry) + Math.cos(ry) < -0.4, fl = shy ? (R() < 0.35 ? 1 : 2) : T.floors(R, Math.hypot(x - MAP.x - 8, z) < 46), from = k.pos.length; home(k, x, z, () => k.at(x, 0, z, ry, () => T.house(k, R, w1, d1, fl))); markBox(x, z, w1 + 0.9, d1 + 0.9, ry); houses++;
    if (where) { const c = Math.cos(ry), s = Math.sin(ry), roof = [[0, 0], [-0.2, 0.12], [0.22, -0.1], [0.08, 0.22]].map(([a, b]) => { const u = x + c * a * w1 + s * b * d1, v = z - s * a * w1 + c * b * d1; return [u, roofAt(from, u, v), v]; }); homes.push({ x, z, ry, w: w1, d: d1, roof, h: roof[0][1], e: where[0], i: where[1], s: where[2] }); } return true;
  };
  const row = (extra, chance) => { for (const e of town) { if (e.bridge || e.ring === 'piazza') continue; for (const s of [1, -1]) { if (e.ring && s < 0) continue; for (let i = 2; i < e.pts.length - 2;) { const p = e.pts[i], w1 = 3.5 + R() * 2.1, d1 = 3.5 + R() * 1.1, o = s * (ROAD.walk + 1 + extra + d1 / 2), ok = R() < chance && houses < T.houseMax && put(p[0] + p[2] * o, p[1] + p[3] * o, w1, d1, Math.atan2(-p[2] * s, -p[3] * s), extra ? null : [e, i, s]); i += ok ? Math.ceil((w1 + 0.5 + (R() < 0.25 ? 2.5 : 0)) / 1.2) : 1; } } } };
  /* A house whose place is known: where = [street, spot on it, side], room = how much is kept free round it */
  const stand = (x, z, w1, d1, ry, fl, where, o) => {
    const from = k.pos.length; home(k, x, z, () => k.at(x, 0, z, ry, () => T.house(k, R, w1, d1, fl, o))); houses++;
    const c = Math.cos(ry), s = Math.sin(ry), roof = [[0, 0], [-0.2, 0.12], [0.22, -0.1], [0.08, 0.22]].map(([a, b]) => { const u = x + c * a * w1 + s * b * d1, v = z - s * a * w1 + c * b * d1; return [u, roofAt(from, u, v), v]; }); if (where) homes.push({ x, z, ry, w: w1, d: d1, roof, h: roof[0][1], e: where[0], i: where[1], s: where[2] });
  };
  if (T.rows) T.rows({ town, free, markBox, veils, atDoor, stand, k });
  if (!T.blocks) { row(0, T.dense || 0.75); row(5.4, T.dense || 0.6); }
  if (!T.blocks) for (let i = 0; i < 1500 && houses < T.houseMax; i++) { const x = MAP.x + (R() - 0.5) * 150, z = (R() - 0.5) * 126, n = Streets.nearest(x, z); if (n.d > 17) continue; put(x, z, 3.4 + R() * 1.4, 3.4 + R(), Math.atan2(n.x - x, n.z - z)); }

  /* a cafe whose posts, lights or umbrella would stand in a house (a wall, an awning, the eaves) is left out; the houses stay as they are */
  const housePos = [[k.pos, housesFrom, k.pos.length], ...houseKits.map((q) => [q.pos, 0, q.pos.length])];
  /* sample each house triangle near the cafe and see whether a point lands inside the cafe's space (2.5 m square, from knee to umbrella height) */
  const cafeHit = ([x, z], r = 1.25, low = 0.35, high = 2.85, from0 = null) => {
    const inCafe = (px, py, pz) => Math.abs(px - x) < r && Math.abs(pz - z) < r && py > low && py < high;
    for (const [P, from, to] of from0 === null ? housePos : [[k.pos, from0, housesFrom], ...housePos]) for (let i = from; i < to; i += 9) {
      if (Math.max(P[i], P[i + 3], P[i + 6]) < x - r || Math.min(P[i], P[i + 3], P[i + 6]) > x + r || Math.max(P[i + 2], P[i + 5], P[i + 8]) < z - r || Math.min(P[i + 2], P[i + 5], P[i + 8]) > z + r) continue;
      for (let u = 0; u <= 8; u++) for (let v = 0; v <= 8 - u; v++) { const a = u / 8, b = v / 8, c = 1 - a - b; if (inCafe(P[i] * a + P[i + 3] * b + P[i + 6] * c, P[i + 1] * a + P[i + 4] * b + P[i + 7] * c, P[i + 2] * a + P[i + 5] * b + P[i + 8] * c)) return true; }
    }
    return false;
  };
  for (let i = cafes.length - 1; i >= 0; i--) if (cafeHit(cafes[i])) cafes.splice(i, 1);

  if (T.after) T.after(k, { free, markDisc, veils, atDoor, town });
  if (T.spots && !T.blocks) fillTown(T.spots, () => k, { free, markBox, veils, atDoor });

  /* lamps and trees stand in one row along the kerb, in turns, so the pavement behind them is free */
  /* where streets meet tools/town_ground.py rounds the corners (2.8 m) and drops islands under 14 square metres: there is road further out than half a lane, so ask for the pavement that is left */
  const pavement = (() => {
    const S = 0.25, N = 1120, H = N * S / 2, d = new Float32Array(N * N).fill(9), out = new Uint8Array(N * N), R = 2.8, at = (x, z) => Math.floor((z + H) / S) * N + Math.floor((x + H) / S);
    const disc = (x, z, r, f) => { for (let j = Math.max(0, Math.floor((z - r + H) / S)); j <= Math.min(N - 1, (z + r + H) / S); j++) for (let i = Math.max(0, Math.floor((x - r + H) / S)); i <= Math.min(N - 1, (x + r + H) / S); i++) { const l = Math.hypot((i + 0.5) * S - H - x, (j + 0.5) * S - H - z); if (l < r) f(j * N + i, l); } };
    for (const e of Streets.edges) for (const p of e.pts) disc(p[0], p[1], 6, (q, l) => { if (l < d[q]) d[q] = l; });
    for (let q = 0; q < N * N; q++) if (d[q] > 1.92 + R && d[q] < 2.6 + R) disc((q % N + 0.5) * S - H, (Math.floor(q / N) + 0.5) * S - H, R - 0.3, (w) => { out[w] = 1; });
    for (let q = 0; q < N * N; q++) if (d[q] >= 2.6 + R) out[q] = 1;
    const seen = new Uint8Array(N * N);        // small islands go
    for (let q = 0; q < N * N; q++) if (out[q] && !seen[q]) { const all = [q]; seen[q] = 1; for (let i = 0; i < all.length; i++) for (const w of [all[i] - 1, all[i] + 1, all[i] - N, all[i] + N]) if (w >= 0 && w < N * N && out[w] && !seen[w]) { seen[w] = 1; all.push(w); } if (all.length * S * S < 14) for (const w of all) out[w] = 0; }
    return (x, z) => !!out[at(x, z)];
  })();
  const metro = T.metro ? metroLine(T.metro, stops.map((q) => [q.x, q.z, 3.2])) : null; window.metro = metro; const line = window.viaduct = via && viaductLine(plan.viaduct, stops.map((q) => [q.x, q.z, 3.2])), legs = [...metro ? metro.feet : [], ...line ? line.feet : [], ...T.stands ? T.stands().map(([x, z, r]) => [x, z, r + 0.6]) : []];      // its portals stand in the row of the lamps
  const lamps = [], alley = [], roomAt = (x, z, r) => pavement(x, z) && !legs.some((q) => Math.hypot(q[0] - x, q[1] - z) < q[2]) && !atDoor(x, z) && !inStream(x, z, 0.7) && !inRiver(x, z, 0.15) && Streets.nearest(x, z).d > 2.42 && !nearLight(x, z) && !stops.some((q) => Math.hypot(q.x - x, q.z - z) < 2.9) && !cafes.some((q) => Math.hypot(q[0] - x, q[1] - z) < 2.2)
    && !LANDMARKS.some((l) => { const [a, b] = toWorld(l, l.gate[0] + l.q[0] * 3, l.gate[1] + l.q[1] * 3); return Math.hypot(a - x, b - z) < 4.4; }) && !cafeHit([x, z], r, 0.35, 3.4, dressFrom) && ![...lamps, ...alley].some((q) => Math.hypot(q[0] - x, q[1] - z) < 2.3);
  if (T.alley) for (const e of town) if (!e.bridge && !e.alley && !e.main) {
    const len = e.pts.length, gap = e.rank === 1 ? 3.4 : 4.4, n = Math.floor((e.len - 9) / gap); if (n < 1) continue;
    for (const s of [1, -1]) { if (e.ring && s < 0) continue; for (let i = 0; i <= n; i++) { const [p] = Streets.cut(e.pts, (e.len - n * gap) / 2 + i * gap, 0.01), x = p[0] + p[2] * (2.56 + e.wide) * s, z = p[1] + p[3] * (2.56 + e.wide) * s, lamp = (i + (s > 0 ? 0 : 1)) % 3 === 0; if (roomAt(x, z, lamp ? 0.42 : 0.95)) (lamp ? lamps : alley).push([x, z]); } }
  }
  /* street lamps stand clear of the trees; they are there from the first day and light up at dusk */
  if (!T.alley) for (const e of town) if (!e.bridge) for (let i = 5, s = 1; i < e.pts.length - 4; i += 9, s = -s) { const p = e.pts[i], x = p[0] + p[2] * 3.3 * s, z = p[1] + p[3] * 3.3 * s; if (!LANDMARKS.some((l) => { const [a, b] = toWorld(l, l.gate[0] + l.q[0] * 3, l.gate[1] + l.q[1] * 3); return Math.hypot(a - x, b - z) < 3.4; }) && !atDoor(x, z) && !inStream(x, z, 0.7) && !inRiver(x, z, 0.15) && Streets.nearest(x, z).d > 2.7 && !nearLight(x, z) && !stops.some((q) => Math.hypot(q.x - x, q.z - z) < 2.6) && !cafes.some((q) => Math.hypot(q[0] - x, q[1] - z) < 2.6)) lamps.push([x, z]); }

  /* a lamp under the eaves of a house moves along the pavement, or a little towards the road; without room there is none */
  for (let i = T.alley ? -1 : lamps.length - 1; i >= 0; i--) {
    const hit = (q) => cafeHit(q, 0.42, 1, 3.7, dressFrom), p = lamps[i]; if (!hit(p)) continue; const n = Streets.nearest(p[0], p[1]), l = Math.hypot(n.x - p[0], n.z - p[1]) || 1, a = (n.x - p[0]) / l, b = (n.z - p[1]) / l;
    const better = [[0, 0.45], [1.5, 0], [-1.5, 0], [2.6, 0.2], [-2.6, 0.2], [3.8, 0.3], [-3.8, 0.3]].map(([s, c]) => [p[0] + a * c - b * s, p[1] + b * c + a * s]).find((q) => { const d = Streets.nearest(q[0], q[1]).d; return d > 2.7 && d < 3.7 && !hit(q) && !atDoor(q[0], q[1]) && !inStream(q[0], q[1], 0.7) && !inRiver(q[0], q[1], 0.15) && !nearLight(q[0], q[1]) && !stops.some((c) => Math.hypot(c.x - q[0], c.z - q[1]) < 2.6); });
    if (better) lamps[i] = better; else lamps.splice(i, 1);
  }

  /* the trees along the streets are planted by tools/alley.py, once it is known where people cross; here only the tree itself */
  const ak = new Kit(63); if (T.alley) { ak.box(0, 0, 0, 0.72, 0.05, 0.72, '#8d7257'); T.alley(ak); }
  const rows = alley.map(([x, z]) => { const n = Streets.nearest(x, z); return [x, z, Math.atan2(n.x - x, n.z - z)]; });
  const bed = (x, z, r) => { if (!paved) return; const ao = k.ao; k.ao = false; k.slab(Array.from({ length: 7 }, (_, i) => [x + Math.cos(i * 0.8976 + x) * r, z + Math.sin(i * 0.8976 + x) * r]), 0.045, 0, T.grass); k.ao = ao; };
  /* trees fill whatever is left, kept low where they would hide an attraction from the camera */
  for (let i = 0; i < 1500 * area; i++) { const x = MAP.x + (R() - 0.5) * 2 * MAP.a, z = (R() - 0.5) * 2 * MAP.b, q = R(), s = 0.75 + R() * 0.45; if (!free(x, z, 1.8, 1.8) || T.grove && (veils(x, z, 6) || !T.grove(x, z))) continue; if (veils(x, z, 6)) { if (q < 0.5) { bed(x, z, 0.85); k.bush(x, z, s * 1.1, 0.02, q < 0.12 ? C.pink : null); markDisc(x, z, 1.7); } continue; } bed(x, z, 1.05); T.tree(k, x, z, q, s); markDisc(x, z, 1.4); }
  const TALL = 5;      // no lamp sticks through a road on pillars above it
  for (let i = lamps.length - 1; i >= 0; i--) if (Streets.decks.some((e) => e.pts.some((p, n) => { const h = deckAt(e, e.len * n / (e.pts.length - 1)); return h > 0.05 && h < TALL + 0.8 && Math.hypot(p[0] - lamps[i][0], p[1] - lamps[i][1]) < DECK.half + 0.5; }))) lamps.splice(i, 1);
  const lamp0 = new Kit(62); for (const [x, z] of lamps) T.lamp ? T.lamp(lamp0, x, z) : lamp0.lamp(x, z); const lampMesh = lamp0.mesh(); scene.add(lampMesh);
  if (Streets.decks.length) { const q = new Kit(92); buildDecks(q, T.deck); if (T.through) for (const e of Streets.decks) T.through.build(q, e); extraKits.push(q); }
  const layers = (T.layers || []).map((id, i) => { const q = new Kit(110 + i); q.layer = i + 1; q.spots = []; const at = q.at; q.at = function (x, y, z, ...more) { if (!this.stack.length) this.spots.push([x, z]); return at.call(this, x, y, z, ...more); }; return q; });      // what fills the streets bit by bit, each part a project of its own
  if (T.blocks && T.blocks.lane && Streets.walks.length) { const q = new Kit(94); for (const e of Streets.walks) T.blocks.lane(q, e, { house: (x, z) => used[cell(x, z)] === 2, feet: legs, atDoor, layers }); extraKits.push(q); }
  if (T.blocks && T.blocks.road) { const q = new Kit(96); for (const e of town) if (e.main || e.alley) T.blocks.road(q, e, { house: (x, z) => used[cell(x, z)] === 2, feet: legs, atDoor, zebras, stops, layers }); extraKits.push(q); }      // what stands in the streets for people
  if (line) { const q = new Kit(97); buildViaduct(q, line, plan.viaduct.look); extraKits.push(q); }
  if (metro) { const q = new Kit(93); buildMetro(q, metro, T.metro.look); extraKits.push(q); }
  const build = k.mesh(), solid = [build, lampMesh], glows = [...k.glows, ...lamp0.glows]; scene.add(build);
  layers.forEach((q, i) => { const m = q.mesh(); m.userData.project = T.layers[i]; solid.push(m); scene.add(m); });
  for (const q of extraKits) { const m = q.mesh(); solid.push(m); scene.add(m); glows.push(...q.glows); }

  /* The queues are laid out by tools/queues.py once the walking map is known; here is only a grain below the ground in their place. */
  const carpets = {};
  for (const l of LANDMARKS) { const q = new Kit(3); q.box(l.x, -2, l.z, 0.01, 0.01, 0.01, C.white); const m = q.mesh(); scene.add(m); carpets[l.id] = m; solid.push(m); }
  if ((window.folk || []).length) { const b = new Kit(9); for (const [x, , z] of window.folk) b.box(x, 0, z, 0.36, 1.2, 0.36, '#fff'); solid.push(b.mesh()); }
  /* walkers keep out of the stations, which can be rebuilt at any time: a plain block stands in for them */
  if (parking) { const b = new Kit(8); b.at(parking.x, 0, parking.z, parking.ry, () => b.box(0, 0.1, 0, PARK.w - 0.1, 2.4, PARK.d - 0.1, C.white)); solid.push(b.mesh()); const m = new Kit(92); m.at(parking.x, 0, parking.z, parking.ry, () => parking.build(m, 3)); const o = m.mesh(); o.userData.transit = 'parking'; transit.push(o); scene.add(o); }
  for (const t of TRANSIT[CITY.id] || []) if (t.walls) { const b = new Kit(8); b.at(t.x, 0, t.z, t.ry, () => t.walls(b)); solid.push(b.mesh()); }
  if (stations.length) { const b = new Kit(8); for (const q of stations) b.at(q.x, 0, q.z, q.ry, () => b.box(0, 0.1, 0, STATION.w - 0.1, 2.4, 5.9, C.white)); solid.push(b.mesh()); }
  /* the railway is always there; station and airport are drawn half way up here, the exporter takes every look */
  if (TRANSIT[CITY.id]) { const r = new Kit(91), [t] = TRANSIT[CITY.id]; r.ao = false; if (t.rail) ; else if (!t.line) { r.at(t.x, 0, t.z, t.ry, () => buildRails(r)); scene.add(r.mesh({ cast: false })); }
    else { /* nobody walks along the line, only over its crossings; the rails and tunnels are made by tools/outskirts.py */ const q = t.line, b = new Kit(8), stops = [-MAP.b - 6, ...q.cross, MAP.b + 6]; for (let i = 1; i < stops.length; i++) { const z0 = stops[i - 1] + (i > 1 ? 6 : 0), z1 = stops[i] - (i < stops.length - 1 ? 6 : 0); b.box(q.x, 0.1, (z0 + z1) / 2, q.half * 2, 2.4, z1 - z0, C.white); } solid.push(b.mesh()); }
    for (const q of TRANSIT[CITY.id]) { const m = new Kit(92); m.at(q.x, 0, q.z, q.ry, () => q.build(m, 3)); const o = m.mesh(); o.userData.transit = q.id; transit.push(o); scene.add(o); } }
  const land = buildLand(scene);

  /* ---- city projects: hidden until bought ---- */
  const group = {}, add = (id, mesh) => { (group[id] = group[id] || new THREE.Group()).add(mesh); return mesh; };
  const gk = new Kit(61); carts.forEach(([x, z, r], i) => gk.at(x, 0.1, z, r, (q) => { q.box(0, 0.35, 0, 1.6, 0.75, 0.9, [C.pink, '#7fd6c2', C.cream][i % 3]); q.box(0, 1.1, 0, 1.7, 0.1, 1, C.white); for (const d of [-0.5, 0.5]) q.cyl(d, 0.3, 0.5, 0.3, 0.3, 0.08, 10, C.iron, { rx: Math.PI / 2 }); q.cyl(0, 1.1, 0, 0.05, 0.05, 1.5, 5, C.woodDark); for (let j = 0; j < 8; j++) { const a = j / 8 * 6.2832, b = (j + 1) / 8 * 6.2832; q.raw([0, 3, 0, Math.cos(a) * 1.3, 2.45, Math.sin(a) * 1.3, Math.cos(b) * 1.3, 2.45, Math.sin(b) * 1.3], j % 2 ? C.white : [C.pink, '#35b89a', C.red][i % 3]); } for (const [d, cc] of [[-0.45, C.pink], [0, '#fff0c2'], [0.45, '#8ee0b0']]) { q.cyl(d, 1.2, 0.2, 0.14, 0.02, 0.3, 6, C.ochre); q.ball(d, 1.55, 0.2, 0.17, cc, { detail: 0 }); } }, 0.75)); solid.push(add('gelato', gk.mesh()));

  const sk = new Kit(63); for (const q of stops) sk.at(q.x, 0.02, q.z, q.ry, () => buildStop(sk), 0.78); solid.push(add('bus', sk.mesh()));
  const tk = new Kit(64); for (const j of lights) for (const a of j.arms) if (a.post) tk.at(a.post.x, 0, a.post.z, a.post.ry, () => buildLight(tk)); solid.push(add('signals', tk.mesh()));

  /* cafe tables under a square of fairy lights */
  const lk = new Kit(62);
  cafes.forEach(([X, Z], i) => { const x = 0, z = 0; lk.mark(X, 1.7, Z, '#ffab52', 1.1); lk.at(X, 0.015, Z, 0, () => { const c4 = [[-1.15, -1.15], [1.15, -1.15], [1.15, 1.15], [-1.15, 1.15]]; c4.forEach(([a, b], j) => { const [c, e] = c4[(j + 1) % 4]; lk.cyl(x + a, 0.05, z + b, 0.04, 0.05, 2.75, 5, C.woodDark); lk.lit(-2.3, () => { for (let q = 0; q < 5; q++) { const u = (q + 0.5) / 5; lk.ball(x + a + (c - a) * u, 2.76 - Math.sin(u * Math.PI) * 0.3, z + b + (e - b) * u, 0.075, ['#ffe9ae', '#ffd27a', '#fff6dc'][q % 3], { detail: 0 }); } }); }); lk.cyl(x, 0.05, z, 0.06, 0.2, 0.8, 6, C.iron); lk.cyl(x, 0.85, z, 0.5, 0.5, 0.06, 10, C.white); lk.cyl(x, 0.9, z, 0.04, 0.04, 1.5, 5, C.woodDark); lk.cyl(x, 2.2, z, 0.05, 1.2, 0.55, 8, i % 2 ? C.red : C.cream); for (let j = 0; j < 3; j++) lk.at(x, 0, z, i + j * 2.1, () => { lk.box(0, 0.05, 0.9, 0.4, 0.45, 0.4, C.ochre); lk.box(0, 0.5, 1.08, 0.4, 0.5, 0.08, C.ochre); }); }, 0.72); });
  solid.push(add('lights', lk.mesh()));
  const boats = [0, 1].map((i) => { const q = new Kit(65 + i); (T.boat || boRome)(q, i); return add('boats', q.mesh()); });
  { const q = new Kit(67); q.ao = false; q.jitter = 0; boWake(q); add('boats', q.mesh()); }      /* the third one is what the water does behind them */
  const balloons = (plan.balloons || [[62, 20, -24], [-14, 22, -34], [24, 21, 54]]).map(([x, y, z], i) => { const col = [C.red, C.purple, '#2f9e57'][i], q = new Kit(70 + i); q.glow = -1.5; for (let j = 0; j < 12; j++) { const a = j / 12 * 6.2832, b = (j + 1) / 12 * 6.2832, P = (t, u) => [Math.cos(t) * Math.sin(u) * 2.5, 4.6 + Math.cos(u) * 2.6, Math.sin(t) * Math.sin(u) * 2.5]; for (let m = 0; m < 6; m++) { const u = m / 7 * Math.PI, v = (m + 1) / 7 * Math.PI; q.quad(P(a, u), P(b, u), P(b, v), P(a, v), j % 2 ? col : C.gold); } } q.glow = 0; q.box(0, 0.2, 0, 1.2, 0.9, 1.2, C.wood); for (const a of [-0.5, 0.5]) for (const b of [-0.5, 0.5]) q.cyl(a, 1.1, b, 0.03, 0.03, 1.4, 4, C.woodDark); const m = add('balloon', q.mesh()); m.position.set(x, y, z); m.userData = { x, y, z, i }; return m; });
  for (const id in group) { group[id].visible = false; scene.add(group[id]); }

  return {
    carpets, transit, parking, stops, lights, houses, homes, stations, lamps, carts, alley: rows, alleyTree: T.alley ? ak.mesh().geometry : null, ground, land, free, glows, parkGlows: k.parkGlows || [], cafeGlows: lk.glows, layers: layers.map((q, i) => ({ id: T.layers[i], glows: q.glows, spots: q.spots })),
    /* for the walking map: crossings as [x, z, nx, nz] and everything that stands in the streets */
    zebras, solid, group,
    show(id, on) { if (group[id]) group[id].visible = on; },
    update(t, dist, eye) {
      /* anything flying shrinks away before it gets in front of the camera, where it would be cut open */
      const room = (m) => Math.max(0.001, smooth(0.33, 0.56, m.position.distanceTo(eye) / dist)); land.update(t, dist, room);
      if (group.boats.visible) boats.forEach((m, i) => { /* each boat shuttles on its own stretch, since the bridges are too low to pass under */
        const [mid, half, w] = plan.boats[1 - i], z = mid + half * Math.sin(t * w), turn = Math.min(1, Math.max(0, Math.cos(t * w) * 2.5 + 0.5));
        m.position.set(riverX(z), WATER_Y - 0.2 + Math.sin(t * 2 + i) * 0.05, z); m.rotation.y = riverTilt(z) + Math.PI * (1 - turn);
      });
      if (group.balloon?.visible) for (const m of balloons) { const u = m.userData; m.position.set(u.x + Math.sin(t * 0.1 + u.i * 2) * 5, u.y + Math.sin(t * 0.5 + u.i) * 0.7, u.z + Math.cos(t * 0.08 + u.i) * 4); m.rotation.y = t * 0.1; m.scale.setScalar(room(m)); }
    }
  };
}

/* ---- a stream through the town: a channel cut into the ground, which streets simply cross ---- */
/* side: its two banks (0 = left, 1 = right, seen down the current), up to MOUTH.neck across the current, from there on in curves that run into
   the banks of the river. cells: what is cut out of the ground. */
function streamPlan() {
  const side = STREAM.slice(0, MOUTH.neck + 1).map((p, i) => { const a = STREAM[Math.max(0, i - 1)], b = STREAM[Math.min(STREAM.length - 1, i + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), nx = -(b[1] - a[1]) / l, nz = (b[0] - a[0]) / l; return [-1, 1].map((s) => [p[0] + nx * p[2] * s, p[1] + nz * p[2] * s]); });
  const [a, b] = STREAM.slice(MOUTH.neck - 1), l = Math.hypot(b[0] - a[0], b[1] - a[1]), dx = (b[0] - a[0]) / l, dz = (b[1] - a[1]) / l, edge = (z) => riverX(z) + RIVER_HALF, from = side.at(-1), n = 9;
  const bend = from.map(([x, z], s) => { let t = 0; while (x + dx * t > edge(z + dz * t) && t < 20) t += 0.05; const c = [x + dx * t, z + dz * t], e = [edge(MOUTH.z[1 - s]), MOUTH.z[1 - s]]; return (q) => [0, 1].map((k) => (1 - q) * (1 - q) * [x, z][k] + 2 * q * (1 - q) * c[k] + q * q * e[k]); });
  for (let i = 1; i <= n; i++) side.push(bend.map((f) => f(i / n)));
  const cells = side.slice(0, -1).map((p, i) => [p[0], p[1], side[i + 1][1], side[i + 1][0]]), [p, q] = side.at(-1); cells.push([p, q, [q[0] - 0.6, q[1]], [p[0] - 0.6, p[1]]]);
  return { side, cells };
}
const DICE_WATER = 156, DICE_BANKS = 779;      // as often as the first version of the stream threw the dice of the town
function buildStream(w, W, R) {
  for (let i = 0; i < DICE_WATER; i++) R();      // everything that comes after it in the town keeps its place, however the stream is built
  R = rng(33); const { side } = streamPlan(), mid = (a, b, t) => a + (b - a) * t, last = MOUTH.neck, hex = (c) => [1, 3, 5].map((i) => parseInt(c.slice(i, i + 2), 16)), blend = (a, b, t) => { const p = hex(a), q = hex(b); return '#' + p.map((v, i) => Math.round(mid(v, q[i], t)).toString(16).padStart(2, '0')).join(''); };
  for (let i = 0; i < last; i++) {
    const n = Math.max(1, Math.round(Math.hypot(STREAM[i + 1][0] - STREAM[i][0], STREAM[i + 1][1] - STREAM[i][1]) / 0.8)), P = (u, v) => { const a = side[i], b = side[i + 1], x = [0, 1].map((k) => mid(mid(a[0][k], b[0][k], u), mid(a[1][k], b[1][k], u), v)); return [x[0], mid(STREAM[i][3], STREAM[i + 1][3], u), x[1]]; };
    /* light below the falls, the colour of the river where it runs into it; a little deeper in the middle */
    for (let j = 0; j < n; j++) for (let q = 0; q < 4; q++) { const f = clamp01(((i + (j + 0.5) / n) / last - 0.15) / 0.7), c = blend(blend(W[2], W[3], 0.55), W[2], f * f * (3 - 2 * f)); w.quad(P(j / n, q / 4), P(j / n, (q + 1) / 4), P((j + 1) / n, (q + 1) / 4), P((j + 1) / n, q / 4), STREAM[i][3] - STREAM[i + 1][3] > 0.2 ? (q + j) % 2 ? '#8fcfd6' : '#7cc4cd' : blend(q === 0 || q === 3 ? c : blend(c, W[2], 0.35), W[1], f * 0.45), () => -0.02); }      // where it drops the falls run over it
    /* a few thin streaks along the current */
    for (let j = 0; j < Math.max(1, Math.round(n * 0.9)); j++) {
      const l = 0.35 + R() * 0.4, u0 = R() * Math.max(0.05, 1 - l / n), v0 = 0.2 + R() * 0.6, h = 0.012 + R() * 0.012, S = (e, o) => { const t = e / 4, p = P(Math.min(1, u0 + t * 2 * l / n), v0 + Math.sin(t * 4 + j) * 0.02 + o * h * Math.sin(Math.PI * Math.min(0.96, t + 0.04))); p[1] += 0.05; return p; };
      for (let e = 0; e < 4; e++) w.quad(S(e, -1), S(e, 1), S(e + 1, 1), S(e + 1, -1), i < last / 2 ? '#d8f5f1' : W[3], () => -0.02);
    }
  }
  if (STREAM[last][3] < -0.8) return;      // as low as the river: nothing to tumble over
  /* the last stones before the river: the water breaks into white strands and slips under that of the river */
  const [a, b] = side[last], [c, d] = STREAM.slice(last - 1), l = Math.hypot(d[0] - c[0], d[1] - c[1]), dx = (d[0] - c[0]) / l, dz = (d[1] - c[1]) / l, N = 14, top = STREAM[last][3];
  const lip = Array.from({ length: N + 1 }, (_, i) => (R() - 0.5) * 0.5 + 0.35 * Math.sin(i / N * Math.PI)), at = (i, o, y) => [mid(a[0], b[0], i / N) + dx * o, y, mid(a[1], b[1], i / N) + dz * o];
  for (let i = 0; i < N; i++) for (const [o, y, p, q, tone] of [[-0.05, 0, 0.3, -0.03, i % 3 ? '#d8f5f1' : W[3]], [0.3, -0.03, 0.75, -0.26, i % 4 === 1 ? '#c9efe9' : '#ffffff'], [0.75, -0.26, 1.3, -0.62, i % 3 === 1 ? W[3] : '#eefaf6']]) w.quad(at(i, o + (o > 0 ? lip[i] : 0), top + y), at(i + 1, o + (o > 0 ? lip[i + 1] : 0), top + y), at(i + 1, p + lip[i + 1], top + q), at(i, p + lip[i], top + q), tone);
}
/* walls beside the pool and under the street; then grass and gravel that slope into the water, just as along the river (`gravel` of the theme) */
function streamBanks(k, T) {
  const { side } = streamPlan(), ao = k.ao, dice = k.rand; for (let i = 0; i < DICE_BANKS; i++) dice(); k.rand = rng(34); k.ao = false;      // see DICE_WATER in buildStream
  const from = MOUTH.neck - 4, soft = (i) => clamp01((i - from) / (side.length - 1 - from)), sm = (t) => t * t * (3 - 2 * t);
  for (let i = 0; i < side.length - 1; i++) for (const s of [0, 1]) {
    const P0 = side[i][s], Q0 = side[i + 1][s];
    if (i < from) { const n = 8; for (let j = 0; j < n; j++) { const [A, B] = [j / n, (j + 1) / n].map((t) => [0, 1].map((q) => P0[q] + (Q0[q] - P0[q]) * t)); const top = Streets.nearest((A[0] + B[0]) / 2, (A[1] + B[1]) / 2).d < 5 ? -0.3 : -0.06;      /* below the street and the grass: on the mountain it is lifted in one piece and would look out as a dark line */ k.quad([A[0], top, A[1]], [B[0], top, B[1]], [B[0], -1.5, B[1]], [A[0], -1.5, A[1]], T.bank); k.quad([B[0], top, B[1]], [A[0], top, A[1]], [A[0], -1.5, A[1]], [B[0], -1.5, B[1]], T.bank); } continue; }
    /* o = metres in from the edge */
    const P = (j, o, y) => { const p = side[j][s]; if (j === side.length - 1) return [p[0] - o, y, p[1]];      /* here the bank of the river goes on, measured like this */ const a = side[Math.max(0, j - 1)][s], b = side[j + 1][s], l = Math.hypot(b[0] - a[0], b[1] - a[1]), e = s ? 1 : -1; return [p[0] - e * -(b[1] - a[1]) / l * o, y, p[1] - e * (b[0] - a[0]) / l * o]; };
    const lip = (j) => { const u = sm(soft(j)); return 0.12 + (bankLip(side[j][s][1], 1) - 0.12) * u; }, foot = (j) => { const u = sm(soft(j)); return 0.4 + (bankFoot(side[j][s][1], 1) - 0.4) * u; }, put = (a, b, c, d, col) => s ? k.quad(b, a, d, c, col) : k.quad(a, b, c, d, col);
    put(P(i, 0, 0), P(i + 1, 0, 0), P(i + 1, lip(i + 1), -0.34), P(i, lip(i), -0.34), '#7fb250'); put(P(i, lip(i), -0.34), P(i + 1, lip(i + 1), -0.34), P(i + 1, foot(i + 1), -1.15), P(i, foot(i), -1.15), BANK_GRAVEL[(i * 3 + s) % 4]);
  }
  k.ao = ao;
  /* boulders along both sides, a few of them in the water; larger ones where the stream breaks up before the river */
  const stone = (x, z, y, r) => k.ball(x, y, z, r, T.rocks[Math.floor(k.rand() * T.rocks.length)], { detail: 0, sx: 1.15, sy: 0.75, ry: k.rand() * 6 });
  for (let i = 0; i < side.length - 1; i++) for (const s of [0, 1]) { const A = side[i][s], B = side[i + 1][s], l = Math.hypot(B[0] - A[0], B[1] - A[1]), low = i >= from; for (let d = 0.2; d < l; d += (low ? 0.7 : 0.45) + k.rand() * (low ? 1.7 : 1.1)) { const o = (low ? -0.25 - k.rand() * 0.6 : (k.rand() - 0.35) * 0.5) / l * (s ? -1 : 1), x = A[0] + (B[0] - A[0]) * d / l + (B[1] - A[1]) * o, z = A[1] + (B[1] - A[1]) * d / l - (B[0] - A[0]) * o; if (Streets.nearest(x, z).d < 3.9) continue; stone(x, z, low ? -0.45 : -0.05, 0.2 + k.rand() * k.rand() * 0.62); } }
  const [a, b] = side[MOUTH.neck], [c, d] = STREAM.slice(MOUTH.neck - 1), l = Math.hypot(d[0] - c[0], d[1] - c[1]); if (STREAM[MOUTH.neck][3] > -0.8) for (const [t, o, r] of [[0.06, 0.3, 0.62], [0.2, 0.75, 0.42], [0.37, 0.35, 0.3], [0.58, 0.8, 0.46], [0.74, 0.25, 0.28], [0.95, 0.35, 0.68]]) stone(a[0] + (b[0] - a[0]) * t + (d[0] - c[0]) / l * o, a[1] + (b[1] - a[1]) * t + (d[1] - c[1]) / l * o, STREAM[MOUTH.neck][3] - 0.1, r);
  k.rand = dice;
}
