/* Pudong Airport. It always stands on the same ground, 35 m long; what changes with its stars is how it is built: from a plain hall of concrete to a shell of
   glass and light. In front of it the kerb where taxis and buses stop (the bays are those of Airport Road, see shanghai.js), under a roof, with the way to the
   door kept free. s = 0..5 stars; front to -z, the door at z = -3.7 */
const SHA = { W: 35, H: 3.5, door: 2.3, steel: '#aab4be', dark: '#2b3444', white: '#eef2f6', led: '#28d8ff', blue: '#1f5fc0' };
const SHA_GLASS = ['#6f97b8', '#83aecb', '#5f8cb0', '#5f93bd', '#4f8fc4', '#3f86c8'];
/* How high the roof lies at u = -1..1 along the hall, for each look */
const SHA_BOW = [() => 0, (u) => 0.12 * u * u, (u) => 0.22 - 0.22 * Math.cos(u * Math.PI * 4), (u) => 0.75 * u * u, (u) => 0.5 - 0.5 * Math.cos(u * Math.PI * 5), (u) => 2.1 * Math.exp(-u * u * 5) + 0.35 * u * u * u * u];

/* The roof as a cloth over the hall: line = [z, y] from the front to the back; light(x, y, z) is told every point of its front edge */
function shaRoof(k, s, w, line, a, b, rim, n, glass = () => false) {
  airRoof(k, w, line, a, b, rim, n, SHA_BOW[s], glass);
  /* seen from the street: what is over the pavement has an underside too */
  const [f, g] = line, bow = SHA_BOW[s]; for (let i = 0; i < n; i++) { const u = i / n * 2 - 1, v = (i + 1) / n * 2 - 1, x = u * w / 2, q = v * w / 2; k.quad([x, g[1] + bow(u) - 0.1, g[0]], [q, g[1] + bow(v) - 0.1, g[0]], [q, f[1] + bow(v) - 0.1, f[0]], [x, f[1] + bow(u) - 0.1, f[0]], '#d5dde4'); }
  /* glass between the top of the walls and the roof, wherever it swings up */
  const at0 = (z) => { for (let j = 0; j + 1 < line.length; j++) if (z >= line[j][0] && z <= line[j + 1][0]) return line[j][1] + (line[j + 1][1] - line[j][1]) * (z - line[j][0]) / (line[j + 1][0] - line[j][0]); return null; }, m = Math.round(SHA.W / 0.9);
  if (s > 1) for (const d of [-3.72, 3.72]) { const y = at0(d); if (y !== null) k.lit(dusk(0.02, 0.5), () => { for (let i = 0; i < m; i++) { const p = -SHA.W / 2 + i * SHA.W / m + 0.03, q = p + SHA.W / m - 0.06, v = [[p, SHA.H - 0.1, d], [q, SHA.H - 0.1, d], [q, y - 0.08 + bow(q / w * 2), d], [p, y - 0.08 + bow(p / w * 2), d]]; if (d < 0) v.reverse(); k.quad(...v, i % 2 ? '#7fb2cf' : '#93c2da'); } }); }
  if (s < 2) return; const [z, y] = line[0], at = (i) => { const u = i / n * 2 - 1; return [u * w / 2, y + SHA_BOW[s](u) - 0.13, z - 0.08]; };
  SHINE(k, s < 4 ? 1 : 1.5, () => { for (let i = 0; i < n; i++) k.beam(at(i), at(i + 1), 0.07, s === 2 ? '#ffe0a8' : SHA.led); });
}
function shaHall(k, s) {
  const { W, H } = SHA, n = [14, 18, 22, 22, 26, 26][s], pane = SHA_GLASS[s], low = s ? 0.4 : 1.1, high = H - (s ? 0.25 : 1.1);
  k.box(0, 0.1, 0, W, H, 7.3, s ? '#3a4556' : '#c2c6cc'); k.box(0, 0.1, 0, W + 0.12, 0.34, 7.44, s ? '#8f98a4' : '#9aa0a8');
  for (const z of [-3.68, 3.68]) for (let i = 0; i < n; i++) { const u = W / n, x = -W / 2 + (i + 0.5) * u; if (z < 0 && Math.abs(x) < 2 + u / 2) continue;
    k.lit(dusk(0.02, 0.35), () => k.box(x, low, z, u - (s ? 0.1 : 0.5), high - low, 0.12, (i + (s > 3 ? Math.floor(i / 2) : 0)) % 2 ? pane : blend(pane, '#ffffff', 0.14)));
    if (s) { k.box(x - u / 2, 0.4, z * 1.02, 0.08, H - 0.5, s > 2 ? 0.34 : 0.2, s > 3 ? '#dfe7ef' : SHA.steel); if (s > 1) k.box(x, low + (high - low) * 0.56, z * 1.012, u, 0.07, 0.1, SHA.steel); } }
  for (const e of [-1, 1]) for (let i = 0; i < 4; i++) k.lit(dusk(0.02, 0.35), () => k.box(e * W / 2, low, -2.7 + i * 1.8, 0.12, high - low, s ? 1.66 : 1.1, i % 2 ? pane : blend(pane, '#ffffff', 0.14)));
  /* seen through the glass: counters and the lights of the ceiling */
  if (s > 2) SHINE(k, 1, () => { for (let i = 0; i < 9; i++) if (i !== 4) k.box(-14 + i * 3.5, 1.72, -3.77, 1.5, 0.05, 0.02, '#fff0cf'); });
  if (s > 3) for (const e of [-1, 1]) for (const x of [6.4, 12.2]) { k.box(e * x, 0.62, -3.86, 4.1, 1.72, 0.1, '#1a2333'); SHINE(k, 0.96, () => k.pane(PANE.screen, [e * x, 1.48, -3.94], [-1.95, 0, 0], [0, 0.78, 0], ['#19b4d8', '#ff5fb0', '#ffb01f', '#4f7dff'][(x > 10 ? 2 : 0) + (e > 0 ? 1 : 0)])); }
  /* doors: the great one in the middle, where the guests come out, and two more for those who leave */
  const frame = s > 2 ? SHA.white : SHA.steel; airDoor(k, frame); for (const x of [-9.3, 9.3]) { k.lit(-0.9, () => k.box(x, 0.12, -3.72, 1.7, 1.66, 0.2, '#ffe9bd')); k.box(x, 0.12, -3.78, 1, 1.5, 0.12, '#3f4757'); for (const e of [-0.72, 0.72]) k.box(x + e, 0.12, -3.86, 0.4, 1.5, 0.05, '#a9d3e0'); k.box(x, 1.78, -3.82, 1.9, 0.12, 0.3, frame); }
}
/* What is on top, one look for each star */
const SHA_TOP = [
  (k, w, H) => { shaRoof(k, 0, w - 1.6, [[-4.3, H + 0.3], [4.3, H + 0.3]], '#b8bec6', '#aeb5be', '#8f98a4', 10); for (const [x, z] of [[-12, 0.6], [-6.5, -1], [5.5, 1], [11.5, -0.6]]) { k.box(x, H + 0.3, z, 2, 0.7, 1.5, '#c9ced4'); k.cyl(x, H + 1, z, 0.5, 0.5, 0.1, 10, SHA.dark); } },
  (k, w, H) => { shaRoof(k, 1, w, [[-5.7, H + 0.85], [-3.6, H + 0.35], [4.9, H + 0.35]], '#e2e7ec', '#d2d9e0', '#c8282a', 14); for (const x of [-12, -6, 6, 12]) k.box(x, H + 0.4, 1.2, 3, 0.34, 2, '#8fb4cc'); },
  (k, w, H) => { shaRoof(k, 2, w, [[-6, H + 1.05], [-4, H + 0.6], [-1, H + 0.55], [2.4, H + 0.55], [5.4, H + 0.9]], '#f2f5f8', '#dfe6ec', SHA.white, 24, (i, j) => i % 6 === 2 && j > 0 && j < 3); for (let i = 0; i < 9; i++) if (i !== 4) { const x = -16 + i * 4; k.beam([x, 0.1, -4.5], [x, H + 0.95, -5.6], 0.13, SHA.white); } },
  (k, w, H) => { const bow = SHA_BOW[3], n = 8; shaRoof(k, 3, w, [[-6.3, H + 1.7], [-4.6, H + 0.95], [-2.6, H + 0.5], [-0.4, H + 0.4]], '#f4f7fa', '#d9e2ea', SHA.white, 22); shaRoof(k, 3, w, [[-0.6, H + 1.35], [1.2, H + 0.85], [3.2, H + 0.75], [5.6, H + 1.35]], '#e6edf3', '#c6d3df', SHA.white, 22);
    for (let i = 0; i <= n; i++) { const x = -17 + 34 * i / n, u = bow(x / w * 2), top = H + 3 + u; k.beam([x, H, -0.5], [x, top, -0.5], 0.16, C.white); k.beam([x, top - 0.1, -0.5], [x, H + 1.35 + u, -5.6], 0.06, C.white); k.beam([x, top - 0.1, -0.5], [x, H + 1.15 + u, 4.9], 0.06, C.white); SHINE(k, 1.6, () => k.ball(x, top + 0.08, -0.5, 0.11, SHA.led, { detail: 0 })); if (Math.abs(x) > 1.8) k.beam([x, 0.1, -4.6], [x, H + 1.35 + u, -5.7], 0.14, C.white); } },
  (k, w, H) => { const bow = SHA_BOW[4], n = 40; shaRoof(k, 4, w, [[-6.4, H + 1.2], [-4.6, H + 0.75], [-1.6, H + 0.6], [1.6, H + 0.6], [5.6, H + 1.1]], '#f6f9fb', '#e4ebf1', SHA.white, n, (i, j) => i % 8 > 2 && i % 8 < 5 && j > 0);
    for (let i = 0; i < 6; i++) { const x = -w / 2 + w * i / 5, y = H + 1.05 + bow(i / 5 * 2 - 1); for (const e of [-1, 1]) if (Math.abs(x + e * 1.6) < w / 2 - 0.4 && Math.abs(x) > 2) k.beam([x, 0.1, -4.5], [x + e * 1.6, y + 0.16, -5.7], 0.13, C.white); }
    for (let i = 0; i < 5; i++) { const x = -w / 2 + w * (i + 0.5) / 5, y = H + 1.68; if (i === 2) continue; for (const e of [-0.62, 0.62]) k.box(x + e, y, 0.2, 1.1, 0.05, 2.6, '#1f3a5f', { rx: 0.02 }); } },
  (k, w, H) => { const bow = SHA_BOW[5], n = 44, line = [[-6.6, H + 1.5], [-5.2, H + 1.15], [-2.4, H + 1.35], [0.4, H + 1.3], [3, H + 0.95], [5.8, H + 0.6]]; shaRoof(k, 5, w, line, '#f7fafc', '#e6edf3', '#f4f7fa', n, (i, j) => j > 0 && j < 4 && Math.abs(i - (n - 1) / 2) < 15 - j * 2 && i % 3 !== 0);
    /* lines of light over the shell, from the front edge to the apron */
    for (let i = 2; i <= n - 2; i += 4) { const u = i / n * 2 - 1, x = u * w / 2; SHINE(k, 1.3 + (i % 8) * 0.02, () => { for (let j = 0; j + 1 < line.length; j++) k.beam([x, line[j][1] + bow(u) + 0.05, line[j][0]], [x, line[j + 1][1] + bow(u) + 0.05, line[j + 1][0]], 0.06, i % 8 === 2 ? SHA.led : '#8a7bff'); }); }
    for (const x of [-15.4, -11, -6.8, 6.8, 11, 15.4]) { const y = H + 1.3 + bow(x / w * 2); for (const e of [-1, 0, 1]) k.beam([x, 0.1, -4.5], [x + e * 1.4, y, -5.8 + Math.abs(e) * 0.3], 0.11, C.white); }
    /* over the door a ring of light with the globe in it */
    const y = H + 1.5 + bow(0) + 1.75; for (const e of [-1, 1]) k.beam([e * 0.9, y - 1.9, -4.4], [e * 1.0, y - 0.7, -4.4], 0.1, SHA.steel); SHINE(k, 1.6, () => k.torus(0, y, -4.4, 1.32, 0.07, 28, SHA.led)); SHINE(k, 1.1, () => k.ball(0, y, -4.4, 0.72, '#3f9ad8', { detail: 1 })); SHINE(k, 1.5, () => k.torus(0, y, -4.4, 0.98, 0.03, 24, '#ffffff', { rx: 1.25 })); k.mark(0, y, -4.6, '#59d8ff', 1.6);
    /* two decks for flying taxis */
    for (const e of [-1, 1]) { const x = e * 12.6, q = H + 1.62 + bow(x / w * 2); k.cyl(x, q - 0.7, 1, 0.5, 0.9, 0.7, 10, SHA.steel); k.cyl(x, q, 1, 1.6, 1.5, 0.12, 18, '#3a4556'); SHINE(k, 1.4, () => k.torus(x, q + 0.13, 1, 1.42, 0.04, 22, SHA.led, { rx: Math.PI / 2 })); if (e > 0) k.at(x, q + 0.14, 1, 0.5, () => { k.ball(0, 0.36, 0, 0.42, '#f4f7fa', { sy: 0.62, sz: 1.5 }); k.lit(-0.6, () => k.ball(0, 0.42, 0.3, 0.33, '#4f8fc4', { sy: 0.62 })); for (const a of [-1, 1]) for (const b of [-1, 1]) { k.beam([a * 0.2, 0.5, b * 0.2], [a * 0.72, 0.62, b * 0.62], 0.06, SHA.steel); k.cyl(a * 0.72, 0.64, b * 0.62, 0.34, 0.34, 0.03, 10, '#c9d3dc'); } for (const a of [-0.2, 0.2]) k.box(a, 0, 0, 0.05, 0.05, 0.9, SHA.dark); }); } }];
