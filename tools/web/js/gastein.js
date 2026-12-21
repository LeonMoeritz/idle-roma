/* Bad Gastein: a waterfall, a thermal bath, Haus Hirt and a ski slope in an alpine valley.
   The mountains around the town are made by tools/outskirts.py. */
Object.assign(PLOTS, { therme: { w: 20, d: 18, rf: 5, rb: 3.6, tone: 'alpine' }, hirt: { w: 17, d: 15, rf: 4.4, rb: 2.6, tone: 'alpine' }, ski: { w: 24, d: 18, rf: 5, rb: 4, tone: 'alpine' } });
TONES.alpine = { field: ['#c3c0ae', '#cfccbc', '#d9d6c8', '#e3e0d4', '#ebe8de'], line: ['#a8a698', '#a87850', C.goldDark], side: '#918e82', top: ['#dcd9cc', '#f3f0e6'], old: ['#d2cfbf', '#aeab9a', '#c5c2b2'], fine: ['#f1eee4', '#cbc8ba', '#e4e1d5'], tooth: ['#b98a5e', '#d0574a'], weed: ['#7dba52', '#95cb62'] };
Object.assign(FONT, { H: '101 101 111 101 101', A: '010 101 111 101 101', B: '110 101 110 101 110' });

const GA = {
  wood: '#96613a', woodD: '#65422b', woodL: '#c08d58', plaster: '#fbf3e2', stone: '#c9c7bd', stoneD: '#96958e', rock: '#8f959d', rockD: '#757c87', rockL: '#abb1b8', moss: '#7fb554', mossD: '#639c46',
  snow: '#f7fbff', snowS: '#dce9f6', roof: '#6f5a4c', slate: '#5f6b80', ice: '#bfe6f8', fall: '#dff6ff', fallB: '#8fdcf6', ger: '#e5393f'
};
const clamp01 = (v) => Math.max(0, Math.min(1, v)), mix = (a, b, t) => a + (b - a) * t;
/* Things that travel along a line inside a sight: skiers, chairs, falling water, steam. mode: ski, chair, fall or puff.
   The game moves them, portraits show them standing along the way. */
function mover(k, out, o, fn) {
  if (out.move) { out.move.push(Object.assign({ fn }, o)); return; } if (o.mode === 'puff') return;
  const cum = [0]; for (let i = 1; i < o.pts.length; i++) cum.push(cum[i - 1] + Math.hypot(...[0, 1, 2].map((q) => o.pts[i][q] - o.pts[i - 1][q])));
  for (let n = 0; n < o.n; n++) {
    const d = ((n / o.n + (o.off || 0)) % 1) * cum.at(-1); let j = 0; while (j < cum.length - 2 && cum[j + 1] < d) j++;
    const t = (d - cum[j]) / (cum[j + 1] - cum[j] || 1), a = o.pts[j], b = o.pts[j + 1];
    k.at(mix(a[0], b[0], t), mix(a[1], b[1], t), mix(a[2], b[2], t), o.mode === 'fall' ? n * 2.1 : Math.atan2(b[0] - a[0], b[2] - a[2]), fn);
  }
}
/* A faceted hill or rock: H gives the height; where it is below the paving nothing is drawn. */
function field(k, x0, x1, nx, z0, z1, nz, H, paint, wob = 0.3) {
  const ao = k.ao, dx = (x1 - x0) / nx, dz = (z1 - z0) / nz; k.ao = false;
  const V = Array.from({ length: nz + 1 }, (_, j) => Array.from({ length: nx + 1 }, (_, i) => { const x = x0 + i * dx + (k.rand() - 0.5) * dx * wob, z = z0 + j * dz + (k.rand() - 0.5) * dz * wob; return [x, H(x, z), z]; }));
  const tri = (a, b, c) => {
    if (Math.max(a[1], b[1], c[1]) < 0.13) return;
    const u = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], up = Math.abs(n[1]) / (Math.hypot(...n) || 1);
    k.raw(n[1] >= 0 ? [...a, ...b, ...c] : [...a, ...c, ...b], paint((a[0] + b[0] + c[0]) / 3, (a[1] + b[1] + c[1]) / 3, (a[2] + b[2] + c[2]) / 3, up));
  };
  for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const a = V[j][i], b = V[j][i + 1], c = V[j + 1][i + 1], d = V[j + 1][i]; if ((i + j) % 2) { tri(a, d, c); tri(a, c, b); } else { tri(a, d, b); tri(b, d, c); } }
  k.ao = ao;
}
const bump = (x, z) => Math.sin(x * 1.9 + z * 1.1) * 0.5 + Math.sin(x * 0.9 - z * 2.3 + 1) * 0.5;
function snowFir(k, x, z, s = 1, y = 0.02, snow = 1) {
  return k.at(x, y, z, k.rand() * 6, () => { k.cyl(0, 0, 0, 0.14, 0.18, 0.7, 5, GA.woodD); k.wave(0.02, () => { for (let i = 0; i < 3; i++) { const h = 0.55 + i * 0.95, r = 1.15 - i * 0.28; k.cyl(0, h, 0, 0.04, r, 1.5, 7, i % 2 ? '#2f7d58' : '#3a8a63'); if (snow) k.cyl(0, h + 0.55, 0, 0.03, r * 0.72, 1.02, 7, GA.snow); } }); }, s);
}
function parasol(k, x, z, c, y = 0.1) {
  k.cyl(x, y, z, 0.05, 0.05, 2, 5, GA.woodD);
  for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283, b = (i + 1) / 8 * 6.283; k.raw([x, y + 2.35, z, x + Math.cos(b) * 1.05, y + 1.85, z + Math.sin(b) * 1.05, x + Math.cos(a) * 1.05, y + 1.85, z + Math.sin(a) * 1.05], i % 2 ? c : '#fff8ea'); }
}
function lounger(k, x, z, ry, y = 0.1, c = '#ffffff') {
  k.at(x, y, z, ry, () => { k.box(0, 0.22, 0.1, 0.62, 0.1, 1.2, GA.woodL); k.box(0, 0.32, 0.1, 0.52, 0.07, 1.1, c); k.box(0, 0.28, -0.72, 0.56, 0.1, 0.7, c, { rx: 0.7 }); for (const d of [-0.24, 0.24]) k.box(d, 0, 0.5, 0.07, 0.24, 0.07, GA.woodD); });
}
/* A bather up to the shoulders in the water. */
function bather(k, x, y, z, i) {
  const skin = ['#f3c39b', '#d69a6d', '#f7d2b0'][i % 3];
  k.box(x, y - 0.12, z, 0.44, 0.22, 0.26, skin, { ry: i }); k.ball(x, y + 0.27, z, 0.19, skin, { detail: 0 }); k.dome(x, y + 0.27, z, 0.21, 0.2, 6, ['#5a3b28', '#e0b35a', '#2f2a33', C.red][i % 4]);
}
/* A gable roof with wide eaves over a w x d house, ridge along z, boards along the gables. o: snow, tip, side = colour of the gable wall */
function gableRoof(k, y, w, d, rh, over, col, o = {}) {
  const a = Math.atan2(rh, w / 2), sl = Math.hypot(rh, w / 2) + over; k.gable(0, y, 0, w, rh, d - 0.06, o.side || GA.wood);
  for (const e of [-1, 1]) {
    const cx = e * (w / 4 + Math.cos(a) * over / 2), cy = y + rh / 2 - Math.sin(a) * over / 2; k.box(cx, cy, 0, sl, 0.2, d + over * 1.8, col, { rz: -e * a });
    if (o.snow) k.box(cx - e * 0.03, cy + 0.19, 0, sl * 0.94, 0.15, d + over * 1.62, GA.snow, { rz: -e * a });
    for (const f of [-1, 1]) k.beam([e * (w / 2 + Math.cos(a) * over), y - Math.sin(a) * over + 0.1, f * (d / 2 + over * 0.9)], [0, y + rh + 0.12, f * (d / 2 + over * 0.9)], 0.13, o.trim || GA.woodL, 0.26);
  }
  k.box(0, y + rh + 0.06, 0, 0.3, 0.2, d + over * 1.84, o.snow ? GA.snow : o.trim || GA.woodD);
  if (o.tip) for (const f of [-1, 1]) k.ball(0, y + rh + 0.46, f * (d / 2 + over * 0.86), 0.2, o.tip, { detail: 0 });
}
/* An alpine house, front to +z. o: walls (one per floor), roof, rh, over, balcony, shutter, door, flowers,
   lit (0 to 1, for sights), town (windows light up on their own) */
function chalet(k, w, d, fl, o = {}) {
  const fh = o.fh || 1.7, y0 = 0.42, H = y0 + fl * fh, R = o.R || k.rand, walls = o.walls || [GA.plaster, GA.wood, GA.wood], wall = (f) => walls[Math.min(f, walls.length - 1)], rh = o.rh || w * 0.34;
  k.box(0, 0, 0, w + 0.2, y0, d + 0.2, GA.stoneD); for (let f = 0; f < fl; f++) k.box(0, y0 + f * fh, 0, w, fh, d, wall(f)); for (let f = 1; f < fl; f++) k.box(0, y0 + f * fh - 0.07, 0, w + 0.12, 0.14, d + 0.12, GA.woodD);
  for (const [ry, L, D, front] of [[0, w, d, 1], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => {
    const n = Math.max(1, Math.round(L / 1.55));
    for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) {
      const x = -L / 2 + (i + 0.5) * L / n, y = y0 + f * fh + 0.42;
      if (front && !f && i === Math.floor(n / 2)) { k.box(x, y0 - 0.3, D / 2 + 0.03, 0.92, 1.5, 0.1, o.door || GA.woodD); k.box(x, 0, D / 2 + 0.35, 1.2, 0.22, 0.6, GA.stone); continue; }
      const on = o.lit && R() < o.lit; if (o.shutter) for (const e of [-1, 1]) k.box(x + e * 0.42, y, D / 2 + 0.02, 0.24, 0.86, 0.09, o.shutter);
      k.box(x, y - 0.06, D / 2 + 0.01, 0.64, 0.98, 0.08, '#fffaf0');
      k.lit(on ? 0.45 : o.town ? dusk() : k.inner && dusk(0.03, 0.6), () => k.box(x, y, D / 2 + 0.03, 0.48, 0.82, 0.08, on ? '#ffe09a' : '#51647c'));
      if (!front && o.flowers && f && R() < o.flowers) { k.box(x, y - 0.2, D / 2 + 0.14, 0.72, 0.16, 0.22, GA.woodD); k.ball(x, y + 0.02, D / 2 + 0.16, 0.17, GA.ger, { detail: 0, sx: 2 }); }
    }
    if (front && o.balcony !== false) for (let f = 1; f < fl; f++) {
      const y = y0 + f * fh; k.box(0, y - 0.06, D / 2 + 0.5, L + 0.24, 0.13, 1, GA.woodD); k.box(0, y + 0.12, D / 2 + 0.98, L + 0.3, 0.46, 0.09, o.rail || GA.woodL); k.box(0, y + 0.58, D / 2 + 0.98, L + 0.36, 0.09, 0.16, GA.woodD); for (const e of [-1, 1]) k.box(e * L / 2, y - 0.06, D / 2 + 0.96, 0.12, fh, 0.12, GA.woodD);
      if (o.flowers) { const m = Math.round(L / 0.75); for (let i = 0; i < m; i++) k.ball(-L / 2 + (i + 0.5) * L / m, y + 0.66, D / 2 + 1.05, 0.26, i % 4 === 2 ? C.pink : GA.ger, { detail: 0, sy: 0.8 }); }
    }
  });
  gableRoof(k, H, w, d, rh, o.over || 0.85, o.roof || GA.roof, { snow: o.snow, trim: o.trim, tip: o.tip, side: o.gable || wall(fl - 1) });
  if (o.chimney !== false) { const cy = H + rh * 0.5; k.box(-w * 0.22, cy - 0.2, -d * 0.2, 0.5, 1.3, 0.5, GA.plaster); k.box(-w * 0.22, cy + 1.1, -d * 0.2, 0.66, 0.12, 0.66, GA.stoneD); }
  return H + rh;
}
/* A tall grand hotel from the time of the emperors, front to +z. */
function grandHotel(k, w, d, fl, o = {}) {
  const fh = o.fh || 1.6, H = 0.4 + fl * fh, c = o.wall || '#f3dfae', t = o.trim || '#fffaf0', R = o.R || k.rand, roof = o.roof || GA.slate, day = '#4e6078', warm = '#ffe09a';
  k.box(0, 0, 0, w + 0.24, 0.42, d + 0.24, GA.stoneD); k.box(0, 0.4, 0, w, H - 0.4, d, c); k.box(0, 0.4 + fh, 0, w + 0.16, 0.13, d + 0.16, t); k.box(0, H - 0.06, 0, w + 0.44, 0.2, d + 0.44, t);
  for (const [ry, L, D, front] of [[0, w, d, 1], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => {
    const n = Math.max(2, Math.round(L / 1.25));
    for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) {
      const x = -L / 2 + (i + 0.5) * L / n, y = 0.72 + f * fh, on = o.lit && R() < o.lit;
      if (front && !f && i === Math.floor(n / 2)) { k.box(x, 0.1, D / 2 + 0.03, 0.9, 1.5, 0.1, GA.woodD); k.box(x, 1.66, D / 2 + 0.4, 1.4, 0.1, 0.9, o.awning || '#b8433a', { rx: 0.25 }); continue; }
      k.box(x, y - 0.07, D / 2 + 0.01, 0.66, 1.06, 0.08, t); k.lit(on ? 0.45 : o.town ? dusk() : k.inner && dusk(0.03, 0.6), () => k.box(x, y, D / 2 + 0.03, 0.46, 0.88, 0.08, on ? warm : day));
      if (front && f && f < fl - 1 && i % 2 === f % 2) { k.box(x, y - 0.16, D / 2 + 0.28, 0.9, 0.09, 0.5, t); k.box(x, y - 0.08, D / 2 + 0.5, 0.9, 0.36, 0.06, '#53607a'); }
    }
    for (const e of [-1, 1]) k.box(e * (L / 2 - 0.08), 0.4, D / 2 + 0.02, 0.24, H - 0.4, 0.08, t);
  });
  mansard(k, 0, H + 0.13, 0, w + 0.3, d + 0.3, 1.5, 0.62, roof, '#76829a');
  k.at(0, H + 0.2, d / 2 + 0.02, 0, () => { k.box(0, 0, 0, 1.3, 1.15, 0.4, t); k.gable(0, 1.15, 0, 1.6, 0.6, 0.6, roof); k.lit(o.town ? dusk() : o.lit ? 0.45 : 0, () => k.box(0, 0.2, 0.2, 0.6, 0.8, 0.06, o.lit ? warm : day)); });
  if (o.tower) k.at(w / 2 - 0.5, 0, d / 2 - 0.5, 0, () => {
    k.cyl(0, 0, 0, 1.05, 1.1, H + 1.2, 8, c); k.cyl(0, H + 1.2, 0, 1.3, 1.2, 0.2, 8, t); k.cyl(0, H + 1.4, 0, 0, 1.3, 2, 8, roof); k.ball(0, H + 3.45, 0, 0.17, C.gold, { detail: 0 });
    for (let f = 0; f <= fl; f++) for (const a of [0.2, 1.4]) k.at(0, 0.9 + f * fh, 0, a, () => k.lit(o.lit ? 0.45 : o.town ? dusk() : 0, () => k.box(0, 0, 1.03, 0.4, 0.8, 0.1, o.lit ? warm : day)));
  });
  return H + 1.7;
}

