/* Bad Gastein: a waterfall, a thermal bath, Haus Hirt, a ski slope, a healing tunnel and a suspension bridge in an alpine valley.
   The mountains around the town are made by tools/outskirts.py. */
Object.assign(PLOTS, { therme: { w: 20, d: 18, rf: 5, rb: 3.6, tone: 'alpine' }, hirt: { w: 17, d: 15, rf: 4.4, rb: 2.6, tone: 'alpine' }, ski: { w: 24, d: 18, rf: 5, rb: 4, tone: 'alpine' }, stollen: { w: 16, d: 13, rf: 4, rb: 2, tone: 'alpine' }, steg: { w: 16, d: 12, rf: 4, rb: 2.4, tone: 'alpine' } });
TONES.alpine = { field: ['#c3c0ae', '#cfccbc', '#d9d6c8', '#e3e0d4', '#ebe8de'], line: ['#a8a698', '#a87850', C.goldDark], side: '#918e82', top: ['#dcd9cc', '#f3f0e6'], old: ['#d2cfbf', '#aeab9a', '#c5c2b2'], fine: ['#f1eee4', '#cbc8ba', '#e4e1d5'], tooth: ['#b98a5e', '#d0574a'], weed: ['#7dba52', '#95cb62'] };
Object.assign(FONT, { H: '101 101 111 101 101', A: '010 101 111 101 101', B: '110 101 110 101 110', F: '111 100 110 100 100', K: '101 110 100 110 101', P: '110 101 110 100 100', W: '10001 10001 10101 11011 10001' });

const GA = {
  wood: '#96613a', woodD: '#65422b', woodL: '#c08d58', plaster: '#fbf3e2', stone: '#c9c7bd', stoneD: '#96958e', rock: '#8f959d', rockD: '#757c87', rockL: '#abb1b8', moss: '#7fb554', mossD: '#639c46',
  snow: '#f7fbff', snowS: '#dce9f6', roof: '#6f5a4c', slate: '#5f6b80', ice: '#bfe6f8', fall: '#dff6ff', fallB: '#8fdcf6', ger: '#e5393f'
};
const clamp01 = (v) => Math.max(0, Math.min(1, v)), mix = (a, b, t) => a + (b - a) * t;
/* Things that travel along a line inside a sight: skiers, chairs, falling water, steam. mode: ski, chair, fall or puff.
   The game moves them, portraits show them standing along the way. */
/* Water for shaders/cascade.gdshader. rows: across the current, from the top down. A corner holds how far it has come (or, in foam, 0 where the water lands to 1 where the foam ends) and where it is
   between the two edges (-1 to 1); the colour holds how wide the ribbon is, a number of its own, and whether it is foam (1) or goes on from still water (0.5; below 0.45 it has no gaps, below 0.25 it is the stream itself: facets like those of the river that move along). */
function ribbon(out, rows, wide, own, foam = false) {
  const n = rows.length - 1, m = rows[0].length - 1, far = [0]; for (let i = 1; i <= n; i++) { const [a, b] = [rows[i - 1], rows[i]].map((r) => r[m >> 1]); far.push(far[i - 1] + Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2])); }
  const hex = (v) => Math.round(v).toString(16).padStart(2, '0'), color = '#' + hex(wide * 20) + hex(own * 20) + (foam === true ? 'ff' : foam ? hex(foam * 255) : '00');
  out.move.push({ mode: 'water', n: 1, sec: 1, off: 0, pts: [[0, 0, 0], [0, 0, 0]], fn: (q) => {
    q.ao = false; q.jitter = 0; const of = new Map(); rows.forEach((r, i) => r.forEach((p, j) => of.set(p.map((v) => v.toFixed(4)).join(), [foam === true ? i / n : far[i], j / m * 2 - 1])));
    const tell = (x, y, z) => { const [a, b] = of.get([x, y, z].map((v) => v.toFixed(4)).join()); q.glow = b; return a; };
    for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) q.quad(rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j + 1], color, tell);
  } });
}
/* fine spray that rises from there and thins out: shaders/spray.gdshader */
function spray(out, pts, n, sec, size) { out.move.push({ mode: 'spray', n, sec, off: 0, pts, fn: (q) => { q.ao = false; q.quad([-size, -size, 0], [size, -size, 0], [size, size, 0], [-size, size, 0], '#ffffff'); } }); }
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
/* `dark: true` in the list of the sights: nobody is there outside its hours, and all lights are out. Then the model is made once more with this switched on */
const SHUT = { on: false };
function bather(k, x, y, z, i) {
  if (SHUT.on) return;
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

/* The grand hotel beside the falls that closed long ago: dark, boarded up, with ivy on its walls and a hole in its roof. On some nights two people sit on its chimney (scripts/mood.gd). */
const LOST = { x: 33.8, z: -32.9, w: 4.8, d: 4.8, ry: 0.15, fl: 7, fh: 1.5, seat: [0.55, 0.75] }, LOST_TOP = 0.4 + LOST.fl * LOST.fh + 1.63, LOST_SEAT = LOST_TOP + 1.42;
function lostHotel(k) {
  const { w, d, fl, fh } = LOST, H = 0.4 + fl * fh, R = k.rand, wall = '#bdb5a2', t = '#a39b8a', dark = '#23252e', board = ['#8a7358', '#766148', '#96805f'], ivy = ['#4f7a3e', '#5d8a45', '#426b38'], ao = k.ao;
  k.box(0, 0, 0, w + 0.24, 0.42, d + 0.24, GA.stoneD); k.box(0, 0.4, 0, w, H - 0.4, d, wall); k.box(0, 0.4 + fh, 0, w + 0.16, 0.13, d + 0.16, t); k.box(0, H - 0.06, 0, w + 0.44, 0.2, d + 0.44, t);
  for (const [ry, L, D, front] of [[0, w, d, 1], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => {
    const n = 4;
    for (let i = 0; i < 9; i++) k.box((R() - 0.5) * (L - 0.9), 0.6 + R() * (H - 2.6), D / 2, 0.4 + R() * 0.7, 0.5 + R() * 1.3, 0.05, R() < 0.55 ? '#a89f8b' : '#97765f');      // damp plaster, and bricks where it fell off
    for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) {
      const x = -L / 2 + (i + 0.5) * L / n, y = 0.72 + f * fh; if (front && !f && (i === 1 || i === 2)) continue;
      k.box(x, y - 0.07, D / 2 + 0.01, 0.66, 1.06, 0.08, t); k.box(x, y, D / 2 + 0.03, 0.46, 0.88, 0.08, dark); const q = f ? R() : 0.1;
      if (q < 0.36) for (let j = 0; j < 3; j++) k.box(x, y + 0.08 + j * 0.28, D / 2 + 0.1, 0.72, 0.19, 0.05, board[(i + j + f) % 3], { rz: (R() - 0.5) * 0.3 });
      else if (q < 0.5) k.box(x + 0.4, y - 0.05, D / 2 + 0.09, 0.26, 0.92, 0.05, '#5c6b5a', { rz: 0.14 + R() * 0.15 });      // a shutter on its last hinge
      if (front && f && f < fl - 1 && i % 2 === f % 2 && R() < 0.6) { k.box(x, y - 0.16, D / 2 + 0.28, 0.9, 0.09, 0.5, t); if (R() < 0.6) k.box(x, y - 0.08, D / 2 + 0.5, 0.9, 0.36, 0.06, '#7a5a48', { rz: (R() - 0.5) * 0.35 }); }
    }
    for (const e of [-1, 1]) k.box(e * (L / 2 - 0.08), 0.4, D / 2 + 0.02, 0.24, H - 0.4, 0.08, t);
    if (front) { /* the way in, nailed shut, under a sign that has lost its hold */
      k.box(0, 0.1, D / 2 + 0.02, 1.5, 1.7, 0.1, dark); for (let j = 0; j < 4; j++) k.box(0, 0.3 + j * 0.42, D / 2 + 0.12, 1.8, 0.24, 0.06, board[j % 3], { rz: (j % 2 ? -1 : 1) * 0.12 });
      k.box(0, 0.4 + fh * 1.12, D / 2 + 0.1, 3.2, 0.78, 0.1, '#6f6656', { rz: -0.07 }); k.ao = false; k.at(0, 0.4 + fh * 1.12 + 0.13, D / 2 + 0.18, 0, () => { lettering(k, 'HO', -0.86, 0.06, 0, 0.1, '#d8c79a'); k.at(-0.05, -0.12, 0, 0, () => lettering(k, 'T', 0, 0, 0, 0.1, '#d8c79a'), 1, 0, -0.5); lettering(k, 'EL', 0.82, -0.06, 0, 0.1, '#d8c79a'); }); k.ao = ao;
    }
  });
  const T = H + 0.13; mansard(k, 0, T, 0, w + 0.3, d + 0.3, 1.5, 0.62, '#4e5462', '#666b75');
  /* tiles are missing: the hole shows the beams */
  k.at(-1, LOST_TOP + 0.02, -0.7, 0.2, () => { k.box(0, -0.02, 0, 1.7, 0.05, 1.5, dark); for (const x of [-0.6, -0.15, 0.35]) k.box(x, 0.02, 0, 0.12, 0.1, 1.6, board[1], { ry: x * 0.2 }); k.box(0.75, 0.02, 0.3, 0.5, 0.07, 0.8, '#666b75', { rz: 0.3, ry: 0.4 }); });
  k.at(-1.2, T + 0.1, d / 2 - 0.05, 0, () => { k.box(0, 0, 0, 1.1, 1, 0.4, t); k.gable(0, 1, 0, 1.4, 0.5, 0.6, '#4e5462'); k.box(0, 0.15, 0.2, 0.55, 0.7, 0.06, dark); k.box(0, 0.4, 0.26, 0.8, 0.16, 0.05, board[0], { rz: 0.3 }); });
  k.at(-1.9, LOST_TOP - 0.1, 1.3, 0, () => { k.cyl(0, 0, 0, 0.05, 0.07, 0.8, 5, GA.woodD); k.ball(0, 1, 0, 0.42, ivy[1], { detail: 0 }); k.ball(0.22, 0.75, 0.1, 0.28, ivy[0], { detail: 0 }); });      // a young birch has moved in
  /* the wide old chimney */
  k.at(LOST.seat[0], LOST_TOP, LOST.seat[1], 0.5, () => { k.box(0, -0.2, 0, 1.75, 1.46, 0.8, '#9a6a56'); for (const [x, y] of [[-0.5, 0.3], [0.4, 0.7], [0.1, 0.1]]) k.box(x, y, 0.4, 0.5, 0.2, 0.05, '#85584a'); k.box(0, 1.24, -0.02, 2.05, 0.18, 1.05, '#8d8a84'); });
  /* ivy climbs up two corners, weeds stand at the foot */
  for (const [x0, z0, dx, dz, h] of [[w / 2 + 0.05, d / 2 + 0.05, -1, 0, 8.5], [w / 2 + 0.05, d / 2 - 0.4, 0, -1, 6.5], [-w / 2 - 0.05, d / 2 + 0.05, 1, 0, 4.5]]) for (let i = 0; i < h * 2.6; i++) { const y = Math.pow(R(), 1.3) * h, o = R() * 1.9 * (1 - y / h * 0.8); k.ball(x0 + dx * o, 0.3 + y, z0 + dz * o, 0.22 + R() * 0.2, ivy[i % 3], { detail: 0, sx: dx ? 1.2 : 0.45, sz: dz ? 1.2 : 0.45 }); }
  for (let i = 0; i < 9; i++) { const x = -w / 2 + i / 8 * w; k.ball(x, 0.12, d / 2 + 0.55 + R() * 0.4, 0.16 + R() * 0.16, ivy[i % 3], { detail: 0, sy: 1.3 }); } k.rail(-w / 2, d / 2 + 1.05, w / 2, d / 2 + 1.05, 0.08, 0.75, '#8d8578', { gap: 0.6, post: 0.08, cap: 0.07, capW: 0.08 });
}
/* A boy and a girl side by side, legs over the edge, her head on his shoulder. y = 0 is what they sit on, they look to +z and up. */
function lostPair() {
  const k = new Kit(77), skin = '#f3c39b', jeans = '#3a4a6b'; k.ao = false; k.glow = 0.1;
  const legs = (x, c, shoe) => { for (const e of [-0.1, 0.1]) { k.box(x + e, 0, 0.2, 0.16, 0.17, 0.52, c); k.box(x + e, -0.38, 0.42, 0.14, 0.46, 0.15, c); k.box(x + e, -0.46, 0.46, 0.16, 0.12, 0.26, shoe); } };
  legs(-0.25, jeans, '#ffffff'); k.box(-0.25, 0.06, -0.02, 0.42, 0.58, 0.28, '#2f6fb0', { rx: -0.1 }); k.ball(-0.27, 0.85, -0.06, 0.2, skin, { detail: 1 }); k.dome(-0.27, 0.87, -0.09, 0.225, 0.2, 7, '#1b1a20', { rx: -0.45 }); k.box(-0.27, 0.72, -0.24, 0.32, 0.24, 0.1, '#1b1a20');
  legs(0.25, skin, '#d8372f'); k.box(0.24, 0, 0.12, 0.46, 0.2, 0.46, '#cf2430'); k.box(0.24, 0.06, -0.02, 0.36, 0.54, 0.26, '#cf2430', { rz: 0.3 }); k.ball(0.04, 0.76, 0, 0.18, skin, { detail: 1 }); k.dome(0.05, 0.77, -0.03, 0.21, 0.19, 7, '#6e4429', { rz: 0.5, rx: -0.3 }); k.box(0.12, 0.3, -0.17, 0.3, 0.52, 0.1, '#6e4429', { rz: 0.28 });
  k.beam([-0.4, 0.52, -0.18], [0.34, 0.4, -0.22], 0.13, '#2f6fb0'); k.beam([0.34, 0.4, -0.2], [0.4, 0.32, 0.02], 0.12, '#2f6fb0'); k.beam([0.02, 0.42, 0.12], [-0.12, 0.16, 0.32], 0.1, '#cf2430'); k.beam([-0.46, 0.5, 0], [-0.2, 0.18, 0.32], 0.11, '#2f6fb0');
  return k;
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
  for (const [x, z, q] of [[-5.1, -4, 0.8], [-6.5, -3.2, 0.7], [4.9, -3.2, 0.7], [5, -2.4, 0.5]]) k.fir(x, z, q, H(x, z) - 0.2);
  for (const [x, z, q] of [[-4.6, -2.8, 0.8], [4.7, -3.6, 0.6]]) k.ball(x, H(x, z) + q * 0.3, z, q, k.rand() < 0.5 ? GA.moss : GA.mossD, { detail: 0, sy: 0.7, ry: x });
  /* dark slabs, and the water on them in strands, white where it drops */
  const nu = 22, zs = []; for (let i = 0; i <= 21; i++) zs.push(mix(FALL_END, -7.1, i / 21));
  const P = (i, j, up) => { const z = zs[i], u = j / nu * 2 - 1, r = Math.sin(i * 12.9 + j * 78.2) * 43758.5, q = (r - Math.floor(r) - 0.5) * (i && i < 21 ? 1 : 0); return [fallX(z) + (u + q * 0.05) * fallHalf(s, z), fallBed(s, u, z) + up + (up ? 0 : q * 0.08), z + (up ? 0.26 : 0)]; }, ao = k.ao;
  for (let i = 0; i < 21; i++) for (let j = 0; j < nu; j += 2) k.quad(P(i + 1, j, 0), P(i, j, 0), P(i, j + 2, 0), P(i + 1, j + 2, 0), wetRock[(i * 3 + j) % 4]);
  k.ao = false; k.glow = s >= 4 ? 0.2 : 0.12;
  if (!out.move) for (let i = 0; i < 21; i++) for (let j = 0; j < nu; j++) {      // on its own, without the game: still strands
    const u = (j + 0.5) / nu * 2 - 1, z = (zs[i] + zs[i + 1]) / 2; if (fallWet(s, u, z)) k.quad(P(i + 1, j, 0.26), P(i, j, 0.26), P(i, j + 1, 0.26), P(i + 1, j + 1, 0.26), (j + i) % 3 ? '#eaf8fe' : '#c4ecf9');
  }
  k.glow = 0; k.ao = ao;
  /* The water: ribbons that shaders/cascade.gdshader lets flow. The rock parts the fan in three, less with every star; foam spreads where it lands, and fine spray hangs over it. */
  if (out.move) {
    const top = -7.1, foot = FALL_END + 0.1, n = 46, open = 1 - s * 0.12, bed = (u, z) => [-0.3, 0, 0.3].reduce((a, d) => a + fallBed(s, u, Math.min(foot, z + d)) / 3, 0);
    [[-1, -0.56, 0.1], [-0.5, 0.5, 0], [0.68, 1, 0.16]].forEach(([a, b, thin], i) => {
      const edge = (e, v, k) => { const t = smooth(0.1, 0.55, v), mid = (a + b) / 2; return mix([[-1, -0.45], [-0.45, 0.58], [0.58, 1]][i][k], mid + (e - mid) * (1 - thin * open * t), t * (0.35 + 0.65 * open)) + 0.05 * Math.sin(v * 9 + i * 2 + k * 3) * t; };
      const rows = Array.from({ length: n + 1 }, (_, r) => { const z = mix(top, foot, r / n), v = fallV(z), A = edge(a, v, 0), B = edge(b, v, 1), m = Math.max(3, Math.round((b - a) * 9)); return Array.from({ length: m + 1 }, (_, j) => { const u = mix(A, B, j / m), h = fallHalf(s, z); return [fallX(z) + u * h, Math.max(-0.75, bed(u, z) + 0.2 + 0.1 * Math.sin(Math.PI * j / m)), z + 0.28]; }); });
      ribbon(out, rows, (b - a) * w, i, 0.5);
    });
    ribbon(out, Array.from({ length: 7 }, (_, r) => Array.from({ length: 13 }, (_, j) => { const u = j / 6 - 1, t = r / 6; return [fallX(foot) + u * (w + 0.25 * t), -0.25 - 0.03 * t, foot - 0.75 + 0.3 * Math.sin(u * 7 + 1) + t * (2.8 - 0.7 * u * u)]; })), w * 2, 3, true);
    spray(out, [[fallX(foot) - w * 0.6, 0.1, foot + 0.5], [fallX(foot) + w * 0.65, 1.7, foot + 1]], 6 + s, 5.5, 1.2);
    /* the lower falls, from the bridge down to the river: tools/relief.py has pulled the drop of the stream that high. Written for a drop of five metres; sink() makes it as deep as the river lies below the street now (LEVEL there) */
    const sink = (y) => y > -0.66 ? y : -0.66 + (y + 0.66) * 0.7;
    const c = Math.cos(FALLS.ry), q = Math.sin(FALLS.ry), at = (t, y, o) => { const dx = 15.5 - t * 0.77 + o * 0.64 - FALLS.x, dz = -18.2 + t * 0.64 + o * 0.77 - FALLS.z; return [c * dx - q * dz, y, q * dx + c * dz]; };
    const drop = [[-0.95, -0.4], [-0.4, -0.38], [-0.15, -0.38], [0.12, -0.5], [0.45, -0.76], [0.75, -1.25], [1, -1.95], [1.2, -2.75], [1.38, -3.65], [1.53, -4.55], [1.66, -5.4]], L = []; for (let i = 0; i < drop.length - 1; i++) for (let e = 0; e < 3; e++) L.push([0, 1].map((k) => mix(drop[i][k], drop[i + 1][k], e / 3))); L.push(drop.at(-1));
    ribbon(out, L.map(([t, y], r) => Array.from({ length: 11 }, (_, j) => { const u = j / 5 - 1, v = r / (L.length - 1); return at(t + u * u * (0.35 * (1 - v) ** 4 - 0.16 * v) + 0.06 * Math.sin(j * 2.4), sink(y), u * mix(1.85, 2.2, v)); })), 4.1, 5, 0.37);
    ribbon(out, Array.from({ length: 7 }, (_, r) => Array.from({ length: 11 }, (_, j) => { const u = j / 5 - 1, t = r / 6; return at(1.1 + 0.2 * Math.sin(u * 8) + t * (2.6 - 0.8 * u * u), sink(-5.02 - 0.06 * t), u * (1.9 + 0.3 * t)); })), 4, 7, true);
    spray(out, [at(1.9, sink(-4.8), -1.2), at(2.3, sink(-3.3), 1.3)], 5 + s, 4.5, 1);
    /* the stream from the pool to the edge of the lower falls: what the plan of the town has there lies still, tools/relief.py takes it out */
    { const bed = streamPlan().side.slice(0, 9), rows = [], turn = (x, y, z) => { const t = -(x - 15.5) * 0.77 + (z + 18.2) * 0.64, o = (x - 15.5) * 0.64 + (z + 18.2) * 0.77, wide = mix(2.6, 1.84, clamp01((t + 1.9) / 0.9)); return at(Math.min(t, -0.35), y, t > -1.9 ? Math.max(-wide, Math.min(wide, o)) : o); };      /* at the edge no wider than what falls: the ground drops away beside it */
      for (let i = 0; i < 8; i++) { const n = Math.max(1, Math.round(Math.hypot(STREAM[i + 1][0] - STREAM[i][0], STREAM[i + 1][1] - STREAM[i][1]) / 0.5)); for (let e = i ? 1 : 0; e <= n; e++) { const t = e / n, [l, r] = [0, 1].map((b) => [0, 1].map((a) => mix(bed[i][b][a], bed[i + 1][b][a], t))); rows.push(Array.from({ length: 13 }, (_, j) => { const u = -0.03 + 1.06 * j / 12; return turn(mix(l[0], r[0], u), mix(STREAM[i][3], STREAM[i + 1][3], t) + 0.03, mix(l[1], r[1], u)); })); } }
      ribbon(out, rows, 5, 9, 0.2); }
    out.jets = [];
    /* The rock it runs down over: one closed body from under the bridge to below the river, further down wide enough to end inside both walls (not at the top: it would stick out of the meadow), else one looks through beside the water and at the foot */
    const body = [[-2.3, -0.62], [-1.2, -0.62], [-0.3, -0.66], [0.15, -0.8], [0.4, -1.15], [0.65, -1.7], [0.85, -2.4], [1.02, -3.2], [1.18, -4.1], [1.32, -5], [1.5, -5.45], [2.4, -5.5], [3.4, -5.55], [4.6, -5.6]], half = 12;
    const rock = body.map(([t, y], r) => Array.from({ length: half + 1 }, (_, j) => { const e = Math.sin(r * 12.9 + j * 78.2) * 43758.5, q = e - Math.floor(e) - 0.5, steep = r > 3 && r < 10 ? 1 : 0; return at(t - 0.1 * steep + q * 0.2 * steep, sink(y + q * 0.14 * steep - 0.6 * smooth(0.6, 0.85, Math.abs(j / half * 2 - 1)) * smooth(-3, -1.2, y)), (j / half * 2 - 1) * mix(2.3, 3.5, smooth(-1.6, -4.4, y))); })), ao1 = k.ao; k.ao = false;
    for (let i = 0; i < rock.length - 1; i++) for (let j = 0; j < half; j++) k.quad(rock[i + 1][j], rock[i + 1][j + 1], rock[i][j + 1], rock[i][j], (i < 3 || i > 9) && Math.abs(j + 0.5 - half / 2) < 9 ? '#3faaa0' : wetRock[(i * 3 + j) % 4]);
    k.ao = ao1;
    /* stones at the foot of the upper falls, where the rock ends between the strands */
    for (const [u, z, r] of [[-0.69, 0.05, 0.42], [0.68, 0.3, 0.5], [-1.1, 0, 0.55], [-0.86, 0.35, 0.3], [-0.52, 0.05, 0.42], [0.62, 0.1, 0.45], [0.8, 0.4, 0.28], [1.08, 0, 0.6]]) k.ball(fallX(foot) + u * w, -0.12, foot + z, r, wetRock[Math.round(Math.abs(u) * 7) % 4], { detail: 0, sx: 1.25, sy: 0.75, ry: u * 9 });
  }
  /* the big mossy boulder in front of the fan, and smaller ones in the pool and on its banks */
  k.ball(2.5, 0.1, 0.7, 1.15, GA.rock, { detail: 0, sx: 1.25, sy: 0.85, ry: 0.5, rz: 0.25 }); k.ball(2.75, 0.72, 0.5, 0.75, GA.moss, { detail: 0, sx: 1.2, sy: 0.4, ry: 0.5 });
  for (const [x, z, r] of [[-3.5, 0.9, 0.8], [-2.6, 1.7, 0.5], [3.3, 1.9, 0.55], [-3.9, 2.1, 0.45], [0.3, 1.3, 0.34], [1.3, 5.2, 0.36], [-0.9, 7.6, 0.34], [-1.5, 5.6, 0.3]]) k.ball(x, -0.15, z, r, r > 0.5 ? GA.rock : x > 0 ? GA.rockL : GA.rockD, { detail: 0, sx: 1.2, sy: 0.8, ry: x });
  /* the lip: the stream comes out between boulders of the mountain, no bridge up here */
  for (const [x, y, z, r, c] of [[-2.3, 8.7, -6.9, 1.05, GA.rockD], [-3.5, 8.9, -7.4, 0.95, GA.rock], [2.4, 8.75, -7, 1, GA.rock], [3.6, 8.9, -7.3, 1.1, GA.rockD], [-2, 8.1, -5.9, 0.7, GA.rock], [2.5, 8, -5.8, 0.75, GA.rockL]]) k.ball(fallX(z) + x, y, z, r, c, { detail: 0, sx: 1.15, sy: 0.85, ry: x * 3 });
  for (const [x, y, z, r] of [[-3.4, 9.6, -7.3, 0.7], [3.7, 9.65, -7.2, 0.8]]) k.ball(fallX(z) + x, y, z, r, GA.moss, { detail: 0, sy: 0.45, ry: x });
  /* the stone bridge that carries the street */
  k.at(0, 0, FALLS.road, FALLS_STREET, () => {
    for (const e of [-1, 1]) {
      const z = e * 3.22, L = 8.4; k.arch(0, -1.5, z, L, 1.6, 0.34, 4, 1.35, e > 0 ? stone : GA.stoneD, { seg: 9 }); k.box(0, 0.06, z, L, 0.24, 0.4, stone); k.box(0, 0.76, z, L + 0.2, 0.12, 0.46, s >= 5 ? '#fffaf0' : '#d8d5ca'); for (let i = 0; i < 4; i++) { const x = (i - 1.5) * 2.02; k.box(x, 0.3, z, 1.66, 0.46, 0.1, '#2e3541'); k.cyl(x, 0.52, z - 0.09, 0.13, 0.13, 0.18, 6, '#59637a', { rx: Math.PI / 2 }); if (i) k.box(x - 1.01, 0.1, z, 0.36, 0.7, 0.44, stone); }
      for (const x of [-L / 2, L / 2]) { k.box(x, 0, z, 0.66, 0.95, 0.66, stone); k.box(x, 0.95, z, 0.8, 0.12, 0.8, '#d8d5ca'); if (s >= 2) k.lamp(x, z, 1.7, 1.05); }
      if (s >= 1) for (let i = 0; i < 4; i++) { const x = (i - 1.5) * 1.7; k.box(x, 0.5, z + e * 0.4, 1.1, 0.26, 0.3, GA.woodD); k.ball(x - 0.25, 0.84, z + e * 0.34, 0.24, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 1.3 }); k.ball(x + 0.28, 0.82, z + e * 0.34, 0.22, i % 2 ? GA.ger : '#ffffff', { detail: 0, sx: 1.3 }); }
    }
  });
  /* benches, then a terrace by the pool, a footbridge in the spray, a lookout. All of it is one walk: from the pavement up to the terrace,
     over the bridge and down the other bank to the pavement again, so nothing of it stands in the grass without a way to it. */
  const rail = s >= 4 ? iron : GA.woodD, fine = { gap: 0.8, post: 0.1, cap: 0.1, capW: 0.14, capColor: s >= 5 ? '#e9e6dc' : undefined };
  const way = (L) => { const ao = k.ao; k.ao = false; const n = L.map((_, i) => { const p = L[Math.max(0, i - 1)], q = L[Math.min(L.length - 1, i + 1)], l = Math.hypot(q[0] - p[0], q[1] - p[1]); return [-(q[1] - p[1]) / l * 0.75, (q[0] - p[0]) / l * 0.75]; }); for (let i = 1; i < L.length; i++) { const [a, b, m, o] = [L[i - 1], L[i], n[i - 1], n[i]]; k.quad([a[0] + m[0], 0.05, a[1] + m[1]], [b[0] + o[0], 0.05, b[1] + o[1]], [b[0] - o[0], 0.05, b[1] - o[1]], [a[0] - m[0], 0.05, a[1] - m[1]], '#e0d2ae'); } k.ao = ao; };
  if (s >= 1) { k.bench(-4.3, 9.3, 2.8); k.bench(3.9, 9.1, -2.8); }
  if (s >= 2) {
    const x = 5.8, z = 6; k.box(x, 0.02, z, 3.6, 0.34, 4.6, GA.stone); k.box(x, 0.36, z, 3.8, 0.1, 4.8, GA.woodL); k.rail(x - 1.8, s >= 3 ? 5.5 : z - 2.3, x - 1.8, z + 2.3, 0.46, 0.62, rail, fine); k.rail(x - 1.8, z - 2.3, x + 1.8, z - 2.3, 0.46, 0.62, rail, fine); k.at(0, 0.36, 0, 0, () => k.bench(x + 1.1, z + 0.6, -Math.PI / 2));
    k.box(x + 0.3, 0.02, z + 2.55, 1.7, 0.24, 0.42, GA.stone); way([[6.1, 8.6], [6.15, 9.6], [6.3, 10.5], [6.5, 11.25]]);
  }
  if (s >= 3) {
    const bz = 4.6, L = 7.4, by = 0.95; for (const d of [-0.55, 0.55]) k.arch(0, -0.7, bz + d, L, by + 0.7, 0.24, 5.4, 1.35, d > 0 ? stone : GA.stoneD, { seg: 9 }); k.box(0, by, bz, L, 0.18, 1.5, '#d8d5ca'); for (const d of [-0.68, 0.68]) k.rail(-L / 2, bz + d, L / 2, bz + d, by + 0.18, 0.5, rail, { ...fine, gap: 0.7, post: 0.09, cap: 0.09, capW: 0.15 });
    for (let i = 0; i < 3; i++) k.box(-L / 2 - 0.18 - i * 0.36, 0, bz, 0.38, by - 0.05 - i * 0.3, 1.4, stone); for (let i = 0; i < 2; i++) k.box(L / 2 + 0.18 + i * 0.36, 0.3, bz, 0.38, by - 0.35 - i * 0.24, 1.4, stone);      // down to the bank, and onto the terrace
    way([[-4.6, 4.6], [-5.3, 4.65], [-6, 5], [-6.55, 5.7], [-6.8, 6.7], [-6.85, 7.8], [-6.7, 9.15]]);
  }
  if (s >= 4) {
    const x = -4.2, z = 7.1, y = 1.15; for (const a of [-1, 1]) for (const b of [-1, 1]) k.box(x + a, 0, z + b, 0.22, y, 0.22, GA.woodD); k.box(x, y, z, 2.7, 0.18, 2.7, GA.woodL); for (const [a, b, c, d] of [[1.25, -1.25, 1.25, 1.25], [-1.25, -1.25, 1.25, -1.25], [-1.25, 1.25, 1.25, 1.25]]) k.rail(x + a, z + b, x + c, z + d, y + 0.16, 0.6, GA.woodD, { gap: 0.8, post: 0.1, cap: 0.1, capW: 0.14 }); for (let i = 0; i < 3; i++) k.box(x - 1.5 - i * 0.32, 0, z, 0.34, y - 0.1 - i * 0.36, 1.3, GA.wood);
    for (const q of [-2.4, 2.8]) k.mark(q, 1.4, 0.4, '#8fd8ff', 1.3); k.mark(0, 6, -4, '#8fd8ff', 1.1);
  }
  if (s >= 5) { ['#ff8f8f', '#ffc97a', '#fff0a0', '#9fe3ae', '#93cdfb'].forEach((c, i) => { const r = 3.3 - i * 0.1, P = arcPts(0, 0, r, r, 0.35, Math.PI - 0.35, 14); k.glow = 0.12; for (let j = 0; j < 14; j++) k.beam([P[j][0] - 0.6, P[j][1] - 0.9, 0.1], [P[j + 1][0] - 0.6, P[j + 1][1] - 0.9, 0.1], 0.09, c, 0.04); k.glow = 0; }); gardenBed(k, -8.7, 6.7, 1.5, 0.9, 6, [GA.ger, '#fff', C.pink]); gardenBed(k, 8.4, 10, 2, 0.8, 7, [GA.ger, '#fff', C.pink]); }
}

