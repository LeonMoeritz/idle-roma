/* Shanghai: the Huangpu runs in a wide bend round the headland of Lujiazui with its towers; across from it the Bund,
   behind that Nanjing Road and the old town. The camera looks to the north-west, so the map is turned by half a circle: Pudong lies behind the river and rises over the Bund,
   as in every picture of this town. What begins with hk or HK here is the kit of this town. */
const SHANGHAI_HILLS = [];

/* The streets are those of the real town, much simplified: Riverside Avenue round the headland, Century Avenue at an angle from the roundabout with the round footbridge,
   the Bund along the water, Nanjing Road for those who walk, Tibet Road from end to end, the expressway that winds across all of it on its pillars, bridges like those of Nanpu and Yangpu. */
function shanghaiPlan() {
  const river = { x: -4, amp: 34, freq: 0.028, phase: 56.1, half: 11, level: -1.5 }, { bridges, end } = riverPoints(river, [-58, 57]), P = { x: -43, z: 0, r: 7.5 }, G = (d) => { const p = ringPoint(d, 116.5, 92); return [p[0] + 4.5, p[1]]; };
  const X = (z) => river.x + river.amp * Math.sin(river.freq * (z + river.phase)), L = (z) => river.amp * river.freq * Math.cos(river.freq * (z + river.phase)), quay = (z, side) => [X(z) + side * (river.half + 4.15 * Math.hypot(1, L(z))), z], E = (z) => quay(z, 1), W = (z) => quay(z, -1);
  return {
    map: { x: 4.5, z: 0, a: 116.5, b: 92, p: 2.8 }, river, bridges, piazza: P, rings: [], tracks: [[108.7, 61], [400, 61]], boats: [[-14, 8, 0.1], [12, 11, 0.08], [34, 9, 0.12]], park: [-52, 67], hills: SHANGHAI_HILLS, balloons: [[81, 34, 34], [-62, 38, 22], [79, 34, -52]],
    nodes: {
      gateNW: G(-150), gateN: [W(-91)[0], -91], gateQn: [E(-91)[0], -91], gateNE: G(-38), gateE: G(3), gateSE: G(50), gateQs: [E(91)[0], 91], gateS: [W(91)[0], 91], gateW: G(176), gateHW: G(-134), gateHE: G(15),
      gE: ringAt(P, 0), gC: ringAt(P, -135), gS: ringAt(P, 90),
      bW1: end(0, -1), bE1: end(0, 1), bW2: end(1, -1), bE2: end(1, 1),
      pearl: [-5, 0], cw: W(-37), cc: W(0), cl: W(17), cs: W(31), qn: [-38, -64], qc: [-43, 17], qm: [-43, 40], qs: [-36.5, 55.8], hn: [-60, -64.8], hw: [-80, -37], hl: [-74.5, -12], hc: [-72.5, 14], hs: [-72, 40.6], dream: [-94, 8.4], airport: [-88, 50],
      ca: [-61.5, -18.5], tower: [-47, -27.5], lw: [-28.4, -33.6], mz: [-28, 0], ms: [-28, 17], stars: [-57.5, 40.4],
      tn: E(-27), tst: E(0), hung: E(25), nn: [66, -61], jordan: [68.6, -27], yau: [70.4, 0], nr: [68.8, 25], ns: [66, 60], kn: [97, -59], kw: [97.4, -28], ke: [96, 3.4], ks: [97, 33], termini: [98, 61], jingan: [109, 4.2], garden: [50.5, -27.4], trees: [49, 58.6], bund: [57.6, 0]
    },
    streets: [
      { name: 'Riverside Avenue', rank: 1, pave: 9, front: 3.55, pts: ['bW1', 'cw', W(-18), 'cc', 'cl', 'cs', 'bW2'] },
      /* (into the town a street before the bridge: at its end they met at too sharp an angle) */
      { name: 'Pudong North Road', rank: 1, pave: 9, front: 3.55, pts: ['gateN', [-40.5, -77], 'qn'] }, { name: 'Pudong South Road', rank: 1, pave: 9, front: 3.55, pts: ['qs', [-38.6, 73], 'gateS'] },
      /* The great axis of the new town: wide, straight, at an angle to everything else, trees and lamps between its two directions */
      { name: 'Century Avenue', rank: 1, pave: 9, main: true, lanes: 2, pts: ['gC', 'ca', 'hw'] }, { name: 'Century Avenue', rank: 1, pave: 9, front: 3.55, pts: ['hw', 'gateNW'] },
      { name: 'Lujiazui Ring Road', rank: 1, pave: 9, front: 3.55, pts: ['gE', 'mz', 'pearl', 'cc'] },
      { name: 'Pudong South Road', rank: 1, pave: 9, main: true, lanes: 2, pts: ['gS', 'qc', 'qm', [-42.4, 49], 'qs', 'bW2'] },
      { name: 'Dongfang Road', pave: 9, front: 3.55, pts: ['hw', [-80.6, -27], 'hl', 'hc', 'hs'] }, { name: 'Airport Road', pave: 9, front: 3.55, pts: ['dream', [-97.6, 20], [-101.5, 32], [-102, 42], [-97.5, 49], [-93, 50], 'airport', [-83, 50], [-78, 48.6], [-74.4, 45], 'hs'], stand: [['airport', -13, 3, 'taxi'], ['airport', 3.6, 3, 'taxi']] },
      { name: 'Pudong Avenue', pave: 9, front: 3.55, pts: ['hw', [-74.6, -50], [-69, -59.4], 'hn', [-49, -65.6], 'qn', 'bW1'] },
      { name: 'Dongchang Road', rank: 1, pave: 9, main: true, lanes: 2, pts: ['hs', 'stars', 'qm', 'cs'] },
      { name: 'Castle Road', pave: 9, front: 3.55, pts: ['gateW', 'dream'] }, { name: 'Meadow Road', pave: 9, front: 3.55, pts: ['hc', 'dream'] }, 
      { name: 'The Bund', rank: 1, pave: 9, front: 3.55, pts: ['gateQn', E(-75), 'bE1', E(-42), 'tn', E(-13), 'tst', E(12.4), 'hung', E(42), 'bE2', E(74), 'gateQs'] },
      { name: 'Renmin Road', rank: 1, pave: 9, main: true, lanes: 2, pts: ['bE1', 'nn', [83.6, -61], 'kn'] }, { name: 'Renmin Road', pave: 9, front: 3.55, pts: ['kn', 'gateNE'] },
      { name: 'West Nanjing Road', pave: 9, front: 3.55, pts: ['ke', 'jingan', 'gateE'] },
      { name: 'Hengfeng Road', rank: 1, pave: 9, main: true, lanes: 2, pts: ['bE2', 'trees', 'ns', [83.6, 60.4], 'termini'] },
      { name: 'Chengdu Road', pave: 9, front: 3.55, pts: ['kn', [98.6, -44], 'kw', [96, -12], 'ke', [97.6, 18], 'ks', [97, 47], 'termini', 'gateSE'] },
      { name: 'Tibet Road', rank: 1, pave: 9, main: true, lanes: 2, pts: ['nn', [66.8, -44], 'jordan', [70.4, -13], 'yau', [70.4, 12.4], 'nr', [67.2, 43], 'ns'] },
      /* Alleys for cars, one lane and one way under the boards */
      { name: 'Fuzhou Road', pave: 5, alley: true, pts: [[70.4, 14.4], [83, 20], [97.5, 19]] }, { name: 'Yincheng Road', pave: 5, alley: true, pts: ['hl', [-64.5, -5.5], [-56.5, 6], 'qc'] },
/* From one end of the map to the other: in from the hills, past the towers of Lujiazui, high over the river, through a skyscraper and out into the country. It never comes down in between. */
      { name: "Yan'an Elevated Road", rank: 1, pave: 0, air: 3.7, ramp: 16, hill: [32, 58, 3.9], pts: ['gateHW', [-75, -69.5], [-65, -62], [-51, -60.2], [-38, -58.4], [-29.6, -50.4], [-28, -36], [-27.6, -20], [-24.8, -4.6], [-16.5, 6.4], [-3, 12], [12, 12], [28, 9.6], [42, 7], [53, 6.2], [64, 6.6], [74, 8.2], [83, 9], [91, 8.4], [98, 8.8], [107, 14.5], 'gateHE'] },
      { name: 'Yangpu Bridge', pave: 0, bridge: true, pts: ['bW1', 'bE1'] }, { name: 'Nanpu Bridge', pave: 0, bridge: true, pts: ['bW2', 'bE2'] },
      { name: 'Mingzhu Circle', pave: 10, ring: 'piazza', c: P, pts: ['gE', 'gC', 'gS'] },
      /* The heart of the town belongs to those who walk: cars go round it and are left at its edge. foot = from the middle to the houses: 4 where the Maglev runs over it, about 2.5 in a lane. */
      { name: 'Tower Walk', foot: 4, pts: ['ca', 'tower', 'lw'] }, { name: 'Pearl Walk', foot: 4, pts: ['lw', 'cw'] }, { name: 'Mingzhu Walk', foot: 4, pts: ['lw', 'mz'] }, { name: 'Mingzhu Walk', foot: 4, pts: ['mz', 'ms'] }, { name: 'Shiji Lane', foot: 2.6, pts: ['ms', [-27.6, 39]] },
      { name: 'Garden Lane', foot: 2.4, pts: ['lw', [-28.4, -48], [-32, -64.2]] }, { name: 'Fucheng Road', foot: 4, pts: ['ms', 'cl'] }, { name: 'Fucheng Road', foot: 2.8, pts: ['qc', 'ms'] },
      { name: 'Shangcheng Lane', foot: 2.4, pts: [[-42.6, 52], [-29, 52], W(50)] }, { name: 'Huayuan Lane', foot: 2.4, pts: [[-28, 39.4], [-29, 52], [-33, 62]] }, { name: 'Weifang Lane', foot: 2.4, pts: ['hs', [-69, 47], [-58, 49], [-42.8, 48.6]] },
      { name: 'Nanjing Road', foot: 4, pts: ['tst', 'bund', 'yau'] }, { name: 'Nanjing Road', foot: 3.4, pts: ['yau', [83, -0.6], [96, -1]] },
      { name: 'Fuyou Road', foot: 4, pts: ['tn', 'garden', 'jordan'] }, { name: 'Jiujiang Road', foot: 2.4, pts: [E(12.4), [57, 12.6], [70.4, 12.4]] }, { name: 'Hankou Road', foot: 4, pts: ['hung', 'nr'] }, { name: 'Shandong Lane', foot: 2.4, pts: ['bund', [57, 12.6], [56.4, 25]] },
      { name: 'Huaihai Road', foot: 4, pts: ['jordan', 'kw'] }, { name: 'Xintiandi', foot: 4, pts: ['nr', 'ks'] }, { name: 'Fumin Lane', foot: 2.4, pts: [[70.4, -13], [83, -13.2], [96, -12]] },
      { name: 'Shanxi Lane', foot: 2.6, pts: [[83.6, -61], [87, -52], [83, -44.6]] }, { name: 'Shanxi Lane', foot: 2.6, pts: [[83, -44.6], [79.6, -36], [82.4, -27.4]] }, { name: 'Shanxi Lane', foot: 2.4, pts: [[82.4, -27.4], [86, -20], [83, -13.2]] }, { name: 'Maoming Lane', foot: 2.6, pts: [[83, 45], [87, 53], [83.6, 60.4]] },
      { name: 'Yongkang Lane', foot: 2.4, pts: [[67.2, 43], [83, 45], [97, 47]] }, { name: 'Tianzifang', foot: 2.4, pts: [[66.8, -44], [83, -44.6], [98.6, -44]] }
    ],
    entrances: ['gateNW', 'gateN', 'gateQn', 'gateNE', 'gateE', 'gateSE', 'gateQs', 'gateS', 'gateW', 'termini', 'airport'],
    bus: ['gE', 'pearl', 'cc', 'cw', 'bW1', 'bE1', 'tn', 'tst', 'hung', 'bE2', 'bW2', 'qs', 'qm', 'qc', 'gS']
  };
}

/* ---------- colours ---------- */
const HK = { neon: ['#ff2f8e', '#19e3ff', '#3f7bff', '#ff2f8e', '#19e3ff', '#ff9a4a'], wall: ['#a9b3be', '#b9b7b1', '#96a3ae', '#b5a89c', '#a2afb2', '#aea2a4', '#c4c4c0'], glass: ['#1f5078', '#1f6272', '#33477e', '#44586c', '#234c68', '#2b3a5c'], steel: '#c6ced8', steelD: '#7f8a99', dark: '#2b3140', paver: '#b3b5ba', red: '#d8322a', jade: '#2f9e7c', roof: '#e0a02c', roofD: '#b9761e', bronze: '#8f7a52', bronzeL: '#b39a68', granite: '#a7a6a4' };
/* `free`: so far may the outline of a plot swing inwards without cutting its sight, measured on the models */
Object.assign(PLOTS, { pearl: { w: 20, d: 20, rf: 4, rb: 4, free: [0.69, 0.69, 0.73, 0.03, 0.03, 0, 0, 0, 0.03, 0.03, 0.73, 0.69, 0, 0, 0, 0, 0, 0.58, 0.58, 0.8, 0, 0, 0, 1.14], tone: 'neon' }, garden: { w: 21, d: 18, rf: 3.5, rb: 3, free: [0, 0, 0, 0, 0.02, 0, 0, 0, 0.17, 0.17, 0.03, 0, 0, 0.1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], tone: 'incense' }, bund: { w: 17, d: 13, rf: 3, rb: 2.5, free: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.11, 0.11, 0.44, 0.46, 0.16, 0, 0, 0], tone: 'neon' }, jingan: { w: 16, d: 17, rf: 3.5, rb: 3, free: [0.04, 0, 0, 0, 0.31, 0, 0, 0, 0.29, 0.02, 0, 0, 0.04, 0.04, 0.32, 0, 0, 0.68, 0.38, 0.32, 0, 0, 0, 0], tone: 'incense' }, trees: { w: 22, d: 17, rf: 3, rb: 3, free: [0.06, 0.06, 0.07, 0.37, 0.44, 0, 0, 0, 0.48, 0.28, 0, 0.06, 0.06, 0.06, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.06], tone: 'neon' }, stars: { w: 19, d: 16, rf: 4, rb: 4, free: [0.95, 1.16, 0.31, 0.31, 0.45, 0, 0, 0, 0.45, 0, 0, 1.07, 0.95, 0.74, 0, 0, 0, 0.08, 0.08, 0.21, 0, 0, 0, 0.83], tone: 'neon' }, dream: { w: 22, d: 19, rf: 4, rb: 4, free: [1, 0.8, 0.38, 0.18, 0.45, 0, 0, 0, 0.41, 0.24, 0.47, 0.78, 0.9, 1.1, 0.42, 0.42, 1.22, 0.31, 0, 0.42, 1.28, 0.42, 0.42, 1.12], tone: 'incense' }, tower: { w: 24, d: 20, rf: 4, rb: 4, free: [0.16, 0.16, 0, 0, 0.07, 0.05, 0, 0, 0.03, 0, 0, 0.45, 0.45, 0.47, 0.5, 0.62, 0.28, 0.37, 0, 0, 1.35, 0, 0, 0.16], tone: 'neon' } });
TONES.neon = { field: ['#8f929b', '#9b9ea6', '#a7aab2', '#b0b3ba', '#b9bcc3'], line: ['#8792a6', '#6f9fc0', '#58c6dc'], side: '#6c7079', top: ['#b4b7be', '#cfd2d8'], old: ['#a3a6ae', '#7f828c', '#9396a0'], fine: ['#bfc2c9', '#a0a3ac', '#adb0b8'], plain: true, weed: ['#7fbb57', '#92cc66'], soft: '#a9adb5', kerb: '#c3c7ce', leaf: ['#3f7d42', '#356f3b', '#4c8c49'], bloom: ['#e884c0', '#ffffff', '#ffb01f'], tree: (k, x, z, s, y) => k.plane(x, z, s, y) };
TONES.incense = { field: ['#b7ae9f', '#beb5a6', '#c6beb0', '#cdc6b9', '#d3cdc1'], line: ['#a99c86', '#b77f5a', C.goldDark], side: '#8d8475', top: ['#cbc3b4', '#dcd6c9'], old: ['#c6bcab', '#a89e8d', '#b5ab9a'], fine: ['#d9d2c5', '#beb6a7', '#cac2b4'], plain: true, weed: ['#7fbb57', '#92cc66'], soft: '#a9adb5', kerb: '#b9b3a6', leaf: ['#3f7d42', '#356f3b', '#4c8c49'], bloom: ['#d8433a', '#ffffff', '#f3b3d8'], tree: (k, x, z, s, y) => k.plane(x, z, s, y) };
const SHINE = (k, g, fn) => k.lit(-1 - g, fn);          // gives light by night only
/* A sign on two triangles, seen from the front only: x, y = its middle */
const neon = (k, x, y, z, w, h, color, ry = 0, g = 1.5) => SHINE(k, g + (Math.floor(k.rand() * 60) + 1) / 4096, () => k.at(x, y, z, ry, () => k.pane(PANE.sign, [0, 0, 0], [w / 2, 0, 0], [0, h / 2, 0], color)));
const STOP_NAMES = { Lujiazui: '陆家嘴', 'Yu Garden': '豫园', "Jing'an Temple": '静安寺', Hongqiao: '虹桥', 'The Bund': '外滩', 'Pudong South Road': '浦东南路', 'Astronomy Museum': '天文馆', 'Castle of Dreams': '度假区', 'Pudong Avenue': '浦东大道' };
/* what the gate over a street for people says: the quarter it leads into, or else one of the well-known streets */
const GATE_NAMES = [[62, -13, 106, 12, '南京路步行街'], [62, -64, 100, -42, '田子坊'], [64, 22, 102, 50, '新天地', '石库门'], [34, -60, 62, -24, '老街']], gateName = (x, z, foot) => { const q = GATE_NAMES.find((g) => x > g[0] && x < g[2] && z > g[1] && z < g[3]), all = q ? q.slice(4) : ['美食街', '多伦路', '衡山路', '武康路'], n = all[Math.abs(Math.round(x + z)) % all.length]; return n.length > 3 && foot < 3 ? n.slice(-3) : n; };
/* a sign with the name of a place on it, no wider than w (tools/signs.py has the same text, shaders/panes.gdshaderinc reads where in it the name begins) */
const NAMES = '陆家嘴豫园静安寺虹桥外滩浦东南路天文馆度假区浦东大道南京路步行街田子坊新天地老街美食街多伦路衡山路武康路石库门轮渡站码头';
const nameSign = (k, name, x, y, z, w, h, color, ry = 0) => { const at = NAMES.indexOf(name), n = name.length, a = Math.min(h, w / (n + 0.1)); if (at < 0) throw new Error('no such name: ' + name); SHINE(k, 1.9 + (at + 1) / 4096, () => k.at(x, y, z, ry, () => k.pane(PANE.sign, [0, 0, 0], [a * (n + 0.1) / 2, 0, 0], [0, a / 2, 0], color))); };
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
const HK_OLD = ['#a8604c', '#8f9296', '#b06a52', '#9c9a94', '#c9b089', '#984f42', '#a6a39b', '#d2c2a0'];      /* red and grey brick of the lanes, cream plaster of the thirties */
/* How high a house may be here: Pudong is one forest of towers round the roundabout and along the river, across the water the Bund keeps to its old cornice line, the old town round the
   garden is low, and behind them the towers of People's Square and Jing'an rise again. Nothing may stand between the camera and a sight. */
