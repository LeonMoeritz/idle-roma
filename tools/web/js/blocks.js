/* City blocks for Rome: houses stand wall to wall along every street and follow its curves, each a different colour
   and height, with wings that close off courtyards behind them. Looks: plaster in cream, ochre and Pompeian red over
   a dark red base, low tiled roofs, timber balconies, cloth awnings over the shops. */
const BLOCK_LOOK = {
  walls: ['#f8ecd2', '#f8ecd2', '#f3dcae', '#efc98c', '#e9b26c', '#e8936c', '#d9705a', '#f5e2c0', '#f0cfa0'], base: ['#a9624c', '#b07a5a', '#b8795a', '#8f6a4c', '#c08d58'], ridge: '#b96a4a',
  roofs: [['#e58a5a', '#dc8253'], ['#d6714a', '#cd6a44'], ['#efb273', '#e7a96a'], ['#c9654c', '#c05f47'], ['#eba27a', '#e39a72'], ['#e39a5c', '#da9154']], shutters: ['#3f7f62', '#2f6f7a', '#8a4a35', '#5c7f45', '#7a5238'], cloth: ['#c8362f', '#e8b23c', '#f7efe0', '#3d7f8a', '#d9703a']
};
function buildBlocks(o) {
  const { R, town, used, cell, mark, markDisc, markBox, inRiver, free, veils, atDoor } = o, L = o.look && o.look.walls ? o.look : BLOCK_LOOK, FH = 1.55, FRONT = 4, pick = (a) => a[Math.floor(R() * a.length)], homes = [], zones = new Map(); let houses = 0, seen = 0;
  /* one mesh per part of town, so parts outside the picture cost nothing */
  const kitAt = (x, z) => { const q = Math.floor((x + 120) / 60) + '|' + Math.floor((z + 92) / 62); if (!zones.has(q)) zones.set(q, new Kit(300 + zones.size)); return zones.get(q); };
  const open = (x, z) => onLand(x, z, 1.2) && !inRiver(x, z, 0.7) && !used[cell(x, z)] && !atDoor(x, z);
  const P = (p, y) => [p[0], y, p[1]];

  /* A house on any four-sided plot. at(u, v) = ground plan: u runs along the ridge, v from the front to the back.
     s.front, back, start, end = which outer walls can be seen. */
  function house(k, at, w, d, h, s) {
    const c = at(0.5, 0.5), wall = s.wall, rc = s.roof, rh = Math.min(1.5, d * 0.22);
    const face = (a, b) => {
      const dx = b[0] - a[0], dz = b[1] - a[1], len = Math.hypot(dx, dz) || 1e-3, out = -dz * ((a[0] + b[0]) / 2 - c[0]) + dx * ((a[1] + b[1]) / 2 - c[1]) >= 0, A = out ? a : b, B = out ? b : a, ux = (B[0] - A[0]) / len, uz = (B[1] - A[1]) / len, nx = -uz, nz = ux;
      return { len, nx, nz, put: (t, y0, y1, wd, off, col) => { const q = (e, y) => [A[0] + ux * (t + e) + nx * off, y, A[1] + uz * (t + e) + nz * off]; k.quad(q(-wd / 2, y0), q(wd / 2, y0), q(wd / 2, y1), q(-wd / 2, y1), col); }, pt: (t, off) => [A[0] + ux * t + nx * off, A[1] + uz * t + nz * off] };
    };
    const a = at(0, 0), b = at(1, 0), e = at(1, 1), f = at(0, 1), F = { front: face(a, b), back: face(f, e), start: face(a, f), end: face(b, e) };
    for (const n in F) { const q = F[n]; q.put(q.len / 2, 0.02, h, q.len, 0, wall); if (!s[n]) continue; q.put(q.len / 2, 0.02, 0.95, q.len + 0.03, 0.05, s.base); if (h > 3) q.put(q.len / 2, FH + 0.32, FH + 0.44, q.len, 0.06, s.trim); }
    /* windows, doors and shops */
    const floors = Math.max(1, Math.floor((h - 0.2) / FH));
    for (const n in F) {
      if (!s[n]) continue; const q = F[n], main = n === 'front', bays = Math.max(1, Math.round(q.len / (main ? 1.3 : 1.7))), door = Math.floor(bays / 2);
      for (let l = 0; l < floors; l++) for (let i = 0; i < bays; i++) {
        const t = (i + 0.5) / bays * q.len, y = 0.62 + l * FH, wh = l === floors - 1 && floors > 2 ? 0.55 : 0.72;
        if (main && !l && i === door) { q.put(t, 0.05, 1.42, 0.78, 0.08, s.trim); q.put(t, 0.05, 1.3, 0.56, 0.12, C.woodDark); continue; }
        if (main && !l && s.shop) { k.lit(R() < 0.6 ? dusk(0.02, 0.45) : 0, () => q.put(t, 0.1, 1.42, 0.95, 0.09, '#6a4030')); continue; }
        if (!main && R() < 0.25) continue; if (main) q.put(t, y - 0.04, y + wh + 0.04, 0.92, 0.07, s.shutter); k.lit(R() < 0.14 ? -0.02 : dusk(), () => q.put(t, y, y + wh, 0.42, 0.11, C.dark));
      }
      if (main && s.shop && q.len > 2.6) { const n0 = Math.max(3, Math.round(q.len * 0.8 / 0.55)), w0 = q.len * 0.8 / n0; for (let i = 0; i < n0; i++) { const t = q.len * 0.1 + (i + 0.5) * w0; k.quad(P(q.pt(t - w0 / 2, 0.08), 2.12), P(q.pt(t + w0 / 2, 0.08), 2.12), P(q.pt(t + w0 / 2, 0.8), 1.92), P(q.pt(t - w0 / 2, 0.8), 1.92), i % 2 ? '#fbf3e2' : s.cloth); } }
      if (main && s.balcony && floors > 1) {
        const y = FH + 0.42, wd = q.len * 0.62, [x, z] = q.pt(q.len / 2, 0.3), n0 = Math.round(wd / 0.5); k.box(x, y, z, wd, 0.1, 0.6, C.wood, { ry: Math.atan2(q.nx, q.nz) }); for (let i = 0; i <= n0; i++) q.put(q.len / 2 - wd / 2 + i * wd / n0, y, y + 0.55, 0.07, 0.58, C.woodDark); q.put(q.len / 2, y + 0.5, y + 0.6, wd, 0.6, C.wood);
        if (R() < 0.6) for (const g of [-0.3, 0.3]) { const [u, v] = q.pt(q.len / 2 + g * wd, 0.45); k.ball(u, y + 0.6, v, 0.2, R() < 0.5 ? C.pink : C.leaf, { detail: 0, sx: 1.4 }); }
      }
    }
    /* flat roof with a parapet and a vine over it */
    if (s.flat) {
      k.quad(P(a, h), P(b, h), P(e, h), P(f, h), '#e6c79a'); for (const n in F) { const q = F[n], [x, z] = q.pt(q.len / 2, -0.1); k.box(x, h - 0.02, z, q.len, 0.42, 0.2, wall, { ry: Math.atan2(q.nx, q.nz) }); }
      const g = [[0.2, 0.25], [0.75, 0.25], [0.75, 0.75], [0.2, 0.75]].map(([u, v]) => at(u, v)); for (const [x, z] of g) k.cyl(x, h, z, 0.05, 0.05, 1.2, 4, C.woodDark); g.forEach((p, i) => k.beam(P(p, h + 1.2), P(g[(i + 1) % 4], h + 1.2), 0.08, C.wood));
      k.wave(0.01, () => { for (const [u, v] of [[0.35, 0.4], [0.6, 0.6], [0.45, 0.7]]) { const [x, z] = at(u, v); k.ball(x, h + 1.25, z, 0.6, R() < 0.5 ? C.leaf : C.grassDark, { detail: 0, sy: 0.3 }); } }); return;
    }
    /* zinc roof: steep sides with dormers, almost level on top, upright towards the neighbours */
    if (L.mansard) {
      const up = 1.25, in0 = 0.62 / d, g0 = s.start ? 0.62 / w : 0, g1 = s.end ? 1 - 0.62 / w : 1, e0 = s.start ? -0.16 / w : 0, e1 = s.end ? 1 + 0.16 / w : 1, o0 = 0.16 / d, y0 = h - 0.02, y1 = h + up, y2 = h + up + 0.32;
      const out = (A, B, C1, D1, col) => { const mx = (A[0] + B[0]) / 2 - c[0], mz = (A[2] + B[2]) / 2 - c[1], u = [B[0] - A[0], B[1] - A[1], B[2] - A[2]], v = [D1[0] - A[0], D1[1] - A[1], D1[2] - A[2]], nx = u[1] * v[2] - u[2] * v[1], nz = u[0] * v[1] - u[1] * v[0]; k.raw(nx * mx + nz * mz > 0 ? [...A, ...B, ...C1, ...A, ...C1, ...D1] : [...A, ...C1, ...B, ...A, ...D1, ...C1], col); };
      out(P(at(e0, -o0), y0), P(at(e1, -o0), y0), P(at(g1, in0), y1), P(at(g0, in0), y1), rc[0]); out(P(at(e0, 1 + o0), y0), P(at(e1, 1 + o0), y0), P(at(g1, 1 - in0), y1), P(at(g0, 1 - in0), y1), rc[1]);
      out(P(at(e0, -o0), y0), P(at(e0, 1 + o0), y0), P(at(g0, 1 - in0), y1), P(at(g0, in0), y1), s.start ? rc[1] : wall); out(P(at(e1, -o0), y0), P(at(e1, 1 + o0), y0), P(at(g1, 1 - in0), y1), P(at(g1, in0), y1), s.end ? rc[1] : wall);
      k.quad(P(at(g0, in0), y1), P(at(g1, in0), y1), P(at(g1, 0.5), y2), P(at(g0, 0.5), y2), L.ridge); k.quad(P(at(g0, 0.5), y2), P(at(g1, 0.5), y2), P(at(g1, 1 - in0), y1), P(at(g0, 1 - in0), y1), L.ridge);
      for (const [q, on] of [[F.front, s.front], [F.back, s.back]]) { if (!on) continue; q.put(q.len / 2, h - 0.12, h + 0.04, q.len, 0.18, s.trim); const n = Math.max(1, Math.round(q.len / 1.8)), ry = Math.atan2(q.nx, q.nz); for (let i = 0; i < n; i++) { const t = (i + 0.5) / n * q.len, [x, z] = q.pt(t, -0.36); k.box(x, h + 0.16, z, 0.6, 0.78, 0.6, s.trim, { ry }); k.lit(R() < 0.25 ? -0.02 : dusk(), () => q.put(t, h + 0.26, h + 0.8, 0.36, -0.045, C.dark)); } }
      if (R() < 0.6) { const [x, z] = at(s.end ? 0.75 : 0.985, 0.5), ry = Math.atan2(F.end.nx, F.end.nz); k.box(x, h + up - 0.2, z, 0.36, 1.1, 1.5, wall, { ry }); for (const t of [-0.45, 0, 0.45]) k.cyl(x + Math.sin(ry + Math.PI / 2) * t, h + up + 0.9, z + Math.cos(ry + Math.PI / 2) * t, 0.08, 0.1, 0.3, 5, C.terra); }
      return;
    }
    /* tiled roof: strips from the eaves to the ridge, hipped where the row ends */
    const over = 0.32 / d, hip = Math.min(0.42, rh * 1.15 / w), i0 = s.start ? hip : 0, i1 = s.end ? hip : 0, u0 = s.start ? -0.28 / w : 0, u1 = s.end ? 1 + 0.28 / w : 1, n = Math.max(3, Math.round(w / 0.75)), yE = h - 0.06, yR = h + rh, cl = (t) => Math.max(i0, Math.min(1 - i1, t));
    for (const [v0, sg] of [[-over, 0], [1 + over, 1]]) for (let i = 0; i < n; i++) { const p = u0 + (u1 - u0) * i / n, q = u0 + (u1 - u0) * (i + 1) / n; k.quad(P(at(p, v0), yE), P(at(q, v0), yE), P(at(cl(q), 0.5), yR), P(at(cl(p), 0.5), yR), rc[(i + sg) % 2]); }
    const eave = (A, B) => { const q = face(A, B); q.put(q.len / 2, yE - 0.14, yE + 0.01, q.len, 0, L.ridge); }; eave(at(u0, -over), at(u1, -over)); eave(at(u0, 1 + over), at(u1, 1 + over));
    for (const [on, u, r] of [[s.start, u0, i0], [s.end, u1, 1 - i1]]) {
      if (on) { const A = at(u, -over), B = at(u, 1 + over), m = at(u, 0.5), M = at(r, 0.5); eave(A, B); for (const [p, q, col] of [[A, m, rc[0]], [m, B, rc[1]]]) { const up = (M[1] - p[1]) * (q[0] - p[0]) - (M[0] - p[0]) * (q[1] - p[1]); k.raw(up > 0 ? [...P(p, yE), ...P(M, yR), ...P(q, yE)] : [...P(p, yE), ...P(q, yE), ...P(M, yR)], col); } }
      else { const A = at(u, 0), B = at(u, 1), M = at(u, 0.5), out = -(B[1] - A[1]) * (M[0] - c[0]) + (B[0] - A[0]) * (M[1] - c[1]) >= 0; k.raw(out ? [...P(A, h), ...P(B, h), ...P(M, yR - 0.03)] : [...P(B, h), ...P(A, h), ...P(M, yR - 0.03)], wall); }
    }
    k.beam(P(at(i0, 0.5), yR), P(at(1 - i1, 0.5), yR), 0.2, L.ridge); if (R() < 0.45) { const [x, z] = at(0.3 + R() * 0.4, 0.68); k.box(x, h + rh * 0.4, z, 0.38, rh * 0.6 + 0.45, 0.38, s.trim); k.box(x, h + rh + 0.42, z, 0.5, 0.1, 0.5, C.terraDark); }
  }
  const style = () => ({ wall: pick(L.walls), base: pick(L.base), roof: pick(L.roofs), shutter: pick(L.shutters), cloth: pick(L.cloth), trim: L.trim || '#fdf3df' });

  /* ---- a few temples and little squares first, each beside a street and well apart ---- */
  const special = [], spots = []; for (const e of town) { if (e.bridge || e.ring) continue; for (let i = 7; i < e.pts.length - 7; i += 2) for (const s of [1, -1]) spots.push([e, i, s, R()]); } spots.sort((a, b) => a[3] - b[3]);
  const claim = (n, w, d, gap, make) => { for (const [e, i, s] of spots) { if (!n) return; const p = e.pts[i], q = s * (FRONT + d / 2), x = p[0] + p[2] * q, z = p[1] + p[3] * q, ry = Math.atan2(-p[2] * s, -p[3] * s); if (Math.sin(ry) + Math.cos(ry) < -0.2 || special.some(([a, b]) => Math.hypot(a - x, b - z) < gap) || !free(x, z, w + 0.6, d + 0.4, ry) || veils(x, z, 7)) continue; special.push([x, z]); markBox(x, z, w + 0.5, d + 0.5, ry); kitAt(x, z).at(x, 0, z, ry, (k) => make(k, n)); n--; } };
  if (!L.mansard) claim(4, 7.4, 9.4, 38, (k, n) => {
    k.box(0, 0.02, 0, 7.2, 0.35, 9.2, C.travDark); k.box(0, 0.37, 0, 6.6, 0.35, 8.6, C.trav); k.box(0, 0.7, -1.2, 4.6, 3.2, 5.6, ['#fff6e4', '#fdeed0'][n % 2]); for (const x of [-2.4, -0.8, 0.8, 2.4]) k.column(x, 0.7, 3.4, 0.27, 3.2, C.marble, { seg: 7 }); for (const z of [1.6, -0.4, -2.4]) for (const x of [-2.75, 2.75]) k.column(x, 0.7, z, 0.24, 3.2, C.marble, { seg: 6 });
    k.box(0, 3.9, -0.3, 6.4, 0.4, 8, C.travLight); k.gable(0, 4.3, -0.3, 6.4, 1.4, 7.8, C.marbleShade); for (const s of [-1, 1]) k.box(s * 1.7, 4.92, -0.3, 3.75, 0.16, 8.2, C.terra, { rz: -s * 0.413 }); k.box(0, 0.7, 1.62, 1.4, 2.3, 0.1, C.bronzeDark); k.ball(0, 5.85, 3.6, 0.22, C.gold, { detail: 0 });
  });
  claim(6, 8, 7.5, 34, (k, n) => {
    k.box(0, 0.02, 0, 8, 0.1, 7.5, L.court || '#f3dfb8'); k.cyl(0, 0.1, 0, 1.55, 1.65, 0.5, 12, C.travLight); k.lit(0.1, () => k.cyl(0, 0.56, 0, 1.35, 1.35, 0.07, 12, C.water)); k.cyl(0, 0.5, 0, 0.22, 0.32, 1.1, 7, C.trav); k.cyl(0, 1.6, 0, 0.7, 0.25, 0.22, 9, C.travLight); k.ball(0, 1.95, 0, 0.2, C.gold, { detail: 0 });
    for (const x of [-3, 3]) n % 2 && !L.mansard ? k.umbrellaPine(x, -2.6, 0.85, 0.1) : k.tree(x, -2.6, 0.95, 0.1, L.mansard ? null : C.gold); k.bench(-2.9, 0.8, Math.PI / 2, 0.1); k.bench(2.9, 0.8, -Math.PI / 2, 0.1);
  });

  /* ---- rows of houses ---- */
  const backs = [];
  for (const e of town) {
    if (e.bridge || e.ring === 'piazza') continue;
    const n = e.pts.length - 1, step = e.len / n, point = (d, off) => { const t = Math.max(0, Math.min(n - 1e-6, d / step)), i = Math.floor(t), p = e.pts[i], q = e.pts[i + 1], m = p.map((v, j) => v + (q[j] - v) * (t - i)); return [m[0] + m[2] * off, m[1] + m[3] * off]; };
    for (const s of [1, -1]) {
      if (e.ring && s < 0) continue; const rows = []; let run = null, limit = 0;
      const fits = (d0, d1, deep) => {
        const m = Math.ceil((d1 - d0) / 0.42), q = Math.ceil(deep / 0.42), A = point(d0, s * (FRONT + deep)), B = point(d1, s * (FRONT + deep)); if (Math.hypot(A[0] - B[0], A[1] - B[1]) < (d1 - d0) * 0.45) return false;
        for (let i = 0; i <= m; i++) for (let j = 0; j <= q; j++) { const [x, z] = point(d0 + (d1 - d0) * i / m, s * (FRONT + 0.1 + (deep - 0.1) * j / q)); if (!open(x, z)) return false; }
        const [vx, vz] = point((d0 + d1) / 2, s * (FRONT + deep / 2)); return !veils(vx, vz, 6);
      };
      for (let d = 1; d < e.len - 1;) {
        if (run && run.length >= limit) { run = null; d += 1.5; continue; }   // a narrow lane now and then
        let ok = null; const wish = 4.8 + R() * 1.8; for (const w of [3 + R() * 2.3, 2.8]) { if (d + w > e.len - 0.6) continue; for (const deep of [wish, 4.6, 3.8, 3.2]) if (fits(d, d + w, deep)) { ok = [w, deep]; break; } if (ok) break; }
        if (!ok) { run = null; d += 0.4; continue; } if (!run) { rows.push(run = []); limit = 6 + Math.floor(R() * 6); } run.push({ d0: d, d1: d + ok[0], deep: ok[1] }); d += ok[0];
      }
      for (const q of rows) q.forEach((v, i) => {
        const w = v.d1 - v.d0, dm = (v.d0 + v.d1) / 2, m = point(dm, 0), m1 = point(dm, s), ry = Math.atan2(m[0] - m1[0], m[1] - m1[1]), at = (u, t) => point(v.d0 + w * u, s * (FRONT + v.deep * t)), [x, z] = at(0.5, 0.5);
        /* houses between the camera and their street stay low, so the traffic behind them can be seen */
        const shy = Math.sin(ry) + Math.cos(ry) < -0.3, inner = Math.hypot(x - 10, z * 1.2) < 62, r = R(), fl = shy ? (r < 0.45 && !L.floors ? 1 : 2) : L.floors ? L.floors[Math.floor(r * L.floors.length)] : inner ? (r < 0.3 ? 2 : r < 0.82 ? 3 : 4) : r < 0.12 ? 1 : r < 0.7 ? 2 : 3, h = fl * FH + 0.3 + R() * (L.mansard ? 0.16 : 0.45), last = i === q.length - 1;
        const st = Object.assign(style(), { front: true, back: true, start: !i, end: last, shop: R() < (inner ? 0.6 : 0.35), balcony: R() < (L.mansard ? 0.6 : 0.24), flat: L.flat !== 0 && i > 0 && !last && fl < 4 && R() < 0.1 }); if (i && R() < 0.5) st.roof = q[i - 1].roof; v.roof = st.roof;
        house(kitAt(x, z), at, w, v.deep, h, st); houses++; backs.push({ point, v, s, w, fl });
        for (let a = 0; a <= 1.001; a += 0.4 / w) for (let b = 0; b <= 1.001; b += 0.4 / v.deep) mark(...at(a, b));
        if (!st.flat && i && !last && !(seen++ % 3)) { const rh = Math.min(1.5, v.deep * 0.22), roof = [[0.5, 0.5], [0.3, 0.62], [0.72, 0.4], [0.58, 0.72]].map(([a, b]) => { const [px, pz] = at(a, b); return [px, h + rh * (1 - Math.abs(b - 0.5) * 2), pz]; }); homes.push({ x, z, ry, w, d: v.deep, roof, h: roof[0][1], e, i: Math.min(n, Math.round(dm / step)), s }); }
      });
    }
  }
  /* ---- wings behind the rows, which turn the backs of the houses into courtyards ---- */
  for (const { point, v, s, w, fl } of backs) {
    if (R() < 0.35 || w < 3) continue; const half = Math.min(0.62, 2.7 / w), left = R() < 0.5 ? 0 : 1 - half, off = FRONT + v.deep; let long = 0;
    for (let q = 0.6; q <= 6.6; q += 0.4) { let ok = true; for (let a = 0; a <= 1; a += 0.2) if (!open(...point(v.d0 + w * (left + half * a), s * (off + q)))) ok = false; if (!ok) break; long = q; }
    if (long < 2.4) continue; const len = Math.min(long, 3.2 + R() * 3.2), at = (u, t) => point(v.d0 + w * (left + half * t), s * (off - 0.35 + (len + 0.35) * u)), [x, z] = at(0.5, 0.5); if (veils(x, z, 6)) continue;
    house(kitAt(x, z), at, len, w * half, Math.max(1, fl - 1) * FH + 0.15 + R() * 0.2, Object.assign(style(), { front: true, back: true, start: false, end: true, shop: false, balcony: R() < 0.2 })); houses++; for (let a = 0; a <= 1.001; a += 0.4 / len) for (let b = 0; b <= 1.001; b += 0.15) mark(...at(a, b));
  }
  if (o.spots) fillTown(o.spots, kitAt, o);   // gardens, markets and tables first, courtyards in what is left
  /* ---- the courtyards: paving, wells, washing lines and vines ---- */
  let yards = 0; for (let i = 0; i < 2600 && yards < 90; i++) {
    const x = MAP.x + (R() - 0.5) * 2 * MAP.a, z = (R() - 0.5) * 2 * MAP.b, d = Streets.nearest(x, z).d; if (d < 8 || d > 19 || edgeOf(x, z) > 0.93 || !free(x, z, 3, 3)) continue; const k = kitAt(x, z), t = yards++ % 4; markDisc(x, z, 1.7);
    k.cyl(x, 0.02, z, 1.9, 2, 0.07, 9, L.court || '#ecd3a4');
    if (t === 0) { k.cyl(x, 0.08, z, 0.55, 0.6, 0.6, 9, C.travLight); k.cyl(x, 0.64, z, 0.42, 0.42, 0.06, 9, C.water); for (const a of [-0.6, 0.6]) k.beam([x + a, 0.6, z], [x + a, 1.7, z], 0.1, C.woodDark); k.beam([x - 0.7, 1.7, z], [x + 0.7, 1.7, z], 0.12, C.wood); }
    else if (t === 1) k.at(x, 0, z, R() * 3, () => { for (const q of [-1.4, 1.4]) k.cyl(q, 0.05, 0, 0.05, 0.05, 1.9, 4, C.woodDark); k.beam([-1.4, 1.85, 0], [1.4, 1.85, 0], 0.04, C.white); k.wave(0.03, () => ['#ffffff', '#e87a6a', '#f6d87a', '#8fc4d8'].forEach((col, j) => k.box(-0.95 + j * 0.62, 1.15, 0, 0.46, 0.7, 0.04, col))); });
    else if (t === 2) k.at(x, 0, z, R() * 3, () => { for (const a of [-1, 1]) for (const b of [-0.8, 0.8]) k.cyl(a, 0.05, b, 0.06, 0.06, 1.6, 4, C.woodDark); k.wave(0.012, () => { for (const a of [-0.8, 0, 0.8]) k.ball(a, 1.75, 0, 0.8, a ? C.leaf : C.grassDark, { detail: 0, sy: 0.32 }); }); k.box(0, 0.05, 0, 1.2, 0.6, 0.6, C.wood); });
    else { k.tree(x, z, 0.8, 0.05, R() < 0.5 ? '#ff9a2e' : C.gold); for (const a of [0, 2.1, 4.2]) k.pot(x + Math.cos(a) * 1.3, 0.08, z + Math.sin(a) * 1.3, 0.8, R() < 0.5 ? C.pink : null); }
  }
  return { houses, homes, kits: [...zones.values()] };
}
