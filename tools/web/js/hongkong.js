/* Hong Kong: towers and neon on both sides of a wide harbour, the Peak behind them, roads on three levels.
   Built in stages, see task 127 on the board. In the west the Island, in the east Kowloon: the camera looks to the north-west, so the towers stand
   in front of the hills and their lights lie in the water. */
const HONGKONG_HILLS = [[-88, -14, 40, 74, 0, 11], [-60, -74, 46, 26, 0, 8], [98, -84, 34, 26, 0, 6]];

/* The streets are those of the real town, much simplified: Connaught Road along the quay of the Island, Des Voeux Road with the tram, Queen's Road and
   Hollywood Road above them, Peak Road up the hill; in Kowloon Salisbury Road along the promenade, Nathan Road from end to end, and what crosses it. */
function hongkongPlan() {
  const river = { x: 4, amp: 5, freq: 0.022, phase: 20, half: 9.6, level: -1.5 }, { bridges, end } = riverPoints(river, [-52, 50]), P = { x: -34, z: 34, r: 7.5 }, G = (d) => ringPoint(d, 94, 80);
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 4.15 * Math.hypot(1, L(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1);
  return {
    map: { x: 0, z: 0, a: 94, b: 80, p: 2.8 }, river, bridges, piazza: P, rings: [], boats: [[-14, 8, 0.1], [12, 11, 0.08], [30, 9, 0.12]], park: [-52.4, -45.8], hills: HONGKONG_HILLS, balloons: [[62, 30, 30], [-52, 34, 20], [60, 30, -46]],
    nodes: {
      gateNW: G(-128), gateN: [W(-79)[0], -79], gateQn: [E(-79)[0], -79], gateNE: G(-38), gateE: G(4), gateSE: G(52), gateQs: [E(79)[0], 79], gateS: [W(79)[0], 79], gateSW: G(150), gateW: G(176),
      gE: ringAt(P, 0), gN: ringAt(P, -90), gW: ringAt(P, 180), gS: ringAt(P, 90),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1),
      cw: W(-22), cc: W(10), cs: W(34), qn: [-34, -53], qw: [-34, -22], qc: [-34, 9], qs: [-34, 57], hn: [-62, -54], hw: [-62, -22], hc: [-62, 10], hs: [-62, 36], peak: [-80, 9], airport: [-54, 57.5], wheel: W(22), buddha: [-63, -38], monster: [-48, 9.6], temple: [33, 28.3],
      tn: E(-24), tst: E(4), hung: E(28), nn: [47, -53], jordan: [47, -24], yau: [47, 3], nr: [47, 28], ns: [47, 52], kn: [77, -51], kw: [77, -24], ke: [77, 3], ks: [77, 29], termini: [77, 53], fn: [63.5, -53.4], fs: [63.5, 52.4],
      wl: W(-34), ql: [-34.6, -37], cl: W(-6), qm: [-33.6, -6], hl: [-61.4, -6]
    },
    streets: [
      { name: 'Connaught Road', rank: 1, pave: 9, front: 3.55, pts: ['gateN', W(-66), 'bW1', 'wl', 'cw', 'cl', 'cc', 'wheel', 'cs', 'bW2', W(64), 'gateS'] },
      { name: 'Des Voeux Road', rank: 1, pave: 9, front: 3.55, pts: ['gS', 'qs'] },
      { name: 'Hollywood Road', pave: 9, pts: ['gateNW', 'hn', 'buddha', 'hw'] }, { name: 'Hollywood Road', pave: 9, front: 3.55, pts: ['hw', 'hl', 'hc', [-62.6, 23], 'hs', [-60, 47], 'airport'] },
      { name: 'Eastern Street', pave: 9, front: 3.55, pts: ['hn', 'qn', 'bW1'] },
      { name: 'Hennessy Road', rank: 1, pave: 10, front: 3.55, pts: ['hs', 'gW'] }, { name: 'Harcourt Road', rank: 1, pave: 10, front: 3.55, pts: ['gE', 'cs'] },
      { name: 'Causeway Road', pave: 9, front: 3.55, pts: ['airport', 'qs', 'bW2'] },
      { name: 'Peak Road', pave: 9, front: 3.55, pts: ['gateW', 'peak', [-79.4, 23], [-73, 33.5], 'hs'] }, { name: 'Magazine Gap Road', pave: 9, front: 3.55, pts: ['hc', 'peak'] }, { name: 'Repulse Bay Road', pave: 9, front: 3.55, pts: ['hs', 'gateSW'] },
      { name: 'Salisbury Road', rank: 1, pave: 9, front: 3.55, pts: ['gateQn', E(-66), 'bE1', E(-38), 'tn', E(-10), 'tst', E(16), 'hung', E(40), 'bE2', E(64), 'gateQs'] },
      { name: 'Boundary Street', pave: 9, front: 3.55, pts: ['bE1', 'nn', 'fn', 'kn', 'gateNE'] },
      { name: 'Mody Road', pave: 9, front: 3.55, pts: ['ke', 'gateE'] },
      { name: 'Cheong Wan Road', pave: 9, front: 3.55, pts: ['bE2', 'ns', 'fs', 'termini'] },
      { name: 'Chatham Road', pave: 9, front: 3.55, pts: ['kn', [78.4, -38], 'kw', [76, -10], 'ke', [78, 16], 'ks', [76.4, 41], 'termini', 'gateSE'] },
      /* The main street of Kowloon: a strip of green with tall lamps between the two directions, buses and taxis waiting at the kerb, the ring line above it */
      { name: 'Nathan Road', rank: 1, pave: 9, main: true, pts: ['nn', [46.4, -38], 'jordan', [47.7, -10], 'yau', [46.3, 16], 'nr', [47.5, 40], 'ns'] },
      /* Alleys for cars, one lane and one way under the boards: down from Hollywood Road, up to it again, and from the harbour across Nathan Road */
      { name: 'Wellington Street', pave: 5, alley: true, pts: ['buddha', [-48, -38], 'ql', [-22, -36], 'wl'] }, { name: 'Stanley Street', pave: 5, alley: true, pts: ['cl', [-22, -6.6], 'qm', [-48, -5.4], 'hl'] },
      { name: 'Peking Road', pave: 5, alley: true, pts: ['tst', [33, 3.6], 'yau', [62, 2.6], 'ke'] },
      { name: 'West Kowloon Corridor', rank: 1, pave: 0, air: 3.7, pts: ['fn', [63.5, -38], [62.6, -10], [64.2, 16], [63.5, 40], 'fs'] },
      { name: 'Western Harbour Bridge', pave: 0, bridge: true, pts: ['bW1', 'bE1'] }, { name: 'Eastern Harbour Bridge', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Causeway Circle', pave: 10, ring: 'piazza', c: P, pts: ['gE', 'gW', 'gS'] },
      /* The heart of the town belongs to those who walk, as in Central, Mong Kok and Tsim Sha Tsui: cars go round it on the quays, Hollywood Road and Chatham Road, and are left there.
         foot = from the middle to the houses: 4 where the ring line runs over it, about 2.7 in a lane. Lanes cut each block in two, so that houses stand back to back. */
      { name: "Queen's Road", foot: 4, pts: ['qn', 'ql', 'qw', 'qm', 'qc'] }, { name: 'Theatre Lane', foot: 2.8, pts: ['qc', [-34, 25.6]] },
      { name: 'Pottinger Street', foot: 2.6, pts: ['hw', 'qw'] }, { name: 'Chater Road', foot: 4, pts: ['qw', 'cw'] },
      { name: 'King\'s Road', foot: 3, pts: ['hc', 'monster', 'qc'] }, { name: 'Ice House Street', foot: 4, pts: ['qc', 'cc'] },
      { name: 'Tai Yuen Street', foot: 2.3, pts: [[-62.6, 23], [-48, 22.4], [-34, 21.6]] },
      { name: 'Jardine\'s Crescent', foot: 2.3, pts: [[-60, 46.4], [-47, 46.8], [-34, 46.4]] }, { name: 'Russell Street', foot: 2.3, pts: [[-34, 46.4], [-24, 46.2], W(47)] },
      { name: 'Sai Yeung Choi Street', foot: 2.5, pts: [[31.6, -38.4], [31, -31], [31.4, -24]] },
      { name: 'Jordan Road', foot: 4, pts: ['tn', 'jordan'] }, { name: 'Temple Street', foot: 2.8, pts: ['jordan', 'kw'] },
      { name: 'Austin Road', foot: 4, pts: ['hung', 'temple', 'nr'] }, { name: 'Granville Road', foot: 2.6, pts: ['nr', 'ks'] },
      { name: 'Ladies\' Market', foot: 2.3, pts: [E(-38), [32, -38.4], [46.4, -38]] }, { name: 'Woosung Street', foot: 2.3, pts: [E(-10), [32, -10.4], [47.7, -10]] }, { name: 'Shanghai Street', foot: 2.3, pts: [[47.7, -10], [62, -10.4], [76, -10]] },
      { name: 'Knutsford Terrace', foot: 2.3, pts: [[46.3, 16], [62, 16.4], [78, 16]] }, { name: 'Ashley Road', foot: 2.3, pts: [E(40), [31.6, 40.4], [47.5, 40]] }, { name: 'Lock Road', foot: 2.3, pts: [[47.5, 40], [62, 40.4], [76.4, 41]] }
    ],
    entrances: ['gateNW', 'gateN', 'gateQn', 'gateNE', 'gateE', 'gateSE', 'gateQs', 'gateS', 'gateSW', 'gateW', 'termini', 'airport'],
    bus: ['gE', 'cs', 'cc', 'cw', 'bW1', 'bE1', 'tn', 'tst', 'hung', 'bE2', 'bW2', 'qs', 'gS']
  };
}

/* ---------- colours ---------- */
const HK = { neon: ['#ff2f8e', '#19e3ff', '#3f7bff', '#ff2f8e', '#19e3ff', '#ff9a4a'], wall: ['#a9b3be', '#b9b7b1', '#96a3ae', '#b5a89c', '#a2afb2', '#aea2a4', '#c4c4c0'], glass: ['#1f5078', '#1f6272', '#33477e', '#44586c', '#234c68', '#2b3a5c'], steel: '#c6ced8', steelD: '#7f8a99', dark: '#2b3140', paver: '#b3b5ba', red: '#d8322a', jade: '#2f9e7c', roof: '#e0a02c', roofD: '#b9761e', bronze: '#8f7a52', bronzeL: '#b39a68', granite: '#a7a6a4' };
Object.assign(PLOTS, { peak: { w: 20, d: 16, rf: 4, rb: 4, tone: 'neon' }, wheel: { w: 17, d: 11, rf: 3.5, rb: 3, tone: 'neon' }, temple: { w: 17, d: 15, rf: 3.5, rb: 3, tone: 'incense' }, monster: { w: 20, d: 16, rf: 3, rb: 3, tone: 'neon' }, buddha: { w: 18, d: 17, rf: 4, rb: 5, tone: 'incense' } });
TONES.neon = { field: ['#8f929b', '#9b9ea6', '#a7aab2', '#b0b3ba', '#b9bcc3'], line: ['#8792a6', '#6f9fc0', '#58c6dc'], side: '#6c7079', top: ['#b4b7be', '#cfd2d8'], old: ['#a3a6ae', '#7f828c', '#9396a0'], fine: ['#bfc2c9', '#a0a3ac', '#adb0b8'], plain: true, weed: ['#7fbb57', '#92cc66'], rail: 'iron' };
TONES.incense = { field: ['#b7ae9f', '#beb5a6', '#c6beb0', '#cdc6b9', '#d3cdc1'], line: ['#a99c86', '#b77f5a', C.goldDark], side: '#8d8475', top: ['#cbc3b4', '#dcd6c9'], old: ['#c6bcab', '#a89e8d', '#b5ab9a'], fine: ['#d9d2c5', '#beb6a7', '#cac2b4'], plain: true, weed: ['#7fbb57', '#92cc66'], rail: 'stone' };
const SHINE = (k, g, fn) => k.lit(-1 - g, fn);          // gives light by night only
/* A sign on two triangles, seen from the front only: x, y = its middle */
const neon = (k, x, y, z, w, h, color, ry = 0, g = 1.5) => SHINE(k, g + (Math.floor(k.rand() * 60) + 1) / 4096, () => k.at(x, y, z, ry, () => k.pane(PANE.sign, [0, 0, 0], [w / 2, 0, 0], [0, h / 2, 0], color)));
/* ... and one that hangs out over the pavement, with writing on both sides */
function hangingSign(k, x, y, z, w, h, color) {
  k.box(x, y - h / 2 - 0.05, z + w / 2, 0.1, h + 0.1, w + 0.1, HK.dark); for (const e of [-1, 1]) neon(k, x + e * 0.062, y, z + w / 2, w, h, color, e * Math.PI / 2, 1.7); k.box(x, y + h / 2 - 0.12, z - 0.12, 0.05, 0.06, 0.3, HK.steelD); k.box(x, y - h / 2 + 0.1, z - 0.12, 0.05, 0.06, 0.3, HK.steelD);
}
/* The four sides of a tower from y0 up to y1, each a pane that shaders/panes.gdshaderinc fills with windows; w x d in plan */
function facade(k, kind, w, d, y0, y1, color, o = {}) {
  const n = Math.max(1, Math.ceil((y1 - y0) / 18)), h = (y1 - y0) / n, id = (o.old ? 905 + Math.floor(k.rand() * 70) : Math.floor(k.rand() * 900) + 1) / 4096 / 4;      /* from 901 on: large rooms, see panes.gdshaderinc */
  SHINE(k, 0.8 + id, () => { for (let i = 0; i < n; i++) for (const [f, half, off] of [[0, w, d], [1, d, w], [2, w, d], [3, d, w]]) k.at(o.x || 0, 0, o.z || 0, f * Math.PI / 2, () => k.pane(kind, [0, y0 + h * (i + 0.5), off / 2], [half / 2, 0, 0], [0, h / 2, 0], color)); });
}
/* A line of light up an edge or round a crown */
const tube = (k, x, y, z, w, h, d, color, g = 1.3) => SHINE(k, g, () => k.box(x, y, z, w, h, d, color));
const ring4 = (k, w, d, y, t, color, g) => { for (const e of [-1, 1]) { tube(k, 0, y, e * d / 2, w + t, t, t, color, g); tube(k, e * w / 2, y, 0, t, t, d - t, color, g); } };

/* ---------- houses ---------- */
const HK_OLD = ['#c6b199', '#a6bab2', '#c0a297', '#9fb1c2', '#c4bba2', '#b29eac', '#98b3b6', '#c0b7ab'];      /* the old houses are painted, as in Wan Chai and Sham Shui Po */
/* How high a house may be here: Central rises to the hill behind it, Kowloon is lower with a few giants; nothing may stand between the camera and a sight. */
function hkHeight(x, z, r) {
  const west = x < riverX(z), core = west ? Math.exp(-(((x + 24) / 22) ** 2) - ((z + 14) / 40) ** 2) : 0.45 * Math.exp(-(((x - 60) / 20) ** 2) - ((z + 36) / 30) ** 2) + 0.2;
  return hkClear(x, z, (west ? 8.8 : 7.8) + core * (22 + 24 * r) + (r > 0.3 ? (r - 0.3) * (west ? 15 : 18) : 0), 2.2);
}
/* What there is on a flat roof: a floor in the colour of its coating within a low wall, the hut over the stairs with light in its door, and in the free corners what people make of a roof:
   washing on lines, a garden under strings of bulbs, a table with a parasol, solar panels, coolers with their duct, tanks on a frame, a pitch, a basin (tall ones) */
const ROOF_BITS = [
  (k, a, b, R) => { for (const e of [-1, 1]) k.box(e * a * 0.46, 0, 0, 0.05, 0.86, b * 0.8, HK.steelD); for (let r = 0; r < 2; r++) for (let i = 0; i < 3; i++) if (R() < 0.85) k.box((i - 1) * a * 0.28, 0.4, (r - 0.5) * b * 0.55, a * 0.22, 0.42, 0.03, ['#f4f1ea', '#e0527a', '#2f8fae', '#f0b43a', '#5fae88', '#f4f1ea'][Math.floor(R() * 6)]); },
  (k, a, b, R) => { k.box(0, 0, 0, a, 0.05, b, '#6fae55'); for (const e of [-1, 1]) k.box(e * a * 0.42, 0, 0, a * 0.16, 0.2, b, '#8a5a44'); for (let i = 0; i < 4; i++) k.ball((i % 2 ? 1 : -1) * a * 0.42, 0.34, (i > 1 ? 1 : -1) * b * 0.24, 0.24, ['#5fae55', '#79c25f', '#e884c0', '#5fae55'][i], { detail: 0 }); k.box(0, 0.05, 0, a * 0.3, 0.16, 0.26, '#c79a63'); for (const e of [-1, 1]) k.box(e * a * 0.46, 0, -b * 0.46, 0.05, 1.05, 0.05, HK.steelD); k.lit(-1.9, () => { for (let i = 0; i < 5; i++) k.ball((i - 2) * a * 0.22, 0.9 + (i - 2) * (i - 2) * 0.035, -b * 0.46, 0.07, '#ffe2a0', { detail: 0 }); }); k.mark(0, 0.8, 0, '#ffcf8a', 0.7); },
  (k, a, b, R) => { const c = ['#d8433a', '#2f8fae', '#e8a02e', '#e0527a'][Math.floor(R() * 4)]; k.box(0, 0, 0, a, 0.04, b, '#b98a5c'); k.cyl(0, 0, 0, 0.03, 0.03, 1, 5, '#d8dce0'); k.hip(0, 0.95, 0, 1.1, 0.3, 1.1, c, {}); k.cyl(0, 0.3, 0, 0.26, 0.26, 0.04, 8, '#f4f1ea'); for (const e of [-1, 1]) k.box(e * 0.42, 0, 0, 0.2, 0.2, 0.24, '#5d4a3a'); k.lit(-2, () => k.ball(0, 0.42, 0, 0.07, '#ffd98a', { detail: 0 })); k.mark(0, 0.7, 0, '#ffb86a', 0.6); },
  (k, a, b) => { for (let i = 0; i < 2; i++) k.at(0, 0.24, (i - 0.5) * b * 0.52, 0, () => { k.box(0, 0, 0, a * 0.92, 0.05, b * 0.4, '#27456e', { rx: 0.42 }); k.box(0, 0.03, 0, a * 0.92, 0.03, 0.04, '#9fc4e0', { rx: 0.42 }); }); },
  (k, a, b) => { for (let i = 0; i < 2; i++) { const x = (i - 0.5) * a * 0.5; k.box(x, 0, 0, a * 0.36, 0.42, b * 0.5, '#d5d8dc'); k.cyl(x, 0.42, 0, 0.15, 0.15, 0.04, 7, HK.dark); } k.box(0, 0.1, b * 0.36, a * 0.95, 0.16, 0.16, '#aab0b8'); },
  (k, a, b, R) => { const t = R() < 0.5 ? ['#4f86a8', '#6fa3c0'] : ['#c9ced4', '#e6ebf0']; for (const x of [-0.26, 0.26]) for (const z of [-0.26, 0.26]) k.box(x, 0, z, 0.06, 0.4, 0.06, HK.steelD); k.cyl(0, 0.4, 0, 0.4, 0.4, 0.62, 8, t[0]); k.cyl(0, 1.02, 0, 0.08, 0.42, 0.14, 8, t[1]); k.box(a * 0.34, 0, 0, 0.07, 0.6, 0.07, '#a86a4a'); },
  (k, a, b) => { k.box(0, 0, 0, a, 0.03, b, '#3a7f78'); k.box(0, 0.03, 0, a * 0.86, 0.008, 0.05, '#f4f1ea'); for (const e of [-1, 1]) { k.box(e * a * 0.43, 0.03, 0, 0.05, 0.008, b * 0.86, '#f4f1ea'); k.box(e * a * 0.46, 0, 0, 0.05, 0.75, 0.05, HK.steelD); k.box(e * a * 0.43, 0.62, 0, 0.04, 0.3, 0.4, '#f4f1ea'); } },
  (k, a, b) => { k.box(0, 0, 0, a, 0.24, b, '#dfe4e9'); k.lit(0.14, () => k.box(0, 0.24, 0, a * 0.8, 0.015, b * 0.74, '#45c4e0')); for (const e of [-1, 1]) k.box(e * a * 0.24, 0.24, b * 0.5 + 0.16, 0.2, 0.09, 0.5, '#f4f1ea'); }
];
const ROOF_FLOOR = ['#77706f', '#6c7c7c', '#787e88', '#80756f', '#667486'];
function roofTop(k, w, d, y, R, tall) {
  const f = ROOF_FLOOR[Math.floor(R() * 5)], c = R(), a = Math.min(1.7, w * 0.4), b = Math.min(1.5, d * 0.36); k.slab([[-w / 2 + 0.06, -d / 2 + 0.06], [w / 2 - 0.06, -d / 2 + 0.06], [w / 2 - 0.06, d / 2 - 0.06], [-w / 2 + 0.06, d / 2 - 0.06]], y + 0.025, 0, f);
  for (const e of [-1, 1]) { k.box(e * (w / 2 - 0.05), y - 0.02, 0, 0.1, 0.24, d, '#c9ccd2'); k.box(0, y - 0.02, e * (d / 2 - 0.05), w, 0.24, 0.1, '#c9ccd2'); }
  /* the hut over the stairs */
  const hx = -w * 0.23, hz = -d * 0.22, hw = Math.min(1.5, w * 0.34), hd = Math.min(1.3, d * 0.34), hc = ['#d9d3c4', '#b9c4cc', '#d9b8a0'][Math.floor(c * 3)]; k.box(hx, y, hz, hw, 0.86, hd, hc); k.box(hx, y + 0.86, hz, hw + 0.14, 0.08, hd + 0.14, shadeHex(hc, 0.78)); k.lit(-0.3, () => k.box(hx + hw * 0.12, y + 0.04, hz + hd / 2 + 0.01, 0.3, 0.58, 0.03, '#ffd98a')); k.box(hx - hw * 0.25, y + 0.94, hz, 0.3, 0.22, 0.3, '#d5d8dc');
  const n = tall ? 8 : 7, o = Math.floor(R() * n), spots = [[w * 0.23, d * 0.23], [w * 0.24, -d * 0.24], [-w * 0.23, d * 0.25]]; spots.forEach(([x, z], i) => { if (i && (w < 2.2 || d < 2.2)) return; k.at(x, y + 0.03, z, 0, () => ROOF_BITS[(o + i * 3) % n](k, a, b, R)); });
  if (tall) { k.cyl(hx, y + 0.9, hz, 0.03, 0.08, 2.5, 5, HK.steel); SHINE(k, 2.4, () => k.ball(hx, y + 3.45, hz, 0.12, '#ff4a3a', { detail: 0 })); } else if (c > 0.55) { k.cyl(hx + hw * 0.3, y + 0.9, hz, 0.02, 0.03, 0.9, 4, HK.steelD); k.box(hx + hw * 0.3, y + 1.6, hz, 0.5, 0.03, 0.03, HK.steelD); k.box(hx + hw * 0.3, y + 1.42, hz, 0.34, 0.03, 0.03, HK.steelD); }
}
/* Shops along the pavement, their light, and signs over them */
function hkShops(k, w, z, R, row) {
  const n = Math.max(1, Math.round(w / 1.7)), b = w / n; for (let i = 0; i < n; i++) { const x = -w / 2 + b * (i + 0.5); k.lit(dusk(0.02, 0.4), () => k.pane(PANE.shop, [x, 0.85, z + 0.02], [b / 2 - 0.08, 0, 0], [0, 0.72, 0], ['#8a2f3a', '#1f5a6a', '#3a3f6a', '#6a4a24', '#23594a'][Math.floor(R() * 5)])); }
  k.mark(0, 1.2, z + 1, ['#ffb87a', '#ff5fa8', '#ff5fa8', '#4fd8ff'][Math.floor(R() * 4)], 0.95); k.box(0, 1.62, z + 0.32, w, 0.1, 0.7, '#d7dade'); k.box(0, 1.5, z + 0.64, w, 0.13, 0.06, HK.steelD);
}
function hkHouse(k, R0, w, d, fl, row) {
  const e = k.m.elements, X = e[12], Z = e[14], R = diceFor(k, 0, 0), ry = Math.atan2(e[8], e[10]), shy = Math.sin(ry) + Math.cos(ry) < -0.3, west = X < riverX(Z), r = R(), neonOf = () => HK.neon[Math.floor(R() * HK.neon.length)], z = d / 2;
  let H = X > 300 ? (Math.round((X - 400) / 37) % 2 ? 11.6 : 6.2) : hkHeight(X, Z, R()); if (shy) H = Math.min(H, 4.4 + r * 2.8); H = Math.max(3.3, Math.round((H - 1.9) / STOREY) * STOREY + 1.9);
  const kind = H > 11 && r < 0.72 ? 'glass' : H > 6.5 ? (r < 0.45 ? 'flats' : 'glass') : 'old', old = k.rand; k.rand = R; const wall = kind === 'old' ? HK_OLD[Math.floor(R() * HK_OLD.length)] : HK.wall[Math.floor(R() * HK.wall.length)];
  k.box(0, 0, 0, w, 1.9, d, kind === 'glass' ? '#8b93a2' : kind === 'old' ? shadeHex(wall, 0.86) : wall); hkShops(k, w - 0.1, z, R, row); if (shy) k.at(0, 0, 0, Math.PI, () => hkShops(k, w - 0.1, z, R, row));      // the block is thin: its back looks onto the next street
  if (kind === 'old') {
    const y = 1.9, tone = wall, trim = shadeHex(tone, 1.14); facade(k, PANE.flats, w, d, y, H, tone, { old: true }); k.box(0, H - 0.02, 0, w + 0.12, 0.3, d + 0.12, trim);
    /* a tong lau: a rounded bay of balconies in the middle, each with its own colour of washing, and coolers on the wall */
    if (!shy && w > 2.4) { const b = Math.min(1.9, w * 0.5), q = [HK_OLD[Math.floor(R() * HK_OLD.length)], '#f2ede2', '#3f8f8a', '#d8433a']; for (let f = y + STOREY; f < H - 0.5; f += STOREY) { k.box(0, f - 0.05, z + 0.24, b, 0.07, 0.5, trim); k.box(0, f + 0.02, z + 0.47, b, 0.24, 0.04, q[Math.floor(R() * 4)]); k.box((R() < 0.5 ? -1 : 1) * (b / 2 + 0.26), f + 0.05, z + 0.1, 0.32, 0.22, 0.2, '#dfe2e6'); } }
    /* the back as one knows it: pipes from the roof down to the lane, coolers beside the windows, washing on poles */
    if (shy) { for (const s of [-1, 1]) k.box(s * (w / 2 - 0.3), 1.75, -z - 0.07, 0.11, H - 1.6, 0.11, s > 0 ? '#c9ced4' : '#a86a4a'); for (let f = y + 0.6, i = 0; f < H - 0.3; f += STOREY / 2, i++) { k.box((i % 2 ? 1 : -1) * w * (0.12 + R() * 0.16), f - 0.36, -z - 0.13, 0.36, 0.22, 0.24, '#dfe2e6'); if (R() < 0.6) { const x = (i % 2 ? -1 : 1) * w * 0.2; k.box(x, f + 0.02, -z - 0.45, 0.04, 0.04, 0.9, HK.steelD); for (let j = 0; j < 3; j++) k.box(x, f - 0.26, -z - 0.24 - j * 0.24, 0.03, 0.28, 0.2, ['#d8433a', '#f2ede2', '#3f7fc0', '#f0b43a', '#5fae88'][Math.floor(R() * 5)]); } } }
    /* and on some roofs a big sign on its frame, that shines over the street */
    if (!shy && w > 2.6 && R() < 0.4) { const c = neonOf(), W = w * 0.78; for (const s of [-1, 1]) k.beam([s * W * 0.42, H + 0.28, z - 0.9], [s * W * 0.42, H + 1.9, z - 0.35], 0.07, HK.steelD); k.box(0, H + 0.62, z - 0.34, W, 1.5, 0.08, HK.dark); SHINE(k, 0.95 + Math.floor(R() * 60) / 4096, () => k.pane(PANE.screen, [0, H + 1.37, z - 0.29], [W / 2 - 0.08, 0, 0], [0, 0.67, 0], c)); } k.slab([[-w / 2 + 0.1, -d / 2 + 0.1], [w / 2 - 0.1, -d / 2 + 0.1], [w / 2 - 0.1, d / 2 - 0.1], [-w / 2 + 0.1, d / 2 - 0.1]], H + 0.29, 0, '#8f949c'); roofTop(k, w, d, H + 0.28, R, false);
    if (!shy || r < 0.5) { const c = neonOf(), tall = Math.min(2.6, H - 2.2); if (tall > 1.2) hangingSign(k, (R() - 0.5) * (w - 0.8), 1.95 + tall / 2, z + 0.12, 0.62, tall, c); neon(k, 0, 1.98, z + 0.68, w * 0.72, 0.5, neonOf()); }
  } else if (kind === 'flats') {
    /* a cross of flats: a slab with a deeper one through it */
    const a = w - 0.25, b = d - 0.35; facade(k, PANE.flats, a, b * 0.72, 1.9, H, wall); facade(k, PANE.flats, a * 0.56, b, 1.9, H + 0.8, shadeHex(wall, 0.93)); k.slab([[-a / 2, -b * 0.36], [a / 2, -b * 0.36], [a / 2, b * 0.36], [-a / 2, b * 0.36]], H, 0, '#989da6'); k.box(0, H + 0.76, 0, a * 0.56 + 0.1, 0.16, b + 0.1, HK.steel);
    k.slab([[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]], 1.91, 0, '#9aa0a8'); roofTop(k, a * 0.5, b * 0.8, H + 0.9, R, H > 14); const c = neonOf(); if (!shy) { neon(k, 0, 1.98, z + 0.68, w * 0.7, 0.5, c); if (R() < 0.7) hangingSign(k, (R() < 0.5 ? -1 : 1) * (w / 2 - 0.35), 3.7, z + 0.12, 0.72, 3, neonOf()); }
    if (R() < 0.5) for (const s of [-1, 1]) tube(k, s * a * 0.28, 1.9, b / 2 + 0.02, 0.09, H - 1.1, 0.09, c, 0.9);
  } else {
    const glass = HK.glass[Math.floor(R() * HK.glass.length)], c = neonOf(), a = w - 0.4, b = d - 0.45, top = R(), steps = H > 13 && top < 0.45; k.slab([[-w / 2, -d / 2], [w / 2, -d / 2], [w / 2, d / 2], [-w / 2, d / 2]], 1.91, 0, '#9aa0a8');
    const Y = steps ? 1.9 + Math.round((H - 1.9) * 0.62 / STOREY) * STOREY : H; facade(k, PANE.tower, a, b, 1.9, Y, glass); k.box(0, Y, 0, a + 0.08, 0.14, b + 0.08, HK.steel);
    if (steps) { facade(k, PANE.tower, a * 0.7, b * 0.7, Y + 0.14, H, glass); k.box(0, H, 0, a * 0.7 + 0.08, 0.14, b * 0.7 + 0.08, HK.steel); ring4(k, a, b, Y + 0.12, 0.09, c, 1.2); }
    const A = steps ? a * 0.7 : a, B = steps ? b * 0.7 : b;
    /* the crown: a slanted blade, a lantern of light, fins, or a round helipad */
    if (top < 0.28) { for (const s of [-1, 1]) k.box(s * (A / 2 - 0.06), H + 0.14, 0, 0.12, 1.5, B * 0.9, HK.steel); k.box(0, H + 0.14, 0, A - 0.5, 1.06, B * 0.6, HK.dark); neon(k, 0, H + 0.74, B * 0.3 + 0.02, Math.min(A - 0.7, 2.6), 0.72, c, 0, 1.5); neon(k, A / 2 + 0.01, H + 0.8, 0, B * 0.6, 0.8, c, Math.PI / 2, 1.5); k.box(0, H + 1.2, 0, A - 0.4, 0.1, B * 0.66, HK.steelD); for (const e of [-1, 1]) k.box(e * A * 0.18, H + 1.3, 0, A * 0.22, 0.24, B * 0.4, '#8f98a4'); }
    else if (top < 0.6) { k.slab([[-A / 2, -B / 2], [A / 2, -B / 2], [A / 2, B / 2], [-A / 2, B / 2]], H + 0.14, 0, '#7c8494'); const q = [[-A / 2, B / 2], [A / 2, B / 2], [A / 2, -B / 2], [-A / 2, -B / 2]].map(([x, y]) => [x, y]); const hi = 2.2, P = (i, y) => [q[i][0], y, q[i][1]]; SHINE(k, 0.8 + (Math.floor(R() * 900) + 1) / 16384, () => k.pane(PANE.tower, [0, H + 0.07 + hi / 2, 0], [A / 2, 0, 0], [0, hi / 2 - 0.07, -B / 2], shadeHex(glass, 1.06))); k.raw([...P(1, H + 0.14), ...P(2, H + 0.14), ...P(2, H + hi), ...P(0, H + 0.14), ...P(3, H + hi), ...P(3, H + 0.14)], shadeHex(glass, 1.2)); k.raw([...P(2, H + 0.14), ...P(3, H + 0.14), ...P(3, H + hi), ...P(2, H + 0.14), ...P(3, H + hi), ...P(2, H + hi)], shadeHex(glass, 0.8)); tube(k, 0, H + hi - 0.04, -B / 2, A, 0.1, 0.1, c); }
    else if (top < 0.8 && Math.min(A, B) > 2.2) { roofTop(k, A, B, H + 0.14, R, true); }
    else if (top < 0.9) {      /* a place for helicopters: a dark plate, a thin ring, an H, small lights round the edge */
      const q = Math.min(A, B) * 0.5; k.cyl(0, H + 0.14, 0, q * 0.55, q * 0.8, 0.7, 10, HK.steelD); k.cyl(0, H + 0.84, 0, q, q, 0.12, 14, '#3d4552'); k.torus(0, H + 0.965, 0, q * 0.7, 0.035, 18, '#dfe5eb'); for (const e of [-1, 1]) k.box(e * q * 0.2, H + 0.96, 0, q * 0.1, 0.015, q * 0.62, '#dfe5eb'); k.box(0, H + 0.96, 0, q * 0.34, 0.015, q * 0.1, '#dfe5eb'); SHINE(k, 2, () => { for (let i = 0; i < 6; i++) k.box(Math.cos(i * 1.047) * q * 0.94, H + 0.95, Math.sin(i * 1.047) * q * 0.94, 0.07, 0.06, 0.07, i % 2 ? '#ff4a4a' : '#e6f6ff'); });
    } else {                   /* the machines of the house behind louvres, with a slim line of light along the wall round them */
      k.slab([[-A / 2, -B / 2], [A / 2, -B / 2], [A / 2, B / 2], [-A / 2, B / 2]], H + 0.15, 0, '#6a7280'); k.box(0, H + 0.14, 0, A * 0.72, 0.7, B * 0.66, '#59626f'); for (let i = 0; i < 4; i++) k.box(0, H + 0.24 + i * 0.15, 0, A * 0.73, 0.05, B * 0.68, '#8f98a4'); for (const e of [-1, 1]) { k.cyl(e * A * 0.17, H + 0.84, 0, Math.min(A, B) * 0.13, Math.min(A, B) * 0.13, 0.14, 9, '#b9c0c9'); k.cyl(e * A * 0.17, H + 0.98, 0, Math.min(A, B) * 0.1, Math.min(A, B) * 0.1, 0.01, 9, HK.dark); } ring4(k, A, B, H + 0.2, 0.06, c, 1.1);
    }
    /* light up the corners, and a wall of light over the shops */
    const mode = R(); if (mode < 0.62) for (const [x, y] of mode < 0.3 ? [[-1, 1], [1, 1], [1, -1]] : [[1, 1]]) tube(k, x * a / 2, 1.9, y * b / 2, 0.1, Y - 1.9, 0.1, c); else if (mode < 0.8) for (let y = 4; y < Y - 1; y += 3.12) ring4(k, a, b, y, 0.07, c, 1);
    if (!shy && w > 3 && R() < 0.45 && H > 7) SHINE(k, 0.95 + Math.floor(R() * 60) / 4096, () => k.pane(PANE.screen, [0, 3.7, b / 2 + 0.06], [a * 0.38, 0, 0], [0, 1.4, 0], c)); else neon(k, 0, 1.98, z + 0.68, w * 0.6, 0.46, neonOf());
  }
  const walk = w > 1.8 && walkBefore(k, z); if (walk) laneSigns(k, z, w, H, R, walk); else if (!shy && w > 2.2 && H > 6.6 && R() < 0.42) overSign(k, z, 5 + R() * Math.min(2.2, H - 6.6), R, H);
  k.rand = old;
}

/* ---------- the sights: five looks each, front to +z ---------- */
/* Palms, bauhinias, a planter: what grows here */
function bauhinia(k, x, z, s = 1, y = 0.02) { return k.at(x, y, z, k.rand() * 6, () => { k.beam([0, 0, 0], [0.12, 1.2, 0], 0.2, '#6d5647'); k.beam([0.12, 1.1, 0], [0.6, 1.8, 0.1], 0.11, '#6d5647'); k.wave(0.03, () => { k.ball(0, 2.05, 0, 0.92, '#5fae55', { sy: 0.8 }); k.ball(0.66, 1.9, 0.25, 0.62, '#d85fa8', { sy: 0.75, detail: 0 }); k.ball(-0.5, 2.35, -0.2, 0.58, '#e884c0', { sy: 0.75, detail: 0 }); k.ball(-0.55, 1.75, 0.3, 0.5, '#79c25f', { detail: 0 }); }); }, s); }
function planter(k, x, z, w, d, y = 0.12) { k.box(x, y, z, w, 0.42, d, '#8d929c'); const n = Math.max(2, Math.round(w / 0.6)); k.wave(0.015, () => { for (let i = 0; i < n; i++) k.ball(x - w / 2 + (i + 0.5) * w / n, y + 0.56, z, 0.3, i % 3 === 1 ? '#e884c0' : i % 2 ? '#79c25f' : '#5fae55', { detail: 0, sy: 0.8 }); }); }
/* A slim post with a line of light */
function lightPost(k, x, z, h, color, y = 0.12) { k.box(x, y, z, 0.22, h, 0.22, HK.steelD); tube(k, x, y + 0.3, z + 0.12, 0.08, h - 0.4, 0.03, color, 1.4); k.mark(x, y + h * 0.7, z, color, 0.7); }

/* Peak Tower: the open bowl on its two legs, and the Peak Tram that climbs up behind it */
function buildPeak(k, s, out) {
  plaza(k, 'peak', s); const wall = [0, '#a39f98', '#bcb9b3', '#cfd3d8', '#dfe4e9', '#f1f4f7'][s], glass = s >= 4 ? '#2f7fae' : '#4a6f86', glow = s >= 5 ? '#19e3ff' : '#ffd9a0', z0 = -1.8;
  k.box(0, 0.1, z0, 12.4, 0.5, 7.2, '#a3a8b2'); for (let i = 0; i < 3; i++) k.box(0, 0.1 + i * 0.17, z0 + 4.4 - i * 0.35, 5, 0.17, 0.7, '#a4a8b0');
  if (s === 1) { for (const e of [-1, 1]) { k.box(e * 3.6, 0.6, z0, 1.7, 3.1, 4.2, wall); for (const y of [1.6, 2.7]) k.box(e * 3.6, y, z0 + 2.12, 1.2, 0.5, 0.04, HK.dark); } k.box(-1.6, 3.7, z0, 5.8, 0.4, 4.4, wall, { rz: -0.05 }); for (const x of [-5.6, -2, 1.6, 5.2]) k.box(x, 0.1, z0 + 3.4, 0.1, 5.4, 0.1, '#7a5238'); for (const y of [2, 4]) k.box(-0.2, y, z0 + 3.4, 11, 0.1, 0.34, '#b98a5c'); k.rubble(4.6, 3.6, 1.5, 9, '#a3a8b2'); k.bush(-6.6, 2.6, 1); out.h = 6.4; return; }
  const H = [0, 0, 4.4, 5.4, 6, 6.4][s];
  /* legs and the hall between them */
  for (const e of [-1, 1]) { k.box(e * 3.5, 0.6, z0, 1.9, H - 0.6, 4.6, wall); facade(k, PANE.tower, 1.94, 4.64, 1.2, H - 0.4, glass, { x: e * 3.5, z: z0 }); }
  k.box(0, 0.6, z0 - 0.5, 5.2, 2.5, 3.2, wall); k.lit(-0.06, () => k.pane(PANE.shop, [0, 1.6, z0 + 1.12], [2.3, 0, 0], [0, 0.95, 0], '#3a4f63')); neon(k, 0, 3.5, z0 + 1.15, 4.4, 0.62, s >= 4 ? '#ffb01f' : '#ff4a3a');
  /* the bowl: wide above, narrow below, both ends turned up */
  const N = 12, W = 7.4, prof = (t) => H + 2.3 * Math.abs(t) ** 2.4, top = H + 3.1, D = 2.9; const P = (i, y, z) => [(-1 + 2 * i / N) * W * (y > top - 0.01 ? 1.04 : 1), y, z0 + z];
  for (let i = 0; i < N; i++) { const a = prof(-1 + 2 * i / N), b = prof(-1 + 2 * (i + 1) / N); for (const f of [1, -1]) { const q = [P(i, a, f * D), P(i + 1, b, f * D), P(i + 1, top, f * D), P(i, top, f * D)], r = f > 0 ? q : [q[1], q[0], q[3], q[2]]; k.raw([...r[0], ...r[1], ...r[2], ...r[0], ...r[2], ...r[3]], wall); } k.raw([...P(i, a, -D), ...P(i + 1, b, -D), ...P(i + 1, b, D), ...P(i, a, -D), ...P(i + 1, b, D), ...P(i, a, D)], shadeHex(wall, 0.72)); }
  for (const e of [-1, 1]) { const i = e < 0 ? 0 : N, a = prof(e), q = [P(i, a, D * e), P(i, a, -D * e), P(i, top, -D * e), P(i, top, D * e)]; k.raw([...q[0], ...q[1], ...q[2], ...q[0], ...q[2], ...q[3]], wall); }
  SHINE(k, 0.8 + 77 / 16384, () => { for (const f of [0, Math.PI]) k.at(0, 0, z0, f, () => k.pane(PANE.tower, [0, top - 0.72, D + 0.03], [W * 0.9, 0, 0], [0, 0.52, 0], glass)); });
  k.box(0, top, z0, W * 2.08, 0.16, D * 2 + 0.1, '#8d929c'); for (const f of [1, -1]) k.rail(-W, z0 + f * D, W, z0 + f * D, top + 0.1, 0.55, HK.steel, { gap: 1.2, post: 0.06, cap: 0.06, capW: 0.08 });
  if (s >= 3) { k.box(0, top + 0.16, z0 - 0.4, 5, 1, 2.4, wall); facade(k, PANE.tower, 5.04, 2.44, top + 0.3, top + 1.1, glass, { z: z0 - 0.4 }); k.box(0, top + 1.16, z0 - 0.4, 5.5, 0.14, 2.9, HK.steel); for (const x of [-5.4, 5.4]) { k.box(x, top + 0.16, z0, 0.1, 1.2, 0.1, HK.steelD); k.cyl(x, top + 1.3, z0, 0, 1, 0.36, 8, x < 0 ? '#ff9a3a' : '#e8553f'); } }
  if (s >= 4) { for (const f of [1, -1]) for (let i = 0; i < N; i++) { const a = P(i, prof(-1 + 2 * i / N) + 0.08, f * (D + 0.05)), b = P(i + 1, prof(-1 + 2 * (i + 1) / N) + 0.08, f * (D + 0.05)); SHINE(k, 1.4, () => k.beam(a, b, 0.11, glow)); } for (const x of [-7.8, 7.8]) lightPost(k, x, 5.4, 2.2, glow); }
  if (s >= 5) { for (const e of [-1, 1]) { k.cyl(e * W * 0.98, top + 0.1, z0, 0.05, 0.12, 3, 6, HK.steel); SHINE(k, 2.2, () => k.ball(e * W * 0.98, top + 3.2, z0, 0.2, '#ff2f8e', { detail: 0 })); } ring4(k, 5.5, 2.9, top + 1.32, 0.1, '#ff2f8e', 1.4); }
  /* the tram: a steep track beside the tower with a car on it */
  const x = 8.4; for (let i = 0; i < 9; i++) k.box(x, 0.12 + i * 0.36, 1.6 - i * 0.85, 1.5, 0.12, 0.24, '#6d5a48'); for (const e of [-0.45, 0.45]) k.beam([x + e, 0.3, 2.1], [x + e, 3.5, -5.6], 0.1, HK.steelD); k.at(x, 1.42, -0.8, 0, () => { k.box(0, 0.12, 0, 1.3, 0.62, 2.8, s >= 4 ? '#1f7a4a' : HK.red); k.lit(-0.1, () => { for (const e of [-1, 1]) k.box(e * 0.62, 0.74, 0, 0.04, 0.5, 2.6, '#a8d8e8'); k.box(0, 0.74, 1.38, 1.1, 0.5, 0.04, '#a8d8e8'); }); k.box(0, 0.74, 0, 1.2, 0.52, 2.7, '#e9e2cf'); k.box(0, 1.26, 0, 1.36, 0.12, 2.9, '#f1efe6'); }, 1, 0.4);
  planter(k, -7.2, 3.4, 2.6, 0.8); bauhinia(k, -8.4, -5, 1); bauhinia(k, -8.6, 0.6, 0.85); if (s >= 3) { k.bench(-3.6, 5.2, 0); k.bench(3.6, 5.2, 0); planter(k, 5.8, 3.4, 2.2, 0.8); } out.h = top + (s >= 5 ? 4 : 2.2);
}

/* The wheel at the harbour: twenty round cabins */
function buildWheel(k, s, out) {
  plaza(k, 'wheel', s); const steel = [0, '#8f8a86', '#b9bec6', '#d8dee5', '#eef2f6', '#ffffff'][s], R = [0, 5.2, 5.6, 6, 6.3, 6.6][s], Y = R + 1.7, c = ['', '', '#ffd9a0', '#ffd9a0', '#19e3ff', '#ff2f8e'][s];
  k.box(0, 0.1, -0.4, 9.4, 0.34, 4.8, '#a3a8b2'); for (const f of [-1, 1]) for (const e of [-1, 1]) { k.beam([e * 3.4, 0.4, -0.4 + f * 1.9], [0, Y, -0.4 + f * 0.75], 0.34, steel); k.box(e * 3.4, 0.4, -0.4 + f * 1.9, 0.9, 0.3, 0.9, HK.steelD); } k.cyl(0, Y, -1.35, 0.42, 0.42, 1.9, 10, HK.steelD, { rx: Math.PI / 2 });
  const n = s === 1 ? 12 : 20, wheel = (q) => {
    for (const z of [-0.3, 0.3]) { q.torus(0, 0, z, R, 0.08, 32, steel, { rx: Math.PI / 2 }); if (s >= 2) q.torus(0, 0, z, R * 0.86, 0.045, 28, steel, { rx: Math.PI / 2 }); }
    for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, x = Math.cos(a), y = Math.sin(a); if (s === 1 && i % 5 === 2) continue; q.beam([x * 0.3, y * 0.3, 0], [x * R, y * R, i % 2 ? 0.3 : -0.3], 0.045, steel); q.beam([x * R, y * R, -0.3], [x * R, y * R, 0.3], 0.07, steel); if (s === 1 && i % 3) continue; q.lit(s >= 3 ? 0.18 : 0, () => q.ball(x * (R + 0.42), y * (R + 0.42), 0, 0.42, s >= 5 ? HK.neon[i % 5] : s >= 3 ? (i % 2 ? '#d8f1ff' : '#ffffff') : '#c9cdd2', { detail: 0 })); }
    if (s >= 3) SHINE(q, 1.5, () => { for (const z of [-0.36, 0.36]) q.torus(0, 0, z, R * 0.93, 0.06, 32, c, { rx: Math.PI / 2 }); if (s >= 5) for (let i = 0; i < n; i += 2) { const a = i / n * Math.PI * 2; q.beam([Math.cos(a) * 1.1, Math.sin(a) * 1.1, 0.34], [Math.cos(a) * R * 0.84, Math.sin(a) * R * 0.84, 0.34], 0.07, '#8a5bff'); } }); q.cyl(0, 0, -0.5, 0.55, 0.55, 1, 12, s >= 5 ? C.gold : HK.steel, { rx: Math.PI / 2 });
  };
  if (s === 1) k.at(0, Y, -0.4, 0, () => wheel(k), 1, 0, 0.3); else spinner(k, out, 0, Y, -0.4, 0, 0.09, wheel);
  /* where one gets on */
  if (s >= 2) { k.box(0, 0.44, 1.9, 5, 0.2, 1.6, HK.steel); for (const x of [-2.4, 2.4]) k.box(x, 0.6, 2.4, 0.1, 1.9, 0.1, HK.steelD); k.box(0, 2.5, 2, 5.4, 0.12, 1.8, s >= 4 ? '#2f7fae' : '#6a7f92'); neon(k, 0, 2.92, 2.92, 3.6, 0.62, s >= 4 ? '#ff2f8e' : '#ffb01f'); k.box(0, 2.6, 2.84, 3.8, 0.7, 0.1, HK.dark); }
  else { k.rubble(-5, 2, 1.4, 8, '#8f8a86'); k.box(5.6, 0.1, 1.6, 1.6, 1.1, 0.9, '#b98a5c'); }
  if (s >= 3) { for (const x of [-6.6, 6.6]) { k.box(x, 0.12, -1.6, 2, 1.7, 1.8, '#f1efe6'); k.lit(-0.05, () => k.pane(PANE.shop, [x, 1, -0.68], [0.85, 0, 0], [0, 0.6, 0], x < 0 ? '#b8323f' : '#1f6a8a')); k.box(x, 1.82, -1.4, 2.3, 0.12, 2.4, x < 0 ? HK.red : '#19a3c0'); } planter(k, -5.4, 3.2, 2.6, 0.7); planter(k, 5.4, 3.2, 2.6, 0.7); }
  if (s >= 4) for (const x of [-7.4, 7.4]) lightPost(k, x, 4.2, 2.6, c); else bauhinia(k, -7, -3.6, 0.8); out.h = Y + R + 1.4;
}

