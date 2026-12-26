/* City blocks for Rome: houses stand wall to wall along every street and follow its curves, each a different colour
   and height, with wings that close off courtyards behind them. Looks: plaster in cream, ochre and Pompeian red over
   a dark red base, low tiled roofs, timber balconies, cloth awnings over the shops. */
const BLOCK_LOOK = {
  walls: ['#f8ecd2', '#f8ecd2', '#f3dcae', '#efc98c', '#e9b26c', '#e8936c', '#d9705a', '#f5e2c0', '#f0cfa0'], base: ['#a9624c', '#b07a5a', '#b8795a', '#8f6a4c', '#c08d58'], ridge: '#b96a4a',
  roofs: [['#e58a5a', '#dc8253'], ['#d6714a', '#cd6a44'], ['#efb273', '#e7a96a'], ['#c9654c', '#c05f47'], ['#eba27a', '#e39a72'], ['#e39a5c', '#da9154']], shutters: ['#3f7f62', '#2f6f7a', '#8a4a35', '#5c7f45', '#7a5238'], cloth: ['#c8362f', '#e8b23c', '#f7efe0', '#3d7f8a', '#d9703a']
};
/* A little square on the paving of the town: a fountain of three bowls on a round step, a tree in a bed of stone at each back corner, benches that look at the water */
function townSquare(k, n, paris) {
  const stone = paris ? '#dcd6c8' : '#efe2c8', shade = paris ? '#c4bcab' : '#d9c5a0', jitter = k.jitter; k.jitter = 0;
  const basin = (y, r, low, h, tube) => { k.cyl(0, y, 0, r, low, h, 12, stone); k.torus(0, y + h + 0.03, 0, r, tube, 12, shade); pool(k, 0, 0, r - tube * 0.5, r - tube * 0.5, 0, Math.PI * 2, y + h + 0.06, 12, 3); };
  k.cyl(0, 0.04, 0, 2.5, 2.6, 0.17, 16, shade); basin(0.2, 1.95, 2.05, 0.5, 0.1);
  k.cyl(0, 0.5, 0, 0.26, 0.42, 1, 8, shade); basin(1.42, 1, 0.34, 0.26, 0.06); k.cyl(0, 1.6, 0, 0.13, 0.2, 0.72, 7, shade); basin(2.2, 0.52, 0.18, 0.18, 0.045); k.cyl(0, 2.3, 0, 0.05, 0.1, 0.34, 6, shade); k.ball(0, 2.74, 0, 0.13, paris ? shade : C.gold, { detail: 0 });
  for (let i = 0; i < 8; i++) { const a = (i + 0.5) * Math.PI / 4, c = Math.cos(a), q = Math.sin(a); k.beam([c * 1.05, 1.74, q * 1.05], [c * 1.3, 0.78, q * 1.3], 0.045, '#d8f3fa', 0.075); if (i % 2) k.beam([c * 0.56, 2.44, q * 0.56], [c * 0.74, 1.8, q * 0.74], 0.035, '#d8f3fa', 0.055); }
  for (const x of [-3, 3]) { k.cyl(x, 0.04, -2.6, 0.72, 0.8, 0.36, 8, stone); k.cyl(x, 0.38, -2.6, 0.62, 0.62, 0.07, 8, '#7a5a3c'); n % 2 && !paris ? k.umbrellaPine(x, -2.6, 0.85, 0.4) : k.tree(x, -2.6, 0.95, 0.4, paris ? null : C.gold); }
  k.jitter = jitter; k.bench(-3.1, 0.8, Math.PI / 2, 0.1); k.bench(3.1, 0.8, -Math.PI / 2, 0.1);
}

