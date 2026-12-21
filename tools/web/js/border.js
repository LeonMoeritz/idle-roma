/* The border around every attraction. It follows the outline of the plot and has two openings:
   the entry, where the queue stands, and the exit, l.exit metres further along the border
   (negative = the other way round). Where it runs never changes, only how fine it looks. */

const BORDER_IN = 0.26, HALF_IN = 1.15, HALF_OUT = 0.95;   // distance from the edge of the plot; half the width of each gate, up to the middle of its posts
const fences = {};
/* { entry, exit: { x, z, nx, nz, half }, runs: the two stretches between them as [x, z] points } in the local frame; n points outwards */
function fenceOf(l) {
  const key = l.id + l.exit; if (fences[key]) return fences[key];
  const O = plotOutline(PLOTS[l.id], BORDER_IN), n = O.length, cum = [0], w = [0]; for (let i = 0; i < n; i++) cum.push(cum[i] + Math.hypot(O[(i + 1) % n][0] - O[i][0], O[(i + 1) % n][1] - O[i][1]));
  const L = cum[n], wrap = (d) => ((d % L) + L) % L, at = (d) => { d = wrap(d); let j = 0; while (j < n - 1 && cum[j + 1] < d) j++; const t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1), A = O[j], B = O[(j + 1) % n]; return [A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t]; };
  let g = 0, best = 1e9; for (let d = 0; d < L; d += 0.05) { const p = at(d), q = Math.hypot(p[0] - l.gate[0], p[1] - l.gate[1]); if (q < best) { best = q; g = d; } }
  const opening = (d, half) => { const a = at(d - half), b = at(d + half), s = Math.hypot(b[0] - a[0], b[1] - a[1]); return { x: (a[0] + b[0]) / 2, z: (a[1] + b[1]) / 2, nx: (b[1] - a[1]) / s, nz: (a[0] - b[0]) / s, half: s / 2, d }; };
  const e = g + (l.exit || 4.6), entry = opening(g, HALF_IN), exit = opening(e, HALF_OUT);
  /* posts stand closer together where the outline bends */
  const turn = (i) => { const a = O[(i + n - 1) % n], b = O[i % n], c = O[(i + 1) % n], q = Math.atan2(c[1] - b[1], c[0] - b[0]) - Math.atan2(b[1] - a[1], b[0] - a[0]); return Math.abs(Math.atan2(Math.sin(q), Math.cos(q))); };
  for (let i = 0; i < n; i++) { const s = cum[i + 1] - cum[i], r = s / Math.max(1e-3, (turn(i) + turn(i + 1)) / 2); w.push(w[i] + s / Math.min(2, Math.sqrt(0.64 * r))); }
  const load = (d) => { const q = wrap(d); let j = 0; while (j < n - 1 && cum[j + 1] < q) j++; return Math.floor(d / L) * w[n] + w[j] + (w[j + 1] - w[j]) * (q - cum[j]) / (cum[j + 1] - cum[j] || 1); };
  const run = (a, b) => { while (b < a) b += L; const A = load(a), B = load(b), m = Math.max(1, Math.ceil(B - A)), out = [at(a)]; for (let i = 1, d = a; i < m; i++) { while (load(d) < A + (B - A) * i / m) d += 0.04; out.push(at(d)); } out.push(at(b)); return out; };
  return (fences[key] = { entry, exit, length: L, runs: [run(g + HALF_IN, e - HALF_OUT), run(e + HALF_OUT, g - HALF_IN)] });
}
/* Inside the border, or in one of its two openings? For the walking map; r = half a person's width. */
function pastFence(l, r) {
  const f = fenceOf(l), P = PLOTS[l.id], seg = [], post = [f.entry, f.exit].flatMap((g) => [-1, 1].map((d) => [g.x - g.nz * g.half * d, g.z + g.nx * g.half * d])); for (const q of f.runs) for (let i = 0; i < q.length - 1; i++) seg.push([...q[i], ...q[i + 1]]);
  const through = (g, x, z) => { const dx = x - g.x, dz = z - g.z, out = dx * g.nx + dz * g.nz; return Math.abs(dz * g.nx - dx * g.nz) < g.half && out > -0.8 && out < 1.1; };
  return (x, z) => {
    if (!inPlot(P, x, z, BORDER_IN) && !through(f.entry, x, z) && !through(f.exit, x, z)) return false;
    for (const [a, b] of post) if (Math.hypot(x - a, z - b) < 0.24 + r) return false;
    for (const [ax, az, bx, bz] of seg) { const ux = bx - ax, uz = bz - az, t = Math.max(0, Math.min(1, ((x - ax) * ux + (z - az) * uz) / (ux * ux + uz * uz || 1))); if (Math.hypot(x - ax - ux * t, z - az - uz * t) < 0.17 + r) return false; }
    return true;
  };
}

