/* The border around every attraction. It follows the outline of the plot and has two openings:
   the way in, where the queue ends, and the way out, l.exit metres further along the border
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

/* Looks by city, from stage 1 to 5. post: at the origin; panel: L long, lying along x. */
const bars = (k, L, gap, fn) => { const n = Math.max(1, Math.round(L / gap)); for (let i = 0; i < n; i++) fn((i + 0.5) / n * L - L / 2, i); };
const BORDERS = {
  /* Rome: wood at first, then a low wall, then what suits the sight (`fence` in TONES) */
  rome: {
    post(k, s, i, T) {
      if (s === 1) return k.box(0, 0, 0, 0.2, 0.95, 0.2, RO.timberDark, { rz: (i % 3 - 1) * 0.05 }); const h = s === 2 ? 0.68 : 0.84;
      if (T.fence === 'wood') { k.box(0, 0, 0, 0.26, h + 0.12, 0.26, T.dark); return k.cyl(0, h + 0.12, 0, 0, 0.19, 0.16, 4, T.stone, { ry: Math.PI / 4 }); }
      if (T.fence === 'cippi') { k.box(0, 0, 0, 0.44, h, 0.3, T.stone, { taper: 0.9 }); return k.cyl(0, h - 0.18, 0, 0.2, 0.2, 0.28, 8, T.stone, { rx: Math.PI / 2, sz: 1 }); }   // boundary stones, as they still stand there
      k.box(0, 0, 0, 0.42, h, 0.42, T.stone); k.box(0, h, 0, 0.54, 0.11, 0.54, T.dark); if (s >= 4) k.cyl(0, h + 0.11, 0, 0.03, 0.16, 0.34, 6, s === 5 ? RO.bronze : T.stone);
    },
    panel(k, L, s, T) {
      if (s === 1) { for (const y of [0.32, 0.66]) k.box(0, y, 0, L, 0.13, 0.1, RO.timber); return; }
      if (T.fence === 'wood') { k.box(0, 0.62, 0, L, 0.12, 0.14, T.stone); k.box(0, 0.12, 0, L, 0.12, 0.14, T.stone); const a = Math.atan2(0.44, L); if (s >= 3) for (const d of [-1, 1]) k.box(0, 0.37, 0.02 * d, L, 0.08, 0.07, RO.timber, { rz: a * d }); return; }
      if (s === 2) { k.box(0, 0, 0, L, 0.46, 0.28, T.dark); k.box(0, 0.46, 0, L, 0.12, 0.38, T.stone); return; }
      if (T.fence === 'cippi') { k.box(0, 0, 0, L, 0.14, 0.34, T.dark); for (const y of s >= 4 ? [0.34, 0.62] : [0.5]) { k.beam([-L / 2, y + 0.08, 0], [0, y - 0.06, 0], 0.07, RO.bronze); k.beam([0, y - 0.06, 0], [L / 2, y + 0.08, 0], 0.07, RO.bronze); } return; }
      if (T.fence === 'hedge') { k.box(0, 0, 0, L, 0.2, 0.36, T.stone); k.wave(0.004, () => k.box(0, 0.2, 0, L * 1.02, 0.5, 0.32, RO.box)); return; }
      k.box(0, 0, 0, L, 0.16, 0.36, s >= 4 ? T.dark : T.stone); k.box(0, 0.62, 0, L, 0.13, 0.32, T.stone);
      if (T.fence === 'lattice') { const n = Math.max(1, Math.round(L / 0.62)), w = L / n, a = Math.atan2(0.46, w), l = Math.hypot(0.46, w); bars(k, L, 0.62, (x) => { for (const d of [-1, 1]) k.box(x, 0.36, 0, l, 0.07, 0.1, T.stone, { rz: a * d }); }); return; }
      bars(k, L, 0.4, (x) => s >= 4 ? k.cyl(x, 0.16, 0, 0.07, 0.12, 0.46, 6, T.stone) : k.box(x, 0.16, 0, 0.16, 0.46, 0.16, T.stone));
    }
  },
  /* Paris: iron at first, then what suits the sight (`rail` in TONES) */
  paris: {
    post(k, s, i, T) {
      const iron = '#3d4a48'; if (s < 3) { k.box(0, 0, 0, 0.15, 0.98, 0.15, s === 1 ? '#7b8088' : iron); return k.ball(0, 1.05, 0, 0.11, s === 1 ? '#7b8088' : iron, { detail: 0 }); }
      if (T.rail === 'rope') { k.cyl(0, 0, 0, 0.18, 0.22, 0.08, 8, '#a8813f'); k.cyl(0, 0.08, 0, 0.05, 0.06, 0.8, 6, '#c9a25a'); return k.ball(0, 0.95, 0, 0.12, '#c9a25a', { detail: 0 }); }
      if (T.rail === 'chain') { k.cyl(0, 0, 0, 0.17, 0.23, 0.72, 8, PS.arcL); k.cyl(0, 0.72, 0, 0.2, 0.2, 0.08, 8, PS.arcD); return k.dome(0, 0.8, 0, 0.17, 0.14, 8, PS.arcL, { rings: 2 }); }
      if (T.rail === 'stone') { k.box(0, 0, 0, 0.44, 0.86, 0.44, PS.honeyL); k.box(0, 0.86, 0, 0.54, 0.1, 0.54, PS.honeyD); if (s >= 4 && i % 3 === 1) { k.cyl(0, 0.96, 0, 0.2, 0.09, 0.26, 7, PS.honeyL); if (s === 5) k.wave(0.01, () => k.ball(0, 1.32, 0, 0.2, '#5f9550', { detail: 0 })); } return; }
      if (T.rail === 'garden') { k.box(0, 0, 0, 0.13, 0.78, 0.13, '#4c6b4c'); return k.ball(0, 0.84, 0, 0.1, '#4c6b4c', { detail: 0 }); }
      k.box(0, 0, 0, 0.26, 0.98, 0.26, PS.dameD); k.cyl(0, 0.98, 0, 0, 0.2, 0.2, 4, PS.dameL, { ry: Math.PI / 4 });
    },
    panel(k, L, s, T) {
      const iron = s === 1 ? '#8c9098' : '#3d4a48'; if (s === 1) { for (const y of [0.36, 0.76]) k.box(0, y, 0, L, 0.1, 0.1, iron); return; }
      if (s === 2) { for (const y of [0.12, 0.72]) k.box(0, y, 0, L, 0.08, 0.1, iron); bars(k, L, 0.34, (x) => k.box(x, 0.1, 0, 0.07, 0.8, 0.07, iron)); return; }
      const hang = (y, sag, t, c) => { const n = 4, q = (i) => [-L / 2 + i * L / n, y - Math.sin(i / n * Math.PI) * sag, 0]; for (let i = 0; i < n; i++) k.beam(q(i), q(i + 1), t, c); };
      if (T.rail === 'rope') return hang(0.84, 0.24, 0.09, '#a51d28');
      if (T.rail === 'chain') { hang(0.62, 0.18, 0.06, '#3f4252'); if (s >= 4) hang(0.36, 0.12, 0.06, '#3f4252'); return; }
      if (T.rail === 'stone') { k.box(0, 0, 0, L, 0.14, 0.34, PS.honeyD); k.box(0, 0.64, 0, L, 0.12, 0.3, PS.honeyL); bars(k, L, 0.34, (x) => k.cyl(x, 0.14, 0, 0.06, 0.1, 0.5, 6, PS.honeyL)); return; }
      if (T.rail === 'garden') { k.wave(0.004, () => k.box(0, 0, 0, L * 1.02, 0.52, 0.3, '#5c8a48')); k.box(0, 0.66, 0, L, 0.06, 0.08, '#4c6b4c'); return; }
      k.box(0, 0, 0, L, 0.24, 0.24, PS.dameD); k.box(0, 0.74, 0, L, 0.06, 0.08, iron); bars(k, L, 0.24, (x) => { k.box(x, 0.24, 0, 0.05, 0.64, 0.05, iron); k.cyl(x, 0.88, 0, 0, 0.055, 0.14, 4, iron); });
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
    }
  }
};
/* A barrier across the entry outside opening hours. */
function buildClosed(k, l) {
  const g = fenceOf(l).entry, w = g.half * 2 - 0.5, n = 6; return k.at(g.x, 0.11, g.z, Math.atan2(g.nx, g.nz), () => {
    for (const d of [-1, 1]) k.box(d * w / 2, 0, 0.42, 0.12, 1.12, 0.12, C.iron); for (let i = 0; i < n; i++) for (const y of [0.3, 0.86]) k.box((i + 0.5) / n * w - w / 2, y, 0.42, w / n, 0.17, 0.09, (i + (y > 0.5 ? 1 : 0)) % 2 ? C.white : C.red);
    k.box(0, 0.36, 0.5, 1.66, 0.6, 0.06, C.white); k.box(0, 0.41, 0.53, 1.54, 0.5, 0.06, '#d8433b'); k.ao = false; k.lit(0.25, () => lettering(k, 'CLOSED', 0, 0.49, 0.58, 0.066, C.white));
  });
}
/* No fence: loose beds with bushes, grasses and flowers follow the edge of the plot, small lamps stand between them, and trees behind the
   sight. It gets richer with every stage. Nobody walks through, the same line as that of a fence stays shut (pastFence). */
