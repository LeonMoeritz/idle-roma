/* Rome: attractions, street plan, houses and the Tuscan countryside around it. */

/* Windows, doors and shutters round a house. Used by several cities with their own colours. */
function houseSides(k, R, w0, d, fl, o) {
  const fh = o.fh || 1.65, side = (ang, len, dep, front) => k.at(0, 0, 0, ang, () => {
    const n = Math.max(2, Math.round(len / (o.gap || 1.5)));
    for (let f = 0; f < fl; f++) for (let i = 0; i < n; i++) {
      const wx = (i + 0.5) / n * len - len / 2, y = 0.75 + f * fh;
      if (front && !f && i === Math.floor(n / 2)) { k.box(wx, 0.1, dep / 2, 0.8, 1.25, 0.12, o.door || C.woodDark); k.box(wx, 1.45, dep / 2 + 0.3, 1.3, 0.08, 0.7, R() < 0.5 ? o.awning || C.red : C.cream, { rx: 0.35 }); continue; }
      if (o.shutter) k.box(wx, y, dep / 2, 0.86, o.wh || 0.78, 0.1, o.shutter); const ww = o.ww || 0.4, wh = o.wh || 0.78;
      k.lit(R() < 0.16 ? -0.02 : dusk(), () => k.box(wx, y, dep / 2 + 0.03, ww, wh, 0.1, o.glass || C.dark));
      if (o.balcony && f) k.box(wx, y - 0.06, dep / 2 + 0.12, ww + 0.34, 0.26, 0.16, o.balcony);
      else if (f && R() < (o.flowers == null ? 0.22 : o.flowers)) { k.box(wx, y - 0.14, dep / 2 + 0.12, 0.8, 0.16, 0.24, C.terra); k.ball(wx, y + 0.1, dep / 2 + 0.14, 0.2, R() < 0.5 ? C.pink : C.leaf, { detail: 0, sx: 1.7 }); }
    }
  });
  side(0, w0, d, true); side(Math.PI / 2, d, w0); side(Math.PI, w0, d); side(-Math.PI / 2, d, w0);
}
const gateArch = (k, o) => { k.arch(0, 0.05, 0, 8.4, 5, 1.2, 6, 4.1, o.wall, { seg: 8 }); k.box(0, 5, 0, 8.8, 0.3, 1.6, o.trim); for (let i = 0; i < 6; i++) k.box(-3.5 + i * 1.4, 5.3, 0, 0.65, 0.5, 1.2, o.trim); for (const d of [-1, 1]) { k.cyl(d * 5, 0, 0, 1.25, 1.45, 5.4, 8, o.tower); k.cyl(d * 5, 5.4, 0, 1.55, 1.35, 0.3, 8, o.trim); o.roof(k, d * 5); k.flag(d * 5, 6.6, 0, 1.6, o.flag, { w: 0.9, fh: 0.5, stripe: o.stripe }); } };

/* x,z = centre on the map, w,d = plot size, ry = which way the front faces.
   gate = where the queue meets the plot (local), q = direction the queue grows (local),
   road = the road node visitors turn off from, the = the name inside a sentence.
   spot = somewhere to stand, look = what to look at from there. For the walking map: tall = highest floor
   with visitors, glow = colour of the floodlights, hours = when it is open (always, if there are none), climb = highest step they take, door = way in to seats behind a wall, keep = off limits. */