const OLD_TOWN = [50, -43, 25];
const inOldTown = (x, z) => Math.hypot(x - OLD_TOWN[0], z - OLD_TOWN[1]) < OLD_TOWN[2], onBund = (x, z) => { const o = x - riverX(z); return o > 0 && o < RIVER_HALF + 23 && Math.abs(z) < 62 && !inOldTown(x, z); };
function hkHeight(x, z, r) {
  if (inOldTown(x, z)) return hkClear(x, z, 4.7 + r * 1.9, 2.2); if (onBund(x, z)) return hkClear(x, z, 7.5 + r * 4.2, 2.2);
  const west = x < riverX(z), core = west ? Math.exp(-(((x + 46) / 30) ** 2) - ((z + 14) / 52) ** 2) : 0.5 * Math.exp(-(((x - 86) / 20) ** 2) - ((z - 6) / 46) ** 2) + 0.15;
  return hkClear(x, z, (west ? 9.5 : 7.8) + core * (24 + 26 * r) + (r > 0.3 ? (r - 0.3) * (west ? 17 : 16) : 0), 2.2);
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
  k.mark(0, 1.2, z + 1, ['#ffb87a', '#ff5fa8', '#ff5fa8', '#4fd8ff'][Math.floor(R() * 4)], 0.95); k.box(0, 1.62, z + 0.32, w, 0.1, 0.7, '#d7dade'); k.box(0, 1.61, z + 0.68, w, 0.14, 0.05, HK.steelD);
}
/* The other sides of the ground floor, that look into a lane or onto a corner: windows, on the back a door for goods with its lamp, and a band over it all */
function hkBase(k, w, d, back, X, Z) {
  const r = rng(Math.abs(Math.round(X * 31 + Z * 17)) + 5), bays = (W, z, door) => { const n = Math.max(1, Math.round(W / 1.9)), b = W / n, at = door ? Math.floor(r() * n) : -1; for (let i = 0; i < n; i++) { const x = -W / 2 + b * (i + 0.5), h = b / 2 - 0.14;
    if (i === at) { k.box(x, 0, z + 0.02, 2 * h, 1.36, 0.05, '#66707e'); for (const y of [0.42, 0.86]) k.box(x, y, z + 0.05, 2 * h, 0.05, 0.03, '#4a5260'); SHINE(k, 0.9, () => k.box(x, 1.44, z + 0.07, 0.3, 0.07, 0.12, '#ffe0a8')); }
    else k.lit(-(0.01 + 0.14 * r()), () => k.pane(PANE.shop, [x, 0.86, z + 0.02], [h, 0, 0], [0, 0.62, 0], ['#3a4a62', '#2f5560', '#4a4560', '#5a4a38'][Math.floor(r() * 4)])); } k.box(0, 1.6, z + 0.05, W + 0.04, 0.12, 0.12, HK.steelD); };
  if (back) k.at(0, 0, 0, Math.PI, () => bays(w - 0.1, d / 2, true)); for (const e of [-1, 1]) k.at(0, 0, 0, e * Math.PI / 2, () => bays(d - 0.1, w / 2, false));
}
/* A roof along the street, its ridge from house to house */
function shRidge(k, y, w, d, h, color) { k.gable(0, y, 0, d + 0.34, h, w + 0.02, color, { ry: Math.PI / 2 }); k.box(0, y + h - 0.07, 0, w + 0.03, 0.12, 0.2, shadeHex(color, 0.8)); for (const e of [-1, 1]) k.box(0, y - 0.06, e * (d / 2 + 0.12), w + 0.02, 0.09, 0.16, shadeHex(color, 0.7)); }
/* Old town round the garden: white walls in frames of dark red wood, black tiles, eaves that turn up, red lanterns under them */
function shTea(k, w, d, H, R, shy, z, neonOf) {
  const y = 1.9, W = '#ece6d8', B = ['#7a2f24', '#8a3a2a', '#5f3326'][Math.floor(R() * 3)], T = '#3f444c', h = Math.max(1, Math.round((H - y - 0.4) / STOREY)) * STOREY, n = Math.max(2, Math.round(w / 1.1)), b = (w - 0.1) / n;
  k.box(0, y, 0, w - 0.06, h, d - 0.3, W); for (const f of shy ? [1, -1] : [1]) k.at(0, 0, 0, f > 0 ? 0 : Math.PI, () => { for (let q = 0; q < h - 0.1; q += STOREY) { k.box(0, y + q + 0.14, z - 0.08, w - 0.1, 0.34, 0.1, B); k.box(0, y + q + 1.16, z - 0.08, w - 0.1, 0.12, 0.12, B); for (let i = 0; i < n; i++) k.lit(dusk(0.02, 0.45), () => k.pane(PANE.window, [-w / 2 + 0.05 + b * (i + 0.5), y + q + 0.82, z - 0.09], [b / 2 - 0.06, 0, 0], [0, 0.33, 0], '#6a4a30')); for (let i = 0; i <= n; i++) k.box(-w / 2 + 0.05 + b * i, y + q, z - 0.07, 0.09, STOREY, 0.13, B); }
    k.box(0, y - 0.02, z + 0.16, w - 0.02, 0.09, 0.56, T, { rx: 0.22 }); const m = Math.max(1, Math.round(w / 1.7)); for (let i = 0; i < m; i++) k.lantern((i - (m - 1) / 2) * w / m, y + 0.06, z + 0.5, 0.15); });
  const top = y + h; k.jroof(0, top, 0, w + 0.24, d + 0.3, 1.05 + R() * 0.3, T, { trim: R() < 0.4 ? '#c9a24a' : '#5a606a', ridge: w * 0.42, under: B, up: 0.34 }); if (!shy) { const s = Math.min(1.5, w * 0.5); k.box(0, y + 0.02, z + 0.02, s + 0.12, 0.42, 0.05, '#2a2422'); neon(k, 0, y + 0.23, z + 0.05, s, 0.34, '#ffb84a', 0, 1.1); k.mark(0, y - 0.1, z + 0.6, '#ff8a4a', 0.8); }
}
/* The lanes of the twenties (shikumen): brick with bands of plaster, a gate of stone with an arch over a black door, a dormer in the roof, washing on poles */
function shLane(k, w, d, H, R, shy, z, wall, neonOf) {
  const y = 1.9, L = '#dcd3c0', h = Math.max(1, Math.round((H - y - 0.6) / STOREY)) * STOREY, T = R() < 0.6 ? '#5a5f68' : '#8f4a3c'; facade(k, PANE.flats, w - 0.04, d - 0.2, y, y + h, wall, { old: true });
  for (let q = 0; q <= h; q += STOREY) k.box(0, y + q - 0.05, 0, w, 0.11, d - 0.1, L); for (const e of [-1, 1]) k.box(e * (w / 2 - 0.09), y, 0, 0.18, h, d - 0.12, shadeHex(wall, 0.88)); shRidge(k, y + h + 0.04, w, d - 0.2, 1.1, T); { const r = rng(Math.round(k.m.elements[12] * 13 + k.m.elements[14] * 29) + 9001);      /* and where no neighbour leans on it, a window or two to the side */
    for (const e of [-1, 1]) k.at(0, 0, 0, e * Math.PI / 2, () => { for (let q = 0; q < h - 0.1; q += STOREY) for (const x of d > 2.6 ? [-d * 0.22, d * 0.22] : [0]) k.lit(-(0.05 + 0.5 * r()), () => k.pane(PANE.window, [x, y + q + STOREY * 0.55, w / 2 + 0.02], [0.3, 0, 0], [0, 0.42, 0], '#6a4a34')); }); }
  if (!shy) { const x = (R() - 0.5) * (w - 1.4); k.box(x, 0, z, 1.2, 1.86, 0.14, L); k.box(x, 0.02, z + 0.02, 0.74, 1.35, 0.16, '#22201f'); k.arch(x, 1.34, z + 0.02, 1.2, 0.62, 0.18, 0.8, 0.4, L); for (const e of [-1, 1]) k.box(x + e * 0.12, 0.68, z + 0.11, 0.06, 0.09, 0.03, C.gold); k.lit(-0.6, () => k.box(x, 1.42, z + 0.13, 0.42, 0.12, 0.05, '#ffdc9a')); k.mark(x, 1.35, z + 0.5, '#ffc67a', 0.6);
    k.box(0, y + h + 0.18, z - 0.62, 0.9, 0.62, 0.9, L); k.lit(dusk(0.02, 0.5), () => k.pane(PANE.window, [0, y + h + 0.5, z - 0.16], [0.32, 0, 0], [0, 0.22, 0], '#5a4636')); k.gable(0, y + h + 0.8, z - 0.6, 1.1, 0.4, 1.05, T);
    if (h > STOREY) for (let i = 0; i < 2; i++) { const a = (i ? 1 : -1) * w * 0.27, v = y + STOREY * (1 + i % Math.max(1, Math.round(h / STOREY) - 1)) - 0.25; k.box(a, v, z + 0.42, 0.04, 0.04, 0.9, '#b98a5c'); for (let j = 0; j < 3; j++) k.box(a, v - 0.27, z + 0.2 + j * 0.25, 0.03, 0.27, 0.2, ['#d8433a', '#f2ede2', '#3f7fc0', '#f0b43a', '#5fae88'][Math.floor(R() * 5)]); } if (R() < 0.55) hangingSign(k, (R() < 0.5 ? -1 : 1) * (w / 2 - 0.3), y + 0.95, z + 0.1, 0.5, 1.5, neonOf()); }
}
/* The Bund: palaces of banks and hotels in pale stone, rows of columns, a cornice, on some a dome, a green pyramid or a clock; at night lamps at their feet turn them to gold */
function shStone(k, w, d, H, R, shy, z, neonOf) {
  const y = 1.9, S = ['#d9cba8', '#cfc4ab', '#e0d4b6', '#c6b48e'][Math.floor(R() * 4)], L = shadeHex(S, 1.1), h = Math.max(2, Math.round((H - y - 0.4) / STOREY)) * STOREY, T = y + h, n = Math.max(2, Math.round(w / 1.25)), b = (w - 0.3) / n;
  facade(k, PANE.flats, w - 0.12, d - 0.16, y, T, S, { old: true }); k.box(0, y - 0.04, 0, w + 0.06, 0.16, d + 0.04, L); k.box(0, T - STOREY - 0.05, 0, w + 0.04, 0.13, d + 0.02, L); k.box(0, T - 0.02, 0, w + 0.16, 0.24, d + 0.18, L); k.box(0, T + 0.22, 0, w - 0.1, 0.24, d - 0.1, S);
  for (const f of shy ? [1, -1] : [1]) k.at(0, 0, 0, f > 0 ? 0 : Math.PI, () => { for (let i = 0; i <= n; i++) { const x = -w / 2 + 0.15 + b * i; k.cyl(x, y + 0.1, z, 0.085, 0.1, h - STOREY - 0.12, 7, L); k.box(x, T - STOREY - 0.2, z, 0.26, 0.14, 0.24, L); SHINE(k, 0.75, () => k.box(x, y + 0.14, z + 0.1, 0.12, 0.34, 0.04, '#ffcf7a')); } k.mark(0, y + 0.8, z + 0.5, '#ffbf66', 1.05); k.mark(0, y + h * 0.7, z + 0.4, '#ffb54f', 0.8); tube(k, 0, T + 0.24, z + 0.1, w, 0.06, 0.05, '#ffd58a', 0.9); });
  const q = R(), s = Math.min(w, d); if (q < 0.26) { k.cyl(0, T + 0.46, 0, s * 0.3, s * 0.32, 0.7, 12, L); k.dome(0, T + 1.16, 0, s * 0.3, s * 0.34, 12, '#7f9a8c'); k.cyl(0, T + 1.1 + s * 0.34, 0, 0.12, 0.16, 0.45, 7, L); mast(k, 0, T + 1.5 + s * 0.34, 0, 0.7); SHINE(k, 0.8, () => k.cyl(0, T + 0.48, 0, s * 0.33, s * 0.33, 0.1, 12, '#ffcf7a')); }
  else if (q < 0.46) k.hip(0, T + 0.44, 0, w - 0.3, 1.3 + s * 0.2, d - 0.3, '#4f8f78', {}); else if (q < 0.62) { k.box(0, T + 0.44, 0, 1.3, 2, 1.3, S); k.box(0, T + 2.4, 0, 1.5, 0.14, 1.5, L); k.hip(0, T + 2.5, 0, 1.4, 0.9, 1.4, '#4f8f78', {}); for (let f = 0; f < 4; f++) k.at(0, 0, 0, f * Math.PI / 2, () => { SHINE(k, 1.1, () => k.box(0, T + 1.2, 0.66, 0.8, 0.8, 0.03, '#fff0c4')); k.box(0, T + 1.58, 0.69, 0.05, 0.34, 0.02, '#2a2f38'); k.box(0.12, T + 1.58, 0.69, 0.26, 0.05, 0.02, '#2a2f38'); }); }
  else { roofTop(k, w - 0.3, d - 0.3, T + 0.4, R, false); if (!shy) { k.cyl(0, T + 0.44, z - 0.5, 0.03, 0.04, 1.7, 5, '#e6ebf0'); k.wave(0.03, () => k.box(0.34, T + 1.7, z - 0.5, 0.64, 0.4, 0.03, '#d8262e')); } }
  if (!shy && R() < 0.5) neon(k, 0, 1.98, z + 0.68, w * 0.62, 0.44, '#ffc25a', 0, 1.1);
}
function hkHouse(k, R0, w, d, fl, row) {
  const e = k.m.elements, X = e[12], Z = e[14], R = diceFor(k, 0, 0), ry = Math.atan2(e[8], e[10]), shy = Math.sin(ry) + Math.cos(ry) < -0.3, west = X < riverX(Z), r = R(), neonOf = () => HK.neon[Math.floor(R() * HK.neon.length)], z = d / 2;
  let H = X > 300 ? (Math.round((X - 400) / 37) % 2 ? 11.6 : 6.2) : hkHeight(X, Z, R()); if (shy) H = Math.min(H, 4.4 + r * 2.8); H = Math.max(3.3, Math.round((H - 1.9) / STOREY) * STOREY + 1.9);
  const kind = H > 11 && r < 0.72 ? 'glass' : H > 6.5 ? (r < 0.45 ? 'flats' : 'glass') : 'old', old = k.rand; k.rand = R; const wall = kind === 'old' ? HK_OLD[Math.floor(R() * HK_OLD.length)] : HK.wall[Math.floor(R() * HK.wall.length)];
  k.box(0, 0, 0, w, 1.9, d, kind === 'glass' ? '#8b93a2' : kind === 'old' ? shadeHex(wall, 0.86) : wall); hkShops(k, w - 0.1, z, R, row); if (shy) k.at(0, 0, 0, Math.PI, () => hkShops(k, w - 0.1, z, R, row)); hkBase(k, w, d, !shy, X, Z);      // the block is thin: its back looks onto the next street
  if (kind === 'old' && inOldTown(X, Z)) shTea(k, w, d, H, R, shy, z, neonOf);
  else if ((kind === 'old' || onBund(X, Z)) && onBund(X, Z)) shStone(k, w, d, H, R, shy, z, neonOf);
  else if (kind === 'old' && R() < 0.62) shLane(k, w, d, H, R, shy, z, wall, neonOf);
  else if (kind === 'old') {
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
/* Magnolias (the flower of the town; bauhinia() for its shape), planes, a planter: what grows here */
function bauhinia(k, x, z, s = 1, y = 0.02) { return k.at(x, y, z, k.rand() * 6, () => { k.beam([0, 0, 0], [0.12, 1.2, 0], 0.2, '#6d5647'); k.beam([0.12, 1.1, 0], [0.6, 1.8, 0.1], 0.11, '#6d5647'); k.wave(0.03, () => { k.ball(0, 2.05, 0, 0.92, '#5fae55', { sy: 0.8 }); k.ball(0.66, 1.9, 0.25, 0.62, '#f3dfe8', { sy: 0.75, detail: 0 }); k.ball(-0.5, 2.35, -0.2, 0.58, '#ffffff', { sy: 0.75, detail: 0 }); k.ball(-0.55, 1.75, 0.3, 0.5, '#79c25f', { detail: 0 }); }); }, s); }
function planter(k, x, z, w, d, y = 0.12) { k.box(x, y, z, w, 0.42, d, '#8d929c'); const n = Math.max(2, Math.round(w / 0.6)); k.wave(0.015, () => { for (let i = 0; i < n; i++) k.ball(x - w / 2 + (i + 0.5) * w / n, y + 0.56, z, 0.3, i % 3 === 1 ? '#e884c0' : i % 2 ? '#79c25f' : '#5fae55', { detail: 0, sy: 0.8 }); }); }
/* A slim post with a line of light */
function lightPost(k, x, z, h, color, y = 0.12) { k.box(x, y, z, 0.22, h, 0.22, HK.steelD); tube(k, x, y + 0.3, z + 0.12, 0.08, h - 0.4, 0.03, color, 1.4); k.mark(x, y + h * 0.7, z, color, 0.7); }

/* ---------- the harbour ---------- */
function boShanghai(q, i) {
  const R = '#c23a2c';
  if (!i) {      /* the ship for the evening cruise: red below, white above, lines of light along its decks */
    boHull(q, { L: 7.4, W: 2.3, H: 0.78, bow: 0.18, back: 0.18, stern: 0.35, deck: 0.62, sharp: 2.4, lean: 0.25, cols: ['#8a2a22', '#f4f1e6', '#c23a2c', '#8a2a22'], inner: '#b98a5c' }); const W = '#f7f4ea', G = '#c23a2c';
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
  const old = k.rand; k.rand = r; k.box(0, 0, 0, 6.2, y, 6.2, '#9aa0a8'); hkShops(k, 6, 3.1, r); hkBase(k, 6.2, 6.2, true, X, Z); k.slab([[-3.1, -3.1], [3.1, -3.1], [3.1, 3.1], [-3.1, 3.1]].reverse(), y + 0.02, 0, '#8fbf6a');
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
  const old = k.rand; k.rand = r; k.box(0, 0, 0, 3.4, y, 3.4, '#959ca6'); hkShops(k, 3.2, 1.7, r); hkBase(k, 3.4, 3.4, true, X, Z); k.box(0, y, 0, 3.5, 0.08, 3.5, '#b9bec6');
  if (q < 0.62) {      /* flats: bay windows on two sides, a stair in the notch behind */
    const w = HK.wall[Math.floor(r() * 7)]; facade(k, PANE.flats, a, b, y, H, w); k.box(0, H - 0.02, 0, a + 0.14, 0.2, b + 0.14, shadeHex(w, 1.12)); for (const x of [-1, 1]) k.box(x * a * 0.28, y, b / 2 + 0.1, 0.62, H - y - 0.3, 0.2, shadeHex(w, 0.9)); for (let f = y + 0.6; f < H - 0.4; f += STOREY) k.box(0, f - 0.3, b / 2 + 0.16, 0.7, 0.2, 0.3, f % 2 < 1 ? '#dfe2e6' : shadeHex(w, 1.1)); roofTop(k, a, b, H + 0.1, r, H > 12);
  } else {             /* glass, with a line of light up one corner */
    const g = HK.glass[Math.floor(r() * HK.glass.length)]; facade(k, PANE.tower, a, b, y, H, g); k.box(0, H, 0, a + 0.1, 0.14, b + 0.1, HK.steel); tube(k, a / 2, y, b / 2, 0.1, H - y, 0.1, c, 1.3); k.box(0, H + 0.14, 0, a * 0.62, 0.8, b * 0.62, HK.steelD); ring4(k, a * 0.64, b * 0.64, H + 0.8, 0.1, c, 1.2);
  }
  neon(k, 0, 1.62, 2.36, 2.2, 0.42, c); const lane = walkBefore(k, 1.75); if (lane) laneSigns(k, 1.7, 3, H, r, lane); else if (r() < 0.5) hangingSign(k, 1.2, 3.4, 1.72, 0.6, 2, HK.neon[Math.floor(r() * 6)]); k.rand = old;
}
/* A sign that hangs far out over the street on its arm, held by two ropes; high enough for a bus */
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
/* People at the stalls and under the shelters: only their places are kept here, the game draws them and lets them move (Folk in scripts/people.gd).
   pose 16 = picks things from what lies in front of them, 1 = waits, 2 = sits */
const hkStay = (k, x, y, z, ry, pose) => k.at(x, y, z, ry, () => { const e = k.m.elements; (window.folk = window.folk || []).push([e[12], e[13], e[14], Math.atan2(e[8], e[10]), pose, k.layer || 0]); });
const hkShopper = (k, x, z, ry, pose = 16) => hkStay(k, x, 0.1, z, ry, pose);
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
      stalls.push([x, z]); const q = r(), ry = Math.atan2(-p[2] * s, -p[3] * s); o.layers[q >= 0.8 && q < 0.9 ? 1 : 0].at(x, 0, z, ry, (k) => {
        if (q < 0.8) { shStall(k, shQuarter(...at(d)), r); const m = 1 + Math.floor(r() * 2.99); for (let i = 0; i < m; i++) hkShopper(k, -0.6 + i * 0.52 + r() * 0.1, 0.72, Math.PI + (r() - 0.5) * 0.7); }
        else if (q < 0.9) { planter(k, 0, 0, 1.7, 0.62, 0.06); }
        else { k.cyl(0, 0.08, 0, 0.05, 0.05, 0.6, 6, HK.steelD); k.cyl(0, 0.66, 0, 0.42, 0.42, 0.05, 10, '#d8433a'); for (const a of [-0.68, 0.68]) { k.cyl(a, 0.08, 0, 0.17, 0.14, 0.34, 7, '#2f8fae'); k.at(a, 0.34, 0, a > 0 ? -Math.PI / 2 : Math.PI / 2, () => hkStay(k, 0, -0.24, 0, 0, 2)); } }
      });
    }
  }
  hkClutter(o.layers[3], e, o, r, at, e.foot, 0.86, (x, z) => cars(x, z) < 3.7 || gate(x, z) || stalls.some((q) => Math.hypot(q[0] - x, q[1] - z) < (wide ? 1.05 : 1.5)));
  /* where two lanes meet there is room for a column of light with a ring of green to sit on */
  for (const end of [0, 1]) { const [x, z] = e.pts[end ? n : 0], all = Streets.walks.filter((q) => [q.pts[0], q.pts.at(-1)].some((p) => Math.hypot(p[0] - x, p[1] - z) < 0.6)); if (all.length < 3 || all[0] !== e || cars(x, z) < 6.5 || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 2.4) || gate(x, z) || all.some((q) => q.foot < 2.9)) continue; const c = r() < 0.5 ? '#ff2f8e' : '#19e3ff';
    o.layers[1].at(x, 0, z, 0, (k) => { k.cyl(0, 0.08, 0, 1.05, 1.1, 0.42, 12, '#6c7480'); k.cyl(0, 0.5, 0, 0.94, 0.94, 0.06, 12, '#c79a63'); k.wave(0.015, () => { for (let i = 0; i < 6; i++) k.ball(Math.cos(i * 1.047) * 0.5, 0.72, Math.sin(i * 1.047) * 0.5, 0.26, i % 2 ? '#4f9a5a' : '#e884c0', { detail: 0 }); }); k.box(0, 0.5, 0, 0.5, 3.1, 0.5, HK.dark); for (let i = 0; i < 4; i++) k.at(0, 0, 0, i * Math.PI / 2, () => neon(k, 0, 2.35, 0.26, 0.42, 2.2, i % 2 ? c : HK_BOARDS[i * 2 + 1], 0, 1.7)); band(k, ngon(12, 1.08), 0.14, 0.07, c, 1.5, 0.02); for (const a of [0.4, 2.2, 4.1]) k.at(Math.sin(a) * 0.86, 0.5, Math.cos(a) * 0.86, a, () => hkStay(k, 0, -0.24, 0, 0, 2)); }); k.mark(x, 2.2, z, c, 1.3); }
  hkAcross(o.layers[2], e, o, r, at, cars, other, wide);
  /* a gate over the mouth, unless a train or a board has the place */
  if (!underMetro(e)) for (const end of [0, 1]) for (let d = 1; d < 11; d += 0.3) { const p = at(end ? e.len - d : d), q = (u) => [p[0] + p[2] * u, p[1] + p[3] * u]; if (cars(p[0], p[1]) < 6.4) continue; if (d < 1.5 || e.len < 16) break; const S = [1, -1].map((s) => q((e.foot - 0.34) * s));
    if (S.some((v) => o.atDoor(...v) || other(...v) || o.feet.some((l) => Math.hypot(l[0] - v[0], l[1] - v[1]) < 0.8) || stalls.some((l) => Math.hypot(l[0] - v[0], l[1] - v[1]) < 1.35))
      || HK_HUNG.some((l) => { for (let t = 0; t <= 1; t += 0.2) { const x = l[0] + (l[2] - l[0]) * t - p[0], z = l[1] + (l[3] - l[1]) * t - p[1]; if (Math.abs(x * p[3] - z * p[2]) < 0.95 && Math.abs(x * p[2] + z * p[3]) < e.foot + 0.4 && l[5] > 2.3 && l[4] < 5.2) return true; } return false; })) continue;
    k.at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), () => hkGate(k, e.foot, HK_BOARDS[Math.floor(r() * 8)], gateName(p[0], p[1], e.foot))); HK_HUNG.push([...S[0], ...S[1], 2.3, 5]); break; }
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
    taken.push([x, z]); k.at(x, 0, z, Math.atan2(-p[2] * s, -p[3] * s), () => shAgainst(k, r, x, z)); }
}
/* What hangs from wall to wall over a lane: strings of lanterns, and big names on a truss */
function hkAcross(k, e, o, r, at, cars, other, wide) {
  const foot = e.foot || e.front;
  /* they end inside the walls, wherever these stand exactly; and where a wall is missing there is a post */
  let no = Math.floor(r() * 3); for (let d = 2.6; d < e.len - 2.6; d += 2.9) { const p = at(d), way = (u) => [p[0] + p[2] * u, p[1] + p[3] * u]; if (cars(p[0], p[1]) < 5) continue;
    const ends = [1, -1].map((s) => o.house(...way((foot + 0.45) * s)) ? foot + 0.5 : foot - 0.12), post = ends.map((q) => q < foot); if (post[0] && post[1] || !ends.every((q, i) => onLand(...way(q * (i ? -1 : 1)), 0.5)) || post.some((q, i) => q && (o.atDoor(...way(ends[i] * (i ? -1 : 1))) || other(...way(ends[i] * (i ? -1 : 1)))))) continue;
    post.forEach((q, i) => { if (!q) return; const [x, z] = way(ends[i] * (i ? -1 : 1)); k.cyl(x, 0.08, z, 0.045, 0.06, 2.74, 6, HK.steelD); k.ball(x, 2.86, z, 0.07, HK.steel, { detail: 0 }); });
    const kind = no++ % 3, m = wide ? 10 : 8, line = (u) => { const t = (ends[0] - u) / (ends[0] + ends[1]), [x, z] = way(u); return [x, 2.78 - 1.15 * t * (1 - t), z]; }; let q = line(ends[0]); for (let i = 1; i <= m; i++) { const u = ends[0] - (ends[0] + ends[1]) * i / m, v = line(u); k.beam(q, v, 0.022, '#3a3f48'); q = v; if (Math.abs(u) > foot - 0.35) continue;
      if (SH_OVER[e.name] && kind) { shOver(k, SH_OVER[e.name], v, i, Math.atan2(-p[3], p[2])); continue; }
      if (kind === 0) k.lit(-1.75, () => k.ball(v[0], v[1] - 0.13, v[2], i % 2 ? 0.14 : 0.075, i % 2 ? '#ff4a35' : '#ffe2a0', { detail: 0, sy: i % 2 ? 0.85 : 1 })); else if (kind === 1) k.lit(-1.7, () => k.ball(v[0], v[1] - 0.07, v[2], 0.07, ['#ff5fb0', '#5fe0ff', '#ffe2a0'][i % 3], { detail: 0 })); else k.at(v[0], v[1], v[2], Math.atan2(-p[3], p[2]), () => k.box(0, -0.24, 0, 0.17, 0.24, 0.02, ['#d8323a', '#f4f1ea', '#2f7fc0', '#ffa53a'][i % 4], { taper: 1 })); } }
  /* big names on a truss from wall to wall: four plates, or one long board */
  for (let d = 5 + r() * 4; !wide && d < e.len - 5; d += 0.6) { const p = at(d), W = [1, -1].map((s) => [p[0] + p[2] * (foot + 0.7) * s, p[1] + p[3] * (foot + 0.7) * s]), y = 4.15; if (!W.every((q) => o.house(...q)) || cars(p[0], p[1]) < 5.5 || other(p[0], p[1])) continue;
    if (HK_HUNG.some((q) => { for (let t = 0; t <= 1; t += 0.25) { const x = q[0] + (q[2] - q[0]) * t - p[0], z = q[1] + (q[3] - q[1]) * t - p[1]; if (Math.abs(x * p[3] - z * p[2]) < 0.55 && Math.abs(x * p[2] + z * p[3]) < foot + 0.5 && q[5] > 3 && q[4] < 5) return true; } return false; })) continue;
    o.layers[4].at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), (k) => { const l = foot * 2 + 0.1; for (const [u, v] of [[y, 0.16], [y + 0.36, 0.16], [y, -0.16], [y + 0.36, -0.16]]) k.box(0, u, v, l, 0.05, 0.05, HK.steelD); const m = 6; for (let i = 0; i < m; i++) for (const v of [0.16, -0.16]) k.beam([-l / 2 + i * l / m, y + (i % 2 ? 0.38 : 0.02), v], [-l / 2 + (i + 1) * l / m, y + (i % 2 ? 0.02 : 0.38), v], 0.035, HK.steelD);
      const c = HK_BOARDS[Math.floor(r() * 8)], four = r() < 0.5, w = l - 1; for (let i = 0; i < (four ? 4 : 1); i++) { const n = four ? 4 : 1, u = w / n, x = -w / 2 + (i + 0.5) * u, a = u - (four ? 0.12 : 0); k.box(x, y - 0.98, 0, a, 0.92, 0.12, four ? '#17348a' : '#2a1512'); for (const s of [1, -1]) neon(k, x, y - 0.52, s * 0.08, a - 0.08, 0.84, four ? '#4f7dff' : c, s > 0 ? 0 : Math.PI, 1.7); } });
    o.layers[4].mark(p[0], y - 0.5, p[1], '#ffb060', 0.9); HK_HUNG.push([W[0][0], W[0][1], W[1][0], W[1][1], y - 1, y + 0.4]); d += 7 + r() * 5; }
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
/* A string of railing between the pavement and the lanes, as everywhere in the middle of Shanghai: from d0 to d1 along the street, off = how far from its middle */
function hkRailing(k, at, d0, d1, off, c = '#c8ced6') {
  const n = Math.max(1, Math.round((d1 - d0) / 1.3)); let q = null; for (let i = 0; i <= n; i++) { const p = at(d0 + (d1 - d0) * i / n), v = [p[0] + p[2] * off, p[1] + p[3] * off]; k.box(v[0], 0.1, v[1], 0.06, 0.86, 0.06, HK.steelD); if (q) for (const y of [0.42, 0.68, 0.93]) k.beam([q[0], y, q[1]], [v[0], y, v[1]], y > 0.9 ? 0.06 : 0.035, c); q = v; }
}
/* From house to house over the lanes, on the second floor: a tube of glass between frames of steel, or, near the old town, a covered bridge of dark red wood.
   Along x, L long, its floor 4.1 m above the street. */