function buildBlocks(o) {
  const { R, town, used, cell, mark, markDisc, markBox, inRiver, free, veils, atDoor } = o, L = o.look && o.look.walls ? o.look : BLOCK_LOOK, FH = 1.55, HOUSE = 2, EAVES = L.eaves ?? (L.mansard ? 0.2 : 0.75), pick = (a) => a[Math.floor(R() * a.length)], homes = [], zones = new Map(); let houses = 0, seen = 0, FRONT = 4;      // FRONT: from the middle of the street to the houses
  /* one mesh per part of town, so parts outside the picture cost nothing */
  const kitAt = (x, z) => { const q = Math.floor((x + 120) / 60) + '|' + Math.floor((z + 92) / 62); if (!zones.has(q)) zones.set(q, new Kit(300 + zones.size)); return zones.get(q); };
  const open = (x, z) => onLand(x, z, 1.2) && !inRiver(x, z, 0.7) && !used[cell(x, z)] && !atDoor(x, z);
  const P = (p, y) => [p[0], y, p[1]];

  /* A house on any four-sided plot. at(u, v) = ground plan: u runs along the ridge, v from the front to the back.
     s.front, back, start, end = which outer walls can be seen. */
  const home = homesOf(R);
  const bodies = window.bodies = [], box = (x, z, w, d, ry, h) => { const c = Math.cos(ry), n = Math.sin(ry); bodies.push([[-1, 1], [0, 1], [1, 1], [1, -1], [0, -1], [-1, -1]].map(([a, b]) => [x + a * w / 2 * c + b * d / 2 * n, z - a * w / 2 * n + b * d / 2 * c]).concat(h)); };      // the outline of every house and its height, see tools/house_overlap.js
  function house(k, at, w, d, h, s) { bodies.push([at(0, 0), at(0.5, 0), at(1, 0), at(1, 1), at(0.5, 1), at(0, 1), h]); home(k, ...at(0.5, 0.5), () => (L.build || romeHouse)(k, at, w, d, h, s)); }
  const style = () => ({ wall: pick(L.walls), base: pick(L.base), roof: pick(L.roofs), shutter: pick(L.shutters), cloth: pick(L.cloth), trim: L.trim || '#fdf3df' });

  /* ---- a few temples and little squares first, each beside a street and well apart ---- */
  const special = [], spots = []; for (const e of town) { if (e.bridge || e.ring) continue; for (let i = 7; i < e.pts.length - 7; i += 2) for (const s of [1, -1]) spots.push([e, i, s, R()]); } spots.sort((a, b) => a[3] - b[3]);
  const claim = (n, w, d, gap, make, stands, where) => { for (const [e, i, s] of spots) { if (!n) return; FRONT = e.foot || e.front; const p = e.pts[i], q = s * (FRONT + d / 2), x = p[0] + p[2] * q, z = p[1] + p[3] * q, ry = Math.atan2(-p[2] * s, -p[3] * s); if (Math.sin(ry) + Math.cos(ry) < -0.2 || where && !where(x, z) || special.some(([a, b]) => Math.hypot(a - x, b - z) < gap) || !free(x, z, w + 0.6, d + 0.4, ry) || veils(x, z, 7)) continue; special.push([x, z]); markBox(x, z, w + 0.5, d + 0.5, ry); box(x, z, w, d, ry, 9); kitAt(x, z).at(x, 0, z, ry, (k) => stands ? k.upright(x, z, () => make(k, n)) : make(k, n)); n--; } };
  /* houses with a place of their own: [width, depth, [x, z] where it should stand, build(k, x, z), fits(x, z) 0..1 = how well, name]; each takes the best plot near there, front to the street */
  window.towers = []; for (const [w, d, at, make, fits, id] of L.towers || []) {
    let best = null, top = -1e9; for (const [e, i, s] of spots) { FRONT = e.foot || e.front; const p = e.pts[i], q = s * (FRONT + d / 2), x = p[0] + p[2] * q, z = p[1] + p[3] * q, far = Math.hypot(x - at[0], z - at[1]); if (far > 50) continue; const ry = Math.atan2(-p[2] * s, -p[3] * s), v = -far * 0.03 + 2.2 * fits(x, z) + (Math.sin(ry) + Math.cos(ry) > -0.2 ? 0.5 : 0); if (v > top && free(x, z, w + 0.4, d + 0.3, ry)) { top = v; best = [x, z, ry]; } }
    if (!best) { window.towers.push([id]); continue; } const [x, z, ry] = best; special.push([x, z]); markBox(x, z, w + 0.4, d + 0.4, ry); box(x, z, w, d, ry, 20); kitAt(x, z).at(x, 0, z, ry, (k) => make(k, x, z)); window.towers.push([id, Math.round(x), Math.round(z), +fits(x, z).toFixed(2)]);
  }
  for (const [n, w, d, gap, make, where] of L.first || []) claim(n, w, d, gap, (k) => make(k, R), false, where);      // these choose their place before the houses
  if (L.shrine) claim(4, ...L.shrine, true);
  else if (!L.mansard) claim(4, 7.4, 9.4, 38, (k, n) => {
    k.box(0, 0.02, 0, 7.2, 0.35, 9.2, C.travDark); k.box(0, 0.37, 0, 6.6, 0.35, 8.6, C.trav); k.box(0, 0.7, -1.2, 4.6, 3.2, 5.6, ['#fff6e4', '#fdeed0'][n % 2]); for (const x of [-2.4, -0.8, 0.8, 2.4]) k.column(x, 0.7, 3.4, 0.27, 3.2, C.marble, { seg: 7 }); for (const z of [1.6, -0.4, -2.4]) for (const x of [-2.75, 2.75]) k.column(x, 0.7, z, 0.24, 3.2, C.marble, { seg: 6 });
    k.box(0, 3.9, -0.3, 6.4, 0.4, 8, C.travLight); k.gable(0, 4.3, -0.3, 6.4, 1.4, 7.8, C.marbleShade); for (const s of [-1, 1]) k.box(s * 1.7, 4.92, -0.3, 3.75, 0.16, 8.2, C.terra, { rz: -s * 0.413 }); k.box(0, 0.7, 1.62, 1.4, 2.3, 0.1, C.bronzeDark); k.ball(0, 5.85, 3.6, 0.22, C.gold, { detail: 0 });
  }, true);
  claim(L.squares ?? 6, 8, 7.5, 34, L.square || ((k, n) => townSquare(k, n, L.mansard)));

  /* ---- rows of houses ---- */
  const backs = [];
  for (const e of town) {
    if (e.bridge || e.ring === 'piazza') continue; FRONT = e.foot || e.front; const front = FRONT;
    const n = e.pts.length - 1, step = e.len / n, point = (d, off) => { const t = Math.max(0, Math.min(n - 1e-6, d / step)), i = Math.floor(t), p = e.pts[i], q = e.pts[i + 1], m = p.map((v, j) => v + (q[j] - v) * (t - i)); return [m[0] + m[2] * off, m[1] + m[3] * off]; };
    for (const s of [1, -1]) {
      if (e.ring && s < 0) continue; const rows = [], mine = new Set(); let run = null, limit = 0, newest = [];      // mine: cells of this row but for its newest house, which the next one may touch
      const fits = (d0, d1, deep) => {
        const m = Math.ceil((d1 - d0) / 0.42), q = Math.ceil(deep / 0.42), A = point(d0, s * (FRONT + deep)), B = point(d1, s * (FRONT + deep)); if (Math.hypot(A[0] - B[0], A[1] - B[1]) < (d1 - d0) * 0.45) return false;
        for (let i = 0; i <= m; i++) for (let j = 0; j <= q; j++) { const [x, z] = point(d0 + (d1 - d0) * i / m, s * (FRONT + 0.1 + (deep - 0.1) * j / q)); if (!open(x, z) || mine.has(cell(x, z))) return false; }
        /* the eaves stand out: behind the house and beside it there is room for them and for those of the next one, or roofs grow into each other */
        for (let u = d0 - EAVES; u <= d1 + EAVES + 0.01; u += 0.35) for (let t = FRONT + 0.4; t <= FRONT + deep + EAVES + 0.01; t += 0.35) { if (u > d0 && u < d1 && t < FRONT + deep) continue; const c = Math.max(0, Math.min(e.len, u)), [x, z] = point(c, s * t); if (used[cell(x, z)] === HOUSE) return false; }
        const [vx, vz] = point((d0 + d1) / 2, s * (FRONT + deep / 2)); return !veils(vx, vz, L.dense ? 3 : 6);
      };
      /* a big town leaves no gap: each house takes what room there is, so that the next one, or the end of the row, touches it */
      const tight = (d, wish) => { for (const deep of [wish, 5, 4.2, 3.4, 2.7]) { if (d + 2.3 > e.len - 0.3 || !fits(d, d + 2.3, deep)) continue; let m = 2.3; while (m < 8.4 && d + m + 0.2 < e.len - 0.3 && fits(d, d + m + 0.2, deep)) m += 0.2; let w = 2.7 + R() * 2.7; if (m - w < 2.5) w = m > 5.6 ? m / 2 : m; return [w, deep]; } return null; };
      for (let d = 1; d < e.len - 1;) {
        if (run && run.length >= limit) { run = null; d += 1.5; continue; }   // a narrow lane now and then
        const wish = 4.8 + R() * 1.8; let ok = L.dense ? tight(d, wish) : null; if (!L.dense) for (const w of [3 + R() * 2.3, 2.8]) { if (d + w > e.len - 0.6) continue; for (const deep of [wish, 4.6, 3.8, 3.2]) if (fits(d, d + w, deep)) { ok = [w, deep]; break; } if (ok) break; }
        if (!ok) { run = null; d += L.dense ? 0.15 : 0.4; continue; } if (!run) { rows.push(run = []); limit = L.dense ? 60 : 6 + Math.floor(R() * 6); } run.push({ d0: d, d1: d + ok[0], deep: ok[1] });
        newest.forEach((c) => mine.add(c)); newest = []; for (let u = 0; u <= 1.001; u += 0.4 / ok[0]) for (let t = 0; t <= 1.001; t += 0.4 / ok[1]) newest.push(cell(...point(d + ok[0] * u, s * (FRONT + ok[1] * t))));
        d += ok[0];
      }
      for (const q of rows) q.forEach((v, i) => {
        const w = v.d1 - v.d0, dm = (v.d0 + v.d1) / 2, m = point(dm, 0), m1 = point(dm, s), ry = Math.atan2(m[0] - m1[0], m[1] - m1[1]), at = (u, t) => point(v.d0 + w * u, s * (front + v.deep * t)), [x, z] = at(0.5, 0.5);
        /* houses between the camera and their street stay low, so the traffic behind them can be seen */
        const shy = Math.sin(ry) + Math.cos(ry) < -0.3, inner = Math.hypot(x - 10, z * 1.2) < 62, r = R(), fl = shy ? (r < 0.45 && !L.floors ? 1 : 2) : L.floors ? L.floors[Math.floor(r * L.floors.length)] : inner ? (r < 0.3 ? 2 : r < 0.82 ? 3 : 4) : r < 0.12 ? 1 : r < 0.7 ? 2 : 3, h = fl * FH + 0.3 + R() * (L.mansard ? 0.16 : 0.45), last = i === q.length - 1;
        const st = Object.assign(style(), { fl, front: true, back: true, start: !i, end: last, shop: R() < (inner ? 0.6 : 0.35), balcony: R() < (L.mansard ? 0.6 : 0.24), flat: L.flat !== 0 && i > 0 && !last && fl < 4 && R() < 0.1 }); if (i && R() < 0.5) st.roof = q[i - 1].roof; v.roof = st.roof;
        house(kitAt(x, z), at, w, v.deep, h, st); houses++; backs.push({ point, v, s, w, fl, front });
        for (let a = 0; a <= 1.001; a += 0.4 / w) for (let b = 0; b <= 1.001; b += 0.4 / v.deep) { const q = at(a, b), c = cell(...q); if (c >= 0) used[c] = HOUSE; }
        if (!st.flat && i && !last && !(seen++ % 3)) { const rh = Math.min(1.5, v.deep * 0.22), roof = [[0.5, 0.5], [0.3, 0.62], [0.72, 0.4], [0.58, 0.72]].map(([a, b]) => { const [px, pz] = at(a, b); return [px, h + rh * (1 - Math.abs(b - 0.5) * 2), pz]; }); homes.push({ x, z, ry, w, d: v.deep, roof, h: roof[0][1], e, i: Math.min(n, Math.round(dm / step)), s }); }
      });
    }
  }
  /* ---- wings behind the rows, which turn the backs of the houses into courtyards ---- */
  for (const { point, v, s, w, fl, front } of backs) {
    if (R() < (L.dense ? 0.08 : 0.35) || w < 3) continue; const half = Math.min(0.62, 2.7 / w), left = R() < 0.5 ? 0 : 1 - half, off = front + v.deep; let long = 0;
    for (let q = 0.6; q <= 6.6; q += 0.4) { let ok = true; for (let a = 0; a <= 1; a += 0.2) if (!open(...point(v.d0 + w * (left + half * a), s * (off + q)))) ok = false; if (!ok) break; long = q; }
    if (long < 2.4) continue; const len = Math.min(long, 3.2 + R() * 3.2), at = (u, t) => point(v.d0 + w * (left + half * t), s * (off - 0.35 + (len + 0.35) * u)), [x, z] = at(0.5, 0.5); if (veils(x, z, 6)) continue;
    house(kitAt(x, z), at, len, w * half, Math.max(1, fl - 1) * FH + 0.15 + R() * 0.2, Object.assign(style(), { fl: Math.max(1, fl - 1), front: true, back: true, start: false, end: true, shop: false, balcony: R() < 0.2 })); houses++; for (let a = 0; a <= 1.001; a += 0.4 / len) for (let b = 0; b <= 1.001; b += 0.15) { const q = at(a, b), c = cell(...q); if (c >= 0) used[c] = HOUSE; }
  }
  if (o.spots) fillTown(o.spots, kitAt, o);   // gardens, markets and tables first, courtyards in what is left
  /* ---- the courtyards: paving, wells, washing lines and vines ---- */
  let yards = 0; for (let i = 0; i < 2600 && yards < 90; i++) {
    const x = MAP.x + (R() - 0.5) * 2 * MAP.a, z = (R() - 0.5) * 2 * MAP.b, d = Streets.around(x, z).d; if (d < 8 || d > 19 || edgeOf(x, z) > 0.93 || !free(x, z, 3, 3)) continue; const k = kitAt(x, z), t = yards++ % 4; markDisc(x, z, 1.7); if (L.yard) { k.at(x, 0, z, R() * 3, () => L.yard(k, t, R)); continue; }
    k.cyl(x, 0.02, z, 1.9, 2, 0.07, 9, L.court || '#ecd3a4');
    if (t === 0) { k.cyl(x, 0.08, z, 0.55, 0.6, 0.6, 9, C.travLight); k.cyl(x, 0.64, z, 0.42, 0.42, 0.06, 9, C.water); for (const a of [-0.6, 0.6]) k.beam([x + a, 0.6, z], [x + a, 1.7, z], 0.1, C.woodDark); k.beam([x - 0.7, 1.7, z], [x + 0.7, 1.7, z], 0.12, C.wood); }
    else if (t === 1) k.at(x, 0, z, R() * 3, () => { for (const q of [-1.4, 1.4]) k.cyl(q, 0.05, 0, 0.05, 0.05, 1.9, 4, C.woodDark); k.beam([-1.4, 1.85, 0], [1.4, 1.85, 0], 0.04, C.white); k.wave(0.03, () => ['#ffffff', '#e87a6a', '#f6d87a', '#8fc4d8'].forEach((col, j) => k.box(-0.95 + j * 0.62, 1.15, 0, 0.46, 0.7, 0.04, col))); });
    else if (t === 2) k.at(x, 0, z, R() * 3, () => { for (const a of [-1, 1]) for (const b of [-0.8, 0.8]) k.cyl(a, 0.05, b, 0.06, 0.06, 1.6, 4, C.woodDark); k.wave(0.012, () => { for (const a of [-0.8, 0, 0.8]) k.ball(a, 1.75, 0, 0.8, a ? C.leaf : C.grassDark, { detail: 0, sy: 0.32 }); }); k.box(0, 0.05, 0, 1.2, 0.6, 0.6, C.wood); });
    else { k.tree(x, z, 0.8, 0.05, R() < 0.5 ? '#ff9a2e' : C.gold); for (const a of [0, 2.1, 4.2]) k.pot(x + Math.cos(a) * 1.3, 0.08, z + Math.sin(a) * 1.3, 0.8, R() < 0.5 ? C.pink : null); }
  }
  return { houses, homes, kits: [...zones.values()] };
}