/* A temple hall: red columns, golden double roof with raised ends, green beams */
function hkHall(k, x, z, w, d, h, s, tiers = 2) {
  const roof = [0, '#8a7358', '#a8803c', '#cf9430', HK.roof, '#f0b43a'][s], red = [0, '#8a5a50', '#a8483c', '#c03c30', HK.red, '#e8402f'][s]; k.box(x, 0.12, z, w + 1.4, 0.7, d + 1.4, '#c9c6bd'); k.box(x, 0.82, z, w + 1, 0.1, d + 1, '#dcd9d0'); k.box(x, 0.9, z - 0.4, w - 0.6, h, d - 1.2, s >= 3 ? '#a8382c' : '#93655a');
  const n = Math.max(3, Math.round(w / 1.7)); for (let i = 0; i <= n; i++) for (const e of [-1, 1]) k.cyl(x - w / 2 + w * i / n, 0.9, z + e * d / 2, 0.17, 0.2, h, 7, red); for (let i = 0; i < n; i++) { const a = x - w / 2 + w * (i + 0.5) / n; k.lit(s >= 3 ? dusk(0.02, 0.4) : 0, () => k.pane(PANE.lattice, [a, 0.9 + h * 0.42, z + d / 2 - 0.98], [w / n / 2 - 0.2, 0, 0], [0, h * 0.4, 0], '#8a4a24')); }
  k.box(x, 0.9 + h - 0.34, z + d / 2, w + 0.3, 0.32, 0.22, s >= 3 ? HK.jade : '#5f7a6a'); if (s >= 4) for (let i = 0; i < n; i++) k.box(x - w / 2 + w * (i + 0.5) / n, 0.9 + h - 0.3, z + d / 2 + 0.13, 0.5, 0.22, 0.03, C.gold);
  let y = 0.9 + h; for (let t = 0; t < tiers; t++) { const q = 1 - t * 0.3, last = t === tiers - 1; k.jroof(x, y, z, (w + 2.6) * q, (d + 2.4) * q, last ? 1.5 : 0.95, roof, { trim: s >= 4 ? HK.jade : HK.roofD, ridge: last ? w * 0.42 : w * 0.6, under: red, up: 0.5, tip: s >= 4 ? C.gold : undefined }); y += last ? 1.5 : 0.8; if (!last) { k.box(x, y, z, w * 0.72, 0.8, d * 0.6, red); y += 0.75; } }
  return y;
}
/* Wong Tai Sin: gate, courtyard with incense, main hall */
function buildTemple(k, s, out) {
  plaza(k, 'temple', s); const red = s >= 3 ? HK.red : '#9a5a4e';
  if (s === 1) { k.box(0, 0.12, -2.6, 10, 0.7, 6, '#a8a49a'); for (const [x, h] of [[-4, 2.4], [-1.4, 1.2], [1.6, 2.7], [4, 1.8]]) k.cyl(x, 0.82, -0.2, 0.17, 0.2, h, 7, '#8a5a50'); k.box(0.4, 0.82, -3.8, 7.4, 2, 2.6, '#93655a'); k.at(0.4, 2.9, -3.8, 0, () => k.jroof(0, 0, 0, 9, 4.6, 1.2, '#8a7358', { up: 0.4 }), 1, 0, 0.07); k.rubble(-5.6, 2.6, 1.7, 10, '#8a7358'); k.bush(6.4, 1.6, 1.2); k.bush(-6.6, -4.4, 1.3); out.h = 5.6; return; }
  const y = hkHall(k, 0, -3, 9.4, 4.6, 2.5, s); if (s >= 3) for (const e of [-1, 1]) hkHall(k, e * 6.9, 0.4, 1.9, 2.6, 1.5, s, 1);
  for (let i = 0; i < 4; i++) k.box(0, 0.12 + i * 0.18, 1.1 - i * 0.3, 3.4, 0.18, 0.5, '#dcd9d0');
  /* the gate with three ways through */
  if (s >= 3) { for (const x of [-3, -1.15, 1.15, 3]) { k.box(x, 0.12, 5.9, 0.5, 0.5, 0.5, '#c9c6bd'); k.cyl(x, 0.6, 5.9, 0.14, 0.16, Math.abs(x) < 2 ? 3 : 2.4, 7, red); } k.box(0, 3, 5.9, 2.7, 0.5, 0.2, HK.jade); for (const e of [-1, 1]) { k.box(e * 2.1, 2.5, 5.9, 1.9, 0.4, 0.18, HK.jade); k.jroof(e * 2.1, 2.95, 5.9, 2.6, 1.3, 0.55, s >= 4 ? HK.roof : HK.roofD, { up: 0.3, tip: s >= 4 ? C.gold : undefined }); } k.jroof(0, 3.62, 5.9, 3.7, 1.6, 0.75, s >= 4 ? HK.roof : HK.roofD, { up: 0.4, tip: s >= 4 ? C.gold : undefined }); neon(k, 0, 3.26, 6.02, 1.9, 0.42, '#ffb01f', 0, s >= 5 ? 1.7 : 0.8); }
  /* the bronze urn full of incense */
  k.cyl(0, 0.12, 3.2, 0.7, 0.8, 0.2, 10, '#c9c6bd'); k.cyl(0, 0.32, 3.2, 0.62, 0.4, 0.62, 10, HK.bronze); k.torus(0, 0.92, 3.2, 0.6, 0.07, 12, HK.bronzeL); for (let i = 0; i < 7; i++) { const a = i * 0.9; k.cyl(Math.cos(a) * 0.3, 0.9, 3.2 + Math.sin(a) * 0.3, 0.02, 0.02, 0.6, 4, HK.red); k.lit(0.8, () => k.box(Math.cos(a) * 0.3, 1.5, 3.2 + Math.sin(a) * 0.3, 0.05, 0.05, 0.05, '#ff8a3a')); }
  const L = s >= 4 ? 5 : s >= 3 ? 3 : 2; for (let i = 0; i < L; i++) { const x = (i - (L - 1) / 2) * 1.8; k.lantern(x, 3, -0.4, 0.27); }
  if (s >= 4) { for (const e of [-1, 1]) { k.at(e * 2.6, 0.12, 2.6, 0, () => { k.box(0, 0, 0, 0.8, 0.6, 0.9, '#c9c6bd'); k.ball(0, 1, 0, 0.36, HK.bronzeL, { detail: 1 }); k.ball(0, 1.42, 0.2, 0.28, HK.bronzeL, { detail: 1 }); k.box(0, 0.6, 0.2, 0.5, 0.5, 0.3, HK.bronzeL); }); for (let i = 0; i < 3; i++) k.lantern(e * 5.2, 1.6 + i * 0.62, 4.2, 0.22); k.box(e * 5.2, 0.12, 4.2, 0.12, 3.5, 0.12, red); } }
  if (s >= 5) { ring4(k, 11.2, 6.4, 3.5, 0.08, '#ffb01f', 1.2); for (const e of [-1, 1]) lightPost(k, e * 7.7, 6.2, 2.3, '#ff4a3a'); }
  k.bamboo(-7.6, -5.4, 0.9, 0.1); bauhinia(k, 7.5, -5.2, 0.9); pine(k, -7.4, 5, 0.75, 0.1); if (s === 2) { k.box(5.4, 0.1, 1.4, 0.1, 4.2, 0.1, '#7a5238'); k.box(5.4, 0.1, -1.4, 0.1, 4.2, 0.1, '#7a5238'); k.box(5.2, 3, 0, 0.7, 0.1, 3.2, '#b98a5c'); } out.h = y + 1.2;
}