function hkSkywalk(k, L, old, c) {
  const Y = 4.1, W = 0.85, n = Math.max(4, Math.round(L / 1.5)), u = L / n, frame = old ? '#8c2f28' : '#eef1f4';
  k.box(0, Y - 0.3, 0, L, 0.3, W * 2 + 0.1, old ? '#6b2a24' : '#dfe4e9'); k.box(0, Y - 0.62, 0, L, 0.32, 0.3, HK.steelD);
  for (const e of [-1, 1]) { const z = e * W; SHINE(k, 1.6, () => k.box(0, Y - 0.22, z + e * 0.06, L, 0.08, 0.03, c)); k.box(0, Y, z, L, 0.42, 0.07, old ? '#9a3a30' : '#c3ccd6'); k.box(0, Y + 1.5, z, L, 0.13, 0.12, frame);
    for (let i = 0; i <= n; i++) k.box(-L / 2 + i * u, Y, z, 0.1, 1.55, 0.13, frame);
    for (let i = 0; i < n; i++) { const x = -L / 2 + (i + 0.5) * u; k.lit(-1.32, () => k.box(x, Y + 0.42, z, u - 0.1, 1.08, 0.035, i % 3 ? '#9fcfe0' : '#b9dde8')); if (old) for (const q of [-0.3, 0, 0.3]) k.box(x + q, Y + 0.42, z + e * 0.03, 0.045, 1.08, 0.03, '#6b2a24'); } }
  if (old) { k.at(0, Y + 1.6, 0, Math.PI / 2, () => k.gable(0, 0, 0, W * 2 + 0.9, 0.62, L, '#4a525c')); k.box(0, Y + 2.16, 0, L, 0.12, 0.2, '#3a4149'); for (let i = 1; i < n; i += 2) for (const e of [-1, 1]) { k.cyl(-L / 2 + i * u, Y + 1.12, e * (W + 0.28), 0.13, 0.13, 0.27, 7, HK.red); k.mark(-L / 2 + i * u, Y + 1.25, e * (W + 0.3), '#ffb05a', 0.6); } }
  else { for (const e of [-1, 1]) k.quad([-L / 2, Y + 1.62, e * (W + 0.1)], [L / 2, Y + 1.62, e * (W + 0.1)], [L / 2, Y + 1.98, e * 0.3], [-L / 2, Y + 1.98, e * 0.3], e > 0 ? '#e4e9ee' : '#d3dae1'); k.box(0, Y + 1.9, 0, L, 0.1, 0.62, '#f2f5f7'); SHINE(k, 1.2, () => k.box(0, Y + 2.0, 0, L - 0.6, 0.03, 0.12, c)); }
  k.mark(0, Y + 0.8, 0, old ? '#ffb870' : '#cfe8ff', 1.1);
}
/* The gate at the mouth of a street for people: posts of red wood on feet of stone, three roofs of dark tiles, the name on a board in the light. Along x. */
function hkGate(k, foot, c, name) {
  const P = [foot - 0.34, ...(foot > 3.4 ? [foot * 0.42] : [])], roof = (x, y, w) => { k.box(x, y - 0.1, 0, w - 0.3, 0.12, 0.62, '#2f6f5e'); k.at(x, y, 0, 0, () => { k.at(0, 0, 0, Math.PI / 2, () => k.gable(0, 0, 0, 1.15, 0.42, w, '#46505a')); k.box(0, 0.38, 0, w + 0.06, 0.11, 0.16, '#39424b'); for (const e of [-1, 1]) k.beam([e * w / 2, 0.42, 0], [e * (w / 2 + 0.24), 0.66, 0], 0.1, '#39424b'); }); };
  for (const x of P) for (const e of [-1, 1]) { k.box(e * x, 0.06, 0, 0.42, 0.5, 0.5, '#a5abb2'); k.cyl(e * x, 0.56, 0, 0.14, 0.15, x === P[0] ? 2.9 : 3.5, 8, HK.red); }
  k.box(0, 3.0, 0, foot * 2 - 0.5, 0.22, 0.26, '#a8322a'); k.box(0, 3.24, 0, foot * 2 - 0.6, 0.1, 0.3, '#d8a83a');
  const m = P[1] ? P[1] * 2 + 0.5 : foot * 1.1; k.box(0, 3.34, 0, m, 0.95, 0.2, '#7a2420'); for (const e of [0, 1]) nameSign(k, name, 0, 3.82, e ? -0.12 : 0.12, m - 0.3, 0.72, c, e ? Math.PI : 0);
  roof(0, 4.38, m + 0.5); if (P[1]) for (const e of [-1, 1]) roof(e * (P[0] + P[1]) / 2, 3.56, P[0] - P[1] + 0.1);
  for (const e of [-1, 1]) { k.cyl(e * (m / 2 - 0.1), 2.52, 0.2, 0.16, 0.16, 0.34, 7, HK.red); k.mark(e * (m / 2 - 0.1), 2.68, 0.26, '#ffa050', 0.9); }
}
/* A roof over the edge of the pavement: panes between ribs on one row of posts, light under it; +z = towards the houses */
function hkCover(k, L, c) {
  const n = Math.round(L / 1.2), u = L / n;
  for (let i = 0; i <= n; i += 2) { const x = -L / 2 + i * u; k.cyl(x, 0.1, 0, 0.055, 0.075, 2.62, 7, HK.steel); k.beam([x, 2.2, 0], [x, 2.78, 0.75], 0.05, HK.steel); }
  for (let i = 0; i < n; i++) { const a = -L / 2 + i * u + 0.03, b = a + u - 0.06, q = i % 4 === 1 ? '#8fd0dc' : i % 4 === 3 ? '#a8dbe4' : '#c4e4ea'; for (const o of [0, 1]) { const v = [[a, 2.68 - o * 0.05, -0.42], [a, 2.92 - o * 0.05, 1.05], [b, 2.92 - o * 0.05, 1.05], [b, 2.68 - o * 0.05, -0.42]]; if (o) v.reverse(); k.quad(...v, o ? '#dfe9ee' : q); } }
  k.box(0, 2.64, -0.42, L, 0.1, 0.07, HK.steel); k.box(0, 2.88, 1.05, L, 0.1, 0.07, HK.steel); SHINE(k, 1.7, () => { k.box(0, 2.6, -0.46, L, 0.05, 0.03, c); k.box(0, 2.72, 0.5, L - 0.4, 0.04, 0.09, '#fff0cf'); }); for (let i = 1; i < n; i += 3) k.mark(-L / 2 + i * u, 2.6, 0.5, '#ffe6bd', 0.8);
}
/* What stands in the two kinds of street for cars that are not like the others (KINDS in streets.js) */
function hkRoad(k, e, o) {
  const r = rng(Math.floor(e.len * 31) + 9), n = e.pts.length - 1, at = (d) => { const t = Math.max(0, Math.min(n - 1e-6, d / e.len * n)), i = Math.floor(t), p = e.pts[i], q = e.pts[i + 1]; return p.map((v, j) => v + (q[j] - v) * (t - i)); };
  const near = (list, x, z, pad) => Math.min(9e9, ...list.flatMap((q) => q.pts.map((p) => Math.hypot(p[0] - x, p[1] - z) - pad(q)))), cars = (x, z) => near(Streets.edges.filter((q) => q !== e), x, z, (q) => q.wide), other = (x, z) => near(Streets.walks, x, z, (q) => q.foot) < 1, busy = (x, z, s = 0) => cars(x, z) < 3.1 + s || near(Streets.walks, x, z, (q) => q.foot) < 0.3 + s || o.atDoor(x, z) || o.stops.some((q) => Math.hypot(q.x - x, q.z - z) < 2.6) || !onLand(x, z, 2) || inWater(x, z);
  const put = (d, off, s, fn, room = 0, q = k) => { const p = at(d), x = p[0] + p[2] * off * s, z = p[1] + p[3] * off * s; if (busy(x, z, room)) return false; q.at(x, 0, z, Math.atan2(-p[2] * s, -p[3] * s), fn); return true; }, more = o.layers[3];
  if (e.alley) {
    hkAcross(o.layers[2], e, o, r, at, (x, z) => cars(x, z) + 2, other, false);
    /* close to the walls, now on this side, now on the other: scooters, crates, machines; the pavement stays open beside them */
    let side = r() < 0.5 ? 1 : -1; for (let d = 6; d < e.len - 5.5; d += 2.6 + r() * 1.8) {
      const q = r(), p = at(d), s = side; side = -side; if (!o.house(p[0] + p[2] * s * 3.2, p[1] + p[3] * s * 3.2)) continue;
      if (q < 0.34) put(d, 2.46, s, (k) => { for (let i = 0; i < 2; i++) hkScooter(k, -0.36 + i * 0.72, 0.05, Math.PI + 0.5, ['#d8433a', '#2f8fae', '#f4f1ea', '#ffb01f', '#3a4152'][Math.floor(r() * 5)]); }, 0, more); else if (q < 0.8) put(d, 2.48, s, (k) => shBeside(k, r, p[0], p[1]), 0, more);
      else put(d, 2.48, s, (k) => { for (let i = 0; i < 3; i++) k.box(-0.35 + i * 0.36, 0.1, 0, 0.33, 0.3 + (i % 2) * 0.28, 0.36, ['#c79a63', '#3f7fae', '#d8a860'][i]); }, 0, more);
    }
    hkClutter(more, e, o, r, at, 2.8, 0.7, (x, z) => busy(x, z, 0) || o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < 1));
    /* lamps on the walls */
    for (let d = 5; d < e.len - 4; d += 6.5) { const s = Math.round(d / 6.5) % 2 ? 1 : -1, p = at(d), x = p[0] + p[2] * s * 2.8, z = p[1] + p[3] * s * 2.8; if (!o.house(x + p[2] * s * 0.5, z + p[3] * s * 0.5)) continue; k.at(x, 2.75, z, Math.atan2(-p[2] * s, -p[3] * s), () => { k.beam([0, 0, -0.1], [0, 0.12, 0.5], 0.05, HK.steelD); k.lit(-1.9, () => k.ball(0, 0.02, 0.5, 0.13, '#ffe2a0', { detail: 0 })); k.mark(0, 0, 0.55, '#ffc070', 0.95, 2.6); }); }
    /* the signs at both ends: one way in, no entry from the other side */
    for (const end of [0, 1]) for (let d = 3.2; d < 6.5; d += 0.3) { const p = at(end ? e.len - d : d), s = 1, x = p[0] + p[2] * 1.62 * (end ? -s : s), z = p[1] + p[3] * 1.62 * (end ? -s : s); if (cars(x, z) < 2.75) continue; hkSign(k, x, z, Math.atan2(end ? -p[3] : p[3], end ? p[2] : -p[2]) + Math.PI, end ? 'no' : 'in'); break; }
    return;
  }
  /* ---- the green strip: a hedge with flowers, small trees, tall lamps with an arm to both sides ---- */
  const feet = (x, z, a) => o.feet.some((q) => Math.hypot(q[0] - x, q[1] - z) < a), low = underMetro(e), L = MEDIAN, over = [];
  for (let d = 9 + r() * 3; !low && d < e.len - 9; d += 0.6) {
    const p = at(d), q = (u, v) => [p[0] + p[2] * u + p[3] * v, p[1] + p[3] * u - p[2] * v], end = e.front + 0.75; if (![end, -end].every((u) => [-0.8, 0, 0.8].every((v) => o.house(...q(u, v))))) continue;
    if (HK_HUNG.some((l) => { for (let t = 0; t <= 1; t += 0.2) { const x = l[0] + (l[2] - l[0]) * t - p[0], z = l[1] + (l[3] - l[1]) * t - p[1]; if (Math.abs(x * p[3] - z * p[2]) < 1.35 && Math.abs(x * p[2] + z * p[3]) < end && l[5] > 3.3 && l[4] < 6.5) return true; } return false; })) continue;
    k.at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), () => hkSkywalk(k, end * 2 + 0.6, Math.hypot(p[0] - OLD_TOWN[0], p[1] - OLD_TOWN[1]) < OLD_TOWN[2] + 6, HK_BOARDS[Math.floor(r() * 8)])); HK_HUNG.push([...q(end, 0), ...q(-end, 0), 3.4, 6.4]); over.push(d); d += 20 + r() * 8;
  }
  for (const [a, b] of Streets.strips(e)) {
    let i = 0; for (let d = a + 0.35; d < b - 0.35; d += 0.92, i++) { const p = at(d), ry = Math.atan2(-p[3], p[2]) + Math.PI / 2; if (feet(p[0], p[1], 1.15)) continue; const under = over.some((q) => Math.abs(q - d) < 2.1), lamp = i % 9 === 4 && !under, tree = (i % 9 === 0 || i % 9 === 7) && !under;
      o.layers[1].at(p[0], 0.12, p[1], ry, (k) => {
        k.wave(0.008, () => { if (i % 5 === 2) { for (const [u, v] of [[-0.25, -0.2], [0.2, 0.18], [-0.12, 0.25], [0.28, -0.24]]) k.ball(u, 0.2, v, 0.2, ['#e8476a', '#ffb01f', '#ffffff', '#e884c0'][(i + Math.round(u * 8) + 8) % 4], { detail: 0, sy: 0.8 }); } else { k.box(0, 0, 0, 0.78, 0.46 + (i % 3) * 0.05, L * 1.35, i % 2 ? '#4f9a4a' : '#5aa852', { taper: 0.9 }); k.box(0.1, 0.44, -0.12, 0.5, 0.12, 0.5, '#6cba5c', { taper: 0.7 }); } });
        if (tree && !lamp) { k.cyl(0, 0, 0, 0.07, 0.11, 1.7, 6, '#7a6048'); k.wave(0.03, () => { k.ball(0, 2.2, 0, 0.72, '#57a552', { sy: 0.85 }); k.ball(0.32, 2, 0.2, 0.44, '#6fbb5c', { detail: 0 }); k.ball(-0.3, 2.45, -0.14, 0.42, '#7cc466', { detail: 0 }); }); }
      });
      k.at(p[0], 0.12, p[1], ry, () => {
        if (lamp) { const h = low ? 4.35 : 6; k.cyl(0, 0, 0, 0.14, 0.2, 0.7, 8, HK.steelD); k.cyl(0, 0.6, 0, 0.06, 0.1, h - 0.6, 8, HK.steel); for (const s of [1, -1]) { k.beam([0, h - 0.35, 0], [0, h, s * 1.05], 0.07, HK.steel); k.box(0, h - 0.04, s * 1.5, 0.3, 0.1, 1, HK.steel); k.lit(-2.3, () => k.box(0, h - 0.08, s * 1.52, 0.22, 0.05, 0.86, '#fff0cf')); k.mark(0, h - 0.2, s * 1.6, '#ffd592', 1.15, 3.6); } tube(k, 0.09, 1, 0, 0.03, h - 2, 0.05, '#ffb01f', 1); }
      });
    }
  }
  /* ---- both pavements: shelters behind the buses, railings where nobody stops, lamps and all the rest at the kerb between the bays ---- */
  const K = 1.92 + e.wide, bays = e.bays.map(([s, d, m, what]) => ({ s, a: d, b: d + m * (what === 'bus' ? 4.1 : 2.5) + 1.6, what }));
  for (const s of [1, -1]) {
    const own = bays.filter((q) => q.s === s).sort((a, b) => a.a - b.a); let no = 0;
    for (const q of own) if (q.what === 'bus') { for (let d = q.a + 3; d < q.b - 2.6; d += 5.2) { const i = no++; if (!put(d, K + 2.0, s, () => hkShelter(k, i + (s > 0 ? 3 : 0), r), 0.6)) continue; put(d + 2.2, K + 1.72, s, () => hkSign(k, 0, 0, Math.PI / 2 * -s, 'bus')); for (let j = 0; j < 2 + (i % 2); j++) put(d - 0.9 + j * 0.62, K + 1.78, s, () => hkShopper(k, 0, 0, (r() - 0.5) * 0.9, 1)); } }
      else put((q.a + q.b) / 2, K + 1.75, s, () => { hkSign(k, 0, 0, 0, 'none'); k.box(0, 2.0, 0.05, 0.7, 0.34, 0.05, '#d3222b'); k.box(0, 2.1, 0.08, 0.5, 0.1, 0.01, '#ffffff'); });
    let from = 0; for (const q of [...own, { a: e.len, b: e.len }]) { const a = from + 0.4, b = q.a - 0.4; from = q.b; let open = null; for (let d = a; d <= b + 0.01; d += 0.4) { const p = at(d), x = p[0] + p[2] * (K + 0.34) * s, z = p[1] + p[3] * (K + 0.34) * s, ok = !busy(x, z, 2.4) && Object.keys(NODES).every((v) => Math.hypot(NODES[v][0] - p[0], NODES[v][1] - p[1]) > (Streets.deg[v] > 2 ? 11 : Streets.meet[v] > 2 ? 3 : 0)) && d + 0.4 <= b; if (ok && open === null) open = d; if (!ok && open !== null) { if (d - open > 1.4) hkRailing(k, at, open, d - 0.2, (K + 0.34) * s); open = null; } } }
    for (let i = 1; i < own.length; i++) { const d = (own[i - 1].b + own[i].a) / 2, w = own[i].a - own[i - 1].b; put(d, K + 0.95, s, () => { k.cyl(0, 0.1, 0, 0.05, 0.09, 3.9, 7, HK.steel); k.beam([0, 3.8, 0], [0, 4.05, 0.9], 0.06, HK.steel); k.lit(-2.2, () => k.box(0, 3.96, 1, 0.24, 0.07, 0.5, '#fff0cf')); k.mark(0, 3.8, 1, '#ffd592', 1.05, 3.2); neon(k, 0.34, 2.6, 0, 0.5, 1.3, HK_BOARDS[i % 8], 0, 1.6); k.box(0.34, 1.9, -0.04, 0.56, 1.4, 0.05, HK.dark); }); if (w > 3) { put(d - 1.1, K + 0.85, s, () => HK_THINGS[(i + 1) % 7](k, r)); put(d + 1.1, K + 0.85, s, () => HK_THINGS[(i * 3 + 2) % 7](k, r)); } }
    /* roofs over the pavement where the row of houses has no gap */
    if (e.twin) for (let d = 9 + r() * 6; d < e.len - 14; d += 0.8) { const L = r() < 0.5 ? 7.2 : 4.8; if (![0, 0.25, 0.5, 0.75, 1].every((t) => { const p = at(d + L * t), x = (u) => p[0] + p[2] * u * s, z = (u) => p[1] + p[3] * u * s; return o.house(x(e.front + 0.6), z(e.front + 0.6)) && !busy(x(K + 0.95), z(K + 0.95), 1.2) && !over.some((q) => Math.abs(q - d - L * t) < 1.6); })) continue;
      const a = at(d), b = at(d + L), p = at(d + L / 2); if (Math.abs(a[2] * b[3] - a[3] * b[2]) > 0.05) continue; k.at(p[0] + p[2] * (K + 0.95) * s, 0, p[1] + p[3] * (K + 0.95) * s, Math.atan2(p[2] * s, p[3] * s), () => hkCover(k, L, HK_BOARDS[Math.floor(r() * 8)])); d += L + 6 + r() * 5; }
    /* along the fronts of the houses */
    for (let d = 3; d < e.len - 2; d += 1.9 + r() * 1.7) { const p = at(d); if (!o.house(p[0] + p[2] * s * 6.6, p[1] + p[3] * s * 6.6)) continue; put(d, 5.7, s, (k) => shBeside(k, r, p[0], p[1]), 0.4, more); }
  }
}
/* The town park behind its wall: a wood with a pond, a meadow and walks. It has no shape of its own: its wall runs along the pavements, the airport and the
   edge of the town, wherever these are, and everything in it follows the wall. */