/* ---------- 2 Rock spa, 20 x 18 ---------- */
function steam(k, out, x, y, z, i = 0) {
  mover(k, out, { mode: 'puff', n: 3, sec: 6.5 + i * 0.7, off: i * 0.17, pts: [[x, y, z], [x + 0.4, y + 1.1, z - 0.2], [x - 0.2, y + 2.4, z - 0.5]] }, (q) => { q.ao = false; q.glow = 0.12; q.ball(0, 0, 0, 0.3, '#ffffff', { detail: 1, sy: 0.6 }); q.ball(0.3, 0.02, 0.1, 0.2, '#f1f8fc', { detail: 0, sy: 0.7 }); q.glow = 0; q.ao = true; });
}
/* A pool with straight sides, as long concrete basins are: x0..x1, z0..z1. */
function basin(k, x0, x1, z0, z1, s, n) {
  const y = 0.38, nx = Math.max(3, Math.round((x1 - x0) / 0.9)), nz = Math.max(2, Math.round((z1 - z0) / 0.9)), w = 0.34, c = s >= 3 ? '#efe9dc' : GA.stone, mx = (x0 + x1) / 2, mz = (z0 + z1) / 2, L = x1 - x0, D = z1 - z0;
  for (const [x, z, a, b] of [[mx, z0 - w / 2, L + 2 * w, w], [mx, z1 + w / 2, L + 2 * w, w], [x0 - w / 2, mz, w, D], [x1 + w / 2, mz, w, D]]) k.box(x, 0.05, z, a, 0.46, b, c);
  const sw = k.sway, gl = k.glow, ao = k.ao, jt = k.jitter; k.sway = -0.05; k.glow = SHUT.on ? 0 : 0.19; k.ao = false; k.jitter = 0;
  const P = (i, j) => [mix(x0, x1, i / nx), y, mix(z0, z1, j / nz)];
  for (let i = 0; i < nx; i++) for (let j = 0; j < nz; j++) k.quad(P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j), i === 0 || j === 0 || i === nx - 1 || j === nz - 1 ? '#6fdde2' : '#3fc3d2');
  for (let i = 0; i < L * D * 0.7; i++) { const x = mix(x0 + 0.6, x1 - 0.6, k.rand()), z = mix(z0 + 0.3, z1 - 0.3, k.rand()), l = 0.2 + k.rand() * 0.25; k.quad([x - l, y + 0.1, z], [x, y + 0.1, z + 0.06], [x + l, y + 0.1, z], [x, y + 0.1, z - 0.06], '#c9f6f7'); }
  k.sway = sw; k.glow = gl; k.ao = ao; k.jitter = jt; if (s >= 4) k.mark(mx, 0.7, mz, '#6fe0ff', L > 5 ? 0.6 : 0.35);
  for (let i = 0; i < n; i++) bather(k, mix(x0 + 0.6, x1 - 0.6, (i * 0.618 + 0.3) % 1), 0.44, mix(z0 + 0.5, z1 - 0.4, (i * 0.38 + 0.55) % 1), i);
}
/* A warm spring that comes down a rock in three steps, and lands at z = foot. */
function cascade(k, out, x, foot, s) {
  const y = [0, 3.2, 3.5, 3.9, 4.4, 4.7][s], st = [[1, -2.9, 1.35], [0.66, -1.9, 1.6], [0.33, -1, 1.9]], c = [GA.rock, GA.rockD, GA.rockL];
  st.forEach(([t, z, w], i) => { const h = y * t, d = i ? 1.3 : 2.2; k.box(x, 0, foot + z - d / 2 + 0.85, w * 2, h, d, c[i]); });
  for (const e of [-1, 1]) for (const [u, t, z, r] of [[1.75, 0.98, -3.1, 1.15], [1.95, 0.6, -2, 1.25], [2.1, 0.26, -0.9, 1.05], [2.3, 0.02, -0.1, 0.5]]) k.ball(x + e * (u + 0.1 * Math.sin(u * 9 + e)), y * t * 0.62, foot + z + e * 0.12, r, c[Math.floor(u * 7 + e + 1) % 3], { detail: 0, sy: Math.max(0.8, y * t * 0.5 / r) });
  k.ball(x - 1.9, y * 0.98, foot - 3.2, 0.7, GA.moss, { detail: 0, sy: 0.4 }); k.ball(x + 2.1, y * 0.86, foot - 2.6, 0.6, GA.mossD, { detail: 0, sy: 0.4 });
  /* the water lies on each step and then drops over its edge, a little wider every time */
  const g = 0.09, line = []; st.forEach(([t, z], i) => { const e = foot + z + 0.85 + g, h = y * t + g; line.push([h, e - (i ? 0.6 : 1.5)], [h, e - 0.12], [h - 0.16, e + 0.08]); }); line.push([0.36, foot + 0.34]);
  const N = 5, half = (j) => mix(0.55, 1.15, j / (line.length - 1)), cols = ['#a9e6f2', '#ffffff', '#d3f4fa', '#ffffff', '#b9ebf5'], P = (i, j) => [x + (i / N * 2 - 1) * half(j) + Math.sin(i * 2.7 + j * 1.3) * 0.07, line[j][0], line[j][1] + (i > 0 && i < N ? 0.05 : 0)];
  const ao = k.ao, jt = k.jitter; k.ao = false; k.jitter = 0; k.glow = SHUT.on ? 0 : 0.16;
  for (let j = 0; j < line.length - 1; j++) for (let i = 0; i < N; i++) k.quad(P(i, j), P(i, j + 1), P(i + 1, j + 1), P(i + 1, j), cols[i]);
  for (let i = 0; i < 9; i++) k.ball(x + (i / 8 * 2 - 1) * 1.25, 0.38, foot + 0.42 + 0.2 * Math.sin(i * 2.4), 0.17 + 0.07 * Math.sin(i * 4), '#ffffff', { detail: 0, sy: 0.6 });
  k.glow = 0; k.ao = ao; k.jitter = jt;
  for (const [u, sec] of [[-0.55, 2.3], [0.05, 2], [0.6, 2.5]]) mover(k, out, { mode: 'fall', n: 5, sec, off: u, pts: line.map((q, j) => [x + u * half(j), q[0] + 0.05, q[1] + 0.05]) }, (q) => { q.ao = false; q.glow = 0.2; q.box(0, -0.2, 0, 0.13, 0.42, 0.1, '#ffffff'); q.glow = 0; q.ao = true; });
}
/* A water slide: one smooth trough, swept along a curve that turns once above the pool. */
function waterSlide(k, out, y0) {
  const cx = 3, cz = 0.75, r = 1.55, C0 = [[1.5, cz - r], [2.2, cz - r]], T = [], n = 40;
  for (const q of C0) T.push(q); for (let i = 0; i <= n; i++) { const a = -Math.PI / 2 + i / n * 7.7; T.push([cx + Math.cos(a) * r, cz + Math.sin(a) * r]); }
  const e = T.at(-1), f = T.at(-2), l = Math.hypot(e[0] - f[0], e[1] - f[1]); for (let i = 1; i <= 3; i++) T.push([e[0] + (e[0] - f[0]) / l * 0.3 * i, e[1] + (e[1] - f[1]) / l * 0.3 * i]);
  const cum = [0]; for (let i = 1; i < T.length; i++) cum.push(cum[i - 1] + Math.hypot(T[i][0] - T[i - 1][0], T[i][1] - T[i - 1][1])); const at = T.map(([x, z], i) => [x, mix(y0, 0.52, Math.pow(cum[i] / cum.at(-1), 0.92)), z]);
  const M = 6, ring = (i, R) => { const a = at[Math.max(0, i - 1)], b = at[Math.min(at.length - 1, i + 1)], h = Math.hypot(b[0] - a[0], b[2] - a[2]), sx = (b[2] - a[2]) / h, sz = -(b[0] - a[0]) / h; return Array.from({ length: M + 1 }, (_, j) => { const u = -Math.PI * 0.98 * j / M; return [at[i][0] + sx * Math.cos(u) * R, at[i][1] + 0.42 + Math.sin(u) * R, at[i][2] + sz * Math.cos(u) * R]; }); };
  const face = (a, b, c, d, m, out1, col) => { const u = [c[0] - a[0], c[1] - a[1], c[2] - a[2]], v = [d[0] - b[0], d[1] - b[1], d[2] - b[2]], w = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], t = w[0] * (a[0] - m[0]) + w[1] * (a[1] - m[1] - 0.42) + w[2] * (a[2] - m[2]); const Q = (t > 0) === out1 ? [a, b, c, d] : [d, c, b, a]; k.raw([...Q[0], ...Q[1], ...Q[2], ...Q[0], ...Q[2], ...Q[3]], col); };
  const ao = k.ao, jt = k.jitter; k.ao = false; k.jitter = 0;
  for (let i = 0; i < at.length - 1; i++) {
    const A = ring(i, 0.42), B = ring(i + 1, 0.42), a = ring(i, 0.35), b = ring(i + 1, 0.35), m = at[i];
    for (let j = 0; j < M; j++) { face(A[j], B[j], B[j + 1], A[j + 1], m, true, '#e8702a'); face(a[j], b[j], b[j + 1], a[j + 1], m, false, j === 2 || j === 3 ? '#a6e8f2' : '#ffa25c'); }
    for (const j of [0, M]) { const q = [A[j], B[j], b[j], a[j]], u = [q[2][0] - q[0][0], 0, q[2][2] - q[0][2]], v = [q[3][0] - q[1][0], 0, q[3][2] - q[1][2]]; u[2] * v[0] - u[0] * v[2] > 0 ? k.quad(...q, '#ffb97c') : k.quad(q[3], q[2], q[1], q[0], '#ffb97c'); }
  }
  k.ao = ao; k.jitter = jt; for (const i of [12, 24, 34]) k.cyl(at[i][0], 0.1, at[i][2], 0.09, 0.09, at[i][1] - 0.08, 6, '#dfe6ea');
  mover(k, out, { mode: 'ski', n: 1, sec: 6.5, pts: at.map((q) => [q[0], q[1] + 0.12, q[2]]) }, (q) => { q.box(0, 0, 0, 0.3, 0.42, 0.24, '#f3c39b'); q.box(0, 0, 0.3, 0.26, 0.14, 0.5, '#2f7de0'); q.ball(0, 0.58, 0, 0.17, '#f3c39b', { detail: 0 }); q.dome(0, 0.58, 0, 0.19, 0.18, 6, '#5a3b28'); });
}
/* After the real one from 1968: a long house of bare concrete, set into the rock, with terraces, flower boxes and outside stairs. */
function buildTherme(k, s, out) {
  if (SHUT.on) { k.mark = () => k; k.lit = (g, fn) => { const o = k.glow; k.glow = g < 0 && g > -1 ? -1 : 0; fn(k); k.glow = o; return k; }; }
  plaza(k, 'therme', s); const Ht = 6.5, foot = (x) => mix(-6.2, -4.5, smooth(3.4, 5, x)), H = (x, z) => (Ht * (0.88 + 0.12 * Math.sin(x * 0.55 + 1)) + bump(x, z) * 0.6) * (1 - smooth(foot(x) - 1.5, foot(x), z)) * (1 - smooth(7.2, 9.4, Math.abs(x) + bump(z, x) * 0.4)) - 0.02;   // the foot of the mountain, the same at every level; the slope goes on behind it (spa in tools/outskirts.py)
  field(k, -9.4, 9.4, 18, -9.6, -3.8, 9, H, (x, y, z, up) => up > 0.72 && y > 1 ? (k.rand() < 0.5 ? GA.moss : GA.mossD) : k.rand() < 0.35 ? GA.rockL : k.rand() < 0.5 ? GA.rock : GA.rockD);
  for (const [x, z, q] of [[-7, -8.4, 0.8], [-1.6, -8.6, 0.9], [3, -8.5, 0.75], [7, -7.6, 0.85]]) k.fir(x, z, q, H(x, z) - 0.15); out.h = Ht + 2.6;
  const big = [0, [1.6, 7.6, -0.9, 1.9], [1.4, 8, -0.9, 2.4], [1, 8.2, -0.9, 2.8], [0.9, 8.2, -0.9, 3], [0.9, 8.2, -0.9, 3]][s];
  basin(k, ...big, s, [0, 1, 3, 5, 6, 7][s]); cascade(k, out, 6.5, big[2] - 0.05, s); steam(k, out, 5, 0.6, 1.6, 0); if (s >= 3) steam(k, out, 7.6, 0.6, 1.9, 2);
  if (s === 1) {
    k.at(-4.2, 0.1, -1.4, 0.12, () => chalet(k, 4.4, 3.4, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.3, balcony: false, chimney: false }));
    k.box(-1.2, 0.1, 3, 0.16, 1.8, 0.16, GA.woodD, { rz: 0.1 }); k.box(-1.2, 1.5, 3.08, 1.5, 0.6, 0.1, GA.wood, { rz: 0.16 }); k.rubble(-6.6, 3.2, 1.4, 8, GA.rockD); k.bush(7.6, 4, 1.2); k.bush(-7.4, 5.4, 1); k.cyl(-1.6, 0.1, 0.8, 0.36, 0.3, 0.7, 8, GA.wood); return;
  }
  const con = s >= 5 ? '#efe7d5' : s >= 3 ? '#dad2c1' : '#bcb5a5', conD = s >= 5 ? '#c9c2b2' : s >= 3 ? '#b3ad9f' : '#9a9488', fl = [0, 0, 1, 2, 3, 3][s], fh = 1.75, w = [0, 0, 8.6, 10, 10.8, 10.8][s], x1 = 1.9, x0 = x1 - w, mx = (x0 + x1) / 2, zb = -6.3, zf = -2.7;
  const flowers = (a, b, y, z) => { if (s < 4) return; const n = Math.round((b - a) / 0.75); for (let i = 0; i < n; i++) { const x = mix(a, b, (i + 0.5) / n); k.ball(x, y, z, 0.2, ['#ffd23c', '#ffc21f', '#7cb950'][i % 3], { detail: 0, sy: 0.75 }); } };
  /* a row of dark panes between slim concrete posts; some have light at night */
  const panes = (a, b, y, h, z, warm) => { const n = Math.round((b - a) / 1.1), q = (b - a) / n; for (let i = 0; i <= n; i++) k.box(a + i * q, y, z + 0.06, 0.12, h, 0.14, conD); for (let i = 0; i < n; i++) k.lit(k.inner && dusk(0.03, 0.55), () => k.box(a + (i + 0.5) * q, y + 0.12, z + 0.02, q - 0.16, h - 0.2, 0.08, warm && i % 4 === 1 ? '#c8692f' : i % 2 ? '#5b8597' : '#4b7284')); };
  const stairs = (a, b, z) => { const n = 7; for (let i = 0; i < n; i++) k.box(mix(a[0], b[0], (i + 0.5) / n), mix(a[1], b[1], (i + 0.6) / n) - 0.12, z, Math.abs(b[0] - a[0]) / n + 0.05, 0.16, 0.62, conD); for (const e of [-0.36, 0.36]) k.beam([a[0], a[1] + 0.25, z + e], [b[0], b[1] + 0.25, z + e], 0.12, con, 0.5); };
  k.box(mx, 0.05, (zb + zf) / 2, w + 0.2, 0.2, zf - zb + 0.2, conD);
  for (let f = 0; f < fl; f++) {
    const y = 0.2 + f * fh; k.box(mx, y, (zb + zf) / 2, w, fh, zf - zb, '#8d8a84'); panes(x0 + 0.1, x1 - 0.1, y, fh - 0.12, zf, f === 1); k.at(x1, 0, (zb + zf) / 2, Math.PI / 2, () => panes(-1.7, 1.7, y, fh - 0.12, 0)); k.at(x0, 0, (zb + zf) / 2, -Math.PI / 2, () => panes(-1.7, 1.7, y, fh - 0.12, 0));
    if (!f) continue; const out1 = f === 1 ? 1.75 : 0.95, z = zf + out1; /* the terrace, with a concrete parapet */
    k.box(mx, y - 0.12, zf + out1 / 2, w + 0.5, 0.24, out1, con); k.box(mx, y + 0.02, z - 0.06, w + 0.5, 0.5, 0.14, con); for (const e of [x0 - 0.2, x1 + 0.2]) if (f === 1 || e < 0 || s < 4) k.box(e, y + 0.02, zf + out1 / 2, 0.14, 0.5, out1, con); flowers(x0, x1, y + 0.56, z);
    if (f === 1) for (const u of [0.04, 0.35, 0.66, 0.97]) k.box(mix(x0, x1, u), 0.1, z - 0.25, 0.24, y - 0.2, 0.24, conD);
  }
  const top = 0.2 + fl * fh, ov = fl > 1 ? 0.75 : 1.1; k.box(mx, top, (zb + zf) / 2 + ov / 2, w + 0.9, 0.46, zf - zb + ov, con); k.box(mx, top + 0.46, (zb + zf) / 2 + ov / 2, w + 0.5, 0.05, zf - zb + ov - 0.4, '#a39c90');
  for (let i = 0; i < 6; i++) k.at(mix(x0 + 1.1, x1 - 1.1, i / 5), top + 0.5, zf - 1.5 - (i % 2) * 1.1, 0, () => { k.box(0, 0, 0, 0.75, 0.2, 0.75, conD); k.lit(k.inner && dusk(0.03, 0.4), () => k.box(0, 0.18, 0, 0.6, 0.1, 0.6, '#a9cfdb')); });
  k.ao = false; k.lit(s >= 4 ? 0.3 : 0, () => lettering(k, 'FELSENTHERME', mx, top + 0.06, zf + ov + 0.04, s >= 5 ? 0.085 : 0.075, s >= 5 ? C.goldDark : '#2b6f86')); k.ao = true; out.h = Math.max(out.h, top + 1.6);
  k.box(-3.2, 0.1, zf + 0.12, 1.5, 1.5, 0.14, GA.woodD); if (fl >= 2) stairs([x0 + 0.1, 0.1], [x0 + 3, 0.2 + fh], zf + 2.15); if (fl >= 3) stairs([x1 - 2.8, 0.2 + fh], [x1 - 0.2, 0.2 + fh * 2], zf + 1.3);
  if (fl >= 3) for (const [i, u] of [0.2, 0.42, 0.62].entries()) parasol(k, mix(x0, x1, u), zf + 1.25, i % 2 ? '#f08a3c' : '#ffffff', 0.2 + fh - 0.35);
  if (s >= 3) { /* the glass wing, whose meadow roof runs into the hill */
    k.box(3.2, 0.1, -4.3, 2.5, 2.3, 2.6, '#8d8a84'); panes(2, 4.4, 0.15, 2.2, -3); k.box(3.2, 2.35, -4.4, 2.8, 0.24, 3, con); k.box(3.2, 2.58, -4.5, 2.6, 0.12, 2.8, GA.moss);
  }
  if (s >= 4) waterSlide(k, out, 0.2 + fh * 2 + 0.06);
  /* the quiet pool and the sun terrace */
  if (s >= 3) { basin(k, -7, -2.5, 2.3, 4.1, s, 2); steam(k, out, -5.6, 0.6, 3.2, 3); }
  const O = s >= 3 ? '#f08a3c' : '#ffffff'; for (const [x, z, a] of s >= 3 ? [[-8.4, 2.5, 1.5], [-8.4, 3.6, 1.5], [6, 4.3, Math.PI], [7, 4.2, Math.PI]] : [[-5.6, 3, 0.2], [-4.3, 3, 0.2], [6.6, 4, Math.PI]]) lounger(k, x, z, a, 0.1, O);
  parasol(k, s >= 3 ? -8.6 : -4.95, s >= 3 ? 1.4 : 2.4, '#ffffff'); if (s >= 3) parasol(k, 6.5, 4.9, '#ffffff'); if (s >= 4) { k.palm(9, 2.2, 0.55); k.palm(-1.6, 2.6, 0.55); parasol(k, 8.2, 4.1, '#f08a3c'); }
  if (s >= 5) { for (const e of [-1, 1]) { gardenBed(k, e * 5.4 + 0.4, 6.9, 2.6, 0.9, 8, ['#fff', '#ffd23c', '#8fd3ff']); k.flag(e * 8.2, 0.1, 5.9, 3.2, '#2f9fc8', { stripe: '#ffffff', w: 1 }); } out.jets.push([7.4, 0.5, 1.9, 0, 0, 1.1, 9]); }
  k.lamp(0.2, 6.2);
}

