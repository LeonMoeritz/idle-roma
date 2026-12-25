/* City services: fire brigade, police, hospital and street cleaning. Each has a station in every city and one
   vehicle. From time to time something happens in town; the right vehicle drives there, sorts it out and comes home. */

const STATION = { w: 8.4, d: 6.4, door: -2.2, off: 4 };   // size of the plot, middle of the garage door, distance of the front from the middle of the street
const SERVICE_LOOK = {
  fire: { main: '#d8372f', dark: '#a8242a', len: 4.1, glow: '#ff7a5c' }, police: { main: '#2f62c9', dark: '#20468f', len: 2.9, glow: '#6f9dff' },
  medic: { main: '#e0343c', dark: '#b3222f', len: 3.4, glow: '#ffd9d2' }, clean: { main: '#35a05a', dark: '#277a44', len: 3.9, glow: '#7fe39a' }
};

/* ---------- where the stations stand: at a straight piece of street, garage towards the camera, well apart ---------- */
function placeStations(free, markBox, veils, zebras) {
  const list = [], out = [], W = STATION.w, D = STATION.d;
  for (const e of Streets.edges) { if (e.stub || e.alley || e.main) continue;
    if (e.outer || e.ring || e.bridge || (e.a + e.b).includes('gate')) continue; const n = e.pts.length;   // a street out of town is a dead end for them
    for (let i = 8; i < n - 8; i++) for (const s of [1, -1]) {
      const p = e.pts[i], o = s * (STATION.off + D / 2), x = p[0] + p[2] * o, z = p[1] + p[3] * o, ry = Math.atan2(-p[2] * s, -p[3] * s); if (!free(x, z, W + 0.2, D, ry) || veils(x, z, 7)) continue;
      const g = [x + Math.cos(ry) * STATION.door, z - Math.sin(ry) * STATION.door]; if (zebras.some((q) => Math.hypot(q[0] - g[0], q[1] - g[1]) < 7)) continue;
      const bend = Math.abs(p[2] * e.pts[i + 4][3] - p[3] * e.pts[i + 4][2]) + Math.abs(p[2] * e.pts[i - 4][3] - p[3] * e.pts[i - 4][2]);
      list.push({ x, z, ry, e, i, s, score: Math.min(0.7, Math.sin(ry) + Math.cos(ry)) * 1.5 - Math.hypot(x - MAP.x, z - MAP.z) / 22 - bend * 2, front: Math.sin(ry) + Math.cos(ry) });
    }
  }
  list.sort((a, b) => b.score - a.score);
  for (const [gap, front] of [[30, 0], [24, 0], [18, 0], [18, -1], [11, -2]]) for (const c of list) { if (out.length >= SERVICES.length) break; if (c.front < front || out.some((q) => Math.hypot(q.x - c.x, q.z - c.z) < gap) || !free(c.x, c.z, W, D, c.ry)) continue; out.push(c); markBox(c.x, c.z, W + 0.8, D + 0.6, c.ry); }
  return out.map((c, i) => Object.assign(c, { id: SERVICES[i].id }));
}