/* ---------- 1 Gastein Waterfall, 18 x 16 ---------- */
/* As in the photographs: the water squeezes through under an old stone bridge, then fans out over dark stepped slabs, broken into many strands. */
const FALL_H = [8.6, 8.6, 8.6, 8.6, 8.6, 8.6], FALL_W = [3.2, 3.5, 3.8, 4.05, 4.25, 4.45], FALL_BASE = -0.35, fallX = (z) => 0.2 + Math.sin(z * 0.75) * 0.55;
/* the slabs from the lip to the pool, height from 0 to 1 */
const FALL_P = [[-7.1, 1], [-6.4, 0.97], [-5.9, 0.82], [-5.2, 0.77], [-4.6, 0.58], [-3.8, 0.52], [-3.2, 0.3], [-2.4, 0.24], [-1.5, 0], [9, 0]], FALL_END = -1.2;
const fallV = (z) => clamp01((z + 7.1) / (FALL_END + 7.1)), fallHalf = (s, z) => mix(1.3, FALL_W[s], Math.pow(smooth(-7, FALL_END - 0.8, z), 0.62));
const fallY = (s, z) => { let i = 0; while (i < FALL_P.length - 2 && FALL_P[i + 1][0] < z) i++; const [a, p] = FALL_P[i], [b, q] = FALL_P[i + 1]; return FALL_BASE + (FALL_H[s] - FALL_BASE) * mix(p, q, clamp01((z - a) / (b - a))); };
/* the slabs at u (-1 = left edge of the fan, 1 = right edge): the steps are ragged, the edges hang lower, a rib of rock parts a thin strand on the right */
function fallBed(s, u, z) {
  const v = fallV(z), e = Math.sin(v * Math.PI), y = fallY(s, z + (Math.sin(u * 4.1 + 0.6) * 0.42 + Math.sin(u * 9.7) * 0.2) * e);
  return Math.max(FALL_BASE, y - 0.9 * u * u * e) + 0.75 * e * Math.max(0, 1 - Math.abs(u - 0.62) / 0.16);
}
const fallWet = (s, u, z) => { const v = fallV(z), rib = Math.abs(u - 0.62) < 0.1 && v > 0.16; return !rib && 0.5 + 0.5 * Math.sin(u * 10.5 + 1.2 * Math.sin(v * 6 + u * 3) + 0.7) > mix(-0.1, 0.4 - s * 0.055, smooth(0.12, 0.5, v)); };
/* Above the rock the stream comes down a gully of the mountain: Brook in tools/outskirts.py makes it, from this height on. */
const BACK = { half: 9, len: 50, foot: -7.1 };
function fallRock(s) {
  const Ht = FALL_H[s];
  return (x, z) => {
    const w = fallHalf(s, z), d = Math.abs(x - fallX(z)), side = Ht * (x < 0 ? 1.08 : 1.1) * (1 - smooth(-5.9, 0.2, z)) + bump(x, z) * 0.9, bed = fallY(s, z) - 1.3, env = 1 - smooth(5.9, 8.2, Math.abs(x) + bump(z, x) * 0.4);
    return mix(bed, side, smooth(w - 0.1, w + 0.75, d)) * env - 0.02;
  };
}
/* The waterfall belongs to nobody: no fence, no gate, no queue. It comes down from the mountain, fills a pool, and its stream
   runs under the street in the middle of town into the river (the channel itself is plan.stream). More stars: more water, a finer bridge, places to look from. */
const FALLS_STREET = -0.15;   // which way the street runs there
const FALLS = { x: 20, z: -36, ry: -0.25, road: 13.8 };
function buildFalls(k, look, out = {}) {
  const s = Math.max(0, look), H = fallRock(s), w = FALL_W[s], stone = s >= 5 ? '#e9e6dc' : GA.stone, iron = '#3f4a5e', wetRock = ['#838b9b', '#767e90', '#8f97a6', '#7c8a86']; out.move = out.move || null;
  field(k, -8.3, 8.3, 20, -7.8, 2, 13, H, (x, y, z, up) => up > 0.66 && Math.abs(x - fallX(z)) > fallHalf(s, z) + 0.4 ? (k.rand() < 0.5 ? GA.moss : GA.mossD) : k.rand() < 0.3 ? GA.rock : k.rand() < 0.55 ? GA.rockD : wetRock[0]);
  /* the wood closes in on both sides */
  for (const [x, z, q] of [[-5, -6.2, 0.95], [-6.7, -5.4, 0.8], [-5.2, -4, 0.85], [-6.5, -3, 0.7], [-5.3, -1.6, 0.6], [4.6, -6.3, 1], [6.3, -5.7, 0.85], [5.1, -4.3, 0.8], [6.6, -3.6, 0.75], [5.4, -2, 0.62], [7.1, -1.7, 0.55]]) k.fir(x, z, q, H(x, z) - 0.2);
  for (const [x, z, q] of [[-4.6, -2.8, 0.8], [-5.9, -0.6, 0.9], [4.7, -3.1, 0.75], [6.2, -0.7, 0.85]]) k.ball(x, H(x, z) + q * 0.3, z, q, k.rand() < 0.5 ? GA.moss : GA.mossD, { detail: 0, sy: 0.7, ry: x });
  /* dark slabs, and the water on them in strands, white where it drops */
  const nu = 22, zs = []; for (let i = 0; i <= 21; i++) zs.push(mix(FALL_END, -7.1, i / 21));
  const P = (i, j, up) => { const z = zs[i], u = j / nu * 2 - 1, r = Math.sin(i * 12.9 + j * 78.2) * 43758.5, q = (r - Math.floor(r) - 0.5) * (i && i < 21 ? 1 : 0); return [fallX(z) + (u + q * 0.05) * fallHalf(s, z), fallBed(s, u, z) + up + (up ? 0 : q * 0.08), z + (up ? 0.26 : 0)]; }, ao = k.ao;
  for (let i = 0; i < 21; i++) for (let j = 0; j < nu; j += 2) k.quad(P(i + 1, j, 0), P(i, j, 0), P(i, j + 2, 0), P(i + 1, j + 2, 0), wetRock[(i * 3 + j) % 4]);
  k.ao = false; k.glow = s >= 4 ? 0.2 : 0.12;
  for (let i = 0; i < 21; i++) for (let j = 0; j < nu; j++) {
    const u = (j + 0.5) / nu * 2 - 1, z = (zs[i] + zs[i + 1]) / 2; if (!fallWet(s, u, z)) continue;
    const steep = (fallBed(s, u, zs[i + 1]) - fallBed(s, u, zs[i])) / (zs[i] - zs[i + 1]) > 1; k.quad(P(i + 1, j, 0.26), P(i, j, 0.26), P(i, j + 1, 0.26), P(i + 1, j + 1, 0.26), steep ? ((j * 7 + (i >> 2)) % 3 ? '#ffffff' : GA.fall) : (j + i) % 3 ? '#eaf8fe' : '#c4ecf9');      // still: ripples would tear the steps apart
  }
  k.glow = 0; k.ao = ao;
  for (let i = 0; i < 13; i++) { const u = i / 6 - 1; if (Math.abs(u - 0.62) > 0.1) k.ball(fallX(FALL_END) + u * w, FALL_BASE + 0.22, FALL_END + 0.1 + (i % 2) * 0.28, 0.32 + (i % 3) * 0.1, '#ffffff', { detail: 0, sy: 0.6 }); }
  /* foam that rides the water all the way down, and on through the town */
  if (out.move) {
    const c = Math.cos(FALLS.ry), n = Math.sin(FALLS.ry), stream = STREAM.slice(1).map(([x, z, , y]) => { const dx = x - FALLS.x, dz = z - FALLS.z; return [c * dx - n * dz, y + 0.08, n * dx + c * dz]; });
    [-0.72, -0.4, -0.06, 0.3, 0.86].forEach((u, i) => mover(k, out, { mode: 'fall', n: 22 + s * 3, sec: 25 + i * 1.7, off: i * 0.013, pts: [...zs.slice().reverse().map((z) => [fallX(z) + u * fallHalf(s, z), fallBed(s, u, z) + 0.36, z + 0.14]), ...stream.map(([x, y, z]) => [x + u * 1.3, y, z])] }, (q) => { q.ao = false; q.glow = 0.22; q.ball(0, 0, 0, 0.15, '#ffffff', { detail: 0, sx: 0.9, sy: 1.5 }); q.ball(0.2, 0.05, 0.05, 0.1, GA.fall, { detail: 0 }); q.glow = 0; q.ao = true; }));
    out.jets = [-1, 0, 1].map((i) => [fallX(-1.3) + i * w * 0.62, 0, -0.8, i * 0.5, 0.7, 0.4 + s * 0.09, 6 + s]);
  }
  /* the big mossy boulder in front of the fan, and smaller ones in the pool and on its banks */
  k.ball(2.5, 0.1, 0.7, 1.15, GA.rock, { detail: 0, sx: 1.25, sy: 0.85, ry: 0.5, rz: 0.25 }); k.ball(2.75, 0.72, 0.5, 0.75, GA.moss, { detail: 0, sx: 1.2, sy: 0.4, ry: 0.5 });
  for (const [x, z, r] of [[-3.5, 0.9, 0.8], [-2.6, 1.7, 0.5], [3.3, 1.9, 0.55], [-3.9, 2.1, 0.45], [0.3, 1.3, 0.34], [1.3, 5.2, 0.36], [-0.9, 7.6, 0.34], [-1.5, 5.6, 0.3]]) k.ball(x, -0.15, z, r, r > 0.5 ? GA.rock : x > 0 ? GA.rockL : GA.rockD, { detail: 0, sx: 1.2, sy: 0.8, ry: x });
  /* the old bridge over the lip of the falls */
  {
    const z = -6.55, y = 9.25, L = 5.6; k.at(fallX(z), 0, z, -0.05, () => {
      for (const e of [-1, 1]) { k.arch(0, y - 1.9, e * 0.7, L, 2.7, 0.3, 3.1, 2.1, e > 0 ? stone : GA.stoneD, { seg: 9 }); k.box(0, y + 1.3, e * 0.7, L + 0.2, 0.14, 0.42, '#d8d5ca'); }
      k.box(0, y + 0.55, 0, L, 0.2, 1.3, GA.stoneD); for (const x of [-1.9, 1.9]) k.lamp(x, 0.7, 0.9, y + 1.42);
    });
  }
  /* the stone bridge that carries the street */
  k.at(0, 0, FALLS.road, FALLS_STREET, () => {
    for (const e of [-1, 1]) {
      const z = e * 3.22, L = 7.6; k.arch(0, -1.5, z, L, 1.6, 0.34, 4, 1.35, e > 0 ? stone : GA.stoneD, { seg: 9 }); k.box(0, 0.06, z, L, 0.56, 0.34, stone); k.box(0, 0.62, z, L + 0.2, 0.12, 0.5, s >= 5 ? '#fffaf0' : '#d8d5ca');
      for (const x of [-L / 2, L / 2]) { k.box(x, 0, z, 0.66, 0.95, 0.66, stone); k.box(x, 0.95, z, 0.8, 0.12, 0.8, '#d8d5ca'); if (s >= 2) k.lamp(x, z, 1.7, 1.05); }
      if (s >= 1) for (let i = 0; i < 4; i++) { const x = (i - 1.5) * 1.7; k.box(x, 0.5, z + e * 0.34, 1.1, 0.26, 0.3, GA.woodD); k.ball(x - 0.25, 0.84, z + e * 0.34, 0.24, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 1.3 }); k.ball(x + 0.28, 0.82, z + e * 0.34, 0.22, i % 2 ? GA.ger : '#ffffff', { detail: 0, sx: 1.3 }); }
    }
  });
  /* benches, then a terrace by the pool, a lookout beside the falls, a footbridge in the spray */
  if (s >= 1) { k.bench(-4.6, 7.6, 1.3); k.bench(4.8, 7.2, -1.2); }
  if (s >= 2) {
    const x = 5.6, z = 2.6; k.box(x, 0.02, z, 3.6, 0.34, 4.6, GA.stone); k.box(x, 0.36, z, 3.8, 0.1, 4.8, GA.woodL); k.rail(x - 1.8, z - 2.3, x - 1.8, z + 2.3, 0.46, 0.62, s >= 4 ? iron : GA.woodD, { gap: 0.8, post: 0.1, cap: 0.1, capW: 0.14, capColor: s >= 5 ? '#e9e6dc' : undefined }); k.rail(x - 1.8, z - 2.3, x + 1.8, z - 2.3, 0.46, 0.62, s >= 4 ? iron : GA.woodD, { gap: 0.8, post: 0.1, cap: 0.1, capW: 0.14 }); k.at(0, 0.36, 0, 0, () => k.bench(x + 1, z, -Math.PI / 2));
  }
  if (s >= 3) {
    const bz = 3.6, L = 7.4, by = 0.95; for (const d of [-0.55, 0.55]) k.arch(0, -0.7, bz + d, L, by + 0.7, 0.24, 5.4, 1.35, d > 0 ? stone : GA.stoneD, { seg: 9 }); k.box(0, by, bz, L, 0.18, 1.5, '#d8d5ca'); for (const d of [-0.68, 0.68]) k.rail(-L / 2, bz + d, L / 2, bz + d, by + 0.18, 0.5, s >= 4 ? iron : GA.woodD, { gap: 0.7, post: 0.09, cap: 0.09, capW: 0.15, capColor: s >= 5 ? '#e9e6dc' : undefined }); for (let i = 0; i < 3; i++) for (const e of [-1, 1]) if (e < 0 || s < 2) k.box(e * (L / 2 + 0.3 + i * 0.36), 0, bz, 0.38, by - 0.05 - i * 0.3, 1.4, stone);
  }
  if (s >= 4) {
    const x = -5.6, z = 1.3, y = 1.15; for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(x + a, 0, z + b, 0.22, y, 0.22, GA.woodD); k.box(x, y, z, 2.7, 0.18, 2.7, GA.woodL); for (const [a, b, c, d] of [[1.25, -1.25, 1.25, 1.25], [-1.25, -1.25, 1.25, -1.25], [-1.25, -1.25, -1.25, 1.25]]) k.rail(x + a, z + b, x + c, z + d, y + 0.16, 0.6, GA.woodD, { gap: 0.8, post: 0.1, cap: 0.1, capW: 0.14 }); for (let i = 0; i < 3; i++) k.box(x, 0, z + 1.55 + i * 0.36, 1.3, y - 0.1 - i * 0.36, 0.38, GA.wood);
    for (const q of [-2.4, 2.8]) k.mark(q, 1.4, 0.4, '#8fd8ff', 1.3); k.mark(0, 6, -4, '#8fd8ff', 1.1);
  }
  if (s >= 5) { ['#ff8f8f', '#ffc97a', '#fff0a0', '#9fe3ae', '#93cdfb'].forEach((c, i) => { const r = 3.3 - i * 0.1, P = arcPts(0, 0, r, r, 0.35, Math.PI - 0.35, 14); k.glow = 0.12; for (let j = 0; j < 14; j++) k.beam([P[j][0] - 0.6, P[j][1] - 0.9, 0.1], [P[j + 1][0] - 0.6, P[j + 1][1] - 0.9, 0.1], 0.09, c, 0.04); k.glow = 0; }); for (const e of [-1, 1]) gardenBed(k, e * 4.9, 9.3, 2.2, 0.9, 7, [GA.ger, '#fff', C.pink]); }
}