/* Looks by city, from stage 1 to 5. post: at the origin; panel: L long, lying along x; gate: posts and top, opening 2 x half wide, front towards +z. */
const bars = (k, L, gap, fn) => { const n = Math.max(1, Math.round(L / gap)); for (let i = 0; i < n; i++) fn((i + 0.5) / n * L - L / 2, i); };
const BORDERS = {
  warm: {
    post(k, s, i) {
      if (s === 1) return k.box(0, 0, 0, 0.2, 0.95, 0.2, C.woodDark, { rz: (i % 3 - 1) * 0.05 }); const c = s >= 4 ? C.marble : s === 3 ? C.travLight : C.trav, h = s === 2 ? 0.68 : 0.84;
      k.box(0, 0, 0, 0.42, h, 0.42, c); k.box(0, h, 0, 0.54, 0.11, 0.54, s >= 4 ? C.marbleShade : C.travDark); if (s === 4) k.ball(0, h + 0.25, 0, 0.18, C.marble, { detail: 0 });
      if (s === 5) i % 3 === 1 ? k.pot(0, h + 0.1, 0, 0.78, i % 2 ? C.pink : C.red) : k.ball(0, h + 0.26, 0, 0.2, C.gold, { detail: 0 });
    },
    panel(k, L, s) {
      if (s === 1) { for (const y of [0.32, 0.66]) k.box(0, y, 0, L, 0.13, 0.1, C.wood); return; }
      if (s === 2) { k.box(0, 0, 0, L, 0.46, 0.28, C.travDark); k.box(0, 0.46, 0, L, 0.12, 0.38, C.travLight); return; }
      const c = s >= 4 ? C.marble : C.travLight; k.box(0, 0, 0, L, 0.16, 0.36, s >= 4 ? C.marbleShade : C.trav); bars(k, L, 0.4, (x) => s >= 4 ? k.cyl(x, 0.16, 0, 0.07, 0.12, 0.46, 6, c) : k.box(x, 0.16, 0, 0.16, 0.46, 0.16, c)); k.box(0, 0.62, 0, L, 0.13, 0.32, c); if (s === 5) k.box(0, 0.75, 0, L, 0.05, 0.2, C.gold);
    },
    gate(k, s, half, entry) {
      const c = s >= 4 ? C.marble : s === 3 ? C.travLight : C.trav, w = half * 2;
      for (const d of [-half, half]) { if (s === 1) { k.box(d, 0, 0, 0.24, 2.5, 0.24, C.woodDark); continue; } if (s >= 4) k.column(d, 0, 0, 0.18, 2.35, C.marble, { cap: s === 5 ? C.gold : C.marbleShade }); else { k.box(d, 0, 0, 0.46, 2.25, 0.46, c); k.box(d, 2.25, 0, 0.58, 0.12, 0.58, C.travDark); } }
      if (s === 1) return k.box(0, 2.5, 0, w + 0.6, 0.2, 0.3, C.wood); k.box(0, 2.36, 0, w + 0.7, 0.72, 0.4, s >= 4 ? C.marbleShade : C.trav); k.box(0, 3.08, 0, w + 0.94, 0.14, 0.62, s === 5 ? C.gold : c);
      if (s >= 3 && entry) { k.gable(0, 3.22, 0, w + 0.8, 0.62, 0.46, c); if (s >= 4) k.ball(0, 3.94, 0, 0.17, C.gold, { detail: 0 }); } if (s === 5) for (const d of [-1, 1]) k.flag(d * (half + 0.2), 3.2, 0, 1.2, C.red, { w: 0.7, fh: 0.42, stripe: C.gold });
    }
  },
  paris: {
    post(k, s, i) {
      const iron = '#42557a'; if (s < 3) { k.box(0, 0, 0, 0.17, 0.98, 0.17, s === 1 ? '#7b8088' : iron); return k.ball(0, 1.05, 0, 0.13, s === 1 ? '#7b8088' : iron, { detail: 0 }); }
      k.box(0, 0, 0, 0.46, 0.95, 0.46, s >= 4 ? PA.stoneL : PA.stone); k.box(0, 0.95, 0, 0.58, 0.12, 0.58, PA.stoneD); if (s === 4) k.ball(0, 1.22, 0, 0.18, PA.stoneL, { detail: 0 }); if (s === 5) i % 3 === 1 ? k.pot(0, 1.05, 0, 0.8, i % 2 ? '#b58be0' : C.pink) : k.ball(0, 1.24, 0, 0.2, C.gold, { detail: 0 });
    },
    panel(k, L, s) {
      const iron = s === 1 ? '#8c9098' : '#42557a'; if (s === 1) { for (const y of [0.36, 0.76]) k.box(0, y, 0, L, 0.1, 0.1, iron); return; }
      const y = s >= 3 ? 0.26 : 0.1; if (s >= 3) k.box(0, 0, 0, L, 0.26, 0.36, s >= 4 ? PA.stoneL : PA.stone); else k.box(0, 0.12, 0, L, 0.1, 0.12, iron);
      bars(k, L, 0.34, (x) => { k.box(x, y, 0, 0.1, 0.92 - y, 0.1, iron); if (s >= 4) k.cyl(x, 0.92, 0, 0, 0.1, 0.2, 4, s === 5 ? C.gold : iron); }); k.box(0, 0.7, 0, L, 0.1, 0.14, s === 5 ? C.gold : iron);
    },
    gate(k, s, half, entry) {
      const iron = s === 1 ? '#7b8088' : '#42557a', w = half * 2; for (const d of [-half, half]) { if (s < 3) { k.box(d, 0, 0, 0.24, 2.5, 0.24, iron); k.ball(d, 2.72, 0, 0.18, iron, { detail: 0 }); continue; } k.box(d, 0, 0, 0.48, 2.3, 0.48, s >= 4 ? PA.stoneL : PA.stone); k.box(d, 2.3, 0, 0.62, 0.14, 0.62, PA.stoneD); if (s >= 4) { k.cyl(d, 2.44, 0, 0.06, 0.1, 0.9, 6, s === 5 ? C.gold : iron); k.lit(0.8, () => k.ball(d, 3.5, 0, 0.23, '#ffe9a3')); k.mark(d, 3.5, 0, '#ffb55e', 0.8); } }
      k.box(0, 2.42, 0, w, 0.16, 0.2, iron); k.box(0, 3.06, 0, w - 0.5, 0.12, 0.2, iron); for (const d of [-1, 1]) k.box(d * (half * 0.62), 2.42, 0, 0.12, 0.7, 0.14, iron);
      if (s >= 2) { const n = 6, r = half * 0.72, P = arcPts(0, 3.14, r, entry ? 0.62 : 0.42, Math.PI, 0, n); for (let i = 0; i < n; i++) k.beam([...P[i], 0], [...P[i + 1], 0], 0.11, s === 5 ? C.gold : iron); k.ball(0, 3.22 + (entry ? 0.6 : 0.4), 0, 0.15, s >= 4 ? C.gold : iron, { detail: 0 }); }
    }
  },
  sand: {
    post(k, s, i) {
      if (s === 1) return k.cyl(0, 0, 0, 0.1, 0.13, 1, 6, EG.wood, { rz: (i % 3 - 1) * 0.07 }); const c = s >= 4 ? EG.pale : s === 3 ? EG.stoneL : EG.stone, h = s === 2 ? 0.7 : 0.86;
      k.box(0, 0, 0, 0.5, h, 0.5, c, { taper: 0.88 }); k.box(0, h, 0, 0.56, 0.12, 0.56, s >= 4 ? EG.blue : EG.stoneD); if (s >= 3) pyramid(k, 0, h + 0.12, 0, 0.44, 0.34, s === 5 ? C.gold : s === 4 ? EG.turq : EG.stone);
    },
    panel(k, L, s) {
      if (s === 1) { bars(k, L, 0.62, (x, i) => k.cyl(x, 0, 0, 0.06, 0.08, 0.74 + (i % 2) * 0.14, 5, i % 2 ? '#b5824c' : EG.wood, { rz: (i % 2 - 0.5) * 0.08 })); k.box(0, 0.5, 0, L, 0.09, 0.2, '#e3c38c'); return; }
      const c = s >= 4 ? EG.pale : s === 3 ? EG.stoneL : EG.stone; k.box(0, 0, 0, L, 0.5, 0.32, c); if (s === 2) { k.box(0, 0.5, 0, L, 0.12, 0.22, EG.stoneD); return; }
      if (s >= 4) k.box(0, 0.2, 0, L, 0.13, 0.36, s === 5 ? EG.turq : EG.blue); bars(k, L, 0.62, (x) => { k.box(x, 0.5, 0, 0.4, 0.14, 0.32, c); k.box(x, 0.64, 0, 0.2, 0.14, 0.32, s === 5 ? C.gold : c); });
    },
    gate(k, s, half, entry) {
      const w = half * 2, c = s >= 4 ? EG.pale : s === 3 ? EG.stoneL : EG.stone; if (s === 1) { for (const d of [-half, half]) k.cyl(d, 0, 0, 0.14, 0.18, 2.5, 6, EG.wood); k.box(0, 2.5, 0, w + 0.7, 0.2, 0.26, '#b5824c'); return; }
      for (const d of [-half, half]) { k.box(d, 0, 0, 0.5, 2.36, 0.5, c, { taper: 0.86 }); if (s >= 4) for (const y of [0.5, 1.5]) k.box(d, y, 0, 0.53, 0.14, 0.53, y > 1 ? EG.turq : EG.blue); }
      k.box(0, 2.36, 0, w + 0.5, 0.7, 0.44, c); k.box(0, 3.06, 0, w + 0.5, 0.3, 0.44, s >= 4 ? EG.blue : EG.stoneD, { taper: 1.16 }); if (s === 5) k.box(0, 3.36, 0, w + 0.96, 0.08, 0.56, C.gold);
      if (s >= 3 && entry) { const y = 3.44; k.ball(0, y + 0.22, 0, 0.26, s >= 4 ? C.gold : EG.stoneD, { detail: 1 }); for (const d of [-1, 1]) { k.box(d * 0.62, y + 0.12, 0, 0.8, 0.22, 0.14, s >= 4 ? EG.turq : EG.stoneL, { rz: d * 0.16 }); k.box(d * 1.02, y + 0.06, 0, 0.5, 0.14, 0.12, s >= 4 ? EG.red : EG.stone, { rz: d * 0.2 }); } }
    }
  },
  alpine: {
    post(k, s, i) {
      if (s < 3) return k.cyl(0, 0, 0, 0.1, 0.13, s === 1 ? 0.95 : 1.05, 6, GA.woodD, { rz: s === 1 ? (i % 3 - 1) * 0.06 : 0 }); k.box(0, 0, 0, 0.42, 0.3, 0.42, GA.stoneD); k.box(0, 0.3, 0, 0.24, 0.72, 0.24, s >= 4 ? GA.wood : GA.woodD);
      if (s === 5 && i % 3 === 1) { k.box(0, 0.9, 0, 0.44, 0.24, 0.44, GA.woodD); return k.ball(0, 1.24, 0, 0.27, i % 2 ? GA.ger : C.pink, { detail: 0 }); } k.cyl(0, 1.02, 0, 0, 0.24, 0.22, 4, s === 5 ? C.gold : GA.woodD, { ry: Math.PI / 4 });
    },
    panel(k, L, s) {
      if (s === 1) { for (const y of [0.32, 0.68]) k.box(0, y, 0, L, 0.12, 0.1, GA.wood); return; }
      const c = s >= 4 ? GA.woodL : GA.wood; if (s >= 3) k.box(0, 0, 0, L, 0.24, 0.32, GA.stone); for (const y of [0.36, 0.72]) k.box(0, y, 0, L, 0.1, 0.1, GA.woodD);
      bars(k, L, 0.36, (x) => { k.box(x, s >= 3 ? 0.24 : 0.06, 0.08, 0.2, s >= 3 ? 0.62 : 0.78, 0.07, c); if (s >= 4) k.box(x, 0.86, 0.08, 0.12, 0.1, 0.07, s === 5 ? C.gold : c); });
    },
    gate(k, s, half) {
      const w = half * 2, c = s >= 4 ? GA.woodL : GA.wood; for (const d of [-half, half]) { if (s >= 3) k.box(d, 0, 0, 0.5, 0.7, 0.5, GA.stone); k.box(d, 0, 0, 0.26, 2.5, 0.26, GA.woodD); }
      k.box(0, 2.42, 0, w + 0.5, 0.2, 0.26, GA.woodD); if (s === 1) return; k.gable(0, 3.1, 0, w + 0.3, 0.6, 0.24, c); k.box(0, 2.62, 0, w + 0.3, 0.5, 0.2, c);
      for (const e of [-1, 1]) k.box(e * (w / 4 + 0.16), 3.36, 0, w / 2 + 0.72, 0.13, 0.86, s === 5 ? '#a8352f' : GA.roof, { rz: -e * Math.atan2(0.6, w / 2 + 0.15) }); if (s >= 4) k.ball(0, 3.96, 0, 0.17, s === 5 ? C.gold : GA.woodD, { detail: 0 });
    }
  },
  zen: {
    post(k, s, i) {
      if (s < 3) return k.cyl(0, 0, 0, 0.1, 0.12, s === 1 ? 0.95 : 1.05, 6, KY.woodD); if (s === 5 && i % 4 === 2) return stoneLantern(k, 0, 0, 0.72, 0, 0.8);
      k.box(0, 0, 0, 0.4, 0.2, 0.4, KY.stoneD); k.box(0, 0.2, 0, 0.24, 0.8, 0.24, s === 3 ? KY.woodD : KY.red); k.box(0, 1, 0, 0.32, 0.13, 0.32, s === 5 ? C.gold : s === 4 ? '#3a2f3a' : KY.wood);
    },
    panel(k, L, s) {
      if (s < 3) { const c = s === 1 ? ['#b9b169', '#a39a58'] : ['#cfc878', '#b5c066']; for (const y of s === 1 ? [0.28, 0.66] : [0.24, 0.52, 0.8]) k.box(0, y, 0, L, 0.1, 0.1, c[1]); bars(k, L, s === 1 ? 0.6 : 0.34, (x, i) => k.cyl(x, 0, 0.1 * (i % 2 ? 1 : -1), 0.06, 0.06, s === 1 ? 0.8 : 0.94, 5, c[0])); return; }
      const c = s === 3 ? KY.wood : KY.red; k.box(0, 0, 0, L, 0.2, 0.34, KY.stone); bars(k, L, 0.36, (x) => { k.box(x, 0.2, 0, 0.15, 0.62, 0.15, c); if (s >= 4) k.box(x, 0.82, 0, 0.19, 0.08, 0.19, s === 5 ? C.gold : '#3a2f3a'); }); for (const y of s === 3 ? [0.34, 0.72] : [0.4]) k.box(0, y, 0, L, 0.11, 0.2, s === 3 ? KY.woodD : KY.redD);
    },
    gate(k, s, half) { k.torii(0, 0, half / 0.4, 3.05, s === 1 ? '#a0785a' : s < 4 ? KY.wood : KY.red, { foot: s === 5 ? C.gold : '#4a3a38', cap: s === 5 ? C.gold : s === 4 ? '#3a2f3a' : KY.woodD }); }
  }
};
/* Green board for the way in, red board for the way out. */
function gateSign(k, text, w, color, back) {
  for (const a of back ? [0, Math.PI] : [0]) k.at(0, 2.37, 0, a, () => { k.box(0, 0, 0.24, w + 0.16, 0.8, 0.1, C.white); k.box(0, 0.07, 0.29, w, 0.66, 0.1, color); const ao = k.ao; k.ao = false; k.lit(0.25, () => lettering(k, text, 0, 0.15, 0.35, 0.1, C.white)); k.ao = ao; });
}
/* A barrier across the entry outside opening hours. */
function buildClosed(k, l) {
  const g = fenceOf(l).entry, w = g.half * 2 - 0.5, n = 6; return k.at(g.x, 0.11, g.z, Math.atan2(g.nx, g.nz), () => {
    for (const d of [-1, 1]) k.box(d * w / 2, 0, 0.42, 0.12, 1.12, 0.12, C.iron); for (let i = 0; i < n; i++) for (const y of [0.3, 0.86]) k.box((i + 0.5) / n * w - w / 2, y, 0.42, w / n, 0.17, 0.09, (i + (y > 0.5 ? 1 : 0)) % 2 ? C.white : C.red);
    k.box(0, 0.36, 0.5, 1.66, 0.6, 0.06, C.white); k.box(0, 0.41, 0.53, 1.54, 0.5, 0.06, '#d8433b'); k.ao = false; k.lit(0.25, () => lettering(k, 'CLOSED', 0, 0.49, 0.58, 0.066, C.white));
  });
}
function buildBorder(k, l, s) {
  const f = fenceOf(l), B = BORDERS[PLOTS[l.id].tone || 'warm'], Y = 0.11; let n = 0;
  for (const q of f.runs) for (let i = 0; i < q.length - 1; i++) {
    if ((l.mount || l.hill) && q[i][1] < -3 && q[i + 1][1] < -3) continue;      // open towards the mountain
    const [ax, az] = q[i], [bx, bz] = q[i + 1], L = Math.hypot(bx - ax, bz - az), ry = -Math.atan2(bz - az, bx - ax);
    k.at((ax + bx) / 2, Y, (az + bz) / 2, ry, () => B.panel(k, L, s)); if (i) k.at(ax, Y, az, ry, () => B.post(k, s, n++));
  }
  for (const [g, text, w, c] of [[f.entry, 'ENTRY', 2.2, '#2f9e57'], [f.exit, 'EXIT', 1.5, '#d8433b']]) k.at(g.x, Y, g.z, Math.atan2(g.nx, g.nz), () => { B.gate(k, s, g.half, g === f.entry); gateSign(k, text, w, c, g === f.exit); });
  return k;
}