const ROME_SITES = [
  { id: 'trevi', name: 'Trevi Fountain', build: buildTrevi, x: 30, z: -27, w: 16, d: 13, ry: 0.73, gate: [0, 6.5], q: [0, 1], exit: 4.6, road: 'trevi', glow: '#ffe0a6',
    unlock: 0, cost: 8, growth: 1.11, income: 3, time: 3, guide: 2000, guideName: 'Giulia', fact: 'Toss a coin, come back to Rome.',
    spot: (s, r) => { const a = 0.12 + r() * (Math.PI - 0.24), R = s === 1 ? 4.2 : 1; return s === 1 ? [Math.cos(a) * R, 0.14, 0.6 + Math.sin(a) * R] : [Math.cos(a) * 7.3, 0.14, -2.5 + Math.sin(a) * (6.2 + r() * 1.9)]; }, look: [0, -2] },
  { id: 'steps', name: 'Spanish Steps', build: buildSteps, x: 29, z: -58, w: 18, d: 17, ry: 0.1, gate: [0, 8.5], q: [0, 1], exit: 4.4, road: 'steps', glow: '#ffd09a',
    unlock: 600, cost: 220, growth: 1.11, income: 40, time: 5, guide: 3e4, guideName: 'Matteo', fact: '135 steps and nowhere to rush.',
    spot: (s, r) => { if (r() < 0.4) return [(r() - 0.5) * 14, 0.14, 4.6 + r() * 3.2]; const z = 3 - r() * 3.4, w = STEPS_W[s] - 1; return [(r() - 0.5) * w, stepsY(s, z) + 0.14, z]; }, look: [0, 12], tall: 3.8 },
  { id: 'pantheon', name: 'Pantheon', build: buildPantheon, x: -12, z: -19, w: 15, d: 18, ry: 0.12, gate: [0, 9], q: [0, 1], exit: 4.6, road: 'pantheon', glow: '#ffc27a', hours: [9, 19],
    unlock: 2.2e4, cost: 4500, growth: 1.115, income: 480, time: 8, guide: 6e5, guideName: 'Sofia', fact: 'The hole in the roof is a feature.',
    spot: (s, r) => r() < 0.3 && s > 1 ? [(r() - 0.5) * 8, 0.6, 3.4 + r() * 0.9] : [(r() - 0.5) * 12, 0.14, 7 + r() * 1.7], look: [0, 0] },
  { id: 'forum', name: 'Roman Forum', build: buildForum, x: 33, z: 23, w: 21, d: 15, ry: 1.35, gate: [0, 7.5], q: [0, 1], exit: -4.6, road: 'forum', glow: '#ffad62', hours: [9, 19],
    unlock: 4.5e5, cost: 8e4, growth: 1.115, income: 5400, time: 12, guide: 1.2e7, guideName: 'Luca', fact: 'Politics, markets and gossip since 600 BC.',
    spot: (s, r) => r() < 0.7 ? [(r() - 0.5) * 17, 0.14, 5 + r() * 2] : [-0.2 + r() * 1.6, 0.14, -4 + r() * 8], look: [0, -3] },
  { id: 'colosseum', name: 'Colosseum', build: buildColosseum, x: 63.5, z: 31.7, w: 27, d: 24.8, ry: 0.5, gate: [0, 12.4], q: [0, 1], exit: 4.6, road: 'colosseum', glow: '#ff9c48', hours: [9, 21], inRing: true,
    unlock: 9e6, cost: 1.3e6, growth: 1.12, income: 64e3, time: 16, guide: 2.2e8, guideName: 'Marco', fact: 'Fifty thousand seats, no bad view.',
    spot: (s, r) => { if (r() < 0.45 || s < 2) return [(r() - 0.5) * 15, 0.14, 10.3 + r() * 0.8]; const rows = [0, 1, 2, 4, 6, 7][s], j = Math.floor(r() * rows), q = (j + 0.5) / rows, a = Math.PI + r() * Math.PI, A = 5.6 + (11.5 - 5.6) * q, B = 3.9 + (9.3 - 3.9) * q; return [Math.cos(a) * A, 0.5 + (j + 1) / rows * [0, 0.6, 1.5, 3.4, 5.6, 6][s], Math.sin(a) * B]; }, look: [0, 0],
    tall: 6.7, door: [0, 10] },
  { id: 'castel', name: "Castel Sant'Angelo", build: buildCastel, x: -53, z: -45, w: 17, d: 18.4, ry: 0.15, gate: [0, 9.2], q: [0, 1], exit: 4.4, road: 'castel', glow: '#ffbe6e', hours: [9, 20],
    unlock: 1.6e8, cost: 1.8e7, growth: 1.12, income: 78e4, time: 22, guide: 3.5e9, guideName: 'Elena', fact: 'Tomb, fortress, prison, museum.',
    spot: (s, r) => [(r() - 0.5) * 13, 0.14, 7.1 + r() * 1.1], look: [0, 0] },
  { id: 'circus', name: 'Circus Maximus', build: buildCircus, x: 22, z: 57, w: 35.4, d: 17, ry: 0.08, gate: [17.7, 0], q: [1, 0], exit: 4.4, road: 'circus', glow: '#ffb06a', hours: [10, 20],
    unlock: 2.6e9, cost: 2.4e8, growth: 1.125, income: 9.6e6, time: 30, guide: 5e10, guideName: 'Paolo', fact: 'Seven laps. Mind the turning posts.',
    spot: (s, r) => { const back = r() < 0.65, x = (r() - 0.5) * 15.5; if (s < 3) return [x, 0.14, back ? -7.4 : 7.2]; const j = Math.floor(r() * (back ? (s === 3 ? 3 : 4) : 2)); return back ? [x, 0.5 + (s >= 4 ? 0.62 : 0.5) * (j + 1), -6 - 0.56 * (j + 0.5)] : [x, 0.5 + 0.3 * (j + 1), 6 + 0.5 * (j + 0.5)]; }, look: [0, 0],
    tall: 3.2, climb: 0.75, keep: (x, z) => Math.hypot(Math.max(0, Math.abs(x) - CIR.half), z) < CIR.r + 0.38 },
  { id: 'peter', name: "St Peter's Basilica", build: buildPeter, x: -78.5, z: -28, w: 21, d: 27, ry: 0.45, gate: [0, 13.5], q: [0, 1], exit: 4, road: 'peter', glow: '#ffe3b4', hours: [7, 19],
    unlock: 4e10, cost: 3e9, growth: 1.125, income: 1.2e8, time: 40, guide: 7e11, guideName: 'Chiara', fact: 'The dome took 120 years. Yours is quicker.',
    spot: (s, r) => { const a = r() * 6.28, R = 2 + r() * 1.2; return r() < 0.5 ? [Math.cos(a) * R, 0.14, 6 + Math.sin(a) * R] : [(r() - 0.5) * 9, 0.14, 8.6 + r() * 3.8]; }, look: [0, -4] }
];