/* ---------- 3 Haus Hirt, 17 x 15 ---------- */
function hirtSign(k, w, y, z, gold) { k.box(0, y, z, w, 0.86, 0.14, gold ? '#4a3220' : GA.woodD); k.ao = false; k.lit(0.3, () => lettering(k, 'HAUS HIRT', 0, y + 0.15, z + 0.1, 0.11, gold ? C.gold : '#fff3d6')); k.ao = true; }
/* A stag, the sign of the valley. */
function stag(k, x, y, z, s, c, ry = 0) {
  k.at(x, y, z, ry, () => {
    k.loft([[0, 1.1, -0.62, 0.12, 0.14], [0, 1.08, -0.42, 0.22, 0.27], [0, 1.02, 0, 0.2, 0.24], [0, 1.06, 0.38, 0.22, 0.29], [0, 1.18, 0.62, 0.13, 0.2]], c); k.box(0, 1.1, -0.68, 0.14, 0.2, 0.1, '#fff3d6');
    k.loft([[0, 1.2, 0.5, 0.15, 0.24, 0.8], [0, 1.62, 0.74, 0.11, 0.17, 1], [0, 1.94, 0.82, 0.09, 0.12, 1.1]], c); k.loft([[0, 1.98, 0.72, 0.09, 0.11, 0.2], [0, 1.96, 0.9, 0.11, 0.13, 0.2], [0, 1.87, 1.12, 0.07, 0.08, 0.2], [0, 1.85, 1.22, 0.055, 0.055, 0.2]], c); k.ball(0, 1.87, 1.24, 0.04, C.dark, { detail: 0 });
    for (const e of [-1, 1]) { k.cyl(e * 0.15, 1.98, 0.72, 0.01, 0.05, 0.18, 4, c, { rz: e * -0.9 }); for (const f of [0.42, -0.42]) { k.beam([e * 0.15, 1.02, f], [e * 0.15, 0.5, f + (f > 0 ? 0.04 : -0.08)], 0.14, c); k.beam([e * 0.15, 0.5, f + (f > 0 ? 0.04 : -0.08)], [e * 0.15, 0.06, f], 0.08, c); k.box(e * 0.15, 0, f + 0.02, 0.1, 0.08, 0.13, C.dark); } k.beam([e * 0.08, 2.05, 0.8], [e * 0.5, 2.7, 0.62], 0.08, c); k.beam([e * 0.3, 2.38, 0.72], [e * 0.28, 2.8, 0.92], 0.07, c); k.beam([e * 0.5, 2.7, 0.62], [e * 0.36, 3.1, 0.72], 0.07, c); k.beam([e * 0.5, 2.7, 0.62], [e * 0.78, 3, 0.55], 0.07, c); }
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

/* ---------- 4 Ski slope: the finish lies at the edge of town (24 x 18), the runs come down a real mountainside behind it ----------
   The mountain itself is made by tools/outskirts.py with the same rise (mountY), 2 m lower, so the snow lies on top of it.
   Two groomed runs part at the top around an island of forest and meet again above the finish. */
const MOUNT = { half: 21, left: 30, len: 80, foot: -4 }, mountY = (t) => t <= 0 ? -0.3 : 0.5 * (t - 9 * (1 - Math.exp(-t / 9)));
const SKIERS = ['#e5393f', '#2f7de0', '#ffb52e', '#2f9e57', '#a347c9'];
/* middle and half width of the main run and of the forest run at z */
function runs(z) {
  const c = 1 + Math.sin(z * 0.085) * 2.4, w = 5 + Math.sin(z * 0.11 + 1) * 0.8 + 1.2 * smooth(-16, -5, z), v = 3 + 0.4 * Math.sin(z * 0.2), apart = smooth(16, 30, -z) * (1 - smooth(56, 72, -z));
  return [c, w, mix(c - w - v, -18 + Math.sin(z * 0.13) * 1.1, apart), v];
}
const pisteX = (z) => runs(z)[0], offRun = (x, z) => { const [c, w, d, v] = runs(z); return Math.min(Math.abs(x - c) - w, Math.abs(x - d) - v); };
/* steep pitches and flat stretches take turns, where the mountain has its steps of rock. The ground itself, with the snow on the runs
   and the forest, is one and the same mountain at every level: see run_height() in tools/outskirts.py, which has the same numbers. */
const PITCH = [[18, 3.2], [41, 4], [64, 3.6]];
const skiY = (x, z) => { const t = MOUNT.foot - z; return mountY(t) + 0.1 + 0.3 * smooth(4, 12, t) + PITCH.reduce((h, [t0, tall]) => h + tall * smooth(t0, t0 + 11, t) * (1 - smooth(t0 + 11, t0 + 27, t)), 0); };
const tint = (a, b, t) => { const f = (h, i) => parseInt(h.slice(i, i + 2), 16); return '#' + [1, 3, 5].map((i) => Math.round(mix(f(a, i), f(b, i), clamp01(t))).toString(16).padStart(2, '0')).join(''); };
/* A slim fir for the thousand metres of forest: few faces, snow = 0 to 1 */
function alpPine(k, x, y, z, s, snow) {
  const a0 = k.rand() * 6, n = 6, g = ['#2c6f50', '#33805b', '#286549'][Math.floor(k.rand() * 3)], cone = (y0, r, y1, c) => { for (let i = 0; i < n; i++) { const a = a0 + i / n * 6.2832, b = a0 + (i + 1) / n * 6.2832; k.raw([x, y + y1 * s, z, x + Math.cos(b) * r * s, y + y0 * s, z + Math.sin(b) * r * s, x + Math.cos(a) * r * s, y + y0 * s, z + Math.sin(a) * r * s], c); } };
  k.box(x, y, z, 0.24 * s, 0.8 * s, 0.24 * s, GA.woodD); cone(0.5, 1.25, 2.4, g); cone(1.5, 0.98, 3.3, tint(g, GA.snow, snow * 0.45)); cone(2.5, 0.68, 4.2, tint(g, GA.snow, snow)); if (snow > 0.5) cone(1.95, 0.72, 3.15, GA.snowS);
}
function skier(q, c) {
  q.at(0, 0.02, 0, 0, () => {
    for (const e of [-0.13, 0.13]) { q.box(e, 0, 0.1, 0.1, 0.05, 1.5, '#2b3350'); q.box(e, 0.05, 0, 0.17, 0.45, 0.2, '#3a4460', { rx: -0.2 }); }
    q.box(0, 0.42, 0.05, 0.42, 0.52, 0.3, c, { rx: 0.3 }); q.ball(0, 1.1, 0.24, 0.2, '#f3c39b', { detail: 0 }); q.dome(0, 1.12, 0.22, 0.23, 0.23, 7, c); q.box(0, 1.06, 0.4, 0.3, 0.12, 0.08, '#2b3350');
    for (const e of [-1, 1]) { q.box(e * 0.3, 0.55, 0.24, 0.12, 0.13, 0.5, c); q.beam([e * 0.36, 0.62, 0.46], [e * 0.44, 0.1, -0.5], 0.04, '#dfe5ec'); }
  }, 1.3);
}
/* A lift: two ropes on pylons, turning round a wheel at each end. a = lower wheel, b = upper wheel, Y = height of the ground, top = does a roof cover the upper wheel */
function skiLift(k, s, out, a, b, gap, n, sec, model, Y = skiY, snow = true) {
  const L = Math.hypot(b[0] - a[0], b[2] - a[2]), dx = (b[0] - a[0]) / L, dz = (b[2] - a[2]) / L, ry = Math.atan2(dx, dz), over = (t) => { const x = mix(a[0], b[0], t), z = mix(a[2], b[2], t); return Math.max(0, Y(x, z)); };
  const up = a[1], top = b[1] - over(1), line = (t) => mix(a[1], b[1], t), M = [[0, a[1]], ...[0.14, 0.32, 0.5, 0.68, 0.86].map((t) => [t, snow ? over(t) + up : line(t) - Math.sin(t * Math.PI) * 0.9]), [1, b[1]]];
  const P = (t, y, e, f = 0) => [mix(a[0], b[0], t) + dz * gap * e + dx * gap * f, y, mix(a[2], b[2], t) - dx * gap * e + dz * gap * f];
  for (const e of [-1, 1]) for (let i = 0; i < 6; i++) k.beam(P(...M[i], e), P(...M[i + 1], e), 0.07, '#3a4152');
  for (const q of [a, b]) k.at(q[0], q[1], q[2], ry, () => { k.cyl(0, -0.08, 0, gap, gap, 0.18, 14, s >= 5 ? C.gold : '#5f6b80'); k.cyl(0, -0.2, 0, 0.24, 0.24, 0.6, 8, '#e9eef2'); });
  for (const [t, y] of snow ? M.slice(1, 6) : [M[2]]) { const [x, , z] = P(t, 0, 0), g = over(t); k.at(x, 0, z, ry, () => { k.cyl(0, g - 0.6, 0, 0.17, 0.28, y - g + 0.7, 7, '#aeb7c1'); k.box(0, y - 0.02, 0, gap * 2 + 0.6, 0.17, 0.22, s >= 5 ? C.goldDark : '#5f6b80'); }); }
  k.box(a[0], 0.1, a[2], 0.7, a[1] - 0.2, 0.7, '#dfe5ec'); k.box(b[0], over(1) - 0.4, b[2], 0.7, top + 0.3, 0.7, '#dfe5ec');
  const loop = []; for (const [t, y] of M) loop.push(P(t, y, 1)); for (let i = 1; i < 6; i++) loop.push(P(1, b[1], Math.cos(i / 6 * Math.PI), Math.sin(i / 6 * Math.PI)));
  for (const [t, y] of M.slice().reverse()) loop.push(P(t, y, -1)); for (let i = 1; i <= 6; i++) loop.push(P(0, a[1], -Math.cos(i / 6 * Math.PI), -Math.sin(i / 6 * Math.PI))); mover(k, out, { mode: 'chair', n, sec, pts: loop }, model);
  /* a roof over both stations */
  for (const [q, g] of [[a, 0.1], [b, over(1) - 0.4]]) k.at(q[0], g, q[2], ry, () => { const h = q[1] - g + 0.75; for (const e of [-1, 1]) for (const f of [-1, 1]) k.box(e * (gap + 0.75), 0, f * 1.4, 0.24, h, 0.24, GA.woodD); k.at(0, h, 0, 0, () => gableRoof(k, 0, gap * 2 + 1.8, 3.4, 1, 0.5, s >= 5 ? '#a8352f' : GA.roof, { snow })); });
}
const cabin = (c, cap) => (q) => q.at(0, 0, 0, 0, () => {
  q.box(0, -0.62, 0, 0.08, 0.62, 0.08, '#3a4152'); q.box(0, -2, 0, 1.15, 0.5, 1.35, c); q.lit(0.3, () => q.box(0, -1.5, 0, 1.08, 0.55, 1.28, '#c8f0fb')); q.box(0, -0.95, 0, 1.2, 0.34, 1.4, cap, { taper: 0.7 });
  for (const e of [-1, 1]) for (const f of [-1, 1]) q.box(e * 0.54, -1.5, f * 0.64, 0.09, 0.56, 0.09, '#fffaf0');
}, 1.35);
/* the last metres of the runs: snow that comes off the hillside into the finish */
function skiField(k, s) {
  const nz = 10, ao = k.ao; k.ao = false; const V = Array.from({ length: nz + 1 }, (_, j) => {
    const z = -17.5 + j * 14.2 / nz, t = MOUNT.foot - z, [c, w, d, v] = runs(z), y = skiY(0, z) + 0.07 - 0.45 * smooth(10, 13.5, t), a = d - v, b = c + w, row = [[a - 1.6, y - 1, z]];
    for (let i = 0; i <= 12; i++) row.push([mix(a, b, i / 12), y, z + (i && i < 12 ? (k.rand() - 0.5) * 0.5 : 0)]); row.push([b + 1.6, y - 1, z]); return row;
  });
  for (let j = 0; j < nz; j++) for (let i = 0; i < 14 - 1; i++) { const a = V[j][i], b = V[j][i + 1], c = V[j + 1][i + 1], d = V[j + 1][i], side = i === 0 || i === 12, col = () => side ? (s === 1 ? '#7fb055' : '#dfe9f2') : s === 1 ? tint('#8fbf62', '#eef4fa', 0.1 + k.rand() * 0.45) : tint('#e9f1f9', '#fbfdff', (i % 2) * 0.55 + k.rand() * 0.45); k.raw([...a, ...d, ...c], col()); k.raw([...a, ...c, ...b], col()); }
  k.ao = ao;
}
function buildSki(k, s, out) {
  plaza(k, 'ski', s); const Y = skiY, LX = 12.6; out.h = 8; skiField(k, s);
  /* skiers swing down the main run, or take the one through the wood */
  const run = (wide, n, wood = 0, top = -74) => Array.from({ length: 64 }, (_, i) => { const t = i / 63, z = mix(top, -1.2, t), [c, w, d, v] = runs(z), x = (wood ? mix(c, d, smooth(0, 0.08, t) * (1 - smooth(0.84, 0.98, t))) : c) + Math.sin(t * Math.PI * n) * (wood ? v - 0.9 : w - 1.2) * wide * Math.min(1, t * 6); return [x, Math.max(0.16, Y(x, z)) + 0.1, z]; });
  if (s === 1) { /* an old rope lift that no longer runs */
    const y = Y(8.6, -24); k.box(8.6, 0.1, -1, 0.34, 3.4, 0.34, GA.woodD, { rz: 0.1 }); k.box(8.6, y - 0.3, -24, 0.3, 3.2, 0.3, GA.woodD, { rz: -0.14 }); k.beam([8.3, 3.4, -1], [8.9, y + 2.8, -24], 0.06, '#4a4652'); k.at(-7.6, 0.1, 1.4, 0.3, () => chalet(k, 4.4, 3.4, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.4, balcony: false }));
    k.box(2.4, 0.1, 2.8, 0.14, 1.7, 0.14, GA.woodD); k.box(2.4, 1.2, 2.9, 1.9, 0.55, 0.1, GA.wood, { rz: -0.1 }); k.rubble(8.4, 3.6, 1.4, 8, GA.rock); for (const [x, z, q] of [[-10, 5, 1.1], [9.6, 1, 1.2]]) k.bush(x, z, q);
    mover(k, out, { mode: 'ski', n: 1, sec: 24, pts: run(0.6, 6) }, (q) => skier(q, SKIERS[0])); return;
  }
  const chair = (q) => q.at(0, 0, 0, 0, () => {
    q.box(0, -1, 0, 0.07, 1, 0.07, '#3a4152'); q.box(0, -1.45, 0, 0.95, 0.09, 0.42, '#4a5264'); q.box(0, -1.4, -0.2, 0.95, 0.5, 0.08, '#4a5264'); q.box(0, -1.05, -0.05, 0.95, 0.06, 0.06, '#3a4152');
    for (const e of [-0.24, 0.24]) { const c = SKIERS[e > 0 ? 1 : 2]; q.box(e, -1.36, 0, 0.3, 0.44, 0.26, c); q.ball(e, -0.76, 0.02, 0.16, '#f3c39b', { detail: 0 }); q.dome(e, -0.75, 0, 0.18, 0.17, 6, c); }
  }, 1.35);
  const up = s >= 4 ? 4.4 : 3.6; skiLift(k, s, out, [9.4, up, 0.6], [LX, Y(LX, -72) + up, -72], s >= 4 ? 1.35 : 1.05, [0, 0, 12, 18, 14, 18][s], s >= 4 ? 52 : 60, s >= 4 ? cabin(s >= 5 ? C.red : '#2f7de0', s >= 5 ? C.gold : '#fffaf0') : chair);
  for (let i = 0; i < s; i++) mover(k, out, { mode: 'ski', n: s >= 4 ? 4 : 3, sec: 19 + i * 3.1, off: i * 0.19, pts: run(1 - (i % 3) * 0.18, 8 + (i % 3) * 2, i % 2) }, (q) => skier(q, SKIERS[i]));
  /* a race course on the lower half of the main run */
  if (s >= 3) for (let i = 0; i < 9; i++) { const z = -52 + i * 5, x = pisteX(z) + (i % 2 ? 2.7 : -2.7), c = i % 2 ? '#2f7de0' : C.red; for (const e of [-0.55, 0.55]) k.cyl(x + e, Y(x + e, z) - 0.1, z, 0.05, 0.05, 1.6, 5, c); k.box(x, Y(x, z) + 0.75, z, 1.1, 0.6, 0.05, c); }
  /* poles along the edges, orange nets where a bend is steep */
  for (let z = -8; z > -74; z -= 6) { const [c, w, d, v] = runs(z); for (const [x, on] of [[c + w + 0.25, 1], [c - w - 0.25, -z > 24 && -z < 62], [d - v - 0.25, 1], [d + v + 0.25, -z > 24 && -z < 62]]) if (on) { const y = Y(x, z); k.box(x, y - 0.3, z, 0.09, 1.5, 0.09, '#ff7a2e'); k.box(x, y + 1, z, 0.11, 0.28, 0.11, '#2b3350'); } }
  const net = (side, z0, z1) => { for (let z = z0; z > z1; z -= 2) { const P = (q) => { const [c, w, d, v] = runs(q), x = side > 0 ? c + w + 0.7 : d - v - 0.7; return [x, Y(x, q), q]; }, A = P(z), B = P(z - 2); k.box(A[0], A[1] - 0.3, A[2], 0.1, 1.7, 0.1, '#4a5264'); for (const h of [0.3, 0.75, 1.2]) k.beam([A[0], A[1] + h, A[2]], [B[0], B[1] + h, B[2]], 0.05, '#ff7a2e', 0.26); } };
  if (s >= 3) { net(1, -15, -25); net(-1, -44, -54); } if (s >= 4) net(1, -48, -58);
  /* snow guns on their stands */
  if (s >= 3) for (const [z, e] of s >= 4 ? [[-20, -1], [-34, 1], [-62, 1]] : [[-34, 1]]) { const [c, w] = runs(z), x = c + e * (w + 1), y = Y(x, z); k.at(x, y, z, e > 0 ? -Math.PI / 2 : Math.PI / 2, () => { for (const a of [0, 2.1, 4.2]) k.beam([0, 0.9, 0], [Math.cos(a) * 0.6, -0.2, Math.sin(a) * 0.6], 0.09, '#4a5264'); k.cyl(0, 1.2, -0.5, 0.42, 0.5, 1.1, 9, '#ffc629', { rx: Math.PI / 2 - 0.3 }); k.cyl(0, 1.52, 0.52, 0.34, 0.34, 0.08, 9, '#e9f6ff', { rx: Math.PI / 2 - 0.3 }); }); }
  /* the snowcat waits beside the finish */
  if (s >= 4) k.at(5.7, 0.2, -1.5, 0.1, () => { for (const e of [-1, 1]) { k.box(e * 0.78, 0, 0, 0.5, 0.5, 2.6, '#2b3350'); for (const f of [-0.8, 0, 0.8]) k.cyl(e * 1.04, 0.26, f, 0.2, 0.2, 0.06, 7, '#8a93a0', { rz: -e * Math.PI / 2 }); } k.box(0, 0.4, -0.1, 1.5, 0.45, 2.3, C.red); k.box(0, 0.85, 0.35, 1.3, 0.8, 1.1, C.red); k.lit(0.3, () => k.box(0, 1.05, 0.45, 1.34, 0.5, 1, '#bfe6f8')); k.box(0, 0.1, 1.65, 2.4, 0.6, 0.12, '#ffc629', { rx: 0.2 }); k.box(0, 0.15, -1.6, 2.2, 0.3, 0.5, '#4a5264'); });
  const fx = pisteX(-3), fz = 0.4; k.slab([[fx - 7.4, -4.6], [fx + 5.8, -4.6], [fx + 4.4, 1.6], [fx + 1, 2.4], [fx - 2, 2.2], [fx - 4.6, 1.4]], 0.17, 0.05, GA.snow);
  if (s >= 3) { for (const e of [-1, 1]) k.box(fx + e * 3, 0.1, fz, 0.24, 3.2, 0.24, GA.woodD); k.box(fx, 2.9, fz, 6.4, 0.7, 0.18, s >= 5 ? C.gold : C.red); for (let i = 0; i < 12; i++) for (let j = 0; j < 2; j++) if ((i + j) % 2) k.box(fx - 2.75 + i * 0.5, 2.98 + j * 0.27, fz + 0.1, 0.5, 0.27, 0.04, '#ffffff'); }
  /* the hut at the foot of the slope, skis, a snowman */
  k.at(-8.6, 0.1, 1.2, 0.35, () => chalet(k, s >= 4 ? 4.8 : 4.4, 3.4, s >= 3 ? 2 : 1, { fh: 1.55, walls: s >= 3 ? [GA.stone, GA.wood] : [GA.wood], roof: GA.roof, rh: 1.6, snow: true, lit: s >= 4 ? 0.7 : s * 0.12, flowers: s >= 4 ? 0.4 : 0, tip: s >= 5 ? C.gold : undefined }));
  for (let i = 0; i < 5; i++) for (const e of [-0.07, 0.07]) k.box(-10.2 + i * 0.42 + e, 0.3, 4.7, 0.08, 1.7, 0.06, SKIERS[i], { rx: -0.16 }); k.box(-9.35, 0.9, 4.6, 2.4, 0.1, 0.1, GA.woodD); for (const x of [-10.5, -8.2]) k.box(x, 0.1, 4.6, 0.12, 0.9, 0.12, GA.woodD);
  k.at(10.2, 0.1, 5, -0.4, () => { k.ball(0, 0.42, 0, 0.52, GA.snow); k.ball(0, 1.12, 0, 0.36, GA.snow); k.ball(0, 1.62, 0, 0.25, GA.snow); k.cyl(0, 1.66, 0.22, 0, 0.06, 0.3, 5, '#ff8a2e', { rx: Math.PI / 2 }); k.cyl(0, 1.8, 0, 0.2, 0.2, 0.3, 8, '#2b3350'); k.cyl(0, 1.8, 0, 0.32, 0.32, 0.05, 8, '#2b3350'); k.torus(0, 1.42, 0, 0.27, 0.08, 9, C.red); });
  /* the cross at the top, an inn on the island between the runs */
  if (s >= 3) {
    const x = -5, y = Y(x, -72), c = s >= 5 ? C.gold : GA.woodD, h = s >= 5 ? 5 : 4; k.lit(s >= 5 ? 0.3 : 0, () => { k.box(x, y - 0.3, -72, 0.36, h, 0.36, c); k.box(x, y - 0.3 + h * 0.62, -72, h * 0.55, 0.36, 0.36, c); });
    k.at(-9.4, Y(-9.4, -40) - 0.2, -41, 0.3, () => { k.box(0, -2, 0.6, 7, 2.3, 6, GA.stoneD); k.box(0, 0.3, 2.9, 6.6, 0.12, 1.6, GA.woodL); chalet(k, 5.2, 4, s >= 4 ? 2 : 1, { fh: 1.6, walls: [GA.stone, GA.wood], roof: GA.roof, rh: 1.8, snow: true, lit: s >= 4 ? 0.7 : 0.3, flowers: 0.3, tip: s >= 5 ? C.gold : undefined }); if (s >= 4) parasol(k, 2.6, 3.2, C.red, 0.42); });
  }
  if (s >= 4) { k.at(4.1, 0.1, 3.3, -0.1, () => { k.box(0, 0, 0, 2.6, 0.9, 0.7, GA.ice); k.box(0, 0.9, 0, 2.8, 0.12, 0.9, GA.woodL); [C.red, C.gold, '#ff8a2e'].forEach((c, i) => k.cyl(i * 0.8 - 0.8, 1.02, 0.1, 0.1, 0.08, 0.3, 6, c)); }); parasol(k, 6.6, 4.4, C.red); k.mark(fx, 3, 0.8, '#cfe0ff', 0.8); }
  if (s >= 5) {
    for (const e of [-1, 1]) { k.flag(e * 4.2, 0.1, 7, 3.6, C.red, { stripe: '#ffffff', w: 1 }); brazier(k, e * 10.4, 6.4, out); }
    /* four masts light the main run after dark */
    for (const z of [-14, -30, -46, -62]) { const [c, w] = runs(z), x = c + w + 1.2, y = Y(x, z); k.cyl(x, y - 0.3, z, 0.08, 0.13, 5.4, 6, '#aeb7c1'); k.lit(-2.4, () => k.box(x - 0.3, y + 4.9, z, 0.9, 0.3, 0.6, '#fff6d0', { rz: 0.5 })); }
    /* the glass lookout at the top */
    k.at(-10.5, Y(-10.5, -73) - 0.2, -74, 0.1, () => { k.cyl(0, -2, 0, 1.9, 2.3, 2.6, 10, GA.stone); k.lit(0.4, () => k.cyl(0, 0.6, 0, 1.75, 1.75, 1.5, 10, '#c8f0fb')); for (let i = 0; i < 10; i++) { const a = i / 10 * 6.283; k.box(Math.cos(a) * 1.75, 0.6, Math.sin(a) * 1.75, 0.13, 1.5, 0.13, GA.woodL, { ry: -a }); } k.cyl(0, 2.1, 0, 0.3, 2.3, 1.1, 10, C.gold); });
  }
}

/* ---------- 5 Healing tunnel, 16 x 13: the train takes its guests into the warm mountain and brings them back ----------
   tools/outskirts.py heaps the hillside behind the plot (hill: true). */
const BORE = { ax: -5.4, bx: 1.2, z: -3.4, front: 0.9 };
/* The foot of the mountain behind the healing tunnel. back: so many metres further back, behind the fence of the building site: there the hillside is whole, nobody has dug into it yet. Its sides run out over six metres: with three they stood beside the plot like a slab of cardboard. more: so much wider to both sides, and steeper: the coarse ground of the mountain begins to rise right behind the fence and must stay under it */
function hillFoot(k, back, more = 0) {
  const H = (x, z) => (8.6 + bump(x * 0.7, z * 0.7) * 0.8) * smooth(-3.2 - back, (more ? -5.4 : -6.4) - back, z + (Math.abs(x) > 6.3 && !more ? 0.8 : 0)) * (1 - smooth(more ? 7.2 + more : 4.4, 10.5 + more, Math.abs(x) + bump(z, x) * 0.4)) - 1.6 * smooth(-9 - back, -11 - back, z) - 0.05;      // its back edge goes down into the mountain, or it lies on it as a step
  field(k, -10.5 - more, 10.5 + more, more ? 16 : 14, -11 - back, (more ? -3.3 : -3) - back, more ? 8 : 7, H, (x, y, z, up) => up > 0.62 ? (k.rand() < 0.5 ? GA.moss : GA.mossD) : k.rand() < 0.5 ? GA.rock : k.rand() < 0.6 ? GA.rockD : GA.rockL);
  for (const [x, z, q] of [[-7.6, -6.6, 0.95], [-5.6, -8, 1.1], [-2.2, -8.4, 1], [1.4, -7.9, 0.9], [4.4, -8.3, 1.1], [7.2, -6.8, 0.9], [-8.6, -4.6, 0.7]]) k.fir(x, z - back, q, Math.max(0, H(x, z - back)) - 0.3);
}
function buildStollen(k, s, out) {
  plaza(k, 'stollen', s); out.h = 7.4; const gold = s >= 5, stone = s >= 4 ? '#e9e6dc' : GA.stone, r = (BORE.bx - BORE.ax) / 2, cx = (BORE.ax + BORE.bx) / 2;
  hillFoot(k, 0);
  /* two mouths: out on the left, in on the right */
  k.box(cx, 0.1, BORE.z - 0.9, r * 2 + 4.6, 4.3, 1.2, s === 1 ? GA.stoneD : GA.stone); k.box(cx, 4.4, BORE.z - 0.8, r * 2 + 5, 0.3, 1.5, stone);
  for (const x of [BORE.ax, BORE.bx]) { k.box(x, 0.1, BORE.z - 0.26, 2.1, 2.5, 0.12, '#1d2230'); k.arch(x, 0.1, BORE.z - 0.1, 3, 3.5, 0.34, 2.2, 2.7, stone, { seg: 8 }); if (s >= 2) { k.lit(s >= 3 ? 0.6 : 0.3, () => k.ball(x, 3.15, BORE.z + 0.2, 0.16, '#ffd98a', { detail: 0 })); k.mark(x, 2.2, BORE.z + 0.8, '#ffb35e', 1); } }
  /* narrow rails in a loop */
  const P = [[BORE.ax, BORE.z - 1.6], [BORE.ax, BORE.z], [BORE.ax, BORE.front - r + 0.6]]; for (let i = 0; i <= 12; i++) { const a = Math.PI - i / 12 * Math.PI; P.push([cx + Math.cos(a) * r, BORE.front - r + 0.9 + Math.sin(a) * r * 0.86]); } P.push([BORE.bx, BORE.z], [BORE.bx, BORE.z - 1.6]);
  k.ao = false; for (let i = 0; i < P.length - 1; i++) { const [a, b] = [P[i], P[i + 1]], l = Math.hypot(b[0] - a[0], b[1] - a[1]), nx = -(b[1] - a[1]) / l, nz = (b[0] - a[0]) / l; for (let q = 0; q < Math.max(1, Math.round(l / 0.7)); q++) { const t = (q + 0.5) / Math.max(1, Math.round(l / 0.7)); k.box(mix(a[0], b[0], t), 0.12, mix(a[1], b[1], t), 1.15, 0.05, 0.2, GA.woodD, { ry: Math.atan2(b[0] - a[0], b[1] - a[1]) }); } for (const e of [-0.36, 0.36]) k.beam([a[0] + nx * e, 0.21, a[1] + nz * e], [b[0] + nx * e, 0.21, b[1] + nz * e], 0.07, '#7d8794'); } k.ao = true;
  if (s === 1) { /* boarded up, the old carts rust */
    for (const x of [BORE.ax, BORE.bx]) for (let i = 0; i < 4; i++) k.box(x, 0.5 + i * 0.6, BORE.z + 0.12, 2.6, 0.24, 0.1, GA.wood, { rz: (i % 2 ? 1 : -1) * 0.12 }); k.at(-2.2, 0.15, 0.6, 1.3, () => { k.box(0, 0.25, 0, 0.9, 0.6, 1.4, '#9a6b4a', { taper: 1.15 }); for (const e of [-0.42, 0.42]) for (const f of [-0.4, 0.4]) k.cyl(e, 0.18, f, 0.2, 0.2, 0.08, 8, '#4a4652', { rz: Math.PI / 2 }); });
    k.at(5.4, 0.1, -0.6, -0.2, () => chalet(k, 3.8, 3.4, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.3, balcony: false })); k.rubble(5.6, 3.4, 1.2, 8, GA.rock); return;
  }
  /* locomotive and three open cars, one behind the other */
  const pts = P.map(([x, z]) => [x, 0.26, z]); pts.unshift([BORE.ax, 0.26, BORE.z - 7.5]); pts.push([BORE.bx, 0.26, BORE.z - 7.5]); let len = 0; for (let i = 1; i < pts.length; i++) len += Math.hypot(pts[i][0] - pts[i - 1][0], pts[i][2] - pts[i - 1][2]);
  const car = gold ? '#a8352f' : '#f2b51d', trimC = gold ? C.gold : '#2b3350', wheels = (q, l) => { for (const e of [-0.36, 0.36]) for (const f of [-l, l]) q.cyl(e - 0.04, 0.14, f, 0.16, 0.16, 0.08, 7, '#3a4152', { rz: -Math.PI / 2 }); }, sec = 17, cars = s >= 4 ? 4 : s >= 3 ? 3 : 2;
  mover(k, out, { mode: 'ski', n: 1, sec, off: 0.5, pts }, (q) => { wheels(q, 0.45); q.box(0, 0.2, 0, 1, 0.55, 1.6, car); q.box(0, 0.75, -0.25, 0.94, 0.75, 0.9, car); q.lit(0.3, () => q.box(0, 0.95, -0.22, 0.98, 0.4, 0.72, '#bfe6f8')); q.box(0, 1.5, -0.25, 1.08, 0.1, 1.05, trimC); q.box(0, 0.42, 0.81, 1.02, 0.14, 0.06, trimC); q.lit(0.8, () => q.ball(0, 0.68, 0.82, 0.13, '#fff3c0', { detail: 0 })); });
  for (let i = 1; i <= cars; i++) mover(k, out, { mode: 'ski', n: 1, sec, off: 0.5 - i * 1.78 / len, pts }, (q) => { wheels(q, 0.45); q.box(0, 0.2, 0, 0.96, 0.42, 1.55, car); q.box(0, 0.6, 0, 1, 0.07, 1.6, trimC); for (const f of [-0.38, 0.38]) { q.box(0, 0.5, f, 0.5, 0.42, 0.28, '#ffffff'); q.ball(0, 1.08, f, 0.18, ['#f3c39b', '#d69a6d', '#f7d2b0'][(i + (f > 0)) % 3], { detail: 0 }); q.dome(0, 1.1, f - 0.02, 0.2, 0.18, 6, ['#5a3b28', '#e0b35a', '#2f2a33', C.red][(i * 2 + (f > 0)) % 4]); } if (s >= 4) { for (const e of [-0.44, 0.44]) for (const f of [-0.7, 0.7]) q.box(e, 0.6, f, 0.05, 0.95, 0.05, trimC); q.box(0, 1.52, 0, 1.08, 0.08, 1.65, gold ? '#fffaf0' : car); } });
  /* a platform inside the bend */
  k.box(cx, 0.1, -1.9, r * 2 - 1.9, 0.3, 2.3, '#cfcabb'); k.box(cx, 0.4, -1.9, r * 2 - 1.8, 0.05, 2.4, '#ebe7da'); if (s >= 3) { for (const x of [-1.2, 1.2]) k.box(cx + x, 0.45, -2.2, 0.14, 2, 0.14, GA.woodD); k.box(cx, 2.45, -2.1, 3.4, 0.12, 2, s >= 4 ? '#c9e8f1' : GA.roof); } else k.bench(cx, -2, 0, 0.42);
  /* where the guests are looked after: timber, white walls, big windows */
  k.at(5.6, 0.1, -0.7, -0.12, () => {
    const w = 3.9, d = 4, fl = s >= 4 ? 2 : 1, h = 0.3 + fl * 1.9; k.box(0, 0, 0, w + 0.2, 0.34, d + 0.2, GA.stoneD); k.box(0, 0.3, 0, w, fl * 1.9, d, '#fbf6ea');
    for (let f = 0; f < fl; f++) { const y = 0.62 + f * 1.9; for (const [ry, L, D] of [[0, w, d], [Math.PI / 2, d, w], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => { for (const x of [-L * 0.27, L * 0.27]) { if (!ry && !f && x > 0) { k.box(x, 0.3, D / 2 + 0.03, 1, 1.5, 0.08, GA.woodD); continue; } k.box(x, y - 0.07, D / 2 + 0.01, L * 0.4, 1.24, 0.07, GA.woodL); k.lit(s >= 3 ? 0.4 : 0.1, () => k.box(x, y, D / 2 + 0.04, L * 0.35, 1.08, 0.07, s >= 3 ? '#ffe09a' : '#8fb8cc')); } }); if (f) k.box(0, 0.3 + f * 1.9 - 0.08, 0, w + 0.16, 0.16, d + 0.16, GA.woodD); }
    k.box(0, h, 0, w + 1.2, 0.2, d + 1.2, gold ? C.goldDark : GA.woodD); k.box(0, h + 0.18, 0, w + 0.9, 0.1, d + 0.9, s >= 3 ? '#7db84c' : GA.slate); if (s >= 3) for (let i = 0; i < 5; i++) k.ball(-1.5 + i * 0.75, h + 0.34, (i % 2) * 1.2 - 0.6, 0.22, [GA.ger, '#fff', C.pink][i % 3], { detail: 0 });
    k.mark(0, 1.6, d / 2 + 0.7, '#ffd9a0', 1);
  });
  /* the name over the mouths */
  k.box(cx, 3.34, BORE.z + 0.02, 5.4 - 1.2, 0.72, 0.12, gold ? '#4a3220' : '#2f6f86'); k.ao = false; k.lit(0.3, () => lettering(k, 'HEILSTOLLEN', cx, 3.46, BORE.z + 0.12, 0.092, gold ? C.gold : '#ffffff')); k.ao = true;
  if (s >= 3) { for (const [x, i] of [[BORE.ax, 0], [BORE.bx, 1]]) steam(k, out, x, 2.4, BORE.z + 0.5, i); for (let i = 0; i < 3; i++) lounger(k, 3.1 + i * 1.15, 3.1, Math.PI, 0.12, i % 2 ? '#bfe6f8' : '#ffffff'); parasol(k, 6.9, 3.4, '#2f9fb8'); }
  if (s >= 4) { for (const e of [-7.1, -1.9]) gardenBed(k, e, 3.6, 1.6, 0.8, 6, [GA.ger, '#fff', C.pink]); k.lamp(-7, 1.2); k.lamp(3.2, 1.6); }
  if (gold) { k.flag(7.4, 0.1, 5, 3.6, C.red, { stripe: '#ffffff', w: 1 }); brazier(k, -7.2, 5, out); k.lit(0.35, () => { for (let i = 0; i < 9; i++) k.ball(cx - 4 + i, 4.86, BORE.z - 0.3, 0.15, '#ffe9ae', { detail: 0 }); }); }
}

/* ---------- 6 Suspension bridge, 16 x 12: the station lies at the edge of town, a cable car floats up to two peaks and the footbridge between them ----------
   The peaks are made by tools/outskirts.py (peaks() there has the same numbers). */
const SPAN = { a: 18, z: -26, y: 18 };
/* the mountainside with the gorge below the bridge, as tools/outskirts.py builds it (there with rough rock on top) */
const spanY = (x, z) => {
  const t = -6 - z, back = Math.max(0, t - 17), floor = Math.max(-0.4, 0.13 * t + 0.5 * Math.max(0, t - 22)); let side = Math.max(floor, 18 * smooth(-1, 24, t) + 0.55 * back); side = floor + (side - floor) * smooth(4, 21 - 0.2 * Math.max(0, t - 24), Math.abs(x));
  side += (SPAN.y - side) * (1 - smooth(4.2, 9.5, Math.hypot(Math.abs(x) - SPAN.a - 2, z - SPAN.z))); return side;
};
function walker(q, c, pack) {
  for (const e of [-0.11, 0.11]) q.box(e, 0, e, 0.16, 0.46, 0.18, '#3a4460'); q.box(0, 0.42, 0, 0.42, 0.52, 0.28, c); q.ball(0, 1.12, 0, 0.19, '#f3c39b', { detail: 0 }); q.dome(0, 1.14, 0, 0.21, 0.2, 6, pack); q.box(0, 0.5, -0.22, 0.32, 0.4, 0.18, pack);
}
function buildSteg(k, s, out) {
  plaza(k, 'steg', s); out.h = 7.5; const { a, z, y } = SPAN, gold = s >= 5, rope = s === 1 ? '#8a6a4a' : gold ? '#d9b45c' : '#7d8794', post = s === 1 ? GA.woodD : gold ? C.goldDark : '#4a5264';
  if (!out.move) field(k, -31, 31, 30, -44, -6.5, 18, spanY, (x, v, w, up) => up > 0.62 ? (k.rand() < 0.5 ? '#7ab84e' : '#6fae49') : k.rand() < 0.5 ? GA.rock : GA.rockL);      // for its portrait; in town the real peaks stand there
  const sag = (x) => y + 0.35 - 1.5 * (1 - (x / a) ** 2), n = 26, X = (i) => mix(-a, a, i / n), cable = (x) => y + 0.35 + mix(1.15, 3.5, (x / a) ** 2) - (s === 1 ? 0.4 : 0);
  /* the deck, hanging in a soft curve */
  k.ao = false;
  for (let i = 0; i < n; i++) {
    const A = X(i), B = X(i + 1), m = (A + B) / 2; if (s === 1) { for (const q of [A + 0.2, m]) if (k.rand() < 0.75) k.box(q, sag(q) - 0.06, z, 0.5, 0.1, 1.2, k.rand() < 0.5 ? GA.wood : GA.woodL, { ry: (k.rand() - 0.5) * 0.2 }); }
    else k.beam([A, sag(A), z], [B, sag(B), z], 0.12, s === 2 ? (i % 2 ? GA.wood : GA.woodL) : i % 2 ? '#c9d1d9' : '#b7c0ca', 1.3);
    for (const e of [-0.68, 0.68]) {
      k.beam([A, sag(A) - 0.02, z + e], [B, sag(B) - 0.02, z + e], 0.13, rope, 0.13); k.beam([A, sag(A) + 1, z + e], [B, sag(B) + 1, z + e], 0.07, rope);
      if (s >= 2) k.beam([A, sag(A) + 0.5, z + e], [B, sag(B) + 0.5, z + e], 0.045, rope); k.beam([A, cable(A), z + e * 1.25], [B, cable(B), z + e * 1.25], 0.1, rope); if (i && (s > 1 || i % 2)) k.beam([A, sag(A), z + e], [A, cable(A), z + e * 1.25], 0.05, rope);
      if (s >= 4 && i % 3 === 1) k.lit(-2.6, () => k.ball(A, sag(A) + 1.08, z + e, 0.11, '#ffe9ae', { detail: 0 }));
    }
  }
  k.ao = true;
  /* the towers that carry the ropes, and the ropes that hold them back */
  for (const e of [-1, 1]) {
    const x = e * a; for (const f of [-0.85, 0.85]) { k.box(x, y - 1.4, z + f, 0.34, 5.4, 0.34, post); k.beam([x, y + 3.85, z + f], [e * (a + 5), y - 1.6, z + f * 1.5], 0.09, rope); } for (const h of [2.6, 3.8]) k.box(x, y + h, z, 0.3, 0.26, 2.1, post);
    k.box(e * (a + 1.7), y - 1.3, z, 3.4, 1.62, 3, s >= 3 ? GA.stone : GA.stoneD); if (s >= 2) { k.rail(e * (a + 0.2), z - 1.45, e * (a + 3.3), z - 1.45, y + 0.32, 0.75, post, { gap: 0.8, post: 0.08, cap: 0.07, capW: 0.1 }); k.rail(e * (a + 3.3), z - 1.45, e * (a + 3.3), z + 1.45, y + 0.32, 0.75, post, { gap: 0.8, post: 0.08, cap: 0.07, capW: 0.1 }); }
  }
  if (s === 1) { k.at(-3.6, 0.1, -1.6, 0.1, () => chalet(k, 4.6, 3.6, 1, { walls: [GA.woodD], roof: '#7d6c5c', rh: 1.4, balcony: false })); k.box(2.2, 0.1, 1.8, 0.14, 1.7, 0.14, GA.woodD); k.box(2.2, 1.2, 1.9, 1.9, 0.55, 0.1, GA.wood, { rz: -0.1 }); k.rubble(5.4, -1.6, 1.3, 9, GA.rock); mover(k, out, { mode: 'ski', n: 1, sec: 60, pts: [[-a, sag(a) + 0.1, z], [0, sag(0) + 0.1, z], [a, sag(a) + 0.1, z]] }, (q) => walker(q, '#8a6a4a', '#5a4a3a')); return; }
  /* people crossing, both ways */
  const way = (d, o) => Array.from({ length: 13 }, (_, i) => { const x = mix(-a - 1, a + 1, i / 12) * d; return [x, sag(Math.max(-a, Math.min(a, x))) + 0.07, z + o]; });
  for (const [d, o, c, p, i] of [[1, 0.3, '#e5393f', '#2b3350', 0], [-1, -0.3, '#2f7de0', '#ffb52e', 1], [1, 0.32, '#2f9e57', '#8a4b2d', 2], [-1, -0.32, '#ffb52e', '#a347c9', 3]].slice(0, s >= 4 ? 4 : s >= 3 ? 3 : 2)) mover(k, out, { mode: 'ski', n: s >= 3 ? 4 : 3, sec: 38 + i * 5, off: i * 0.23, pts: way(d, o) }, (q) => walker(q, c, p));
  /* the cable car */
  const up = 4.3; skiLift(k, s, out, [-3.6, up, -1.6], [-a - 2.6, y + 3.4, z + 4.4], 1.15, s >= 4 ? 6 : 4, 40, cabin(gold ? C.red : s >= 4 ? '#2f7de0' : '#e0573f', gold ? C.gold : '#fffaf0'), spanY, false);
  k.box(-a - 2.6, y - 2.2, z + 4.4, 5, 2.4, 4.6, GA.stoneD); k.box(-a - 2.2, y + 0.18, z + 3, 5, 0.12, 4.6, GA.woodL);
  /* tickets, a terrace with a view, a map of the walks */
  k.at(3.8, 0.1, -2, -0.1, () => chalet(k, s >= 4 ? 4.8 : 4.2, 3.6, s >= 3 ? 2 : 1, { fh: 1.6, walls: [GA.stone, GA.wood], roof: GA.roof, rh: 1.6, lit: s >= 4 ? 0.7 : 0.3, flowers: s >= 3 ? 0.4 : 0, tip: gold ? C.gold : undefined }));
  k.box(-0.2, 0.1, 1.2, 0.12, 1.9, 0.12, GA.woodD); k.box(0.9, 0.1, 1.2, 0.12, 1.9, 0.12, GA.woodD); k.box(0.35, 0.9, 1.2, 1.5, 1, 0.1, GA.woodL); k.box(0.35, 1, 1.27, 1.25, 0.8, 0.04, '#8cc75c'); k.beam([-0.1, 1.2, 1.31], [0.8, 1.6, 1.31], 0.06, '#ffffff');
  if (s >= 3) { parasol(k, 6.4, 2.2, '#2f7de0'); k.cyl(6.4, 0.1, 2.2, 0.5, 0.5, 0.8, 8, GA.woodL); k.cyl(-6.6, 0.1, 2.2, 0.07, 0.12, 1.2, 6, '#4a5264'); k.cyl(-6.6, 1.35, 1.95, 0.16, 0.12, 0.7, 7, '#5f6b80', { rx: Math.PI / 2 - 0.2 }); }
  if (s >= 4) { /* the glass lookout over the drop */ const x = a + 1.9; k.box(x, y + 0.2, z + 3, 2.6, 0.14, 4, '#c9d1d9'); k.lit(0.25, () => k.box(x, y + 0.36, z + 3.6, 2.2, 0.05, 2.4, '#c8f0fb')); for (const e of [-1.3, 1.3]) k.rail(x + e, z + 1.4, x + e, z + 5, y + 0.34, 0.75, post, { gap: 0.8, post: 0.08, cap: 0.07, capW: 0.1 }); k.rail(x - 1.3, z + 5, x + 1.3, z + 5, y + 0.34, 0.75, post, { gap: 0.8, post: 0.08, cap: 0.07, capW: 0.1 }); gardenBed(k, 3.6, 3.4, 2.4, 0.8, 7, [GA.ger, '#fff', C.pink]); }
  if (gold) { for (const e of [-1, 1]) k.flag(e * a, y + 3.9, z, 2.6, C.red, { stripe: '#ffffff', w: 1.2 }); brazier(k, -6.8, 4, out); k.flag(7, 0.1, 4, 3.6, C.red, { stripe: '#ffffff', w: 1 }); }
  k.mark(-3.6, 2.6, 0.6, '#ffd9a0', 1); k.mark(4, 1.6, 0.9, '#ffd9a0', 1);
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
  if (s >= 4) { k.at(L / 2 - 1.2, 0, 7.6, 0, () => { k.box(0, 0.1, 0, 2.2, top + 1.6, 2.2, GA.plaster); k.box(0, top - 0.4, 0, 2.4, 0.18, 2.4, trim); for (const a of [0, 1, 2, 3]) k.at(0, top + 0.7, 0, a * Math.PI / 2, () => { k.lit(0.4, () => k.cyl(0, 0, 1.1, 0.66, 0.66, 0.1, 12, '#fff6dc', { rx: Math.PI / 2 })); k.box(0, 0, 1.24, 0.08, 0.46, 0.05, C.dark); k.box(0.15, 0, 1.24, 0.36, 0.08, 0.05, C.dark); }); k.cyl(0, top + 1.7, 0, 0, 2, 2.2, 4, roof, { ry: Math.PI / 4 }); k.ball(0, top + 4, 0, 0.2, C.gold, { detail: 0 }); }); }
  k.mark(0, 2.4, 10.4, '#ffd9a0', 1.1); if (s >= 2) k.mark(0, 2.6, 3, '#ffe2ae', 1.2);
}

const GASTEIN_SITES = [
  { id: 'therme', name: 'Rock Spa', the: 'the Rock Spa', build: buildTherme, unlock: 0, cost: 8, growth: 1.11, income: 3, time: 3, guide: 2000, x: -48.2, z: 19.4, ry: 1.2, gate: [0, 9], q: [0, 1], exit: 4.4, road: 'therme', glow: '#8fe6ff', hours: [7, 23], dark: true, guideName: 'Lukas', fact: 'The water is 46 degrees when it leaves the rock.',
    spot: (s, r) => [(r() - 0.5) * 13, 0.14, 5.1 + r() * 1.9], look: [0, 0] },
  { id: 'hirt', name: 'Haus Hirt', the: 'Haus Hirt', build: buildHirt, unlock: 900, cost: 300, growth: 1.11, income: 55, time: 6, guide: 4.5e4, x: 52, z: -10, ry: 0.45, gate: [0, 7.5], q: [0, 1], exit: 4.4, road: 'hirt', glow: '#ffd9a0', guideName: 'Resi', fact: 'Every balcony looks straight at the mountains.',
    spot: (s, r) => [(r() - 0.5) * 10, 0.14, 4.3 + r() * 1.9], look: [0, 0] },
  { id: 'stollen', name: 'Healing Tunnel', the: 'the Healing Tunnel', build: buildStollen, wild: (k) => hillFoot(k, 3.2, 1.3), unlock: 8000, cost: 8500, growth: 1.115, income: 1000, time: 10, guide: 1.1e6, x: 57.4, z: -39.6, ry: 0, gate: [0, 6.5], q: [0, 1], exit: 4.2, hill: true, road: 'stollen', glow: '#ffcf8f', guideName: 'Toni', fact: 'Miners looked for gold here. They found warm air.', shot: [[26, 21, 34], [0, 2.2, -1.5]],
    spot: (s, r) => [(r() - 0.5) * 9, 0.14, 3 + r() * 1.6], look: [-2, -3] },
  { id: 'ski', name: 'Ski Slope', the: 'the Ski Slope', build: buildSki, unlock: 1.5e6, cost: 2.5e5, growth: 1.12, income: 2.2e4, time: 18, guide: 3.5e7, x: -46, z: -40, ry: 0.1, gate: [0, 9], q: [0, 1], exit: 4.6, mount: MOUNT, road: 'ski', glow: '#dfeaff', hours: [7, 24], guideName: 'Sepp', fact: 'The last run ends at the hut. Always.',
    spot: (s, r) => [(r() - 0.5) * 15, 0.14, 4.6 + r() * 2.6], look: [0, -8], tall: 2.4 },
  { id: 'steg', name: 'Suspension Bridge', the: 'the Suspension Bridge', build: buildSteg, unlock: 4.5e7, cost: 6.5e6, growth: 1.12, income: 4.8e5, time: 26, guide: 1.1e9, x: -54.2, z: 42, ry: Math.PI / 2, gate: [0, 6], q: [0, 1], exit: 4.2, hill: true, span: SPAN, view: { x: -77, z: 30, dist: 112 }, road: 'steg', glow: '#dfeaff', guideName: 'Vroni', fact: '140 metres long and one step wide.', shot: [[52, 66, 84], [0, 13, -22]],
    spot: (s, r) => [(r() - 0.5) * 9, 0.14, 2.6 + r() * 1.5], look: [0, -8], tall: 2.4 }
].map((l) => Object.assign(l, { w: PLOTS[l.id].w, d: PLOTS[l.id].d }));

function gasteinPlan() {
  const river = { x: 4, amp: 8, freq: 0.04, phase: 10, half: 3.6 }, { bridges, end } = riverPoints(river, [-48, -2, 38]), P = { x: 28, z: 8, r: 6.5 };
  return {
/* the lower falls: right behind the bridge the water drops from -0.36 to the height of the river. That is little, but tools/relief.py lifts what is higher than -0.32 onto
       the hill and leaves what is lower than -0.62 as low as the river, down in the gorge: some three metres.
       middle, half width and height of the water. Up to `neck` it is a brook with water of its own; there it runs into the mouth,
       which is filled by the river (scripts/river.gd). `mouth`: where along the river its two banks run into those of the river, `reach` metres wide */
    stream: [[-1.6, 3.9, -0.33], [0.4, 3.7, -0.35], [2.6, 3.2, -0.36], [4.6, 2.6, -0.38], [6, 2.2, -0.36], [9.5, 2.05, -0.35], [10.1, 2.05, -0.34], [18, 2.1, -0.34]].map(([z, w, y]) => [FALLS.x + 0.1 + Math.sin(FALLS.ry) * z, FALLS.z + Math.cos(FALLS.ry) * z, w, y]).concat([[15.2, -17.95, 2.2, -0.36], [14.3, -17.2, 2.3, -0.84], [12.3, -15.8, 2.2, -0.84], [10.4, -14.3, 2.15, -0.84], [8.8, -13, 3.1, -0.85], [7.2, -11.8, 4.6, -0.85]]),
    mouth: { neck: 11, z: [-17.4, -6.8], reach: 5.6 },
    map: { x: 2, z: 0, a: 78, b: 62, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[18, 13, 0.09], [-25, 15, 0.08]], park: [-44.5, -8], built: true,
    /* the market place before the church and the lanes that lead to it: [x, z, width, depth], paved from wall to wall (tools/town_ground.py: `yards`) */
    yards: [[44.6, 29.8, 14, 9.4], [31.4, 33.1, 12.6, 2.4], [43, 38.4, 2.4, 8.4], [54.8, 31, 6.6, 2.4], [50.2, 18.4, 2.4, 13.6], [-21.4, 13.4, 22.4, 2.4], [45.6, 24.2, 11.8, 2.2], [52.4, 29.4, 2, 8.4]], balloons: [],
    nodes: {
      gateN: [5, -61],
      gE: ringAt(P, -5), gN: ringAt(P, -75), gW: ringAt(P, 195), gS: ringAt(P, 95),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1),
      falls: [16.6, -22.6], n1: [28.5, -20.6], hirt: [58.4, 3.2], stollen: [57.4, -26.8], steg: [-42, 42], se: [58, 38], w1: [-11, -7.5], ski: [-44.5, -24.8], therme: [-33.2, 25.2], termini: [-55, -10], inn: [-7, 14], mid: [-7, 28]
    },
    streets: [
      { name: 'Kaiser-Franz-Josef-Strasse', pave: 9, pts: ['gW', 'bE2'] },
      { name: 'Wasserfallweg', pave: 8, pts: ['gN', [28.8, -10], 'n1'] },
      { name: 'Kaiser-Wilhelm-Promenade', pave: 8, pts: ['bE1', [4.7, -40], [6.6, -29.6], 'falls', 'n1', [42, -26], 'stollen', [68, -15.5], [67.6, -3.4], 'hirt'] },
      { name: 'Nordstrasse', pave: 6, pts: ['bE1', [3.6, -55], 'gateN'] },
      { name: 'Kaiserpromenade', pave: 9, pts: ['gE', [46, 8.6], 'hirt'] },
      { name: 'Sonnenpromenade', pave: 8, pts: ['hirt', [63, 18], 'se'] },
      { name: 'Bahnhofstrasse', pave: 8, pts: ['gS', [25, 26], 'bE3'] },
      { name: 'Badbergstrasse', pave: 8, pts: ['bE3', [24, 44], [33, 45.4], [47, 45], 'se'] },
      { name: 'Pyrkerstrasse', pave: 8, pts: ['bW2', [-5, -3.4], 'w1', [-19.5, -11.5], [-29, -17], [-36, -22.5], 'ski', [-51.6, -20.6], 'termini', [-53.4, 1], [-43, 4.6], [-35.4, 12], 'therme'] },
      { name: 'Nassfelder Strasse', pave: 8, pts: ['w1', [-12.5, -20], [-14.6, -34], [-15.6, -43.2], [-14.2, -46.9], 'bW1'] },
      { name: 'Thermenweg', pave: 9, pts: ['therme', [-36, 33], 'steg', [-38.6, 49.6], [-29, 50.4], [-18.6, 43], [-14, 32.6], 'mid', [-1, 33.4], 'bW3'] },
      { name: 'Grillparzerstrasse', pave: 8, pts: ['mid', 'inn', [-7.6, 3], 'w1'] },
      { name: 'Wasserfallbruecke', pave: 0, bridge: true, pts: ['bW2', 'bE2'] }, { name: 'Achenbruecke', pave: 0, bridge: true, pts: ['bW3', 'bE3'] }, { name: 'Nordbruecke', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Straubingerplatz', pave: 9, ring: 'piazza', c: P, pts: ['gE', 'gN', 'gW', 'gS'] }
    ],
    entrances: ['gateN', 'gateN'],
    bus: ['gS', 'bE3', 'bW3', 'mid', 'inn', 'therme', 'termini', 'w1', 'bW2', 'bE2', 'gW']
  };
}

/* the old power house at the foot of the lower falls: rough stone, tall round windows, and the pipe that brings the water down */
function powerHouse(k) {
  const W = '#b9b4a8', D = '#8f8b82', R = '#5b6472', w = 5.2, d = 4.2, h = 3; k.box(0, 0, 0, w + 0.24, 0.5, d + 0.24, D); k.box(0, 0.4, 0, w, h - 0.4, d, W); k.at(0, h, 0, Math.PI / 2, () => gableRoof(k, 0, d, w, 1.5, 0.35, R, { side: W, trim: '#dcd8cb' }));
  for (const x of [-1.75, 0, 1.75]) { k.box(x, 0.75, d / 2 + 0.03, 1, 1.35, 0.1, '#dcd8cb'); k.cyl(x, 2.1, d / 2 - 0.02, 0.5, 0.5, 0.1, 12, '#dcd8cb', { rx: Math.PI / 2 }); k.lit(dusk(0.1, 0.5), () => { k.box(x, 0.85, d / 2 + 0.09, 0.76, 1.25, 0.06, '#4a6b86'); }); k.box(x, 0.85, d / 2 + 0.13, 0.07, 1.25, 0.04, '#dcd8cb'); k.box(x, 1.45, d / 2 + 0.13, 0.76, 0.07, 0.04, '#dcd8cb'); }
  for (const e of [-1, 1]) for (const z of [-1, 1]) k.box(e * (w / 2 + 0.03), 0.9, z * 1, 0.1, 1.3, 0.7, '#4a6b86');
  for (const e of [-1, 1]) k.box(e * w / 2, 0.4, d / 2, 0.36, h - 0.4, 0.36, '#dcd8cb');
  k.box(-1.7, 1.05, -d / 2 - 0.05, 0.86, 0.86, 0.12, D); k.cyl(-1.7, 1.48, -d / 2 - 0.55, 0.27, 0.27, 1.1, 8, '#7d4a3c', { rx: Math.PI / 2 }); k.ball(-1.7, 1.48, -d / 2 - 0.62, 0.3, '#7d4a3c', { detail: 0 }); k.cyl(-1.7, 0, -d / 2 - 0.62, 0.27, 0.27, 1.5, 8, '#7d4a3c'); k.cyl(-1.7, 0.05, -d / 2 - 0.62, 0.4, 0.44, 0.24, 8, D); k.cyl(-1.7, 0.9, -d / 2 - 0.62, 0.33, 0.33, 0.1, 8, '#5f382e'); k.ao = false; k.lit(-1.6, () => lettering(k, 'KRAFTWERK', 0, 2.72, d / 2 + 0.1, 0.075, '#f3e3bd')); k.ao = true;
}
/* the Straubinger at the bridge: olive green, white shutters, rusticated corners, an arcade, and since a few years a pool on the roof */
function straubinger(k, w, d) {
  const R = k.rand, fl = 4, fh = 1.6, H = 0.4 + fl * fh, wall = '#9aa06a', t = '#fffaf0', q = '#e4dcc3'; k.box(0, 0, 0, w + 0.2, 0.42, d + 0.2, GA.stoneD); k.box(0, 0.4, 0, w, H - 0.4, d, wall); k.box(0, 0.4 + fh, 0, w + 0.2, 0.14, d + 0.2, t); k.box(0, H - 0.05, 0, w + 0.5, 0.22, d + 0.5, t);
  for (const x of [-1, 1]) for (const z of [-1, 1]) for (let i = 0; i < 9; i++) k.box(x * (w / 2 - 0.16), 0.45 + i * 0.67, z * (d / 2 - 0.16), i % 2 ? 0.5 : 0.4, 0.5, i % 2 ? 0.4 : 0.5, q);
  for (const [ry, L, D, front] of [[0, w, d, 1], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => { const n = Math.round(L / 1.3); for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) { const x = -L / 2 + (i + 0.5) * L / n, y = 0.75 + f * fh;
    if (!f) { k.cyl(x, 1.42, D / 2 - 0.02, 0.42, 0.42, 0.1, 10, '#4a4f3a', { rx: Math.PI / 2 }); k.lit(dusk(), () => k.box(x, 0.45, D / 2 + 0.02, 0.84, 0.98, 0.08, front && i === n >> 1 ? GA.woodD : '#5b6b74')); continue; }
    for (const e of [-1, 1]) k.box(x + e * 0.38, y, D / 2 + 0.02, 0.24, 0.9, 0.09, t); k.lit(dusk(), () => k.box(x, y, D / 2 + 0.03, 0.46, 0.86, 0.08, '#51647c')); k.box(x, y + 0.88, D / 2 + 0.04, 0.6, 0.1, 0.12, t); } });
  k.ao = false; k.lit(-1.6, () => lettering(k, 'STRAUBINGER', 0, 0.42 + fh + 0.18, d / 2 + 0.1, 0.075, '#fff3d6')); k.ao = true;
  k.box(0, H + 0.17, 0, w + 0.1, 0.1, d + 0.1, '#cfcabd'); for (const [x0, z0, x1, z1] of [[-1, -1, 1, -1], [1, -1, 1, 1], [1, 1, -1, 1], [-1, 1, -1, -1]]) k.rail(x0 * w / 2, z0 * d / 2, x1 * w / 2, z1 * d / 2, H + 0.26, 0.5, '#bcd5dc', { gap: 0.9, post: 0.06, cap: 0.06, capW: 0.08 });
  k.box(-w * 0.12, H + 0.26, d * 0.16, w * 0.62, 0.2, d * 0.44, t); k.lit(0.19, () => k.wave(-0.05, () => k.box(-w * 0.12, H + 0.44, d * 0.16, w * 0.54, 0.05, d * 0.36, '#57cfdd'))); k.box(w * 0.3, H + 0.26, -d * 0.24, 1.6, 1.3, 1.5, GA.woodL); k.box(w * 0.3, H + 1.56, -d * 0.24, 1.8, 0.12, 1.7, GA.woodD); lounger(k, w * 0.33, d * 0.2, 0.3, H + 0.26);
}
/* the concrete tower that was built beside it: many corners, windows wherever they like */
function tower(k, w, fl) {
  const R = k.rand, fh = 1.35, H = 0.4 + fl * fh, c = '#a9acad', dark = '#8e9294', n = 7, P = (r) => Array.from({ length: n }, (_, i) => { const a = -i / n * Math.PI * 2 + 0.3; return [Math.cos(a) * r, Math.sin(a) * r]; }); k.cyl(0, 0, 0, w / 2, w / 2 + 0.1, H, n, c, { ry: -0.2 }); k.cyl(0, H, 0, w / 2 - 0.3, w / 2 + 0.06, 0.45, n, dark, { ry: -0.2 }); k.cyl(0.3, H + 0.45, 0, 0.9, 0.9, 0.7, 6, dark);
  for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) { const a = -0.2 + (i + 0.5) / n * Math.PI * 2, D = w / 2 * Math.cos(Math.PI / n); k.at(0, 0, 0, a, () => { for (const s of [-1, 1]) { const x = s * w * 0.11 + (R() - 0.5) * 0.34, h = 0.5 + Math.floor(R() * 3) * 0.22, b = 0.36 + Math.floor(R() * 2) * 0.22; if (R() < 0.14) continue; k.box(x, 0.62 + f * fh + R() * 0.2, D + 0.05, b + 0.1, h + 0.1, 0.08, dark); k.lit(dusk(), () => k.box(x, 0.68 + f * fh, D + 0.08, b, h, 0.08, '#40546b')); } }); }
}
/* the Sponfeldner at the edge of the gorge: pale yellow over a pink ground floor, red letters, a hipped roof of tin */
function sponfeldner(k, w, d) {
  townHouse(k, k.rand, w, d, 3, { wall: '#f4e7b4', roof: '#8c95a0', shutter: '#e0bb52' }); k.box(0, 0.42, 0, w + 0.08, 1.45, d + 0.08, '#e3b9a4'); for (const x of [-1.5, -0.3, 1.5]) k.lit(dusk(), () => k.box(x, 0.6, d / 2 + 0.08, 0.8, 1.05, 0.08, '#4e6078')); k.box(0.6, 0.12, d / 2 + 0.08, 0.7, 1.5, 0.08, GA.woodD); k.ao = false; k.lit(-1.6, () => lettering(k, 'SPONFELDNER', 0, 1.98, d / 2 + 0.12, 0.07, '#c43a32')); k.ao = true;
}
/* the congress centre of 1974: bare concrete in long bands, a flat roof, and four domes of glass on it */
function congress(k, w, d) {
  const c = '#b7b3a8', dark = '#8f8c83'; k.box(0, 0, 0, w, 0.35, d, dark);
  for (let f = 0; f < 2; f++) { const y = 0.35 + f * 1.35; k.lit(dusk(0.2, 0.5), () => k.box(0, y, 0, w - 0.7, 0.86, d - 0.7, '#4e6474')); for (let i = 0; i <= 8; i++) for (const e of [-1, 1]) k.box(-w / 2 + 0.35 + i * (w - 0.7) / 8, y, e * (d / 2 - 0.3), 0.2, 0.86, 0.24, c); for (let i = 1; i < 6; i++) for (const e of [-1, 1]) k.box(e * (w / 2 - 0.3), y, -d / 2 + i * d / 6, 0.24, 0.86, 0.2, c); k.box(0, y + 0.86, 0, w + (f ? 0.4 : 0), 0.49, d + (f ? 0.4 : 0), c); k.box(0, y + 1.04, 0, w + (f ? 0.46 : 0.06), 0.07, d + (f ? 0.46 : 0.06), dark); }
  const y = 3.05; k.box(0, y, 0, w - 0.3, 0.06, d - 0.3, '#d6d3c8'); for (const [x, z] of [[-0.27, -0.2], [0.05, -0.25], [-0.13, 0.22], [0.2, 0.17]]) { k.cyl(x * w, y, z * d, 1.18, 1.22, 0.2, 10, '#f2f0e8'); k.lit(dusk(0.4, 0.6), () => k.ball(x * w, y + 0.12, z * d, 1.1, '#a8dbe6', { detail: 1, ry: x * 9 })); }
  for (const [x, z] of [[0.38, -0.3], [0.43, 0], [0.38, 0.3], [-0.42, 0.25]]) { k.cyl(x * w, y, z * d, 0.22, 0.22, 0.5, 8, '#ffffff'); k.cyl(x * w, y + 0.5, z * d, 0.34, 0.34, 0.12, 8, '#e8e6de'); }
}
/* the Grand Hotel de l'Europe: for a hundred years the largest house of the town. A long front with a gable in the middle that carries the name */
function europe(k, w, d, fl = 8) {
  const o = { town: true, fh: 1.45, wall: '#f4e6c2', roof: '#5a4a46', awning: '#8f2f33' }; for (const e of [-1, 1]) k.at(e * w * 0.33, 0, 0, 0, () => grandHotel(k, w * 0.34, d, fl - 1, o)); k.at(0, 0, 0.35, 0, () => grandHotel(k, w * 0.34, d, fl, o));
  const H = 0.4 + fl * 1.45; k.at(0, 0, 0.35 + d / 2, 0, () => { k.box(0, H - 0.3, 0.08, 2.6, 1.3, 0.3, '#fffaf0'); k.gable(0, H + 1, 0.08, 3, 1.1, 0.34, '#fffaf0'); k.ao = false; k.lit(-1.6, () => { lettering(k, 'EUROPE', 0, H + 0.22, 0.27, 0.095, '#8a2f35'); }); k.ao = true; k.flag(0, H + 2, 0, 1.7, C.red, { stripe: '#ffffff', w: 1, fh: 0.6 }); });
}
/* the car park at the waterfall, across the street from the congress centre: open decks of concrete between long parapets, a stair tower with the blue P.
   Every star puts one more deck on top. The cars really drive in it (scripts/parking.gd): in through the hall, up the ramps along the back, once around each deck and into a bay.
   `house` has all measures for that, in the frame of the plot: the middle of the outer lane (up) at its four sides, `inner` = how much further in the lane down is,
   the ramps from `foot` to `head` along the back, the bays, and the height of the first deck and from one to the next. Changed here, they change in the game as well. */
const GARAGE = { w: 11.4, d: 8, ramp: -2.7, half: 2.2, top: 3.4, foot: 0.3, deep: 0, lane: 1.08, door: 1.6, run: 3,
  house: { left: -4.65, right: 2.75, front: 2.37, back: -3.12, inner: 1.1, foot: 1.05, head: -3, low: 1.9, floor: 1.6, bays: [-2.2, -0.9, 0.4], bay: -0.36 } };
/* The bays of the cars that drive: one on each deck, and a second one on the first deck. All others have a car that stays. Same as Parking._bays() */
const GARAGE_FREE = (f) => f === 1 ? [1, 2] : [f % 3];
function buildGarage(k, s, q) {
  const { w: W, d: D, ramp: X, half: H, door } = PARK, G = GARAGE.house, c = '#bdb9ae', pale = '#cfcbc0', dark = '#8f8c84', blue = '#2468d8', B = -D / 2 + 0.15, F = 2.7, E = 3.05, x0 = -W / 2 + 0.25, x1 = 3.55, tw = W / 2 - 0.2 - x1, tx = x1 + tw / 2, mx = (x0 + x1) / 2, w = x1 - x0, mz = (B + F) / 2, d = F - B, low = G.low - 0.2, fh = G.floor, Z = -1.62, T = -0.7, x2 = W / 2 - 0.3;   // low = underside of the first deck, Z = where the ramps end and the bays begin, T = the back of the tower: behind it each deck goes on to x2, with two bays more
  const paving = s < 2 ? '#c4beb1' : '#cdc7b9'; parkDrive(k, s, q, paving);
  /* the forecourt in as many strips as the paving before it (`walk` in parkGrid()), or there are cracks between them once scripts/transit.gd has laid both onto the slope */
  const strips = (a, b) => { const n = b - a > 2 ? 6 : 1; for (let i = 0; i < n; i++) k.quad([a + (b - a) * i / n, 0.1, D / 2], [a + (b - a) * (i + 1) / n, 0.1, D / 2], [a + (b - a) * (i + 1) / n, 0.1, F + 0.03], [a + (b - a) * i / n, 0.1, F + 0.03], paving); };
  if (s < 0) { const pad = (a, b, f, g) => k.box((a + b) / 2, -0.15, (f + g) / 2, b - a, 0.25, g - f, paving); strips(-W / 2, X - H); strips(X + H, W / 2); pad(-W / 2, W / 2, -D / 2, F); k.box(0, 0.1, -0.6, W - 1, 0.3, D - 3, '#b98a55'); for (const x of [-4, -1.4, 1.2, 3.8]) for (const z of [-2.6, 1.4]) { k.box(x, 0.4, z, 0.5, 1.6, 0.5, c); for (const e of [-0.12, 0.12]) k.box(x + e, 2, z, 0.05, 0.5, 0.05, '#7a4a35'); } for (let i = 0; i < 8; i++) k.box(-W / 2 + (i + 0.5) * W / 8, 0.35, 3.3, W / 8 - 0.12, 0.34, 0.1, i % 2 ? C.red : C.white); return; }
  strips(-W / 2, X - H); strips(X + H, W / 2); k.quad([X - H, 0.1, PARK.top + 0.02], [X + H, 0.1, PARK.top + 0.02], [X + H, 0.1, F - 0.02], [X - H, 0.1, F - 0.02], CITY.theme.tar);
  for (const e of [-1, 1]) k.box(X + e * (H + 0.02), 0, (F + PARK.top) / 2 + 0.05, 0.14, 0.17, PARK.top - F + 0.1, CITY.theme.kerb);      // a kerb over the seam between drive and forecourt
  const n = s + 1, top = low + (n - 1) * fh, green = s >= 3, wood = s >= 2, gold = s >= 5, R = rng(17), paint = ['#c9483f', '#f2efe8', '#4f86c6', '#3f4854', '#e2b13c', '#7fa88a', '#b9bec4'], tar = '#a5a299';
  /* a ramp between two heights along the back, with a kerb between its lanes; Y = the floor it begins on */
  const slope = (Y, rise) => { const p = (x, y, z) => [x, Y + rise * (G.foot - x) / (G.foot - G.head) + y, z], N = 6; for (let i = 0; i < N; i++) { const a = G.head + (G.foot - G.head) * i / N, b = G.head + (G.foot - G.head) * (i + 1) / N; k.quad(p(a, 0, Z), p(b, 0, Z), p(b, 0, B), p(a, 0, B), i % 2 ? tar : '#9d9a91'); k.quad(p(a, -0.16, B), p(b, -0.16, B), p(b, -0.16, Z), p(a, -0.16, Z), dark); k.quad(p(a, -0.16, Z), p(b, -0.16, Z), p(b, 0, Z), p(a, 0, Z), pale); k.quad(p(b, -0.16, B), p(a, -0.16, B), p(a, 0, B), p(b, 0, B), pale); }
    const m = G.back + G.inner / 2, u = 0.02; for (let i = 0; i < 5; i++) { const a = G.head + 0.3 + i * 0.8; k.quad(p(a, u, m + 0.04), p(a + 0.45, u, m + 0.04), p(a + 0.45, u, m - 0.04), p(a, u, m - 0.04), C.white); } };
  /* the hall: open in front of the drive, lit from above, with the first ramp at the back */
  k.box(mx, -0.1, mz, w, 0.2, d, '#8a877f'); k.box(mx, 0.1, B + 0.06, w, low - 0.1, 0.12, dark); k.box(x0 + 0.1, 0.1, mz, 0.2, low - 0.1, d, c); k.box(x1 - 0.1, 0.1, mz, 0.2, low - 0.1, d, dark); k.box((x1 + x2) / 2, 0, (B + T) / 2, x2 - x1, low, T - B, c);
  k.box((X + H + x1) / 2, 0.1, F - 0.12, x1 - X - H, low - 0.1, 0.24, c); if (x0 < X - H - 0.05) k.box((x0 + X - H) / 2, 0.1, F - 0.12, X - H - x0, low - 0.1, 0.24, c);
  k.box(X, 0.11, F - 0.15, 0.24, low - 0.15, 0.36, pale); slope(0.1, G.low - 0.1);
  for (const [e, dz] of [[1, -1], [-1, 1]]) { const x = X + e * PARK.lane, z = 1.75; k.box(x, 0.1, z, 0.16, 0.02, 0.7, C.white); const t = [x, 0.125, z + dz * 0.75], a = [x - 0.3, 0.125, z + dz * 0.3], b = [x + 0.3, 0.125, z + dz * 0.3]; k.raw(dz > 0 ? [...a, ...t, ...b] : [...a, ...b, ...t], C.white); }
  k.lit(-1.6, () => { for (const z of [1.7, -0.4]) k.box(X + 0.8, low - 0.1, z, 4, 0.06, 0.14, '#fff3c9'); for (const [e, col] of [[1, '#37d15f'], [-1, '#ff5a4a']]) k.box(X + e * PARK.lane, low - 0.3, F + 0.08, 1, 0.18, 0.06, col); }); k.mark(X, 1.3, F - 0.4, '#ffe9c0', 1);
  k.box(X, low - 0.36, F + 0.02, H * 2, 0.3, 0.1, '#e0b43a'); for (let i = 0; i < 7; i++) k.box(X - H + (i + 0.5) * H * 2 / 7, low - 0.36, F + 0.04, 0.24, 0.3, 0.1, '#3a3d45');
  /* the decks: a floor around the well of the ramps, a low parapet with a rail on it, so one sees the cars go by */
  for (let f = 1; f <= n; f++) {
    const y = low + (f - 1) * fh, last = f === n, clad = wood && f % 2 === 0, col = clad ? '#b5804e' : pale, free = GARAGE_FREE(f);
    for (const [a, b, e, g] of [[x0, x1, Z, E], [x0, G.head, B, Z], [G.foot, x1, B, Z], [x1, x2, B, T]]) k.box((a + b) / 2, y + 0.07, (e + g) / 2, b - a, 0.13, g - e, tar);
    if (last) { k.box((G.head + G.foot) / 2 + 0.2, y + 0.2, Z + 0.05, G.foot - G.head - 0.4, 0.34, 0.1, col); k.box(G.foot + 0.05, y + 0.2, (B + Z) / 2, 0.1, 0.34, Z - B, col); } else slope(y + 0.2, fh);
    for (const [x, z, a, b] of [[mx, E + 0.07, w + 0.24, 0.14], [(x0 + x2) / 2, B - 0.05, x2 - x0 + 0.24, 0.14], [x0 - 0.05, (B + E) / 2, 0.14, E - B], [x2 + 0.05, (B + T) / 2, 0.14, T - B]]) { k.box(x, y + 0.04, z, a, 0.34, b, col); k.box(x, y + 0.38, z, a + 0.06, 0.05, b + 0.06, gold && last ? C.goldDark : dark); }
    for (const [i, z] of [-3.1, -1.6].entries()) { k.box(4.25, y + 0.2, z - 0.72, 1.9, 0.025, 0.07, C.white); const own = paint[(f * 3 + i * 2) % 7]; if ((f + i) % 4) k.at(4.28, y + 0.1, z, Math.PI / 2, () => parkedCar(k, 0, 0, i ? Math.PI : 0, own), 0.92); }
    if (!last) k.box(x2 - 0.1, y + 0.2, B + 0.14, 0.2, fh - 0.12, 0.2, c);
    k.box(x1 + 0.02, y, (F + E) / 2 + 0.05, 0.12, 0.42, E - F + 0.1, col);      // beside the tower
    if (clad) for (let i = 0; i < 16; i++) k.box(x0 + (i + 0.5) * w / 16, y + 0.06, E + 0.15, 0.09, 0.3, 0.04, '#94643a');
    if (green && f % 2 && f > 1) for (let i = 0; i < 13; i++) { const x = x0 + 0.35 + i * (w - 0.7) / 12; k.wave(0.02, () => { k.ball(x, y + 0.33, E + 0.2, 0.17, i % 3 ? '#5b9a45' : '#76b356', { detail: 0, sy: 0.75 }); if (i % 2) k.ball(x + 0.1, y + 0.14, E + 0.22, 0.14, '#5b9a45', { detail: 0, sy: 1.6 }); }); }
    if (!last) { for (const z of [E - 0.12, B + 0.14]) for (let i = 0; i <= 3; i++) k.box(x0 + 0.12 + i * (w - 0.24) / 3, y + 0.2, z, 0.2, fh - 0.12, 0.2, c); k.lit(-1.5, () => k.box(mx, y + fh + 0.02, 0.9, w - 1.4, 0.05, 0.12, '#fff3c9')); }
    /* bays, and a broken line between the two lanes in front of them */
    G.bays.forEach((x, i) => { for (const e of i ? [1] : [-1, 1]) k.box(x + e * 0.65, y + 0.2, G.bay, 0.07, 0.025, 2.1, C.white); const col2 = paint[Math.floor(R() * 7)]; if (!free.includes(i)) k.at(x, y + 0.1, G.bay, 0, () => parkedCar(k, 0, 0, (f + i) % 2 ? Math.PI : 0, col2), 0.98); });
    for (let i = 0; i < 6; i++) k.box(-3.3 + i * 1.05, y + 0.2, G.front - G.inner / 2, 0.5, 0.02, 0.06, C.white);
  }
  /* the stair tower, a strip of glass and the sign; solar cells on its roof */
  const th = top + 2, tz = (T + F) / 2, td = F - T; k.box(tx, 0, tz, tw, th, td, c); k.box(tx, th, tz, tw + 0.2, 0.16, td + 0.2, gold ? C.goldDark : dark); for (let y = low; y < th - 0.3; y += fh) k.box(tx, y, tz, tw + 0.05, 0.05, td + 0.05, dark); k.lit(dusk(0.5, 0.5), () => k.box(tx - tw * 0.3, low + 0.35, F + 0.06, 0.4, th - low - 0.8, 0.08, '#7fa9bd')); for (let y = low + 1; y < th - 0.6; y += 0.7) k.box(tx - tw * 0.3, y, F + 0.1, 0.44, 0.06, 0.06, dark);
  /* a stair window up the side of the tower */
  k.lit(dusk(0.5, 0.5), () => k.box(x1 + tw + 0.02, low + 0.6, tz, 0.08, th - low - 1.2, 0.5, '#7fa9bd')); for (let y = low + 1.2; y < th - 0.8; y += 0.7) k.box(x1 + tw + 0.06, y, tz, 0.06, 0.06, 0.54, dark);
  if (s >= 4) for (let i = 0; i < 2; i++) k.at(tx, th + 0.36, tz - 0.75 + i * 1.5, 0, () => { k.box(0, 0, 0, tw - 0.2, 0.08, 1.2, '#e4e7ea', { rx: 0.25 }); k.box(0, 0.07, 0, tw - 0.32, 0.05, 1.08, i % 2 ? '#2f4f86' : '#365c99', { rx: 0.25 }); });
  k.at(tx + tw * 0.14, 0, F + 0.1, 0, () => signP(k, 0, th - 0.8, 0, 0.56, gold)); k.mark(tx, th - 0.8, F + 0.5, '#9cc2ff', 0.8);
  /* the door for people, beside the drive, where the ground is level */
  k.box(door, 0.1, F + 0.03, 1.3, 1.42, 0.1, '#2a2c35'); k.lit(-0.2, () => k.box(door, 0.12, F + 0.06, 1.1, 1.3, 0.1, '#8fc3d6')); k.box(door, 0.12, F + 0.1, 0.06, 1.3, 0.08, dark); k.box(door, 1.53, F + 0.42, 1.7, 0.1, 0.8, wood ? '#94643a' : blue); k.mark(door, 1.4, F + 0.7, '#dfeaff', 0.7);
  k.ao = false; k.lit(-1.6, () => { const ink = (f) => wood && f % 2 === 0 ? '#fff3d6' : '#2f4f86', at = (f) => low + (f - 1) * fh, z = E + (wood ? 0.2 : 0.17), up = green && n % 2 ? n - 1 : n; lettering(k, 'PARKHAUS', mx, at(up), z, 0.088, ink(up)); }); k.ao = true;
  /* the way in: a barrier for each lane, standing open, with the ticket machine between them */
  const g = PARK.top + 0.15; k.box(X, 0.05, g, 0.4, 0.16, 0.9, '#d9d5ca'); k.box(X, 0.2, g, 0.28, 0.9, 0.3, '#e0b43a'); k.box(X, 0.72, g + 0.17, 0.18, 0.2, 0.04, '#33405a');
  for (const e of [-1, 1]) { const x = X + e * (H - 0.08); k.box(x, 0.05, g, 0.2, 0.85, 0.26, '#3f4a5a'); for (let i = 0; i < 4; i++) k.box(x, 0.88 + i * 0.4, g, 0.09, 0.4, 0.09, i % 2 ? C.white : C.red); }
  if (s >= 1) { const x = 0.25; k.box(x, 0.08, 3.05, 0.95, 0.42, 0.5, wood ? '#94643a' : dark); k.wave(0.02, () => { for (const e of [-0.26, 0.05, 0.3]) k.ball(x + e, 0.62, 3.05, 0.22, e > 0.1 ? GA.ger : '#5b9a45', { detail: 0 }); }); }
  if (gold) k.flag(tx, th + 0.1, T + 0.2, 2.6, blue, { stripe: C.white });
}
/* the round terrace of the power house, high over the gorge: a cafe now */
function terrace(k, r) {
  const n = 18, P = (q) => Array.from({ length: n }, (_, i) => { const a = -i / n * Math.PI * 2; return [Math.cos(a) * q, Math.sin(a) * q]; }); k.ao = false; k.slab(P(r), 0.06, 0.12, '#d9d4c5'); k.slab(P(r * 0.55), 0.19, 0.02, '#c8c2b0'); k.ao = true;
  for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2; if (a > 5.3 || a < 0.6) continue; const b = (i + 1) / n * Math.PI * 2; k.box(Math.cos(a) * r, 0.05, Math.sin(a) * r, 0.24, 0.85, 0.24, GA.stone, { ry: -a }); k.beam([Math.cos(a) * r, 0.78, Math.sin(a) * r], [Math.cos(b) * r, 0.78, Math.sin(b) * r], 0.12, '#2e3541'); k.beam([Math.cos(a) * r, 0.45, Math.sin(a) * r], [Math.cos(b) * r, 0.45, Math.sin(b) * r], 0.07, '#2e3541'); }
  for (const [x, z, c] of [[-1.4, -0.9, '#b8433a'], [-1.1, 1.3, '#f3e3bd'], [1, 1.5, '#b8433a']]) { parasol(k, x, z, c, 0.2); k.cyl(x, 0.2, z, 0.42, 0.42, 0.62, 8, GA.woodL); for (const a of [0.5, 2.6, 4.7]) k.box(x + Math.cos(a) * 0.75, 0.2, z + Math.sin(a) * 0.75, 0.32, 0.38, 0.32, GA.woodD); }
}
/* the parish church of St. Primus and Felician: grey stone, red roofs, a tall thin spire with a clock, front to +z */
function church(k) {
  const W = '#b9b5ab', R = '#b3473a'; k.box(0, 0, -0.6, 4.6, 0.4, 8, GA.stoneD); k.box(0, 0.3, -0.6, 4.2, 3.6, 7.6, W); k.at(0, 3.9, -0.6, 0, () => gableRoof(k, 0, 4.2, 7.6, 2.8, 0.4, R, { side: W, trim: '#dcd8cc' }));
  k.cyl(0, 0.3, -4.6, 1.9, 1.9, 3.2, 8, W); k.cyl(0, 3.5, -4.6, 0, 2.2, 2, 8, R); for (const e of [-1, 1]) for (let i = 0; i < 4; i++) { const z = -3.6 + i * 1.9; k.box(e * 2.2, 0.3, z + 0.95, 0.4, 2.9, 0.4, '#dcd8cc'); k.lit(dusk(0.4, 0.6), () => k.box(e * 2.12, 1.2, z, 0.08, 1.9, 0.6, '#5f7fa6')); }
  k.box(0, 0.3, 3.4, 2.3, 8.2, 2.3, W); for (const y of [3.6, 6.4]) k.box(0, y, 3.4, 2.5, 0.16, 2.5, '#dcd8cc'); k.box(0, 0.3, 4.58, 1, 1.9, 0.1, GA.woodD); k.gable(0, 2.2, 4.6, 1.4, 0.7, 0.2, R);
  for (const a of [0, 1, 2, 3]) k.at(0, 7.3, 3.4, a * Math.PI / 2, () => { k.gable(0, 1.2, 1.1, 2.3, 1.2, 0.2, W); k.cyl(0, 0.1, 1.14, 0.62, 0.62, 0.08, 12, '#2f4a6b', { rx: Math.PI / 2 }); k.box(0, 0.1, 1.24, 0.07, 0.42, 0.04, C.gold); k.box(0.12, 0.1, 1.24, 0.3, 0.07, 0.04, C.gold); k.box(0, -1.9, 1.16, 0.7, 1.3, 0.06, '#4a5264'); });
  k.cyl(0, 8.5, 3.4, 0, 1.4, 7.6, 8, R); k.ball(0, 16, 3.4, 0.2, C.gold, { detail: 0 }); k.box(0, 16.1, 3.4, 0.1, 1, 0.1, C.gold); k.box(0, 16.6, 3.4, 0.55, 0.1, 0.1, C.gold);
}