function lampPost(k, s) { k.cyl(0, 0, 0, 0.07, 0.09, 0.62, 6, '#4a505c'); k.cyl(0, 0.62, 0, 0.085, 0.085, 0.12, 6, s >= 3 ? '#fff0c8' : '#d9dce2'); k.cyl(0, 0.74, 0, 0.05, 0.1, 0.05, 6, '#4a505c'); }
function buildBeds(k, l, s, T) {
  const f = fenceOf(l), P = PLOTS[l.id], r = rng(Math.round(P.w * 97 + P.d) + 5), Y = 0.12, leaf = T.leaf;
  for (const q of f.runs) {
    const cum = [0]; for (let i = 1; i < q.length; i++) cum.push(cum[i - 1] + Math.hypot(q[i][0] - q[i - 1][0], q[i][1] - q[i - 1][1]));
    const L = cum.at(-1), at = (d, o) => { d = Math.max(0, Math.min(L, d)); let j = 0; while (j < q.length - 2 && cum[j + 1] < d) j++; const t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1), a = q[j], b = q[j + 1], x = a[0] + (b[0] - a[0]) * t, z = a[1] + (b[1] - a[1]) * t, m = Math.hypot(x, z) || 1; return [x - x / m * o, z - z / m * o]; };
    for (let d = 0.75; d < L - 1.6;) {
      const len = Math.min(1.9 + r() * 2.4, L - 0.7 - d), n = Math.max(3, Math.round(len / 0.55)), half = (t) => (0.16 + 0.17 * Math.sin(Math.PI * Math.min(1, Math.max(0, t))) ** 0.6), wob = r() * 6, edge = [], back = [];
      for (let i = 0; i <= n; i++) { const t = i / n, h = half(t) * (1 + 0.16 * Math.sin(i * 2.1 + wob)); edge.push(at(d + len * t, 0.05 - h)); back.unshift(at(d + len * t, 0.05 + h)); }
      const shape = [...edge, ...back], c = at(d + len / 2, 0.05), small = shape.map(([x, z]) => [c[0] + (x - c[0]) * 0.94 + (c[0] - x) * 0.02, c[1] + (z - c[1]) * 0.94]);
      k.slab(shape, Y + 0.17, 0.17, T.kerb, T.kerb); k.slab(small, Y + 0.178, 0, s === 1 ? '#6f8a4a' : '#5a8a45');
      const m = Math.round(len / (s === 1 ? 0.8 : 0.52));
      for (let i = 0; i < m; i++) {
        const [x, z] = at(d + len * (i + 0.5) / m, 0.05 + (r() - 0.5) * 0.16), kind = r(), g = leaf[Math.floor(r() * leaf.length)];
        if (kind < 0.5 || s === 1) { const b = 0.2 + r() * 0.14 + s * 0.012; k.wave(0.004, () => k.ball(x, Y + 0.14 + b * 0.7, z, b, g, { detail: 0, sy: 0.9 })); if (s >= 3 && kind < 0.24) for (let j = 0; j < 3; j++) k.ball(x + Math.cos(j * 2.1) * b * 0.7, Y + 0.2 + b * 1.25, z + Math.sin(j * 2.1) * b * 0.7, 0.06, T.bloom[Math.floor(r() * T.bloom.length)], { detail: 0 }); }
        else if (kind < 0.78) k.wave(0.014, () => { for (let j = 0; j < 4; j++) k.cyl(x + Math.cos(j * 1.6) * 0.07, Y + 0.14, z + Math.sin(j * 1.6) * 0.07, 0, 0.06, 0.34 + r() * 0.24, 3, j % 2 ? '#8fae5a' : '#a9bf6e'); });
        else k.ball(x, Y + 0.2, z, 0.15 + r() * 0.08, '#8d929b', { detail: 0, sy: 0.6 });
      }
      if (s >= 2 && c[1] < -P.d * 0.12 && r() < 0.34 + s * 0.07) T.tree(k, c[0], c[1], 0.62 + r() * 0.2, Y + 0.1);
      d += len; const gap = 0.9 + r() * 0.7, [x, z] = at(d + gap / 2, 0); if (d + gap < L - 0.4) k.at(x, Y, z, 0, () => lampPost(k, s)); d += gap;
    }
  }
  for (const g of [f.entry, f.exit]) k.at(g.x, Y, g.z, Math.atan2(g.nx, g.nz), () => { for (const e of [-1, 1]) k.at(e * g.half, 0, 0, 0, () => lampPost(k, s)); });
  return k;
}
function buildBorder(k, l, s) {
  if (TONES[PLOTS[l.id].tone].soft) return buildBeds(k, l, s, TONES[PLOTS[l.id].tone]);
  const f = fenceOf(l), T = TONES[PLOTS[l.id].tone], B = BORDERS[T.fence ? 'rome' : T.rail ? 'paris' : PLOTS[l.id].tone], Y = 0.11; let n = 0;
  for (const q of f.runs) for (let i = 0; i < q.length - 1; i++) {
    if ((l.mount || l.hill) && q[i][1] < -3 && q[i + 1][1] < -3) continue;      // open towards the mountain
    const [ax, az] = q[i], [bx, bz] = q[i + 1], L = Math.hypot(bx - ax, bz - az), ry = -Math.atan2(bz - az, bx - ax);
    k.at((ax + bx) / 2, Y, (az + bz) / 2, ry, () => B.panel(k, L, s, T)); if (i) k.at(ax, Y, az, ry, () => B.post(k, s, n++, T));
  }
  for (const g of [f.entry, f.exit]) k.at(g.x, Y, g.z, Math.atan2(g.nx, g.nz), () => { for (const d of [-1, 1]) k.at(d * g.half, 0, 0, 0, () => B.post(k, s, 0, T)); });   // two plain openings; the queues are made by tools/queues.py
  return k;
}
