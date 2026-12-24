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
  { id: 'trevi', name: 'Trevi Fountain', build: buildTrevi, x: 28.4, z: -20.6, w: 16, d: 13, ry: 0.73, gate: [0, 6.5], q: [0, 1], exit: 4.6, road: 'trevi', glow: '#ffe0a6',
    unlock: 0, cost: 8, growth: 1.11, income: 3, time: 3, guide: 2000, guideName: 'Giulia', fact: 'Toss a coin, come back to Rome.',
    spot: (s, r) => { const a = 0.12 + r() * (Math.PI - 0.24), R = s === 1 ? 4.2 : 1; return s === 1 ? [Math.cos(a) * R, 0.14, 0.6 + Math.sin(a) * R] : [Math.cos(a) * 7.3, 0.14, -2.5 + Math.sin(a) * (6.2 + r() * 1.9)]; }, look: [0, -2] },
  { id: 'steps', name: 'Spanish Steps', build: buildSteps, x: 38.5, z: -63, w: 18, d: 17, ry: 0.1, gate: [0, 8.5], q: [0, 1], exit: 4.4, road: 'steps', glow: '#ffd09a',
    unlock: 600, cost: 220, growth: 1.11, income: 40, time: 5, guide: 3e4, guideName: 'Matteo', fact: '135 steps and nowhere to rush.',
    spot: (s, r) => { if (r() < 0.4) return [(r() - 0.5) * 14, 0.14, 4.6 + r() * 3.2]; const z = 3 - r() * 3.4, w = STEPS_W[s] - 1; return [(r() - 0.5) * w, stepsY(s, z) + 0.14, z]; }, look: [0, 12], tall: 3.8 },
  { id: 'pantheon', name: 'Pantheon', build: buildPantheon, x: -11, z: -19, w: 15, d: 18, ry: 0.12, gate: [0, 9], q: [0, 1], exit: 4.6, road: 'pantheon', glow: '#ffc27a', hours: [8, 23],
    unlock: 2.2e4, cost: 4500, growth: 1.115, income: 480, time: 8, guide: 6e5, guideName: 'Sofia', fact: 'The hole in the roof is a feature.',
    spot: (s, r) => r() < 0.3 && s > 1 ? [(r() - 0.5) * 8, 0.6, 3.4 + r() * 0.9] : [(r() - 0.5) * 12, 0.14, 7 + r() * 1.7], look: [0, 0] },
  { id: 'forum', name: 'Roman Forum', build: buildForum, x: 33, z: 23, w: 21, d: 15, ry: 1.35, gate: [0, 7.5], q: [0, 1], exit: -4.6, road: 'forum', glow: '#ffad62', hours: [8, 21],
    unlock: 4.5e5, cost: 8e4, growth: 1.115, income: 5400, time: 12, guide: 1.2e7, guideName: 'Luca', fact: 'Politics, markets and gossip since 600 BC.',
    spot: (s, r) => r() < 0.7 ? [(r() - 0.5) * 17, 0.14, 5 + r() * 2] : [-0.2 + r() * 1.6, 0.14, -4 + r() * 8], look: [0, -3] },
  { id: 'colosseum', name: 'Colosseum', build: buildColosseum, x: 63.5, z: 31.7, w: 27, d: 24.8, ry: 0.5, gate: [0, 12.4], q: [0, 1], exit: 4.6, road: 'colosseum', glow: '#ff9c48', inRing: true,
    unlock: 9e6, cost: 1.3e6, growth: 1.12, income: 64e3, time: 16, guide: 2.2e8, guideName: 'Marco', fact: 'Fifty thousand seats, no bad view.',
    spot: (s, r) => { if (r() < 0.45 || s < 2) return [(r() - 0.5) * 15, 0.14, 10.3 + r() * 0.8]; const rows = [0, 1, 2, 4, 6, 7][s], j = Math.floor(r() * rows), q = (j + 0.5) / rows, a = Math.PI + r() * Math.PI, A = 5.6 + (11.5 - 5.6) * q, B = 3.9 + (9.3 - 3.9) * q; return [Math.cos(a) * A, 0.5 + (j + 1) / rows * [0, 0.6, 1.5, 3.4, 5.6, 6][s], Math.sin(a) * B]; }, look: [0, 0],
    tall: 6.7, door: [0, 10] },
  { id: 'castel', name: "Castel Sant'Angelo", build: buildCastel, x: -57, z: -48.5, w: 17, d: 18.4, ry: 0.75, gate: [0, 9.2], q: [0, 1], exit: 4.4, road: 'castel', glow: '#ffbe6e', hours: [8, 24],
    unlock: 1.6e8, cost: 1.8e7, growth: 1.12, income: 78e4, time: 22, guide: 3.5e9, guideName: 'Elena', fact: 'Tomb, fortress, prison, museum.',
    spot: (s, r) => [(r() - 0.5) * 13, 0.14, 7.1 + r() * 1.1], look: [0, 0] },
  { id: 'circus', name: 'Circus Maximus', build: buildCircus, x: 24.6, z: 57.6, w: 35.4, d: 17, ry: 0, gate: [17.7, 0], q: [1, 0], exit: 4.4, road: 'circus', glow: '#ffb06a', hours: [7, 24],
    unlock: 2.6e9, cost: 2.4e8, growth: 1.125, income: 9.6e6, time: 30, guide: 5e10, guideName: 'Paolo', fact: 'Seven laps. Mind the turning posts.',
    spot: (s, r) => { const back = r() < 0.65, x = (r() - 0.5) * 15.5; if (s < 3) return [x, 0.14, back ? -7.4 : 7.2]; const j = Math.floor(r() * (back ? (s === 3 ? 3 : 4) : 2)); return back ? [x, 0.5 + (s >= 4 ? 0.62 : 0.5) * (j + 1), -6 - 0.56 * (j + 0.5)] : [x, 0.5 + 0.3 * (j + 1), 6 + 0.5 * (j + 0.5)]; }, look: [0, 0],
    tall: 3.2, climb: 0.75, keep: (x, z) => Math.hypot(Math.max(0, Math.abs(x) - CIR.half), z) < CIR.r + 0.38 },
  { id: 'peter', name: "St Peter's Basilica", build: buildPeter, x: -80, z: -29, w: 21, d: 27, ry: 0.45, gate: [0, 13.5], q: [0, 1], exit: 4, road: 'peter', glow: '#ffe3b4',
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
/* How high the town lies, see PARIS_HILLS: Quirinal and Pincio in the north-east, Esquiline, Capitoline, Caelian and Aventine in the south;
   on the other bank the Gianicolo, highest of all, and the Vatican. */
const ROME_HILLS = [[56, -30, 30, 24, 0.3, 6], [40, -68, 40, 22, 0, 8], [80, 0, 30, 22, 0, 5], [84, 58, 34, 24, 0, 6], [8, 74, 34, 22, 0, 6], [-72, 16, 26, 34, 0, 9], [-94, -34, 40, 36, 0, 7]];
/* The streets are those of OpenStreetMap, much simplified: the three that fan out from the Piazza del Popolo, the Via Nazionale and the Via Cavour from
   the station down to the Fori Imperiali, the Via Merulana to the Lateran, the roads along both banks of the Tiber and round the Vatican. */
function romePlan() {
  const river = { x: -27, amp: 14, freq: 0.0593, phase: -11.49, half: 4.6, level: -1.5 }, { bridges, end } = riverPoints(river, [-15, 40, 12, -74, 70]), P = { x: 14, z: -2, r: 7.5 }, A = { x: 64.5, z: 33.5, r: 17.5 };
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), S = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 3.75 * Math.hypot(1, S(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1), G = (d) => ringPoint(d, 112, 86);
  return {
    map: { x: 0, z: 0, a: 112, b: 86, p: 2.8 }, river, bridges, piazza: P, rings: [A], boats: [[26, 5.6, 0.16], [-44.5, 21.1, 0.08]], park: [84, -55], hills: ROME_HILLS,
    nodes: {
      gateN: [13, -86], gateNE: G(-49), gateEn: G(-24), gateE: G(9), gateSE: G(37), gateS: G(64), gateSW: G(158), gateW: G(184), gateNW: G(-136),
      /* Piazza Venezia, then the ring of the Colosseum, both listed in driving order */
      vE: ringAt(P, -28), vN: ringAt(P, -98), vW: ringAt(P, 180), vT: ringAt(P, 112), vS: ringAt(P, 42),
      aNE: ringAt(A, -48), aNW: ringAt(A, 238), forum: ringAt(A, 204), aSW: ringAt(A, 152), aS: ringAt(A, 101), colosseum: ringAt(A, 66), aSE: ringAt(A, 24),
      /* bridges: Sant'Angelo, Palatino, Sisto, and one at either end of town */
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1), bW3: end(2, -1), bE3: end(2, 1), bW4: end(3, -1), bE4: end(3, 1), bW5: end(4, -1), bE5: end(4, 1),
      popolo: [10, -72], corso: [9, -36], steps: [39, -46.5], barberini: [54, -39], repubblica: [73, -33], termini: [95, -13], trevi: [39, -9], esquilino: [77, -5], fori: [42, 9], labicana: [93, 13], laterano: [96, 43],
      circus: [48.4, 58.5], aventino: [24, 73], capena: [46, 72], bocca: [10, 41.4], teatro: [9.2, 17], pantheon: [-10.2, -1.6], ripetta: E(-43),
      castel: [-43.5, -37], cola: [-51, -70], risorgimento: [-78, -57], aurelia: [-98, -8], peter: [-68, -9.5], trastevere: [-51, 36], magliana: [-88, 54], airport: [-84, 79.4]
    },
    /* A street is a smooth curve through nodes (names) and bends (points). pave = how far the paving reaches, rank 1 = a main street. */
    streets: [
      { name: 'Via Flaminia', rank: 1, pave: 10, pts: ['gateN', 'popolo'] },
      { name: 'Via del Corso', rank: 1, pave: 11, pts: ['popolo', [8.4, -54], 'corso', [11.6, -22], 'vN'] },
      { name: 'Via del Babuino', pave: 10, pts: ['popolo', [21, -61], [29, -51], 'steps', 'barberini'] },
      { name: 'Via Tomacelli', pave: 9, pts: ['corso', [-4, -40.4], 'ripetta'] },
      { name: 'Via del Tritone', pave: 10, pts: ['corso', [26, -34.4], [41, -35.4], 'barberini'] },
      { name: 'Via Veneto', pave: 10, pts: ['barberini', [55, -52], [63, -64], 'gateNE'] },
      { name: 'Via Barberini', pave: 10, pts: ['barberini', 'repubblica'] },
      { name: 'Viale delle Terme', rank: 1, pave: 10, pts: ['repubblica', [88, -26], 'termini'] },
      { name: 'Via Nazionale', rank: 1, pave: 10, pts: ['vE', [28, -6.6], 'trevi', [53, -19], 'repubblica'] },
      { name: 'Via Cavour', rank: 1, pave: 10, pts: ['termini', [86, -7], 'esquilino', [57, 1.5], 'fori'] },
      { name: 'Via Tiburtina', pave: 9, pts: ['repubblica', [87, -41], 'gateEn'] },
      { name: 'Via Merulana', pave: 10, pts: ['esquilino', [84, 5], 'labicana', [98, 27], 'laterano', 'gateSE'] },
      { name: 'Via dei Fori Imperiali', rank: 1, pave: 11, pts: ['vS', [30, 6.5], 'fori', 'aNW'] },
      { name: 'Via Labicana', pave: 10, pts: ['aNE', 'labicana', 'gateE'] },
      { name: 'Via Claudia', pave: 10, pts: ['aSE', [88, 42.5], 'laterano'] },
      { name: 'Via di San Gregorio', rank: 1, pave: 10, pts: ['aS', 'circus', 'capena', 'gateS'] },
      { name: 'Via dei Cerchi', pave: 10, pts: ['aSW', [38, 42.6], [26, 41.6], 'bocca', 'bE2'] },
      { name: 'Viale Aventino', pave: 10, pts: ['capena', 'aventino', [4, 74], 'bE5'] },
      { name: 'Via del Teatro di Marcello', rank: 1, pave: 10, pts: ['vT', 'teatro', [8.8, 28], 'bocca'] },
      { name: 'Corso Vittorio Emanuele', rank: 1, pave: 11, pts: ['bE1', [-25.4, -9.2], [-18, -3.4], 'pantheon', [-2, -1.8], 'vW'] },
      { name: 'Via del Portico d’Ottavia', pave: 10, pts: ['bE3', [-10, 9], 'teatro'] },
      { name: 'Lungotevere east', rank: 1, pave: 9, pts: ['bE4', E(-61), E(-52), 'ripetta', E(-33), E(-24), 'bE1', E(-5), 'bE3', E(20), E(30), 'bE2', E(50), E(60), 'bE5'] },
      { name: 'Lungotevere west', rank: 1, pave: 9, pts: ['bW4', W(-62), W(-51), 'castel', W(-25), 'bW1', W(-5), W(6), 'bW3', W(28), 'bW2', W(51), W(59), 'bW5'] },
      { name: 'Via Flaminia Nuova', pave: 9, pts: ['popolo', [-4, -75], 'bE4'] },
      { name: 'Via della Conciliazione', rank: 1, pave: 11, pts: ['bW1', [-58, -11], 'peter', [-84, -5.6], 'aurelia', 'gateW'] },
      { name: 'Via Cola di Rienzo', pave: 10, pts: ['bW4', 'cola', [-64, -66], 'risorgimento', 'gateNW'] },
      { name: 'Viale Vaticano', pave: 9, pts: ['risorgimento', [-89, -51], [-101, -37], [-102, -20], 'aurelia'] },
      { name: 'Passeggiata del Gianicolo', pave: 9, pts: ['peter', [-72, 2], [-70, 16], [-62, 29], 'trastevere'] },
      { name: 'Viale di Trastevere', rank: 1, pave: 10, pts: ['bW3', [-43, 24.5], 'trastevere', [-62, 48], 'magliana', 'gateSW'] },
      { name: 'Via della Lungaretta', pave: 9, pts: ['bW2', 'trastevere'] },
      { name: 'Via Portuense', pave: 9, pts: ['bW5', [-52, 77], [-66, 79.4], 'airport', [-97, 77], [-101, 66], 'magliana'] },
      { name: 'Ponte Sant’Angelo', pave: 0, bridge: true, pts: ['bW1', 'bE1'] },
      { name: 'Ponte Palatino', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Ponte Sisto', pave: 0, bridge: true, pts: ['bW3', 'bE3'] },
      { name: 'Ponte Flaminio', pave: 0, bridge: true, pts: ['bW4', 'bE4'] },
      { name: 'Ponte Marconi', pave: 0, bridge: true, pts: ['bW5', 'bE5'] },
      { name: 'Piazza Venezia', pave: 10, ring: 'piazza', c: P, pts: ['vE', 'vN', 'vW', 'vT', 'vS'] },
      { name: 'Piazza del Colosseo', pave: 9, ring: 'arena', c: A, pts: ['aNE', 'aNW', 'forum', 'aSW', 'aS', 'colosseum', 'aSE'] }
    ],
    entrances: ['gateN', 'gateNE', 'gateEn', 'gateE', 'gateSE', 'gateS', 'gateSW', 'gateW', 'gateNW', 'termini', 'airport'],
    bus: ['bE1', 'pantheon', 'vW', 'vT', 'vS', 'fori', 'aNW', 'forum', 'aSW', 'bocca', 'bE2', 'bE3']
  };
}

const ROME_WALLS = ['#f3b35c', '#ee9b7a', '#fbe0a6', '#e8846a', '#f7c98b', '#f5a988', '#ffeec9', '#e9a24b'], ROME_SHUTTERS = ['#3f8f5f', '#2f7a86', '#4f9a4a', '#8a4a35'];
/* Flat, empty ground for the railway and the airport, as points: hills, fields and woods stay away from them. */
const ROME_KEEP = [];
for (let x = 108; x < 420; x += 4) for (const z of [-22, -13, -4]) ROME_KEEP.push([x, z]);
for (let x = -146; x <= -50; x += 5) for (let z = 82; z <= 134; z += 5) ROME_KEEP.push([x, z]);
/* What fills the open ground, see places.js */
const ROME_SPOTS = [
  /* a piece of old Rome: broken columns on a lawn */
  { n: 9, w: 6.4, d: 5.2, gap: 34, make(k, r) {
    BED(k, 6.4, 5.2, '#8fbf55'); for (const [x, z, h] of [[-2, -1.4, 2.6], [-0.6, -1.4, 2.6], [0.8, -1.4, 1.5], [2.2, -1.4, 0.8]]) { k.box(x, 0.1, z, 0.8, 0.18, 0.8, C.travLight); k.column(x, 0.28, z, 0.25, h, C.marble, { seg: 7 }); }
    k.box(-1.3, 3.05, -1.4, 2.3, 0.34, 0.66, C.travLight); k.cyl(1.2, 0.36, 0.7, 0.27, 0.27, 1.7, 7, C.marble, { rz: Math.PI / 2, ry: 0.5 }); k.box(-1.6, 0.1, 1, 0.8, 0.45, 0.6, C.trav, { ry: 0.4 }); k.cypress(2.5, 1.5, 0.75, 0.1); k.bush(-2.4, 1.6, 0.8, 0.1); } },
  /* an olive or orange garden behind a low wall */
  { n: 18, w: 6.2, d: 5.4, gap: 13, make(k, r) { BED(k, 6.2, 5.4, '#9cc862', true); const c = r() < 0.5 ? '#ff9a2e' : null; for (const x of [-1.7, 1.7]) for (const z of [-1.3, 1.2]) c ? k.tree(x, z, 0.62, 0.1, c) : ROME_OLIVE(k, x, z, 0.8 + r() * 0.2); k.bench(0, 0, 0, 0.1); } },
  /* tables of a trattoria under parasols */
  { n: 20, w: 5.4, d: 3.6, gap: 14, make(k, r) { k.box(0, 0.02, 0, 5.2, 0.09, 3.4, '#c79a72'); const c = ['#f6ead2', '#c8574a', '#e0b25a', '#6f9a7c'][Math.floor(r() * 4)]; for (const x of [-1.6, 0, 1.6]) { const z = x ? 0.45 : -0.6; k.cyl(x, 0.11, z, 0.44, 0.44, 0.06, 8, '#fffaf0', {}); k.cyl(x, 0.11, z, 0.05, 0.05, 1.95, 5, C.woodDark); k.cyl(x, 0.62, z, 0.48, 0.48, 0.07, 9, '#fffaf0'); k.cyl(x, 1.75, z, 0, 1.02, 0.5, 8, c); for (const [a, b] of [[0.75, 0], [-0.75, 0.1]]) { k.box(x + a, 0.11, z + b, 0.34, 0.4, 0.34, C.wood); k.box(x + a * 1.2, 0.5, z + b, 0.07, 0.42, 0.34, C.woodDark); } } for (const x of [-2.35, 2.35]) k.pot(x, 0.1, 1.3, 0.8, C.pink); } },
  /* a market: striped roofs over crates of fruit */
  { n: 10, w: 6, d: 3.4, gap: 24, make(k, r) { for (const x of [-1.6, 1.6]) { const c = r() < 0.5 ? '#c8574a' : '#5f927a'; for (const a of [-1.2, 1.2]) for (const b of [-0.7, 0.7]) k.box(x + a, 0.05, b, 0.1, b > 0 ? 1.7 : 2.1, 0.1, C.woodDark); for (let i = 0; i < 6; i++) k.box(x - 1.25 + i * 0.5, 1.86, 0, 0.5, 0.08, 1.8, i % 2 ? '#fbf3e2' : c, { rx: 0.24 }); k.box(x, 0.05, 0.1, 2.3, 0.62, 1, C.wood); ['#e8503f', '#ffb02e', '#8cc152', '#f4d35e'].forEach((q, i) => { k.box(x - 0.84 + i * 0.56, 0.67, 0.15, 0.48, 0.12, 0.8, C.woodDark); k.ball(x - 0.84 + i * 0.56, 0.8, 0.15, 0.24, q, { detail: 0, sy: 0.6, sz: 1.4 }); }); } k.box(0, 0.05, -0.5, 0.6, 0.5, 0.5, C.wood, { ry: 0.3 }); } },
  /* kitchen garden */
  { n: 16, w: 5, d: 4.2, gap: 14, make(k, r) { BED(k, 5, 4.2, '#8f6b4a', true); for (let i = 0; i < 4; i++) for (let j = 0; j < 6; j++) k.ball(-1.9 + j * 0.76, 0.24, -1.35 + i * 0.9, 0.24, ['#6fae3f', '#5f9a3a', '#a4c95a', i % 2 ? '#e8694f' : '#7db84c'][i], { detail: 0, sy: 0.8 }); } },
  /* a vine on posts with a table below */
  { n: 16, w: 4.4, d: 3.4, gap: 13, make(k, r) { k.box(0, 0.02, 0, 4.2, 0.07, 3.2, '#cfae86'); for (const x of [-1.7, 0, 1.7]) for (const z of [-1.2, 1.2]) k.box(x, 0.05, z, 0.12, 2, 0.12, C.woodDark); for (const z of [-1.2, 1.2]) k.box(0, 2, z, 3.9, 0.12, 0.14, C.wood); k.wave(0.01, () => { for (const x of [-1.5, -0.5, 0.5, 1.5]) for (const z of [-0.6, 0.6]) k.ball(x, 2.2, z, 0.72, r() < 0.5 ? '#79b04a' : '#659b41', { detail: 0, sy: 0.4 }); }); k.box(0, 0.6, 0, 2, 0.08, 0.7, C.wood); k.box(0, 0.08, 0, 1.6, 0.52, 0.12, C.woodDark); for (const z of [-0.7, 0.7]) k.box(0, 0.08, z, 1.9, 0.32, 0.26, C.wood); } },
  /* a pine in a round bed with flowers */
  { n: 40, w: 2.8, d: 2.8, gap: 7, tall: true, make(k, r) { k.cyl(0, 0.02, 0, 1.2, 1.25, 0.3, 10, C.travLight); k.cyl(0, 0.3, 0, 1.05, 1.05, 0.05, 10, '#7f9f4a'); r() < 0.6 ? k.umbrellaPine(0, 0, 0.75, 0.3) : k.cypress(0, 0, 0.95, 0.3); const c = r() < 0.5 ? C.pink : '#fff3e0'; for (let i = 0; i < 6; i++) k.ball(Math.cos(i * 1.05) * 0.8, 0.42, Math.sin(i * 1.05) * 0.8, 0.17, c, { detail: 0 }); } },
  /* a flower bed, a stack of barrels, a pair of pots */
  { n: 36, w: 2.8, d: 1.8, gap: 8, make(k, r) { const q = r(); if (q < 0.5) { k.box(0, 0.02, 0, 2.5, 0.3, 1.4, C.travLight); k.box(0, 0.3, 0, 2.3, 0.05, 1.2, '#7f9f4a'); for (let i = 0; i < 9; i++) k.ball(-0.95 + (i % 5) * 0.47, 0.44, i < 5 ? -0.3 : 0.3, 0.2, [C.pink, '#fff3e0', '#f2c14e'][i % 3], { detail: 0 }); } else if (q < 0.75) { for (const x of [-0.6, 0.1]) k.cyl(x, 0.05, 0, 0.3, 0.3, 0.8, 8, C.wood); k.box(0.85, 0.05, 0.1, 0.6, 0.55, 0.6, C.woodDark, { ry: 0.3 }); } else { k.pot(-0.7, 0.05, 0, 1.1, C.pink); k.pot(0.2, 0.05, 0.2, 0.9); k.pot(0.9, 0.05, -0.1, 1, '#f2c14e'); } } }
];
const ROME_OLIVE = (k, x, z, s) => { k.cyl(x, 0.1, z, 0.09 * s, 0.16 * s, 0.9 * s, 5, '#8a7358'); k.wave(0.02, () => { k.ball(x, 1.35 * s, z, 0.75 * s, '#9db27a', { detail: 0, sy: 0.8 }); k.ball(x + 0.35 * s, 1.1 * s, z + 0.2 * s, 0.5 * s, '#8aa268', { detail: 0, sy: 0.8 }); }); };
/* The car park in the middle of town, built like the houses around it: plaster, shutters and tiles over the stairs, travertine round the ramp, a pergola
   above its mouth, and the paving of the town right up to the walls. Same frame as buildParking(); the stairs end at PARK.door, as scripts/doors.gd has it. */
function buildRomeParking(k, s, q) {
  if (s < 0) return buildParking(k, s, q);
  const { w: W, d: D, ramp: X, half: H, top, foot, deep, door: hx } = PARK, L = X - H, Rr = X + H, pave = '#d8bd92', tar = '#827c80', wall = '#eebd84', trim = C.travLight, iron = '#39443f', green = '#3f7a5c', zf = D / 2 - 0.68;
  const laid = (fn) => { const n = k.tags.length; fn(); for (let i = n; i < k.tags.length; i++) k.tags[i] = 21 * 1048576; };      // the ground of the town, see tools/town_ground.py
  parkDrive(k, s, q, pave, tar, laid);
  const { ao, jitter } = k; k.ao = false; k.jitter = 0.03;
  const floor = (x0, x1, z0, z1) => { const n = Math.max(1, Math.round((x1 - x0) / 2.2)), m = Math.max(1, Math.round((z1 - z0) / 2.2)), at = (i, j) => [x0 + (x1 - x0) * i / n, 0.1, z0 + (z1 - z0) * j / m]; for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) laid(() => k.quad(at(i, j), at(i, j + 1), at(i + 1, j + 1), at(i + 1, j), pave)); };
  floor(Rr, W / 2, -D / 2, D / 2); floor(-W / 2, L, -D / 2, D / 2); floor(L, Rr, -D / 2, foot - 1.2); k.ao = ao; k.jitter = jitter;
  /* the ramp between walls of brick with travertine on top; the ground goes on over its mouth */
  parkRamp(k, tar);
  const len = top - foot + 1.2, mid = (top + foot) / 2 - 0.6;
  for (const x of [L - 0.14, Rr + 0.14]) { k.box(x, -deep - 0.1, mid, 0.28, deep + 0.62, len, C.travDark); k.box(x, 0.52, mid, 0.42, 0.12, len + 0.14, trim); }
  k.box(X, -0.42, foot - 0.62, H * 2, 0.94, 1.16, C.travDark); k.box(X, 0.52, foot - 0.62, H * 2 + 0.1, 0.11, 1.3, trim);
  k.lit(-1.6, () => { for (const [x, c] of [[X + PARK.lane, '#37b85f'], [X - PARK.lane, '#e0503f']]) k.box(x, 0.12, foot - 0.03, 0.7, 0.2, 0.06, c); });
  for (const e of [-1, 1]) { const x = X + e * (H + 0.14); k.box(x, 0.05, top + 0.16, 0.5, 0.95, 0.5, C.trav); k.box(x, 1, top + 0.16, 0.62, 0.12, 0.62, trim); for (let i = 0; i < 6; i++) k.box(x - e * 0.14, 1.12 + i * 0.36, top + 0.16, 0.09, 0.36, 0.09, i % 2 ? C.redDark : C.white); }
  k.box(X, 0.05, top + 0.25, 0.62, 0.17, 1.5, CITY.theme.kerb); k.box(X, 0.2, top + 0.2, 0.36, 0.95, 0.36, green); k.box(X, 1.15, top + 0.2, 0.46, 0.08, 0.46, trim); k.box(X, 0.78, top + 0.39, 0.2, 0.2, 0.04, '#26332d'); k.mark(X, 1.3, top + 0.4, '#ffe2ae', 0.6);
  /* a pergola over the mouth */
  if (s >= 2) {
    const z0 = foot - 1.1, z1 = foot - 0.14, h = 2.5; for (const x of [L, X, Rr]) for (const z of [z0, z1]) k.box(x, 0.63, z, 0.16, h - 0.63, 0.16, C.wood);
    for (const z of [z0, z1]) k.box(X, h, z, H * 2 + 0.7, 0.13, 0.13, C.woodDark); for (let i = 0; i <= 8; i++) k.box(L - 0.1 + i * (H * 2 + 0.2) / 8, h + 0.13, (z0 + z1) / 2, 0.1, 0.1, 1.6, C.wood);
    { const n = 4; for (let i = 0; i < n; i++) { const a = L - 0.2 + i * (H * 2 + 0.4) / n, b = a + (H * 2 + 0.4) / n; if (s < 4 && i === 1) continue; k.wave(0.012, () => { for (let j = 0; j < 3; j++) k.ball(a + (b - a) * (0.2 + j * 0.3), h + 0.36, (z0 + z1) / 2 + (j % 2 ? 0.28 : -0.24), 0.52, i % 2 ? '#c2478f' : '#6aa542', { detail: 0, sy: 0.55 }); }); } }
  }
  /* the stairs: open at first, then in a little house that grows with its stars */
  if (s < 1) {
    const hz = zf - 1.35; k.box(hx, 0.105, hz, 2.2, 0.03, 2.6, '#3a3230'); for (let i = 0; i < 5; i++) k.box(hx, 0.13, hz + 1.1 - i * 0.45, 2, 0.03, 0.25, ['#cdbb9a', '#ab9b80', '#857966', '#635a4e', '#463f3a'][i]);
    for (const e of [-1, 1]) { k.box(hx + e * 1.2, 0.05, hz, 0.24, 0.7, 2.8, C.trav); k.box(hx + e * 1.2, 0.75, hz, 0.36, 0.1, 2.9, trim); } k.box(hx, 0.05, hz - 1.32, 2.6, 0.7, 0.24, C.trav); k.box(hx, 0.75, hz - 1.32, 2.76, 0.1, 0.36, trim);
  } else {
    const w = [0, 3, 3.3, 3.6, 3.8, 4.1][s], d = 3, h = [0, 2.45, 2.55, 2.65, 4.05, 4.15][s], tall = s >= 4;
    k.at(hx, 0.08, zf - d / 2, 0, () => {
      const B = boxPlan(w, d), F = sidesOf(k, B); k.box(0, 0, 0, w + 0.14, 0.42, d + 0.14, C.trav);
      for (const n in F) {
        const V = F[n], l = V.len, front = n === 'front'; V.wall(l / 2, 0, h, l, 0, wall); if (tall) V.ledge(l / 2, 2.35, l + 0.02, 0.1, 0.1, trim); V.ledge(l / 2, h - 0.34, l + 0.02, 0.07, 0.1, trim);
        for (const t of [l * 0.2, l * 0.8]) { if (front && l < 3.2) continue; V.window(t, 0.85, 1.75, front ? 0.7 : 0.9, green, PANE.shutters, 0.05); if (s >= 3) V.flowers(t, 0.82, front ? 0.55 : 0.7, 0.05, ROME_FLOWERS[0]); }
        if (tall) for (const t of front ? [0.2, 0.5, 0.8] : [0.28, 0.72]) V.window(l * t, 2.75, 3.65, 0.9, green, PANE.shutters, 0.05);
      }
      F.front.window(w / 2, 0.02, 1.82, 1.3, ROME_DOORS[1], PANE.door, 0.09); k.arch(0, 0, d / 2 + 0.05, 1.65, 2.05, 0.24, 1.2, 1.78, trim);
      pitched(k, B, w, d, h + 0.02, 0.75, { color: C.terra, edge: '#a2583c', ridge: '#b9633f', over: 0.38, ends: [0.36, 0.36], hip: [0.25, 0.25], wall });
      if (s >= 5) { smoke(k, w * 0.25, h + 0.25, -0.5, 0.36, 0.85, wall, '#a2583c'); }
    });
    for (const e of [-1, 1]) potted(k, hx + e * 1.05, 0.1, zf + 0.28, 1.1, s >= 3 && e > 0 ? C.pink : C.leaf); k.mark(hx, 2, zf + 0.7, '#ffd9a0', 0.7);
  }
  /* the sign by the road, no larger than the others in town */
  const px = 0.3, py = 2.35; k.cyl(px, 0.1, D / 2 - 0.6, 0.05, 0.07, py, 6, iron); signP(k, px, py + 0.1, D / 2 - 0.6, 0.42); k.mark(px, py, D / 2 - 0.3, '#9cc2ff', 0.5);
  /* the little square around it */
  if (s < 3) for (const [x, c] of s ? [[0.2, '#e8483f'], [2.1, '#7fd6c2']] : [[0.2, '#e8483f']]) parkedCar(k, x, -2.9, 0, c);
  if (s >= 1) k.cypress(-W / 2 + 0.36, -0.4, 0.55, 0.1);
  if (s >= 2) { k.lamp(7.5, 3.6, 2.6, 0.1); k.lamp(1.4, -0.6, 2.6, 0.1); }
  if (s >= 3) { k.bench(0.2, -1.2, Math.PI / 2, 0.1); for (const x of [0.6, 3.6]) k.tree(x, -3.2, 0.8, 0.1, '#ff9a2e'); k.at(2.1, 0, -3, 0, () => { k.box(0, 0.1, 0, 1.6, 0.4, 0.9, C.trav); k.box(0, 0.5, 0, 1.72, 0.08, 1, trim); k.wave(0.012, () => { for (let i = 0; i < 4; i++) k.ball(-0.55 + i * 0.37, 0.72, i % 2 ? 0.14 : -0.12, 0.26, i % 2 ? C.pink : C.leaf, { detail: 0 }); }); }); potted(k, 7.3, 0.1, -0.6, 1.6, C.leaf); }
  if (s >= 4) { k.cypress(7.2, -3.4, 0.75, 0.1); potted(k, 7.3, 0.1, 0.6, 1.4, C.pink); }
  if (s >= 5) k.at(0.5, 0.1, 1.5, 0, () => { k.cyl(0, 0, 0, 0.72, 0.78, 0.36, 10, C.trav); k.cyl(0, 0.36, 0, 0.78, 0.78, 0.07, 10, trim); k.lit(0.1, () => k.cyl(0, 0.42, 0, 0.6, 0.6, 0.04, 10, C.water)); k.cyl(0, 0.4, 0, 0.13, 0.2, 0.75, 7, trim); k.cyl(0, 1.12, 0, 0.36, 0.12, 0.14, 9, trim); k.ball(0, 1.34, 0, 0.14, C.trav, { detail: 0 }); });
}