/* Bad Gastein: crisp mountain light, the peaks glow pink in the evening. Same columns as SKY in night.js. */
const GASTEIN_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#fff5e2', 2.9, '#bcd6ff', '#cfd2ae', 1.72, '#ffffff', 0, 0]; return { sun: [-0.6, 0.95, 0.55], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffe0be', 2.5, '#ccdcff', '#d2c4a8', 1.58, '#ffeee2', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd2a0', 3.1, '#cbcaf4', '#d8bc98', 1.52, '#ffe0d2', 0.45, 0], [18.6, '#ffc696', 3.1, '#c2bfec', '#cfae96', 1.42, '#fbd6c6', 0.55, 0.08], [19.5, '#ff8088', 1.35, '#a498e6', '#7e5c8c', 1.14, '#cc90b2', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
/* What fills the open ground, see places.js */
const HAY = '#e6c566', GASTEIN_SPOTS = [
  /* a beer garden: long tables under a chestnut */
  { n: 2, w: 6, d: 4.4, gap: 28, tall: true, make(k) { FLOOR(k, 6, 4.4, 0.08, '#d3c4a2'); for (const x of [-1.6, 1.6]) for (const z of [-0.2, 1.4]) { k.box(x, 0.62, z, 2, 0.09, 0.6, GA.woodL); for (const e of [-0.8, 0.8]) k.box(x + e, 0.06, z, 0.12, 0.56, 0.5, GA.woodD); for (const e of [-0.5, 0.5]) k.box(x, 0.36, z + e, 2, 0.08, 0.24, GA.wood); k.cyl(x - 0.4, 0.71, z, 0.09, 0.08, 0.2, 6, '#f0b63c'); k.cyl(x + 0.4, 0.71, z + 0.1, 0.09, 0.08, 0.2, 6, '#f0b63c'); } k.tree(0, -1.4, 1.05, 0.06); } },
  /* a cottage garden with a wooden fence */
  { n: 11, w: 5, d: 4.2, gap: 9, make(k) { FLOOR(k, 4.9, 4.1, 0.11, '#8a6a4a'); for (let i = 0; i < 4; i++) for (let j = 0; j < 6; j++) k.ball(-1.9 + j * 0.76, 0.24, -1.35 + i * 0.9, 0.24, ['#6fae3f', GA.ger, '#a4c95a', i % 2 ? '#f0c04a' : '#7db84c'][(i + (i === 1 ? j % 2 : 0)) % 4], { detail: 0, sy: 0.8 }); for (const [a, b, c, d] of [[-2.4, -2, 2.4, -2], [-2.4, 2, -0.6, 2], [0.6, 2, 2.4, 2], [-2.4, -2, -2.4, 2], [2.4, -2, 2.4, 2]]) k.rail(a, b, c, d, 0.02, 0.5, GA.woodL, { gap: 0.6, post: 0.1, cap: 0.08, capW: 0.1 }); } },
  /* a wood pile under a little roof */
  { n: 9, w: 3.6, d: 1.9, gap: 9, make(k) { for (let y = 0; y < 3; y++) for (let i = 0; i < 6; i++) k.cyl(-1.2 + i * 0.44 + (y % 2) * 0.2, 0.24 + y * 0.36, -0.5, 0.19, 0.19, 1, 6, i % 2 ? '#b98a5a' : '#a5764a', { rx: Math.PI / 2 }); for (const x of [-1.5, 1.6]) k.box(x, 0.02, 0, 0.12, 1.5, 0.12, GA.woodD); k.box(0.05, 1.5, 0, 3.6, 0.1, 1.5, '#8a6a54', { rx: 0.14 }); } },
  /* a trough of spring water */
  { n: 4, w: 3.4, d: 2, gap: 26, make(k) { FLOOR(k, 3.4, 2, 0.07, GA.stone); k.box(0, 0.05, 0.1, 2.2, 0.55, 0.8, GA.woodD); k.lit(0.1, () => k.box(0, 0.56, 0.1, 1.95, 0.06, 0.56, '#7fd8ee')); k.box(0, 0.05, -0.5, 0.3, 1.35, 0.3, GA.wood); k.box(0, 1.05, -0.2, 0.1, 0.1, 0.5, GA.stoneD); k.ball(0, 1.5, -0.5, 0.26, GA.ger, { detail: 0 }); for (const x of [-1.35, 1.35]) k.pot(x, 0.05, 0, 0.75, GA.ger); } },
  /* hives */
  { n: 2, w: 3.4, d: 1.8, gap: 30, make(k) { k.box(0, 0.02, 0, 3, 0.34, 0.8, GA.woodD); [['#e8b84a'], ['#5f93b8'], ['#c8574a']].forEach(([c], i) => { k.box(-1 + i, 0.36, 0, 0.72, 0.66, 0.66, c); k.box(-1 + i, 1.02, 0, 0.86, 0.1, 0.84, '#f3ead6'); k.box(-1 + i, 0.44, 0.34, 0.36, 0.08, 0.04, GA.woodD); }); } },
  SPOT.bed(5, 24, GA.woodL, [GA.ger, '#ffffff', C.gold], (k) => k.bench(0, 0, 0, 0.05))
];
const GASTEIN_ROOFS = ['#8a6a54', '#a07658', '#74675e', '#97604a', '#b0875f', '#7f5c4c'];
function townHouse(k, R, w, d, fl, o) {
  const fh = 1.65, H = 0.4 + fl * fh, t = '#fffaf0'; k.box(0, 0, 0, w + 0.18, 0.42, d + 0.18, GA.stoneD); k.box(0, 0.4, 0, w, H - 0.4, d, o.wall); for (const x of [-1, 1]) for (const z of [-1, 1]) k.box(x * (w / 2 - 0.12), 0.4, z * (d / 2 - 0.12), 0.34, H - 0.4, 0.34, GA.stone);
  for (const [ry, L, D, front] of [[0, w, d, 1], [Math.PI / 2, d, w], [Math.PI, w, d], [-Math.PI / 2, d, w]]) k.at(0, 0, 0, ry, () => {
    const n = Math.max(2, Math.round(L / 1.6)); for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) { const x = -L / 2 + (i + 0.5) * L / n, y = 0.82 + f * fh; if (front && !f && i === Math.floor(n / 2)) { k.box(x, 0.1, D / 2 + 0.03, 0.9, 1.6, 0.1, o.shutter); k.box(x, 1.72, D / 2 + 0.05, 1.1, 0.14, 0.14, GA.stone); continue; } for (const e of [-1, 1]) k.box(x + e * 0.4, y, D / 2 + 0.02, 0.24, 0.86, 0.09, o.shutter); k.box(x, y - 0.06, D / 2 + 0.01, 0.6, 0.98, 0.08, t); k.lit(dusk(), () => k.box(x, y, D / 2 + 0.03, 0.46, 0.82, 0.08, '#51647c')); if (front && f) { k.box(x, y - 0.2, D / 2 + 0.14, 0.72, 0.16, 0.22, GA.woodD); k.ball(x, y + 0.02, D / 2 + 0.16, 0.17, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 2 }); } }
  });
  k.box(0, H - 0.04, 0, w + 0.5, 0.14, d + 0.5, t); const wide = w >= d, a = wide ? w : d, b = wide ? d : w; k.hip(0, H + 0.1, 0, a + 1, b * 0.4, b + 1, o.roof, { ry: wide ? 0 : Math.PI / 2 }); k.box(w * 0.2, H + 0.3, -d * 0.16, 0.5, b * 0.4 + 0.3, 0.5, '#efe6d8');
  k.at(0, H + 0.1, d / 2 - 0.45, 0, () => { k.box(0, 0, 0, 1.1, 1, 1, o.wall); k.gable(0, 1, 0.1, 1.5, 0.55, 1.4, o.roof); k.lit(dusk(), () => k.box(0, 0.2, 0.5, 0.5, 0.66, 0.06, '#51647c')); });
}
/* the gravel bank of the river: how far in from its edge the grass ends, and where the gravel reaches the bottom; s = 1 in the east */
const BANK_GRAVEL = ['#b8b5aa', '#aaa79c', '#c4c1b5', '#9d9b93'], bankLip = (z, s) => 0.4 + 0.2 * Math.sin(z * 2.3 + s), bankFoot = (z, s) => bankLip(z, s) + 1 + 0.45 * Math.sin(z * 0.55 + s * 2) + 0.25 * Math.sin(z * 1.7 + s);
/* boulders in the river, clear of the bridges, the mouth of the stream and the middle, where the rafts pass */
const riverRocks = (() => { let L = null; return () => { if (L) return L; const R = rng(5); L = []; for (let i = 0; i < 230; i++) { const z = -70 + R() * 140, e = R() < 0.5 ? -1 : 1, edge = R() < 0.66, o = e * (edge ? RIVER_HALF - 0.4 - R() * 1.3 : 1.6 + R() * 0.8), r = edge ? 0.16 + R() * R() * 0.7 : 0.3 + R() * 0.4, q = R(); if (BRIDGES.some((b) => Math.abs(b.z - z) < 4.6) || inStream(riverX(z) + o, z, 1.6)) continue; L.push({ z, o, r, q }); } return L; }; })();
/* Where there are trees in the meadows between the houses, and which: small woods of firs and a few orchards, not one of each everywhere */
const grove = (x, z) => { const a = Math.sin(x * 0.17 + 1.3) * Math.sin(z * 0.19 + 0.4) + 0.5 * Math.sin(x * 0.07 - z * 0.11 + 2); return a > 0.42 ? 'fir' : a < -0.72 ? 'leaf' : null; };
/* The middle of the village: along every street, and round the market place, houses stand wall to wall in rows of two to five, with a narrow lane to the next row.
   Farther out the farms stay on their own. */