/* ---------- 2 Rock spa, 20 x 18 ---------- */
function steam(k, out, x, y, z, i = 0) {
  mover(k, out, { mode: 'puff', n: 5, sec: 5.5 + i * 0.6, off: i * 0.17, pts: [[x, y, z], [x + 0.25, y + 1.2, z - 0.1], [x - 0.1, y + 2.6, z - 0.3]] }, (q) => { q.ao = false; q.glow = 0.12; q.ball(0, 0, 0, 0.42, '#ffffff', { detail: 1, sy: 0.8 }); q.ball(0.34, 0.1, 0.1, 0.28, '#f1f8fc', { detail: 0 }); q.glow = 0; q.ao = true; });
}
function thermePool(k, x, z, rx, rz, s, n) {
  k.cyl(x, 0.03, z, rx + 0.45, rx + 0.45, 0.3, 22, s >= 4 ? '#f3efe4' : s === 1 ? GA.stoneD : GA.stone, { sz: (rz + 0.45) / (rx + 0.45) }); pool(k, x, z, rx, rz, 0, 6.283, 0.38, 20, 4); rim(k, arcPts(x, z, rx + 0.12, rz + 0.12, 0, 6.283, 22), 0.2, 0.28, 0.3, s >= 5 ? '#fffaf0' : s >= 3 ? '#e2dfd4' : GA.stoneD);
  if (s >= 4) k.mark(x, 0.7, z, '#6fe0ff', 0.8);
  for (let i = 0; i < n; i++) { const a = i * 2.4 + 0.5, q = 0.35 + (i % 3) * 0.17; bather(k, x + Math.cos(a) * rx * q, 0.44, z + Math.sin(a) * rz * q, i); }
}
function buildTherme(k, s, out) {
  plaza(k, 'therme', s); const Ht = [0, 4.4, 4.8, 5.4, 6.2, 6.8][s], H = (x, z) => (Ht * (0.8 + 0.2 * Math.sin(x * 0.55 + 1)) + bump(x, z) * 0.6) * (1 - smooth(-5.8, -2.8, z)) * (1 - smooth(6.6, 9.3, Math.abs(x) + bump(z, x) * 0.4)) * smooth(-8.8, -7.7, z) - 0.02;
  field(k, -9.4, 9.4, 18, -8.8, -2.6, 7, H, (x, y, z, up) => up > 0.72 && y > 1 ? (k.rand() < 0.5 ? GA.moss : GA.mossD) : k.rand() < 0.35 ? GA.rockL : k.rand() < 0.5 ? GA.rock : GA.rockD);
  for (const [x, z, q] of [[-7, -6.8, 0.8], [-1.6, -7, 0.9], [2.4, -6.9, 0.75], [6.8, -6.8, 0.95]]) k.fir(x, z, q, H(x, z) - 0.15); out.h = Ht + 2.6;
  /* the spring that falls out of the rock */
  const sx = 4.8, sw = 0.45 + s * 0.09, fy = (t) => mix(Ht * 0.72, 0.42, t), fz = (t) => mix(-4.2, -2.1, Math.sqrt(t)); k.ao = false; k.glow = 0.2;
  for (let i = 0; i < 6; i++) { const a = i / 6, b = (i + 1) / 6; for (let j = 0; j < 2; j++) k.quad([sx + (j - 1) * sw, fy(a), fz(a)], [sx + (j - 1) * sw, fy(b), fz(b)], [sx + j * sw, fy(b), fz(b)], [sx + j * sw, fy(a), fz(a)], (i + j) % 2 ? '#ffffff' : GA.fall); } k.glow = 0; k.ao = true;
  mover(k, out, { mode: 'fall', n: 7, sec: 1.5, pts: Array.from({ length: 8 }, (_, i) => [sx, fy(i / 7) + 0.1, fz(i / 7) + 0.12]) }, (q) => { q.ao = false; q.glow = 0.24; q.ball(0, 0, 0, 0.2, '#ffffff', { detail: 0, sy: 1.5 }); q.glow = 0; q.ao = true; });
  if (s === 1) {
    thermePool(k, 3.6, 0.2, 3.2, 2.1, 1, 1); steam(k, out, 3, 0.5, 0.2, 0); k.at(-4.2, 0.1, -0.6, 0.12, () => chalet(k, 4.4, 3.4, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.3, balcony: false, chimney: false }));
    k.box(-1.2, 0.1, 3, 0.16, 1.8, 0.16, GA.woodD, { rz: 0.1 }); k.box(-1.2, 1.5, 3.08, 1.5, 0.6, 0.1, GA.wood, { rz: 0.16 }); k.rubble(-6.6, 3.2, 1.4, 8, GA.rockD); k.bush(7.6, 3.2, 1.2); k.bush(-7.4, 5.4, 1); k.cyl(-1.6, 0.1, 0.8, 0.36, 0.3, 0.7, 8, GA.wood); return;
  }
  /* the bath house: a low hall of wood and glass against the rock, with green roofs */
  const w = [0, 0, 7.4, 9, 10.2, 10.8][s], d = 4.6, h = [0, 0, 2.7, 3.2, 3.5, 3.7][s], hx = -3.9, hz = -2.2;
  const hall = (x, z, w, d, h, y0 = 0.1) => k.at(x, y0, z, 0, () => {
    k.box(0, 0, 0, w + 0.3, 0.3, d + 0.3, GA.stoneD); k.box(0, 0.3, 0, w, h, d, s >= 4 ? '#d9eef5' : '#cfe3ea');
    for (const [ry, L, D] of [[0, w, d], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => {
      const n = Math.round(L / 1.2); for (let i = 0; i <= n; i++) k.box(-L / 2 + i * L / n, 0.3, D / 2 + 0.05, 0.2, h, 0.2, s >= 4 ? GA.woodL : GA.wood);
      for (let i = 0; i < n; i++) k.lit(s >= 4 ? (i % 3 === 1 ? 0.45 : 0.28) : k.inner && dusk(0.03, 0.5), () => k.box(-L / 2 + (i + 0.5) * L / n, 0.55, D / 2 + 0.03, L / n - 0.24, h - 0.6, 0.06, s >= 4 ? (i % 3 === 1 ? '#fff0b8' : '#a8e4f4') : '#8fc9dd')); k.box(0, h - 0.02, D / 2 + 0.06, L, 0.24, 0.22, GA.woodD);
    });
    k.box(0, h + 0.3, 0, w + 1.5, 0.26, d + 1.5, GA.woodL); k.box(0, h + 0.56, 0, w + 1.1, 0.12, d + 1.1, s >= 3 ? GA.moss : '#a5a294');
  });
  hall(hx, hz, w, d, h); k.box(hx, 0.1, hz + d / 2 + 0.12, 1.5, 1.95, 0.16, GA.woodD); k.box(hx, 0.1, hz + d / 2 + 0.6, 2, 0.14, 1, GA.stone);
  if (s >= 4) {
    hall(hx - 0.8, hz - 0.3, w * 0.58, d * 0.76, 2, h + 0.62);
    if (s >= 5) { const y = h + 3.3; k.lit(0.3, () => k.dome(hx - 0.8, y - 0.1, hz - 0.3, 1.7, 1.5, 10, '#bfeefb')); domeRibs(k, hx - 0.8, y - 0.1, hz - 0.3, 1.74, 1.54, 10, C.gold, 0.1); k.ball(hx - 0.8, y + 1.6, hz - 0.3, 0.2, C.gold, { detail: 0 }); out.h = Math.max(out.h, y + 2.2); }
    for (const x of [1.4, 4]) k.pot(hx + x, h + 0.72, hz + 1.8, 0.8, GA.ger);
  }
  const P = [0, 0, [3.3, 2.1, 3], [3.8, 2.5, 5], [4, 2.7, 6], [4, 2.8, 7]][s]; thermePool(k, 4.3, 0.9, P[0], P[1], s, P[2]); steam(k, out, 3.4, 0.6, 0.7, 0); steam(k, out, 5.6, 0.6, 1.3, 1); if (s >= 3) steam(k, out, 4.4, 0.6, -0.5, 2);
  if (s >= 3) { thermePool(k, -4.2, 3.4, 2.3, 1.25, s, 2); steam(k, out, -4.2, 0.6, 3.4, 3); parasol(k, -7.4, 3, '#4aa8c8'); lounger(k, -8, 4.2, 0.3); lounger(k, -7.1, 4.6, 0.3); } else { lounger(k, -5.6, 3.6, 0.2); lounger(k, -4.3, 3.6, 0.2); parasol(k, -4.95, 3, '#4aa8c8'); k.bush(-7.8, 3.4, 1.1); }
  lounger(k, 8.7, 3.4, -0.6); if (s >= 3) { lounger(k, 7.8, 4.5, -0.4); parasol(k, 8.8, 4.6, C.gold); }
  if (s >= 4) { /* a slide from the rock into the pool */
    const T = Array.from({ length: 19 }, (_, i) => { const t = i / 18; return [8.2 - Math.sin(t * 5.6) * 1.15 - t * 1.1, mix(4.5, 0.75, t), -3.6 + t * 3.8]; });
    for (let i = 0; i < 18; i++) { k.beam(T[i], T[i + 1], 0.62, i % 2 ? '#ff9a3c' : '#ffb84d', 0.2); for (const e of [-0.32, 0.32]) k.beam([T[i][0] + e, T[i][1] + 0.12, T[i][2]], [T[i + 1][0] + e, T[i + 1][1] + 0.12, T[i + 1][2]], 0.12, '#ff7d2e'); }
    for (const i of [2, 8, 13]) k.cyl(T[i][0], 0.1, T[i][2], 0.1, 0.12, T[i][1] - 0.1, 6, '#e9eef2'); k.box(8.2, 0.1, -4.1, 0.2, 4.4, 0.2, GA.woodD); k.box(8.2, 4.4, -4.2, 1.3, 0.14, 1.3, GA.woodL);
  }
  if (s >= 5) {
    for (const e of [-1, 1]) { gardenBed(k, e * 5.4 + 0.4, 6.9, 2.6, 0.9, 8, ['#fff', C.pink, '#8fd3ff']); k.flag(e * 8.2, 0.1, 5.9, 3.2, '#2f9fc8', { stripe: '#ffffff', w: 1 }); }
    for (const [x, z] of [[2, -0.8], [6.6, 2.3]]) out.jets.push([x, 0.5, z, 0, 0, 1.1, 9]);
  }
  k.lamp(0.2, 6.2);
}