/* ---------- models ---------- */
const STATION_STYLE = {
  gastein: GASTEIN_STATION,
  rome: { wall: '#f6cf94', trim: '#fff0d2', roof: (k, x, z, w, d, y, c, cd) => { k.box(x, y, z, w + 0.5, 0.16, d + 0.5, cd); w >= d ? k.hip(x, y + 0.16, z, w + 0.5, 1.2, d + 0.5, c) : k.at(x, y + 0.16, z, Math.PI / 2, () => k.hip(0, 0, 0, d + 0.5, 1.2, w + 0.5, c)); } },
  paris: { wall: '#f1e3c6', trim: '#fbf4e2', roof: (k, x, z, w, d, y, c, cd) => { k.box(x, y, z, w + 0.36, 0.16, d + 0.36, PA.stoneL); mansard(k, x, y + 0.16, z, w + 0.1, d + 0.1, 1.2, 0.55, c, cd); } },
  berlin: { wall: '#f0cf8c', trim: '#fbf5e6', roof: (k, x, z, w, d, y, c, cd) => { k.box(x, y, z, w + 0.4, 0.16, d + 0.4, cd); w >= d ? k.hip(x, y + 0.16, z, w + 0.4, 1.3, d + 0.4, c) : k.at(x, y + 0.16, z, Math.PI / 2, () => k.hip(0, 0, 0, d + 0.4, 1.3, w + 0.4, c)); } },
  cairo: { wall: '#f4d8a2', trim: '#fff0d0', roof: (k, x, z, w, d, y, c) => { k.box(x, y, z, w + 0.2, 0.2, d + 0.2, EG.stoneD); k.box(x, y + 0.2, z, w - 0.3, 0.06, d - 0.3, c); for (const e of [-1, 1]) { const n = Math.round(w / 0.9), m = Math.round(d / 0.9); for (let i = 0; i < n; i++) k.box(x - w / 2 + (i + 0.5) * w / n, y + 0.2, z + e * (d / 2 - 0.08), 0.5, 0.36, 0.24, EG.stoneL); for (let i = 1; i < m - 1; i++) k.box(x + e * (w / 2 - 0.08), y + 0.2, z - d / 2 + (i + 0.5) * d / m, 0.24, 0.36, 0.5, EG.stoneL); } k.cyl(x, y + 0.2, z, 1.2, 1.2, 0.5, 10, EG.stoneL); k.dome(x, y + 0.7, z, 1.2, 1.25, 10, c); k.ball(x, y + 2, z, 0.13, C.gold, { detail: 0 }); } },
  shanghai: { wall: '#dfe4e9', trim: '#f4f7f9', roof: (k, x, z, w, d, y) => { k.box(x, y, z, w + 0.5, 0.14, d + 0.5, '#f4f7f9'); k.box(x, y + 0.14, z, w - 0.2, 0.1, d - 0.2, '#8b93a2'); SHINE(k, 1.4, () => { for (const e of [-1, 1]) { k.box(x, y + 0.02, z + e * (d / 2 + 0.26), w + 0.5, 0.08, 0.04, '#19e3ff'); k.box(x + e * (w / 2 + 0.26), y + 0.02, z, 0.04, 0.08, d + 0.5, '#19e3ff'); } }); for (const e of [-0.25, 0.2]) k.box(x + w * e, y + 0.24, z - d * 0.15, w * 0.16, 0.3, d * 0.2, '#c6ced8'); } },
  kyoto: { wall: '#fbf6ea', trim: '#8a5a3c', roof: (k, x, z, w, d, y, c, cd) => { const o = { trim: cd, under: KY.wood }; w >= d ? k.jroof(x, y + 0.1, z, w + 1.1, d + 1.1, 1.35, c, o) : k.jroof(x, y + 0.1, z, d + 1.1, w + 1.1, 1.35, c, Object.assign(o, { ry: Math.PI / 2 })); } }
};
/* What hangs over the door: a flame, a star, a cross, a bin. Drawn around 0,0 and facing +z. */
function emblem(k, id, r) {
  const g = { detail: 0 }; k.cyl(0, 0, 0, r, r, 0.14, 14, id === 'medic' ? '#ffffff' : '#fff3d6', { rx: Math.PI / 2 }); k.at(0, 0, 0.16, 0, () => k.lit(0.25, () => {
    if (id === 'fire') { k.ball(0, -r * 0.2, 0, r * 0.46, '#f2512b', g); k.cyl(0, 0, 0, 0, r * 0.4, r * 0.72, 5, '#f2512b'); k.ball(0, -r * 0.28, 0.12, r * 0.26, '#ffd23c', g); }
    if (id === 'police') { for (let i = 0; i < 5; i++) k.at(0, 0, 0, 0, () => k.cyl(0, 0, 0, 0, r * 0.3, r * 0.82, 4, '#2f62c9'), 1, 0, i * Math.PI * 0.4); k.ball(0, 0, 0.08, r * 0.28, C.gold, g); }
    if (id === 'medic') { k.box(0, -r * 0.66, 0, r * 0.44, r * 1.32, 0.12, '#e0343c'); k.box(0, -r * 0.22, 0, r * 1.32, r * 0.44, 0.12, '#e0343c'); }
    if (id === 'clean') { k.box(0, -r * 0.58, 0, r * 0.76, r * 0.86, 0.12, '#35a05a', { taper: 1 }); k.box(0, r * 0.32, 0, r, r * 0.18, 0.16, '#277a44'); k.box(0, r * 0.48, 0, r * 0.34, r * 0.14, 0.14, '#277a44'); for (const x of [-0.2, 0, 0.2]) k.box(x * r, -r * 0.44, 0.07, r * 0.08, r * 0.6, 0.06, '#dff6e2'); }
  }));
}
/* One station, looks 1 to 3. The footprint never changes, so nothing around it has to move. */
function buildStation(k, id, s, city) {
  const L = SERVICE_LOOK[id], T = STATION_STYLE[city], D = 5.8, zf = D / 2, gx = STATION.door, wall = id === 'medic' ? '#fdfaf4' : T.wall, H = s >= 2 ? 5.1 : 3.1, gh = 3, win = (x0, x1, n, y, z) => windows(k, x0, x1, n, y, z, 0.62, 0.86, { frame: T.trim, glass: '#4a6076', night: 1 });
  k.box(0, 0.02, 0.1, 8.5, 0.12, 6.4, '#d9cdb8'); k.box(gx, 0.1, zf + 0.42, 3, 0.06, 1.1, '#8f8a96');
  /* garage: open at the front, so the vehicle can stand in it */
  for (const d of [-1, 1]) k.box(gx + d * 1.68, 0.1, 0, 0.46, gh, D, wall); k.box(gx, 0.1, -zf + 0.2, 3, gh, 0.4, '#6a5a62'); k.box(gx, gh - 0.45, 0, 3, 0.55, D, wall); k.box(gx, 0.1, 0.1, 2.9, 0.05, D - 0.2, '#77727e'); k.box(gx, gh - 0.4, zf + 0.04, 3.82, 0.5, 0.14, L.main);
  for (const d of [-1, 1]) k.box(gx + d * 1.42, 0.1, zf + 0.02, 0.1, gh - 0.5, 0.12, L.dark);
  k.box(gx, gh + 0.1, 0, 3.9, 0.14, D + 0.1, L.main); for (const [a, b, e, f] of [[0, zf - 0.04, 3.98, 0.2], [0, -zf + 0.04, 3.98, 0.2], [1.87, 0, 0.22, D], [-1.87, 0, 0.22, D]]) k.box(gx + a, gh + 0.1, b, e, 0.38, f, T.trim);
  /* offices */
  const ox = 1.95, ow = 4.5; k.box(ox, 0.1, 0, ow, H, D, wall); k.box(ox, 0.1, 0, ow + 0.1, 0.4, D + 0.1, L.dark); k.box(ox + 0.9, 0.1, zf + 0.02, 1.2, 1.95, 0.12, '#5a4a52'); k.box(ox + 0.9, 0.2, zf + 0.06, 0.94, 1.7, 0.1, '#8fc4d8'); k.box(ox + 0.9, 2.1, zf + 0.5, 1.8, 0.14, 1.1, L.main);
  win(ox - 1.5, ox - 0.5, 2, 0.95, zf); k.box(ox, 2.62, 0, ow + 0.14, 0.26, D + 0.14, L.main); k.at(ox, 0, 0, Math.PI / 2, () => win(-1.9, 1.9, 3, 0.95, ow / 2)); k.at(ox, 0, 0, Math.PI, () => win(-1.4, 1.4, 3, 0.95, zf));
  if (s >= 2) { win(ox - 1.5, ox + 1.5, 3, 3.3, zf); k.at(ox, 0, 0, Math.PI / 2, () => win(-1.9, 1.9, 3, 3.3, ow / 2)); k.at(ox, 0, 0, Math.PI, () => win(-1.4, 1.4, 3, 3.3, zf)); }
  const top = H + 0.1, flat = id === 'medic'; if (!flat) T.roof(k, ox, 0, ow, D, top, L.main, L.dark); else { k.box(ox, top, 0, ow + 0.2, 0.16, D + 0.2, '#ffffff'); for (const [a, b, e, f] of [[0, zf, ow + 0.3, 0.24], [0, -zf, ow + 0.3, 0.24], [ow / 2, 0, 0.24, D], [-ow / 2, 0, 0.24, D]]) k.box(ox + a, top + 0.1, b, e, 0.36, f, '#e9eef2'); k.box(ox, top + 0.16, 0, 1, 0.08, 3.4, L.main); k.box(ox, top + 0.16, 0, 3.4, 0.08, 1, L.main); }
  k.box(gx, gh + 0.3, zf + 0.12, 0.2, 0.8, 0.14, L.dark); k.at(gx, gh + 1.45, zf + 0.12, 0, () => emblem(k, id, s >= 2 ? 1.12 : 0.95));
  /* what makes each of them special, more of it with every look */
  if (id === 'fire') {
    if (s >= 2) { k.box(3.3, top, -1.6, 1.7, 2.9 + s * 0.4, 1.7, wall); k.box(3.3, top + 1.9 + s * 0.4, -1.6, 1.9, 0.2, 1.9, L.main); for (const a of [0, Math.PI / 2, Math.PI, -Math.PI / 2]) k.at(3.3, top + 2.1 + s * 0.4, -1.6, a, () => k.box(0, 0, 0.84, 0.8, 0.62, 0.08, '#5a4a52')); T.roof(k, 3.3, -1.6, 1.7, 1.7, top + 2.9 + s * 0.4, L.main, L.dark); }
    k.cyl(4.35, 0.1, 3.05, 0.16, 0.2, 0.62, 7, L.main); k.ball(4.35, 0.78, 3.05, 0.17, L.main, { detail: 0 }); if (s >= 3) for (const d of [-1, 1]) k.flag(gx + d * 1.6, gh + 0.5, zf - 0.3, 2.4, L.main, { stripe: C.gold });
  }
  if (id === 'police') {
    k.cyl(ox + 2.0, 0.1, zf + 0.35, 0.06, 0.09, 2, 6, C.iron); k.lit(0.9, () => k.ball(ox + 2.0, 2.28, zf + 0.35, 0.24, '#6fa8ff'));
    if (s >= 2) { k.cyl(3.4, top + 0.5, -1.8, 0.05, 0.1, 3.4, 5, '#8f99a8'); for (const y of [1.6, 2.4, 3]) k.box(3.4, top + y, -1.8, 1 - y * 0.2, 0.06, 0.06, '#8f99a8'); k.lit(1, () => k.ball(3.4, top + 4, -1.8, 0.13, '#ff5a4a', { detail: 0 })); } if (s >= 3) { k.cyl(gx + 0.5, gh + 0.2, -1.7, 0.07, 0.1, 0.8, 5, '#8f99a8'); k.cyl(gx + 0.5, gh + 0.95, -1.7, 0.85, 0.12, 0.34, 10, '#e9eef4', { rx: 0.7 }); for (const d of [-1, 1]) k.flag(gx + d * 1.6, gh + 0.5, zf - 0.3, 2.4, L.main, { stripe: C.white }); }
  }
  if (id === 'medic') {
    if (s >= 2) k.lit(0.2, () => k.at(ox, top + 0.5, zf - 0.1, 0, () => { k.box(0, 0, 0, 0.6, 2, 0.34, L.main); k.box(0, 0.7, 0, 2, 0.6, 0.34, L.main); })); for (const x of [0.2, 3.9]) k.pot(x, 0.12, zf + 0.5, 0.8, C.pink);
    if (s >= 3) { k.cyl(gx, gh + 1.35, -0.7, 1.75, 1.75, 0.16, 16, '#7d8796'); k.cyl(gx, gh + 1.52, -0.7, 1.5, 1.5, 0.03, 16, '#f7f4ec'); k.cyl(gx, gh + 1.56, -0.7, 1.28, 1.28, 0.02, 16, '#7d8796'); for (const d of [-0.4, 0.4]) k.box(gx + d, gh + 1.6, -0.7, 0.2, 0.03, 1.2, '#ffffff'); k.box(gx, gh + 1.6, -0.7, 0.8, 0.03, 0.2, '#ffffff'); for (const d of [-1, 1]) k.cyl(gx + d * 1.2, gh, -0.7, 0.12, 0.12, 1.4, 6, '#9aa3b0');
      k.at(gx, gh + 1.75, -0.7, 0.7, () => { k.ball(0, 0.62, 0.25, 0.58, '#ffffff', { sz: 1.35 }); k.ball(0, 0.7, 0.72, 0.42, '#4a6076', { detail: 1 }); k.box(0, 0.6, -1.2, 0.2, 0.22, 1.6, L.main); k.box(0, 0.72, -1.95, 0.08, 0.6, 0.3, '#ffffff'); for (const d of [-0.36, 0.36]) k.box(d, 0, 0.1, 0.08, 0.08, 1.5, C.iron); k.cyl(0, 1.15, 0.2, 0.05, 0.05, 0.25, 5, C.iron); for (const a of [0.4, 0.4 + Math.PI / 2]) k.box(0, 1.4, 0.2, 3, 0.04, 0.16, '#5a6472', { ry: a }); }); }
  }
  if (id === 'clean') {
    for (let i = 0; i < 2 + s; i++) { const x = 0.15 + i * 0.82; if (Math.abs(x - ox - 0.9) < 0.9) continue; k.box(x, 0.12, zf + 0.42, 0.56, 0.7, 0.5, ['#35a05a', '#2f7de0', '#ffc629', '#9a6a4a', '#d8372f'][i], { taper: 1.12 }); k.box(x, 0.82, zf + 0.42, 0.68, 0.1, 0.62, '#4a5560'); }
    if (s >= 2) for (let i = 0; i < 3; i++) k.ball(gx - 1.2 + i * 1.2, gh + 0.5, -zf + 0.5, 0.42, i % 2 ? C.leaf : C.grassDark, { detail: 0, sy: 0.75 }); if (s >= 3) { for (let i = 0; i < 3; i++) k.box(gx - 1.1 + i * 1.1, gh + 1.15, -0.6, 0.95, 0.07, 1.9, '#2c4f8f', { rx: 0.42 }); for (const d of [-1, 1]) k.flag(gx + d * 1.6, gh + 0.5, zf - 0.3, 2.4, L.main, { stripe: C.white }); }
  }
}
/* Vehicles point along +z. Their flashing lights are two small extra meshes. */
const TRUCKS = {
  fire(k) { const c = '#e2382f'; k.box(0, 0.36, -0.55, 1.5, 1.15, 2.9, c); k.box(0, 0.36, 1.42, 1.5, 1.25, 1.12, c, { taper: 0.94 }); k.box(0, 1, 1.46, 1.54, 0.46, 0.86, '#3a4a66', { taper: 0.95 }); k.box(0, 0.72, -0.55, 1.54, 0.16, 2.92, '#ffffff'); for (const d of [-0.3, 0.3]) k.box(d, 1.58, -0.6, 0.09, 0.12, 3.1, '#d9dee4'); for (let i = 0; i < 8; i++) k.box(0, 1.6, -2 + i * 0.4, 0.62, 0.07, 0.08, '#d9dee4'); for (const d of [-0.76, 0.76]) for (let i = 0; i < 3; i++) k.box(d, 0.92, -1.5 + i * 0.85, 0.05, 0.5, 0.7, '#aeb6c0'); wheels(k, 0.74, 1.3, 0.36); lights(k, 0.5, 1.98, -2.02); return [1.64, 1.42]; },
  police(k) { const c = '#ffffff'; k.box(0, 0.28, 0, 1.3, 0.46, 2.8, c, { taper: 0.96 }); k.box(0, 0.74, -0.12, 1.16, 0.5, 1.6, c, { taper: 0.78 }); glass(k, 0.77, -0.12, 1.19, 0.33, 1.64, 0.85); for (const d of [-0.64, 0.64]) k.box(d, 0.4, 0, 0.05, 0.2, 2.5, '#2f62c9'); k.box(0, 0.72, 0.98, 1.02, 0.05, 0.6, '#2f62c9'); wheels(k, 0.66, 0.9, 0.28); lights(k, 0.46, 1.38, -1.38); return [1.26, -0.12]; },
  medic(k) { const c = '#ffffff'; k.box(0, 0.3, 0, 1.4, 0.5, 3.3, c); k.box(0, 0.8, -0.38, 1.4, 1.1, 2.5, c, { taper: 0.96 }); k.box(0, 0.8, 1.06, 1.3, 0.14, 0.9, c, { taper: 0.9 }); k.box(0, 1.02, 0.87, 1.16, 0.6, 0.12, '#3a4a66'); for (const d of [-0.7, 0.7]) { k.box(d, 0.62, 0, 0.05, 0.16, 3.2, '#e0343c'); k.box(d, 1.02, -0.7, 0.06, 0.62, 0.2, '#e0343c'); k.box(d, 1.23, -0.7, 0.06, 0.2, 0.62, '#e0343c'); k.box(d, 1.1, 0.5, 0.06, 0.45, 0.55, '#3a4a66'); } wheels(k, 0.7, 1.05, 0.31); lights(k, 0.5, 1.63, -1.66); return [1.92, 0.2]; },
  clean(k) { const c = '#3fb268'; k.box(0, 0.36, 1.32, 1.46, 1.35, 1.06, c, { taper: 0.95 }); k.box(0, 1.02, 1.36, 1.5, 0.5, 0.84, '#3a4a66', { taper: 0.95 }); k.box(0, 0.36, -0.5, 1.4, 0.24, 2.7, '#4a5560'); k.cyl(0, 1.32, -1.75, 0.74, 0.74, 2.5, 10, '#f4efe2', { rx: Math.PI / 2 }); for (const z of [-1.35, -0.5, 0.35]) k.cyl(0, 1.32, z, 0.78, 0.78, 0.1, 10, c, { rx: Math.PI / 2 }); k.box(0, 0.5, -1.86, 1.36, 1.25, 0.4, c); k.box(0, 0.66, -2.08, 1.06, 0.7, 0.08, '#33414a'); wheels(k, 0.72, 1.22, 0.35); lights(k, 0.5, 1.84, -2.06); return [1.74, 1.36]; }
};
function truckMesh(id) {
  const k = new Kit(90); k.ao = false; k.jitter = 0.01; const [y, z] = TRUCKS[id](k), g = k.mesh(), lamp = (d, c) => { const q = new Kit(91); q.ao = false; q.glow = 1.3; q.box(d * 0.3, y, z, 0.44, 0.17, 0.26, c); const m = q.mesh({ cast: false }); g.add(m); return m; };
  const c = id === 'clean' ? ['#ffb52e', '#ffb52e'] : id === 'police' ? ['#3f86ff', '#ff4a3f'] : ['#3f86ff', '#3f86ff']; g.userData.lamps = [lamp(-1, c[0]), lamp(1, c[1])]; return g;
}