function villageRows({ town, free, markBox, veils, atDoor, stand }) {
  const R = rng(1873), OFF = ROAD.walk + 0.62, core = (x, z) => ((x - 14) / 58) ** 2 + ((z - 14) / 42) ** 2 < 1; let last = '';
  const paint = () => { let c; do c = VILLAGE_WALLS[Math.floor(R() * VILLAGE_WALLS.length)]; while (c === last); return (last = c); };
  /* a row with its front on the line from a to b; the houses stand on its left */
  const line = (a, b, where) => {
    const L = Math.hypot(b[0] - a[0], b[1] - a[1]), ux = (b[0] - a[0]) / L, uz = (b[1] - a[1]) / L, nx = uz, nz = -ux, ry = Math.atan2(-nx, -nz), shy = Math.sin(ry) + Math.cos(ry) < -0.3;
    const at = (t, v) => [a[0] + ux * t + nx * v, a[1] + uz * t + nz * v]; let t = 0;
    while (t < L - 3) {
      const most = 2 + Math.floor(R() * 4), row = []; let u = t;
      while (row.length < most) {
        let ok = null; const wish = 3.3 + R() * 1.3; for (const w of [wish, 3.1]) { if (u + w > L + 0.3) continue; for (const d of [4.9, 4.3, 3.7, 3.2]) { const [x, z] = at(u + w / 2, d / 2); if (free(...at(u + w / 2, d / 2 + 0.22), w - 0.3, d - 0.44, ry) && !veils(x, z, 6) && !atDoor(x, z) && core(x, z)) { ok = [w, d]; break; } } if (ok) break; }
        if (!ok) break; row.push([u, ...ok]); u += ok[0];
      }
      if (!row.length) { t += 0.5; continue; }
      row.forEach(([v, w, d], i) => { const r = R(), fl = shy ? (r < 0.4 ? 1 : 2) : r < 0.5 ? 2 : 3, [x, z] = at(v + w / 2, d / 2), shop = where ? R() < 0.42 : R() < 0.8; stand(x, z, w - 0.12, d, ry, fl, where && where(x, z), { start: i > 0, end: i < row.length - 1, wall: paint(), shop: shop ? ['#b8433a', '#3f7d5c', '#d9a441', '#5f7f9a'][Math.floor(R() * 4)] : null }); });
      for (const [v, w, d] of row) markBox(...at(v + w / 2, d / 2), w + 0.5, d + 0.9, ry); t = u + 1.3 + R() * 0.7;
    }
  };
  line([37.3, 31.8], [37.3, 24.6], null);      // the west side of the market place
  for (const e of town) {
    if (e.bridge || e.ring) continue; const n = e.pts.length;
    for (const s of [1, -1]) {
      const Q = e.pts.map((p) => [p[0] + p[2] * OFF * s, p[1] + p[3] * OFF * s]), where = (x, z) => { let best = 1e9, i = 0; e.pts.forEach((p, j) => { const d = Math.hypot(p[0] - x, p[1] - z); if (d < best) { best = d; i = j; } }); return [e, i, s]; };
      for (let i = 1; i < n - 3;) {      // as far as the street is nearly straight
        let j = i + 1, push = 0; for (let m = i + 2; m < n - 1; m++) { const [a, b] = [Q[i], Q[m]], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; if (l > 24) break; let lo = 0, hi = 0; for (let q = i; q <= m; q++) { const o = ((Q[q][0] - a[0]) * (b[1] - a[1]) - (Q[q][1] - a[1]) * (b[0] - a[0])) / l; lo = Math.min(lo, o); hi = Math.max(hi, o); } if (hi - lo > 0.55) break; j = m; push = [lo, hi]; }
        const [a, b] = [Q[i], Q[j]], l = Math.hypot(b[0] - a[0], b[1] - a[1]); i = j; if (l < 3.2) continue; const vx = (b[1] - a[1]) / l, vz = -(b[0] - a[0]) / l, side = Math.sign(vx * e.pts[j][2] * s + vz * e.pts[j][3] * s), o = push ? (side > 0 ? push[1] : push[0]) : 0, A = [a[0] + vx * o, a[1] + vz * o], B = [b[0] + vx * o, b[1] + vz * o];
        side > 0 ? line(A, B, where) : line(B, A, where);
      }
    }
  }
  /* and along the lanes, wherever something still fits */
  for (const [x, z, w, d] of CITY.plan().yards.slice(1, 6)) for (const s of [1, -1]) w > d ? line([x + s * w / 2, z + s * (d / 2 + 0.25)], [x - s * w / 2, z + s * (d / 2 + 0.25)], null) : line([x + s * (w / 2 + 0.25), z - s * d / 2], [x + s * (w / 2 + 0.25), z + s * d / 2], null);
}
/* The market place: a maypole with strings of lights to four posts, a fountain, stalls with striped cloths, a linden tree with a bench round it */
function marketPlace(k, x, z) {
  k.at(x, 0, z, 0, () => {
    k.cyl(0, 0.05, 0, 0.62, 0.7, 0.3, 8, GA.stone); k.cyl(0, 0.3, 0, 0.09, 0.14, 8.6, 6, '#fbf4e4'); for (let i = 0; i < 9; i++) k.cyl(0, 0.8 + i * 0.9, 0, 0.15, 0.15, 0.34, 6, i % 2 ? '#3f6fa8' : '#b8433a', { open: true });
    for (const [y, r] of [[7.6, 0.8], [6.3, 1.1]]) { for (let i = 0; i < 10; i++) { const a = i / 10 * Math.PI * 2; k.ball(Math.cos(a) * r, y, Math.sin(a) * r, 0.2, i % 3 ? '#4f8f3f' : '#6cb24a', { detail: 0 }); } for (const a of [0, 2.1, 4.2]) k.beam([Math.cos(a) * r, y, Math.sin(a) * r], [0, y + 0.7, 0], 0.04, C.white); }
    k.at(0, 8.8, 0, 0, () => { k.ball(0, 0.5, 0, 0.42, '#3f7a3a', { detail: 0, sy: 1.6 }); }); for (const s of [-1, 1]) for (const [y, c] of [[2.9, '#d9a441'], [4.6, '#5f7f9a']]) { k.beam([0, y, 0], [s * 0.95, y, 0], 0.07, GA.wood); k.box(s * 0.75, y + 0.05, 0, 0.42, 0.42, 0.06, c); }
    for (const [a, b] of [[-6.5, -4.6], [6.5, -4.4], [6.5, 3.8], [-6.5, 1.1]]) { k.box(a, 0, b, 0.14, 3.5, 0.14, GA.woodD); k.ball(a, 3.6, b, 0.16, C.gold, { detail: 0 }); lightString(k, [a, 3.45, b], [0, 5.4, 0], 9); }
    /* the fountain with a stone figure and flowers */
    k.at(3.1, 0, -2.6, 0, () => { k.cyl(0, 0, 0, 1.5, 1.6, 0.16, 8, GA.stoneD); k.cyl(0, 0.14, 0, 1.22, 1.3, 0.56, 8, GA.stone); k.lit(0.1, () => k.cyl(0, 0.66, 0, 1.06, 1.06, 0.06, 8, '#7fd8ee')); k.cyl(0, 0.6, 0, 0.2, 0.3, 1.5, 6, GA.stone); k.cyl(0, 2.05, 0, 0.36, 0.22, 0.14, 6, GA.stone); k.ball(0, 2.52, 0, 0.26, '#d9a441', { detail: 0, sy: 1.5 }); for (let i = 0; i < 4; i++) { const a = i * 1.571 + 0.785; k.beam([Math.cos(a) * 0.24, 1.6, Math.sin(a) * 0.24], [Math.cos(a) * 0.62, 0.74, Math.sin(a) * 0.62], 0.05, '#bfeaf6'); k.ball(Math.cos(a) * 1.28, 0.76, Math.sin(a) * 1.28, 0.24, i % 2 ? GA.ger : C.pink, { detail: 0, sx: 1.4 }); } });
    const stall = (a, b, ry, cloth, goods) => k.at(a, 0, b, ry, () => {
      for (const u of [-1, 1]) for (const v of [-0.55, 0.55]) k.box(u, 0.04, v, 0.09, v > 0 ? 1.62 : 1.95, 0.09, GA.woodD); for (let i = 0; i < 5; i++) k.box(-0.98 + i * 0.49, 1.76, 0, 0.49, 0.07, 1.7, i % 2 ? '#fbf3e2' : cloth, { rx: 0.2 }); k.box(0, 0.04, 0.2, 2, 0.72, 0.66, GA.wood); k.box(0, 0.76, 0.24, 2.14, 0.07, 0.84, GA.woodL);
      for (let i = 0; i < 6; i++) k.ball(-0.85 + i * 0.34, 0.9, 0.12 + (i % 2) * 0.24, 0.15, goods[i % goods.length], { detail: 0 }); k.lit(-1.7, () => k.box(0, 1.52, 0.1, 0.2, 0.2, 0.2, '#ffd98a'));
    });
    stall(-5.2, -2.6, Math.PI / 2, '#b8433a', ['#e2433a', '#f0b63c', '#7db84c']); stall(-5.2, 0.4, Math.PI / 2, '#3f7d5c', ['#e8c07a', '#c98a4a', '#f3dfae']); stall(3, 1.9, 0, '#d9a441', [GA.ger, C.pink, '#ffffff']); stall(5.6, -1.4, Math.PI / 2, '#5f7f9a', ['#f3dfae', '#f0b63c', '#e8c07a']);
    k.at(5.6, 0, 3.1, 0, () => { k.cyl(0, 0, 0, 0.95, 1, 0.42, 8, GA.woodL); k.cyl(0, 0.4, 0, 0.7, 0.7, 0.06, 8, '#5f9a44'); k.tree(0, 0, 1.15, 0.3); });
    for (const [a, b] of [[-3.4, -5.6], [6.9, -0.2], [-3.4, 3.4]]) k.lamp(a, b);
    for (const [a, b] of [[-6.3, -3.9], [-6.3, 1.9], [6.4, -3.6]]) k.pot(a + 0.5, 0.03, b, 0.95, GA.ger);
  });
}
/* small lamps on a line that sags between two points; they burn at night only */
function lightString(k, a, b, n) {
  const p = (t) => [mix(a[0], b[0], t), mix(a[1], b[1], t) - Math.sin(t * Math.PI) * 0.7, mix(a[2], b[2], t)];
  for (let i = 0; i < 4; i++) k.beam(p(i / 4), p((i + 1) / 4), 0.025, '#4a4038'); k.lit(-1.9, () => { for (let i = 1; i < n; i++) { const [x, y, z] = p(i / n); k.box(x, y - 0.17, z, 0.13, 0.15, 0.13, ['#ffe2a0', '#ffd27a', '#fff0c8'][i % 3]); } });
}
const GASTEIN_THEME = {
  grove, garage: { at: [43, -34.8], size: GARAGE, name: 'Waterfall Car Park', text: 'Decks of concrete beside the falls, across from the congress centre. Every star adds one more on top.', tall: [2.6, 4.2, 5.8, 7.4, 9, 10.6, 12.2], build: buildGarage },
  calm: { trim: '#f0ede4', square: '#c2b8a8' }, round: 1.9, /* the shader lays cobbles where it meets the colours of `tar` and `walk`: cobbles() in shaders/lowpoly.gdshaderinc */ spots: GASTEIN_SPOTS,
  rocks: [GA.rock, GA.rockL, GA.rockD, GA.stone], grass: '#86c257', blobs: ['#97cf66', '#74b34b'], pave: '#d6d3c6', stones: ['#e7e4d9', '#c0bdae', '#dcd9cc'], walk: '#d6cfbd', slabs: ['#d6cfbd', '#d6cfbd'], kerb: '#a39c8e', tar: '#918b82', setts: ['#918b82', '#918b82'], bank: '#9aa0a6', wall: '#c9c7bd', flowers: [GA.ger, '#ffffff', C.pink, C.gold], water: ['#2f9c93', '#3aada2', '#4fbfb2', '#a6e6da', '#eefaf6'], verge: 4.7,
  dense: 0.95, floors: (R, town) => town ? (R() < 0.85 ? 3 : 2) : R() < 0.75 ? 2 : 1, houseMax: 150,
  house: (...a) => alpineHouse(...a), rows: villageRows,
  /* what everybody knows of the place: the Grand Hotel de l'Europe, the Straubinger beside the falls, and the parish church */
  dress(k, { free, markBox, markDisc }) {
    const put = (x, z, w, d, ry, fn) => { k.at(x, 0, z, ry, () => { k.box(0, 0, d / 2 + 0.45, 1.7, 0.14, 0.9, GA.stone); fn(); }); markBox(x, z, w + 1.6, d + 2.4, ry); }, G = (w, d, fl, wall, o = {}) => () => grandHotel(k, w, d, fl, Object.assign({ town: true, fh: 1.45, wall, roof: GA.slate, awning: '#b8433a' }, o));
    { const c = Math.cos(1.2), s = Math.sin(1.2), a = -2.5, b = -20; markBox(-48.2 + a * c + b * s, 19.4 - a * s + b * c, 26, 20, 1.2); }   // the mountain that comes down to the rock spa: tools/outskirts.py
    /* left of the falls: the Straubinger at the bridge. Beside and behind the falls stands their mountain (hillock() in tools/outskirts.py): no houses north of z = -37 between the road and the healing tunnel */
    put(12.4, -37.2, 5.4, 5, -0.2, () => straubinger(k, 5.4, 5));
    /* right of them: the Sponfeldner at the edge of the gorge, the hotel that closed long ago */
    put(27.2, -33.4, 5, 4.4, -0.25, () => sponfeldner(k, 5, 4.4)); put(LOST.x, LOST.z, LOST.w, LOST.d, LOST.ry, () => lostHotel(k)); markBox(44, -45, 26, 11, 0);      // behind the car park the slope begins, no house stands there
    /* on the tongue of land between the gorge and the lower falls: the Villa Solitude, which really hangs over the water like that */
    put(8.5, -19.5, 4.4, 3.8, 2.6, () => { grandHotel(k, 4.4, 3.8, 3, { town: true, fh: 1.5, wall: '#f3d999', roof: '#7a4a40', awning: '#3f7d5c' }); });
    /* where the park was: hotels in the bend of the street up to the station */
    put(-41.4, -12, 5.4, 4.4, 0.1, G(5.4, 4.4, 5, '#f6e3a6', { roof: '#7a5548' })); put(-48.2, -9, 4.8, 4.4, 0.5, G(4.8, 4.4, 5, '#fbfaf5', { roof: '#4f6b58' })); put(-43.6, -4.1, 5.6, 4.6, 0.25, G(5.6, 4.6, 6, '#f0cfb4', { tower: true })); put(-37, -6.9, 4.6, 4.4, 0.35, G(4.6, 4.4, 4, '#dfe4d2')); put(-43.7, -18, 4.8, 4.2, 0.4, G(4.8, 4.2, 4, '#f3dfae', { roof: '#7a5548' }));
    /* below the bridge: the power house with its round terrace, the congress centre and the Grand Hotel de l'Europe */
    put(22.3, -14.2, 5.2, 4.2, 0.1, () => powerHouse(k)); k.at(18.8, 0, -9.6, 0, () => terrace(k, 3.3)); markDisc(18.8, -9.6, 4); markDisc(21, -11.6, 2.4);
    put(36.8, -13.8, 9, 6.3, 0, () => congress(k, 9, 6.3)); put(38.2, -4, 10.4, 4.2, 0, () => europe(k, 10.4, 4.2, 5));
    /* in the bend behind the northern bridge */
    put(-11.8, -55.2, 5.2, 4.4, 0.05, G(5.2, 4.4, 5, '#fbf1dc', { roof: '#4f6b58' })); put(-18.8, -54.4, 5.4, 4.6, 0.35, G(5.4, 4.6, 6, '#f0cfb4', { tower: true })); put(-25.4, -51.4, 4.8, 4.4, 0.6, G(4.8, 4.4, 5, '#dfe4d2'));
    /* and down the street from there: a hotel and the tower, which once stood in the way of the mountain behind the falls. South of them, at (-20.4, -24.4), is a plot */
    put(-23, -44, 5.4, 4.6, 1.5, G(5.4, 4.6, 7, '#fbf1dc', { roof: '#4f6b58', tower: true })); put(-22.6, -36.9, 5, 5, 1.52, () => tower(k, 5, 9));
    put(41, 19.5, 5.4, 9.6, 0.5, () => church(k)); for (const [x, z, w, d] of CITY.plan().yards) markBox(x, z, w + 0.2, d + 0.2, 0); marketPlace(k, 44.6, 30.2);
    /* the village inn with its terrace */
    put(18.7, 21.1, 9.4, 5, Math.PI / 2, () => {
      k.at(-1.5, 0, -0.2, 0, () => chalet(k, 6, 4.6, 3, { town: true, fh: 1.6, walls: ['#fdf8ee', '#fdf8ee', GA.wood], gable: GA.woodD, roof: '#74675e', rh: 2, over: 1, shutter: '#3f7d5c', flowers: 0.8, door: '#3f7d5c' })); k.box(-1.5, 1.8, 2.24, 3.2, 0.62, 0.12, GA.woodD); k.ao = false; k.lit(-1.6, () => lettering(k, 'GASTHOF', -1.5, 1.9, 2.34, 0.092, '#fff3d6')); k.ao = true;
      k.box(3.2, 0.06, 0.2, 2.8, 0.16, 4.4, GA.woodL); for (const [x, z, c] of [[2.7, -0.9, C.red], [3.6, 1.2, '#3f7d5c']]) { parasol(k, x, z, c, 0.2); k.cyl(x, 0.2, z, 0.5, 0.5, 0.74, 8, GA.wood); for (const a of [0.4, 2.5, 4.6]) k.box(x + Math.cos(a) * 0.85, 0.2, z + Math.sin(a) * 0.85, 0.36, 0.42, 0.36, GA.woodD); } k.rail(4.55, -2, 4.55, 2.4, 0.2, 0.55, GA.woodL, { gap: 0.6, post: 0.1, cap: 0.08, capW: 0.1 });
    });
    const path = '#e0d2ae';
    /* the promenade along the river: a gravel path with trees, benches and flowers */
    for (const e of [-1, 1]) {
      const at = (z, o = 0) => [riverX(z) + e * (RIVER_HALF + 2 + o), z], open = (z) => { const [x] = at(z); return onLand(x, z, 3) && Streets.nearest(x, z).d > 4.3 && free(x, z, 2, 1.4) && !BRIDGES.some((b) => Math.abs(b.z - z) < 4.4); }; let row = [];
      const lay = () => {
        if (row.length > 11) {
          const L = row.map((z) => at(z)), join = (p, dz) => { const n = Streets.nearest(p[0] + e * 2, p[1] + dz * 5); const D = Math.hypot(n.x - p[0], n.z - p[1]), m = Math.ceil((D - 2.8) / 1.2); if (D > 14) return []; return Array.from({ length: m }, (_, i) => { const u = (i + 1) / m, t = u * (D - 2.8) / D, b = Math.sin(u * Math.PI) * (1 - u) * 2.2; return [mix(p[0], n.x, t), mix(p[1], n.z, t) + dz * b]; }); }; L.unshift(...join(L[0], -1).reverse()); L.push(...join(L.at(-1), 1)); L.forEach((p) => markDisc(p[0], p[1], 1.2)); k.ao = false; for (let i = 0; i < L.length - 1; i++) { const nrm = (j) => { const p = L[Math.max(0, j - 1)], q = L[Math.min(L.length - 1, j + 1)], l = Math.hypot(q[0] - p[0], q[1] - p[1]) || 1; return [-(q[1] - p[1]) / l * 0.85, (q[0] - p[0]) / l * 0.85]; }, [a, b] = [L[i], L[i + 1]], m = nrm(i), n = nrm(i + 1); k.quad([a[0] + m[0], 0.05, a[1] + m[1]], [b[0] + n[0], 0.05, b[1] + n[1]], [b[0] - n[0], 0.05, b[1] - n[1]], [a[0] - m[0], 0.05, a[1] - m[1]], path); } k.ao = true;
          row.forEach((z, i) => { markDisc(...at(z), 1.4); const [x] = at(z, 1.75); if (i % 4 || !free(x, z, 1.2, 1.2)) return; const q = (i / 4) % 4;
            if (q === 0 || q === 2) k.tree(x + e * 0.3, z, 0.72); else if (q === 1) k.bench(x - e * 0.5, z, -e * Math.PI / 2); else { gardenBed(k, x, z, 0.9, 1.7, 6, [GA.ger, '#fff', C.gold]); k.lamp(x - e * 0.6, z + 1.5); } markDisc(x, z, 1.1); });
        } row = [];
      };
      for (let z = -54; z < 54; z += 1.2) open(z) ? row.push(z) : lay(); lay();
    }
  },
  /* once the houses stand: rows of small trees on the green verge behind the pavements, but no single ones */
  after(k, { free, markDisc, veils, atDoor, town }) {
    for (const e of town) if (!e.bridge && !e.ring) for (const s of [1, -1]) {
      let row = []; const lay = () => { if (row.length > 2) for (const [x, z] of row) { k.at(x, 0.02, z, k.rand() * 6, () => { k.box(0, 0, 0, 0.16, 1.1, 0.16, GA.woodD); k.wave(0.02, () => { k.ball(0, 1.55, 0, 0.78, '#6cb24a', { detail: 0, sy: 1.1 }); k.ball(0.12, 2, 0.05, 0.55, '#83c45c', { detail: 0 }); }); }); markDisc(x, z, 1.2); } row = []; };
      for (let i = 6; i < e.pts.length - 6; i += 4) { const p = e.pts[i], x = p[0] + p[2] * 4.7 * s, z = p[1] + p[3] * 4.7 * s; if (!free(x, z, 1.4, 1.4) || atDoor(x, z) || veils(x, z, 5)) lay(); else row.push([x, z]); } lay();
    }
  },
  /* a mountain river: gravel banks, boulders, white water */
  gravel(g, E, W) {
    const col = BANK_GRAVEL, j0 = g.jitter; g.jitter = 0.05;
    for (const [bank, s] of [[E, 1], [W, -1]]) for (let i = 0; i < bank.length - 1; i++) for (let q = 0; q < 4; q++) {
      const at = (t) => [0, 1].map((n) => bank[i][n] + (bank[i + 1][n] - bank[i][n]) * t), A = at(q / 4), B = at((q + 1) / 4), lip = (z) => bankLip(z, s), inn = (z) => bankFoot(z, s), P = (p, o, y) => [p[0] - s * o, y, p[1]];
      if (s > 0 && Math.min(A[1], B[1]) > MOUTH.z[0] && Math.max(A[1], B[1]) < MOUTH.z[1]) continue;      // the mouth of the stream has banks of its own, see streamBanks()
      g.quad(P(A, 0, 0), P(B, 0, 0), P(B, lip(B[1]), -0.3), P(A, lip(A[1]), -0.3), '#7fb250'); g.quad(P(A, lip(A[1]), -0.3), P(B, lip(B[1]), -0.3), P(B, inn(B[1]), -1.15), P(A, inn(A[1]), -1.15), col[(i * 3 + q) % 4]);
    }
    for (const r of riverRocks()) g.ball(riverX(r.z) + r.o, WATER_Y + r.r * 0.15 + (Math.abs(r.o) > 2.6 ? 0.25 : 0), r.z, r.r, [GA.rock, GA.rockL, GA.rockD, '#a8a69c'][Math.floor(r.q * 4)], { detail: 0, sx: 1.15, sy: 0.75, ry: r.q * 6 });
    g.jitter = j0;
  },
  /* calm water: a few long thin wisps along the current, and a little foam behind the boulders */
  rapids(w, W) {
    const R = rng(31), y = WATER_Y + 0.13, sp = () => -0.05, thin = ['#8fdcd2', '#a6e6dd', '#7fd2c8'];
    const wisp = (z0, o, l, h, c) => { const n = 5, P = (i, e) => { const t = i / n, z = z0 + (t - 0.5) * l; return [riverX(z) + o + Math.sin(t * 4 + z0) * 0.12 + e * h * Math.sin(Math.PI * Math.min(0.97, t + 0.03)) * (0.7 + 0.3 * Math.sin(i * 2.4 + z0)), y, z]; }; for (let i = 0; i < n; i++) w.quad(P(i, -1), P(i + 1, -1), P(i + 1, 1), P(i, 1), c, sp); };
    for (const r of riverRocks()) if (Math.abs(r.o) < 2.7 && r.r > 0.32) { wisp(r.z - r.r * 0.9, r.o, r.r * 1.5, r.r * 0.55, '#e6f7f4'); wisp(r.z + r.r * 1.9, r.o + (R() - 0.5) * r.r, r.r * 3, 0.1, '#c9efe9'); }
    for (let i = 0; i < 58; i++) wisp((R() - 0.5) * 136, (R() - 0.5) * 4.8, 1.3 + R() * 1.7, 0.04 + R() * 0.045, thin[i % 3]);
  },
  /* flags on both sides of the street, nothing across it */
  gate(k) { for (const d of [-1, 1]) { k.box(d * 4.4, 0, 0, 1.2, 1.1, 1.2, GA.stone); k.box(d * 4.4, 1.1, 0, 1.4, 0.16, 1.4, GA.stoneD); k.flag(d * 4.4, 1.2, 0, 4.6, C.red, { stripe: '#ffffff', w: 1.5, fh: 1 }); for (const e of [-0.4, 0, 0.4]) k.ball(d * 4.4 + e, 1.38, 0.4, 0.22, e ? GA.ger : '#ffffff', { detail: 0 }); } },
  rail(k, d, len) { k.rail(-len / 2, d * 3.2, len / 2, d * 3.2, 0.06, 0.6, GA.woodD, { gap: 1.1, post: 0.16, cap: 0.13, capW: 0.2, capColor: GA.wood }); for (let i = 0; i < 5; i++) { const x = -len / 2 + (i + 0.5) * len / 5; k.box(x, 0.44, d * 3.42, 1, 0.22, 0.26, GA.wood); k.ball(x, 0.74, d * 3.44, 0.24, i % 2 ? C.pink : GA.ger, { detail: 0, sx: 1.8 }); } },
  bridge() {},
  centre(k) { k.cyl(0, 0.5, 0, 0.8, 1, 0.8, 8, GA.rock); stag(k, 0, 1.2, 0, 0.85, C.gold, 0.7); },
  pavilion(k) { k.cyl(0, 0.4, 0, 1.4, 1.45, 0.16, 8, GA.woodL); for (let i = 0; i < 8; i++) { const a = i / 8 * 6.283; k.box(Math.cos(a) * 1.25, 0.5, Math.sin(a) * 1.25, 0.12, 1.7, 0.12, '#fffaf0'); } k.cyl(0, 2.2, 0, 0.1, 1.75, 1, 8, '#4b7f86'); k.ball(0, 3.3, 0, 0.16, C.gold, { detail: 0 }); },
  parkTree: (k, x, z, i, s) => i % 3 === 0 ? k.tree(x, z, s * 1.1) : k.fir(x, z, s * 1.1),
tree(k, x, z, q, s) { grove(x, z) === 'fir' ? k.fir(x, z, s * 1.05) : k.tree(x, z, s); },
  boat: boGastein,
  land: {
    haze: '#dde9f1', hill: 6, peak: 8, seed: 61, road: '#b9b6a8', shore: '#a9adb0', woods: 0.3, ground: ['#86c257', '#97cf66', '#74b34b', '#8cc75c', '#7dba50'], high: ['#6fa85a', '#7fb566'], bird: '#4a4f5a', lakes: [], fields: [], fieldCount: 0,
    trees: [[7, (k) => k.fir(0, 0, 1.4, 0)], [2, (k) => k.tree(0, 0, 1.3, 0)]], treeCount: 700, avenue: 0, farm: null
  }
};
/* only so that the exporter can plan the plots that tools/plots.py then fills with houses */
const GASTEIN_STATION = { wall: '#fbf3e2', trim: '#96613a', roof: (k, x, z, w, d, y, c) => k.hip(x, y, z, w + 0.8, 1.3, d + 0.8, c) };