/* ---------- 3 Haus Hirt, 17 x 15 ---------- */
function hirtSign(k, w, y, z, gold) { k.box(0, y, z, w, 0.86, 0.14, gold ? '#4a3220' : GA.woodD); k.ao = false; k.lit(0.3, () => lettering(k, 'HAUS HIRT', 0, y + 0.15, z + 0.1, 0.11, gold ? C.gold : '#fff3d6')); k.ao = true; }
/* A stag, the sign of the valley. */
function stag(k, x, y, z, s, c, ry = 0) {
  k.at(x, y, z, ry, () => {
    k.box(0, 0.8, 0, 0.42, 0.5, 1.15, c); k.box(0, 1.15, 0.6, 0.26, 0.75, 0.3, c, { rx: 0.3 }); k.box(0, 1.8, 0.92, 0.24, 0.26, 0.5, c, { rx: 0.15 }); k.box(0, 1.15, -0.62, 0.14, 0.2, 0.12, '#fff3d6');
    for (const e of [-1, 1]) { for (const f of [0.42, -0.42]) k.box(e * 0.14, 0, f, 0.11, 0.85, 0.12, c); k.beam([e * 0.08, 2.05, 0.8], [e * 0.5, 2.7, 0.62], 0.08, c); k.beam([e * 0.3, 2.38, 0.72], [e * 0.28, 2.8, 0.92], 0.07, c); k.beam([e * 0.5, 2.7, 0.62], [e * 0.36, 3.1, 0.72], 0.07, c); k.beam([e * 0.5, 2.7, 0.62], [e * 0.78, 3, 0.55], 0.07, c); }
  }, s);
}
/* Haus Hirt as it stands above Bad Gastein: a white country house of 1924 under a wide hipped roof of dark shingles, and in front
   of it the wing of dark timber with larch windows, an iron balcony, white letters and a wooden sun deck. */
const HIRT = { white: '#f7f2e8', roof: '#5d5049', roofL: '#6d5e55', timber: '#4b3429', timberL: '#5c4133', larch: '#d08a4a', iron: '#2f4a44', copper: '#c9764a', brick: '#a8553f', deck: '#c99a63', deckD: '#a9794a' };
function hirtWindow(k, x, y, z, w, h, frame, on, bars) {
  k.box(x, y, z, w + 0.2, h + 0.2, 0.1, frame); k.lit(on ? 0.45 : k.inner && dusk(0.03, 0.6), () => k.box(x, y + 0.1, z + 0.03, w, h, 0.1, on ? '#ffe09a' : '#5b7890'));
  if (bars) { k.box(x, y + 0.1, z + 0.07, 0.07, h, 0.08, frame); if (bars > 1) k.box(x, y + 0.1 + h * 0.62, z + 0.07, w, 0.07, 0.08, frame); }
}
function hirtChair(k, x, z, ry, fur) {
  k.at(x, 0.42, z, ry, () => { k.box(0, 0.26, 0.05, 0.62, 0.08, 0.7, HIRT.larch, { rx: 0.12 }); k.box(0, 0.28, -0.36, 0.6, 0.8, 0.08, HIRT.larch, { rx: -0.35 }); for (const d of [-0.36, 0.36]) { k.box(d, 0.5, 0.02, 0.14, 0.06, 0.8, HIRT.deckD); k.box(d, 0, 0.34, 0.08, 0.5, 0.08, HIRT.deckD); } if (fur) k.box(0, 0.36, -0.3, 0.44, 0.74, 0.14, '#fdf6e6', { rx: -0.35 }); });
}
function buildHirt(k, s, out) {
  plaza(k, 'hirt', s); const fir = (x, z, q) => k.fir(x, z, q, 0.08), H = HIRT, old = s === 1, trim = s >= 5 ? C.gold : '#fffaf0';
  const lit = [0, 0, 0, 0.25, 0.55, 0.8][s], on = () => lit > 0 && k.rand() < lit, W = [0, 8, 8.6, 9.6, 10.2, 10.6][s], D = 6, hx = 1.6, hz = -3.6, fl = s >= 4 ? 3 : 2, fh = 1.72, top = 0.5 + fl * fh, white = old ? '#dcd3bf' : H.white, roof = old ? '#7a6e64' : H.roof;
  /* the white house */
  k.at(hx, 0.1, hz, 0, () => {
    k.box(0, 0, 0, W + 0.2, 0.5, D + 0.2, GA.stoneD); k.box(0, 0.5, 0, W, fl * fh, D, white);
    for (const [ry, L, B] of [[0, W, D], [Math.PI / 2, D, W], [Math.PI, W, D], [-Math.PI / 2, D, W]]) k.at(0, 0, 0, ry, () => {
      const n = Math.round(L / 1.7); for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) {
        const x = -L / 2 + (i + 0.5) * L / n, y = 0.5 + f * fh + 0.36; hirtWindow(k, x, y, B / 2 + 0.01, 0.52, 0.8, old ? '#b9ab92' : '#fffaf0', on(), 1);
        for (const e of [-1, 1]) if (!old || (i + f) % 3) k.box(x + e * 0.5, y, B / 2 + 0.02, 0.26, 0.98, 0.09, old ? '#6f7d6a' : '#2f5a4a');
        if (s >= 3 && f && !(i % 2)) { k.box(x, y - 0.1, B / 2 + 0.16, 0.8, 0.18, 0.24, H.timber); k.ball(x, y + 0.14, B / 2 + 0.18, 0.18, i % 4 ? C.pink : GA.ger, { detail: 0, sx: 2.1 }); }
        if (old && (i + f) % 3 === 0) k.box(x, y + 0.3, B / 2 + 0.12, 1, 0.14, 0.08, GA.woodD, { rz: 0.4 });
      }
    });
    /* wide eaves of dark beams, then the shingles, in two pitches */
    k.box(0, top - 0.02, 0, W + 1.9, 0.26, D + 1.9, H.timber); k.hip(0, top + 0.24, 0, W + 2.1, 3.1, D + 2.1, roof); if (!old) for (const q of [0.2, 0.42, 0.64]) k.hip(0, top + 0.24 + 3.1 * q, 0, (W + 2.1) - (D + 2.1) * q + 0.16, 0.14, (D + 2.1) * (1 - q) + 0.16, H.roofL);
    const ridge = (W - D) / 2; k.box(0, top + 3.26, 0, ridge * 2 + 0.3, 0.16, 0.3, s >= 5 ? C.goldDark : H.timber); if (s >= 5) for (const e of [-1, 1]) k.ball(e * ridge, top + 3.6, 0, 0.2, C.gold, { detail: 0 });
    /* long, low dormers */
    if (s >= 3) for (const x of s >= 4 ? [-1.9, 1.9] : [0]) { k.box(x, top + 0.62, 2.35, 2.3, 1.05, 2, H.timber); hirtWindow(k, x - 0.5, top + 0.74, 3.36, 0.66, 0.6, trim, on(), 0); hirtWindow(k, x + 0.5, top + 0.74, 3.36, 0.66, 0.6, trim, on(), 0); k.box(x, top + 1.68, 2.3, 2.8, 0.14, 2.9, H.roofL, { rx: 0.16 }); }
    /* a chimney of brick and one clad in copper */
    k.box(ridge * 0.4, top + 1.6, -1.5, 0.74, 2, 0.62, old ? '#8f6a5c' : H.brick); k.box(ridge * 0.4, top + 3.6, -1.5, 0.92, 0.14, 0.8, GA.stoneD);
    if (!old) { k.box(W / 2 - 1, top + 0.8, 1, 0.8, 2, 0.6, H.copper); k.box(W / 2 - 1, top + 2.8, 1, 1.02, 0.2, 0.82, '#fffaf0'); }
    if (s >= 2) k.flag(-ridge - 0.4, top + 2.6, -0.4, 2.7, C.red, { stripe: '#ffffff', w: 1.3 });
    if (old) for (const [x, z, q] of [[-2.2, 2.7, 0.3], [1.6, 3, -0.5]]) k.box(x, top + 1, z, 1.7, 0.1, 1.2, '#3f3833', { rx: 0.72, ry: q * 0.2 });
  }); out.h = top + 4;
  if (old) { k.rubble(-3.6, 1.6, 2, 12, GA.stoneD); for (let i = 0; i < 4; i++) k.box(-3.8, 0.1 + i * 0.16, 2.8, 3 - i * 0.4, 0.14, 0.7, i % 2 ? H.timberL : H.timber, { ry: 0.1 * i }); k.at(3.8, 0.12, 3.2, 0.25, () => hirtSign(k, 4.4, 0.2, 0)); for (const [x, z, q] of [[-6.6, -1, 1.4], [6.6, 0.8, 1.2], [-6.4, 3, 1]]) k.bush(x, z, q); fir(-6.6, -5, 1.15); fir(7.4, -5.6, 0.9); return; }
  /* the timber wing */
  const two = s >= 3, x0 = -7.2, x1 = 2.4, xm = -2.5, zf = 1.5, zb = -1.6, wh = two ? 3.9 : 2.2, cz = (zf + zb) / 2, dz = zf - zb;
  k.box((x0 + x1) / 2, 0.1, cz, x1 - x0, wh, dz, H.timber); for (let y = 0.5; y < wh; y += 0.42) { k.box((x0 + x1) / 2, y, cz, x1 - x0 + 0.05, 0.05, dz + 0.05, H.timberL); } k.box((x0 + x1) / 2, wh + 0.08, cz, x1 - x0 + 0.3, 0.2, dz + 0.3, s >= 5 ? C.goldDark : '#3b2a22'); k.box((x0 + x1) / 2, wh + 0.26, cz, x1 - x0 - 0.2, 0.06, dz - 0.2, '#8f9a8a');
  for (let i = 0; i < 3; i++) hirtWindow(k, x0 + 0.85 + i * 1.5, 0.22, zf + 0.02, 1.16, 1.5, '#fffaf0', on(), 2);       // glass doors of the restaurant
  if (two) {
    for (let i = 0; i < 3; i++) hirtWindow(k, x0 + 0.85 + i * 1.5, 2.22, zf + 0.02, 1.05, 1.42, H.larch, on(), 1);
    k.box((x0 + xm) / 2, 2.02, zf + 0.62, xm - x0 + 0.1, 0.14, 1.26, '#3b2a22'); k.rail(x0, zf + 1.18, xm, zf + 1.18, 2.14, 0.62, H.iron, { gap: 0.32, post: 0.05, cap: 0.07, capW: 0.09, capColor: s >= 5 ? C.gold : H.iron }); for (const x of [x0, xm]) k.rail(x, zf + 0.1, x, zf + 1.18, 2.14, 0.62, H.iron, { gap: 0.36, post: 0.05, cap: 0.07, capW: 0.09 });
    for (const x of [x0 + 0.1, xm - 0.1]) k.box(x, 0.1, zf + 1.1, 0.14, 1.95, 0.14, H.timber); if (s >= 4) for (const e of [0, 1]) k.quad([x0 + e * 2.36, 3.94, zf + 0.1], [x0 + e * 2.36 + 2.2, 3.94, zf + 0.1], [x0 + e * 2.36 + 2.2, 3.5, zf + 1.5], [x0 + e * 2.36, 3.5, zf + 1.5], '#fffaf0');
    for (let i = 0; i < 4; i++) k.ball(x0 + 0.6 + i * 1.15, 2.84, zf + 1.24, 0.2, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 1.6 });
    /* its name in big white letters */
    k.ao = false; k.lit(0.3, () => { lettering(k, 'HOTEL', 0, 3.12, zf + 0.08, 0.075, s >= 5 ? C.gold : '#ffffff'); lettering(k, 'HAUS HIRT', 0, 2.2, zf + 0.08, 0.108, s >= 5 ? C.gold : '#ffffff'); }); k.ao = true;
  }
  if (s >= 4) { k.box(x1 + 0.2, 1.9, zf - 1, 0.9, 1.3, 1.5, H.timberL); k.lit(0.4, () => k.box(x1 + 0.68, 2.15, zf - 1, 0.06, 0.8, 0.9, '#ffe09a')); }
  /* tables in front of the restaurant */
  for (let i = 0; i < 3; i++) { const x = x0 + 0.9 + i * 1.6, z = zf + (two ? 2 : 1.4); k.box(x, 0.72, z, 0.95, 0.08, 0.6, H.larch); k.box(x, 0.1, z, 0.1, 0.62, 0.4, H.deckD); for (const e of [-1, 1]) { k.box(x, 0.1, z + e * 0.56, 0.8, 0.38, 0.3, H.deckD); } }
  /* the sun deck */
  const dx = 5, dw = 5.2, d0 = -0.4, d1 = 4; k.box(dx, 0.1, (d0 + d1) / 2, dw, 0.32, d1 - d0, H.deck); for (let i = 1; i < 9; i++) k.box(dx - dw / 2 + i * dw / 9, 0.41, (d0 + d1) / 2, 0.05, 0.03, d1 - d0, H.deckD);
  k.rail(dx - dw / 2 + 1.6, d1 - 0.06, dx + dw / 2, d1 - 0.06, 0.42, 0.62, H.larch, { gap: 0.3, post: 0.07, cap: 0.09, capW: 0.14 }); k.rail(dx + dw / 2 - 0.06, d0 + 0.2, dx + dw / 2 - 0.06, d1, 0.42, 0.62, H.larch, { gap: 0.36, post: 0.07, cap: 0.09, capW: 0.14 });
  if (s >= 4) {                               // the warm pool in the deck
    const x = 5.6, z = 0.9, w = 3.2, h = 1.9; k.box(x, 0.4, z, w + 0.5, 0.12, h + 0.5, '#e9e4d8'); k.ao = false; k.glow = 0.22; for (let i = 0; i < 5; i++) for (let j = 0; j < 3; j++) { const a = x - w / 2 + i * w / 5, c = z - h / 2 + j * h / 3; k.quad([a, 0.55, c], [a, 0.55, c + h / 3], [a + w / 5, 0.55, c + h / 3], [a + w / 5, 0.55, c], (i * 2 + j) % 5 ? C.water : '#5ccdf1', () => -0.03); } k.glow = 0; k.ao = true;
    bather(k, x - 0.7, 0.6, z, 1); bather(k, x + 0.9, 0.6, z - 0.3, 0); steam(k, out, x, 0.8, z, 1); k.mark(x, 0.8, z, '#6fe0ff', 1.2);
    for (let i = 0; i < 3; i++) hirtChair(k, 4.4 + i * 1.25, 3, Math.PI + 0.25 * (i - 1), true);
  } else for (let i = 0; i < 3; i++) hirtChair(k, 3.9 + i * 1.3, 1.9, Math.PI + 0.25 * (i - 1), s >= 3);
  fir(-7.2, -4.4, 1.1); fir(-5.4, -5.8, 0.85); fir(8, -6, 0.7); k.lamp(-7.6, 4.2); k.mark(-4.6, 1.4, zf + 0.6, '#ffd59a', 1.1); if (two) k.mark(0, 3, zf + 0.8, '#fff0d0', 0.9);
  if (s >= 4) { stag(k, 1, 0.1, 3.3, 0.66, s >= 5 ? C.gold : '#8a5f3c', 0.5); for (const e of [-1, 1]) gardenBed(k, e * 4.6 - 0.4, 5.6, 2.4, 0.8, 7, [GA.ger, '#fff', C.pink]); }
  if (s >= 5) {
    k.flag(8, 0.1, 5, 3.6, C.red, { stripe: '#ffffff', w: 1 }); k.lit(0.6, () => { for (let i = 0; i <= 12; i++) { const t = i / 12; k.ball(mix(2.5, 7.5, t), 2.9 - Math.sin(t * Math.PI) * 0.4, d1 - 0.1, 0.1, '#ffe9ae', { detail: 0 }); } }); for (const x of [2.5, 7.5]) k.cyl(x, 0.1, d1 - 0.1, 0.05, 0.07, 2.9, 5, H.timber); k.mark(5, 2.2, d1, '#ffd27a', 1.2); brazier(k, -7.6, 1.9, out);
  }
}