/* The tower: concrete first, then white with bands, at last a stem of light with a ring round its head */
function shaTower(k, s) {
  if (s < 4) return airTower(k, SHA.W, s, { foot: 1.2 - s * 0.05, neck: 0.75 - s * 0.05, wall: s ? '#eef2f5' : '#c2c6cc', bands: s > 1 ? '#19b4d8' : null, top: s > 2 ? SHA.white : '#8f98a4', seg: 12 });
  const x = -SHA.W / 2 - 4, z = 0.5, h = s === 4 ? 9.4 : 10.4; k.cyl(x, 0, z, 0.52, 1.25, h * 0.45, 14, '#eef2f5'); k.cyl(x, h * 0.45, z, 0.95, 0.52, h * 0.55, 14, '#f6f9fb'); k.cyl(x, h, z, 2.05, 0.95, 0.8, 16, SHA.white); k.lit(-1.5, () => k.cyl(x, h + 0.8, z, 1.75, 1.95, 1, 16, '#7fd0ea')); k.cyl(x, h + 1.8, z, 0.7, 2.1, 0.45, 16, SHA.white); mast(k, x, h + 2.2, z, 1.6);
  const n = 26; SHINE(k, 1.5, () => { for (const o of s === 4 ? [0] : [0, Math.PI]) for (let i = 0; i < n; i++) { const p = (t) => { const f = t / n, r = f < 0.45 ? 1.25 - f / 0.45 * 0.73 : 0.52 + (f - 0.45) / 0.55 * 0.43, a = f * 7 + o; return [x + Math.cos(a) * (r + 0.05), f * h, z + Math.sin(a) * (r + 0.05)]; }; k.beam(p(i), p(i + 1), 0.07, o ? '#8a7bff' : SHA.led); } });
  if (s === 5) { SHINE(k, 1.6, () => k.torus(x, h + 0.5, z, 2.7, 0.08, 30, SHA.led, { rx: Math.PI / 2 })); for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + 0.4; k.beam([x + Math.cos(a) * 1.7, h + 0.45, z + Math.sin(a) * 1.7], [x + Math.cos(a) * 2.7, h + 0.5, z + Math.sin(a) * 2.7], 0.08, SHA.steel); } }
}
/* A sign that hangs under the roof of the kerb: a picture and the words; dir: -1 and 1 an arrow, 0 none */
function shaSign(k, x, w, c, what, s) {
  k.at(x, 2.02, -7.05, 0, () => { for (const e of [-1, 1]) k.box(e * w * 0.36, 0.5, 0, 0.04, 0.24, 0.04, SHA.dark); k.box(0, 0, 0, w, 0.52, 0.12, c);
    neon(k, w * 0.16, 0.26, -0.075, w * 0.6, 0.42, '#ffffff', Math.PI, 1.2);
    k.at(-w * 0.34, 0.26, -0.08, 0, () => SHINE(k, 1.2, () => { const W = '#ffffff';
      if (what === 'plane') { k.beam([-0.17, -0.12, 0], [0.17, 0.14, 0], 0.07, W); k.beam([-0.02, 0.17, 0], [0.04, -0.17, 0], 0.05, W); k.beam([-0.17, 0, 0], [-0.1, -0.15, 0], 0.04, W); }
      else if (what === 'taxi') { k.box(0, -0.12, 0, 0.38, 0.13, 0.02, W); k.box(0, 0.01, 0, 0.22, 0.12, 0.02, W); }
      else { k.box(0, -0.13, 0, 0.36, 0.3, 0.02, W); k.box(0, 0.0, -0.012, 0.3, 0.1, 0.01, c); } })); });
}
/* The kerb: bollards, a roof on slim posts, signs, trolleys, luggage, rails where one queues for a taxi, green in long boxes. All between z = -7.3 and -4.4 */
function shaKerb(k, s) {
  const { W } = SHA, L = [9, 17, 23, 29, 33, 33][s], h = 2.75, m = Math.round(L / 4.6), u = L / m, glass = s > 2;
  for (let i = 0; i <= 26; i++) { const x = -16.9 + i * 1.3; if (Math.abs(x) < SHA.door - 0.6) continue; k.cyl(x, 0.1, -7.3, 0.075, 0.09, 0.62, 8, SHA.steel); if (s > 1) SHINE(k, 1.2, () => k.cyl(x, 0.6, -7.3, 0.082, 0.082, 0.07, 8, s > 3 ? SHA.led : '#ffd98a')); else k.cyl(x, 0.58, -7.3, 0.082, 0.082, 0.08, 8, '#f4c430'); }
  for (let i = 0; i <= m; i++) { const x = -L / 2 + i * u, q = Math.abs(x) < 1.7 ? Math.sign(x || 1) * 1.9 : x; k.cyl(q, 0.1, -6.35, 0.06, 0.09, h, 8, s > 2 ? SHA.white : SHA.steel); k.beam([q, h - 0.45, -6.35], [q, h + 0.02, -7.3], 0.05, SHA.steel); k.beam([q, h - 0.45, -6.35], [q, h + 0.1, -5.5], 0.05, SHA.steel); }
  const n = Math.round(L / 1.15), v = L / n; for (let i = 0; i < n; i++) { const x = -L / 2 + (i + 0.5) * v; if (glass) k.box(x, h + 0.08, -6.3, v - 0.07, 0.05, 2.35, i % 3 ? '#b9dbe8' : '#d3e9f0', { rx: 0.04 }); else k.box(x, h + 0.08, -6.3, v, 0.1, 2.35, i % 2 ? '#dfe4e9' : '#d2d9e0', { rx: 0.04 }); }
  k.box(0, h + 0.02, -7.46, L, 0.2, 0.08, s > 2 ? SHA.white : '#c8282a'); SHINE(k, 1.4, () => { k.box(0, h + 0.0, -7.51, L - 0.2, 0.05, 0.03, s > 2 ? SHA.led : '#ffe0a8'); k.box(0, h + 0.02, -6.1, L - 0.8, 0.04, 0.1, '#fff0cf'); }); for (let x = -L / 2 + 1.6; x < L / 2; x += 3.4) k.mark(x, h - 0.1, -6.2, '#ffe6bd', 1.1, 2.8);
  shaSign(k, s ? -5.4 : -2.9, 2.5, SHA.blue, 'plane', s); if (s) { shaSign(k, 5.4, 2.5, '#d8a21f', 'taxi', s); } if (s > 2) { shaSign(k, -11.4, 2.3, SHA.blue, 'plane', s); shaSign(k, 11.4, 2.3, '#1f8f5a', 'bus', s); }
  /* the queue for the taxis, to the right of the door */
  for (const z of [-6.55, -5.75]) { for (let i = 0; i < 5; i++) { k.cyl(4.2 + i * 1.05, 0.1, z, 0.03, 0.05, 0.62, 6, SHA.steel); k.cyl(4.2 + i * 1.05, 0.1, z, 0.13, 0.13, 0.03, 8, SHA.dark); } k.box(6.3, 0.62, z, 4.2, 0.07, 0.03, s > 2 ? SHA.led : '#c8282a'); }
  /* trolleys in a row, suitcases of those who wait, benches and green against the glass */
  for (let i = 0; i < 5; i++) k.at(-3.6 - i * 0.24, 0.1, -4.6, 0, () => { k.box(0, 0.14, 0, 0.2, 0.05, 0.62, SHA.steel); k.beam([0, 0.16, -0.28], [0, 0.72, -0.36], 0.05, SHA.steel); k.box(0, 0.7, -0.36, 0.2, 0.06, 0.06, '#c8282a'); });
  const bag = (x, z, c, q = 1) => { k.box(x, 0.16, z, 0.26 * q, 0.42 * q, 0.17, c); k.box(x, 0.16 + 0.42 * q, z, 0.14, 0.16, 0.03, SHA.steel); for (const e of [-0.08, 0.08]) k.box(x + e, 0.1, z, 0.04, 0.06, 0.12, SHA.dark); };
  for (const [x, z, c, q] of [[-7.2, -5.0, '#d8433a', 1], [-6.85, -5.1, '#2f8fae', 0.8], [-13.4, -5.0, '#ffb01f', 1], [7.6, -4.9, '#3a4a5a', 1.1], [12.9, -5, '#8a5ac0', 0.9], [13.25, -5.05, '#2f9e7c', 1]]) bag(x, z, c, q);
  for (const x of [-15, -11.6, -7.9, 11.6, 15]) { k.bench(x, -4.5, Math.PI, 0.1); }
  for (const x of [-13.3, -5.8, 5, 13.3]) { k.box(x, 0.1, -4.35, 1.5, 0.42, 0.55, s > 2 ? SHA.white : '#8f98a4'); k.wave(0.015, () => { for (const [a, r] of [[-0.45, 0.3], [0, 0.36], [0.46, 0.29]]) k.ball(x + a, 0.66, -4.35, r, a ? '#3b7a48' : '#2f6b3f', { detail: 0, sy: 0.9 }); }); }
  /* where to go: a post with a map, from three stars on a screen of its own */
  for (const x of s > 2 ? [-3.1, 9.3 + 2.1] : [-3.1]) { k.box(x, 0.1, -5.5, 0.72, 1.75, 0.16, SHA.dark); if (s > 2) SHINE(k, 0.96, () => k.pane(PANE.screen, [x, 1.06, -5.59], [-0.3, 0, 0], [0, 0.72, 0], SHA.led)); else k.box(x, 0.5, -5.59, 0.6, 1.2, 0.02, '#dfe8f0'); }
  for (const e of [-1, 1]) { const x = e * 17.3; k.cyl(x, 0.1, -6.9, 0.05, 0.1, 5.2, 8, SHA.steel); k.beam([x, 5.1, -6.9], [x, 5.3, -8.1], 0.07, SHA.steel); k.lit(-2.2, () => k.box(x, 5.18, -8.2, 0.26, 0.07, 0.7, '#fff0cf')); k.mark(x, 5, -8.2, '#ffd592', 1.1, 3.4); }
}
function shAirport(k, s) { shaHall(k, s); SHA_TOP[s](k, SHA.W + 2.4, SHA.H); shaTower(k, s); shaKerb(k, s); }