CITIES.splice(2, 0, (() => {
  const L = GASTEIN_SITES, projects = makeProjects({ gelato: ['Pretzel stands', 'Warm pretzels by every queue.'], lights: ['Fairy lights and cafes', 'Hot chocolate under warm lights.'], vespa: ['Scooter hire', 'Scooters hum up the mountain roads.'], boats: ['River rafting', 'Rafts ride the river through town.'], balloon: null });
  const up = (l, n, gems) => ({ text: `Raise ${l.the} to level ${n}`, gems, at: (g) => [g.lv(l.id), n] }), open = (l, gems) => ({ text: `Open ${l.the}`, gems, at: (g) => [g.lv(l.id) ? 1 : 0, 1] }), [a] = L, inn = (n, gems) => ({ text: n === 1 ? 'Open Haus Hirt' : `Give Haus Hirt ${n} stars`, gems, inn: n, at: () => [0, n] }),      /* the hotel of the town, no sight: scripts/game/hotel.gd */
    [c, t, h] = ['ski', 'stollen', 'steg'].map((id) => L.find((l) => l.id === id)), stars = (n, gems) => ({ text: `Give the Gastein Waterfall ${n} ${n === 1 ? 'star' : 'stars'}`, gems, fall: n, at: () => [0, n] });
  const goals = [up(a, 10, 5), inn(1, 5), { text: `Build: ${projects[0].name}`, gems: 5, at: (g) => [g.s.projects.gelato ? 1 : 0, 1] }, { text: 'Hire a tour guide', gems: 5, at: (g) => [Object.keys(g.s.guides).length, 1] }, up(a, 25, 8), stars(1, 8), { text: 'Greet Empress Sisi', gems: 8, at: (g) => [g.s.vips, 1] }, inn(3, 8), { text: 'Finish 4 city projects', gems: 15, at: (g) => [Object.keys(g.s.projects).length, 4] }, open(c, 15), up(a, 100, 15), inn(5, 20), up(c, 50, 25), { text: 'Make 3 attractions Imperial', gems: 40, at: (g) => [LANDMARKS.filter((l) => g.lv(l.id) >= 100).length, 3] }, stars(5, 60), open(t, 8), up(t, 25, 12), open(h, 25), up(t, 100, 25), up(h, 50, 40), up(h, 100, 60)];
  return {
    id: 'gastein', light: GASTEIN_LIGHT, name: 'Bad Gastein', country: 'Austria', lat: 47.1, lon: 13.1, stars: 12, hero: 'hirt', tagline: 'Waxing the skis', text: 'Warm springs and a waterfall under snowy peaks.', stages: ['Forgotten', 'Repaired', 'Restored', 'Grand', 'Imperial'], landmarks: L, projects, quests: goals, plan: gasteinPlan, theme: GASTEIN_THEME,
    traffic: { cinque: 5, berlina: 5, taxi: 3, van: 2, ape: 1, vespa: 3, bus: 1 },
    guideLines: ['This way, please!', 'Follow the flag!', 'Mind the ice!', 'Hot chocolate after this.', 'Any questions?', 'Breathe in that air!', 'Watch your step!'], touristLines: ['Servus!', 'Wow!', 'Selfie time!', 'My feet...', 'So fresh up here!', 'Strudel next?', 'What a view!', 'Photo, please?'],
    vip: { name: 'Empress Sisi', cap: 'Empress Sisi', from: ['gateN', 'gateN', 'gateN'], to: ['gateN'], mid: ['gN', 'falls', 'bE2'],
      model(k) {
        k.cyl(0, -0.44, 0, 0.24, 0.58, 0.72, 9, '#ffffff'); k.cyl(0, -0.44, 0, 0.56, 0.6, 0.12, 9, '#f2dfe8'); k.box(0, 0.22, 0, 0.42, 0.34, 0.3, '#ffffff'); for (const d of [-1, 1]) k.ball(d * 0.26, 0.44, 0, 0.15, '#f7e6ee', { detail: 0 });
        k.ball(0, 0.74, -0.14, 0.27, '#5a3524', { sy: 1.1 }); k.ball(0, 0.42, -0.2, 0.17, '#5a3524', { detail: 0, sy: 1.8 }); for (let i = 0; i < 5; i++) { const a = -1.1 + i * 0.55; k.ball(Math.sin(a) * 0.27, 0.92 + Math.cos(a) * 0.07, -0.06, 0.055, C.gold, { detail: 0 }); }
      } }
  };
})());