/* ---------- 4 Ski slope: the finish lies at the edge of town (24 x 18), the piste runs down a real mountainside behind it ----------
   The mountain itself is made by tools/outskirts.py with the same rise (mountY), 2 m lower, so the snow lies on top of it. */
const MOUNT = { half: 21, len: 80, foot: -4 }, mountY = (t) => t <= 0 ? -0.3 : 0.5 * (t - 9 * (1 - Math.exp(-t / 9)));
const pisteX = (z) => -3 + Math.sin(z * 0.085) * 3.2, SKIERS = ['#e5393f', '#2f7de0', '#ffb52e', '#2f9e57', '#a347c9'];
const skiY = (x, z) => { const t = MOUNT.foot - z; return mountY(t) * (1 - smooth(14.5, 20.5, x) * (1 - smooth(25, 31, t))) + 0.1 + smooth(6.5, 9, Math.abs(x - pisteX(z))) * bump(x * 0.6, z * 0.6) * 0.8 * smooth(4, 22, t) - 5 * smooth(16, 21, Math.abs(x)) - 7 * smooth(74, 80, t); };
function skier(q, c) {
  q.at(0, 0.02, 0, 0, () => {
    for (const e of [-0.13, 0.13]) { q.box(e, 0, 0.1, 0.1, 0.05, 1.5, '#2b3350'); q.box(e, 0.05, 0, 0.17, 0.45, 0.2, '#3a4460', { rx: -0.2 }); }
    q.box(0, 0.42, 0.05, 0.42, 0.52, 0.3, c, { rx: 0.3 }); q.ball(0, 1.1, 0.24, 0.2, '#f3c39b', { detail: 0 }); q.dome(0, 1.12, 0.22, 0.23, 0.23, 7, c); q.box(0, 1.06, 0.4, 0.3, 0.12, 0.08, '#2b3350');
    for (const e of [-1, 1]) { q.box(e * 0.3, 0.55, 0.24, 0.12, 0.13, 0.5, c); q.beam([e * 0.36, 0.62, 0.46], [e * 0.44, 0.1, -0.5], 0.04, '#dfe5ec'); }
  }, 1.3);
}
/* A lift: two ropes on pylons, turning round a wheel at each end. a = lower wheel, b = upper wheel */
function skiLift(k, s, out, a, b, gap, n, sec, model) {
  const L = Math.hypot(b[0] - a[0], b[2] - a[2]), dx = (b[0] - a[0]) / L, dz = (b[2] - a[2]) / L, ry = Math.atan2(dx, dz), over = (t) => { const x = mix(a[0], b[0], t), z = mix(a[2], b[2], t); return Math.max(0, skiY(x, z)); };
  const up = a[1], top = b[1] - over(1), M = [[0, a[1]], [0.14, over(0.14) + up], [0.32, over(0.32) + up], [0.5, over(0.5) + up], [0.68, over(0.68) + up], [0.86, over(0.86) + up], [1, b[1]]];
  const P = (t, y, e, f = 0) => [mix(a[0], b[0], t) + dz * gap * e + dx * gap * f, y, mix(a[2], b[2], t) - dx * gap * e + dz * gap * f];
  for (const e of [-1, 1]) for (let i = 0; i < 6; i++) k.beam(P(...M[i], e), P(...M[i + 1], e), 0.07, '#3a4152');
  for (const q of [a, b]) k.at(q[0], q[1], q[2], ry, () => { k.cyl(0, -0.08, 0, gap, gap, 0.18, 14, s >= 5 ? C.gold : C.red); k.cyl(0, -0.2, 0, 0.24, 0.24, 0.6, 8, '#e9eef2'); });
  for (const [t, y] of M.slice(1, 6)) { const [x, , z] = P(t, 0, 0), g = over(t); k.at(x, 0, z, ry, () => { k.cyl(0, g - 0.4, 0, 0.17, 0.28, y - g + 0.5, 7, '#dfe5ec'); k.box(0, y - 0.02, 0, gap * 2 + 0.6, 0.17, 0.22, s >= 5 ? C.goldDark : '#c23a36'); }); }
  k.box(a[0], 0.1, a[2], 0.7, a[1] - 0.2, 0.7, '#dfe5ec'); k.box(b[0], over(1) - 0.4, b[2], 0.7, top + 0.3, 0.7, '#dfe5ec');
  const loop = []; for (const [t, y] of M) loop.push(P(t, y, 1)); for (let i = 1; i < 6; i++) loop.push(P(1, b[1], Math.cos(i / 6 * Math.PI), Math.sin(i / 6 * Math.PI)));
  for (const [t, y] of M.slice().reverse()) loop.push(P(t, y, -1)); for (let i = 1; i <= 6; i++) loop.push(P(0, a[1], -Math.cos(i / 6 * Math.PI), -Math.sin(i / 6 * Math.PI))); mover(k, out, { mode: 'chair', n, sec, pts: loop }, model);
  /* a roof over both stations */
  for (const [q, g] of [[a, 0.1], [b, over(1) - 0.4]]) k.at(q[0], g, q[2], ry, () => { const h = q[1] - g + 0.75; for (const e of [-1, 1]) for (const f of [-1, 1]) k.box(e * (gap + 0.75), 0, f * 1.4, 0.24, h, 0.24, GA.woodD); k.at(0, h, 0, 0, () => gableRoof(k, 0, gap * 2 + 1.8, 3.4, 1, 0.5, s >= 5 ? '#a8352f' : GA.roof, { snow: true })); });
}
function buildSki(k, s, out) {
  plaza(k, 'ski', s); const Y = skiY; out.h = 8; const line = s === 1 ? 24 : 21;
  field(k, -21, 21, 20, -84, -3.4, 35, Y, (x, y, z, up) => {
    const d = Math.abs(x - pisteX(z)), q = k.rand();
    if (d < 7) return s === 1 ? (q < 0.3 + y * 0.04 ? GA.snowS : q < 0.75 ? '#8fbf62' : '#a3b86a') : q < 0.72 ? GA.snow : '#e6f0fb';
    if (y > line + 2.5 * bump(x * 0.3, z * 0.3)) return up < 0.72 && q < 0.7 ? GA.rock : q < 0.7 ? GA.snow : GA.snowS; return up < 0.74 ? (q < 0.5 ? GA.rock : GA.rockL) : q < 0.5 ? '#7ab84e' : '#6fae49';
  }, 0.3);
  if (s >= 4) for (let z = -6; z > -76; z -= 7) for (const e of [-1, 1]) { const x = pisteX(z) + e * 7.2, y = Y(x, z); k.cyl(x, y - 0.3, z, 0.07, 0.09, 2.4, 5, '#dfe5ec'); k.lit(0.8, () => k.ball(x, y + 2.2, z, 0.26, s >= 5 ? '#ffe9ae' : '#fff6d0', { detail: 0 })); }
  /* forest on both sides */
  for (let i = 0; i < 46; i++) { const z = -9 - i * 1.44 - k.rand() * 2, e = i % 2 ? 1 : -1, x = pisteX(z) + e * (9 + k.rand() * 9); if (Math.abs(x) > 18.5 || s > 1 && x > 5 && x < 13.4 || s >= 3 && x < -9 && Math.abs(z + 38) < 6) continue; snowFir(k, x, z, 0.95 + k.rand() * 0.55, Y(x, z) - 0.25, Y(x, z) > 15); }
  const run = (wide, n, x0 = 0, top = -75) => Array.from({ length: 64 }, (_, i) => { const t = i / 63, z = mix(top, -1.2, t), x = pisteX(z) + x0 + Math.sin(t * Math.PI * n) * wide * Math.min(1, t * 6); return [x, Math.max(0.16, Y(x, z)) + 0.08, z]; });
  if (s === 1) { /* an old rope lift that no longer runs */
    const y = Y(8, -24); k.box(8, 0.1, -1, 0.34, 3.4, 0.34, GA.woodD, { rz: 0.1 }); k.box(8, y - 0.3, -24, 0.3, 3.2, 0.3, GA.woodD, { rz: -0.14 }); k.beam([7.7, 3.4, -1], [8.3, y + 2.8, -24], 0.06, '#4a4652'); k.at(-7.6, 0.1, 1.4, 0.3, () => chalet(k, 4.4, 3.4, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.4, balcony: false }));
    k.box(2.4, 0.1, 2.8, 0.14, 1.7, 0.14, GA.woodD); k.box(2.4, 1.2, 2.9, 1.9, 0.55, 0.1, GA.wood, { rz: -0.1 }); k.rubble(8.4, 3.6, 1.4, 8, GA.rock); for (const [x, z, q] of [[-10, 5, 1.1], [9.6, 1, 1.2]]) k.bush(x, z, q);
    mover(k, out, { mode: 'ski', n: 1, sec: 22, pts: run(2.4, 6) }, (q) => skier(q, SKIERS[0])); return;
  }
  const chair = (q) => q.at(0, 0, 0, 0, () => {
    q.box(0, -1, 0, 0.07, 1, 0.07, '#3a4152'); q.box(0, -1.45, 0, 0.95, 0.09, 0.42, C.red); q.box(0, -1.4, -0.2, 0.95, 0.5, 0.08, C.red); q.box(0, -1.05, -0.05, 0.95, 0.06, 0.06, '#3a4152');
    for (const e of [-0.24, 0.24]) { const c = SKIERS[e > 0 ? 1 : 2]; q.box(e, -1.36, 0, 0.3, 0.44, 0.26, c); q.ball(e, -0.76, 0.02, 0.16, '#f3c39b', { detail: 0 }); q.dome(e, -0.75, 0, 0.18, 0.17, 6, c); }
  }, 1.35);
  const cabin = (q) => q.at(0, 0, 0, 0, () => {
    q.box(0, -0.62, 0, 0.08, 0.62, 0.08, '#3a4152'); q.box(0, -2, 0, 1.15, 0.5, 1.35, s >= 5 ? C.red : '#2f7de0'); q.lit(0.3, () => q.box(0, -1.5, 0, 1.08, 0.55, 1.28, '#c8f0fb')); q.box(0, -0.95, 0, 1.2, 0.34, 1.4, s >= 5 ? C.gold : '#fffaf0', { taper: 0.7 });
    for (const e of [-1, 1]) for (const f of [-1, 1]) q.box(e * 0.54, -1.5, f * 0.64, 0.09, 0.56, 0.09, '#fffaf0');
  }, 1.35);
  const up = s >= 4 ? 4.4 : 3.6; skiLift(k, s, out, [8.8, up, 0.6], [9.2, Y(9.2, -72) + up, -72], s >= 4 ? 1.35 : 1.05, [0, 0, 12, 18, 14, 18][s], s >= 4 ? 52 : 60, s >= 4 ? cabin : chair);
  for (let i = 0; i < s; i++) mover(k, out, { mode: 'ski', n: s >= 4 ? 4 : 3, sec: 17 + i * 3.1, off: i * 0.19, pts: run(4.4 - (i % 3) * 1.1, 8 + (i % 3) * 2, (i % 3 - 1) * 0.8) }, (q) => skier(q, SKIERS[i]));
  if (s >= 3) for (let i = 0; i < 12; i++) { const z = -66 + i * 5.2, x = pisteX(z) + (i % 2 ? 5.6 : -5.6), c = i % 2 ? '#2f7de0' : C.red; for (const e of [-0.6, 0.6]) k.cyl(x + e, Y(x + e, z) - 0.1, z, 0.06, 0.06, 1.7, 5, c); k.box(x, Y(x, z) + 0.8, z, 1.2, 0.66, 0.05, c); }
  const fx = pisteX(-3), fz = 0.4; k.slab([[fx - 5.4, -4.6], [fx + 5.4, -4.6], [fx + 4.4, 1.6], [fx + 1, 2.4], [fx - 2, 2.2], [fx - 4.6, 1.4]], 0.17, 0.05, GA.snow);
  if (s >= 3) { for (const e of [-1, 1]) k.box(fx + e * 3, 0.1, fz, 0.24, 3.2, 0.24, GA.woodD); k.box(fx, 2.9, fz, 6.4, 0.7, 0.18, s >= 5 ? C.gold : C.red); for (let i = 0; i < 12; i++) for (let j = 0; j < 2; j++) if ((i + j) % 2) k.box(fx - 2.75 + i * 0.5, 2.98 + j * 0.27, fz + 0.1, 0.5, 0.27, 0.04, '#ffffff'); }
  /* the hut at the foot of the slope, skis, a snowman */
  k.at(-8.6, 0.1, 1.2, 0.35, () => chalet(k, s >= 4 ? 4.8 : 4.4, 3.4, s >= 3 ? 2 : 1, { fh: 1.55, walls: s >= 3 ? [GA.stone, GA.wood] : [GA.wood], roof: GA.roof, rh: 1.6, snow: true, lit: s >= 4 ? 0.7 : s * 0.12, flowers: s >= 4 ? 0.4 : 0, tip: s >= 5 ? C.gold : undefined }));
  for (let i = 0; i < 5; i++) for (const e of [-0.07, 0.07]) k.box(-10.2 + i * 0.42 + e, 0.3, 4.7, 0.08, 1.7, 0.06, SKIERS[i], { rx: -0.16 }); k.box(-9.35, 0.9, 4.6, 2.4, 0.1, 0.1, GA.woodD); for (const x of [-10.5, -8.2]) k.box(x, 0.1, 4.6, 0.12, 0.9, 0.12, GA.woodD);
  k.at(10.2, 0.1, 5, -0.4, () => { k.ball(0, 0.42, 0, 0.52, GA.snow); k.ball(0, 1.12, 0, 0.36, GA.snow); k.ball(0, 1.62, 0, 0.25, GA.snow); k.cyl(0, 1.66, 0.22, 0, 0.06, 0.3, 5, '#ff8a2e', { rx: Math.PI / 2 }); k.cyl(0, 1.8, 0, 0.2, 0.2, 0.3, 8, '#2b3350'); k.cyl(0, 1.8, 0, 0.32, 0.32, 0.05, 8, '#2b3350'); k.torus(0, 1.42, 0, 0.27, 0.08, 9, C.red); });
  /* the cross at the top, an inn half way up */
  if (s >= 3) {
    const x = -7, y = Y(x, -72), c = s >= 5 ? C.gold : GA.woodD, h = s >= 5 ? 5 : 4; k.lit(s >= 5 ? 0.3 : 0, () => { k.box(x, y - 0.3, -72, 0.36, h, 0.36, c); k.box(x, y - 0.3 + h * 0.62, -72, h * 0.55, 0.36, 0.36, c); });
    k.at(-14, Y(-13, -36) - 0.3, -38, 0.5, () => { k.box(0, -2, 0.6, 7, 2.3, 6, GA.stoneD); chalet(k, 5.2, 4, s >= 4 ? 2 : 1, { fh: 1.6, walls: [GA.stone, GA.wood], roof: GA.roof, rh: 1.8, snow: true, lit: s >= 4 ? 0.7 : 0.3, flowers: 0.3, tip: s >= 5 ? C.gold : undefined }); });
  }
  if (s >= 4) { k.at(4.1, 0.1, 3.3, -0.1, () => { k.box(0, 0, 0, 2.6, 0.9, 0.7, GA.ice); k.box(0, 0.9, 0, 2.8, 0.12, 0.9, GA.woodL); [C.red, C.gold, '#ff8a2e'].forEach((c, i) => k.cyl(i * 0.8 - 0.8, 1.02, 0.1, 0.1, 0.08, 0.3, 6, c)); }); parasol(k, 6.6, 4.4, C.red); k.mark(fx, 3, 0.8, '#cfe0ff', 0.8); }
  if (s >= 5) {
    for (const e of [-1, 1]) { k.flag(e * 4.2, 0.1, 7, 3.6, C.red, { stripe: '#ffffff', w: 1 }); brazier(k, e * 10.4, 6.4, out); }
    /* the glass lookout at the top */
    k.at(1.4, Y(1.4, -73) - 0.2, -74, 0.1, () => { k.cyl(0, -2, 0, 1.9, 2.3, 2.6, 10, GA.stone); k.lit(0.4, () => k.cyl(0, 0.6, 0, 1.75, 1.75, 1.5, 10, '#c8f0fb')); for (let i = 0; i < 10; i++) { const a = i / 10 * 6.283; k.box(Math.cos(a) * 1.75, 0.6, Math.sin(a) * 1.75, 0.13, 1.5, 0.13, GA.woodL, { ry: -a }); } k.cyl(0, 2.1, 0, 0.3, 2.3, 1.1, 10, C.gold); });
  }
}