const ROME_GOALS = [
  { text: 'Raise the Trevi Fountain to level 10', gems: 5, at: (g) => [g.lv('trevi'), 10] },
  { text: 'Open the Spanish Steps', gems: 5, at: (g) => [g.lv('steps') ? 1 : 0, 1] },
  { text: 'Set up gelato carts', gems: 5, at: (g) => [g.s.projects.gelato ? 1 : 0, 1] },
  { text: 'Hire your first tour guide', gems: 5, at: (g) => [Object.keys(g.s.guides).length, 1] },
  { text: 'Raise the Trevi Fountain to level 25', gems: 8, at: (g) => [g.lv('trevi'), 25] },
  { text: 'Open the Pantheon', gems: 8, at: (g) => [g.lv('pantheon') ? 1 : 0, 1] },
  { text: 'Greet a VIP guest', gems: 8, at: (g) => [g.s.vips, 1] },
  { text: 'Raise the Spanish Steps to level 25', gems: 8, at: (g) => [g.lv('steps'), 25] },
  { text: 'Open the Roman Forum', gems: 10, at: (g) => [g.lv('forum') ? 1 : 0, 1] },
  { text: 'Hire 3 tour guides', gems: 10, at: (g) => [Object.keys(g.s.guides).length, 3] },
  { text: 'Open the Colosseum', gems: 15, at: (g) => [g.lv('colosseum') ? 1 : 0, 1] },
  { text: 'Make the Trevi Fountain Imperial (level 100)', gems: 15, at: (g) => [g.lv('trevi'), 100] },
  { text: 'Finish 4 city projects', gems: 15, at: (g) => [Object.keys(g.s.projects).length, 4] },
  { text: 'Raise the Colosseum to level 50', gems: 20, at: (g) => [g.lv('colosseum'), 50] },
  { text: "Open Castel Sant'Angelo", gems: 20, at: (g) => [g.lv('castel') ? 1 : 0, 1] },
  { text: 'Open the Circus Maximus', gems: 25, at: (g) => [g.lv('circus') ? 1 : 0, 1] },
  { text: "Open St Peter's Basilica", gems: 30, at: (g) => [g.lv('peter') ? 1 : 0, 1] },
  { text: 'Make 3 attractions Imperial', gems: 40, at: (g) => [LANDMARKS.filter((l) => g.lv(l.id) >= 100).length, 3] },
  { text: "Make St Peter's Basilica Imperial", gems: 60, at: (g) => [g.lv('peter'), 100] }
];