const ROME_THEME = {
  calm: { trim: '#f8ecd2', square: '#d0ad90' }, spots: ROME_SPOTS, water: ['#2f9fa6', '#39abb0', '#46b7ba', '#86d3cd', '#e2f6ef'],
  grass: '#91c64d', blobs: ['#9dcf57', '#84ba45', '#a8d362'], pave: C.pave, stones: ['#f6e2ba', '#dfc492', '#f1dab0'], walk: '#f6e8ca', slabs: ['#ead6b0', '#fdf3dd'], kerb: '#c9ae86', tar: '#958d92', setts: ['#8d858a', '#9b9397'], bank: C.trav, wall: C.travLight,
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
  blocks: true, carPark: { build: buildRomeParking, tall: [2.4, 2.6, 4, 4.2, 4.4, 5.8, 6] },
  bridge(k, n, len) { if (!n) for (const x of [-4.8, 0, 4.8]) for (const d of [-1, 1]) k.statue(x, 0.5, d * 3.25, 0.85, C.marble, { wings: C.marbleShade, ry: d < 0 ? 0 : Math.PI, pose: 'raise' }); else for (const d of [-1, 1]) for (const x of [-len / 2 + 1, len / 2 - 1]) k.lamp(x, d * 3.2, 2.4, 0.4); },
  centre: (k) => obelisk(k, 0, 0.6, 0, 3.6, C.salmon, C.gold),
  /* an umbrella pine for a street: a bare trunk that forks high up, and a crown no wider than the pavement */
  alley(k) {
    k.cyl(0, 0.05, 0, 0.09, 0.16, 2.3, 5, C.wood, { rz: 0.03 }); k.cyl(0.05, 2, 0, 0.05, 0.07, 0.8, 4, C.wood, { rz: -0.6 }); k.cyl(-0.05, 2, 0, 0.05, 0.07, 0.8, 4, C.wood, { rz: 0.6 });
    k.wave(0.03, () => { k.ball(0, 2.95, 0, 1.12, '#5f9a45', { sy: 0.42 }); k.ball(0.45, 2.8, 0.25, 0.62, '#4a8339', { detail: 0, sy: 0.5 }); k.ball(-0.4, 3.22, -0.15, 0.66, '#74ad4c', { detail: 0, sy: 0.5 }); });
  },
  pavilion(k) { ringDo(6, 1.1, 1.1, (x, z) => k.column(x, 0.45, z, 0.14, 2, C.marble, { seg: 6 })); k.cyl(0, 2.45, 0, 1.5, 1.5, 0.25, 8, C.marble); k.dome(0, 2.7, 0, 1.4, 0.8, 8, C.bronze, { rings: 3 }); },
  park: romePark,
  parkTree: (k, x, z, i, s) => i % 3 ? k.umbrellaPine(x, z, s) : k.tree(x, z, s * 1.1, 0, C.gold),
  tree: (k, x, z, q, s) => q < 0.3 ? k.umbrellaPine(x, z, s) : q < 0.58 ? k.cypress(x, z, s) : q < 0.72 ? k.tree(x, z, s, 0.02, '#ff9a2e') : q < 0.85 ? k.tree(x, z, s) : k.bush(x, z, s * 1.2, 0.02, q > 0.95 ? C.pink : null),
  land: {
    haze: '#d5e8ee', hill: 11, peak: 30, seed: 11, road: '#bda88b', shore: '#d9bd86', banks: ['#88b94d', '#98c754'],
    ground: ['#91c64d', '#9bcf55', '#87be49', '#a5d15c', '#b7d266'], high: ['#7fa85a', '#9aa07c', '#b3aaa0'],
    lakes: [[-178, -62, 15]], keep: ROME_KEEP,
    fields: [['#e9c658', '#d9ae3f', 'wheat'], ['#8fbf4a', '#5f9a3a', 'vine'], ['#a9cf5e', '#7fb548', 'rows'], ['#d8c48a', '#7f9f5a', 'olive']], fieldCount: 30,
    trees: [[3, (k) => k.cypress(0, 0, 1.25, 0)], [2, (k) => k.umbrellaPine(0, 0, 1.2, 0)], [3, (k) => k.tree(0, 0, 1.35, 0)], [1, (k) => k.bush(0, 0, 1.6, 0)]], treeCount: 760, avenue: 0,
    farm(k, R, i) { const w = 3.4 + R() * 1.6, h = 2 + R(); k.box(0, -0.6, 0, w, h + 0.6, 3.2, ROME_WALLS[i % 8]); k.hip(0, h, 0, w + 0.6, 1.1, 3.8, C.terra); for (const x of [-w / 4, w / 4]) k.lit(dusk(), () => k.box(x, 0.8, 1.6, 0.5, 0.8, 0.1, C.dark)); k.box(0, 0, 1.62, 0.7, 1.3, 0.1, C.woodDark); if (i % 2) { k.box(w / 2 + 0.8, -0.6, 0, 1.6, h + 2.6, 1.6, ROME_WALLS[(i + 2) % 8]); k.hip(w / 2 + 0.8, h + 2, 0, 2, 0.8, 2.001, C.terraDark); } }
  }
};