/* ---------- the railway station: its own frame has its one track along x (z = 1.8) and the street in front (+z) ---------- */
function buildBahnhof(k, s) {
  if (s < 0) {
    k.ao = false; k.slab(trBlob(0, 7.2, 11.5, 3.6, 14, 41, 0.14), 0.056, 0, '#bc9059'); k.slab(trBlob(-2, 7, 7, 2.4, 12, 42, 0.2), 0.06, 0, '#ae824d'); k.ao = true;
    k.rubble(-6, 7, 2, 8, GA.stoneD); k.at(1, 0, 7, 0, () => buildScaffold(k, 0)); for (const x of [-11, -5.5, 0, 5.5, 11]) k.box(x, 0, 10.6, 0.2, 1, 0.2, C.wood); for (const y of [0.35, 0.75]) k.box(0, y, 10.6, 22.2, 0.14, 0.1, y > 0.5 ? C.red : C.white); return;
  }
  const gold = s >= 5, L = 15 + s * 1.9, trim = gold ? C.goldDark : GA.woodL, roof = gold ? '#a8352f' : s >= 4 ? '#5a4436' : GA.roof, lit = [0.1, 0.15, 0.3, 0.45, 0.6, 0.75][s], fl = s >= 4 ? 3 : s >= 2 ? 2 : 1;
  /* one platform beside the single track */
  k.box(0, 0.04, 4.75, L + 2, 0.62, 2.3, '#cfcabb'); k.box(0, 0.64, 4.75, L + 2.1, 0.06, 2.4, '#ebe7da'); k.box(0, 0.7, 3.75, L + 2, 0.02, 0.16, C.gold);
  k.box(0, 0.04, 8.4, L + 1.4, 0.16, 5.4, '#dcd8cb');
  /* the house: a big chalet in the middle, low wings to both sides */
  k.at(0, 0.1, 8.1, 0, () => chalet(k, 5.6 + s * 0.35, 4.2, fl, { fh: 1.65, walls: [GA.stone, GA.plaster, GA.wood], gable: GA.wood, roof, rh: 2 + s * 0.12, over: 0.9, balcony: s >= 2, flowers: s >= 2 ? 0.6 : 0.2, shutter: '#3f7d5c', lit, trim, tip: gold ? C.gold : undefined }));
  const top = 0.52 + fl * 1.65, w0 = 2.9 + s * 0.18, wl = (L - w0 * 2) / 2;
  for (const e of [-1, 1]) {
    const cx = e * (w0 + wl / 2); k.box(cx, 0.1, 8, wl, 2.5, 3.5, s >= 2 ? GA.plaster : GA.woodL); k.box(cx, 0.1, 8, wl + 0.12, 0.5, 3.62, GA.stoneD); const n = Math.max(1, Math.round(wl / 1.5));
    for (let i = 0; i < n; i++) for (const f of [-1, 1]) { const x = cx + ((i + 0.5) / n - 0.5) * wl; k.box(x, 0.8, 8 + f * 1.76, 0.92, 1.42, 0.08, '#fffaf0'); k.lit(k.rand() < lit ? 0.45 : 0, () => k.box(x, 0.88, 8 + f * 1.79, 0.72, 1.22, 0.08, lit > 0.25 ? '#ffe09a' : '#51647c')); if (f > 0 && s >= 2) k.ball(x, 0.86, 9.92, 0.2, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 2.2 }); }
    k.at(cx, 2.6, 8, Math.PI / 2, () => gableRoof(k, 0, 3.5, wl, 1.2, 0.6, roof, { trim, side: GA.wood }));
  }
  /* a roof over the platform on wooden posts, open to the tracks */
  const cl = L - 1; for (const [z, on] of [[4.7, 1]]) if (on) { const m = Math.round(cl / 3); for (let i = 0; i <= m; i++) { const x = -cl / 2 + i * cl / m; k.box(x, 0.66, z + Math.sign(z) * 0.3, 0.18, 2.6, 0.18, GA.woodD); k.beam([x, 2.6, z + Math.sign(z) * 0.3], [x, 3.2, z - Math.sign(z) * 0.5], 0.12, GA.woodD); } k.box(0, 3.24, z, cl + 0.8, 0.16, 2.1, s >= 3 ? '#c9e8f1' : roof, { rx: Math.sign(z) * -0.1 }); k.box(0, 3.2, z - Math.sign(z) * 1.05, cl + 0.9, 0.24, 0.1, trim); if (s >= 2) k.lit(0.6, () => { for (let i = 0; i < m; i++) k.ball(-cl / 2 + (i + 0.5) * cl / m, 3.05, z, 0.13, '#ffe9ae', { detail: 0 }); }); }
  for (const x of [-cl / 3, cl / 3]) { k.at(x, 0.68, 5.2, Math.PI, () => k.bench(0, 0, 0)); }
  /* name, clock */
  k.box(0, 2.24, 10.36, 5.2, 0.8, 0.14, gold ? '#4a3220' : GA.woodD); k.ao = false; k.lit(0.3, () => lettering(k, 'BAD GASTEIN', 0, 2.38, 10.46, 0.105, gold ? C.gold : '#fff3d6')); k.ao = true;
  const cy = top + 0.95; k.cyl(0, cy, 10.24, 0.62, 0.62, 0.14, 14, '#fffaf0', { rx: Math.PI / 2 }); k.box(0, cy, 10.42, 0.08, 0.42, 0.05, C.dark); k.box(0.14, cy, 10.42, 0.34, 0.08, 0.05, C.dark);
  if (s >= 3) for (const e of [-1, 1]) k.flag(e * (L / 2 + 0.3), 0.1, 10.4, 3.8, C.red, { stripe: '#ffffff', w: 1.1 }); for (const e of [-1, 1]) k.lamp(e * (L / 2 - 0.8), 10.6, 2.4, 0.1);
  if (s >= 4) { k.at(L / 2 - 1.2, 0, 7.6, 0, () => { k.box(0, 0.1, 0, 2.2, top + 1.6, 2.2, GA.plaster); k.box(0, top - 0.4, 0, 2.4, 0.18, 2.4, trim); for (const a of [0, 1, 2, 3]) k.at(0, top + 0.7, 0, a * Math.PI / 2, () => k.lit(0.4, () => k.cyl(0, 0, 1.1, 0.66, 0.66, 0.1, 12, '#fff6dc', { rx: Math.PI / 2 }))); k.cyl(0, top + 1.7, 0, 0, 2, 2.2, 4, roof, { ry: Math.PI / 4 }); k.ball(0, top + 4, 0, 0.2, C.gold, { detail: 0 }); }); }
  k.mark(0, 2.4, 10.4, '#ffd9a0', 1.1); if (s >= 2) k.mark(0, 2.6, 3, '#ffe2ae', 1.2);
}

const GASTEIN_SITES = [
  { id: 'therme', name: 'Rock Spa', the: 'the Rock Spa', build: buildTherme, unlock: 0, cost: 8, growth: 1.11, income: 3, time: 3, guide: 2000, x: -48.2, z: 19.4, ry: 1.2, gate: [0, 9], q: [0, 1], exit: 4.4, road: 'therme', glow: '#8fe6ff', guideName: 'Lukas', fact: 'The water is 46 degrees when it leaves the rock.',
    spot: (s, r) => [(r() - 0.5) * 13, 0.14, 5.1 + r() * 1.9], look: [0, 0] },
  { id: 'hirt', name: 'Haus Hirt', the: 'Haus Hirt', build: buildHirt, unlock: 900, cost: 300, growth: 1.11, income: 55, time: 6, guide: 4.5e4, x: 52, z: -10, ry: 0.45, gate: [0, 7.5], q: [0, 1], exit: 4.4, road: 'hirt', glow: '#ffd9a0', guideName: 'Resi', fact: 'Every balcony looks straight at the mountains.',
    spot: (s, r) => [(r() - 0.5) * 10, 0.14, 4.3 + r() * 1.9], look: [0, 0] },
  { id: 'ski', name: 'Ski Slope', the: 'the Ski Slope', build: buildSki, unlock: 1.5e6, cost: 2.5e5, growth: 1.12, income: 2.2e4, time: 18, guide: 3.5e7, x: -46, z: -40, ry: 0.1, gate: [0, 9], q: [0, 1], exit: 4.6, mount: MOUNT, road: 'ski', glow: '#dfeaff', hours: [8, 21], guideName: 'Sepp', fact: 'The last run ends at the hut. Always.',
    spot: (s, r) => [(r() - 0.5) * 15, 0.14, 4.6 + r() * 2.6], look: [0, -8], tall: 2.4 }
].map((l) => Object.assign(l, { w: PLOTS[l.id].w, d: PLOTS[l.id].d }));