/* Rome as it lies on the map, much simplified: north is up (-z), east is right (+x). The Tiber runs in an S, with
   the Vatican and Castel Sant'Angelo on the far bank and Trastevere below them. The Corso leads north from Piazza
   Venezia, the Via dei Fori Imperiali past the Forum to the Colosseum, and the Circus Maximus lies south of both.
   Termini station is in the east, the airport in the south-west. */
const ringPoint = (deg, a = 102, b = 74) => { const t = deg * Math.PI / 180, c = Math.cos(t), s = Math.sin(t), e = 2 / 2.8; return [a * Math.sign(c) * Math.abs(c) ** e, b * Math.sign(s) * Math.abs(s) ** e]; };
function romePlan() {
  const river = { x: -27, amp: 14, freq: 0.0593, phase: -11.49, half: 4.6 }, { bridges, end } = riverPoints(river, [-15, 40, 12, -74, 70]), P = { x: 14, z: -2, r: 7 }, A = { x: 64.5, z: 33.5, r: 17.5 };
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), S = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 3.75 * Math.hypot(1, S(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1), V = ringPoint, G = (d) => ringPoint(d, 116, 88);
  return {
    map: { x: 0, z: 0, a: 120, b: 92, p: 2.8 }, river, bridges, piazza: P, rings: [A], boats: [[26, 8, 0.16], [-45, 23, 0.08]], park: [66, -9],
    nodes: {
      gateN: G(-88.4), gateNE: G(-46), gateE: [116, 18], gateSE: G(38), gateS: G(69.9), gateSW: G(156), gateW: [-116, -5], gateNW: G(-128),
      /* Piazza Venezia, then the ring of the Colosseum, both listed in driving order */
      vE: ringAt(P, -10), vN: ringAt(P, -90), vW: ringAt(P, 180), vT: ringAt(P, 115), vS: ringAt(P, 50),
      aNE: ringAt(A, -50), aNW: ringAt(A, 238), forum: ringAt(A, 204), aSW: ringAt(A, 148), aS: ringAt(A, 97), colosseum: ringAt(A, 61.4), aSE: ringAt(A, 34),
      /* bridges: Sant'Angelo, Palatino, Sisto, and one at either end of town */
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1), bW4: end(3, -1), bE4: end(3, 1), bW5: end(4, -1), bE5: end(4, 1),
      rN: V(-88.4), rNc: V(-68), rNE: V(-46), rEn: V(-19), termini: [101.8, -13], rE: [101.7, 14], rSE: V(38), rSc: V(57), rS: V(69.9), rSo: V(118), rSW: V(138), rWs: V(156), rW: [-102, -4], rNW: V(-128),
      corso: [10.5, -43], steps: [30.6, -41.5], pantheon: [-10.2, -1.6], trevi: [39.6, -16.2], veneto: [46, -42], esquilino: [61, -33], merulana: [79, -33], labicana: [87, 8.5],
      ripetta: E(-43), teatro: [9, 14], south: [40.5, 41.4], bocca: [11, 41.4], circus: [47.3, 55], castel: [-49.8, -28], peter: [-70.4, -8.2], borgo: [-60.5, -9.8], trastevere: [-52, 35], airport: [-78, 79.5]
    },
    /* A street is a smooth curve through nodes (names) and bends (points). pave = how far the paving reaches. */
    streets: [
      { name: 'Via del Corso', pave: 12, pts: ['gateN', 'rN', [9.2, -59], 'corso', [12.6, -28], [14, -17], 'vN'] },
      { name: 'Via dei Condotti', pave: 12, pts: ['ripetta', [-3, -44.5], 'corso', [20, -41.4], 'steps', [38, -42.3], 'veneto', [54, -38.6], 'esquilino'] },
      { name: 'Via Nazionale', pave: 11, pts: ['vE', [30, -7.6], 'trevi', [50, -24.6], 'esquilino', [70, -46], 'rNE', 'gateNE'] },
      { name: 'Via Veneto', pave: 12, pts: ['veneto', [49, -56], 'rNc'] },
      { name: 'Via Merulana', pave: 11, pts: ['esquilino', [70, -34], 'merulana', [90, -31.6], 'rEn'] },
      { name: 'Via Cavour', pave: 11, pts: ['merulana', [82.5, -20], [84.5, -5], 'labicana'] },
      { name: 'Via dei Fori Imperiali', pave: 11, pts: ['vS', [24, 5.4], [35, 6.4], [46, 11], 'aNW'] },
      { name: 'Via Labicana', pave: 11, pts: ['aNE', 'labicana', 'rE', 'gateE'] },
      { name: 'Via Appia', pave: 10, pts: ['aSE', 'rSE', 'gateSE'] },
      { name: 'Via Claudia', pave: 11, pts: ['aS', [63.4, 58], 'rSc'] },
      { name: 'Via dei Cerchi', pave: 11, pts: ['aSW', 'south', [26, 41.2], 'bocca', 'bE2'] },
      { name: 'Via Ostiense', pave: 10, pts: ['south', [46, 47.5], 'circus', [47.6, 62], 'rS', 'gateS'] },
      { name: 'Corso Vittorio Emanuele', pave: 12, pts: ['bE1', [-25.4, -9.2], [-18, -3.4], 'pantheon', [-2, -1.8], 'vW'] },
      { name: 'Via Arenula', pave: 12, pts: ['bE3', [-11, 10.4], 'teatro'] },
      { name: 'Via del Teatro di Marcello', pave: 11, pts: ['vT', 'teatro', [8.8, 27], 'bocca'] },
      { name: 'Lungotevere east', pave: 9, pts: ['bE4', E(-61), E(-52), 'ripetta', E(-33), E(-24), 'bE1', E(-5), 'bE3', E(20), E(30), 'bE2', E(50), E(60), 'bE5'] },
      { name: 'Lungotevere west', pave: 9, pts: ['bW4', W(-62), W(-51), W(-42), [-47.8, -34], 'castel', 'bW1', W(-5), W(6), 'bW3', W(28), 'bW2', W(51), W(59), 'bW5'] },
      { name: 'Via della Conciliazione', pave: 12, pts: ['bW1', 'borgo', 'peter', [-86, -5.6], 'rW', 'gateW'] },
      { name: 'Via della Lungara', pave: 12, pts: ['borgo', [-64, 6], [-62.5, 21], 'trastevere', [-37, 44], 'bW2'] },
      { name: 'Viale di Trastevere', pave: 12, pts: ['bW3', [-43, 24.5], 'trastevere', [-64, 47], 'rSW'] },
      { name: 'Via Aurelia', pave: 12, pts: ['trastevere', [-68, 31], [-82, 31], 'rWs', 'gateSW'] },
      { name: 'Via Portuense', pave: 9, pts: ['rSW', [-88, 69], 'airport', [-65, 77.6], 'rSo'] },
      { name: 'Viale Est', pave: 11, pts: ['bE4', 'rN', V(-80), V(-74), 'rNc', V(-57), 'rNE', V(-31), 'rEn', 'termini', 'rE', V(24), 'rSE', V(47), 'rSc', 'rS', V(78), V(86), [-10, 74.4], 'bE5'] },
      { name: 'Viale Ovest', pave: 11, pts: ['bW4', V(-106), 'rNW', V(-141), V(-153), V(-166), 'rW', V(168), 'rWs', V(147), 'rSW', V(127), 'rSo', [-49, 66.6], 'bW5'] },
      { name: 'Via Trionfale', pave: 10, pts: ['rNW', 'gateNW'] },
      { name: 'Ponte Sant’Angelo', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Ponte Palatino', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Ponte Sisto', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Ponte Flaminio', pave: 0, bridge: true, pts: ['bW4', 'bE4'] },
      { name: 'Ponte Marconi', pave: 0, bridge: true, pts: ['bW5', 'bE5'] },
      { name: 'Piazza Venezia', pave: 11, ring: 'piazza', c: P, pts: ['vE', 'vN', 'vW', 'vT', 'vS'] },
      { name: 'Piazza del Colosseo', pave: 9, ring: 'arena', c: A, pts: ['aNE', 'aNW', 'forum', 'aSW', 'aS', 'colosseum', 'aSE'] }
    ],
    entrances: ['gateN', 'gateNE', 'gateE', 'gateSE', 'gateS', 'gateSW', 'gateW', 'gateNW', 'termini', 'airport'],
    bus: ['bE1', 'pantheon', 'vW', 'vT', 'vS', 'aNW', 'forum', 'aSW', 'south', 'bocca', 'bE2', 'bE3']
  };
}