/* The Monster Building: a courtyard between walls of balconies, stacked as in a yard for containers */
function buildMonster(k, s, out) {
  plaza(k, 'monster', s); const n = [0, 5, 7, 8, 9, 10][s], F = 1.02, cols = s >= 3 ? ['#e8b04a', '#5fa8b8', '#d9705a', '#7fb07a', '#e6dcc4', '#b98ac0'] : ['#b7ab98', '#9aa6a4', '#b0988a', '#a3a890'], wall = s >= 3 ? '#cfc8ba' : '#aaa59b', R = k.rand;
  const wing = (x, z, w, d, floors, ry) => k.at(x, 0.12, z, ry, () => {
    k.box(0, 0, 0, w, 1.8, d, '#8f8b86'); const m = Math.max(2, Math.round(w / 1.25)), b = w / m; for (let i = 0; i < m; i++) { k.lit(dusk(0.02, 0.4), () => k.pane(PANE.shop, [-w / 2 + b * (i + 0.5), 0.88, d / 2 + 0.02], [b / 2 - 0.07, 0, 0], [0, 0.74, 0], cols[i % cols.length])); }
    const top = 1.8 + floors * F; facade(k, PANE.flats, w, d, 1.8, top, wall); for (let f = 0; f < floors; f++) for (let i = 0; i < m; i++) { const y = 1.8 + f * F, X = -w / 2 + b * (i + 0.5), q = R(); if (q < 0.16) continue; const c = cols[Math.floor(R() * cols.length)]; k.box(X, y + 0.06, d / 2 + 0.2, b - 0.16, 0.44, 0.42, c); if (q > 0.55) k.box(X + 0.2, y + 0.5, d / 2 + 0.34, 0.34, 0.24, 0.24, '#d5d8dc'); if (q > 0.8 && s >= 2) k.wave(0.02, () => { for (const [e, t] of [[-0.3, '#ffffff'], [-0.05, HK.neon[Math.floor(R() * 5)]]]) k.box(X + e, y + 0.12, d / 2 + 0.56, 0.2, 0.36, 0.02, t); }); }
    k.box(0, top, 0, w + 0.14, 0.22, d + 0.14, s >= 3 ? '#e3ddd0' : '#96928a'); roofTop(k, w, d, top + 0.22, R, false); if (s >= 4) tube(k, 0, 1.86, d / 2 + 0.44, w, 0.08, 0.05, HK.neon[floors % 5], 1.5);
  });
  wing(0, -5, 16.4, 3.4, n, 0); wing(-7.2, 0.4, 7, 3, n - 1, Math.PI / 2); wing(7.2, 0.4, 7, 3, Math.max(3, n - 3), -Math.PI / 2);
  if (s === 1) { for (const x of [-5, -1.6, 1.8, 5]) k.box(x, 0.1, -2.8, 0.1, 6, 0.1, '#7a5238'); for (const y of [2.4, 4.4]) k.box(0, y, -2.8, 10.6, 0.08, 0.4, '#b98a5c'); k.rubble(2.8, 3, 1.4, 8, '#8f8b86'); out.h = 8; return; }
  /* the courtyard */
  k.lit(0.1, () => k.box(0, 0.14, 1, 5.4, 0.02, 5, s >= 4 ? '#5a6d8a' : '#9aa0a8')); if (s >= 3) { for (const [x, c] of [[-2, '#e8553f'], [2, '#19a3c0']]) { k.box(x, 0.14, 2.2, 1.5, 0.8, 0.9, '#b98a5c'); k.box(x, 0.94, 2.2, 1.3, 0.14, 0.7, x < 0 ? '#ff9a4a' : '#7db84c'); for (const e of [-0.7, 0.7]) k.box(x + e, 0.14, 1.7, 0.07, 2, 0.07, HK.steelD); k.box(x, 2.1, 2.1, 1.9, 0.1, 1.7, c); } hangingSign(k, -5.45, 4, 2.6, 0.8, 3.2, '#ff2f8e'); hangingSign(k, 5.45, 3.6, 2.4, 0.8, 2.6, '#19e3ff'); }
  if (s >= 4) { neon(k, 0, 5.4, -2.7, 5.6, 1, '#ffb01f', 0, 1.6); for (const e of [-1, 1]) neon(k, e * 5, 6.4, -2.7, 0.9, 3.6, e < 0 ? '#2dff9a' : '#8a5bff', 0, 1.6); for (let i = 0; i < 4; i++) { const z = -1.6 + i * 1.5; k.beam([-5.6, 3.6, z], [0, 3.1, z], 0.03, HK.dark); k.beam([0, 3.1, z], [5.6, 3.6, z], 0.03, HK.dark); for (let j = -3; j <= 3; j++) SHINE(k, 1.6, () => k.ball(j * 1.4, 3.02 + 0.055 * Math.abs(j) * Math.abs(j) / 1.6, z, 0.09, '#ffd98a', { detail: 0 })); } }
  if (s >= 5) { k.at(0, 0.12, -5, 0, () => { ring4(k, 16.6, 3.6, 1.8 + n * F + 0.25, 0.12, '#ff2f8e', 1.5); }); SHINE(k, 0.95, () => k.pane(PANE.screen, [0, 8, -2.68], [3, 0, 0], [0, 1.5, 0], '#ff2f8e')); }
  planter(k, -3.4, 6, 2.6, 0.7); planter(k, 3.4, 6, 2.6, 0.7); out.h = 2.2 + n * F + 1.8;
}

/* The great Buddha on his lotus, high above a flight of steps */
function buildBuddha(k, s, out) {
  plaza(k, 'buddha', s); const br = [0, '#6f6d62', '#7f7257', HK.bronze, '#a08a56', '#c9a54a'][s], bl = shadeHex(br, 1.18), st = s >= 3 ? '#d6d2c8' : '#aaa69c', z0 = -2.4, B = [0, 1.2, 2, 2.6, 3, 3.2][s];
  for (const [r, y, h] of [[5.6, 0.1, B * 0.4], [4.6, 0.1 + B * 0.4, B * 0.35], [3.7, 0.1 + B * 0.75, B * 0.25]]) { k.cyl(0, y, z0, r, r + 0.12, h, 20, st); k.cyl(0, y + h, z0, r + 0.08, r + 0.08, 0.08, 20, shadeHex(st, 0.86)); }
  const n = Math.round(B / 0.2); for (let i = 0; i < n; i++) k.box(0, 0.1, z0 + 3.5 + (n - i) * 0.3 - 0.1, 3, (i + 1) * B / n, 0.31, i % 2 ? st : shadeHex(st, 0.93)); for (const e of [-1, 1]) k.box(e * 1.65, 0.1, z0 + 3.5 + n * 0.15, 0.24, B * 0.6 + 0.4, n * 0.3, shadeHex(st, 0.9));
  const y = 0.1 + B; if (s === 1) { k.cyl(0, y, z0, 2, 2.3, 0.7, 12, br); k.ball(0, y + 1.3, z0, 1.6, br, { sy: 0.75, detail: 1 }); for (const x of [-2.8, 0, 2.8]) k.box(x, y, z0 + 2.2, 0.1, 5, 0.1, '#7a5238'); for (const t of [1.8, 3.8]) k.box(0, y + t, z0 + 2.2, 6.4, 0.1, 0.4, '#b98a5c'); k.rubble(5, 3.6, 1.4, 8, '#aaa69c'); k.bush(-6.4, 3, 1.2); out.h = 7; return; }
  /* the lotus */
  k.cyl(0, y, z0, 2.4, 2.1, 0.4, 16, br); for (const [r, h, m, o] of [[2.5, 0.25, 14, 0], [2.3, 0.6, 14, 0.5]]) for (let i = 0; i < m; i++) { const a = (i + o) / m * Math.PI * 2; k.ball(Math.sin(a) * r, y + h, z0 + Math.cos(a) * r, 0.5, i % 2 ? br : bl, { sy: 0.8, detail: 0 }); } k.cyl(0, y + 0.4, z0, 2.2, 2.4, 0.5, 16, bl);
  const Y = y + 0.9; /* crossed legs, robe, arms: one hand raised, the other open on the knee */
  k.at(0, Y, z0, 0, () => {
    k.loft([[-2, 0.42, 0.55, 0.42, 0.4], [-1.2, 0.46, 0.95, 0.62, 0.46], [0, 0.42, 1.12, 0.72, 0.42], [1.2, 0.46, 0.95, 0.62, 0.46], [2, 0.42, 0.55, 0.42, 0.4]].map(([x, yy, z, a, b]) => [x, yy, z, a, b]), br, 8); k.ball(0, 0.5, 0, 1.9, br, { sy: 0.42, detail: 1 });
    k.loft([[0, 0.4, -0.1, 1.25, 0.95, 1.57], [0, 1.3, -0.12, 1.12, 0.8, 1.57], [0, 2.2, -0.1, 1.3, 0.78, 1.57], [0, 2.75, -0.1, 0.95, 0.6, 1.57], [0, 3.02, -0.06, 0.4, 0.38, 1.57]], br, 10); k.beam([-1.02, 2.5, 0.35], [0.7, 0.9, 0.82], 0.26, bl); k.beam([-0.8, 2.6, 0.3], [0.95, 1.2, 0.74], 0.16, bl);
    k.beam([1.15, 2.45, 0], [1.55, 1.3, 0.35], 0.56, br); k.beam([1.55, 1.35, 0.3], [0.95, 1.95, 1.05], 0.44, br); k.box(0.92, 1.9, 1.08, 0.36, 0.72, 0.16, bl); k.beam([-1.15, 2.45, 0], [-1.6, 1.25, 0.35], 0.56, br); k.beam([-1.6, 1.3, 0.3], [-1.1, 0.95, 1.2], 0.44, br); k.box(-1.05, 0.92, 1.4, 0.4, 0.16, 0.66, bl);
    k.cyl(0, 2.95, -0.05, 0.36, 0.42, 0.4, 9, br); k.ball(0, 3.75, 0, 0.72, bl, { sy: 1.16 }); k.ball(0, 4.1, -0.06, 0.74, shadeHex(br, 0.72), { sy: 0.78 }); k.ball(0, 4.66, -0.08, 0.32, shadeHex(br, 0.72), { detail: 1 }); for (const e of [-1, 1]) { k.box(e * 0.72, 3.4, -0.02, 0.12, 0.62, 0.24, bl); k.box(e * 0.25, 3.76, 0.68, 0.26, 0.05, 0.05, shadeHex(br, 0.6)); } k.box(0, 3.55, 0.68, 0.15, 0.3, 0.14, bl); k.box(0, 3.4, 0.68, 0.28, 0.05, 0.06, shadeHex(br, 0.6)); k.lit(s >= 4 ? 0.6 : 0, () => k.ball(0, 4.02, 0.66, 0.06, '#fff3bd', { detail: 0 }));
  });
  if (s >= 3) for (const e of [-1, 1]) for (const [x, z] of [[4.6, 2], [6.4, -1.4], [5, -5.4]]) { k.box(e * x, 0.12, z, 0.7, 0.5, 0.7, st); k.statue(e * x, 0.6, z, 0.72, bl, { base: false }); }
  if (s >= 4) { SHINE(k, 1.1, () => k.torus(0, y + 0.16, z0, 2.95, 0.07, 28, '#ffb01f')); for (const e of [-1, 1]) { k.cyl(e * 2.6, 0.12, 5.8, 0.42, 0.3, 0.6, 9, HK.bronze); out.flames && out.flames.push([e * 2.6, 0.7, 5.8]); } }
  if (s >= 5) { k.at(0, Y + 3.7, z0 - 0.95, 0, () => { SHINE(k, 1.3, () => { k.torus(0, 0, 0, 1.7, 0.09, 28, '#ffd36a', { rx: Math.PI / 2 }); k.torus(0, 0, 0, 1.35, 0.05, 24, '#19e3ff', { rx: Math.PI / 2 }); }); for (let i = 0; i < 16; i++) { const a = i / 16 * 6.283; k.beam([Math.cos(a) * 1.72, Math.sin(a) * 1.72, 0], [Math.cos(a) * 2.05, Math.sin(a) * 2.05, 0], 0.07, C.gold); } }); for (const x of [-7.6, 7.6]) lightPost(k, x, 6, 2.2, '#ffb01f'); }
  bauhinia(k, -7.4, -5.6, 1); k.bamboo(7.4, -6, 0.9, 0.1); pine(k, -7.2, 3.4, 0.8, 0.1); pine(k, 7.2, 3.6, 0.7, 0.1); out.h = Y + (s >= 5 ? 6.4 : 5.4);
}