function gasteinPlan() {
  const river = { x: 4, amp: 8, freq: 0.04, phase: 10, half: 3.6 }, { bridges, end } = riverPoints(river, [-48, -2, 38]), P = { x: 28, z: 8, r: 6.5 };
  return {
    stream: [[-1.6, 3.9, -0.33], [0.4, 3.7, -0.35], [2.6, 3.2, -0.36], [4.6, 2.5, -0.38], [6, 2.05, -0.5], [9.5, 1.95, -0.54], [10.1, 1.95, -0.66], [18, 1.9, -0.7]].map(([z, w, y]) => [FALLS.x + 0.1 + Math.sin(FALLS.ry) * z, FALLS.z + Math.cos(FALLS.ry) * z, w, y]).concat([[12.6, -15.6, 1.95, -0.74], [9.4, -13.2, 2.2, -0.78], [5.5, -11.4, 2.5, -0.87]]),
    map: { x: 5, z: 0, a: 73, b: 62, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[18, 13, 0.09], [-25, 15, 0.08]], park: [-44.5, -8], balloons: [[62, 24, 18], [-60, 25, 14], [-8, 27, -46]],
    nodes: {
      gateN: [5, -61],
      gE: ringAt(P, -5), gN: ringAt(P, -75), gW: ringAt(P, 195), gS: ringAt(P, 95),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1),
      falls: [16.6, -22.6], n1: [28.5, -20.6], hirt: [58.4, 3.2], se: [58, 38], w1: [-11, -7.5], ski: [-44.5, -24.8], therme: [-33.2, 25.2], termini: [-7, 14], mid: [-7, 28]
    },
    streets: [
      { name: 'Kaiser-Franz-Josef-Strasse', pave: 9, pts: ['gW', 'bE2'] },
      { name: 'Wasserfallweg', pave: 8, pts: ['gN', [28.8, -10], 'n1'] },
      { name: 'Kaiser-Wilhelm-Promenade', pave: 8, pts: ['bE1', [5.2, -40], [7.4, -29.5], 'falls', 'n1', [42, -26], [58, -26.5], [68, -15.5], [67.6, -3.4], 'hirt'] },
      { name: 'Nordstrasse', pave: 6, pts: ['bE1', [3.6, -55], 'gateN'] },
      { name: 'Kaiserpromenade', pave: 9, pts: ['gE', [46, 8.6], 'hirt'] },
      { name: 'Sonnenpromenade', pave: 8, pts: ['hirt', [63, 18], 'se'] },
      { name: 'Bahnhofstrasse', pave: 8, pts: ['gS', [25, 26], 'bE3'] },
      { name: 'Badbergstrasse', pave: 8, pts: ['bE3', [24, 44], [33, 45.4], [47, 45], 'se'] },
      { name: 'Pyrkerstrasse', pave: 8, pts: ['bW2', [-5, -3.4], 'w1', [-19.5, -11.5], [-29, -17], [-36, -22.5], 'ski', [-54.5, -21], [-60, -10], [-55, 2], [-43, 4.6], [-35.4, 12], 'therme'] },
      { name: 'Nassfelder Strasse', pave: 8, pts: ['w1', [-12.5, -20], [-13, -36], 'bW1'] },
      { name: 'Thermenweg', pave: 9, pts: ['therme', [-32.6, 32], [-27, 35], [-18, 33.4], 'mid', [-1, 33.4], 'bW3'] },
      { name: 'Grillparzerstrasse', pave: 8, pts: ['mid', 'termini', [-7.6, 3], 'w1'] },
      { name: 'Wasserfallbruecke', pave: 0, bridge: true, pts: ['bW2', 'bE2'] }, { name: 'Achenbruecke', pave: 0, bridge: true, pts: ['bW3', 'bE3'] }, { name: 'Nordbruecke', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Straubingerplatz', pave: 9, ring: 'piazza', c: P, pts: ['gE', 'gN', 'gW', 'gS'] }
    ],
    entrances: ['gateN', 'gateN'],
    bus: ['gS', 'bE3', 'bW3', 'mid', 'termini', 'w1', 'bW2', 'bE2', 'gW']
  };
}

/* a white church with a tall pointed tower, front to +z */
function church(k) {
  const W = '#fbf6ea', R = '#5e6b7c'; k.box(0, 0, -0.6, 4.6, 0.4, 8, GA.stoneD); k.box(0, 0.3, -0.6, 4.2, 3.6, 7.6, W); k.at(0, 3.9, -0.6, 0, () => gableRoof(k, 0, 4.2, 7.6, 2.8, 0.4, R, { side: W, trim: '#e9e2d0' }));
  k.cyl(0, 0.3, -4.6, 1.9, 1.9, 3.2, 8, W); k.cyl(0, 3.5, -4.6, 0, 2.2, 2, 8, R); for (const e of [-1, 1]) for (let i = 0; i < 4; i++) { const z = -3.6 + i * 1.9; k.box(e * 2.2, 0.3, z + 0.95, 0.4, 2.9, 0.4, '#e9e2d0'); k.lit(dusk(0.4, 0.6), () => k.box(e * 2.12, 1.2, z, 0.08, 1.9, 0.6, '#5f7fa6')); }
  k.box(0, 0.3, 3.4, 2.3, 8.2, 2.3, W); for (const y of [3.6, 6.4]) k.box(0, y, 3.4, 2.5, 0.16, 2.5, '#e9e2d0'); k.box(0, 0.3, 4.58, 1, 1.9, 0.1, GA.woodD); k.gable(0, 2.2, 4.6, 1.4, 0.7, 0.2, R);
  for (const a of [0, 1, 2, 3]) k.at(0, 7.3, 3.4, a * Math.PI / 2, () => { k.gable(0, 1.2, 1.1, 2.3, 1.2, 0.2, W); k.cyl(0, 0.1, 1.14, 0.62, 0.62, 0.08, 12, '#2f4a6b', { rx: Math.PI / 2 }); k.box(0, 0.1, 1.24, 0.07, 0.42, 0.04, C.gold); k.box(0.12, 0.1, 1.24, 0.3, 0.07, 0.04, C.gold); k.box(0, -1.9, 1.16, 0.7, 1.3, 0.06, '#4a5264'); });
  k.cyl(0, 8.5, 3.4, 0, 1.55, 6.4, 8, R); k.ball(0, 14.9, 3.4, 0.2, C.gold, { detail: 0 }); k.box(0, 15, 3.4, 0.1, 1, 0.1, C.gold); k.box(0, 15.5, 3.4, 0.55, 0.1, 0.1, C.gold);
}