const ROME_WALLS = ['#f3b35c', '#ee9b7a', '#fbe0a6', '#e8846a', '#f7c98b', '#f5a988', '#ffeec9', '#e9a24b'], ROME_SHUTTERS = ['#3f8f5f', '#2f7a86', '#4f9a4a', '#8a4a35'];
/* Flat, empty ground for the railway and the airport, as points: hills, fields and woods stay away from them. */
const ROME_KEEP = [];
for (let x = 108; x < 420; x += 5) for (const z of [-22, -13, -4]) ROME_KEEP.push([x, z]);
for (let x = -140; x <= -54; x += 6) for (let z = 82; z <= 132; z += 6) ROME_KEEP.push([x, z]);
const ROME_THEME = {
  grass: C.grass, blobs: ['#a0d257', '#86be47'], pave: C.pave, stones: ['#f6e2ba', '#dfc492', '#f1dab0'], walk: '#f6e8ca', slabs: ['#ead6b0', '#fdf3dd'], kerb: '#c9ae86', tar: '#948c97', setts: ['#8a828e', '#9e96a0'], bank: C.trav, wall: C.travLight,
  floors: (R, town) => town && R() < 0.55 ? 3 : 2, houseMax: 92,
  house(k, R, w0, d, fl) {
    const wall = ROME_WALLS[Math.floor(R() * ROME_WALLS.length)], sh = ROME_SHUTTERS[Math.floor(R() * ROME_SHUTTERS.length)], fh = 1.65, h = fl * fh + 0.3;
    k.box(0, 0.03, 0, w0 + 1, 0.1, d + 1, '#e3c592'); k.box(0, 0.1, 0, w0, h, d, wall); k.box(0, 0.1, 0, w0 + 0.12, 0.4, d + 0.12, C.travDark); if (fl > 1) k.box(0, fh + 0.28, 0, w0 + 0.1, 0.12, d + 0.1, C.travLight);
    houseSides(k, R, w0, d, fl, { shutter: sh });
    const t = R(), rc = R() < 0.5 ? C.terra : '#c95d35';
    if (t < 0.5) { k.box(0, h + 0.06, 0, w0 + 0.5, 0.14, d + 0.5, C.terraDark); w0 >= d ? k.hip(0, h + 0.2, 0, w0 + 0.5, 1.15, d + 0.5, rc) : k.at(0, h + 0.2, 0, Math.PI / 2, () => k.hip(0, 0, 0, d + 0.5, 1.15, w0 + 0.5, rc)); k.box(w0 * 0.25, h + 0.4, d * 0.12, 0.4, 1, 0.4, C.travDark); }
    else if (t < 0.8) { k.gable(0, h + 0.1, 0, w0 + 0.1, 1.2, d, wall); for (const s of [-1, 1]) { const a = Math.atan2(1.2, w0 / 2), l = Math.hypot(1.2, w0 / 2) + 0.35; k.box(s * w0 / 4 + s * 0.08, h + 0.66, 0, l, 0.16, d + 0.5, rc, { rz: -s * a }); } k.box(-w0 * 0.25, h + 0.4, -d * 0.2, 0.4, 1.1, 0.4, C.travDark); }
    else { k.box(0, h + 0.05, 0, w0 + 0.2, 0.16, d + 0.2, C.travLight); for (const [a, b, e, f] of [[0, d / 2, w0, 0.16], [0, -d / 2, w0, 0.16], [w0 / 2, 0, 0.16, d], [-w0 / 2, 0, 0.16, d]]) k.box(a, h + 0.2, b, e, 0.4, f, wall); k.pot(w0 / 2 - 0.6, h + 0.2, d / 2 - 0.6, 0.9); k.pot(-w0 / 2 + 0.6, h + 0.2, d / 2 - 0.6, 0.9, C.pink); k.cyl(0, h + 0.2, 0, 0.05, 0.05, 1.5, 5, C.woodDark); k.cyl(0, h + 1.5, 0, 0, 1.15, 0.5, 8, R() < 0.5 ? C.red : C.gold); }
  },
  gate() {},   // streets simply run on into the country
  blocks: true,
  bridge(k, n, len) { if (!n) for (const x of [-4.8, 0, 4.8]) for (const d of [-1, 1]) k.statue(x, 0.5, d * 3.25, 0.85, C.marble, { wings: C.marbleShade, ry: d < 0 ? 0 : Math.PI, pose: 'raise' }); else for (const d of [-1, 1]) for (const x of [-len / 2 + 1, len / 2 - 1]) k.lamp(x, d * 3.2, 2.4, 0.4); },
  centre: (k) => obelisk(k, 0, 0.6, 0, 3.6, C.salmon, C.gold),
  pavilion(k) { ringDo(6, 1.1, 1.1, (x, z) => k.column(x, 0.45, z, 0.14, 2, C.marble, { seg: 6 })); k.cyl(0, 2.45, 0, 1.5, 1.5, 0.25, 8, C.marble); k.dome(0, 2.7, 0, 1.4, 0.8, 8, C.bronze, { rings: 3 }); },
  parkTree: (k, x, z, i, s) => i % 3 ? k.umbrellaPine(x, z, s) : k.tree(x, z, s * 1.1, 0, C.gold),
  tree: (k, x, z, q, s) => q < 0.3 ? k.umbrellaPine(x, z, s) : q < 0.58 ? k.cypress(x, z, s) : q < 0.72 ? k.tree(x, z, s, 0.02, '#ff9a2e') : q < 0.85 ? k.tree(x, z, s) : k.bush(x, z, s * 1.2, 0.02, q > 0.95 ? C.pink : null),
  land: {
    haze: '#d5e8ee', hill: 11, peak: 30, seed: 11, road: '#b9a58a', shore: '#d9bd86',
    ground: ['#93c84d', '#a3d05a', '#84bd48', '#b7d466', '#c9cf6a'], high: ['#7fa85a', '#9aa07c', '#b3aaa0'],
    lakes: [[-178, -62, 15]], keep: ROME_KEEP,
    fields: [['#e9c658', '#d9ae3f', 'wheat'], ['#8fbf4a', '#5f9a3a', 'vine'], ['#a9cf5e', '#7fb548', 'rows'], ['#d8c48a', '#7f9f5a', 'olive']], fieldCount: 30,
    trees: [[3, (k) => k.cypress(0, 0, 1.25, 0)], [2, (k) => k.umbrellaPine(0, 0, 1.2, 0)], [3, (k) => k.tree(0, 0, 1.35, 0)], [1, (k) => k.bush(0, 0, 1.6, 0)]], treeCount: 760, avenue: 0,
    farm(k, R, i) { const w = 3.4 + R() * 1.6, h = 2 + R(); k.box(0, -0.6, 0, w, h + 0.6, 3.2, ROME_WALLS[i % 8]); k.hip(0, h, 0, w + 0.6, 1.1, 3.8, C.terra); for (const x of [-w / 4, w / 4]) k.lit(dusk(), () => k.box(x, 0.8, 1.6, 0.5, 0.8, 0.1, C.dark)); k.box(0, 0, 1.62, 0.7, 1.3, 0.1, C.woodDark); if (i % 2) { k.box(w / 2 + 0.8, -0.6, 0, 1.6, h + 2.6, 1.6, ROME_WALLS[(i + 2) % 8]); k.hip(w / 2 + 0.8, h + 2, 0, 2, 0.8, 2.001, C.terraDark); } }
  }
};