/* Rome's own light: a lower, warmer sun, bluish shadows and golden evenings. Same columns as SKY in night.js. */
const ROME_LIGHT = (() => { const N = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], D = ['#ffeac0', 3.3, '#c0d3ff', '#f4b98c', 1.68, '#ffffff', 0, 0]; return { sun: [-0.62, 0.82, 0.6], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffd49c', 2.8, '#cdd8ff', '#f0b48c', 1.55, '#ffe3cb', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffd07a', 3.6, '#cfcaf0', '#f6b47c', 1.5, '#ffe2b8', 0.45, 0], [18.6, '#ffb45c', 3.7, '#c4b4e2', '#e89a66', 1.3, '#ffc592', 0.7, 0.08], [19.5, '#ff7f5c', 1.35, '#a596e0', '#8a5a88', 1.12, '#d08aa2', 0.85, 0.55], [20.6, ...N], [24, ...N]] }; })();
CITIES.push({
  id: 'rome', name: 'Rome', country: 'Italy', lat: 41.9, lon: 12.5, stars: 0, hero: 'colosseum', tagline: 'Laying the cobblestones',
  text: 'Fountains, forums and one very large arena.', stages: ['Ruin', 'Repaired', 'Restored', 'Grand', 'Imperial'], light: ROME_LIGHT, landmarks: ROME_SITES, goals: ROME_GOALS, quests: ROME_GOALS, plan: romePlan, theme: ROME_THEME,
  traffic: { cinque: 19, berlina: 14, taxi: 8, van: 8, ape: 6, vespa: 8, bus: 1 },
  projects: makeProjects({ gelato: ['Gelato carts', 'Carts on every corner.'], lights: ['Cafes and fairy lights', 'Terrace tables along the main road.'], vespa: ['Vespa rental', 'Scooters buzz through the streets.'], boats: ['Tiber boats', 'River cruises between the bridges.'], balloon: ['Balloon rides', 'Hot-air balloons over the rooftops.'] }),
  guideLines: ['I need a raise...', 'This way, please!', 'No touching!', 'Follow the flag!', 'Gelato after this.', 'Any questions?', 'Mamma mia.', 'Watch your step!'],
  touristLines: ['Bellissimo!', 'Wow!', 'Selfie time!', 'My feet...', 'So old!', 'Pizza next?', 'Ciao!', 'Photo, please?'],
  vip: { name: 'the emperor', cap: 'The emperor', from: ['gateNE', 'gateN', 'gateNW'], to: ['gateS', 'gateSE', 'gateSW'], mid: ['trevi', 'forum', 'pantheon'],
    model(k) { const W = '#ffffff'; k.box(0, -0.4, 0, 0.56, 0.5, 0.42, W, { taper: 0.8 }); k.box(0.02, 0.02, 0.02, 0.5, 0.44, 0.36, '#fff4d6', { taper: 0.84 }); k.box(0, 0.16, 0.02, 0.56, 0.13, 0.4, C.purple, { rz: 0.5 }); k.torus(0, 0.82, 0, 0.27, 0.05, 8, C.gold); for (let i = 0; i < 6; i++) k.ball(Math.cos(i) * 0.27, 0.86, Math.sin(i) * 0.27, 0.07, C.gold, { detail: 0 }); } }
});