/* ---------- the harbour ---------- */
function boHongkong(q, i) {
  const R = '#c23a2c';
  if (!i) {      /* the Star Ferry: green below, white above, the same at both ends */
    boHull(q, { L: 7.4, W: 2.3, H: 0.78, bow: 0.18, back: 0.18, stern: 0.35, deck: 0.62, sharp: 2.4, lean: 0.25, cols: ['#1f5f45', '#f4f1e6', '#2c7a58', '#1f5f45'], inner: '#b98a5c' }); const W = '#f7f4ea', G = '#2c7a58';
    q.box(0, 0.6, 0, 1.9, 0.75, 5, G); q.lit(-0.2, () => { for (const d of [-1, 1]) for (let k = 0; k < 7; k++) q.box(d * 0.96, 0.85, -2.1 + k * 0.7, 0.03, 0.34, 0.5, '#ffe9b8'); }); q.box(0, 1.35, 0, 2.1, 0.08, 5.6, W);
    for (const d of [-1, 1]) for (let k = 0; k < 8; k++) q.box(d * 0.98, 1.43, -2.45 + k * 0.7, 0.07, 0.72, 0.07, W); q.box(0, 1.43, 0, 1.3, 0.66, 3.6, W); q.lit(-0.2, () => { for (const d of [-1, 1]) for (let k = 0; k < 5; k++) q.box(d * 0.66, 1.62, -1.4 + k * 0.7, 0.03, 0.32, 0.46, '#ffe9b8'); });
    q.box(0, 2.15, 0, 2.2, 0.09, 5.7, W); for (const e of [-1, 1]) { q.box(0, 2.24, e * 1.9, 1, 0.5, 0.8, W); q.lit(-0.3, () => q.box(0, 2.42, e * 2.31, 0.8, 0.24, 0.03, '#ffe9b8')); q.box(0, 2.74, e * 1.9, 1.16, 0.06, 0.96, G); } q.cyl(0, 2.24, 0, 0.3, 0.34, 0.95, 9, '#22262f'); q.cyl(0, 2.6, 0, 0.325, 0.33, 0.22, 9, W); q.lit(-2.6, () => { for (const d of [-1, 1]) q.box(d * 1.11, 2.1, 0, 0.04, 0.06, 5.7, '#ffd36a'); });
  } else {       /* a junk with three red sails, ribs like a bat's wing */
    boHull(q, { L: 6.4, W: 1.9, H: 0.85, bow: 0.35, back: 0.6, stern: 0.72, deck: 0.55, sharp: 2.1, lean: 0.5, cols: ['#4a2c1e', '#d9a441', '#7a4a2e', '#4a2c1e'], inner: '#a87848' }); q.box(0, 0.75, -2.2, 1.4, 0.62, 1.3, '#7a4a2e'); q.box(0, 1.37, -2.2, 1.6, 0.08, 1.5, '#b98a5c'); q.lit(-0.2, () => { for (const d of [-1, 1]) q.box(d * 0.71, 0.95, -2.2, 0.03, 0.26, 0.9, '#ffd98a'); });
    for (const [z, h, w] of [[1.9, 2.6, 1.2], [0.2, 3.9, 1.7], [-1.7, 2.7, 1.1]]) { q.cyl(0, 0.6, z, 0.04, 0.07, h + 0.5, 6, '#5d3b28'); const n = 5, P = (j) => { const t = j / n, l = w * (1 - 0.42 * t * t); return [[0.05, 0.95 + (h - 0.3) * t, z + l * 0.32], [0.05 + 0.14 * Math.sin(t * 3), 0.95 + (h - 0.3) * t + 0.12, z - l * 0.75]]; }; for (let j = 0; j < n; j++) { const [a, b] = P(j), [c, d] = P(j + 1); for (const f of [[a, b, d, c], [c, d, b, a]]) q.raw([...f[0], ...f[1], ...f[2], ...f[0], ...f[2], ...f[3]], j % 2 ? R : shadeHex(R, 1.14)); q.beam(a, b, 0.05, '#e0b35a'); } const [a, b] = P(n); q.beam(a, b, 0.05, '#e0b35a'); }
    q.lantern(0.5, 1.6, -2.95, 0.13); q.lantern(-0.5, 1.6, -2.95, 0.13);
  }
}
/* A slim house of flats, a cross in plan, thirty floors of small windows; its cap glows, a garden on its foot */
function hkEstate(k, r) {
  const e = k.m.elements, X = e[12], Z = e[14], west = X < riverX(Z), wall = HK.wall[Math.floor(r() * 7)], cap = ['#19e3ff', '#ff2f8e', '#e6f6ff', '#3f7bff'][Math.floor(r() * 4)], H = floors(hkClear(X, Z, (west ? 18 : 14) + r() * (west ? 18 : 12), 3)), a = 5, b = 2.3, y = 1.5;
  if (H < 5) { FLOOR(k, 6.2, 6.2, 0.1, '#a7abb3'); bauhinia(k, -1.2, -0.8, 1); k.bamboo(1.6, -1.4, 0.8, 0.1); planter(k, 0, 1.4, 4, 0.7, 0.1); k.bench(0, 2.3, Math.PI, 0.1); return; }
  const old = k.rand; k.rand = r; k.box(0, 0, 0, 6.2, y, 6.2, '#9aa0a8'); hkShops(k, 6, 3.1, r); k.slab([[-3.1, -3.1], [3.1, -3.1], [3.1, 3.1], [-3.1, 3.1]].reverse(), y + 0.02, 0, '#8fbf6a');
  facade(k, PANE.flats, a, b, y, H, wall); facade(k, PANE.flats, b, a, y, H, shadeHex(wall, 0.95)); facade(k, PANE.flats, b * 1.35, b * 1.35, y, H + 0.9, shadeHex(wall, 0.88));
  for (const [w, d] of [[a, b], [b, a]]) k.box(0, H - 0.02, 0, w + 0.1, 0.16, d + 0.1, HK.steel); k.box(0, H + 0.88, 0, b * 1.35 + 0.14, 0.14, b * 1.35 + 0.14, HK.steel);
  ring4(k, b * 1.35, b * 1.35, H + 0.55, 0.42, cap, 1.05); for (const [x, z] of [[0, a / 2], [a / 2, 0]]) SHINE(k, 1.3, () => k.box(x, H - 0.34, z, x ? 0.05 : b * 0.94, 0.12, x ? b * 0.94 : 0.05, cap));
  k.box(0.4, H + 1.02, -0.3, 1, 0.5, 0.8, '#c6ced8'); k.cyl(-0.7, H + 1.02, 0.5, 0.4, 0.4, 0.6, 8, '#4f86a8'); if (H > 13) { k.cyl(0.9, H + 1, 0.8, 0.02, 0.07, 2.2, 5, HK.steel); SHINE(k, 2.4, () => k.ball(0.9, H + 3.25, 0.8, 0.11, '#ff4a3a', { detail: 0 })); }
  for (const [x, z] of [[2.3, 2.3], [-2.3, 2.3], [2.3, -2.3]]) k.ball(x, y + 0.4, z, 0.5, r() < 0.3 ? '#e884c0' : '#5fae55', { detail: 0, sy: 0.85 }); neon(k, 0, 1.55, 3.76, 3.4, 0.46, HK.neon[Math.floor(r() * 6)]); const lane = walkBefore(k, 3.1); if (lane) laneSigns(k, a / 2, 2.4, H, r, lane); k.rand = old;
}
/* A pencil tower: one flat a floor on a plot no wider than a shop; they stand in every gap that is left, and make the town a wall of windows */
function hkPencil(k, r) {
  const e = k.m.elements, X = e[12], Z = e[14], west = X < riverX(Z), q = r(), H = floors(hkClear(X, Z, (west ? 12 : 10) + r() * (west ? 24 : 16), 2)), c = HK.neon[Math.floor(r() * 6)], y = 1.5, a = 2.7, b = 2.9;
  if (H < 4) { FLOOR(k, 3.3, 3.3, 0.1, '#a7abb3'); k.bamboo(0.6, -0.8, 0.6, 0.1); planter(k, -0.3, 0.7, 2, 0.6, 0.1); return; }
  const old = k.rand; k.rand = r; k.box(0, 0, 0, 3.4, y, 3.4, '#959ca6'); hkShops(k, 3.2, 1.7, r); k.box(0, y, 0, 3.5, 0.08, 3.5, '#b9bec6');
  if (q < 0.62) {      /* flats: bay windows on two sides, a stair in the notch behind */
    const w = HK.wall[Math.floor(r() * 7)]; facade(k, PANE.flats, a, b, y, H, w); k.box(0, H - 0.02, 0, a + 0.14, 0.2, b + 0.14, shadeHex(w, 1.12)); for (const x of [-1, 1]) k.box(x * a * 0.28, y, b / 2 + 0.1, 0.62, H - y - 0.3, 0.2, shadeHex(w, 0.9)); for (let f = y + 0.6; f < H - 0.4; f += STOREY) k.box(0, f - 0.3, b / 2 + 0.16, 0.7, 0.2, 0.3, f % 2 < 1 ? '#dfe2e6' : shadeHex(w, 1.1)); roofTop(k, a, b, H + 0.1, r, H > 12);
  } else {             /* glass, with a line of light up one corner */
    const g = HK.glass[Math.floor(r() * HK.glass.length)]; facade(k, PANE.tower, a, b, y, H, g); k.box(0, H, 0, a + 0.1, 0.14, b + 0.1, HK.steel); tube(k, a / 2, y, b / 2, 0.1, H - y, 0.1, c, 1.3); k.box(0, H + 0.14, 0, a * 0.62, 0.8, b * 0.62, HK.steelD); ring4(k, a * 0.64, b * 0.64, H + 0.8, 0.1, c, 1.2);
  }
  neon(k, 0, 1.62, 2.36, 2.2, 0.42, c); const lane = walkBefore(k, 1.75); if (lane) laneSigns(k, 1.7, 3, H, r, lane); else if (r() < 0.5) hangingSign(k, 1.2, 3.4, 1.72, 0.6, 2, HK.neon[Math.floor(r() * 6)]); k.rand = old;
}
/* A sign that hangs far out over the street on its arm, held by two ropes; high enough for a double-decker */
function overSign(k, z, y, R, H) {
  const c = HK.neon[Math.floor(R() * 6)], w = 1.7 + R() * 0.8, h = 0.7 + R() * 0.5, x = (R() - 0.5) * 0.8, a = z + 0.55, m = a + w / 2; k.beam([x, y + h / 2 + 0.12, z], [x, y + h / 2 + 0.12, a + w + 0.1], 0.08, HK.steelD); k.beam([x, Math.min(H - 0.2, y + h / 2 + 1.3), z], [x, y + h / 2 + 0.12, a + w * 0.8], 0.03, HK.steelD);
  k.box(x, y - h / 2 - 0.05, m, 0.12, h + 0.1, w + 0.1, HK.dark); for (const e of [-1, 1]) neon(k, x + e * 0.075, y, m, w, h, c, e * Math.PI / 2, 1.7); tube(k, x, y - h / 2 - 0.1, m, 0.13, 0.05, w + 0.1, c, 1.6); k.mark(x, y - h, m, c, 0.7);
}
/* The street for people this house looks at: { foot, side, low } or null; low = the ring line runs over it */
function walkBefore(k, z) {
  const e = k.m.elements, x = e[12] + e[8] * (z + 2), y = e[14] + e[10] * (z + 2); let best = null, d = 2.8; for (const q of [...Streets.walks, ...Streets.edges.filter((q) => q.main || q.alley)]) for (const p of q.pts) { const l = Math.hypot(p[0] - x, p[1] - y) - (q.main ? 2.2 : 0); if (l < d) { d = l; best = { foot: q.foot || q.front, side: p[2] * e[8] + p[3] * e[10] > 0 ? 1 : 0, low: !!q.foot && underMetro(q), main: q.main }; } } return best;
}
/* A board that hangs across the lane on its arm, with writing on both sides; reach = how far it stands out */
function laneBoard(k, x, y, z, reach, h, c, H) {
  const M = k.m.elements, at = (u) => [M[0] * x + M[8] * u + M[12], M[2] * x + M[10] * u + M[14]]; HK_HUNG.push([...at(z + 0.3), ...at(z + reach), y - h / 2, y + h / 2]); const a = z + 0.32, w = reach - 0.32, m = a + w / 2; k.box(x, y - h / 2 - 0.05, m, 0.12, h + 0.1, w + 0.08, HK.dark); for (const e of [-1, 1]) neon(k, x + e * 0.075, y, m, w, h, c, e * Math.PI / 2, 1.6);
  for (const u of [y + h / 2 + 0.1, y - h / 2 - 0.1]) k.box(x, u - 0.03, z + reach / 2, 0.06, 0.06, reach, HK.steelD); if (H > y + h / 2 + 0.7) k.beam([x, Math.min(H - 0.1, y + h / 2 + 1.2), z], [x, y + h / 2 + 0.1, z + reach * 0.85], 0.03, HK.steelD);
}
const HK_HUNG = [];      // where a board hangs, so that nothing else is hung through it
const HK_BOARDS = ['#e0263f', '#19b4d8', '#2f5fd8', '#ff2f8e', '#ffa53a', '#19c8e8', '#7a4bff', '#ff3f6a'];
/* Boards in layers over the lane, as in Mong Kok. The two sides hang theirs at different heights, so they may reach past the middle and never meet;
   the tall narrow ones stay close to the wall, where the long ones of the other side do not come. */
function laneSigns(k, z, w, H, R, q) {
  const room = q.main ? 3.7 : q.foot * 2 - 1.75, top = q.low ? 4.75 : Math.min(H - 0.1, 13), step = 2.5, pick = () => HK_BOARDS[Math.floor(R() * HK_BOARDS.length)], tall = !q.low && H > 6.4 && w > 2.4 && R() < 0.6, e = R() < 0.5 ? 1 : -1; let n = 0;
  if (tall) { const h = Math.min((q.main ? 3.2 : 2) + R() * (q.main ? 3 : 1.6), H - 3.6); laneBoard(k, e * (w / 2 - 0.35), 3.1 + h / 2, z, q.main ? 1.75 : 1.3, h, pick(), H); }
  for (let y = 2.95 + q.side * step / 2; y < top - 0.35; y += step) { if (R() < 0.14) continue; const h = Math.min(0.85 + R() * 0.32, (top - y) * 1.6), reach = q.low ? Math.min(2.35, q.foot - 1.6) : Math.min(room, 1.9 + R() * 3.2), x = tall ? -e * (0.1 + R() * Math.max(0, w / 2 - 0.7)) : (R() - 0.5) * (w - 0.8); laneBoard(k, x, y + h / 2, z, reach, h, pick(), H); if (!n++) k.mark(x, y, z + 1.2, pick(), 0.8); }
}
/* People who buy something: they stand still, inside the place of their stall. */
const hkShopper = (k, x, z, ry, i) => k.at(x, 0.1, z, ry, () => { const top = ['#e0527a', '#f4f1ea', '#2f8fae', '#ffb01f', '#3a4152', '#5fae88', '#c8402e'][i % 7]; for (const e of [-1, 1]) k.box(e * 0.075, 0, 0, 0.12, 0.44, 0.16, ['#3a4a66', '#2b3140', '#8a7a66'][i % 3]); k.box(0, 0.42, 0, 0.34, 0.44, 0.22, top); for (const e of [-1, 1]) k.beam([e * 0.2, 0.8, 0], [e * 0.17, 0.62, 0.24], 0.09, top); k.ball(0, 1.03, 0, 0.14, '#e8b48c', { detail: 0 }); k.ball(0, 1.09, -0.03, 0.15, ['#2a2320', '#4a3426', '#1f1c1c'][i % 3], { detail: 0, sy: 0.8 }); });
/* somebody on a stool, at the table in front of them */
const hkDiner = (k, i) => { const top = ['#2f8fae', '#e0527a', '#ffb01f', '#f4f1ea', '#5fae88'][i % 5]; for (const e of [-1, 1]) { k.box(e * 0.08, 0.06, 0.14, 0.12, 0.12, 0.34, '#3a4a66'); k.box(e * 0.08, -0.24, 0.28, 0.1, 0.32, 0.1, '#3a4a66'); k.beam([e * 0.2, 0.46, 0], [e * 0.13, 0.34, 0.32], 0.09, top); } k.box(0, 0.06, 0, 0.34, 0.46, 0.22, top); k.ball(0, 0.68, 0, 0.14, '#e8b48c', { detail: 0 }); k.ball(0, 0.74, -0.03, 0.15, ['#2a2320', '#4a3426'][i % 2], { detail: 0, sy: 0.8 }); };
/* One stall, front to +z, 1.9 x 1 m with its roof; what = what lies on it */
function laneStall(k, what, c, r) {
  const G = ['#ff9a4a', '#7db84c', '#e8476a', '#ffd36a', '#19a3c0', '#f4f1ea'], o = Math.floor(r() * 6); k.box(0, 0.08, 0, 1.7, 0.6, 0.8, ['#6b4a34', '#3a4152', '#8a8f98'][what % 3]); k.box(0, 0.68, 0, 1.8, 0.05, 0.9, '#c79a63'); for (const e of [-0.84, 0.84]) k.box(e, 0.08, -0.4, 0.05, 1.95, 0.05, HK.steelD);
  for (let j = 0; j < 4; j++) k.box(-0.72 + j * 0.48, 1.98, 0, 0.48, 0.05, 1.3, j % 2 ? '#f4f1ea' : c, { rx: 0.16 });
  if (what === 0) for (let j = 0; j < 8; j++) k.ball(-0.6 + (j % 4) * 0.4, 0.84, -0.18 + (j >> 2) * 0.38, 0.15, G[(j + o) % 4], { detail: 0 });
  else if (what === 1) for (let j = 0; j < 4; j++) { k.cyl(-0.6 + j * 0.4, 0.73, 0, 0.16, 0.16, 0.2, 7, '#c9a06a'); k.cyl(-0.6 + j * 0.4, 0.93, 0, 0.17, 0.15, 0.05, 7, '#e8d0a0'); }
  else if (what === 2) { k.beam([-0.8, 1.6, -0.3], [0.8, 1.6, -0.3], 0.03, HK.steelD); for (let j = 0; j < 5; j++) k.box(-0.62 + j * 0.31, 1.06, -0.3, 0.25, 0.52, 0.05, G[(j + o) % 6]); for (let j = 0; j < 3; j++) k.box(-0.5 + j * 0.5, 0.73, 0.1, 0.38, 0.1, 0.42, G[(j + 3) % 6]); }
  else for (let j = 0; j < 6; j++) k.box(-0.55 + (j % 3) * 0.55, 0.73, -0.2 + Math.floor(j / 3) * 0.4, 0.34, 0.12 + (j % 3) * 0.09, 0.26, G[(j * 2 + o) % 6]);
  k.lit(-1.9, () => k.ball(0, 1.72, 0.2, 0.1, '#ffe6a8', { detail: 0 })); k.mark(0, 1.5, 0.3, ['#ff9a5a', '#ff4f9e', '#3fd0ff'][Math.floor(r() * 3)], 0.95);
}
/* What stands and hangs in a street for people: stalls with their buyers, strings of lanterns from wall to wall, planters, posts at the ends that keep cars out */
function hkLane(k, e, o) {
  const r = rng(Math.floor(Math.abs(e.pts[0][0] * 13 + e.pts[0][1] * 7 + e.len)) + 5), n = e.pts.length - 1, at = (d) => { const t = Math.max(0, Math.min(n - 1e-6, d / e.len * n)), i = Math.floor(t), p = e.pts[i], q = e.pts[i + 1]; return p.map((v, j) => v + (q[j] - v) * (t - i)); };
  const cars = (x, z) => Streets.nearest(x, z).d, other = (x, z) => Streets.walks.some((q) => q !== e && q.pts.some((p) => Math.hypot(p[0] - x, p[1] - z) < q.foot + 1)), gate = (x, z) => LANDMARKS.some((l) => { const [a, b] = toWorld(l, l.gate[0] + l.q[0] * 3, l.gate[1] + l.q[1] * 3); return Math.hypot(a - x, b - z) < 6.5; });
  const wide = e.foot > 3.6, off = wide ? 2.45 : e.foot - 0.62, stalls = []; let side = r() < 0.5 ? 1 : -1;
  for (let d = 2.4; d < e.len - 2; d += wide ? 2.5 : 3) {
    const p = at(d); if (!wide && r() < 0.45) side = -side; for (const s of wide ? [1, -1] : [side]) {
      const x = p[0] + p[2] * off * s, z = p[1] + p[3] * off * s; if (r() < (wide ? 0.12 : 0.16) || cars(x, z) < 5.6 || other(x, z) || gate(x, z) || o.atDoor(x, z) || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 1.75) || !onLand(x, z, 2.2) || inWater(x, z) || LANDMARKS.some((l) => { const c = Math.cos(l.ry), v = Math.sin(l.ry), dx = x - l.x, dz = z - l.z; return Math.abs(c * dx - v * dz) < l.w / 2 + 1.2 && Math.abs(v * dx + c * dz) < l.d / 2 + 1.2; })) continue;
      stalls.push([x, z]); const q = r(), ry = Math.atan2(-p[2] * s, -p[3] * s); k.at(x, 0, z, ry, () => {
        if (q < 0.8) { laneStall(k, Math.floor(r() * 4), ['#d8322a', '#2f6fc0', '#e8a02e', '#2f9e7c', '#8a4ac0'][Math.floor(r() * 5)], r); const m = 1 + Math.floor(r() * 2.99); for (let i = 0; i < m; i++) hkShopper(k, -0.6 + i * 0.52 + r() * 0.1, 0.72, Math.PI + (r() - 0.5) * 0.7, Math.floor(r() * 21)); }
        else if (q < 0.9) { planter(k, 0, 0, 1.7, 0.62, 0.06); }
        else { k.cyl(0, 0.08, 0, 0.05, 0.05, 0.6, 6, HK.steelD); k.cyl(0, 0.66, 0, 0.42, 0.42, 0.05, 10, '#d8433a'); for (const a of [-0.68, 0.68]) { k.cyl(a, 0.08, 0, 0.17, 0.14, 0.34, 7, '#2f8fae'); k.at(a, 0.34, 0, a > 0 ? -Math.PI / 2 : Math.PI / 2, () => hkDiner(k, Math.floor(r() * 21))); } }
      });
    }
  }
  hkClutter(k, e, o, r, at, e.foot, 0.86, (x, z) => cars(x, z) < 3.7 || gate(x, z) || stalls.some((q) => Math.hypot(q[0] - x, q[1] - z) < (wide ? 1.05 : 1.5)));
  /* where two lanes meet there is room for a column of light with a ring of green to sit on */
  for (const end of [0, 1]) { const [x, z] = e.pts[end ? n : 0], all = Streets.walks.filter((q) => [q.pts[0], q.pts.at(-1)].some((p) => Math.hypot(p[0] - x, p[1] - z) < 0.6)); if (all.length < 3 || all[0] !== e || cars(x, z) < 6.5 || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 2.4) || gate(x, z) || all.some((q) => q.foot < 2.9)) continue; const c = r() < 0.5 ? '#ff2f8e' : '#19e3ff';
    k.at(x, 0, z, 0, () => { k.cyl(0, 0.08, 0, 1.05, 1.1, 0.42, 12, '#6c7480'); k.cyl(0, 0.5, 0, 0.94, 0.94, 0.06, 12, '#c79a63'); k.wave(0.015, () => { for (let i = 0; i < 6; i++) k.ball(Math.cos(i * 1.047) * 0.5, 0.72, Math.sin(i * 1.047) * 0.5, 0.26, i % 2 ? '#4f9a5a' : '#e884c0', { detail: 0 }); }); k.box(0, 0.5, 0, 0.5, 3.1, 0.5, HK.dark); for (let i = 0; i < 4; i++) k.at(0, 0, 0, i * Math.PI / 2, () => neon(k, 0, 2.35, 0.26, 0.42, 2.2, i % 2 ? c : HK_BOARDS[i * 2 + 1], 0, 1.7)); band(k, ngon(12, 1.08), 0.14, 0.07, c, 1.5, 0.02); for (const a of [0.4, 2.2, 4.1]) k.at(Math.sin(a) * 0.86, 0.5, Math.cos(a) * 0.86, a, () => hkDiner(k, Math.floor(r() * 21))); }); k.mark(x, 2.2, z, c, 1.3); }
  hkAcross(k, e, o, r, at, cars, other, wide);
  /* posts across both ends, where the street for cars begins, and the blue round sign with it */
  for (const end of [0, 1]) for (let d = 0; d < 9; d += 0.2) { const p = at(end ? e.len - d : d); if (cars(p[0], p[1]) < 3.75) continue; if (d < 0.5) break; const m = Math.floor((e.foot - 0.5) / 1.25); for (let i = -m; i <= m; i++) { const x = p[0] + p[2] * i * 1.25, z = p[1] + p[3] * i * 1.25; if (o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 0.9) || !onLand(x, z, 0.8)) continue; k.cyl(x, 0.08, z, 0.07, 0.09, 0.72, 7, HK.steelD); k.cyl(x, 0.62, z, 0.078, 0.078, 0.09, 7, '#f4c430'); }
    const x = p[0] + p[2] * (e.foot - 0.35), z = p[1] + p[3] * (e.foot - 0.35); if (!o.house(x, z)) { k.cyl(x, 0.08, z, 0.045, 0.045, 2.3, 6, HK.steel); const u = at(end ? e.len : 0), ry = Math.atan2(u[0] - p[0], u[1] - p[1]); k.at(x, 2.2, z, ry, () => { k.box(0, -0.26, 0.05, 0.52, 0.52, 0.05, '#2f6fc0'); k.box(0, -0.12, 0.08, 0.13, 0.12, 0.01, '#ffffff'); k.box(0, -0.18, 0.08, 0.2, 0.05, 0.01, '#ffffff'); }); } break; }
}
/* Small things that stand against a wall, no more than 0.45 m deep; +z = into the street */
const HK_WALL = [
  (k, r) => { for (let i = 0; i < 3; i++) k.box(-0.36 + i * 0.36, 0.08, 0, 0.33, 0.28 + (i % 2) * 0.27, 0.34, ['#c79a63', '#3f7fae', '#5a7a6a'][(i + Math.floor(r() * 3)) % 3]); k.box(-0.36, 0.36, 0, 0.29, 0.12, 0.3, '#7db84c'); },
  (k, r) => { for (let i = 0; i < 2; i++) for (let j = 0; j < 3; j++) k.cyl(-0.2 + i * 0.4, 0.08 + j * 0.13, 0, 0.15, 0.17, 0.12, 7, ['#d8323a', '#2f7fc0'][(i + Math.floor(r() * 2)) % 2]); },
  (k) => { k.box(0, 0.08, -0.05, 0.72, 1.62, 0.34, '#d8323a'); neon(k, 0, 1.05, 0.13, 0.6, 0.95, '#ff5a6a', 0, 1.5); k.box(0, 0.3, 0.13, 0.4, 0.14, 0.02, '#2b3140'); k.mark(0, 1, 0.4, '#ff6a8a', 0.5, 1.2); },
  (k) => { k.box(0, 0.08, -0.05, 0.72, 1.62, 0.34, '#eef2f6'); neon(k, 0, 1.05, 0.13, 0.6, 0.95, '#4fd0ff', 0, 1.5); k.box(0, 0.3, 0.13, 0.4, 0.14, 0.02, '#2b3140'); k.mark(0, 1, 0.4, '#4fd0ff', 0.5, 1.2); },
  (k, r) => { for (const e of [-0.24, 0.26]) { k.box(e, 0.08, 0, 0.36, 0.3, 0.34, e > 0 ? '#8a5a44' : '#5d6675'); k.wave(0.015, () => k.ball(e, 0.6, 0, 0.27, r() < 0.4 ? '#e884c0' : '#4f9a5a', { detail: 0 })); } },
  (k) => { for (const e of [-0.27, 0.27]) { k.box(e, 0.08, 0, 0.44, 0.74, 0.4, e > 0 ? '#2f7a5a' : '#3a4a5c'); k.box(e, 0.82, 0.02, 0.48, 0.07, 0.44, '#23292f'); } },
  (k, r) => { k.at(0, 0, 0.02, Math.PI / 2, () => hkScooter(k, 0, 0, 0, ['#d8323a', '#2f7fa8', '#eef1f4', '#2b3140'][Math.floor(r() * 4)]), 0.9); },
  (k, r) => { const c = HK_BOARDS[Math.floor(r() * 8)]; for (const e of [-0.12, 0.12]) k.box(0, 0.08, e, 0.52, 0.86, 0.03, HK.dark, { rx: -e * 1.6 }); neon(k, 0, 0.52, 0.2, 0.42, 0.62, c, 0, 1.5); k.mark(0, 0.6, 0.5, c, 0.45, 1.2); },
  (k) => { for (let i = 0; i < 3; i++) { k.cyl(-0.3 + i * 0.3, 0.08, 0, 0.13, 0.13, 0.5, 8, ['#d8893a', '#c9ced4', '#d8893a'][i]); k.cyl(-0.3 + i * 0.3, 0.58, 0, 0.05, 0.1, 0.12, 7, '#5d6675'); } },
  (k) => { k.box(0, 0.08, 0, 1.1, 0.1, 0.5, '#8a929c'); k.box(-0.52, 0.16, 0, 0.05, 0.85, 0.46, HK.steelD); for (const [x, y, w, c] of [[-0.18, 0.18, 0.46, '#c79a63'], [0.28, 0.18, 0.4, '#b98a55'], [0, 0.5, 0.44, '#d8a860']]) k.box(x, y, 0, w, 0.3, 0.4, c); },
  (k) => { k.box(0, 0.08, 0, 0.9, 0.9, 0.36, '#2b3a4c'); k.box(0, 0.98, 0.03, 1, 0.05, 0.46, '#3f5a78'); for (let i = 0; i < 5; i++) k.box(-0.36 + i * 0.18, 1.03, 0.04, 0.14, 0.03 + (i % 2) * 0.03, 0.3, ['#f4f1ea', '#d8323a', '#ffd36a', '#4fa9d0', '#e884c0'][i]); },
  (k) => { for (const e of [-0.3, 0.3]) { k.cyl(e, 0.08, 0.04, 0.17, 0.14, 0.36, 7, e > 0 ? '#d8323a' : '#2f7fa8'); } k.box(0, 0.08, -0.08, 0.3, 0.46, 0.26, '#eef1f4'); k.cyl(0, 0.54, -0.08, 0.1, 0.12, 0.16, 7, '#c9a06a'); }
];
/* Every free place along the walls gets something; the middle stays open for people. taken = [[x, z], ...] of what stands there already */
function hkClutter(k, e, o, r, at, foot, chance, near) {
  const taken = []; for (const s of [1, -1]) for (let d = 1.6 + r(); d < e.len - 1.4; d += 1.25 + r() * 0.8) {
    if (r() > chance) continue; const p = at(d), off = foot - 0.3, x = p[0] + p[2] * off * s, z = p[1] + p[3] * off * s; if (!o.house(x + p[2] * s * 0.7, z + p[3] * s * 0.7) || o.house(x - p[2] * s * 0.3, z - p[3] * s * 0.3) || near(x, z) || o.atDoor(x, z) || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 1.4) || !onLand(x, z, 1.5) || inWater(x, z) || taken.some((q) => Math.hypot(q[0] - x, q[1] - z) < 1.15)) continue;
    taken.push([x, z]); k.at(x, 0, z, Math.atan2(-p[2] * s, -p[3] * s), () => HK_WALL[Math.floor(r() * HK_WALL.length)](k, r)); }
}
/* What hangs from wall to wall over a lane: strings of lanterns, and big names on a truss */
function hkAcross(k, e, o, r, at, cars, other, wide) {
  const foot = e.foot || e.front;
  /* they end inside the walls, wherever these stand exactly; and where a wall is missing there is a post */
  let no = Math.floor(r() * 3); for (let d = 2.6; d < e.len - 2.6; d += 2.9) { const p = at(d), way = (u) => [p[0] + p[2] * u, p[1] + p[3] * u]; if (cars(p[0], p[1]) < 5) continue;
    const ends = [1, -1].map((s) => o.house(...way((foot + 0.45) * s)) ? foot + 0.5 : foot - 0.12), post = ends.map((q) => q < foot); if (post[0] && post[1] || !ends.every((q, i) => onLand(...way(q * (i ? -1 : 1)), 0.5)) || post.some((q, i) => q && (o.atDoor(...way(ends[i] * (i ? -1 : 1))) || other(...way(ends[i] * (i ? -1 : 1)))))) continue;
    post.forEach((q, i) => { if (!q) return; const [x, z] = way(ends[i] * (i ? -1 : 1)); k.cyl(x, 0.08, z, 0.045, 0.06, 2.74, 6, HK.steelD); k.ball(x, 2.86, z, 0.07, HK.steel, { detail: 0 }); });
    const kind = no++ % 3, m = wide ? 10 : 8, line = (u) => { const t = (ends[0] - u) / (ends[0] + ends[1]), [x, z] = way(u); return [x, 2.78 - 1.15 * t * (1 - t), z]; }; let q = line(ends[0]); for (let i = 1; i <= m; i++) { const u = ends[0] - (ends[0] + ends[1]) * i / m, v = line(u); k.beam(q, v, 0.022, '#3a3f48'); q = v; if (Math.abs(u) > foot - 0.35) continue;
      if (kind === 0) k.lit(-1.75, () => k.ball(v[0], v[1] - 0.13, v[2], i % 2 ? 0.14 : 0.075, i % 2 ? '#ff4a35' : '#ffe2a0', { detail: 0, sy: i % 2 ? 0.85 : 1 })); else if (kind === 1) k.lit(-1.7, () => k.ball(v[0], v[1] - 0.07, v[2], 0.07, ['#ff5fb0', '#5fe0ff', '#ffe2a0'][i % 3], { detail: 0 })); else k.at(v[0], v[1], v[2], Math.atan2(-p[3], p[2]), () => k.box(0, -0.24, 0, 0.17, 0.24, 0.02, ['#d8323a', '#f4f1ea', '#2f7fc0', '#ffa53a'][i % 4], { taper: 1 })); } }
  /* big names on a truss from wall to wall: four plates, or one long board */
  for (let d = 5 + r() * 4; !wide && d < e.len - 5; d += 0.6) { const p = at(d), W = [1, -1].map((s) => [p[0] + p[2] * (foot + 0.7) * s, p[1] + p[3] * (foot + 0.7) * s]), y = 4.15; if (!W.every((q) => o.house(...q)) || cars(p[0], p[1]) < 5.5 || other(p[0], p[1])) continue;
    if (HK_HUNG.some((q) => { for (let t = 0; t <= 1; t += 0.25) { const x = q[0] + (q[2] - q[0]) * t - p[0], z = q[1] + (q[3] - q[1]) * t - p[1]; if (Math.abs(x * p[3] - z * p[2]) < 0.55 && Math.abs(x * p[2] + z * p[3]) < foot + 0.5 && q[5] > 3 && q[4] < 5) return true; } return false; })) continue;
    k.at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), () => { const l = foot * 2 + 0.1; for (const [u, v] of [[y, 0.16], [y + 0.36, 0.16], [y, -0.16], [y + 0.36, -0.16]]) k.box(0, u, v, l, 0.05, 0.05, HK.steelD); const m = 6; for (let i = 0; i < m; i++) for (const v of [0.16, -0.16]) k.beam([-l / 2 + i * l / m, y + (i % 2 ? 0.38 : 0.02), v], [-l / 2 + (i + 1) * l / m, y + (i % 2 ? 0.02 : 0.38), v], 0.035, HK.steelD);
      const c = HK_BOARDS[Math.floor(r() * 8)], four = r() < 0.5, w = l - 1; for (let i = 0; i < (four ? 4 : 1); i++) { const n = four ? 4 : 1, u = w / n, x = -w / 2 + (i + 0.5) * u, a = u - (four ? 0.12 : 0); k.box(x, y - 0.98, 0, a, 0.92, 0.12, four ? '#17348a' : '#2a1512'); for (const s of [1, -1]) neon(k, x, y - 0.52, s * 0.08, a - 0.08, 0.84, four ? '#4f7dff' : c, s > 0 ? 0 : Math.PI, 1.7); } });
    k.mark(p[0], y - 0.5, p[1], '#ffb060', 0.9); HK_HUNG.push([W[0][0], W[0][1], W[1][0], W[1][1], y - 1, y + 0.4]); d += 7 + r() * 5; }
}
/* A scooter on its stand, 1.3 m long along z */
function hkScooter(k, x, z, ry, c) { k.at(x, 0.1, z, ry, () => { for (const e of [-0.45, 0.45]) k.box(0, 0, e, 0.09, 0.34, 0.34, '#23262e'); k.box(0, 0.2, -0.28, 0.26, 0.3, 0.55, c); k.box(0, 0.5, -0.24, 0.24, 0.1, 0.52, '#2b3140'); k.box(0, 0.14, 0.08, 0.24, 0.08, 0.4, HK.steelD); k.box(0, 0.2, 0.32, 0.28, 0.5, 0.1, c, { rx: -0.2 }); k.box(0, 0.74, 0.27, 0.5, 0.05, 0.06, '#2b3140'); k.box(0, 0.62, -0.52, 0.3, 0.26, 0.26, '#f4f1ea'); }); }
/* A round or square sign on its post, face to +z: what = 'in' one way, 'no' no entry, 'bus' the stop, 'p' parking */
function hkSign(k, x, z, ry, what) {
  k.at(x, 0.1, z, ry, () => { k.cyl(0, 0, 0, 0.04, 0.045, 2.4, 6, HK.steel);
    if (what === 'no') { k.at(0, 2.2, 0.05, 0, () => { k.box(0, -0.23, 0, 0.3, 0.46, 0.04, '#d8202a'); k.box(0, -0.15, 0, 0.46, 0.3, 0.041, '#d8202a'); k.box(0, -0.195, 0, 0.39, 0.39, 0.042, '#d8202a'); k.box(0, -0.055, 0.025, 0.34, 0.11, 0.02, '#ffffff'); }); }
    else if (what === 'in') { k.box(0, 2.0, 0.05, 0.62, 0.3, 0.04, '#1f5fc0'); k.box(-0.05, 2.12, 0.075, 0.34, 0.06, 0.01, '#ffffff'); for (const v of [1, -1]) k.beam([0.22, 2.15, 0.08], [0.08, 2.15 + v * 0.1, 0.08], 0.05, '#ffffff'); }
    else if (what === 'bus') { k.box(0, 1.62, 0.05, 0.42, 0.9, 0.05, '#f4f1ea'); k.box(0, 2.26, 0.08, 0.42, 0.26, 0.02, '#d8202a'); for (let i = 0; i < 4; i++) k.box(0, 1.72 + i * 0.13, 0.08, 0.32, 0.06, 0.01, i % 2 ? '#1f5fc0' : '#2b3140'); }
  });
}
/* Glass and steel with a lit poster: where people wait for the bus; +z = towards the street, 3 x 0.8 m */
function hkShelter(k, i, r) {
  for (const x of [-1.4, 1.4]) k.box(x, 0.1, -0.3, 0.08, 2.15, 0.08, HK.steelD); k.box(0, 2.25, 0.02, 3.3, 0.09, 0.95, '#d8433a'); k.lit(-2, () => k.box(0, 2.2, 0.1, 2.9, 0.04, 0.12, '#fff1cc')); k.box(0, 0.5, -0.34, 1.7, 1.45, 0.04, '#a9d3e0'); neon(k, 1.02, 1.25, -0.26, 0.62, 1.3, HK_BOARDS[i % 8], 0, 1.7); k.box(1.02, 0.55, -0.31, 0.72, 1.42, 0.05, HK.dark);
  k.box(-0.45, 0.46, -0.12, 1.5, 0.06, 0.32, HK.steel); for (const x of [-1, 0.1]) k.box(x, 0.1, -0.12, 0.06, 0.36, 0.26, HK.steelD); k.mark(0, 2.1, 0.2, '#ffe2b0', 0.8, 2.2);
}
/* Things of the pavement, each no more than 0.9 x 0.5 m, front to +z */
const HK_THINGS = [
  (k, r) => { for (const e of [-0.3, 0.3]) { k.box(e, 0.1, 0, 0.56, 1.5, 0.42, e > 0 ? '#d8262f' : '#f4f1ea'); neon(k, e, 1.06, 0.22, 0.46, 0.8, e > 0 ? '#ff5a4a' : '#5ad0ff', 0, 1.5); } k.mark(0, 1.1, 0.4, '#ffd9c0', 0.55, 1.3); },
  (k) => { k.box(0, 0.1, 0, 0.8, 0.95, 0.42, '#2f7a4c'); k.box(0, 1.02, 0.04, 0.9, 0.05, 0.56, '#3f9a62'); for (let i = 0; i < 4; i++) k.box(-0.3 + i * 0.2, 1.07, 0.05, 0.16, 0.05 + (i % 2) * 0.03, 0.34, ['#f4f1ea', '#d8433a', '#ffd36a', '#8fc6dd'][i]); k.beam([0, 1.1, -0.16], [0, 1.9, -0.16], 0.05, HK.steelD); k.box(0, 1.86, 0.06, 1.05, 0.05, 0.75, '#d8433a', { rx: 0.14 }); },
  (k) => { k.box(0, 0.1, 0, 0.42, 0.78, 0.38, '#e8762a'); k.box(0, 0.88, 0, 0.48, 0.08, 0.44, '#2b3140'); k.box(0, 0.6, 0.2, 0.26, 0.1, 0.01, '#2b3140'); },
  (k) => { planter(k, 0, 0, 0.95, 0.45, 0.1); },
  (k) => { k.box(0, 0.1, 0, 0.66, 1.05, 0.36, '#8f9aa5'); k.box(0, 0.35, 0.185, 0.5, 0.6, 0.01, '#7f8a95'); k.box(0, 1.15, 0, 0.7, 0.05, 0.4, '#aab4be'); },
  (k) => { k.cyl(0, 0.1, 0, 0.13, 0.15, 0.55, 8, '#d8262f'); k.ball(0, 0.68, 0, 0.14, '#d8262f', { detail: 0 }); for (const e of [-1, 1]) k.box(e * 0.17, 0.42, 0, 0.08, 0.12, 0.12, '#f4c430'); },
  (k) => { k.box(0, 0.1, 0, 0.4, 1.1, 0.4, '#1f8f5a'); k.box(0, 0.95, 0.205, 0.26, 0.07, 0.01, '#f4f1ea'); k.box(0, 1.2, 0, 0.46, 0.08, 0.46, '#17704a'); }];