/* Bad Gastein: crisp mountain light, the peaks glow pink in the evening. Same columns as SKY in night.js. */
const GASTEIN_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#fff5e2', 2.9, '#bcd6ff', '#cfd2ae', 1.72, '#ffffff', 0, 0]; return { sun: [-0.6, 0.95, 0.55], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffe0be', 2.5, '#ccdcff', '#d2c4a8', 1.58, '#ffeee2', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd2a0', 3.1, '#cbcaf4', '#d8bc98', 1.52, '#ffe0d2', 0.45, 0], [18.6, '#ffc696', 3.1, '#c2bfec', '#cfae96', 1.42, '#fbd6c6', 0.55, 0.08], [19.5, '#ff8088', 1.35, '#a498e6', '#7e5c8c', 1.14, '#cc90b2', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const HAY = '#e6c566', GASTEIN_SPOTS = [
  /* a beer garden: long tables under a chestnut */
  { n: 7, w: 6, d: 4.4, gap: 28, tall: true, make(k) { k.box(0, 0.02, 0, 5.8, 0.06, 4.2, '#d3c4a2'); for (const x of [-1.6, 1.6]) for (const z of [-0.2, 1.4]) { k.box(x, 0.62, z, 2, 0.09, 0.6, GA.woodL); for (const e of [-0.8, 0.8]) k.box(x + e, 0.06, z, 0.12, 0.56, 0.5, GA.woodD); for (const e of [-0.5, 0.5]) k.box(x, 0.36, z + e, 2, 0.08, 0.24, GA.wood); k.cyl(x - 0.4, 0.71, z, 0.09, 0.08, 0.2, 6, '#f0b63c'); k.cyl(x + 0.4, 0.71, z + 0.1, 0.09, 0.08, 0.2, 6, '#f0b63c'); } k.tree(0, -1.4, 1.05, 0.06); } },
  /* a cottage garden with a wooden fence */
  { n: 14, w: 5, d: 4.2, gap: 15, make(k) { k.box(0, 0.02, 0, 4.7, 0.09, 3.9, '#8a6a4a'); for (let i = 0; i < 4; i++) for (let j = 0; j < 6; j++) k.ball(-1.9 + j * 0.76, 0.24, -1.35 + i * 0.9, 0.24, ['#6fae3f', GA.ger, '#a4c95a', i % 2 ? '#f0c04a' : '#7db84c'][(i + (i === 1 ? j % 2 : 0)) % 4], { detail: 0, sy: 0.8 }); for (const [a, b, c, d] of [[-2.4, -2, 2.4, -2], [-2.4, 2, -0.6, 2], [0.6, 2, 2.4, 2], [-2.4, -2, -2.4, 2], [2.4, -2, 2.4, 2]]) k.rail(a, b, c, d, 0.02, 0.5, GA.woodL, { gap: 0.6, post: 0.1, cap: 0.08, capW: 0.1 }); } },
  /* a wood pile under a little roof */
  { n: 12, w: 3.6, d: 1.9, gap: 18, make(k) { for (let y = 0; y < 3; y++) for (let i = 0; i < 6; i++) k.cyl(-1.2 + i * 0.44 + (y % 2) * 0.2, 0.24 + y * 0.36, -0.5, 0.19, 0.19, 1, 6, i % 2 ? '#b98a5a' : '#a5764a', { rx: Math.PI / 2 }); for (const x of [-1.5, 1.6]) k.box(x, 0.02, 0, 0.12, 1.5, 0.12, GA.woodD); k.box(0.05, 1.5, 0, 3.6, 0.1, 1.5, '#8a6a54', { rx: 0.14 }); } },
  /* a trough of spring water */
  { n: 8, w: 3.4, d: 2, gap: 26, make(k) { k.box(0, 0.02, 0, 3.2, 0.05, 1.8, GA.stone); k.box(0, 0.05, 0.1, 2.2, 0.55, 0.8, GA.woodD); k.lit(0.1, () => k.box(0, 0.56, 0.1, 1.95, 0.06, 0.56, '#7fd8ee')); k.box(0, 0.05, -0.5, 0.3, 1.35, 0.3, GA.wood); k.box(0, 1.05, -0.2, 0.1, 0.1, 0.5, GA.stoneD); k.ball(0, 1.5, -0.5, 0.26, GA.ger, { detail: 0 }); for (const x of [-1.35, 1.35]) k.pot(x, 0.05, 0, 0.75, GA.ger); } },
  /* a meadow in flower with a haystack */
  { n: 18, w: 5, d: 4, gap: 13, make(k, r) { for (let i = 0; i < 22; i++) { const a = r() * 6.28, q = Math.sqrt(r()) * 1.9; k.cyl(Math.cos(a) * q * 1.15, 0.02, Math.sin(a) * q, 0.05, 0.1, 0.24, 4, '#6ea845'); k.ball(Math.cos(a) * q * 1.15, 0.32, Math.sin(a) * q, 0.12, ['#ffffff', '#f4d24e', '#7a8fe0', C.pink][i % 4], { detail: 0 }); } if (r() < 0.45) { k.cyl(0, 0.02, 0, 0.3, 0.62, 1.1, 8, HAY); k.cyl(0, 1.1, 0, 0, 0.42, 0.5, 8, '#d9b450'); } } },
  /* hives */
  { n: 6, w: 3.4, d: 1.8, gap: 30, make(k) { k.box(0, 0.02, 0, 3, 0.34, 0.8, GA.woodD); [['#e8b84a'], ['#5f93b8'], ['#c8574a']].forEach(([c], i) => { k.box(-1 + i, 0.36, 0, 0.72, 0.66, 0.66, c); k.box(-1 + i, 1.02, 0, 0.86, 0.1, 0.84, '#f3ead6'); k.box(-1 + i, 0.44, 0.34, 0.36, 0.08, 0.04, GA.woodD); }); } },
  /* boulders with alpine flowers */
  { n: 18, w: 3, d: 2.4, gap: 13, make(k) { k.ball(-0.4, 0.25, 0, 0.72, GA.rock, { detail: 0, sy: 0.8 }); k.ball(0.6, 0.15, 0.3, 0.46, GA.rockL, { detail: 0, sy: 0.8 }); for (let i = 0; i < 7; i++) k.ball(-1 + i * 0.33, 0.14, 0.75 - (i % 2) * 0.2, 0.15, ['#ffffff', C.pink, '#7a8fe0'][i % 3], { detail: 0 }); } },
  /* the mountain shows: ribs of rock with firs on them */
  { n: 9, w: 6, d: 4.6, gap: 20, tall: true, make(k, r) { for (const [x, z, a, h] of [[-1.4, -0.7, 1.3, 2.5], [0.4, -1, 1.5, 3.3], [1.8, -0.3, 1, 1.7], [-0.4, 0.8, 0.9, 1.1], [1.1, 1.1, 0.6, 0.7]]) k.ball(x, h * 0.18, z, a, r() < 0.5 ? GA.rock : GA.rockL, { detail: 0, sy: h / a * 0.62, ry: r() * 6 }); k.ball(0.4, 2.1, -1, 0.75, GA.moss, { detail: 0, sy: 0.35 }); k.fir(-2.4, 0.6, 0.95); k.fir(2.5, 0.9, 0.75); k.fir(-0.5, -1.7, 1.15); for (let i = 0; i < 5; i++) k.ball(-1.9 + i * 0.9, 0.14, 1.7 - (i % 2) * 0.3, 0.15, ['#ffffff', C.pink, '#7a8fe0'][i % 3], { detail: 0 }); } },
  { n: 48, w: 2.8, d: 2.8, gap: 6, tall: true, make(k, r) { r() < 0.8 ? k.fir(0, 0, 0.95 + r() * 0.2) : k.tree(0, 0, 1); k.bush(0.95, 0.6, 0.6, 0.02, r() < 0.3 ? C.pink : null); } },
  SPOT.bed(16, 12, GA.woodL, [GA.ger, '#ffffff', C.gold], (k) => k.bench(0, 0, 0, 0.05))
];
const GASTEIN_ROOFS = ['#8a6a54', '#a07658', '#74675e', '#97604a', '#b0875f', '#7f5c4c'];
const GASTEIN_THEME = {
  calm: { course: '#bbb7a8', joint: '#c9c6b8', trim: '#f0ede4', square: '#c2b8a8' }, spots: GASTEIN_SPOTS,
  rocks: [GA.rock, GA.rockL, GA.rockD, GA.stone], grass: '#86c257', blobs: ['#97cf66', '#74b34b'], pave: '#d6d3c6', stones: ['#e7e4d9', '#c0bdae', '#dcd9cc'], walk: '#e6e3d8', slabs: ['#d3d0c3', '#f3f1e8'], kerb: '#a5a396', tar: '#878b95', setts: ['#7d818c', '#949aa3'], bank: '#9aa0a6', wall: '#c9c7bd', flowers: [GA.ger, '#ffffff', C.pink, C.gold], water: ['#3fb7d8', '#4cc3e0', '#5fd0ea', '#9be6f5', '#e2f8ff'],
  dense: 0.95, floors: (R, town) => town ? (R() < 0.85 ? 3 : 2) : R() < 0.75 ? 2 : 1, houseMax: 98,
  house(k, R, w, d, fl) {
    if (fl >= 3 && R() < 0.8) { grandHotel(k, w, d, fl + (R() < 0.45 ? 1 : 0) + (R() < 0.25 ? 1 : 0), { R, town: true, wall: ['#f3dfae', '#f5e9cf', '#e9c9a0', '#dfe4d2', '#f0cfb4'][Math.floor(R() * 5)], roof: R() < 0.6 ? GA.slate : '#7a5548', awning: ['#b8433a', '#3f7d5c', '#d9a441'][Math.floor(R() * 3)], tower: R() < 0.2, fh: 1.5 }); return; }
    const W = [[GA.plaster, GA.wood, GA.wood], [GA.plaster, GA.plaster, GA.woodL], ['#efe2c6', '#a8754a', '#8a5a38'], [GA.stone, GA.woodL, GA.wood]][Math.floor(R() * 4)];
    chalet(k, w, d, fl, { R, town: true, walls: W, roof: R() < 2 ? shadeOf(k, GASTEIN_ROOFS) : 0, rh: w * (0.3 + R() * 0.06), over: 0.7, shutter: ['#3f7d5c', '#a8433a', '#6d8f74', null][Math.floor(R() * 4)], flowers: 0.35 });
  },
  /* what everybody knows of the place: the Grand Hotel de l'Europe, the Straubinger beside the falls, and the parish church */
  dress(k, { markBox, markDisc }) {
    const put = (x, z, w, d, ry, fn) => { k.at(x, 0, z, ry, () => { k.ao = false; k.slab([[-w / 2 - 0.8, -d / 2 - 0.8], [w / 2 + 0.8, -d / 2 - 0.8], [w / 2 + 0.8, d / 2 + 1.4], [-w / 2 - 0.8, d / 2 + 1.4]].reverse(), 0.09, 0.05, '#dcd8cb'); k.ao = true; fn(); }); markBox(x, z, w + 2, d + 3, ry); };
    put(43.5, -34, 11, 6, 0.1, () => { grandHotel(k, 8.6, 5.6, 7, { town: true, fh: 1.45, wall: '#f3dc9c', roof: GA.slate, awning: '#b8433a', tower: true }); for (const e of [-1, 1]) k.at(e * 4.9, 0, -0.3, 0, () => grandHotel(k, 2.6, 4.6, 5, { town: true, fh: 1.45, wall: '#f8e8b8', roof: GA.slate, awning: '#b8433a' })); });
/* Straubingerplatz: an open square below the falls, so that nothing stands in front of the bridge */
    markDisc(20.6, -14.6, 5.4); k.ao = false; k.slab(Array.from({ length: 20 }, (_, i) => { const a = -i / 20 * Math.PI * 2; return [20.6 + Math.cos(a) * 4.7, -14.4 + Math.sin(a) * 4.3]; }), 0.06, 0.04, '#e2ddce'); k.ao = true;
    k.at(20.6, 0, -14.4, 0.2, () => { gardenBed(k, 0, 0, 1.5, 1.1, 9, [GA.ger, '#fff', C.pink]); for (const [x, z, a] of [[-2.9, 0, Math.PI / 2], [2.9, 0, -Math.PI / 2], [0, 2.9, Math.PI], [0, -2.6, 0]]) k.bench(x, z, a); for (const e of [-1, 1]) k.flag(e * 2.4, 0.1, 2.6, 3, C.red, { stripe: '#ffffff', w: 0.9 }); });
    put(54.6, -34.6, 7, 5, -0.12, () => grandHotel(k, 7, 5, 6, { town: true, fh: 1.45, wall: '#f0cfb4', roof: '#7a5548', awning: '#3f7d5c', tower: true }));
    put(33.6, -33, 5.4, 4.8, 0.05, () => grandHotel(k, 5.4, 4.8, 6, { town: true, fh: 1.45, wall: '#dfe4d2', roof: GA.slate, awning: '#d9a441' }));
    put(41, 19.5, 5.4, 9.6, 0.5, () => church(k));
  },
  /* flags on both sides of the street, nothing across it */
  gate(k) { for (const d of [-1, 1]) { k.box(d * 4.4, 0, 0, 1.2, 1.1, 1.2, GA.stone); k.box(d * 4.4, 1.1, 0, 1.4, 0.16, 1.4, GA.stoneD); k.flag(d * 4.4, 1.2, 0, 4.6, C.red, { stripe: '#ffffff', w: 1.5, fh: 1 }); for (const e of [-0.4, 0, 0.4]) k.ball(d * 4.4 + e, 1.38, 0.4, 0.22, e ? GA.ger : '#ffffff', { detail: 0 }); } },
  rail(k, d, len) { k.rail(-len / 2, d * 3.2, len / 2, d * 3.2, 0.06, 0.6, GA.woodD, { gap: 1.1, post: 0.16, cap: 0.13, capW: 0.2, capColor: GA.wood }); for (let i = 0; i < 5; i++) { const x = -len / 2 + (i + 0.5) * len / 5; k.box(x, 0.44, d * 3.42, 1, 0.22, 0.26, GA.wood); k.ball(x, 0.74, d * 3.44, 0.24, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 1.8 }); } },
  bridge() {},
  centre(k) { k.cyl(0, 0.5, 0, 0.8, 1, 0.8, 8, GA.rock); stag(k, 0, 1.2, 0, 0.85, C.gold, 0.7); },
  pavilion(k) { k.cyl(0, 0.4, 0, 1.4, 1.45, 0.16, 8, GA.woodL); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283; k.box(Math.cos(a) * 1.25, 0.5, Math.sin(a) * 1.25, 0.12, 1.7, 0.12, '#fffaf0'); } k.cyl(0, 2.2, 0, 0.1, 1.75, 1, 8, '#4b7f86'); k.ball(0, 3.3, 0, 0.16, C.gold, { detail: 0 }); },
  parkTree: (k, x, z, i, s) => i % 3 === 0 ? k.tree(x, z, s * 1.1) : k.fir(x, z, s * 1.1),
  tree(k, x, z, q, s) {
    if (q < 0.55) k.fir(x, z, s * 1.05); else if (q < 0.72) k.tree(x, z, s); else if (q < 0.8) k.poplar(x, z, s * 0.8, 0.02, '#e0b445'); else if (q < 0.88) { k.ball(x, 0.2, z, 0.62 * s, GA.rock, { detail: 0, sy: 0.75, ry: q * 40 }); k.ball(x + 0.55 * s, 0.12, z + 0.2, 0.36 * s, GA.rockL, { detail: 0 }); } else k.bush(x, z, s * 1.15, 0.02, q > 0.95 ? C.pink : null);
  },
  boat(q, i) { /* a rafting boat */
    const c = i ? '#ffb52e' : '#e5533f'; for (const d of [-0.72, 0.72]) q.cyl(d, 0.32, -2, 0.34, 0.34, 4, 8, c, { rx: Math.PI / 2 }); for (const e of [-1, 1]) q.cyl(0.75, 0.32, e * 2, 0.34, 0.34, 1.5, 8, c, { rz: Math.PI / 2 }); q.box(0, 0.1, 0, 1.3, 0.12, 4, '#4a5264');
    for (const z of [-1.1, 0.2, 1.3]) for (const x of [-0.55, 0.55]) { q.box(x, 0.55, z, 0.4, 0.5, 0.28, z > 0 ? '#2f7de0' : '#2f9e57'); q.ball(x, 1.24, z, 0.19, '#f3c39b'); q.dome(x, 1.26, z, 0.22, 0.2, 7, '#ffffff'); q.beam([x, 0.8, z + 0.2], [x * 2.6, 0.05, z + 0.5], 0.06, GA.woodL); }
  },
  land: {
    haze: '#dde9f1', hill: 6, peak: 8, seed: 61, road: '#b9b6a8', shore: '#a9adb0', woods: 0.3, ground: ['#86c257', '#97cf66', '#74b34b', '#8cc75c', '#7dba50'], high: ['#6fa85a', '#7fb566'], bird: '#4a4f5a', lakes: [], fields: [], fieldCount: 0,
    trees: [[7, (k) => k.fir(0, 0, 1.4, 0)], [2, (k) => k.tree(0, 0, 1.3, 0)]], treeCount: 700, avenue: 0, farm: null
  }
};
/* only so that the exporter can plan the plots that tools/plots.py then fills with houses */
const GASTEIN_STATION = { wall: '#fbf3e2', trim: '#96613a', roof: (k, x, z, w, d, y, c) => k.hip(x, y, z, w + 0.8, 1.3, d + 0.8, c) };

CITIES.splice(2, 0, (() => {
  const L = GASTEIN_SITES, projects = makeProjects({ gelato: ['Pretzel stands', 'Warm pretzels by every queue.'], lights: ['Fairy lights and cafes', 'Hot chocolate under warm lights.'], vespa: ['Scooter hire', 'Scooters hum up the mountain roads.'], boats: ['River rafting', 'Rafts ride the river through town.'], balloon: ['Balloon rides', 'Float between the snowy peaks.'] });
  const up = (l, n, gems) => ({ text: `Raise ${l.the} to level ${n}`, gems, at: (g) => [g.lv(l.id), n] }), open = (l, gems) => ({ text: `Open ${l.the}`, gems, at: (g) => [g.lv(l.id) ? 1 : 0, 1] }), [a, b, c] = L, stars = (n, gems) => ({ text: `Give the Gastein Waterfall ${n} ${n === 1 ? 'star' : 'stars'}`, gems, fall: n, at: () => [0, n] });
  const goals = [up(a, 10, 5), open(b, 5), { text: `Build: ${projects[0].name}`, gems: 5, at: (g) => [g.s.projects.gelato ? 1 : 0, 1] }, { text: 'Hire a tour guide', gems: 5, at: (g) => [Object.keys(g.s.guides).length, 1] }, up(a, 25, 8), stars(1, 8), { text: 'Greet Empress Sisi', gems: 8, at: (g) => [g.s.vips, 1] }, up(b, 25, 8), { text: 'Finish 4 city projects', gems: 15, at: (g) => [Object.keys(g.s.projects).length, 4] }, open(c, 15), up(a, 100, 15), up(b, 50, 20), up(c, 50, 25), { text: 'Make 3 attractions Imperial', gems: 40, at: (g) => [LANDMARKS.filter((l) => g.lv(l.id) >= 100).length, 3] }, stars(5, 60)];
  return {
    id: 'gastein', light: GASTEIN_LIGHT, name: 'Bad Gastein', country: 'Austria', lat: 47.1, lon: 13.1, pin: [54.5, 19], stars: 12, hero: 'hirt', tagline: 'Waxing the skis', text: 'Warm springs and a waterfall under snowy peaks.', stages: ['Forgotten', 'Repaired', 'Restored', 'Grand', 'Imperial'], landmarks: L, projects, quests: goals, plan: gasteinPlan, theme: GASTEIN_THEME,
    traffic: { cinque: 9, berlina: 10, taxi: 6, van: 6, ape: 2, vespa: 5, bus: 1 },
    guideLines: ['This way, please!', 'Follow the flag!', 'Mind the ice!', 'Hot chocolate after this.', 'Any questions?', 'Breathe in that air!', 'Watch your step!'], touristLines: ['Servus!', 'Wow!', 'Selfie time!', 'My feet...', 'So fresh up here!', 'Strudel next?', 'What a view!', 'Photo, please?'],
    vip: { name: 'Empress Sisi', cap: 'Empress Sisi', from: ['gateN', 'gateN', 'gateN'], to: ['gateN'], mid: ['gN', 'falls', 'bE2'],
      model(k) {
        k.cyl(0, -0.44, 0, 0.24, 0.58, 0.72, 9, '#ffffff'); k.cyl(0, -0.44, 0, 0.56, 0.6, 0.12, 9, '#f2dfe8'); k.box(0, 0.22, 0, 0.42, 0.34, 0.3, '#ffffff'); for (const d of [-1, 1]) k.ball(d * 0.26, 0.44, 0, 0.15, '#f7e6ee', { detail: 0 });
        k.ball(0, 0.74, -0.14, 0.27, '#5a3524', { sy: 1.1 }); k.ball(0, 0.42, -0.2, 0.17, '#5a3524', { detail: 0, sy: 1.8 }); for (let i = 0; i < 5; i++) { const a = -1.1 + i * 0.55; k.ball(Math.sin(a) * 0.27, 0.92 + Math.cos(a) * 0.07, -0.06, 0.055, C.gold, { detail: 0 }); }
      } }
  };
})());