const HK_WOOD = [['#2f6b3f', '#28593a'], ['#3b7a48', '#2f6b3f'], ['#356f4c', '#2a5e3f'], ['#447f43', '#33693c']];
let HK_PARK = null;
function hkParkPlan(x, z) {
  if (HK_PARK) return HK_PARK; const RAYS = 90, port = (TRANSIT[CITY.id] || []).find((t) => t.kind === 'plane');
  const open = (a, b) => onLand(a, b, 1.5) && Streets.nearest(a, b).d > ROAD.walk + 0.55 && !(port && a - port.x < 26.5 && a - port.x > -60 && b > port.z - 11) && Math.abs(a - riverX(b)) > RIVER_HALF + 5;
  let far = Array.from({ length: RAYS }, (_, i) => { const a = i / RAYS * TAU; let q = 3; while (q < 34 && open(x + Math.cos(a) * (q + 0.25), z + Math.sin(a) * (q + 0.25))) q += 0.25; return q; });
  far = far.map((q, i) => Math.min(q, (far[(i + RAYS - 1) % RAYS] + 2 * q + far[(i + 1) % RAYS]) / 4 + 0.2));
  const reach = (a) => { const t = (a / TAU % 1 + 1) % 1 * RAYS, i = Math.floor(t) % RAYS, f = t - Math.floor(t); return far[i] * (1 - f) + far[(i + 1) % RAYS] * f; }, at = (a, f, inset = 0) => { const q = (reach(a) - inset) * f; return [x + Math.cos(a) * q, z + Math.sin(a) * q]; };
  /* the same line in steps of one length, for the wall */
  const P = far.map((_, i) => at(i / RAYS * TAU, 1)), cum = [0]; for (let i = 0; i < RAYS; i++) cum.push(cum[i] + Math.hypot(P[(i + 1) % RAYS][0] - P[i][0], P[(i + 1) % RAYS][1] - P[i][1]));
  const n = Math.round(cum[RAYS] / 1.45), wall = []; let j = 0; for (let i = 0; i < n; i++) { const d = i / n * cum[RAYS]; while (cum[j + 1] < d) j++; const t = (d - cum[j]) / (cum[j + 1] - cum[j]), a = P[j], b = P[(j + 1) % RAYS]; wall.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]); }
  const cells = []; for (let a = -34; a <= 34; a += 1.5) for (let b = -34; b <= 34; b += 1.5) if (Math.hypot(a, b) < reach(Math.atan2(b, a)) + 0.4) cells.push([x + a, z + b]);
  return HK_PARK = { x, z, reach, at, wall, cells, area: far.reduce((s, q) => s + q * q * TAU / RAYS / 2, 0) };
}
function hkPark(k, x, z) {
  const M = hkParkPlan(x, z), { at, wall } = M, N = wall.length, GATES = [-Math.PI / 2, 0.05], gap = GATES.map((g) => at(g, 1)), beside = (p, q, r) => Math.hypot(p[0] - q[0], p[1] - q[1]) < r;
  k.slab(Array.from({ length: 60 }, (_, i) => at(-i / 60 * TAU, 1, 0.1)), 0.02, 0.13, '#76b653', '#4f8a42');
  /* the walks: one round the whole wood, and from each gate through it to the pond */
  const lane = (P, w, c, y) => { for (let i = 0; i < P.length - 1; i++) { const n = (j) => { const a = P[Math.max(0, j - 1)], b = P[Math.min(P.length - 1, j + 1)], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1; return [-(b[1] - a[1]) / l * w, (b[0] - a[0]) / l * w]; }, u = n(i), v = n(i + 1), A = P[i], B = P[i + 1]; k.quad([A[0] - u[0], y, A[1] - u[1]], [A[0] + u[0], y, A[1] + u[1]], [B[0] + v[0], y, B[1] + v[1]], [B[0] - v[0], y, B[1] - v[1]], c); } };
  const ring = Array.from({ length: 49 }, (_, i) => { const a = i / 48 * TAU, m = [-0.5, -0.25, 0, 0.25, 0.5].reduce((s, d) => s + M.reach(a + d), 0) / 5; const q = Math.min(M.reach(a) - 2.6, m * 0.68); return [x + Math.cos(a) * q, z + Math.sin(a) * q]; });
  const ways = [ring, ...GATES.map((g, i) => Array.from({ length: 13 }, (_, j) => { const f = 1 - j / 12, b = Math.sin(f * Math.PI) * (i ? 0.22 : -0.25), p = at(g + b, 1), q = f * M.reach(g + b) + (1 - f) * 4.6; return [x + Math.cos(g + b) * q, z + Math.sin(g + b) * q]; }))];
  for (const w of ways) { lane(w, 0.85, '#9aa0a8', 0.163); lane(w, 0.72, '#c9ccd2', 0.174); } const walk = ways.flat();
  /* the pond: two basins grown into one, a pavilion on its island, stones round the edge */
  const wet = (p, d = 0) => ((p[0] - x) / (3.7 + d)) ** 2 + ((p[1] - z) / (3.1 + d)) ** 2 < 1 || ((p[0] - x + 2.6) / (2.4 + d)) ** 2 + ((p[1] - z - 2.5) / (1.9 + d)) ** 2 < 1;
  pool(k, x, z, 3.7, 3.1, 0, TAU, 0.2, 18, 5); pool(k, x - 2.6, z + 2.5, 2.4, 1.9, 0, TAU, 0.205, 14, 4);
  for (const [cx, cz, rx, rz, n] of [[x, z, 3.9, 3.3, 22], [x - 2.6, z + 2.5, 2.6, 2.1, 15]]) for (let i = 0; i < n; i++) { const a = i / n * TAU, p = [cx + Math.cos(a) * rx, cz + Math.sin(a) * rz]; if (!wet(p, 0.05)) k.ball(p[0], 0.2, p[1], 0.3 + 0.05 * ((i * 7) % 5), ['#8f959d', '#a5abb2', '#7c828b'][i % 3], { detail: 0, sy: 0.7 }); }
  k.at(x - 0.2, 0, z - 0.2, 0.4, () => { k.cyl(0, 0, 0, 1.6, 1.8, 0.45, 8, '#a5abb2'); HK_THEME.pavilion(k); }, 0.8);
  for (let i = 0; i < 7; i++) k.box(x + 1.4 + i * 0.42, 0.42, z - 0.2 + (i % 2) * 0.05, 0.38, 0.08, 0.9, i % 2 ? '#8a5a34' : '#9a6a40'); for (const e of [-0.42, 0.46]) k.box(x + 2.7, 0.82, z - 0.18 + e, 3, 0.07, 0.07, HK.red);
  /* the wall: white, a dark roof of tiles, openings with a lattice */
  const shut = wall.map((p, i) => { const q = wall[(i + 1) % N], m = [(p[0] + q[0]) / 2, (p[1] + q[1]) / 2]; return !gap.some((g) => beside(m, g, 1.75)); });
  wall.forEach((p, i) => {
    if (!shut[i]) return; const q = wall[(i + 1) % N], L = Math.hypot(q[0] - p[0], q[1] - p[1]) + 0.1;
    k.at((p[0] + q[0]) / 2, 0, (p[1] + q[1]) / 2, -Math.atan2(q[1] - p[1], q[0] - p[0]), () => { k.box(0, 0, 0, L, 0.34, 0.42, '#7c828b'); k.box(0, 0.34, 0, L, 1.16, 0.3, '#eceae2'); k.box(0, 1.5, 0, L, 0.12, 0.62, '#4a525c'); k.box(0, 1.62, 0, L, 0.12, 0.34, '#59626d');
      if (i % 4 === 1) { k.box(0, 0.62, 0, 0.72, 0.6, 0.34, '#4a525c'); for (const e of [-0.18, 0, 0.18]) k.box(e, 0.66, 0, 0.05, 0.52, 0.38, '#c9ccd2'); k.box(0, 0.9, 0, 0.6, 0.05, 0.38, '#c9ccd2'); } });
  });
  GATES.forEach((g) => { const a = at(g - 0.06, 1), b = at(g + 0.06, 1), c = at(g, 1); k.at(c[0], 0, c[1], -Math.atan2(b[1] - a[1], b[0] - a[0]), () => {
    for (const e of [-1, 1]) { k.box(e * 1.6, 0, 0, 0.62, 2.7, 0.5, '#eceae2'); k.box(e * 1.6, 0, 0, 0.72, 0.4, 0.6, '#7c828b'); } k.box(0, 2.7, 0, 4.2, 0.3, 0.5, '#eceae2'); k.box(0, 3.0, 0, 4.7, 0.13, 1, '#4a525c'); k.box(0, 3.13, 0, 4.3, 0.14, 0.5, '#59626d');
    for (const e of [-1, 1]) { k.cyl(e * 2.05, 1.95, 0.42, 0.17, 0.17, 0.36, 7, HK.red); k.mark(e * 2.05, 2.1, 0.5, '#ffb05a', 0.8); } }); });
  /* the wood, dense along the wall and open round the pond; bushes at its feet, one clearing with flowers */
  const c0 = at(2.2, 0.55), stand = [], most = Math.round(M.area / 8.5);
  for (let i = 0, n = 0; i < 4000 && n < most; i++) {
    const a = k.rand() * TAU, f = Math.sqrt(0.1 + 0.9 * k.rand()), p = at(a, f, 1.1); if (wet(p, 1.5) || beside(p, c0, 3.4) || walk.some((q) => beside(p, q, 1.35)) || gap.some((q) => beside(p, q, 2.6)) || stand.some((q) => beside(p, q, 1.75))) continue;
    stand.push(p); n++; const c = HK_WOOD[n % 4], s = 0.85 + k.rand() * 0.6; if (n % 9 === 4) bauhinia(k, p[0], p[1], s); else if (n % 11 === 7) k.bamboo(p[0], p[1], s, 0.12); else k.plane(p[0], p[1], s, 0.12, c); if (n % 2) k.bush(p[0] + 0.6, p[1] + 0.35, 0.55, 0.12, c[1]);
  }
  for (let i = 0; i < 26; i++) { const a = k.rand() * TAU, q = 2.9 * Math.sqrt(k.rand()); bloom(k, c0[0] + Math.cos(a) * q, 0.2, c0[1] + Math.sin(a) * q, 0.18, ['#e884c0', '#ffffff', '#ffb01f'][i % 3]); }
  for (let i = 2; i < 48; i += 6) { const p = ring[i], a = i / 48 * TAU, u = [Math.cos(a), Math.sin(a)]; if (gap.some((q) => beside(p, q, 3.4))) continue; if (i % 12 === 2) k.bench(p[0] - u[0] * 1.25, p[1] - u[1] * 1.25, Math.PI / 2 - a, 0.14); else { const l = [p[0] + u[0] * 1.15, p[1] + u[1] * 1.15]; k.cyl(l[0], 0.12, l[1], 0.05, 0.07, 1.5, 6, '#4a525c'); k.lit(-1, () => k.ball(l[0], 1.72, l[1], 0.17, '#fff0c8')); k.mark(l[0], 1.72, l[1], '#ffd98a', 1.1); } }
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
  SHINE(k, 1, () => { for (const [x, z] of [[-2.6, 2.2], [2.6, 2.2], [2.6, -2.2], [-2.6, -2.2]]) k.box(x, 0.47, z, 0.3, 0.12, 0.3, '#7fe9ff'); }); for (const e of [-1, 1]) k.bench(e * 3.6, 1.2, -e * Math.PI / 2, 0.12); k.plane(-3.55, -2.9, 0.75, 0.12); k.plane(3.55, -2.9, 0.68, 0.12); k.mark(0, 1.4, 2.2, '#7fe9ff', 1.3); k.mark(-2, 0.9, -1.5, '#c18bff', 0.9);
}
const HK_SPOTS = [
  { n: 60, w: 6.4, d: 6.4, gap: 7.4, tries: 30000, tall: true, make: (k, r) => hkEstate(k, r) },
  { n: 170, w: 3.5, d: 3.5, gap: 4.1, tries: 60000, tall: true, make: (k, r) => hkPencil(k, r) },
  { n: 2, w: 7.4, d: 6.4, gap: 60, make(k, r) {      /* the temple of the City God between the houses: red walls, black tiles, red doors, coils of incense under the porch, a bronze urn in the yard */
    FLOOR(k, 7.4, 6.4, 0.1, '#b4b0a6'); const W = '#b8473a', J = '#c9a24a', D = '#c9a24a';
    for (const [x, w, h] of [[0, 3.1, 2.5], [-2.55, 1.9, 1.95], [2.55, 1.9, 1.95]]) {
      k.box(x, 0.08, -1.5, w + 0.2, 0.34, 3, '#c9c6bd'); k.box(x, 0.42, -1.65, w, h, 2.5, W); for (let j = 1; j < 5; j++) k.box(x, 0.42 + h * j / 5, -0.395, w, 0.025, 0.01, '#7f8886');
      k.box(x, 0.42 + h, -1.5, w + 0.15, 0.16, 2.9, '#e9e2d0'); k.jroof(x, 0.56 + h, -1.5, w + 0.9, 3.7, x ? 0.85 : 1.15, '#454a52', { trim: J, ridge: w * 0.85, under: '#a8382c', up: 0.35, tip: C.gold });
    }
    const y = 4.45; for (const e of [-1, 1]) { k.beam([e * 0.25, y, -1.5], [e * 0.95, y + 0.32, -1.5], 0.14, D); k.beam([e * 0.95, y + 0.32, -1.5], [e * 1.2, y + 0.7, -1.5], 0.1, D); } k.ball(0, y + 0.18, -1.5, 0.17, '#ff5a3a', { detail: 0 });      // two dragons and the pearl on the ridge
    for (const e of [-1, 1]) { k.cyl(e * 1.15, 0.42, 0.1, 0.11, 0.13, 2.4, 7, HK.red); k.box(e * 0.36, 0.42, -0.37, 0.66, 1.65, 0.06, '#c8322a'); k.box(e * 0.36, 1.2, -0.33, 0.12, 0.12, 0.03, C.gold); } k.box(0, 2.35, -0.3, 1.9, 0.42, 0.08, '#2a2a30'); neon(k, 0, 2.56, -0.24, 1.6, 0.32, '#ffb01f', 0, 1.1);
    for (const e of [-1, 1]) k.lit(-0.2, () => { k.cyl(e * 2.55, 1.35, -0.4, 0.42, 0.42, 0.03, 10, '#ffcf8a', { rx: Math.PI / 2 }); }); for (let i = 0; i < 3; i++) k.box(0, 0.08 + i * 0.12, 0.95 - i * 0.26, 2.2, 0.12, 0.3, '#dcd9d0');
    for (const x of [-0.62, 0, 0.62]) for (let j = 0; j < 4; j++) k.torus(x, 2.5 - j * 0.13, 0.35, 0.07 + j * 0.075, 0.022, 9, j % 2 ? '#e8b85a' : '#d9a03a');      // the coils burn for days
    k.cyl(0, 0.08, 1.9, 0.42, 0.5, 0.16, 8, '#c9c6bd'); k.cyl(0, 0.24, 1.9, 0.42, 0.28, 0.46, 9, HK.bronze); k.torus(0, 0.7, 1.9, 0.42, 0.05, 10, HK.bronzeL); for (let i = 0; i < 6; i++) { const a = i * 1.05, x = Math.cos(a) * 0.2, z = 1.9 + Math.sin(a) * 0.2; k.beam([x, 0.66, z], [x * 1.3, 1.15, z], 0.025, HK.red); k.lit(0.8, () => k.box(x * 1.3, 1.15, z, 0.05, 0.05, 0.05, '#ff8a3a')); }
    for (const e of [-1, 1]) { k.lantern(e * 1.75, 2.15, 0.2, 0.2); k.at(e * 1.7, 0.08, 1.35, 0, () => { k.box(0, 0, 0, 0.42, 0.36, 0.5, '#c9c6bd'); k.ball(0, 0.6, 0, 0.22, '#b9b5aa', { detail: 0 }); k.ball(0, 0.88, 0.12, 0.17, '#b9b5aa', { detail: 0 }); }); k.box(e * 3.3, 0.08, 2.2, 0.3, 0.5, 1.7, '#8f9996'); k.box(e * 3.3, 0.58, 2.2, 0.42, 0.12, 1.8, '#4f8f72'); }
    k.bamboo(-3, 0.75, 0.55, 0.1); bauhinia(k, 3, 0.8, 0.5, 0.1); k.mark(0, 2.1, 0.8, '#ff9a4a', 1.1); k.mark(0, 1.1, 2.1, '#ff7a3a', 0.6);
  } },
  { n: 3, w: 9.4, d: 3, gap: 44, make(k, r) {      /* an escalator up through a tube of glass onto a landing, a bar under it */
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
  SPOT.tree(20, 9, '#8d929c', (k, r) => { const q = r(); q < 0.4 ? bauhinia(k, 0, 0, 0.85, 0.3) : q < 0.75 ? k.plane(0, 0, 0.8, 0.3) : k.bamboo(0, 0, 0.75, 0.3); }, ['#e884c0', '#ffffff', '#ffb01f']),
  SPOT.bed(10, 12, '#8d929c', ['#e884c0', '#ffffff', '#ff7a4a'], (k, r) => { k.bench(0, 0, 0, 0.05); planter(k, 0, -0.6, 2.4, 0.5, 0.05); })
];
const HK_BLOCKS = { dense: true, lane: hkLane, road: hkRoad, squares: 2, first: [...SH_YARD, [6, 7.8, 6.2, 30, hkCarRack, (x, z) => x < -64 || x > 88 || Math.abs(z) > 56], [1, 8, 7.5, 6, (k) => hkDolphins(k), (x, z) => Math.abs(z) < 57 && x < 87 && x > -66 && !Streets.walks.some((e) => e.foot < 4 && e.pts.some((p) => Math.hypot(p[0] - x, p[1] - z) < e.foot + 3.9))]],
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
const hkCar = (k, x, y, z, ry, c) => k.at(x, y, z, ry, () => { for (const e of [-0.62, 0.62]) k.box(0, 0, e, 0.98, 0.3, 0.38, '#1b1f27'); k.box(0, 0.14, 0, 1.02, 0.34, 2.04, c, { taper: 0.94 }); k.box(0, 0.48, -0.1, 0.9, 0.3, 1.24, '#26343f', { taper: 0.8 }); k.box(0, 0.77, -0.1, 0.72, 0.05, 0.96, c); for (const e of [-0.34, 0.34]) { k.box(e, 0.3, 0.99, 0.2, 0.1, 0.06, '#f4f1e2'); k.box(e, 0.32, -0.99, 0.2, 0.09, 0.06, '#c2352e'); } });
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
  const roofY = auto ? y0 + 9.75 : top, turns = Math.max(1, Math.round((roofY - y0) / fh)), cx = -5.35, cz = mz, N = 18, r0 = 0.72, r1 = 2.5, wall = 0.13, pitch = Math.atan(fh / (TAU * 1.5)), y = (q) => y0 + (roofY - y0) * q / (turns * N), P = (q, r, u) => { const a = q / N * TAU; return [cx + Math.cos(a) * r, y(q) + u, cz - Math.sin(a) * r]; };
  k.box(-4.5, y0 - 0.36, mz, 7, 0.26, d, D); k.box(-4.5, y0 - 0.1, mz, 7, 0.1, d, '#8f97a3'); k.cyl(cx, 0.6, cz - 0.9, 0.24, 0.24, 1.6, 8, D); k.cyl(cx, y0, cz, 0.62, 0.62, roofY - y0 + (auto ? 1.2 : 0.8), 10, C);
  for (let q = 0; q < turns * N; q++) { const e = q + 1, quad = (a, b, c, d, col) => k.raw([...a, ...b, ...c, ...a, ...c, ...d], col); quad(P(q, r1, 0), P(e, r1, 0), P(e, r0, 0), P(q, r0, 0), '#7f8792'); quad(P(q, r0, -0.12), P(e, r0, -0.12), P(e, r1, -0.12), P(q, r1, -0.12), D); quad(P(q, r1, -0.14), P(e, r1, -0.14), P(e, r1, 0.4), P(q, r1, 0.4), q % 2 ? C : '#d3d8df'); quad(P(e, r1 - wall, 0), P(q, r1 - wall, 0), P(q, r1 - wall, 0.4), P(e, r1 - wall, 0.4), D); quad(P(q, r1, 0.4), P(e, r1, 0.4), P(e, r1 - wall, 0.4), P(q, r1 - wall, 0.4), '#dde2e8');      /* a wall as thick as one is: a sheet stood in its own shadow, in patches */ SHINE(k, 1.5, () => quad(P(q, r1 + 0.02, 0.24), P(e, r1 + 0.02, 0.24), P(e, r1 + 0.02, 0.34), P(q, r1 + 0.02, 0.34), G)); if (q % 29 === 14) k.at(...P(q + 0.5, 1.5, 0.03), (q + 0.5) / N * TAU, () => parkedCar(k, 0, 0, 0, paint()), 1, -pitch);      /* along the bend and as steep as it, clear of the parapet */ }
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
    /* its back: fins and floors in relief, a band of light that climbs from field to field, and the P one sees from the next street */
    const back = z - b / 2 - 0.06; for (let f = 1; f < fl; f++) k.box((x0 + x1) / 2, yb + f * ch - 0.05, back - 0.04, x1 - x0, 0.1, 0.08, '#4a566c'); for (let i = 1; i < 8; i++) k.box(x0 + (x1 - x0) * i / 8, yb, back - 0.07, 0.09, yt - yb, 0.14, '#8d98a8');
    for (let i = 0; i < 8; i++) { const f = Math.min(fl - 1, i), x = x0 + (x1 - x0) * (i + 0.5) / 8; if (i < 7) k.lit(-0.62, () => k.box(x, yb + f * ch + 0.12, back - 0.02, (x1 - x0) / 8 - 0.2, ch - 0.24, 0.05, blend('#1f6fd8', '#c83aa0', f / (fl - 1)))); if (i > 0 && i < 6) for (let g = f + 2; g < fl; g += 3) k.box(x, yb + g * ch + 0.16, back - 0.02, (x1 - x0) / 8 - 0.3, ch - 0.32, 0.05, '#3c4a63'); }
    k.at(x0 + 1.32, yt - 1.5, back - 0.16, Math.PI, () => signP(k, 0, 0, 0, 0.95));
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
/* Shanghai: warm and moist by day, evenings in orange and violet, nights that glow from below. Same columns as SKY in night.js. */
const HK_LIGHT = (() => { const N = ['#8fb0ff', 0.4, '#4a6ccc', '#3f2c6e', 0.86, '#0f1a3c', 1, 1], D = ['#fff1d6', 3.0, '#c6dcff', '#cfc4b8', 1.7, '#ffffff', 0, 0]; return { sun: [-0.6, 0.92, 0.6], sky: [
  [0, ...N], [4.7, ...N], [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5], [7.4, '#ffdcb4', 2.6, '#d2dfff', '#d4b8a6', 1.56, '#ffeade', 0.4, 0], [9.2, ...D], [16, ...D],
  [17.6, '#ffc78c', 3.2, '#d2c8f2', '#e2ae96', 1.5, '#ffd8c0', 0.45, 0], [18.6, '#ffb284', 3.0, '#c6b6ec', '#d89c9c', 1.4, '#f6c4c2', 0.55, 0.12], [19.5, '#ff7088', 1.3, '#9f8cec', '#84529a', 1.16, '#b878c4', 0.88, 0.62], [20.6, ...N], [24, ...N]] }; })();

/* The round footbridge of Lujiazui: deck 3.7 m over the lanes, pillars on the pavement where no street comes in, panes along both sides */
/* Three flights of stairs lead up to the ring, along its outside: [segment they join, which way round they go down]. scripts/people.gd walks over them, see D.extras.ring */
const RING = { r: 9.9, wide: 0.8, y: 3.7, n: 48, ups: [[7, -1], [21, 1], [35, 1]], at: 12, half: 0.55, steps: 14, run: 0.36 };
const ringUp = ([i, dir]) => { const a = (i + 0.5) / RING.n * TAU, top = a + dir * TAU / RING.n / 2, down = RING.steps * RING.run / RING.at; return { a, dir, top, foot: top + dir * down, at: (t) => top + dir * down * t }; };
const ringStands = () => RING.ups.flatMap((q) => { const u = ringUp(q), out = []; for (let t = -0.16; t <= 0.95; t += 0.08) { const a = u.at(t); out.push([PIAZZA.x + Math.cos(a) * RING.at, PIAZZA.z + Math.sin(a) * RING.at, 0.75]); } return out; });
/* the way up, from the pavement to the middle of the deck: x, y, z */
const ringWays = () => RING.ups.map((q) => { const u = ringUp(q), P = (r, a, y) => [PIAZZA.x + Math.cos(a) * r, y, PIAZZA.z + Math.sin(a) * r], out = [P(RING.at, u.at(1.16), 0.12)]; for (let t = 1; t > -0.01; t -= 0.25) out.push(P(RING.at, u.at(t), 0.12 + (RING.y - 0.12) * (1 - t))); out.push(P(RING.at, u.a, RING.y), P(RING.r, u.a, RING.y)); return out; });
function shRing(k) {
  const R = RING.r, W = RING.wide, Y = RING.y, N = RING.n, P = (r, a) => [Math.cos(a) * r, Math.sin(a) * r], ways = [...Streets.edges.filter((e) => e.ring !== 'piazza' && !e.outer), ...Streets.walks], open = (a, d) => { const [x, z] = P(R, a); return ways.every((e) => e.pts.every((p) => Math.hypot(p[0] - PIAZZA.x - x, p[1] - PIAZZA.z - z) > d)); };
  const quad = (a, b, c, d, color) => k.raw([...a, ...b, ...c, ...a, ...c, ...d], color);
  for (let i = 0; i < N; i++) {
    const a = i / N * TAU, b = (i + 1) / N * TAU, at = (r, y, q) => { const [x, z] = P(r, q); return [x, y, z]; }; quad(at(R - W, Y, a), at(R - W, Y, b), at(R + W, Y, b), at(R + W, Y, a), i % 2 ? '#b9b2a6' : '#c4bdb0'); quad(at(R - W, Y - 0.34, b), at(R - W, Y - 0.34, a), at(R + W, Y - 0.34, a), at(R + W, Y - 0.34, b), '#8d94a0');
    const door = RING.ups.some(([j]) => j === i); for (const s of [-1, 1]) { const r = R + s * W, f = (y0, y1, o, c, g) => { const q = [at(r + s * o, y0, a), at(r + s * o, y0, b), at(r + s * o, y1, b), at(r + s * o, y1, a)]; if (s > 0) q.reverse(); const go = () => quad(...q, c); g ? SHINE(k, g, go) : go(); }; f(Y - 0.34, Y + 0.1, 0, '#e9edf1'); f(Y - 0.2, Y - 0.1, 0.02, s > 0 ? '#19e3ff' : '#ff7ab8', 1.4); if (door && s > 0) continue;
      const u = at(r - s * 0.05, Y + 0.72, a), v = at(r - s * 0.05, Y + 0.72, b); k.beam(u, v, 0.07, '#eef2f5'); if (i % 2 === 0) k.beam([u[0], Y, u[2]], u, 0.05, HK.steel); for (const o of [0, 1]) { const q = [at(r - s * 0.05, Y + 0.12, a), at(r - s * 0.05, Y + 0.12, b), at(r - s * 0.05, Y + 0.6, b), at(r - s * 0.05, Y + 0.6, a)]; if (o) q.reverse(); quad(...q, '#a9d3e2'); } }
  }
  for (const q of RING.ups) {
    const u = ringUp(q), H = RING.half, A = RING.at, n = RING.steps, P3 = (r, a, y) => { const [x, z] = P(r, a); return [x, y, z]; }, both = (a, b, c, d, color) => { quad(a, b, c, d, color); quad(d, c, b, a, color); };
    /* the landing in front of the ring */
    const l0 = u.a - TAU / N / 2, l1 = u.a + TAU / N / 2, I = R + W, O = A + H; quad(P3(I, l0, Y), P3(I, l1, Y), P3(O, l1, Y), P3(O, l0, Y), '#c4bdb0'); quad(P3(I, l1, Y - 0.3), P3(I, l0, Y - 0.3), P3(O, l0, Y - 0.3), P3(O, l1, Y - 0.3), '#8d94a0');
    for (const [a, b] of [[P(I, l0), P(O, l0)], [P(O, l0), P(O, l1)], [P(O, l1), P(I, l1)]]) both([a[0], Y - 0.3, a[1]], [b[0], Y - 0.3, b[1]], [b[0], Y + 0.06, b[1]], [a[0], Y + 0.06, a[1]], '#e9edf1');
    /* steps, each one a closed box between two stringers with a line of light */
    const g = (t) => Y - (Y - 0.1) * t;
    for (let i = 0; i < n; i++) { const a = u.at(i / n), b = u.at((i + 1) / n), y = g((i + 1) / n), up = g(i / n), f = (r, q, h) => P3(r, q, h), top = [f(A - H, a, y), f(A - H, b, y), f(A + H, b, y), f(A + H, a, y)]; if (u.dir < 0) top.reverse(); quad(...top, i % 2 ? '#b9b2a6' : '#c9c2b5'); both(f(A - H, a, y), f(A + H, a, y), f(A + H, a, up), f(A - H, a, up), '#9a948a'); }
    for (const s of [-1, 1]) { const r = A + s * (H + 0.03); for (let i = 0; i < n; i += 2) { const a = u.at(i / n), b = u.at((i + 2) / n), ya = g(i / n), yb = g((i + 2) / n), low = (y) => Math.max(0.05, y - 0.42); both(P3(r, a, low(ya)), P3(r, b, low(yb)), P3(r, b, yb + 0.1), P3(r, a, ya + 0.1), '#e9edf1'); SHINE(k, 1.4, () => k.beam(P3(r + s * 0.03, a, ya - 0.05), P3(r + s * 0.03, b, yb - 0.05), 0.05, s > 0 ? '#19e3ff' : '#ff7ab8')); both(P3(r, a, ya + 0.12), P3(r, b, yb + 0.12), P3(r, b, yb + 0.6), P3(r, a, ya + 0.6), '#a9d3e2'); k.beam(P3(r, a, ya + 0.74), P3(r, b, yb + 0.74), 0.07, '#eef2f5'); k.beam(P3(r, a, ya), P3(r, a, ya + 0.74), 0.05, HK.steel); } const e = P3(r, u.foot, 0.1); k.beam(e, [e[0], 0.86, e[2]], 0.09, HK.steelD); }
    /* rails round the landing, open towards the ring and the steps */
    const far = u.dir > 0 ? l0 : l1; for (const [a, b] of [[P(I, far), P(O, far)], [P(O, l0), P(O, l1)]]) { both([a[0], Y + 0.12, a[1]], [b[0], Y + 0.12, b[1]], [b[0], Y + 0.6, b[1]], [a[0], Y + 0.6, a[1]], '#a9d3e2'); k.beam([a[0], Y + 0.74, a[1]], [b[0], Y + 0.74, b[1]], 0.07, '#eef2f5'); k.beam([b[0], Y, b[1]], [b[0], Y + 0.74, b[1]], 0.05, HK.steel); }
    for (const a of [u.a - 0.03 * u.dir]) { const [x, z] = P(A + 0.1, a); k.cyl(x, 0.1, z, 0.14, 0.18, Y - 0.4, 8, '#dfe4e9'); } const [mx, mz] = P(A, u.at(0.5)); k.cyl(mx, 0.1, mz, 0.1, 0.13, Y / 2 - 0.4, 8, '#dfe4e9');
    const [sx, sz] = P(A + H + 0.25, u.at(0.98)); k.at(sx, 0.1, sz, Math.PI / 2 - u.foot, () => { k.cyl(0, 0, 0, 0.05, 0.05, 1.7, 6, HK.steelD); k.box(0, 1.6, 0, 0.62, 0.42, 0.06, '#1f5fd8'); SHINE(k, 1.2, () => { for (const e of [-1, 1]) for (let i = 0; i < 3; i++) k.box(-0.18 + i * 0.13, 1.67 + i * 0.09, e * 0.035, 0.13, 0.06, 0.01, '#ffffff'); }); });
  }
  let last = -9; for (let i = 0; i < 72; i++) { const a = i / 72 * TAU; if (a - last < 0.6 || a > TAU - 0.5 || !open(a, 5)) continue; last = a; const [x, z] = P(R, a); k.cyl(x, 0.1, z, 0.13, 0.17, Y - 0.44, 8, '#dfe4e9'); k.beam([x, Y - 0.9, z], [...P(R - W * 0.8, a)].flatMap((v, j) => j ? [Y - 0.34, v] : [v]), 0.1, '#dfe4e9'); k.beam([x, Y - 0.9, z], [...P(R + W * 0.8, a)].flatMap((v, j) => j ? [Y - 0.34, v] : [v]), 0.1, '#dfe4e9'); }
}
/* ---------- the skyscraper the expressway goes through, and the pylons that carry it over the river ---------- */
const GATE = { at: [83, 9], half: 3.35, north: 3.1, south: 4, deep: 8.4, y: 10.4, h: 36 };
const deckBy = (e, [x, z]) => { let best = [1e9, 0]; e.pts.forEach((p, i) => { const l = Math.hypot(p[0] - x, p[1] - z); if (l < best[0]) best = [l, i / (e.pts.length - 1) * e.len]; }); return best[1]; };
const gateStands = () => Streets.decks.flatMap((e) => { const p = deckPoint(e, deckBy(e, GATE.at)), out = []; for (const [s, w] of [[-1, GATE.north], [1, GATE.south]]) for (const u of [-0.32, 0, 0.32]) out.push([p[0] + p[2] * s * (GATE.half + w / 2) + p[3] * u * GATE.deep, p[1] + p[3] * s * (GATE.half + w / 2) - p[2] * u * GATE.deep, 1.9]); return out; });
function shGate(k, e) {
  const d = deckBy(e, GATE.at), p = deckPoint(e, d), { half, north, south, deep, y: Y, h } = GATE, N = -half - north, S = half + south, mid = (N + S) / 2, wide = S - N, T = Y + floors(h - Y), C = '#1f3f5c', glow = ['#19e3ff', '#ff2f8e'];
  /* x = across the road, to the right of who drives from west to east */
  k.at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), () => {
    const box = (x0, x1, z0, z1) => [[x0, z1], [x1, z1], [x1, z0], [x0, z0]], D = deep / 2;
    for (const [a, b, c] of [[N, -half, 0], [half, S, 1]]) {
      const m = (a + b) / 2, w = b - a; k.box(m, 0.1, 0, w + 0.1, 0.5, deep + 0.1, '#3a4252'); k.at(m, 0, 0, 0, () => { for (const s of [1, -1]) k.at(0, 0, s * D, s > 0 ? 0 : Math.PI, () => { SHINE(k, 1.1, () => k.box(0, 0.6, 0.02, w - 0.6, 1.5, 0.05, '#bfe9ff')); k.box(0, 2.2, 0.35, w - 0.2, 0.12, 0.8, HK.dark); tube(k, 0, 2.14, 0.72, w - 0.3, 0.06, 0.05, glow[c]); }); });
      walls(k, PANE.tower, [[2.3, box(a, b, -D, D)], [Y, box(a, b, -D, D)]], C);
    }
    /* the ceiling of the passage: dark, with ribs of light over the lanes */
    k.box(0, Y - 0.25, 0, half * 2, 0.25, deep, '#2b3140'); for (let i = 0; i < 4; i++) tube(k, 0, Y - 0.32, -D + 1 + i * (deep - 2) / 3, half * 2 - 0.5, 0.07, 0.16, i % 2 ? '#ffffff' : glow[0]);
    /* a frame of light round the mouth on either side, so that one sees from afar where the road goes in */
    for (const s of [1, -1]) { for (const x of [-1, 1]) { tube(k, x * half, 0.6, s * (D + 0.05), 0.16, Y - 0.6, 0.08, glow[0], 1.6); tube(k, x * (half + 0.3), 0.6, s * (D + 0.05), 0.07, Y - 0.3, 0.06, glow[1]); } tube(k, 0, Y - 0.02, s * (D + 0.05), half * 2 + 0.16, 0.16, 0.08, glow[0], 1.6); tube(k, 0, Y + 0.32, s * (D + 0.05), half * 2 + 0.66, 0.07, 0.06, glow[1]); k.mark(0, Y - 0.8, s * (D + 0.4), glow[0], 1.1, 3.4); }
    /* the house above: the glass draws in twice, terraces with trees on the shoulders */
    const a = Y + floors((T - Y) * 0.42), b = Y + floors((T - Y) * 0.78), R = (q, z) => box(N + q, S - q, -D + z, D - z);
    walls(k, PANE.tower, [[Y, R(0, 0)], [a, R(0, 0)]], C); walls(k, PANE.tower, [[a, R(1.3, 0.8)], [b, R(1.3, 0.8)]], '#24506e'); walls(k, PANE.tower, [[b, R(2.6, 1.6)], [T, R(3, 1.9)]], '#2a6079');
    for (const [y, q, z] of [[a, 0, 0], [b, 1.3, 0.8], [T, 3, 1.9]]) { cap(k, R(q, z), y, '#6f7888'); band(k, R(q, z), y - 0.12, 0.12, y === b ? glow[1] : glow[0], 1.4); }
    k.wave(0.02, () => { for (const [y, q, z] of [[a, 0.65, 0.4], [b, 1.95, 1.2]]) for (const x of [N + q, S - q]) for (const u of [-0.6, 0, 0.6]) k.ball(x, y + 0.42, u * (D - z), 0.46, HK_WOOD[Math.abs(Math.round(u * 2 + y)) % 4], { detail: 0 }); });
    for (const x of [N, S]) for (const z of [-D, D]) tube(k, x, Y, z, 0.1, a - Y, 0.1, glow[x > 0 ? 1 : 0]);
    k.box(mid, T, 0, wide - 7.6, 0.9, 2.2, '#8b95a5'); mast(k, mid + 0.8, T + 0.9, 0, 4.2); k.box(mid - 0.9, T + 0.9, 0.3, 0.9, 0.5, 0.9, HK.steelD);
    /* the name over the road, on both sides */
    for (const s of [1, -1]) k.at(0, 0, 0, s > 0 ? 0 : Math.PI, () => { k.box(0, Y + 0.75, D + 0.08, 4.6, 1.25, 0.14, '#10151f'); neon(k, 0, Y + 1.38, D + 0.17, 4.3, 1.05, glow[1]); });
  });
}
/* Over the river the road hangs from two pylons that stand in the water at the walls, cables like the strings of a harp, light along each */
function shPylons(k, e) {
  let last = false; const banks = []; for (let d = 0; d < e.len; d += 0.4) { const p = deckPoint(e, d), wet = Math.abs(p[0] - riverX(p[1])) < RIVER_HALF - 1.3; if (wet !== last) banks.push(d); last = wet; }
  if (banks.length !== 2) return; const W = DECK.half + 0.42, half = (banks[1] - banks[0]) / 2;
  banks.forEach((d, n) => { const p = deckPoint(e, d), h = deckAt(e, d), top = h + 11.5; k.at(p[0], 0, p[1], Math.atan2(-p[3], p[2]), () => {
    for (const s of [1, -1]) { k.box(s * (W + 0.5), WATER_Y - 0.6, 0, 1.5, 1.5, 1.9, '#9aa1ad'); k.beam([s * (W + 0.5), WATER_Y + 0.6, 0], [s * (W + 0.12), h - 0.7, 0], 0.62, '#dfe5eb'); k.beam([s * (W + 0.12), h - 0.8, 0], [s * 0.34, top, 0], 0.5, '#eef2f6'); SHINE(k, 1.5, () => k.beam([s * (W + 0.4), h, 0], [s * 0.62, top - 0.3, 0], 0.07, '#19e3ff')); }
    k.box(0, h - 1.15, 0, W * 2 + 0.5, 0.45, 0.7, '#cfd6de'); k.box(0, h + 7.2, 0, 2.3, 0.3, 0.4, '#dfe5eb'); mast(k, 0, top - 0.1, 0, 1.5);
  });
    const up = (y, s) => { const f = (y - h) / 11.5; return [p[0] + p[2] * s * (W * (1 - f) + 0.34 * f), y, p[1] + p[3] * s * (W * (1 - f) + 0.34 * f)]; };
    for (const s of [1, -1]) for (const f of [1, -1]) for (let i = 1; i <= 5; i++) { const to = d + f * i * half / 5.4, q = deckPoint(e, to), end = [q[0] + q[2] * s * (DECK.half + 0.02), deckAt(e, to) + 0.36, q[1] + q[3] * s * (DECK.half + 0.02)]; ray(k, up(h + 5.4 + i * 1.1, s), end, 0.045, n ? '#ff7ab8' : '#8fefff', 1.1); }
  });
}
const HK_THEME = {
  stands: () => [...ringStands(), ...gateStands()], climbs: ringWays, through: { at: [[...GATE.at, 7]], build(k, e) { shGate(k, e); shPylons(k, e); } },
  carPark: HK_CAR_PARK, blocks: HK_BLOCKS,
  metro: { way: ['cw', 'tn', 'garden', 'jordan', 'kw', 'ke', 'ks', 'nr', 'hung', 'cl', 'cs', 'qm', 'stars', 'hs', 'hc', 'hl', 'hw', 'hn', 'qn', 'bW1'],
    stops: [{ at: ['bW1', 'cw'], name: 'Lujiazui' }, { at: ['garden', 'jordan'], name: 'Yu Garden' }, { at: ['kw', 'ke'], name: "Jing'an Temple" }, { at: ['ke', 'ks'], name: 'Hongqiao' }, { at: ['hung', 'nr'], name: 'The Bund' }, { at: ['cs', 'qm'], side: -1, name: 'Pudong South Road' }, { at: ['stars', 'hs'], t: 0.2, name: 'Astronomy Museum' }, { at: ['hc', 'hl'], name: 'Castle of Dreams' }, { at: ['hn', 'qn'], name: 'Pudong Avenue' }] }, deck: { tar: '#6f737c', side: '#b4b9c1' },
  alley(k) { k.cyl(0, 0.05, 0, 0.08, 0.14, 1.6, 6, '#6d5647'); k.wave(0.03, () => { k.ball(0, 2.2, 0, 0.95, '#5fae55', { sy: 0.85 }); k.ball(0.5, 2, 0.25, 0.55, '#e884c0', { detail: 0 }); k.ball(-0.4, 2.65, -0.15, 0.55, '#79c25f', { detail: 0 }); k.ball(-0.45, 1.95, 0.35, 0.42, '#d85fa8', { detail: 0 }); }); },
  roadGlow: ['#ff8f4a', 0.62, 4.6], calm: { trim: '#c6cad1', square: '#a0a4ac' }, spots: HK_SPOTS, water: ['#2a7f9c', '#3593ac', '#48a8bd', '#9fdcea', '#e6f8fc'],
  grass: '#7dbb58', blobs: ['#8fca66', '#6cab4c'], pave: '#a9adb5', stones: ['#c3c7ce', '#969aa3', '#b4b8bf'], walk: '#b9bdc4', slabs: ['#a7abb3', '#d2d5da'], kerb: '#8d929b', tar: '#74777f', setts: ['#6f727c', '#878a94'], bank: '#8f959f', wall: '#a9afb9', flowers: ['#e884c0', '#ffb01f', '#ffffff', '#ff5f6a'],
  floors: (R, town) => R() < (town ? 0.6 : 0.3) ? 4 : 3, houseMax: 110,
  house: (...a) => hkHouse(...a),
  /* the way into town: a gate of steel in the shape of an old one, its roofs drawn in light */
  gate(k) { for (const e of [-1, 1]) { k.box(e * 5.4, 0, 0, 0.7, 6.4, 0.7, '#3a4152'); k.box(e * 5.4, 0, 0, 1.2, 0.7, 1.2, '#9aa0a8'); for (const z of [-0.37, 0.37]) tube(k, e * 5.4, 0.9, z, 0.14, 5.3, 0.04, '#ff2f8e', 1.4); } for (const [y, w, c] of [[5.6, 12.6, '#ff2f8e'], [7, 8.6, '#19e3ff']]) { k.box(0, y, 0, w - 1.6, 0.5, 0.5, '#3a4152'); for (const e of [-1, 1]) for (const z of [-0.34, 0.34]) { ray(k, [0, y + 1, z], [e * w * 0.38, y + 0.72, z], 0.1, c, 1.5); ray(k, [e * w * 0.38, y + 0.72, z], [e * w * 0.54, y + 1.05, z], 0.1, c, 1.5); } k.box(0, y + 0.5, 0, w - 2.4, 0.3, 0.7, '#4a5264'); } for (const e of [-1, 1]) k.box(e * 2.6, 6, 0, 0.4, 1.1, 0.4, '#3a4152'); for (const f of [0, Math.PI]) k.at(0, 0, 0, f, () => neon(k, 0, 5.86, 0.3, 4.6, 0.62, '#ffb01f')); },
  rail(k, d, len) { k.rail(-len / 2, d * 3.2, len / 2, d * 3.2, 0.06, 0.55, HK.steel, { gap: 1.1, post: 0.08, cap: 0.09, capW: 0.14 }); tube(k, 0, 0.1, d * 3.36, len, 0.08, 0.05, d > 0 ? '#19e3ff' : '#ff2f8e', 1.4); },
  /* cables from two masts, as over the entrance to the harbour */
  bridge(k, n, len) {
    if (!n) {      /* the Garden Bridge of 1907: two humps of riveted steel, strings of lamps along them */
      const G = '#8b949e', half = len / 2 - 1.3, m = 8, top = (j) => 0.5 + 3.5 * Math.sin(Math.PI * (0.12 + 0.76 * j / m)) ** 0.8;
      for (const e of [-1, 1]) { for (const d of [-1, 1]) { const z = d * 3.62, X = (j) => e * half / 2 - half / 2 + 0.2 + (half - 0.4) * j / m; k.box(e * half / 2, 0.1, z, half, 0.3, 0.26, G); for (let j = 0; j < m; j++) { k.beam([X(j), top(j), z], [X(j + 1), top(j + 1), z], 0.24, G); k.beam([X(j), 0.3, z], [X(j + 1), j % 2 ? 0.3 : top(j + 1), z].map((v, i) => i === 1 && j % 2 ? 0.3 : v), 0.1, shadeHex(G, 0.86)); if (j % 2) k.beam([X(j), top(j), z], [X(j + 1), 0.3, z], 0.1, shadeHex(G, 0.86)); const c = j % 2 ? '#ffd58a' : '#ff8fae'; SHINE(k, 1.3, () => k.beam([X(j), top(j) + 0.15, z], [X(j + 1), top(j + 1) + 0.15, z], 0.07, c)); }
        for (let j = 0; j <= m; j++) k.beam([X(j), 0.2, z], [X(j), top(j), z], 0.14, G); if (d > 0) for (const j of [3, 4, 5]) k.beam([X(j), top(j), z], [X(j), top(j), -z], 0.16, G); } k.mark(e * half / 2, 2.2, 0, '#ffcf8a', 1); }
      for (const d of [-1, 1]) k.box(0, -2.4, d * 3.62, 1, 2.6, 0.9, '#a49a88'); return;
    } for (const e of [-1, 1]) { const x = e * len * 0.25; for (const d of [-1, 1]) { k.box(x, -1.4, d * 3.62, 0.62, 11, 0.5, '#dfe5eb', { taper: 0.6 }); for (let i = 1; i <= 4; i++) for (const f of [-1, 1]) { const to = x + f * i * len * 0.056; k.beam([x, 9.4 - i * 0.5, d * 3.58], [to, 0.4, d * 3.32], 0.05, '#eef3f7'); } tube(k, x, 0.8, d * 3.9, 0.12, 7.6, 0.05, '#cfeeff', 1.1); SHINE(k, 2.3, () => k.ball(x, 9.75, d * 3.62, 0.13, '#ff3b30', { detail: 0 })); } k.box(x, 7.4, 0, 0.4, 0.36, 7.2, '#dfe5eb'); } },
  /* three pearls in a fountain, and round the whole roundabout the bridge for those who walk: a ring of glass and light over the lanes, with arms into the houses */
  centre(k) {
    for (const [x, z, r, h] of [[0, -0.15, 0.95, 1.5], [0.95, 0.55, 0.55, 0.7], [-0.9, 0.6, 0.62, 0.95]]) { k.cyl(x, 0.5, z, 0.09, 0.2, h, 7, HK.steel); facetBall(k, x, 0.5 + h + r * 0.85, z, r, SH.pink, 0.5, 12, 6); k.torus(x, 0.5 + h + r * 0.85, z, r + 0.05, 0.05, 16, '#eef2f6'); } band(k, ngon(16, 1.5), 0.56, 0.12, '#ff7ab8', 1.5, 0.02); k.mark(0, 2.4, 0, '#ff9acb', 1.4);
    shRing(k);
  },
  pavilion(k) { for (let i = 0; i < 6; i++) { const a = i / 6 * TAU; k.cyl(Math.sin(a) * 1.35, 0.45, Math.cos(a) * 1.35, 0.1, 0.12, 1.9, 7, HK.red); } k.cyl(0, 2.35, 0, 1.6, 2.1, 0.35, 6, HK.jade); k.cyl(0, 2.7, 0, 0.3, 1.7, 0.7, 6, '#38b08c'); k.cyl(0, 3.4, 0, 0.75, 1, 0.3, 6, HK.jade); k.cyl(0, 3.7, 0, 0.05, 0.8, 0.7, 6, '#38b08c'); k.ball(0, 4.5, 0, 0.16, C.gold, { detail: 0 }); k.lantern(0, 1.9, 0, 0.26); },
  layers: ['market', 'greens', 'lanterns', 'bustle', 'neon'], park: hkPark, parkCells: (x, z) => hkParkPlan(x, z).cells,
  parkTree: (k, x, z, i, s) => i % 5 === 4 ? bauhinia(k, x, z, s * 1.05) : k.plane(x, z, s * 1.1, 0.1, HK_WOOD[i % 4]),
  tree(k, x, z, q, s) { if (q < 0.3) bauhinia(k, x, z, s); else if (q < 0.55) k.tree(x, z, s * 1.05); else if (q < 0.72) k.plane(x, z, s); else if (q < 0.84) k.bamboo(x, z, s * 0.9); else k.bush(x, z, s * 1.2, 0.02, q > 0.94 ? '#e884c0' : null); },
  /* a slim mast that bends over the pavement, light along it */
  lamp(k, x, z) { k.cyl(x, 0.1, z, 0.045, 0.075, 2.5, 6, HK.steelD); k.torus(x, 2.72, z, 0.3, 0.05, 12, HK.steel); k.lit(0.8, () => k.torus(x, 2.66, z, 0.3, 0.045, 12, '#fff1cc')); tube(k, x, 0.5, z + 0.07, 0.05, 1.7, 0.03, '#19e3ff', 1); k.mark(x, 2.5, z, '#ffd9a0'); },
  boat: boShanghai,
  land: {
    haze: '#d3dfea', hill: 2, peak: 3, seed: 71, road: '#a4a8b0', shore: '#b8bcc2', woods: 0.62, snow: 99,
    ground: ['#72b04f', '#83c05c', '#649f45', '#7ab855', '#6ba84a'], high: ['#4f8f4c', '#5b9c54', '#7a9a78'], bird: '#ffffff',
    lakes: [[-34, -116, 13]], fields: [['#8fca66', '#6cab4c', 'low']], fieldCount: 5,
    trees: [[7, (k) => k.tree(0, 0, 1.45, 0)], [3, (k) => bauhinia(k, 0, 0, 1.4, 0)], [2, (k) => k.plane(0, 0, 1.3, 0)], [2, (k) => k.bamboo(0, 0, 1.25, 0)]], treeCount: 1150,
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
  const SITES = [
    { id: 'pearl', name: 'Oriental Pearl Tower', the: 'the Oriental Pearl Tower', build: buildPearl, x: -8, z: -15.5, w: 20, d: 20, ry: 0, gate: [0, 10], q: [0, 1], exit: 5, road: 'pearl', glow: '#ff5ab8', hours: [9, 22], guideName: 'Mei', fact: 'Eleven pearls, large and small. Nobody has ever found the oyster.', spot: (s, r) => [(r() - 0.5) * 12, 0.14, 6.4 + r() * 1.6], look: [0, -3], tall: 6, cost: 8, growth: 1.11, guide: 2000, unlock: 0, income: 3, time: 3 },
    { id: 'garden', name: 'Yu Garden', the: 'the Yu Garden', build: buildGarden, x: 50, z: -43, w: 21, d: 18, ry: 0, gate: [0, 9], q: [0, 1], exit: 4.8, road: 'garden', glow: '#ffb45a', hours: [8, 21], guideName: 'Wei', fact: 'The bridge has nine turns. Ghosts only walk straight on.', spot: (s, r) => [(r() - 0.5) * 9, 0.14, 4 + r() * 2.6], look: [0, -3], cost: 220, growth: 1.11, guide: 3e4, unlock: 600, income: 40, time: 5 },
    { id: 'bund', name: 'The Bund', the: 'the Bund', build: buildBund, x: 55.4, z: -14.5, w: 17, d: 13, ry: 0, gate: [0, 6.5], q: [0, 1], exit: 4.8, road: 'bund', glow: '#ffcf7a', guideName: 'Jun', fact: 'The clock plays the same tune since 1927. It knows only that one.', spot: (s, r) => [(r() - 0.5) * 10, 0.14, 4.4 + r() * 1.2], look: [0, -3], tall: 6, cost: 4500, growth: 1.115, guide: 6e5, unlock: 22000, income: 480, time: 8 },
    { id: 'jingan', name: "Jing'an Temple", the: "the Jing'an Temple", build: buildJingan, x: 109.6, z: -12, w: 16, d: 17, ry: 0, gate: [0, 8.5], q: [0, 1], exit: 4.8, road: 'jingan', glow: '#ffd36a', hours: [7, 20], guideName: 'Ling', fact: 'The gold on the roof is real. So is the guard.', spot: (s, r) => [(r() - 0.5) * 8, 0.14, 3 + r() * 2.4], look: [0, -3], cost: 8e4, growth: 1.115, guide: 1.2e7, unlock: 4.5e5, income: 5400, time: 12 },
    { id: 'trees', name: '1000 Trees', the: 'the 1000 Trees', build: buildTrees, x: 49, z: 42, w: 22, d: 17, ry: 0, gate: [0, 8.5], q: [0, 1], exit: 5, road: 'trees', glow: '#9fe07a', guideName: 'Lin', fact: 'We counted them. Then one more grew.', spot: (s, r) => [(r() - 0.5) * 12, 0.14, 5.6 + r() * 1.6], look: [0, -3], tall: 6, cost: 1.3e6, growth: 1.12, guide: 2.2e8, unlock: 9e6, income: 64000, time: 16 },
    { id: 'stars', name: 'Astronomy Museum', the: 'the Astronomy Museum', build: buildStars, x: -57.4, z: 25.6, w: 19, d: 16, ry: 0, gate: [0, 8], q: [0, 1], exit: 4.8, road: 'stars', glow: '#7fd0ff', hours: [9, 23], guideName: 'Xing', fact: 'The largest one on Earth. In space it hardly shows.', spot: (s, r) => [(r() - 0.5) * 11, 0.14, 4.8 + r() * 1.8], look: [0, -3], cost: 1.8e7, growth: 1.12, guide: 3.5e9, unlock: 1.6e8, income: 780000, time: 22 },
    { id: 'dream', name: 'Castle of Dreams', the: 'the Castle of Dreams', build: buildDream, x: -94.6, z: -11.4, w: 22, d: 19, ry: 0, gate: [0, 9.5], q: [0, 1], exit: 5, road: 'dream', glow: '#ff9fe0', guideName: 'Fei', fact: 'Once a night the sky explodes. On purpose.', spot: (s, r) => [(r() - 0.5) * 12, 0.14, 5.8 + r() * 1.8], look: [0, -3], tall: 6, cost: 2.4e8, growth: 1.125, guide: 5e10, unlock: 2.6e9, income: 9.6e6, time: 30 },
    { id: 'tower', name: 'Shanghai Tower', the: 'the Shanghai Tower', build: buildTower, x: -48, z: -46, w: 24, d: 20, ry: 0, gate: [0, 10], q: [0, 1], exit: 5.2, road: 'tower', glow: '#9fe6ff', guideName: 'Hao', fact: 'It twists by 120 degrees so that the wind loses its way.', spot: (s, r) => [(r() - 0.5) * 14, 0.14, 6.6 + r() * 1.8], look: [0, -3], tall: 7, cost: 3e9, growth: 1.125, guide: 7e11, unlock: 4e10, income: 1.2e8, time: 40 }
  ];
  const projects = makeProjects({ market: ['Street market', 'Stalls in every lane. Somebody is always haggling.'], greens: ['Green streets', 'Hedges, flowers and young trees between the lanes.'], lanterns: ['Lantern lanes', 'Red lanterns from wall to wall.'], bustle: ['Street life', 'Scooters, machines, crates and flower pots at every corner.'], neon: ['Neon sky', 'Big names over the lanes, and beams of light from the towers.'], gelato: ['Soup dumpling stands', 'Careful, the soup is inside.'], lights: ['Neon signs', 'Every street gets its own glow.'], vespa: ['Scooter hire', 'Electric ones. You only hear the bell.'], metro: ['Maglev Loop', 'Nine stops. Visitors get on and float above every jam.'], boats: ['Huangpu cruise', 'Past the Bund and the towers, best after dark.'], balloon: ['Balloon rides', 'Float between the towers.'] });
  const goals = makeGoals(SITES, projects, 'the dragon king', 'Electric');
  return {
    id: 'shanghai', light: HK_LIGHT, name: 'Shanghai', country: 'China', lat: 31.23, lon: 121.47, stars: 36, hero: 'tower', tagline: 'Lights on along the Huangpu', text: 'Old lanes, new towers and a river of light between them.', stages: ['Dusty', 'Repaired', 'Polished', 'Grand', 'Electric'], landmarks: SITES, projects, quests: goals, plan: shanghaiPlan, theme: HK_THEME,
    traffic: { cinque: 4, berlina: 8, taxi: 14, van: 6, ape: 1, vespa: 4, bus: 3 },
    guideLines: ['This way, please!', 'Mind the gap!', 'Follow the flag!', 'Soup dumplings after this.', 'Any questions?', 'Look up!', 'Stay together, please!'], touristLines: ['Wow!', 'So tall!', 'Selfie time!', 'My neck...', 'So many lights!', 'Dumplings next?', 'Nihao!', 'Photo, please?'],
    vip: { name: 'the dragon king', cap: 'The dragon king', from: ['gateN', 'gateNE', 'gateNW'], to: ['gateS', 'gateSE', 'airport'], mid: ['gS', 'garden', 'bE1'],
      model(k) { k.box(0, -0.42, 0, 0.62, 0.5, 0.46, '#c8282a', { taper: 0.82 }); k.box(0, 0.02, 0, 0.5, 0.44, 0.34, C.gold); k.box(0, 0.08, 0.18, 0.3, 0.32, 0.03, '#c8282a'); for (const d of [-1, 1]) { k.box(d * 0.36, 0.2, 0, 0.28, 0.24, 0.42, '#e84a3a', { rz: d * -0.25 }); k.beam([d * 0.12, 0.98, 0], [d * 0.34, 1.3, -0.12], 0.07, C.goldDark); } k.cyl(0, 0.76, 0, 0.3, 0.32, 0.16, 8, C.gold); k.box(0, 0.92, 0, 0.62, 0.06, 0.42, '#2b2f3d'); for (const d of [-0.24, -0.08, 0.08, 0.24]) k.box(d, 0.74, 0.22, 0.025, 0.2, 0.025, '#ff4a3a'); } }
  };
})());
