/* The countryside around a city: hills, mountains, the river running on, country roads,
   fields, farms, woods, clouds and birds. The look comes from CITY.theme.land. */

const smooth = (a, b, x) => { x = Math.min(1, Math.max(0, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
function noiseMaker(seed) {
  const R = rng(seed), P = Array.from({ length: 4096 }, R), at = (i, j) => P[(i & 63) * 64 + (j & 63)];
  return (x, z) => { const i = Math.floor(x), j = Math.floor(z), u = x - i, v = z - j, s = u * u * (3 - 2 * u), t = v * v * (3 - 2 * v); return (at(i, j) * (1 - s) + at(i + 1, j) * s) * (1 - t) + (at(i, j + 1) * (1 - s) + at(i + 1, j + 1) * s) * t; };
}
const RIM = 168;
/* The edge of town, shared by the city ground and the landscape so the two meet without a gap. */
const rimPoint = (i, m = 1) => { const a = i / RIM * Math.PI * 2, c = Math.cos(a), s = Math.sin(a); return [MAP.x + MAP.a * m * Math.sign(c) * Math.abs(c) ** (2 / MAP.p), MAP.z + MAP.b * m * Math.sign(s) * Math.abs(s) ** (2 / MAP.p)]; };

function buildLand(scene) {
  const T = CITY.theme.land, R = rng(T.seed * 97 + 5), noise = noiseMaker(T.seed), PI2 = Math.PI * 2, pick = (a) => a[Math.floor(R() * a.length)];
  const ways = [...Streets.edges.filter((e) => e.outer).map((e) => e.pts), ...TAILS], keepPts = T.keep || transitKeep(), lakes = T.lakes || [];
  /* Continuous segment distance to outer roads, so sparse tail samples never leave gaps. */
  const roadSegs = [];
  for (const w of ways) for (let i = 0; i < w.length - 1; i++) roadSegs.push([w[i][0], w[i][1], w[i + 1][0], w[i + 1][1]]);
  const dRoad = (x, z) => {
    let b = 1e9;
    for (let i = 0; i < roadSegs.length; i++) {
      const s = roadSegs[i], dx = s[2] - s[0], dz = s[3] - s[1], l2 = dx * dx + dz * dz;
      const u = l2 ? Math.max(0, Math.min(1, ((x - s[0]) * dx + (z - s[1]) * dz) / l2)) : 0;
      const px = s[0] + dx * u - x, pz = s[1] + dz * u - z, d = px * px + pz * pz;
      if (d < b) b = d;
    }
    return Math.sqrt(b);
  };
  const dKeep = (x, z) => { let b = 1e9; for (let i = 0; i < keepPts.length; i++) { const p = keepPts[i], a = p[0] - x, c = p[1] - z, d = a * a + c * c; if (d < b) b = d; } return Math.sqrt(b); };
  const dClear = (x, z) => Math.min(dRoad(x, z), dKeep(x, z));
  const dRiver = (x, z) => Math.abs(x - riverX(z)) - RIVER_HALF, dLake = (x, z) => lakes.reduce((m, [a, b, r]) => Math.min(m, Math.hypot(x - a, z - b) - r), 1e9);

  /* ---- shape of the land: flat by the water, keep pads and roads, hills further out, mountains on the horizon ---- */
  function height(x, z, ring) {
    const t = edgeOf(x, z) - 1, rd = dRiver(x, z); if (ring === 0) return rd > 1.4 ? 0 : -2.8;
    const n = noise(x / 46 + 9, z / 46 + 3) * 0.65 + noise(x / 19, z / 19) * 0.35;
    let h = smooth(0.03, 0.6, t) * T.hill * (n * 1.5 - 0.1) + smooth(0.85, 2.3, t) * T.peak * (0.25 + noise(x / 62 + 40, z / 62 + 7) ** 1.3 * 1.3);
    if (T.shape) h = T.shape(h, x, z, t, noise);
    const l = dLake(x, z); if (l < 18) h *= smooth(2, 18, l); if (l < 0) return -2.4;
    h *= smooth(18 + 10 * t, 38 + 10 * t, rd);
    /* Keep pads (airfield, railway corridor) sit smoothly flush with the city ground instead of inside a trench. */
    const dk = dKeep(x, z); if (dk < 28) { h *= smooth(9, 28, dk); if (dk < 8) return rd < 5 + 5 * t ? -2.8 : -0.02; }
    /* Country roads sit on a slightly depressed shelf so terrain triangles never poke through the road ribbon. */
    const d = dRoad(x, z), f = 7.5 + 6 * t;
    if (d < f + 20) h = h * smooth(f, f + 20, d) - 0.52 * (1 - smooth(f - 2.5, f + 2.5, d));
    return rd < 5.5 + 5 * t ? -2.8 : h;
  }
  const K = [1, 1.022, 1.048, 1.078, 1.115, 1.16, 1.21, 1.27, 1.34, 1.42, 1.51, 1.62, 1.74, 1.88, 2.04, 2.22, 2.43, 2.67, 2.95, 3.26, 3.62, 4.04, 4.5];
  const V = K.map((m, r) => Array.from({ length: RIM }, (_, i) => {
    let [x, z] = rimPoint(i, m);
    if (r) {
      const dr = dRoad(x, z), rv = dRiver(x, z), dk = dKeep(x, z);
      const calm = Math.min(smooth(4, 18, dr), smooth(4, 16, rv), smooth(4, 16, dk));
      const c = (K[r] - K[r - 1]) * 52 * (0.12 + 0.88 * calm);
      x += (R() - 0.5) * c * 0.54; z += (R() - 0.5) * c * 0.54;
    }
    return [x, height(x, z, r), z];
  }));
  /* Safety pass: build quad split choices first and ensure no triangle face spans above a road, river, or keep pad. */
  const quads = [];
  for (let r = 0; r < K.length - 1; r++) for (let i = 0; i < RIM; i++) {
    const j = (i + 1) % RIM, a = V[r][i], b = V[r][j], c = V[r + 1][j], d = V[r + 1][i];
    if (R() < 0.5) { quads.push([a, b, c], [a, c, d]); } else { quads.push([a, b, d], [b, c, d]); }
  }
  const BARY = [[1 / 3, 1 / 3], [0.5, 0], [0, 0.5], [0.5, 0.5], [0.25, 0.25], [0.65, 0.15], [0.15, 0.65], [0.2, 0.2], [0.65, 0], [0.35, 0], [0, 0.65], [0, 0.35], [0.65, 0.35], [0.35, 0.65]];
  for (let pass = 0; pass < 2; pass++) {
    for (const [a, b, c] of quads) {
      let dropRoad = false, dropRiver = false, dropKeep = false;
      for (const [u, v] of BARY) {
        const w = 1 - u - v, sx = a[0] * w + b[0] * u + c[0] * v, sy = a[1] * w + b[1] * u + c[1] * v, sz = a[2] * w + b[2] * u + c[2] * v;
        if (!dropRoad && sy > -0.04 && dRoad(sx, sz) < 4.2) dropRoad = true;
        if (!dropRiver && sy > WATER_Y - 0.12 && dRiver(sx, sz) < 2.2) dropRiver = true;
        if (!dropKeep && sy > 0.0 && dKeep(sx, sz) < 6.5) dropKeep = true;
      }
      if (dropRoad) for (const p of [a, b, c]) if (dRoad(p[0], p[2]) < 15 && p[1] > -0.45 && edgeOf(p[0], p[2]) > 1.001) p[1] = -0.45;
      if (dropRiver) for (const p of [a, b, c]) if (dRiver(p[0], p[2]) < 15 && p[1] > -2.4) p[1] = -2.4;
      if (dropKeep) for (const p of [a, b, c]) if (dKeep(p[0], p[2]) < 12 && p[1] > -0.02) p[1] = -0.02;
    }
  }
  const g = new Kit(5); g.ao = false; g.jitter = 0.022;
  const landColor = (x, z, m = 0) => {
    const l = T.ground, t = Math.max(0, edgeOf(x, z) - 1);
    /* Blend smoothly out of the city grass colour so the town border disappears. */
    const n = noise(x / 36 + 70, z / 36 + 20) * 0.72 + noise(x / 16 + 13, z / 16 + 41) * 0.28;
    const v = (n * 1.1 - 0.06 + m * 0.08) * smooth(0.0, 0.22, t);
    return l[Math.max(0, Math.min(l.length - 1, Math.floor(v * l.length)))];
  };
  const paint = (a, b, c) => {
    const x = (a[0] + b[0] + c[0]) / 3, y = (a[1] + b[1] + c[1]) / 3, z = (a[2] + b[2] + c[2]) / 3, top = Math.max(a[1], b[1], c[1]), m = R() - 0.5;
    if (T.snow && y > T.snow + m * 5) return '#fbfdff'; if (y > T.peak * 0.46 + m * 7) return pick(T.high); if (top < -0.6) return T.shore;
    if (T.paint) { const own = T.paint(x, y, z, dRiver(x, z) + m * 5, m); if (own) return own; }
    return landColor(x, z, m);
  };
  const tri = (a, b, c) => { const up = (c[2] - a[2]) * (b[0] - a[0]) - (c[0] - a[0]) * (b[2] - a[2]); g.raw(up > 0 ? [...a, ...c, ...b] : [...a, ...b, ...c], paint(a, b, c)); };
  for (const [a, b, c] of quads) tri(a, b, c);

  /* exact height of the drawn ground, for putting things on it */
  const S = 9, bins = new Map(), P = g.pos.slice(), weights = []; let sum = 0;
  for (let i = 0; i < P.length; i += 9) {
    const x0 = Math.min(P[i], P[i + 3], P[i + 6]), x1 = Math.max(P[i], P[i + 3], P[i + 6]), z0 = Math.min(P[i + 2], P[i + 5], P[i + 8]), z1 = Math.max(P[i + 2], P[i + 5], P[i + 8]);
    for (let u = Math.floor(x0 / S); u <= Math.floor(x1 / S); u++) for (let v = Math.floor(z0 / S); v <= Math.floor(z1 / S); v++) { const key = u * 1000 + v; if (!bins.has(key)) bins.set(key, []); bins.get(key).push(i); }
    const area = Math.abs((P[i + 3] - P[i]) * (P[i + 8] - P[i + 2]) - (P[i + 6] - P[i]) * (P[i + 5] - P[i + 2])) / 2, t = edgeOf(P[i], P[i + 2]) - 1; sum += area / (1 + t * t * 1.6); weights.push(sum);
  }
  const groundY = (x, z) => {
    for (const i of bins.get(Math.floor(x / S) * 1000 + Math.floor(z / S)) || []) { const ax = P[i], az = P[i + 2], bx = P[i + 3] - ax, bz = P[i + 5] - az, cx = P[i + 6] - ax, cz = P[i + 8] - az, D = bx * cz - cx * bz; if (!D) continue; const u = ((x - ax) * cz - cx * (z - az)) / D, v = (bx * (z - az) - (x - ax) * bz) / D; if (u >= -0.001 && v >= -0.001 && u + v <= 1.001) return P[i + 1] + u * (P[i + 4] - P[i + 1]) + v * (P[i + 7] - P[i + 1]); }
    return 0;
  };
  const anywhere = () => { const w = R() * sum; let a = 0, b = weights.length - 1; while (a < b) { const m = (a + b) >> 1; weights[m] < w ? a = m + 1 : b = m; } const i = a * 9; let u = R(), v = R(); if (u + v > 1) { u = 1 - u; v = 1 - v; } return [0, 1, 2].map((q) => P[i + q] + u * (P[i + 3 + q] - P[i + q]) + v * (P[i + 6 + q] - P[i + q])); };

  /* ---- river banks, then country roads on low banks: their outer edges dive under the ground, which hides the seam ---- */
  g.jitter = 0.018; const [B0, B1] = T.banks || T.ground, zs = []; for (let z = -310; z <= 310; z += Math.abs(z) < 130 ? 2.5 : 5) zs.push(z);
  for (const s of [-1, 1]) for (let i = 0; i < zs.length - 1; i++) {
    const a = zs[i], b = zs[i + 1], at = (z) => { const t = Math.max(0, edgeOf(riverX(z), z) - 1), w = 0.5 * Math.sin(z * 0.31 + s * 2) + 0.4 * Math.sin(z * 0.83); return [[RIVER_HALF - 0.8, -1.6], [RIVER_HALF + 0.9 + w * 0.6, -0.28], [RIVER_HALF + 3.6 + w + 4 * t, 0.05], [RIVER_HALF + 14 + 14 * t, -1.9]].map(([o, y]) => [riverX(z) + s * o, y, z]); };
    if (edgeOf(riverX((a + b) / 2) + s * RIVER_HALF, (a + b) / 2) < 0.985) continue; const A = at(a), B = at(b); for (let j = 0; j < 3; j++) g.quad(A[j], B[j], B[j + 1], A[j + 1], j === 0 ? T.shore : (T.banks ? ((i + j) % 3 ? B0 : B1) : landColor((A[j][0] + B[j + 1][0]) / 2, (A[j][2] + B[j + 1][2]) / 2)));
  }
  for (const w of ways) for (let i = 0; i < w.length - 1; i++) {
    const a = w[i], b = w[i + 1], eo = edgeOf((a[0] + b[0]) / 2, (a[1] + b[1]) / 2), t = Math.max(0, eo - 1), at = (p, o, y) => [p[0] + p[2] * o, y, p[1] + p[3] * o], strip = (o0, y0, o1, y1, c) => g.quad(at(a, o0, y0), at(b, o0, y0), at(b, o1, y1), at(a, o1, y1), c);
    strip(-2, 0.124, 2, 0.124, CITY.theme.tar);
    const out = smooth(0.985, 1.045, eo);
    for (const s of [-1, 1]) {
      strip(s * 2, 0.12, s * 2.9, 0.07, T.road);
      if (out > 0.02) strip(s * 2.9, 0.07, s * (2.9 + (7 + 8 * t) * out), -1.1 * out, landColor((a[0] + b[0]) / 2 + a[2] * s * 4.5, (a[1] + b[1]) / 2 + a[3] * s * 4.5));
    }
    if (i % 3 === 0 && t < 2) strip(-0.07, 0.14, 0.07, 0.14, '#fff3d6');
  }
  scene.add(g.mesh({ cast: false }));
  if (lakes.length) { const w = new Kit(6); for (const [x, z, r] of lakes) pool(w, x, z, r * 1.5, r * 1.5, 0, PI2, -0.55, 26, 6); scene.add(w.mesh({ cast: false })); }

  /* ---- fields: oval patches of crop rows, each lying at its own angle ---- */
  const k = new Kit(23), fields = []; k.jitter = 0.04;
  for (let n = 0; n < 900 && fields.length < (T.fieldCount || 0); n++) {
    const [x, y, z] = anywhere(), t = edgeOf(x, z) - 1, w = 10 + R() * 10, d = 9 + R() * 8, r = Math.max(w, d) / 2; if (t < 0.07 || t > 1.5 || y < -0.5 || y > T.hill * 1.1) continue;
    if (edgeOf(x, z) < 1 + (r + 2) / 70 || dClear(x, z) < r + 8 + 6 * t || dRiver(x, z) < r + 5 || dLake(x, z) < r + 6 || fields.some((f) => Math.hypot(f.x - x, f.z - z) < (f.r + r) * 1.02)) continue;
    const [c1, c2, kind] = T.fields[fields.length % T.fields.length], a = R() * PI2, ca = Math.cos(a), sa = Math.sin(a), rows = Math.round(w / 1.2), H = { wheat: 0.5, vine: 0.8, rows: 0.4, paddy: 0.22, low: 0.45 }[kind];
    const at = (u, v, y0) => { const px = x + ca * u + sa * v, pz = z - sa * u + ca * v; return [px, groundY(px, pz) + y0, pz]; }; fields.push({ x, z, r });
    for (let i = 0; i < rows; i++) {
      const q = (i + 0.5) / rows * 2 - 1, u = q * w / 2, half = d / 2 * Math.sqrt(1 - Math.abs(q) ** 2.6) + R() * 0.4, seg = Math.max(2, Math.round(half)), dv = half * 2 / seg;
      if (kind === 'olive') { if (i % 2) continue; for (let v = -half + 1; v < half; v += 2.6) { const p = at(u, v, 0); k.cyl(p[0], p[1] - 0.2, p[2], 0.1, 0.14, 0.9, 5, C.woodDark); k.ball(p[0], p[1] + 1.1, p[2], 0.75 + R() * 0.2, R() < 0.5 ? c2 : '#93ad6b', { detail: 0, sy: 0.85 }); } continue; }
      for (let j = 0; j < seg; j++) { const v0 = -half + j * dv, v1 = v0 + dv; k.ao = false; k.quad(at(u - 0.61, v0, 0.1), at(u - 0.61, v1, 0.1), at(u + 0.61, v1, 0.1), at(u + 0.61, v0, 0.1), c2); const A = at(u, v0, H), B = at(u, v1, H); k.wave(kind === 'wheat' ? 0.02 : 0, () => { k.quad(at(u - 0.42, v0, 0.12), at(u - 0.42, v1, 0.12), B, A, c1); k.quad(A, B, at(u + 0.42, v1, 0.12), at(u + 0.42, v0, 0.12), c1); }); k.ao = true; }
    }
  }

  /* ---- farms along the country roads ---- */
  const taken = fields.slice(), clear = (x, z, r) => dRoad(x, z) > 4.5 && dKeep(x, z) > 6 && dRiver(x, z) > 6 && dLake(x, z) > 4 && edgeOf(x, z) > 1.02 && taken.every((f) => Math.hypot(f.x - x, f.z - z) > f.r + r);
  let farms = 0; if (T.farm) for (const w of ways) for (let i = 10 + Math.floor(R() * 8); i < w.length - 4; i += 11 + Math.floor(R() * 14)) {
    const s = R() < 0.5 ? -1 : 1, p = w[i], o = s * (7.5 + R() * 5), x = p[0] + p[2] * o, z = p[1] + p[3] * o; if (edgeOf(x, z) > 2.4 || !clear(x, z, 3)) continue;
    k.at(x, groundY(x, z) + 0.02, z, Math.atan2(-p[2] * s, -p[3] * s) + (R() - 0.5) * 0.5, () => { const ao = k.ao; k.ao = false; T.farm(k, R, farms); k.ao = ao; }); taken.push({ x, z, r: 4 }); farms++;
  }
  /* a free place for a bit of scenery, between t0 and t1 times the size of town */
  const spot = (t0, t1, r, steep = 1e9) => { for (let n = 0; n < 500; n++) { const [x, y, z] = anywhere(), t = edgeOf(x, z); if (t < t0 || t > t1 || y < -0.3 || !clear(x, z, r) || dClear(x, z) < r + 4 || dRiver(x, z) < r + 6 || Math.abs(groundY(x + r, z) - groundY(x - r, z)) + Math.abs(groundY(x, z + r) - groundY(x, z - r)) > steep) continue; taken.push({ x, z, r }); return [x, y, z]; } return null; };
  if (T.extras) { k.ao = false; T.extras({ k, R, y: groundY, spot, take: (x, z, r) => taken.push({ x, z, r }) }); k.ao = true; }
  scene.add(k.mesh());

  /* ---- woods, thicker in some valleys than others, and avenues beside the roads ---- */
  const kinds = T.trees.map(([w, fn]) => ({ w, fn, at: [] })), total = kinds.reduce((a, b) => a + b.w, 0), any = () => { let q = R() * total; return kinds.find((c) => (q -= c.w) <= 0) || kinds[0]; };
  for (let n = 0, m = 0; n < 9000 && m < T.treeCount; n++) {
    const [x, y, z] = anywhere(), wood = noise(x / 24 + 3, z / 24 + 50); if (y < -0.3 || y > T.peak * 0.75 || (wood < (T.woods || 0.5) && R() > 0.14) || !clear(x, z, 1)) continue;
    const c = T.treeAt ? kinds[T.treeAt(x, y, z, wood, R)] : any(); if (!c) continue; c.at.push([x, y - 0.15, z, 0.7 + R() * 0.65]); m++;
  }
  if (T.avenue != null) for (const w of ways) for (let i = 8; i < w.length; i += 5) for (const s of [-1, 1]) { const p = w[i], x = p[0] + p[2] * 4.6 * s, z = p[1] + p[3] * 4.6 * s; if (edgeOf(x, z) > 2.5 || edgeOf(x, z) < 1.03 || dKeep(x, z) < 6 || dRiver(x, z) < 4 || R() < 0.2 || taken.some((f) => Math.hypot(f.x - x, f.z - z) < f.r + 0.5)) continue; kinds[T.avenue].at.push([x, groundY(x, z) - 0.15, z, 0.85 + R() * 0.2]); }
  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), UP = new THREE.Vector3(0, 1, 0);
  for (const c of kinds) { if (!c.at.length) continue; const q = new Kit(31); c.fn(q); const m = new THREE.InstancedMesh(q.geometry(), MAT, c.at.length); c.at.forEach(([x, y, z, s], i) => m.setMatrixAt(i, M.compose(new THREE.Vector3(x, y, z), Q.setFromAxisAngle(UP, i * 2.4), new THREE.Vector3(s, s, s)))); m.castShadow = m.receiveShadow = true; m.frustumCulled = false; scene.add(m); }

  /* ---- clouds over the hills (only when zoomed out, so they never block the view) and a few birds ---- */
  const clouds = [], cm = makeLowPolyMaterial({ transparent: true, opacity: 0.94 });
  for (let i = 0; i < 9; i++) { const q = new Kit(40 + i); q.ao = false; q.glow = 0.19; for (let j = 0; j < 6; j++) q.ball((j - 2.5) * 2.5, q.rand() * 1.3, (q.rand() - 0.5) * 3.4, 1.9 + q.rand() * 1.6 - Math.abs(j - 2.5) * 0.35, T.cloud || C.white, { sy: 0.6 }); const m = q.mesh({ cast: false, material: cm }), a = i / 9 * PI2 + 0.4; m.receiveShadow = false; m.userData = { x: MAP.x + Math.cos(a) * (MAP.a + 44 + (i % 3) * 22), z: Math.sin(a) * (MAP.b + 40 + (i % 3) * 20), y: 27 + (i % 4) * 3, s: 1.3 + (i % 3) * 0.5 }; m.rotation.y = -0.785; scene.add(m); clouds.push(m); }
  const birds = Array.from({ length: 9 }, (_, i) => { const q = new Kit(1); q.ao = false; q.glow = 0.19; const c = T.bird || '#ffffff'; for (const d of [-1, 1]) q.raw([0, 0, -0.25, 0, 0, 0.3, d * 1.1, 0.5, -0.1], c); q.box(0, -0.06, 0, 0.14, 0.12, 0.7, c); const m = q.mesh({ cast: false }); scene.add(m); return { m, f: Math.floor(i / 5), i: i % 5 }; });
  return {
    groundY, fields, farms, haze: T.haze, dispose: () => cm.dispose(),
    update(t, dist, room) {
      const show = smooth(92, 150, dist); clouds.forEach((m, i) => { const u = m.userData; m.visible = show > 0.02; m.position.set(u.x + Math.sin(t * 0.02 + i) * 14, u.y + Math.sin(t * 0.3 + i) * 0.5, u.z + Math.cos(t * 0.017 + i * 2) * 10); m.scale.setScalar(u.s * Math.max(0.01, show)); });
      for (const { m, f, i } of birds) { const a = t * (f ? -0.085 : 0.07) + f * 2, r = f ? 62 : 44, w = (i + 1 >> 1) * (i % 2 ? 1 : -1), b = a - Math.abs(w) * 0.045 * (f ? -1 : 1), rr = r + w * 2; m.position.set(MAP.x + Math.cos(b) * rr * 1.2, 17 + f * 4 + Math.sin(t * 0.7 + i) * 0.5, Math.sin(b) * rr); m.rotation.y = f ? -b + Math.PI : -b; const s = 0.8 * room(m); m.scale.set(s, s * Math.sin(t * 8 + i * 1.3), s); }
    }
  };
}