/* ---------- stations, vehicles and incidents of the city on screen ---------- */
function buildServices(scene, world, people, traffic, fx) {
  const r = Math.random, pick = (a) => a[Math.floor(r() * a.length)], paths = people.paths, town = Streets.edges.filter((e) => !e.outer && !e.ring && !e.bridge && !e.stub), posts = {}, M = { x: 0, z: 0 };
  /* The lane next to one side of a street: the side with the drivers' right hand. */
  const kerbside = (e, i, s) => { const a = s > 0 ? e.a : e.b, b = s > 0 ? e.b : e.a, p = e.pts[i], l = traffic.lane(a, b); return { a, b, d: traffic.nearest(l, p[0] + p[2] * ROAD.off * s, p[1] + p[3] * ROAD.off * s), len: l.len }; };
  for (const q of world.stations) {
    const { x, z, ry, e, i, s } = q, cos = Math.cos(ry), sin = Math.sin(ry), at = (u, v) => [x + cos * u + sin * v, z - sin * u + cos * v], len = SERVICE_LOOK[q.id].len, door = at(STATION.door, STATION.off - 1), lane = kerbside(e, i, s), l = traffic.lane(lane.a, lane.b);
    const d0 = traffic.nearest(l, ...at(STATION.door, STATION.d / 2 + STATION.off - ROAD.off)), home = at(STATION.door, 0.35), run = 2.9 + len * 0.28, ease = (n) => [Math.max(len / 2 + 0.3, Math.min(l.len - len / 2 - 0.3, d0 + n * run))];
    const mesh = truckMesh(q.id); scene.add(mesh); const c = traffic.addService(q.id, mesh, len / 2);
    posts[q.id] = { q, id: q.id, c, mesh, home, door, face: ry, lane: { a: lane.a, b: lane.b }, out: ease(1)[0], back: ease(-1)[0], run, station: null, s: 0, state: 'home', t: 0, crew: [], n: [sin, cos] };
  }
  const P = Object.values(posts);

  /* ---- places where something can happen: next to a street, off the pavement, within reach of the station ---- */
  const spots = [], houses = [];
  for (const e of town) for (let i = 6; i < e.pts.length - 6; i++) for (const s of [1, -1]) {
    const p = e.pts[i], at = (o) => [p[0] + p[2] * o * s, p[1] + p[3] * o * s], k = kerbside(e, i, s); if (k.d < 4.5 || k.d > k.len - 4.5 || world.zebras.some((q) => Math.hypot(q[0] - p[0], q[1] - p[1]) < 4.5)) continue;
    if (![2.5, 2.9, 3.3, 3.7].every((o) => paths.stand(...at(o)))) continue; const c = at(4.75), v = [p[2] * s, p[3] * s];
    if (world.free(c[0], c[1], 1.5, 1.5, 0) && ![0, 1, 2, 3, 4, 5, 6, 7].some((a) => paths.stand(c[0] + Math.cos(a * 0.785) * 0.62, c[1] + Math.sin(a * 0.785) * 0.62))) spots.push({ x: c[0], z: c[1], kerb: at(2.55), k, v, e, i, s });
  }
  for (const h of world.homes) { const k = kerbside(h.e, h.i, h.s); if (k.d > 4 && k.d < k.len - 4 && !world.zebras.some((q) => Math.hypot(q[0] - h.e.pts[h.i][0], q[1] - h.e.pts[h.i][1]) < 4.5)) houses.push({ x: h.x, z: h.z, h: h.h, roof: h.roof, k, house: true, kerb: [h.x + Math.sin(h.ry) * (h.d / 2 + 1.4), h.z + Math.cos(h.ry) * (h.d / 2 + 1.4)] }); }
  /* a stretch of pavement for the thief to run up and down */
  const beat = (q) => { const out = []; for (const dir of [-1, 1]) { const side = []; for (let j = 1; j < 9; j++) { const p = q.e.pts[q.i + dir * j]; if (!p) break; const x = p[0] + p[2] * 2.95 * q.s, z = p[1] + p[3] * 2.95 * q.s; if (!paths.stand(x, z)) break; side.push([x, 0.12, z]); } out.push(side); } return [...out[0].reverse(), [q.e.pts[q.i][0] + q.e.pts[q.i][2] * 2.95 * q.s, 0.12, q.e.pts[q.i][1] + q.e.pts[q.i][3] * 2.95 * q.s], ...out[1]]; };
  /* the places a station can get to without a long drive, worked out when they are first needed */
  const drive = (a, b) => { const s = traffic.plan(a, b); return s ? s.reduce((t, q) => t + q.len, 0) - a.d - (s.at(-1).len - b.d) : 1e9; }, area = {};
  const reach = (post) => area[post.id] || (area[post.id] = (post.id === 'fire' ? houses : spots).filter((q) => Math.hypot(q.x - post.q.x, q.z - post.q.z) > 13 && (post.id !== 'police' || beat(q).length >= 6))
    .map((q) => ({ q, d: drive({ ...post.lane, d: post.out }, q.k) + 0.6 * drive(q.k, { ...post.lane, d: post.back }) })).filter((c) => c.d < 1e8).sort((a, b) => a.d - b.d).filter((c, i) => i < 8 || c.d < 110).map((c) => c.q));

  /* ---- garbage ---- */
  const bags = [0, 1, 2, 3, 4, 5].map((i) => { const k = new Kit(70 + i); k.ao = false; if (i < 4) { const c = ['#3f4752', '#4b5563', '#39414c', '#566070'][i]; k.ball(0, 0.26, 0, 0.36, c, { detail: 1, sy: 0.85 }); k.cyl(0, 0.5, 0, 0.05, 0.14, 0.2, 5, c); k.box(0, 0.5, 0, 0.16, 0.05, 0.16, '#ffc629'); } else if (i === 4) { k.box(0, 0, 0, 0.6, 0.42, 0.5, '#c79a62', { ry: 0.4 }); k.box(0, 0.42, 0.05, 0.6, 0.04, 0.3, '#b08550', { ry: 0.4, rx: 0.3 }); } else { k.cyl(0, 0.05, 0, 0.1, 0.1, 0.4, 6, '#57b47a', { rx: 1.5 }); k.box(0.3, 0.02, 0.1, 0.3, 0.1, 0.2, '#e8483f', { ry: 0.6 }); k.ball(-0.25, 0.08, 0.2, 0.1, '#f0a92e', { detail: 0 }); } const m = k.mesh(); m.visible = false; scene.add(m); return m; });
  const heap = [[-0.3, -0.2], [0.32, -0.15], [0.02, 0.3], [0.08, -0.05], [-0.5, 0.35], [0.5, 0.42]];

  /* ---- what is going on ---- */
  const now = { job: null, next: 22 + r() * 18, jets: [], flames: [], drive: [] };
  const level = (id) => Game.service(id), look = (id) => view.preview ? [0, 1, 1, 2, 3, 3][view.preview] : Game.serviceLook(id);
  const person = (o) => people.add(Object.assign({ kind: 'crew', state: 'crew', packed: false, hatted: false, size: 1.06, grow: 0, y: 0.12 }, o));
  const CREW = { fire: { shirt: '#d8372f', pants: '#3a3f4a', hatted: true, hatC: '#ffc629' }, police: { shirt: '#2f62c9', pants: '#26324a', hatted: true, hatC: '#2f62c9' }, medic: { shirt: '#ffffff', pants: '#e0343c' }, clean: { shirt: '#ff8f2e', pants: '#2f6f4f', hatted: true, hatC: '#35a05a' } };
  function happen(id, where) {
    const post = posts[id]; if (now.job || !post || post.state !== 'home') return null; const q = where || pick(reach(post));
    if (!q) return null; const j = now.job = { id, q, t: 0, state: 'open', actors: [], power: 1, post };
    if (id === 'medic') { const p = person({ state: 'lying', x: q.x, z: q.z, lie: true, ry: r() * 6 }); if (p) j.actors.push(p); }
    if (id === 'police') { j.beat = beat(q); const a = j.beat[0], p = person({ x: a[0], z: a[2], shirt: '#2a2a33', pants: '#2a2a33', hair: '#2a2a33', skin: '#f3c39b', loot: true, packed: true, packC: '#d9b26a', speed: 4.4 }); if (p) { j.actors.push(p); people.send(p, j.beat.slice(1)); j.dir = 1; } }
    if (id === 'clean') bags.forEach((m, i) => { m.visible = true; m.scale.setScalar(0.01); m.position.set(q.x + heap[i][0], i === 3 ? 0.5 : 0.1, q.z + heap[i][1]); m.rotation.y = i * 1.7; });
    post.state = 'alarm'; post.t = 1.4; return j;
  }
  function finish(j) {
    const gems = Game.solved(j.id); UI.float({ x: j.q.x, z: j.q.z, y: j.q.house ? j.q.h + 0.5 : 1.6 }, '+' + gems, 'big', 'gem'); Sound.play('vip'); fx.burst(j.q.x, j.q.house ? j.q.h + 0.4 : 0.6, j.q.z, 26, [C.gold, '#fff3bd', '#ff8fc0', '#ffffff'], { speed: 4.5, size: 0.2 });
    for (const p of j.actors) if (p.state !== 'gone') p.state = 'gone'; bags.forEach((m) => { m.visible = false; }); now.job = null; now.next = 38 + r() * 42;
  }
  const bez = (A, B, C0, D0, t) => { const m = 1 - t; return [0, 1].map((i) => m * m * m * A[i] + 3 * m * m * t * B[i] + 3 * m * t * t * C0[i] + t * t * t * D0[i]); };
  /* Between garage and lane. Walkers stop in front of the driveway (see api.drive). */
  function driveway(p, t, inward) {
    const l = traffic.lane(p.lane.a, p.lane.b), e = traffic.at(l, inward ? p.back : p.out), u = Math.hypot(e[2], e[3]) || 1, dir = inward ? -1 : 1, E = [e[0], e[1]], N = p.n, far = [p.home[0] + N[0] * 4.4, p.home[1] + N[1] * 4.4], K = [E[0] - e[2] / u * 2.1 * dir, E[1] - e[3] / u * 2.1 * dir], v = inward ? 1 - t : t, a = bez(p.home, far, K, E, v), b = bez(p.home, far, K, E, Math.min(1, v + 0.02)), c = bez(p.home, far, K, E, Math.max(0, v - 0.02));
    p.mesh.position.set(a[0], 0.125, a[1]); let ry = Math.atan2(b[0] - c[0], b[1] - c[1]); if (inward) ry += Math.PI; p.mesh.rotation.y = ry; p.c.x = a[0]; p.c.z = a[1]; p.c.ry = ry;
  }
  const inDrive = (p, x, z, pad = 0) => { const dx = x - p.door[0], dz = z - p.door[1], o = Math.abs(dx * p.n[1] - dz * p.n[0]), f = dx * p.n[0] + dz * p.n[1]; return o < 1.25 + pad && f > -0.5 && f < 3.6; };
  function parkHome(p) { const s = p.mesh; s.position.set(p.home[0], 0.16, p.home[1]); s.rotation.y = p.face; }
  function update(t, dt) {
    now.jets.length = now.flames.length = 0; const j = now.job;
    if (!j) { if ((now.next -= dt) <= 0 && Game.s.seen) { if (!happen(pick(SERVICES).id)) now.next = 5; } }
    else {
      j.t += dt; const q = j.q, p = j.post, work = p.state === 'work' ? Math.min(1, p.t / p.need) : p.state === 'return' || p.state === 'home' ? 1 : 0;
      if (j.id === 'fire') {
        j.power = Math.min(1, j.t / 4) * (1 - smooth(0.25, 1, work)); const f = j.power; if (f > 0.04) { q.roof.forEach(([x, y, z], i) => now.flames.push([x, y - 0.15, z, [3.4, 2.4, 2.7, 2][i] * (0.3 + f * 0.7)])); if ((j.puff = (j.puff || 0) - dt) <= 0) { j.puff = 0.16; fx.burst(q.x, q.h + 1.2, q.z, 1, [f > 0.5 ? '#5a5560' : '#b9b4bd'], { w: 1.4, speed: 2.2, up: 1.5, spread: 0.3, life: 2.2, size: 0.7, g: -0.8, puff: true }); } }
        if (p.state === 'work') { const c = p.c, H = q.h - 1.7, dx = q.x - c.x, dz = q.z - c.z, up = Math.max(1.2, H + 1.6), vy = Math.sqrt(18 * up), u = (vy + Math.sqrt(Math.max(0.1, vy * vy - 18 * H))) / 9; for (const e of [-0.25, 0.25]) now.jets.push([c.x + e, 1.7, c.z, dx / u + e, dz / u - e, up, 22, u * 1.03]); }
      }
      if (j.id === 'police') { const a = j.actors[0]; if (a && p.state !== 'work' && a.leg >= (a.path || []).length) { j.dir *= -1; people.send(a, j.dir > 0 ? j.beat.slice(1) : j.beat.slice(0, -1).reverse()); } if (a && p.state === 'work' && !j.caught) { j.caught = true; people.send(a, []); a.cheer = 0; } }
      if (j.id === 'clean') bags.forEach((m, i) => { const left = p.state === 'work' ? Math.max(0, Math.min(1, (bags.length - i) - work * (bags.length + 0.4))) : Math.min(1, j.t * 2 - i * 0.2); m.scale.setScalar(Math.max(0.01, left * 1.25)); });
    }
    for (const p of P) {
      const id = p.id, s = look(id), c = p.c; if (p.s !== s) { p.s = s; p.station.geometry.dispose(); p.station.geometry = stationGeo(p, s); }
      const busy = p.state !== 'home', f = Math.floor(t * 5) % 2; p.mesh.userData.lamps.forEach((m, i) => { m.visible = busy && p.state !== 'return' && p.state !== 'in' && i === f; });
      c.max = 7.6 * (1 + 0.06 * (level(id) - 1)); p.t += p.state === 'alarm' ? -dt : dt;
      if (p.state === 'alarm' && p.t <= 0 && traffic.claim(c, p.lane.a, p.lane.b, p.out, p.run)) { p.state = 'out'; p.t = 0; p.go = 0; }
      if (p.state === 'out' || p.state === 'in') { if (p.go || (p.state === 'out' || traffic.roomAhead(c, p.run)) && !people.list.some((q) => q.state !== 'gone' && !q.hidden && inDrive(p, q.x, q.z, 0.1))) p.go = p.go || 0.001; if (p.go) p.go = Math.min(1, p.go + dt / 1.5); const k = p.go; driveway(p, p.state === 'out' ? k * k * (3 - 2 * k) : k * k * (3 - 2 * k), p.state === 'in'); if (p.go >= 1) { if (p.state === 'out') { p.state = 'drive'; traffic.send(c, traffic.plan({ ...p.lane, d: p.out }, j.q.k), p.out, j.q.k.d); } else { traffic.free(c); p.state = 'turn'; p.t = 0; } } }
      if (p.state === 'drive' && c.arrived) {
        p.state = 'work'; p.t = 0; p.need = 8.5 * Math.pow(0.93, level(id) - 1); p.crew = []; const q = j.q, k = Math.hypot(q.kerb[0] - c.x, q.kerb[1] - c.z) || 1, from = [c.x + (q.kerb[0] - c.x) / k * 1.25, c.z + (q.kerb[1] - c.z) / k * 1.25];
        const n = id === 'fire' ? 2 : 1; for (let i = 0; i < n; i++) { const w = person(Object.assign({ x: from[0], z: from[1], speed: 2.6 }, CREW[id])); if (!w) continue; const a = j.actors[0], goal = id === 'fire' ? [q.kerb[0] + (i ? 0.8 : -0.8) * (q.kerb[1] - c.z) / k, q.kerb[1] - (i ? 0.8 : -0.8) * (q.kerb[0] - c.x) / k] : id === 'police' && a ? [a.x + (from[0] - a.x) * 0.15, a.z + (from[1] - a.z) * 0.15] : [q.x - q.v[0] * 0.85, q.z - q.v[1] * 0.85]; w.from0 = from; people.send(w, [[goal[0], 0.12, goal[1]]]); w.goal = a ? [a.x, a.z] : [q.x, q.z]; p.crew.push(w); }
      }
      if (p.state === 'work') {
        for (const w of p.crew) if (!w.moving && w.goal && !w.back) w.want = Math.atan2(w.goal[0] - w.x, w.goal[1] - w.z);
        if (p.t > p.need * 0.72 && !p.packing) { p.packing = true; for (const w of p.crew) { w.back = true; people.send(w, [[w.from0[0], 0.12, w.from0[1]]]); } const a = j.actors[0]; if (a && id !== 'fire') { a.lie = false; a.speed = 2.4; people.send(a, [[p.crew[0] ? p.crew[0].from0[0] : a.x, 0.12, p.crew[0] ? p.crew[0].from0[1] : a.z]]); } }
        if (p.t >= p.need && p.crew.concat(id === 'fire' ? [] : j.actors).every((w) => w.state === 'gone' || w.leg >= (w.path || []).length || p.t > p.need + 5)) { p.packing = false; for (const w of p.crew) w.state = 'gone'; finish(j); p.state = 'return'; traffic.send(c, traffic.plan(j.q.k, { ...p.lane, d: p.back }), c.d, p.back); }
      }
      if (p.state === 'return' && c.arrived) { p.state = 'in'; p.go = 0; }
      if (p.state === 'turn') { const k = p.t / 0.5; p.mesh.scale.setScalar(Math.max(0.01, k < 1 ? 1 - k : Math.min(1, k - 1))); if (k >= 1) parkHome(p); if (k >= 2) { p.mesh.scale.setScalar(1); p.state = 'home'; } }
    }
  }
  /* ---- stations ---- */
  function stationGeo(p, s) { const k = new Kit(200 + s); k.inner = -0.05; buildStation(k, p.id, s, CITY.id); return k.geometry(); }
  for (const p of P) { p.s = look(p.id); const m = new THREE.Mesh(stationGeo(p, p.s), MAT); m.castShadow = m.receiveShadow = true; m.position.set(p.q.x, 0, p.q.z); m.rotation.y = p.q.ry; scene.add(m); p.station = m; parkHome(p); }
  return {
    posts, now, update, happen, spots, houses, reach,
    /* Is this point of the pavement in front of a garage that is being used right now? */
    drive: (x, z) => P.some((p) => (p.state === 'out' || p.state === 'in') && inDrive(p, x, z)),
    /* Everybody in the street has been sent away: forget the running incident. */
    reset() { if (now.job) { bags.forEach((m) => { m.visible = false; }); now.job = null; } now.next = 15 + r() * 15; for (const p of P) { traffic.free(p.c); p.state = 'home'; p.packing = false; p.crew = []; p.mesh.scale.setScalar(1); parkHome(p); } }
  };
}