/* A string of railing between the pavement and the lanes, as everywhere in the middle of Hong Kong: from d0 to d1 along the street, off = how far from its middle */
function hkRailing(k, at, d0, d1, off, c = '#c8ced6') {
  const n = Math.max(1, Math.round((d1 - d0) / 1.3)); let q = null; for (let i = 0; i <= n; i++) { const p = at(d0 + (d1 - d0) * i / n), v = [p[0] + p[2] * off, p[1] + p[3] * off]; k.box(v[0], 0.1, v[1], 0.06, 0.86, 0.06, HK.steelD); if (q) for (const y of [0.42, 0.68, 0.93]) k.beam([q[0], y, q[1]], [v[0], y, v[1]], y > 0.9 ? 0.06 : 0.035, c); q = v; }
}
/* What stands in the two kinds of street for cars that are not like the others (KINDS in streets.js) */
function hkRoad(k, e, o) {
  const r = rng(Math.floor(e.len * 31) + 9), n = e.pts.length - 1, at = (d) => { const t = Math.max(0, Math.min(n - 1e-6, d / e.len * n)), i = Math.floor(t), p = e.pts[i], q = e.pts[i + 1]; return p.map((v, j) => v + (q[j] - v) * (t - i)); };
  const near = (list, x, z, pad) => Math.min(9e9, ...list.flatMap((q) => q.pts.map((p) => Math.hypot(p[0] - x, p[1] - z) - pad(q)))), cars = (x, z) => near(Streets.edges.filter((q) => q !== e), x, z, (q) => q.wide), other = (x, z) => near(Streets.walks, x, z, (q) => q.foot) < 1, busy = (x, z, s = 0) => cars(x, z) < 3.1 + s || near(Streets.walks, x, z, (q) => q.foot) < 0.3 + s || o.atDoor(x, z) || o.stops.some((q) => Math.hypot(q.x - x, q.z - z) < 2.6) || !onLand(x, z, 2) || inWater(x, z);
  const put = (d, off, s, fn, room = 0) => { const p = at(d), x = p[0] + p[2] * off * s, z = p[1] + p[3] * off * s; if (busy(x, z, room)) return false; k.at(x, 0, z, Math.atan2(-p[2] * s, -p[3] * s), fn); return true; };
  if (e.alley) {
    hkAcross(k, e, o, r, at, (x, z) => cars(x, z) + 2, other, false);
    /* close to the walls, now on this side, now on the other: scooters, crates, machines; the pavement stays open beside them */
    let side = r() < 0.5 ? 1 : -1; for (let d = 6; d < e.len - 5.5; d += 2.6 + r() * 1.8) {
      const q = r(), p = at(d), s = side; side = -side; if (!o.house(p[0] + p[2] * s * 3.2, p[1] + p[3] * s * 3.2)) continue;
      if (q < 0.34) put(d, 2.46, s, () => { for (let i = 0; i < 2; i++) hkScooter(k, -0.36 + i * 0.72, 0.05, Math.PI + 0.5, ['#d8433a', '#2f8fae', '#f4f1ea', '#ffb01f', '#3a4152'][Math.floor(r() * 5)]); }); else if (q < 0.8) put(d, 2.48, s, () => HK_THINGS[Math.floor(r() * HK_THINGS.length)](k, r));
      else put(d, 2.48, s, () => { for (let i = 0; i < 3; i++) k.box(-0.35 + i * 0.36, 0.1 + (i === 1 ? 0 : 0), 0, 0.33, 0.3 + (i % 2) * 0.28, 0.36, ['#c79a63', '#3f7fae', '#d8a860'][i]); });
    }
    hkClutter(k, e, o, r, at, 2.8, 0.7, (x, z) => busy(x, z, 0) || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 1));
    /* lamps on the walls */
    for (let d = 5; d < e.len - 4; d += 6.5) { const s = Math.round(d / 6.5) % 2 ? 1 : -1, p = at(d), x = p[0] + p[2] * s * 2.8, z = p[1] + p[3] * s * 2.8; if (!o.house(x + p[2] * s * 0.5, z + p[3] * s * 0.5)) continue; k.at(x, 2.75, z, Math.atan2(-p[2] * s, -p[3] * s), () => { k.beam([0, 0, -0.1], [0, 0.12, 0.5], 0.05, HK.steelD); k.lit(-1.9, () => k.ball(0, 0.02, 0.5, 0.13, '#ffe2a0', { detail: 0 })); k.mark(0, 0, 0.55, '#ffc070', 0.95, 2.6); }); }
    /* the signs at both ends: one way in, no entry from the other side */
    for (const end of [0, 1]) for (let d = 3.2; d < 6.5; d += 0.3) { const p = at(end ? e.len - d : d), s = 1, x = p[0] + p[2] * 1.62 * (end ? -s : s), z = p[1] + p[3] * 1.62 * (end ? -s : s); if (cars(x, z) < 2.75) continue; hkSign(k, x, z, Math.atan2(end ? -p[3] : p[3], end ? p[2] : -p[2]) + Math.PI, end ? 'no' : 'in'); break; }
    return;
  }
  /* ---- the green strip: a hedge with flowers, small trees, tall lamps with an arm to both sides ---- */
  const feet = (x, z, a) => o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < a), low = underMetro(e), L = MEDIAN;
  for (const [a, b] of Streets.strips(e)) {
    let i = 0; for (let d = a + 0.35; d < b - 0.35; d += 0.92, i++) { const p = at(d), ry = Math.atan2(-p[3], p[2]) + Math.PI / 2; if (feet(p[0], p[1], 1.15)) continue; const lamp = i % 9 === 4, tree = i % 9 === 0 || i % 9 === 7;
      k.at(p[0], 0.12, p[1], ry, () => {
        k.wave(0.008, () => { if (i % 5 === 2) { for (const [u, v] of [[-0.25, -0.2], [0.2, 0.18], [-0.12, 0.25], [0.28, -0.24]]) k.ball(u, 0.2, v, 0.2, ['#e8476a', '#ffb01f', '#ffffff', '#e884c0'][(i + Math.round(u * 8) + 8) % 4], { detail: 0, sy: 0.8 }); } else { k.box(0, 0, 0, 0.78, 0.46 + (i % 3) * 0.05, L * 1.35, i % 2 ? '#4f9a4a' : '#5aa852', { taper: 0.9 }); k.box(0.1, 0.44, -0.12, 0.5, 0.12, 0.5, '#6cba5c', { taper: 0.7 }); } });
        if (tree && !lamp) { k.cyl(0, 0, 0, 0.07, 0.11, 1.7, 6, '#7a6048'); k.wave(0.03, () => { k.ball(0, 2.2, 0, 0.72, '#57a552', { sy: 0.85 }); k.ball(0.32, 2, 0.2, 0.44, '#6fbb5c', { detail: 0 }); k.ball(-0.3, 2.45, -0.14, 0.42, '#7cc466', { detail: 0 }); }); }
        if (lamp) { const h = low ? 4.35 : 6; k.cyl(0, 0, 0, 0.14, 0.2, 0.7, 8, HK.steelD); k.cyl(0, 0.6, 0, 0.06, 0.1, h - 0.6, 8, HK.steel); for (const s of [1, -1]) { k.beam([0, h - 0.35, 0], [0, h, s * 1.05], 0.07, HK.steel); k.box(0, h - 0.04, s * 1.5, 0.3, 0.1, 1, HK.steel); k.lit(-2.3, () => k.box(0, h - 0.08, s * 1.52, 0.22, 0.05, 0.86, '#fff0cf')); k.mark(0, h - 0.2, s * 1.6, '#ffd592', 1.15, 3.6); } tube(k, 0.09, 1, 0, 0.03, h - 2, 0.05, '#ffb01f', 1); }
      });
    }
  }
  /* ---- both pavements: shelters behind the buses, railings where nobody stops, lamps and all the rest at the kerb between the bays ---- */
  const K = 1.92 + e.wide, bays = e.bays.map(([s, d, m, what]) => ({ s, a: d, b: d + m * (what === 'bus' ? 4.1 : 2.5) + 1.6, what }));
  for (const s of [1, -1]) {
    const own = bays.filter((q) => q.s === s).sort((a, b) => a.a - b.a); let no = 0;
    for (const q of own) if (q.what === 'bus') { for (let d = q.a + 3; d < q.b - 2.6; d += 5.2) { const i = no++; if (!put(d, K + 2.0, s, () => hkShelter(k, i + (s > 0 ? 3 : 0), r), 0.6)) continue; put(d + 2.2, K + 1.72, s, () => hkSign(k, 0, 0, Math.PI / 2 * -s, 'bus')); for (let j = 0; j < 2 + (i % 2); j++) put(d - 0.9 + j * 0.62, K + 1.78, s, () => hkShopper(k, 0, 0, (r() - 0.5) * 0.9, Math.floor(r() * 21))); } }
      else put((q.a + q.b) / 2, K + 1.75, s, () => { hkSign(k, 0, 0, 0, 'none'); k.box(0, 2.0, 0.05, 0.7, 0.34, 0.05, '#d3222b'); k.box(0, 2.1, 0.08, 0.5, 0.1, 0.01, '#ffffff'); });
    let from = 0; for (const q of [...own, { a: e.len, b: e.len }]) { const a = from + 0.4, b = q.a - 0.4; from = q.b; let open = null; for (let d = a; d <= b + 0.01; d += 0.4) { const p = at(d), x = p[0] + p[2] * (K + 0.34) * s, z = p[1] + p[3] * (K + 0.34) * s, ok = !busy(x, z, 2.4) && Object.keys(NODES).every((v) => Math.hypot(NODES[v][0] - p[0], NODES[v][1] - p[1]) > (Streets.deg[v] > 2 ? 11 : Streets.meet[v] > 2 ? 3 : 0)) && d + 0.4 <= b; if (ok && open === null) open = d; if (!ok && open !== null) { if (d - open > 1.4) hkRailing(k, at, open, d - 0.2, (K + 0.34) * s); open = null; } } }
    for (let i = 1; i < own.length; i++) { const d = (own[i - 1].b + own[i].a) / 2, w = own[i].a - own[i - 1].b; put(d, K + 0.95, s, () => { k.cyl(0, 0.1, 0, 0.05, 0.09, 3.9, 7, HK.steel); k.beam([0, 3.8, 0], [0, 4.05, 0.9], 0.06, HK.steel); k.lit(-2.2, () => k.box(0, 3.96, 1, 0.24, 0.07, 0.5, '#fff0cf')); k.mark(0, 3.8, 1, '#ffd592', 1.05, 3.2); neon(k, 0.34, 2.6, 0, 0.5, 1.3, HK_BOARDS[i % 8], 0, 1.6); k.box(0.34, 1.9, -0.04, 0.56, 1.4, 0.05, HK.dark); }); if (w > 3) { put(d - 1.1, K + 0.85, s, () => HK_THINGS[(i + 1) % 7](k, r)); put(d + 1.1, K + 0.85, s, () => HK_THINGS[(i * 3 + 2) % 7](k, r)); } }
    /* along the fronts of the houses */
    for (let d = 3; d < e.len - 2; d += 2.4 + r() * 2) { const p = at(d); if (!o.house(p[0] + p[2] * s * 6.6, p[1] + p[3] * s * 6.6)) continue; put(d, 5.7, s, () => HK_THINGS[Math.floor(r() * 5)](k, r), 0.4); }
  }
}
/* A garden to sit in between the walls: a small pond with a pavilion, trees and benches, no more than 5 m from its middle */
function hkGarden(k, x, z) {
  pool(k, x, z, 3.1, 2.5, 0, TAU, 0.22, 16, 5); rim(k, arcPts(x, z, 3.3, 2.7, 0, TAU, 16), 0, 0.34, 0.5, HK.steel);
  k.at(x, 0, z, 0.4, () => { k.cyl(0, 0, 0, 1.5, 1.7, 0.5, 8, C.grassDark); HK_THEME.pavilion(k); }, 0.72);
  for (const [a, q] of [[0.75, 5], [2.4, 5], [3.9, 5], [5.5, 5]]) HK_THEME.parkTree(k, x + Math.cos(a) * q, z + Math.sin(a) * 4.6, Math.round(a), 0.8);
  for (const a of [0, Math.PI]) k.bench(x + Math.cos(a) * 4.5, z, Math.atan2(-Math.cos(a), 0), 0);
  for (let i = 0; i < 10; i++) { const a = i / 10 * TAU + 0.3; bloom(k, x + Math.cos(a) * 4, 0.34, z + Math.sin(a) * 3.3, 0.26, ['#e884c0', '#ffb01f', '#ffffff'][i % 3]); }
}
/* Cars stay outside: a rack of open floors beside the streets that go round the town */
function hkCarRack(k, r) {
  const F = 3 + Math.floor(r() * 2), h = 1.75, cols = ['#d8433a', '#f4f6f8', '#2f8fae', '#f0b43a', '#3a4152', '#9aa3b0']; k.box(0, 0, 0, 7.8, 0.12, 6.2, '#a39f98');
  for (let f = 0; f <= F; f++) { if (f) k.box(0, f * h - 0.08, 0, 7.8, 0.2, 6.2, '#c9ced6'); if (f < F) for (const z of [3.02, -3.02]) { if (f || z < 0) k.box(0, f * h + 0.12, z, 7.8, 0.42, 0.08, f % 2 ? '#aeb6c2' : '#dfe4e9'); } if (f < F) for (const x of [3.82, -3.82]) k.box(x, f * h + 0.12, 0, 0.08, 0.42, 6.1, '#c6ced8');
    for (let i = 0; i < 4; i++) for (const z of [1.55, -1.55]) if (r() < 0.78 && !(f === 0 && z > 0 && i === 3)) { const x = -2.7 + i * 1.8, c = cols[Math.floor(r() * 6)]; k.box(x, f * h + 0.24, z, 0.92, 0.34, 1.9, c); k.box(x, f * h + 0.56, z - 0.08, 0.8, 0.3, 1.05, '#2b3a4a'); k.box(x, f * h + 0.84, z - 0.08, 0.76, 0.05, 0.95, c); } }
  for (const x of [-3.75, -0.9, 0.9, 3.75]) for (const z of [-2.9, 2.9]) k.box(x, 0.12, z, 0.24, F * h, 0.24, '#8b93a2'); k.box(3, 0, -2.4, 1.6, F * h + 1.9, 1.3, '#dfe4e9'); tube(k, 2.18, 0.4, -1.72, 0.07, F * h + 1.2, 0.07, '#19e3ff'); k.box(3, F * h + 0.55, -1.7, 1.3, 1.3, 0.08, '#2f6fc0'); k.lit(-1.5, () => { k.box(2.8, F * h + 0.75, -1.65, 0.16, 0.9, 0.02, '#ffffff'); k.box(3.05, F * h + 1.51, -1.65, 0.4, 0.14, 0.02, '#ffffff'); k.box(3.05, F * h + 1.13, -1.65, 0.4, 0.14, 0.02, '#ffffff'); k.box(3.24, F * h + 1.2, -1.65, 0.14, 0.4, 0.02, '#ffffff'); }); for (let f = 0; f < F; f++) k.mark(0, f * h + 1.2, 2.6, '#cfe6ff', 0.6);
}
/* What fills the open ground, see places.js: tea stalls, night markets, tai chi, containers turned into bars, small gardens */
/* one dolphin of polished steel in the middle of its leap: it comes out of the water behind and bends over it */
function hkDolphin(k, S) {
  const N = 9, T = 6, Q = (t) => { const a = -0.45 + t * 2.75; return [-Math.cos(a) * 1.5, 0.15 + Math.sin(a) * 1.5, a]; }, rad = (t) => 0.44 * Math.pow(Math.sin(Math.PI * Math.min(1, 0.05 + 0.9 * t)), 0.75) * (t < 0.62 ? 0.42 + 0.94 * t : 1), at = (i, j) => { const t = i / N, [z, y, a] = Q(t), r = rad(t), f = j / T * Math.PI * 2, n = Math.cos(f) * r; return [Math.sin(f) * r * 0.86 * S, (y + Math.sin(a) * n) * S, (z - Math.cos(a) * n) * S]; };
  const face = (A, B, C, m, c) => { const u = B.map((v, i) => v - A[i]), w = C.map((v, i) => v - A[i]), n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]], o = n[0] * (A[0] - m[0]) + n[1] * (A[1] - m[1]) + n[2] * (A[2] - m[2]); k.raw(o > 0 ? [...A, ...B, ...C] : [...A, ...C, ...B], c); };
  for (let i = 0; i < N; i++) { const [z, y] = Q((i + 0.5) / N), m = [0, y * S, z * S]; for (let j = 0; j < T; j++) { const c = ['#eef4fa', '#c3d2e0', '#8fa6bc', '#6f88a2', '#8fa6bc', '#c3d2e0'][j], A = at(i, j), B = at(i + 1, j), C = at(i + 1, j + 1), D = at(i, j + 1); face(A, B, C, m, c); face(A, C, D, m, shadeHex(c, 1.05)); } }
  const fin = (A, B, C, c) => { k.raw([...A, ...B, ...C], c); const e = 0.03 * S; k.raw([A[0] + e, A[1], A[2], C[0] + e, C[1], C[2], B[0] + e, B[1], B[2]], c); }, P = (t, up, x = 0) => { const [z, y, a] = Q(t); return [x * S, (y + Math.sin(a) * up) * S, (z - Math.cos(a) * up) * S]; };
  fin(P(0.42, 0.34), P(0.66, 0.38), P(0.4, 0.86), '#a9bccf'); for (const e of [-1, 1]) fin(P(0.7, -0.12, e * 0.34), P(0.82, -0.1, e * 0.28), P(0.58, -0.4, e * 0.95), '#a9bccf'); { const [z, y, a] = Q(1); k.beam([0, y * S, z * S], [0, (y - 0.3 * Math.cos(a - 1.7)) * S, (z + 0.26) * S], 0.13 * S, '#d5e0ea'); }
}
/* The dolphins over their mirror of water, benches and palms around it */
function hkDolphins(k) {
  k.box(0, 0.02, 0, 8, 0.1, 7.5, '#b9bec6'); k.box(0, 0.12, 0, 6.4, 0.3, 5.6, '#dfe3e8'); k.box(0, 0.42, 0, 6, 0.05, 5.2, '#2f7f9c'); k.lit(0.06, () => { for (const [x, z, w, d, c] of [[-1.5, 0.9, 2.6, 3, '#4fa9c4'], [1.4, -1.1, 2.9, 2.6, '#6cc3d8'], [1.7, 1.5, 2.2, 1.6, '#3f97b4'], [-1.7, -1.6, 2, 1.5, '#8ad6e4']]) k.box(x, 0.47, z, w, 0.04, d, c); }); for (const e of [-1, 1]) { k.box(e * 3.1, 0.42, 0, 0.2, 0.16, 5.6, '#eef1f4'); k.box(0, 0.42, e * 2.7, 6, 0.16, 0.2, '#eef1f4'); }
  k.at(0.1, 0.42, -0.2, 0.5, () => hkDolphin(k, 1.35)); k.at(-1.75, 0.42, 0.5, 0.25, () => hkDolphin(k, 0.72)); k.at(1.7, 0.42, 0.9, 0.85, () => hkDolphin(k, 0.82)); for (const [x, z] of [[0.6, -1.6], [-2.1, -0.4], [1.1, 0.2]]) k.wave(0.012, () => k.ball(x, 0.46, z, 0.34, '#eaf8fc', { detail: 0, sy: 0.35 }));
  SHINE(k, 1, () => { for (const [x, z] of [[-2.6, 2.2], [2.6, 2.2], [2.6, -2.2], [-2.6, -2.2]]) k.box(x, 0.47, z, 0.3, 0.12, 0.3, '#7fe9ff'); }); for (const e of [-1, 1]) k.bench(e * 3.6, 1.2, -e * Math.PI / 2, 0.12); k.palm(-3.55, -2.9, 0.75, 0.12); k.palm(3.55, -2.9, 0.68, 0.12); k.mark(0, 1.4, 2.2, '#7fe9ff', 1.3); k.mark(-2, 0.9, -1.5, '#c18bff', 0.9);
}
const HK_SPOTS = [
  { n: 60, w: 6.4, d: 6.4, gap: 7.4, tries: 30000, tall: true, make: (k, r) => hkEstate(k, r) },
  { n: 170, w: 3.5, d: 3.5, gap: 4.1, tries: 60000, tall: true, make: (k, r) => hkPencil(k, r) },
  { n: 2, w: 7.4, d: 6.4, gap: 60, make(k, r) {      /* the old Man Mo Temple between the towers: grey walls, green tiles, red doors, coils of incense under the porch, a bronze urn in the yard */
    FLOOR(k, 7.4, 6.4, 0.1, '#b4b0a6'); const W = '#9aa3a0', J = HK.jade, D = '#6fae8a';
    for (const [x, w, h] of [[0, 3.1, 2.5], [-2.55, 1.9, 1.95], [2.55, 1.9, 1.95]]) {
      k.box(x, 0.08, -1.5, w + 0.2, 0.34, 3, '#c9c6bd'); k.box(x, 0.42, -1.65, w, h, 2.5, W); for (let j = 1; j < 5; j++) k.box(x, 0.42 + h * j / 5, -0.395, w, 0.025, 0.01, '#7f8886');
      k.box(x, 0.42 + h, -1.5, w + 0.15, 0.16, 2.9, '#e9e2d0'); k.jroof(x, 0.56 + h, -1.5, w + 0.9, 3.7, x ? 0.85 : 1.15, '#4f8f72', { trim: J, ridge: w * 0.85, under: '#a8382c', up: 0.35, tip: C.gold });
    }
    const y = 4.45; for (const e of [-1, 1]) { k.beam([e * 0.25, y, -1.5], [e * 0.95, y + 0.32, -1.5], 0.14, D); k.beam([e * 0.95, y + 0.32, -1.5], [e * 1.2, y + 0.7, -1.5], 0.1, D); } k.ball(0, y + 0.18, -1.5, 0.17, '#ff5a3a', { detail: 0 });      // two dragons and the pearl on the ridge
    for (const e of [-1, 1]) { k.cyl(e * 1.15, 0.42, 0.1, 0.11, 0.13, 2.4, 7, HK.red); k.box(e * 0.36, 0.42, -0.37, 0.66, 1.65, 0.06, '#c8322a'); k.box(e * 0.36, 1.2, -0.33, 0.12, 0.12, 0.03, C.gold); } k.box(0, 2.35, -0.3, 1.9, 0.42, 0.08, '#2a2a30'); neon(k, 0, 2.56, -0.24, 1.6, 0.32, '#ffb01f', 0, 1.1);
    for (const e of [-1, 1]) k.lit(-0.2, () => { k.cyl(e * 2.55, 1.35, -0.4, 0.42, 0.42, 0.03, 10, '#ffcf8a', { rx: Math.PI / 2 }); }); for (let i = 0; i < 3; i++) k.box(0, 0.08 + i * 0.12, 0.95 - i * 0.26, 2.2, 0.12, 0.3, '#dcd9d0');
    for (const x of [-0.62, 0, 0.62]) for (let j = 0; j < 4; j++) k.torus(x, 2.5 - j * 0.13, 0.35, 0.07 + j * 0.075, 0.022, 9, j % 2 ? '#e8b85a' : '#d9a03a');      // the coils burn for days
    k.cyl(0, 0.08, 1.9, 0.42, 0.5, 0.16, 8, '#c9c6bd'); k.cyl(0, 0.24, 1.9, 0.42, 0.28, 0.46, 9, HK.bronze); k.torus(0, 0.7, 1.9, 0.42, 0.05, 10, HK.bronzeL); for (let i = 0; i < 6; i++) { const a = i * 1.05, x = Math.cos(a) * 0.2, z = 1.9 + Math.sin(a) * 0.2; k.beam([x, 0.66, z], [x * 1.3, 1.15, z], 0.025, HK.red); k.lit(0.8, () => k.box(x * 1.3, 1.15, z, 0.05, 0.05, 0.05, '#ff8a3a')); }
    for (const e of [-1, 1]) { k.lantern(e * 1.75, 2.15, 0.2, 0.2); k.at(e * 1.7, 0.08, 1.35, 0, () => { k.box(0, 0, 0, 0.42, 0.36, 0.5, '#c9c6bd'); k.ball(0, 0.6, 0, 0.22, '#b9b5aa', { detail: 0 }); k.ball(0, 0.88, 0.12, 0.17, '#b9b5aa', { detail: 0 }); }); k.box(e * 3.3, 0.08, 2.2, 0.3, 0.5, 1.7, '#8f9996'); k.box(e * 3.3, 0.58, 2.2, 0.42, 0.12, 1.8, '#4f8f72'); }
    k.bamboo(-3, 0.75, 0.55, 0.1); bauhinia(k, 3, 0.8, 0.5, 0.1); k.mark(0, 2.1, 0.8, '#ff9a4a', 1.1); k.mark(0, 1.1, 2.1, '#ff7a3a', 0.6);
  } },
  { n: 3, w: 9.4, d: 3, gap: 44, make(k, r) {      /* the escalators of Mid-Levels: up through a tube of glass onto a landing, a bar under it */
    const c = HK.neon[Math.floor(r() * 5)], P = (t) => [-4.3 + 6 * t, 0.12 + 2.9 * t]; FLOOR(k, 9.4, 3, 0.1, '#a2a7b0'); k.box(3.1, 0.08, 0, 2.8, 0.12, 2.3, '#8a5a3a'); k.box(3.1, 2.9, 0, 3.1, 0.24, 2.5, '#d9dde2'); for (const [x, z] of [[1.75, 1], [1.75, -1], [4.45, 1], [4.45, -1]]) k.box(x, 0.08, z, 0.16, 5, 0.16, HK.steel);
    const n = 12; for (let i = 0; i < n; i++) { const [x, y] = P((i + 0.5) / n); k.box(x, y - 0.16, 0, 6 / n + 0.02, 0.24, 0.74, i % 2 ? '#4a4f5a' : '#5a606c'); k.box(x, y - 0.12, 0.72, 6 / n + 0.02, 0.2, 0.62, i % 2 ? '#b9bec6' : '#a9afb8'); }
    for (const z of [-0.42, 0.38, 1.08]) { const [x0, y0] = P(0), [x1, y1] = P(1); k.beam([x0, y0 + 0.72, z], [x1, y1 + 0.72, z], 0.07, '#2a2e38'); k.beam([x0, y0 + 0.4, z], [x1, y1 + 0.4, z], 0.04, '#8fd0e4'); }
    for (let i = 0; i <= 5; i++) { const [x, y] = P(i / 5); for (const z of [-0.62, 1.22]) k.box(x, Math.max(0.08, y - 0.4), z, 0.09, Math.min(y + 2.02, 2.42), 0.09, HK.steel); } { const [x0, y0] = P(0), [x1, y1] = P(1); for (let i = 0; i <= 8; i++) { const x = x0 - 0.2 + (x1 - x0 + 0.2) * i / 8, y = y0 + 1.95 + (y1 - y0) * i / 8, q = i % 2 ? '#f4f6f8' : c; k.beam([x, y - 0.25, -0.7], [x, y + 0.2, -0.3], 0.1, q); k.beam([x, y + 0.2, -0.3], [x, y + 0.2, 0.9], 0.1, q); k.beam([x, y + 0.2, 0.9], [x, y - 0.25, 1.3], 0.1, q); } SHINE(k, 1.5, () => { for (const z of [-0.68, 1.28]) k.beam([x0 - 0.3, y0 + 1.72, z], [x1, y1 + 1.82, z], 0.07, c); }); }
    for (let i = 0; i < 7; i++) k.box(3.1, 5.05, -1.2 + i * 0.4, 3.4, 0.12, 0.16, i % 2 ? '#eef2f5' : c); tube(k, 3.1, 5, 1.42, 3.4, 0.08, 0.05, c, 1.5); for (const z of [-1.15, 1.15]) { k.box(3.1, 3.9, z, 3, 0.05, 0.05, HK.steel); for (let i = 0; i < 6; i++) k.box(1.8 + i * 0.52, 3.14, z, 0.04, 0.78, 0.04, HK.steel); }
    hbMan(k, -1.6, P(0.45)[1] + 0.05, 0, 0); hbMan(k, 0.1, P(0.73)[1] + 0.05, 0, 1); hbMan(k, -0.5, P(0.63)[1] + 0.05, 0, 2); hbMan(k, -2.9, P(0.23)[1] + 0.05, 0, 3); hbMan(k, 0.9, P(0.866)[1] + 0.05, 0.72, 0); hbMan(k, 2.7, 3.12, 0.5, 2); hbMan(k, 3.9, 3.12, -0.4, 3); k.box(3.1, 0.2, -0.85, 2.6, 2.5, 0.12, '#3a4152'); k.lit(-0.2, () => k.box(3.1, 1.2, -0.76, 2.1, 0.8, 0.05, '#ffdca0')); k.box(3.1, 0.2, -0.1, 2, 0.8, 0.35, '#b98a5c'); neon(k, 3.1, 2.45, 1.02, 2.3, 0.45, c); k.box(3.1, 2.2, 0.96, 2.4, 0.5, 0.05, HK.dark); for (let i = 0; i < 3; i++) k.cyl(2.4 + i * 0.7, 0.2, 0.45, 0.15, 0.05, 0.5, 7, HK.steel);
    k.mark(3.1, 1.8, 0.7, '#ffbe6a', 1); k.mark(-1, 2.4, 0.4, c, 0.8);
  } },
  { n: 8, w: 7.8, d: 5, gap: 26, make(k, r) {      /* a piece of the night market: two rows of stalls under cloth, a lane between them, bulbs and red lanterns over it */
    FLOOR(k, 7.8, 5, 0.1, '#a9adb6'); const T = ['#d8322a', '#2f6fc0', '#e8a02e', '#2f9e7c', '#8a4ac0'], o = Math.floor(r() * 5), G = ['#ff9a4a', '#7db84c', '#e8476a', '#ffd36a', '#19a3c0', '#f4f1ea'];
    for (const e of [-1, 1]) for (let i = 0; i < 4; i++) {
      const x = -2.85 + i * 1.9, z = e * 1.75, c = T[(o + i + (e > 0 ? 2 : 0)) % 5]; k.box(x, 0.08, z, 1.6, 0.62, 0.95, '#6b4a34'); k.box(x, 0.7, z, 1.7, 0.05, 1.05, '#c79a63'); for (const q of [-0.78, 0.78]) k.box(x + q, 0.08, z + e * 0.45, 0.05, 1.9, 0.05, HK.steelD);
      for (let j = 0; j < 4; j++) k.box(x - 0.66 + j * 0.44, 1.92, z, 0.44, 0.05, 1.5, j % 2 ? '#f4f1ea' : c, { rx: e * 0.2 }); const what = (i + o + (e > 0 ? 1 : 0)) % 4;
      if (what === 0) for (let j = 0; j < 8; j++) k.ball(x - 0.56 + (j % 4) * 0.37, 0.86, z - 0.2 + (j >> 2) * 0.4, 0.15, G[(j + i) % 4], { detail: 0 });
      else if (what === 1) for (let j = 0; j < 4; j++) { k.cyl(x - 0.54 + j * 0.36, 0.75, z, 0.15, 0.15, 0.2, 7, '#c9a06a'); k.cyl(x - 0.54 + j * 0.36, 0.95, z, 0.16, 0.14, 0.05, 7, '#e8d0a0'); }
      else if (what === 2) { k.beam([x - 0.7, 1.6, z + e * 0.4], [x + 0.7, 1.6, z + e * 0.4], 0.03, HK.steelD); for (let j = 0; j < 5; j++) k.box(x - 0.56 + j * 0.28, 1.08, z + e * 0.4, 0.22, 0.5, 0.05, G[(j + o) % 6]); for (let j = 0; j < 3; j++) k.box(x - 0.45 + j * 0.45, 0.75, z, 0.34, 0.1, 0.5, G[(j + 3) % 6]); }
      else for (let j = 0; j < 6; j++) k.box(x - 0.5 + (j % 3) * 0.5, 0.75, z - 0.2 + Math.floor(j / 3) * 0.42, 0.3, 0.14 + (j % 3) * 0.08, 0.26, G[(j * 2 + i) % 6]);
      k.lit(-1.9, () => k.ball(x, 1.66, z - e * 0.2, 0.1, '#ffe6a8', { detail: 0 }));
    }
    for (const x of [-3.7, 3.7]) { for (const z of [-0.95, 0.95]) k.box(x, 0.08, z, 0.09, 2.9, 0.09, HK.steelD); k.box(x, 2.98, 0, 0.09, 0.09, 2, HK.steelD); } const c = HK.neon[o]; k.box(3.7, 2.45, 0, 0.08, 0.62, 1.7, HK.dark); k.at(3.75, 0, 0, Math.PI / 2, () => neon(k, 0, 2.76, 0.03, 1.6, 0.52, c));
    for (const z of [-0.8, 0.8]) { let q = null; for (let j = 0; j <= 8; j++) { const t = j / 8, p = [-3.7 + t * 7.4, 2.95 - 1.4 * t * (1 - t), z]; if (q) k.beam(q, p, 0.02, '#3a3f48'); q = p; if (j && j < 8) k.lit(-1.75, () => k.ball(p[0], p[1] - 0.14, z, j % 2 ? 0.15 : 0.08, j % 2 ? '#ff4a35' : '#ffe2a0', { detail: 0, sy: j % 2 ? 0.85 : 1 })); } }
    for (const x of [-2, 2]) k.mark(x, 1.7, 0, '#ff9a4a', 1.15); k.mark(3.9, 2.2, 0, c, 0.8);
  } },
  { n: 9, w: 6, d: 4.4, gap: 24, make(k, r) {      /* a food stall under a roof of sheets, with round tables, light in it and a sign over it */
    FLOOR(k, 6, 4.4, 0.1, '#a9adb6'); const c = HK.neon[Math.floor(r() * 5)]; k.box(-1.2, 0.08, -1.1, 3, 0.95, 1.4, '#2f7a66'); k.box(-1.2, 1.03, -1.1, 3.1, 0.08, 1.5, '#e4e8ec'); for (const x of [-2.7, 0.3]) for (const z of [-1.8, -0.4]) k.box(x, 0.08, z, 0.08, 2.2, 0.08, HK.steelD); k.box(-1.2, 2.28, -0.9, 3.5, 0.08, 2.4, '#c8402e', { rx: 0.08 });
    k.lit(-0.2, () => k.box(-1.2, 1.12, -1.6, 2.6, 0.9, 0.06, '#ffe0a0')); neon(k, -1.2, 2.72, -0.1, 2.6, 0.6, c); k.box(-1.2, 2.4, -0.16, 2.7, 0.7, 0.06, HK.dark); k.mark(-1.2, 1.9, -0.4, '#ffb45a', 0.9); for (let i = 0; i < 4; i++) k.cyl(-2.2 + i * 0.6, 1.11, -0.9, 0.16, 0.13, 0.2, 8, i % 2 ? HK.steel : '#b98a5c');
    for (const [x, z] of [[1.7, -1], [1.9, 1.1], [-0.9, 1.2]]) { k.cyl(x, 0.08, z, 0.06, 0.06, 0.6, 6, HK.steelD); k.cyl(x, 0.66, z, 0.52, 0.52, 0.06, 10, '#d8433a'); for (let i = 0; i < 4; i++) k.cyl(x + Math.cos(i * 1.57 + 0.5) * 0.78, 0.08, z + Math.sin(i * 1.57 + 0.5) * 0.78, 0.18, 0.15, 0.38, 7, i % 2 ? '#2f8fae' : '#f0b43a'); } } },
  { n: 120, w: 2.8, d: 2.8, gap: 3.1, tries: 60000, tall: true, make: (k, r) => k.at(0, 0, 0, 0, () => hkPencil(k, r), 0.8) },      // the last gaps
  SPOT.market(9, 22, ['#d8322a', '#2f6fc0', '#e8a02e', '#2f9e7c'], ['#ff9a4a', '#7db84c', '#e8476a', '#ffd36a']),
  { n: 8, w: 5.4, d: 5, gap: 30, tall: true, make(k, r) {      /* a pocket garden: water, stones, a tree in bloom, a ribbon of light round it */
    FLOOR(k, 5.4, 5, 0.12, '#a9afb8'); k.slab(arcPts(0, 0, 2.2, 1.9, 0, 6.283, 18).slice(0, -1), 0.16, 0.06, '#6fae55'); k.lit(0.12, () => k.slab(arcPts(0.5, 0.4, 1.1, 0.75, 0, 6.283, 14).slice(0, -1), 0.175, 0, '#3f9fb4')); band(k, ngon(18, 2.26, 0, 1.96), 0.06, 0.09, '#19e3ff', 1.4, 0); bauhinia(k, -1.1, -0.5, 0.85, 0.15); for (const [x, z, q] of [[1.5, -0.5, 0.34], [1.1, -0.9, 0.24], [-0.4, 1.3, 0.26]]) k.ball(x, 0.24, z, q, '#a9aeb6', { detail: 0, sy: 0.8 }); k.bench(0, 2.2, Math.PI, 0.1); } },
  { n: 5, w: 6, d: 3.4, gap: 40, make(k, r) {      /* two containers, one on the other: a bar */
    const a = ['#d8433a', '#2f8fae', '#e8a02e'][Math.floor(r() * 3)]; for (const [x, y, z, w, c] of [[0, 0.06, -0.5, 5.2, a], [0.7, 1.52, -0.5, 3.8, '#3a4152']]) { k.box(x, y, z, w, 1.4, 1.9, c); for (let i = 0; i < w / 0.42; i++) k.box(x - w / 2 + 0.2 + i * 0.42, y + 0.1, z + 0.96, 0.12, 1.2, 0.05, shadeHex(c, 0.85)); } k.lit(-0.2, () => { k.box(-0.8, 0.5, 0.49, 2.2, 0.8, 0.05, '#ffdca0'); k.box(0.8, 1.86, 0.49, 2.2, 0.75, 0.05, '#bfe9ff'); }); k.box(-0.8, 0.4, 0.68, 2.4, 0.08, 0.4, '#b98a5c'); neon(k, 0.7, 3.22, 0.44, 2.6, 0.55, '#ff2f8e'); k.box(0.7, 2.92, 0.38, 2.7, 0.62, 0.06, HK.dark); for (let i = 0; i < 3; i++) k.cyl(-1.6 + i * 0.8, 0.06, 1.1, 0.17, 0.05, 0.6, 7, HK.steel); k.mark(-0.8, 1.2, 0.8, '#ffb45a', 0.8); } },
  SPOT.tables(8, 24, '#a2a7b0', ['#e8476a', '#19a3c0', '#ffd36a', '#8a5bff'], { top: '#f4f6f8', seat: '#3a4152', pot: '#e884c0' }),
  SPOT.tree(20, 9, '#8d929c', (k, r) => { const q = r(); q < 0.4 ? bauhinia(k, 0, 0, 0.85, 0.3) : q < 0.75 ? k.palm(0, 0, 0.8, 0.3) : k.bamboo(0, 0, 0.75, 0.3); }, ['#e884c0', '#ffffff', '#ffb01f']),
  SPOT.bed(10, 12, '#8d929c', ['#e884c0', '#ffffff', '#ff7a4a'], (k, r) => { k.bench(0, 0, 0, 0.05); planter(k, 0, -0.6, 2.4, 0.5, 0.05); })
];
const HK_BLOCKS = { dense: true, lane: hkLane, road: hkRoad, squares: 2, first: [[6, 7.8, 6.2, 30, hkCarRack, (x, z) => x < -64 || x > 79 || Math.abs(z) > 56], [1, 8, 7.5, 6, (k) => hkDolphins(k), (x, z) => Math.abs(z) < 57 && x < 78 && x > -66 && !Streets.walks.some((e) => e.foot < 4 && e.pts.some((p) => Math.hypot(p[0] - x, p[1] - z) < e.foot + 3.9))]],
  eaves: 0.12, walls: HK.wall, base: ['#8b93a2'], roofs: [['#8f949c', '#7f8690']], shutters: ['#4a5a6a'], cloth: ['#d8322a', '#2f6fc0'], mansard: true, floors: [3, 4, 4], flat: 0, court: '#a4a8b0', build: (...a) => inRow(hkHouse)(...a),
  towers: Object.entries(TOWERS).map(([id, T]) => [T.w, T.d, T.at, (k, x, z) => { const from = k.pos.length; T.build(k, Math.min(T.h, hkClear(x, z, T.h, Math.max(T.w, T.d) / 2))); hkSpotlights(k, from, x, z, Math.max(T.w, T.d) / 2); }, (x, z) => hkClear(x, z, T.h, Math.max(T.w, T.d) / 2) / T.h, id]),
  square: (k, n) => {      /* a square with a glass canopy, screens and steps to sit on */
    FLOOR(k, 8.2, 7.7, 0.1, '#a7abb3'); for (let i = 0; i < 3; i++) k.cyl(0, 0.08 + i * 0.16, 0, 2.6 - i * 0.5, 2.6 - i * 0.5, 0.16, 16, i % 2 ? '#8f949e' : '#c1c5cc'); if (n % 2) { k.cyl(0, 0.56, 0, 0.5, 0.7, 0.5, 8, '#a8433a'); for (let i = 0; i < 5; i++) { const a = i / 5 * TAU; k.at(0, 1.05, 0, a, () => { k.ball(0, 0.62, 0.5, 0.42, C.gold, { detail: 1, sy: 1.1 }); k.beam([0, 0, 0], [0, 0.5, 0.4], 0.16, C.goldDark); }); } } else { bauhinia(k, 0, 0, 1.2, 0.55); }
    band(k, ngon(16, 2.6), 0.1, 0.08, n % 2 ? '#ffb01f' : '#ff2f8e', 1.4, 0.03); for (const e of [-1, 1]) { k.box(e * 3.3, 0.06, -2.4, 0.16, 3.1, 0.16, HK.steelD); SHINE(k, 1 + n / 4096, () => k.pane(PANE.screen, [e * 3.3, 2.3, -2.3], [0.62, 0, 0], [0, 0.95, 0], HK.neon[(n + (e > 0 ? 1 : 0)) % 5])); k.box(e * 3.3, 1.3, -2.36, 1.32, 2, 0.08, HK.dark); k.bench(e * 3.2, 1, -e * Math.PI / 2, 0.08); planter(k, e * 2.7, 3.2, 2, 0.6, 0.05); }
  },
  yard(k, t, R) {
    k.cyl(0, 0.02, 0, 1.9, 2, 0.07, 9, '#a4a8b0'); if (t === 0) { bauhinia(k, 0, 0, 0.8, 0.05); k.bench(0, 1.2, Math.PI, 0.08); } else if (t === 1) { for (const [x, z] of [[-0.7, 0], [0.7, 0.2]]) { k.box(x, 0.06, z, 0.8, 0.9, 0.7, '#cfd4d9'); k.cyl(x, 0.96, z, 0.28, 0.28, 0.05, 9, HK.dark); } } else if (t === 2) { planter(k, 0, -0.6, 2.4, 0.7, 0.05); planter(k, 0, 0.7, 2.4, 0.7, 0.05); } else { k.bamboo(-0.5, -0.4, 0.7, 0.05); k.lantern(0.8, 1, 0.5, 0.2); k.box(0.8, 0.05, 0.5, 0.1, 0.8, 0.1, HK.dark); }
  }
};
/* Two searchlights on the highest flat places of the tower that was just built, near its edges. Their beams start in them (extras.towers, scripts/light_show.gd). */
function hkSpotlights(k, from, x, z, r) {
  const tri = []; for (let i = from; i < k.pos.length; i += 9) { const p = k.pos.slice(i, i + 9); if (Math.max(p[1], p[4], p[7]) > 8) tri.push(p); }
  const top = (a, b) => { let best = 0; for (const p of tri) { const d = (p[5] - p[8]) * (p[0] - p[6]) + (p[6] - p[3]) * (p[2] - p[8]); if (Math.abs(d) < 1e-6) continue; const u = ((p[5] - p[8]) * (a - p[6]) + (p[6] - p[3]) * (b - p[8])) / d, v = ((p[8] - p[2]) * (a - p[6]) + (p[0] - p[6]) * (b - p[8])) / d, w = 1 - u - v; if (u < -1e-4 || v < -1e-4 || w < -1e-4) continue; best = Math.max(best, u * p[1] + v * p[4] + w * p[7]); } return best; };
  const spots = []; for (let i = -r + 0.3; i < r; i += 0.3) for (let j = -r + 0.3; j < r; j += 0.3) { const a = x + i, b = z + j, h = top(a, b); if (h < 9 || [[0.3, 0], [-0.3, 0], [0, 0.3], [0, -0.3], [0.22, 0.22], [-0.22, -0.22]].some(([u, v]) => Math.abs(top(a + u, b + v) - h) > 0.05)) continue; spots.push([a, h, b]); }
  if (!spots.length) return; const max = Math.max(...spots.map((q) => q[1])), good = spots.filter((q) => q[1] > max - 5), out = (q) => q[1] * 0.4 + Math.hypot(q[0] - x, q[2] - z), one = good.reduce((a, b) => out(b) + (b[0] + b[2] - x - z) * 0.2 > out(a) + (a[0] + a[2] - x - z) * 0.2 ? b : a), two = good.reduce((a, b) => out(b) + Math.hypot(b[0] - one[0], b[2] - one[2]) > out(a) + Math.hypot(a[0] - one[0], a[2] - one[2]) ? b : a);
  for (const q of Math.hypot(one[0] - two[0], one[2] - two[2]) > 0.9 ? [one, two] : [one]) { k.stack.push(k.m.clone()); k.m.identity(); k.box(q[0], q[1], q[2], 0.62, 0.12, 0.62, HK.dark); k.cyl(q[0], q[1] + 0.12, q[2], 0.2, 0.24, 0.12, 10, HK.steelD); k.m = k.stack.pop(); (window.beams ??= []).push([...q.map((v, i) => Math.round((v + (i === 1 ? 0.5 : 0)) * 1000) / 1000)]); }
}
/* How high something may be here so that no sight and no road in the air is hidden behind it: r = half its width */
function hkClear(x, z, h, r) {
  for (const l of LANDMARKS) { const c = Math.cos(l.ry), s = Math.sin(l.ry); for (let t = 1; t < h * 1.25; t += 0.8) { const dx = x - 0.707 * t - l.x, dz = z - 0.707 * t - l.z; if (Math.abs(c * dx - s * dz) < l.w / 2 + r * 0.7 && Math.abs(s * dx + c * dz) < l.d / 2 + r * 0.7) { h = Math.min(h, Math.max(2.4, t / 1.25)); break; } } }
  for (const e of Streets.decks) for (const p of e.pts) { const dx = p[0] - x, dz = p[1] - z, t = -(dx + dz) * 0.707, off = Math.abs(dx - dz) * 0.707; if (t > 0 && off < r + 1.5 && t < h * 1.2) h = Math.min(h, Math.max(3.2, t / 1.2 + 2.6)); }
  return h;
}
/* The car park: a rack of steel and glass with a screen on it, see buildCarPark() */
/* A car in a rack: three boxes, front to +z, 2 m long */
const hkCar = (k, x, y, z, ry, c) => k.at(x, y, z, ry, () => { k.box(0, 0.1, 0, 0.94, 0.34, 2, c); k.box(0, 0.42, -0.08, 0.82, 0.3, 1.1, '#26343f'); k.box(0, 0.7, -0.08, 0.76, 0.05, 0.95, c); });
const HK_PAINT = ['#d8323a', '#eef1f4', '#2f7fa8', '#2b3140', '#9aa5b2', '#e8a02e', '#5a3f8a'];
/* What stands over the ramp, by stars: 1 = lifts that park one car on top of the other, 2 = two open decks with a winding ramp, 3 = four of them, green and with a wall of light,
   4 = five, with a tower of glass in which a lift takes the cars up, 5 = no more ramps to look for a place on: a machine that puts them into its racks, and a garden with cars on the roof */