CITIES.push({
  id: 'rome', name: 'Rome', country: 'Italy', lat: 41.9, lon: 12.5, stars: 0, hero: 'colosseum', tagline: 'Laying the cobblestones',
  text: 'Fountains, forums and one very large arena.', stages: ['Ruin', 'Repaired', 'Restored', 'Grand', 'Imperial'], landmarks: ROME_SITES, goals: ROME_GOALS, quests: ROME_GOALS, plan: romePlan, theme: ROME_THEME,
  traffic: { cinque: 19, berlina: 14, taxi: 8, van: 8, ape: 6, vespa: 8, bus: 1 },
  projects: makeProjects({ gelato: ['Gelato carts', 'Carts on every corner.'], lights: ['Cafes and fairy lights', 'Terrace tables along the main road.'], vespa: ['Vespa rental', 'Scooters buzz through the streets.'], bus: ['Hop-on bus', 'An open-top bus loops the city.'], boats: ['Tiber boats', 'River cruises between the bridges.'], balloon: ['Balloon rides', 'Hot-air balloons over the rooftops.'] }),
  guideLines: ['I need a raise...', 'This way, please!', 'No touching!', 'Follow the flag!', 'Gelato after this.', 'Any questions?', 'Mamma mia.', 'Watch your step!'],
  touristLines: ['Bellissimo!', 'Wow!', 'Selfie time!', 'My feet...', 'So old!', 'Pizza next?', 'Ciao!', 'Photo, please?'],
  vip: { name: 'the emperor', cap: 'The emperor', from: ['gateNE', 'gateN', 'gateNW'], to: ['gateS', 'gateSE', 'gateSW'], mid: ['trevi', 'forum', 'pantheon'],
    model(k) { const W = '#ffffff'; k.box(0, -0.4, 0, 0.56, 0.5, 0.42, W, { taper: 0.8 }); k.box(0.02, 0.02, 0.02, 0.5, 0.44, 0.36, '#fff4d6', { taper: 0.84 }); k.box(0, 0.16, 0.02, 0.56, 0.13, 0.4, C.purple, { rz: 0.5 }); k.torus(0, 0.82, 0, 0.27, 0.05, 8, C.gold); for (let i = 0; i < 6; i++) k.ball(Math.cos(i) * 0.27, 0.86, Math.sin(i) * 0.27, 0.07, C.gold, { detail: 0 }); } }
});