function hkParkHouse(k, s, X, foot) {
  if (s < 1) { hkCar(k, 0.6, 0.1, -2.9, 0, HK_PAINT[0]); hkCar(k, 7, 0.1, -2.9, Math.PI, HK_PAINT[2]); for (let i = 0; i < 6; i++) k.box(-0.2 + i * 1.55, 0.1, -2.9, 0.07, 0.02, 2.3, '#f4f1ea'); return; }
  const R = rng(s * 7 + 3), paint = () => HK_PAINT[Math.floor(R() * 7)], B = -4.2, F = 0.45, C = '#c3c9d2', D = '#7f8894', G = ['', '#19e3ff', '#19e3ff', '#ff2f8e', '#19e3ff', '#ff2f8e'][s], y0 = 2.55, fh = 1.5, x1 = 7.65;
  for (let i = 0; i < 6; i++) k.box(-0.5 + i * 1.45, 0.1, -2.9, 0.07, 0.02, 2.3, '#f4f1ea');
  if (s === 1) {
    for (let i = 0; i < 5; i++) { const x = 0.25 + i * 1.45; for (const z of [-4, -1.9]) for (const e of i ? [1] : [-1, 1]) k.box(x + e * 0.72, 0.1, z, 0.12, 3.4, 0.12, i % 2 ? '#e8b02e' : '#e8a02e'); k.box(x, 1.55, -2.95, 1.32, 0.1, 2.3, D); hkCar(k, x, 1.64, -2.95, i % 2 ? Math.PI : 0, paint()); if (i !== 2) hkCar(k, x, 0.1, -2.95, i % 3 ? 0 : Math.PI, paint()); else hkCar(k, x, 0.1, -1.1, Math.PI, '#d8323a'); }
    k.box(3.15, 3.5, -2.95, 7.5, 0.1, 2.5, '#5d6675'); tube(k, 3.15, 3.42, -1.68, 7.5, 0.08, 0.05, G, 1.5); neon(k, 3.15, 3.95, -1.72, 4.2, 0.62, G, 0, 1.5); k.box(3.15, 3.58, -1.78, 4.4, 0.76, 0.08, HK.dark); k.box(-0.9, 0.1, 0.9, 1.1, 1.9, 1, '#dfe4e9'); k.lit(-0.3, () => k.box(-0.9, 1, 1.42, 0.8, 0.7, 0.03, '#ffe0a0')); k.box(-0.9, 2, 0.95, 1.4, 0.1, 1.3, '#d8323a'); k.mark(3, 2.6, -1.4, '#cfe8ff', 1); return;
  }
  const auto = s >= 5, n = auto ? 2 : [0, 0, 2, 4, 5][s], lift = s === 4, x0 = -2.9, xr = lift ? 4.9 : x1, top = y0 + (n - 1) * fh, mz = (B + F) / 2, d = F - B;
  /* legs beside the mouth of the ramp and behind the bays */
  for (const [x, z] of [[-7.45, F - 0.2], [-7.45, B + 0.2], [-1.3, F - 0.2], [-1.3, B + 0.2], [2.4, B + 0.2], [6.1, B + 0.2], [7.45, B + 0.2], [7.45, F - 0.4]]) k.box(x, 0, z, 0.32, y0 - 0.1, 0.32, D);
  for (let i = 0; i < 5; i++) if (i !== s - 2) hkCar(k, 0.25 + i * 1.45, 0.1, -2.95, i % 2 ? 0 : Math.PI, paint()); k.lit(-1.5, () => { for (const x of [0.6, 4.6]) k.box(x, y0 - 0.22, -1.2, 2.6, 0.05, 0.14, '#eaf6ff'); }); k.mark(2.6, 1.6, 0.6, '#cfe8ff', 1);
  /* the winding ramp on the left: a ribbon round a slim core, light along its outer edge */
  const roofY = auto ? y0 + 9.75 : top, turns = Math.max(1, Math.round((roofY - y0) / fh)), cx = -5.35, cz = mz, N = 14, r0 = 0.8, r1 = 2.2, y = (q) => y0 + (roofY - y0) * q / (turns * N), P = (q, r, u) => { const a = q / N * TAU; return [cx + Math.cos(a) * r, y(q) + u, cz - Math.sin(a) * r]; };
  k.box(-4.4, y0 - 0.36, mz, 6.6, 0.26, d, D); k.box(-4.4, y0 - 0.1, mz, 6.6, 0.1, d, '#8f97a3'); k.cyl(cx, 0.6, cz - 0.9, 0.24, 0.24, 1.6, 8, D); k.cyl(cx, y0, cz, 0.62, 0.62, roofY - y0 + (auto ? 1.2 : 0.8), 10, C);
  for (let q = 0; q < turns * N; q++) { const e = q + 1, quad = (a, b, c, d, col) => k.raw([...a, ...b, ...c, ...a, ...c, ...d], col); quad(P(q, r1, 0), P(e, r1, 0), P(e, r0, 0), P(q, r0, 0), '#7f8792'); quad(P(q, r0, -0.12), P(e, r0, -0.12), P(e, r1, -0.12), P(q, r1, -0.12), D); quad(P(q, r1, -0.14), P(e, r1, -0.14), P(e, r1, 0.4), P(q, r1, 0.4), q % 2 ? C : '#d3d8df'); quad(P(e, r1, 0), P(q, r1, 0), P(q, r1, 0.4), P(e, r1, 0.4), D); SHINE(k, 1.5, () => quad(P(q, r1 + 0.02, 0.24), P(e, r1 + 0.02, 0.24), P(e, r1 + 0.02, 0.34), P(q, r1 + 0.02, 0.34), G)); if (q % 23 === 11) k.at(...P(q + 0.5, 1.5, 0), (q + 0.5) / N * TAU, () => hkCar(k, 0, 0, 0, 0, paint()), 0.85); }
  if (auto) k.cyl(cx, roofY + 1.2, cz, 0.1, 0.8, 0.5, 10, '#eef2f6');
  /* the decks */
  const mx = (x0 + xr) / 2, w = xr - x0; for (let f = 0; f < n; f++) {
    const Y = y0 + f * fh, last = f === n - 1; k.box(mx, Y - 0.14, mz, w, 0.14, d, '#8f97a3'); for (const [x, z, a, b] of [[mx, F, w, 0.1], [mx, B, w, 0.1], [xr, mz, 0.1, d]]) { k.box(x, Y - 0.18, z, a, 0.56, b, f % 2 ? C : '#dde2e8'); } tube(k, mx, Y + 0.28, F + 0.06, w, 0.07, 0.03, G, 1.4); tube(k, xr + 0.06, Y + 0.28, mz, 0.03, 0.07, d, G, 1.4);
    const m = Math.floor((w - 0.4) / 1.42); for (let i = 0; i < m; i++) { const x = x0 + 0.95 + i * 1.42; k.box(x + 0.71, Y, -3, 0.06, 0.02, 2, '#f4f1ea'); if (R() < (last ? 0.72 : 0.86)) hkCar(k, x, Y, -3, i % 3 ? 0 : Math.PI, paint()); if (s >= 3 && f % 2 && i % 2) k.wave(0.015, () => k.ball(x, Y + 0.42, F + 0.12, 0.28, i % 4 === 1 ? '#4f9a5a' : '#6cb86a', { detail: 0, sy: 0.8 })); }
    if (!last) { for (const x of [x0 + 0.2, (x0 + xr) / 2, xr - 0.2]) for (const z of [F - 0.18, B + 0.18]) k.box(x, Y, z, 0.2, fh, 0.2, D); k.lit(-1.5, () => k.box(mx, Y + fh - 0.2, -0.8, w - 1.6, 0.04, 0.12, '#eaf6ff')); }
  }
  /* where one reads it from the street */
  const sign = (x, yy, z, h) => { k.box(x, yy, z, 1.05, h, 0.16, HK.dark); neon(k, x, yy + h - 1.95, z + 0.1, 0.8, h > 4 ? 0 : 0.01, G); k.at(0, 0, 0, 0, () => signP(k, x, yy + h - 0.62, z + 0.06, 0.44)); neon(k, x, yy + (h - 1.2) / 2 + 0.05, z + 0.1, 0.82, h - 1.35, G, 0, 1.7); k.mark(x, yy + h * 0.6, z + 0.5, G, 0.9); };
  if (!auto) sign(-2.35, y0 - 0.2, F + 0.16, (n - 1) * fh + 1.9);
  if (s === 3 || lift) SHINE(k, 0.96, () => k.pane(PANE.screen, [xr - 2.3, y0 + 1.55, F + 0.11], [2, 0, 0], [0, 0.98, 0], G));
  if (!auto) {      /* the roof: lamps, a hut over the stairs, and from four stars on roofs of solar cells over the bays */
    k.box(xr - 0.85, top, -0.35, 1.2, 1.15, 0.9, '#dfe4e9'); k.box(xr - 0.85, top + 1.15, -0.35, 1.4, 0.08, 1.1, '#5d6675'); k.lit(-0.3, () => k.box(xr - 0.85, top + 0.05, 0.11, 0.5, 0.8, 0.03, '#ffe0a0')); for (const x of [x0 + 1, x0 + w * 0.55]) { k.box(x, top, 0.2, 0.08, 2, 0.08, HK.steelD); k.lit(-2, () => k.box(x, top + 2, -0.1, 0.12, 0.06, 0.7, '#fff0cf')); k.mark(x, top + 1.8, -0.2, '#ffe2b0', 0.7); }
    if (lift) for (let i = 0; i < 2; i++) k.at(x0 + 1.9 + i * 3.1, top + 1.35, -3, 0, () => { k.box(0, 0, 0, 2.8, 0.06, 2.1, '#eef2f6', { rx: 0.14 }); k.box(0, 0.05, 0, 2.65, 0.03, 1.95, i ? '#2a4a7e' : '#33568c', { rx: 0.14 }); for (const e of [-1, 1]) k.box(e * 1.2, -1.35, -0.7, 0.09, 1.4, 0.09, HK.steelD); });
  }
  if (lift) {       /* the glass tower with the lift: a car on every floor of it, and one on its way (scripts/parking.gd) */
    const x = 6.3, z = -1.9, a = 2.5, b = 3.2, H = top + 3.4; for (const e of [-1, 1]) for (const g of [-1, 1]) k.box(x + e * a / 2, 0, z + g * b / 2, 0.16, H, 0.16, '#eef2f6'); k.lit(-0.55, () => k.box(x, 0.1, z - b / 2 - 0.02, a, H - 0.1, 0.05, '#7fc4e8')); for (let y = y0; y < H - 0.4; y += fh) { for (const g of [-1, 1]) k.box(x, y - 0.1, z + g * b / 2, a, 0.08, 0.08, '#eef2f6'); for (const e of [-1, 1]) k.box(x + e * a / 2, y - 0.1, z, 0.08, 0.08, b, '#eef2f6'); }
    for (const e of [-1, 1]) for (const g of [-1, 1]) tube(k, x + e * (a / 2 + 0.09), 0.2, z + g * (b / 2 + 0.09), 0.05, H - 0.3, 0.05, G, 1.5); for (const e of [-0.45, 0.45]) k.box(x + e, 0.1, z - b / 2 + 0.12, 0.08, H - 0.3, 0.08, D); k.box(x, H, z, a + 0.4, 0.34, b + 0.4, '#5d6675'); k.at(x, 0, z, 0, () => ring4(k, a + 0.42, b + 0.42, H + 0.18, 0.1, G, 1.6)); neon(k, x, H - 0.75, z + b / 2 + 0.1, 1.9, 0.8, G, 0, 1.6);
  }
  if (auto) {       /* the machine: two walls of cells left and right of the shaft, each cell a car, light behind them in all the colours of the night */
    const fl = 7, ch = 1.18, yb = y0 + fh + 0.1, yt = yb + fl * ch, z = -1.95, b = 3.4, zf = z + b / 2, cell = [-2.2, -0.72, 0.76, 3.94, 5.42, 6.9]; k.box((x0 + x1) / 2, yb - 0.14, z, x1 - x0, 0.2, b, '#5d6675');
    k.box((x0 + x1) / 2, yb, z - b / 2, x1 - x0, yt - yb, 0.12, '#2b3446'); for (let f = 0; f < fl; f++) { const Y = yb + f * ch; k.lit(-0.62, () => { for (const x of [-0.72, 5.42]) k.box(x, Y + 0.08, z - b / 2 + 0.08, 4.3, ch - 0.2, 0.03, blend('#1f6fd8', '#c83aa0', f / (fl - 1))); }); for (const x of [-0.72, 5.42]) { k.box(x, Y, z, 4.44, 0.09, b - 0.1, '#8f97a3'); tube(k, x, Y + 0.02, zf - 0.02, 4.44, 0.05, 0.03, blend('#19e3ff', '#ff4fd0', f / (fl - 1)), 1.4); } cell.forEach((x, i) => { if ((f * 5 + i * 3) % 11 !== 4) hkCar(k, x, Y + 0.09, z + 0.2, (f + i) % 3 ? 0 : Math.PI, HK_PAINT[(f * 3 + i * 2 + (f >> 1)) % 7]); }); }
    for (const x of [x0 - 0.02, -1.46, 0.02, 1.5, 3.2, 4.68, 6.16, x1]) for (const g of [-1, 1]) k.box(x, yb, z + g * (b / 2 - 0.06), 0.1, yt - yb, 0.12, '#eef2f6');
    /* the shaft */
    k.lit(-0.9, () => k.box(2.35, yb, z - b / 2 + 0.08, 1.5, yt - yb, 0.04, '#bfeaff')); for (const e of [-1, 1]) { k.box(2.35 + e * 0.8, 0.1, z - b / 2 + 0.2, 0.09, yt - 0.1, 0.09, D); tube(k, 2.35 + e * 0.84, 0.2, zf + 0.04, 0.07, yt - 0.2, 0.05, '#e6fbff', 1.8); } k.cyl(2.35, 0.1, -1.6, 1.3, 1.3, 0.08, 18, '#5d6675'); band(k, ngon(18, 1.3).map(([x, zz]) => [x + 2.35, zz - 1.6]), 0.1, 0.1, G, 1.6, 0.02);
    /* its roof: a garden, places in the sun, a hoop with the name */
    k.box((x0 + x1) / 2, yt, z, x1 - x0 + 0.3, 0.2, b + 0.3, '#dfe4e9'); k.at((x0 + x1) / 2, 0, z, 0, () => ring4(k, x1 - x0 + 0.34, b + 0.34, yt + 0.14, 0.1, G, 1.6)); for (const x of [-1.8, -0.4, 1, 2.4]) hkCar(k, x, yt + 0.2, z - 0.4, 0, paint()); for (let i = 0; i < 4; i++) k.box(-1.1 + i * 1.4, yt + 0.2, z - 0.4, 0.06, 0.02, 2, '#f4f1ea'); k.box(5.7, yt + 0.2, z - 0.2, 3.2, 0.12, 2.6, '#5fa85a'); k.wave(0.02, () => { for (const [x, zz, r] of [[4.7, -2.7, 0.5], [6.5, -2.4, 0.62], [5.6, -1.4, 0.36], [6.8, -1.2, 0.4]]) k.ball(x, yt + 0.4 + r * 0.6, zz, r, x > 6 ? '#e884c0' : '#5fae55', { detail: 0 }); });
    k.box(-4.35, yt - 0.02, mz, 3.1, 0.2, 2.4, '#8f97a3'); for (const e of [-1, 1]) k.box((x0 + x1) / 2 + e * 3.6, yt + 0.2, zf - 0.1, 0.12, 1.5, 0.12, HK.steelD); k.box((x0 + x1) / 2, yt + 0.62, zf - 0.08, 8.4, 1.2, 0.14, HK.dark); k.lit(-1.7, () => lettering(k, 'AUTO PARK', (x0 + x1) / 2, yt + 0.8, zf + 0.02, 0.165, '#eafcff')); k.at((x0 + x1) / 2, yt + 1.22, zf - 0.02, 0, () => { tube(k, 0, 0.62, 0, 8.4, 0.08, 0.1, G, 1.7); tube(k, 0, -0.64, 0, 8.4, 0.08, 0.1, '#19e3ff', 1.7); }); k.mark(2.4, yt + 1, zf + 0.4, G, 1.4); k.mark(2.35, 1.4, 0.4, '#bfeaff', 1.2); k.mark(-0.7, 6, zf + 0.6, '#5aa8ff', 1.1); k.mark(5.4, 8, zf + 0.6, '#ff5fc0', 1.1);
    sign(-2.35, y0 - 0.2, F + 0.36, 5.2);
  }
}
const HK_CAR_PARK = {
  tall: [2.4, 2.6, 4.6, 6, 9, 13, 16], above: hkParkHouse,
  size: { lift: [null, null, null, null, null, { x: 6.3, z: -1.8, ry: 0, stops: [0.12, 2.6, 4.1, 5.6, 7.1, 8.6] }, { x: 2.35, z: -1.75, ry: 0, stops: [0.2, 4.25, 5.43, 6.61, 7.79, 8.97, 10.15, 11.33] }] },      // the car on its way up and down, by level (scripts/parking.gd)
  pave: '#a7abb2', tar: '#6f737c', stone: '#9aa0a8', stoneD: '#7f858e', trim: '#dfe4e9', iron: '#3a4152', ticket: '#d8433a', flower: '#e884c0', pot: '#5d6675', car: '#f3f6f8',
  mouth(k, s, L, X, Rr, z0, z1) { const h = 2.25, m = (z0 + z1) / 2, w = Rr - L + 0.6; for (const x of [L, X, Rr]) for (const z of [z0, z1]) k.box(x, 0.63, z, 0.14, h - 0.63, 0.14, HK.steelD); k.box(X, h, m, w, 0.12, z1 - z0 + 0.8, '#e6ebf0'); tube(k, X, h - 0.06, z1 + 0.42, w, 0.07, 0.05, '#19e3ff', 1.5); },
  house(k, s, w, d, h, tall) { k.box(0, 0, 0, w + 0.3, 0.12, d + 0.2, '#9aa0a8'); k.box(0, 0.12, 0, w, h - 0.12, d, '#8b93a2'); facade(k, PANE.tower, w + 0.03, d + 0.03, 0.4, h - 0.1, '#5d86a8'); k.box(0, h, 0, w + 0.24, 0.16, d + 0.24, '#e6ebf0'); ring4(k, w + 0.2, d + 0.2, h - 0.04, 0.07, '#19e3ff', 1.4); if (tall) SHINE(k, 1, () => k.pane(PANE.screen, [0, h - 0.95, d / 2 + 0.06], [w * 0.36, 0, 0], [0, 0.6, 0], '#ff2f8e')); k.lit(-0.3, () => k.box(0, 0.12, d / 2 + 0.03, 1.2, 1.5, 0.06, '#cfeaf4')); },
  first(k, x, z) { k.bush(x, z, 0.5, 0.1, '#5fae55'); },
  garden(k, s) { planter(k, 1.4, -3.4, 2.6, 0.8, 0.12); planter(k, 4.2, -3.4, 2.2, 0.8, 0.12); k.bench(2.4, -1.9, 0, 0.1); if (s >= 3) bauhinia(k, 6.6, -3.2, 0.75, 0.1); if (s >= 4) lightPost(k, 0, -3.6, 2, '#19e3ff', 0.1); },
  water(k) { k.box(0, 0, 0, 1.1, 0.42, 1.1, '#dfe4e9'); k.lit(0.12, () => k.box(0, 0.42, 0, 0.86, 0.03, 0.86, '#58c6dc')); k.cyl(0, 0.42, 0, 0.12, 0.2, 0.5, 8, HK.steel); }
};
/* Hong Kong: warm and moist by day, evenings in orange and violet, nights that glow from below. Same columns as SKY in night.js. */
const HK_LIGHT = (() => { const N = ['#8fb0ff', 0.4, '#4a6ccc', '#3f2c6e', 0.86, '#0f1a3c', 1, 1], D = ['#fff1d6', 3.0, '#c6dcff', '#cfc4b8', 1.7, '#ffffff', 0, 0]; return { sun: [-0.6, 0.92, 0.6], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffdcb4', 2.6, '#d2dfff', '#d4b8a6', 1.56, '#ffeade', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffc78c', 3.2, '#d2c8f2', '#e2ae96', 1.5, '#ffd8c0', 0.45, 0], [18.6, '#ffb284', 3.0, '#c6b6ec', '#d89c9c', 1.4, '#f6c4c2', 0.55, 0.12], [19.5, '#ff7088', 1.3, '#9f8cec', '#84529a', 1.16, '#b878c4', 0.88, 0.62], [20.6, ...N], [24, ...N]] }; })();

const HK_THEME = {
  carPark: HK_CAR_PARK, blocks: HK_BLOCKS,
  metro: { way: ['qw', 'cw', 'tn', 'jordan', 'yau', 'nr', 'temple', 'hung', 'cc', 'qc'], stops: [{ at: ['qw', 'cw'], name: 'Central' }, { at: ['tn', 'jordan'], name: 'Jordan' }, { at: ['nr', 'temple'], t: 0.95, name: 'Hung Hom' }, { at: ['cc', 'qc'], name: 'Wan Chai' }] }, deck: { tar: '#6f737c', side: '#b4b9c1' },
  alley(k) { k.cyl(0, 0.05, 0, 0.08, 0.14, 1.6, 6, '#6d5647'); k.wave(0.03, () => { k.ball(0, 2.2, 0, 0.95, '#5fae55', { sy: 0.85 }); k.ball(0.5, 2, 0.25, 0.55, '#e884c0', { detail: 0 }); k.ball(-0.4, 2.65, -0.15, 0.55, '#79c25f', { detail: 0 }); k.ball(-0.45, 1.95, 0.35, 0.42, '#d85fa8', { detail: 0 }); }); },
  roadGlow: ['#ff8f4a', 0.62, 4.6], calm: { trim: '#c6cad1', square: '#a0a4ac' }, spots: HK_SPOTS, water: ['#2a7f9c', '#3593ac', '#48a8bd', '#9fdcea', '#e6f8fc'],
  grass: '#7dbb58', blobs: ['#8fca66', '#6cab4c'], pave: '#a9adb5', stones: ['#c3c7ce', '#969aa3', '#b4b8bf'], walk: '#b9bdc4', slabs: ['#a7abb3', '#d2d5da'], kerb: '#8d929b', tar: '#74777f', setts: ['#6f727c', '#878a94'], bank: '#8f959f', wall: '#a9afb9', flowers: ['#e884c0', '#ffb01f', '#ffffff', '#ff5f6a'],
  floors: (R, town) => R() < (town ? 0.6 : 0.3) ? 4 : 3, houseMax: 110,
  house: (...a) => hkHouse(...a),
  /* the way into town: a gate of steel in the shape of an old one, its roofs drawn in light */
  gate(k) { for (const e of [-1, 1]) { k.box(e * 5.4, 0, 0, 0.7, 6.4, 0.7, '#3a4152'); k.box(e * 5.4, 0, 0, 1.2, 0.7, 1.2, '#9aa0a8'); for (const z of [-0.37, 0.37]) tube(k, e * 5.4, 0.9, z, 0.14, 5.3, 0.04, '#ff2f8e', 1.4); } for (const [y, w, c] of [[5.6, 12.6, '#ff2f8e'], [7, 8.6, '#19e3ff']]) { k.box(0, y, 0, w - 1.6, 0.5, 0.5, '#3a4152'); for (const e of [-1, 1]) for (const z of [-0.34, 0.34]) { ray(k, [0, y + 1, z], [e * w * 0.38, y + 0.72, z], 0.1, c, 1.5); ray(k, [e * w * 0.38, y + 0.72, z], [e * w * 0.54, y + 1.05, z], 0.1, c, 1.5); } k.box(0, y + 0.5, 0, w - 2.4, 0.3, 0.7, '#4a5264'); } for (const e of [-1, 1]) k.box(e * 2.6, 6, 0, 0.4, 1.1, 0.4, '#3a4152'); for (const f of [0, Math.PI]) k.at(0, 0, 0, f, () => neon(k, 0, 5.86, 0.3, 4.6, 0.62, '#ffb01f')); },
  rail(k, d, len) { k.rail(-len / 2, d * 3.2, len / 2, d * 3.2, 0.06, 0.55, HK.steel, { gap: 1.1, post: 0.08, cap: 0.09, capW: 0.14 }); tube(k, 0, 0.1, d * 3.36, len, 0.08, 0.05, d > 0 ? '#19e3ff' : '#ff2f8e', 1.4); },
  /* cables from two masts, as over the entrance to the harbour */
  bridge(k, n, len) { for (const e of [-1, 1]) { const x = e * len * 0.25; for (const d of [-1, 1]) { k.box(x, -1.4, d * 3.62, 0.62, 11, 0.5, '#dfe5eb', { taper: 0.6 }); for (let i = 1; i <= 4; i++) for (const f of [-1, 1]) { const to = x + f * i * len * 0.056; k.beam([x, 9.4 - i * 0.5, d * 3.58], [to, 0.4, d * 3.32], 0.05, '#eef3f7'); } tube(k, x, 0.8, d * 3.9, 0.12, 7.6, 0.05, '#cfeeff', 1.1); SHINE(k, 2.3, () => k.ball(x, 9.75, d * 3.62, 0.13, '#ff3b30', { detail: 0 })); } k.box(x, 7.4, 0, 0.4, 0.36, 7.2, '#dfe5eb'); } },
  centre(k) { k.cyl(0, 0.55, 0, 1.3, 1.5, 0.6, 12, '#a8433a'); k.cyl(0, 1.15, 0, 0.8, 1, 0.5, 12, '#c2574c'); for (let i = 0; i < 5; i++) k.at(0, 1.6, 0, i / 5 * TAU, () => { k.beam([0, 0, 0], [0, 0.8, 0.6], 0.3, C.goldDark); k.loft([[0, 0.7, 0.5, 0.2, 0.16, 0.5], [0, 1.4, 0.95, 0.62, 0.2, 0.5], [0, 2.1, 1.15, 0.5, 0.16, 0.2], [0, 2.6, 1.05, 0.1, 0.08, 0.2]], C.gold); }); band(k, ngon(16, 1.5), 0.56, 0.12, '#ffb01f', 1.5, 0.02); k.mark(0, 2.4, 0, '#ffcf6a', 1.4); },
  pavilion(k) { for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; k.cyl(Math.sin(a) * 1.35, 0.45, Math.cos(a) * 1.35, 0.1, 0.12, 1.9, 7, HK.red); } k.cyl(0, 2.35, 0, 1.6, 2.1, 0.35, 6, HK.jade); k.cyl(0, 2.7, 0, 0.3, 1.7, 0.7, 6, '#38b08c'); k.cyl(0, 3.4, 0, 0.75, 1, 0.3, 6, HK.jade); k.cyl(0, 3.7, 0, 0.05, 0.8, 0.7, 6, '#38b08c'); k.ball(0, 4.5, 0, 0.16, C.gold, { detail: 0 }); k.lantern(0, 1.9, 0, 0.26); },
  park: hkGarden, parkR: 5.6,
  parkTree: (k, x, z, i, s) => i % 4 === 0 ? k.palm(x, z, s) : i % 4 === 2 ? k.tree(x, z, s * 1.15) : bauhinia(k, x, z, s * 1.05),
  tree(k, x, z, q, s) { if (q < 0.3) bauhinia(k, x, z, s); else if (q < 0.55) k.tree(x, z, s * 1.05); else if (q < 0.72) k.palm(x, z, s); else if (q < 0.84) k.bamboo(x, z, s * 0.9); else k.bush(x, z, s * 1.2, 0.02, q > 0.94 ? '#e884c0' : null); },
  /* a slim mast that bends over the pavement, light along it */
  lamp(k, x, z) { k.cyl(x, 0.1, z, 0.045, 0.075, 2.5, 6, HK.steelD); k.torus(x, 2.72, z, 0.3, 0.05, 12, HK.steel); k.lit(0.8, () => k.torus(x, 2.66, z, 0.3, 0.045, 12, '#fff1cc')); tube(k, x, 0.5, z + 0.07, 0.05, 1.7, 0.03, '#19e3ff', 1); k.mark(x, 2.5, z, '#ffd9a0'); },
  boat: boHongkong,
  land: {
    haze: '#d3dfea', hill: 15, peak: 30, seed: 71, road: '#a4a8b0', shore: '#b8bcc2', woods: 0.62, snow: 99,
    ground: ['#72b04f', '#83c05c', '#649f45', '#7ab855', '#6ba84a'], high: ['#4f8f4c', '#5b9c54', '#7a9a78'], bird: '#ffffff',
    lakes: [[-34, -116, 13]], fields: [['#8fca66', '#6cab4c', 'low']], fieldCount: 5,
    trees: [[7, (k) => k.tree(0, 0, 1.45, 0)], [3, (k) => bauhinia(k, 0, 0, 1.4, 0)], [2, (k) => k.palm(0, 0, 1.3, 0)], [2, (k) => k.bamboo(0, 0, 1.25, 0)]], treeCount: 1150,
    treeAt(x, y, z, wood, R) { const q = R(); return y > 7 ? (q < 0.85 ? 0 : 1) : q < 0.55 ? 0 : q < 0.75 ? 1 : q < 0.88 ? 2 : 3; }, avenue: 0,
    farm(k, R, i) { const w = 3.2, h = 6 + R() * 7; k.box(0, -0.6, 0, w, 0.6, 3, '#9aa0a8'); facade(k, i % 3 ? PANE.flats : PANE.tower, w, 3, 0, floors(h), i % 3 ? HK.wall[i % 7] : HK.glass[i % 6]); k.box(0, floors(h), 0, w + 0.1, 0.2, 3.1, HK.steel); },
    /* on the horizon: clusters of towers across the water, and the masts of the bridge to the airport */
    extras(L) {
      const k = L.k;
      for (let c = 0; c < 9; c++) { const p = L.spot(1.15, 2.2, 7, 4); if (!p) continue; for (let i = 0; i < 6; i++) { const x = p[0] + Math.cos(i * 1.05) * (i ? 5 : 0), z = p[2] + Math.sin(i * 1.05) * (i ? 5 : 0), h = floors(9 + 9 * Math.abs(Math.sin(c * 3 + i * 2.1))); k.at(x, L.y(x, z) - 0.5, z, c * 0.7, () => { facade(k, (c + i) % 3 ? PANE.flats : PANE.tower, 3.2, 3.2, 0, h, (c + i) % 3 ? HK.wall[(c + i) % 7] : HK.glass[(c + i) % 6]); k.box(0, h, 0, 3.3, 0.25, 3.3, HK.steel); if (i % 2) ring4(k, 3.2, 3.2, h - 0.1, 0.12, HK.neon[(c + i) % 6], 1.2); }); } }
    }
  }
};

CITIES.push((() => {
  const SITES = onLadder([
    { id: 'wheel', name: 'Harbour Wheel', the: 'the Harbour Wheel', build: buildWheel, x: -21.6, z: 22, w: 17, d: 11, ry: Math.PI / 2, gate: [0, 5.5], q: [0, 1], exit: 4.6, road: 'wheel', glow: '#7fe6ff', hours: [10, 24], guideName: 'Mei', fact: 'Sixty metres up, and the queue is almost as long.', spot: (s, r) => [(r() - 0.5) * 11, 0.14, 3.2 + r() * 1.4], look: [0, -1] },
    { id: 'temple', name: 'Wong Tai Sin Temple', the: 'the Wong Tai Sin Temple', build: buildTemple, x: 33, z: 14.4, w: 17, d: 15, ry: 0, gate: [0, 7.5], q: [0, 1], exit: 4.6, road: 'temple', glow: '#ffb45a', hours: [7, 21], guideName: 'Wai', fact: 'Shake the sticks. The one that falls out knows.', spot: (s, r) => [(r() - 0.5) * 8, 0.14, 2.2 + r() * 2.6], look: [0, -3] },
    { id: 'monster', name: 'Monster Building', the: 'the Monster Building', build: buildMonster, x: -48, z: -6.6, w: 20, d: 16, ry: 0, gate: [0, 8], q: [0, 1], exit: 5, road: 'monster', glow: '#ffd98a', guideName: 'Ka-ho', fact: 'Ten thousand people live here. All of them are in your photo.', spot: (s, r) => [(r() - 0.5) * 7, 0.16, 0.6 + r() * 4], look: [0, -4], tall: 6 },
    { id: 'buddha', name: 'Big Buddha', the: 'the Big Buddha', build: buildBuddha, x: -80, z: -38, w: 18, d: 17, ry: Math.PI / 2, gate: [0, 8.5], q: [0, 1], exit: 4.8, road: 'buddha', glow: '#ffd36a', hours: [8, 20], guideName: 'Ling', fact: 'There are 268 steps. He has never taken one.', spot: (s, r) => [(r() - 0.5) * 9, 0.14, 4.6 + r() * 1.6], look: [0, -2], tall: 6 },
    { id: 'peak', name: 'Victoria Peak', the: 'Victoria Peak', build: buildPeak, x: -80, z: -7.6, w: 20, d: 16, ry: 0, gate: [0, 8], q: [0, 1], exit: 5, road: 'peak', glow: '#9fe6ff', guideName: 'Jackie', fact: 'The tram is so steep that the houses look crooked.', spot: (s, r) => [(r() - 0.5) * 11, 0.14, 4.2 + r() * 2.2], look: [0, -2], tall: 7 }
  ]);
  const projects = makeProjects({ gelato: ['Egg tart stands', 'Warm, wobbly and gone in two bites.'], lights: ['Neon signs', 'Every street gets its own glow.'], vespa: ['Scooter hire', 'Scooters slip between the trams.'], metro: ['Harbour Loop', 'More trains on the ring above the streets.'], boats: ['Star Ferry', 'Green and white across the harbour.'], balloon: ['Balloon rides', 'Float between the towers.'] });
  const goals = makeGoals(SITES, projects, 'the dragon king', 'Electric');
  return {
    id: 'hongkong', light: HK_LIGHT, name: 'Hong Kong', country: 'China', lat: 22.3, lon: 114.2, stars: 36, hero: 'peak', tagline: 'Switching on the neon', text: 'Towers, neon and a harbour that never sleeps.', stages: ['Dusty', 'Repaired', 'Polished', 'Grand', 'Electric'], landmarks: SITES, projects, quests: goals, plan: hongkongPlan, theme: HK_THEME,
    traffic: { cinque: 4, berlina: 8, taxi: 14, van: 6, ape: 1, vespa: 4, bus: 3 },
    guideLines: ['This way, please!', 'Mind the gap!', 'Follow the flag!', 'Dim sum after this.', 'Any questions?', 'Look up!', 'Stay together, please!'], touristLines: ['Wow!', 'So tall!', 'Selfie time!', 'My neck...', 'So many lights!', 'Dumplings next?', 'Nei hou!', 'Photo, please?'],
    vip: { name: 'the dragon king', cap: 'The dragon king', from: ['gateN', 'gateNE', 'gateNW'], to: ['gateS', 'gateSE', 'airport'], mid: ['gS', 'temple', 'bE1'],
      model(k) { k.box(0, -0.42, 0, 0.62, 0.5, 0.46, '#c8282a', { taper: 0.82 }); k.box(0, 0.02, 0, 0.5, 0.44, 0.34, C.gold); k.box(0, 0.08, 0.18, 0.3, 0.32, 0.03, '#c8282a'); for (const d of [-1, 1]) { k.box(d * 0.36, 0.2, 0, 0.28, 0.24, 0.42, '#e84a3a', { rz: d * -0.25 }); k.beam([d * 0.12, 0.98, 0], [d * 0.34, 1.3, -0.12], 0.07, C.goldDark); } k.cyl(0, 0.76, 0, 0.3, 0.32, 0.16, 8, C.gold); k.box(0, 0.92, 0, 0.62, 0.06, 0.42, '#2b2f3d'); for (const d of [-0.24, -0.08, 0.08, 0.24]) k.box(d, 0.74, 0.22, 0.025, 0.2, 0.025, '#ff4a3a'); } }
  };
})());
