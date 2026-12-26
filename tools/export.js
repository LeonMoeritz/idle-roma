/* Exports the web version for Godot: exact models, streets, walking maps, lamp light and numbers.
   Load it in the page (served on 127.0.0.1:8377, receiver on 8378), then: await exportAll()
   Each city goes to data/<city>.json, tools/raw/<city>/ and icons/<city>_*.png;
   what every city shares goes to data/world.json and tools/raw/ (people, cars, trucks, globe). */
const X = {
  r3: (v) => Math.round(v * 1000) / 1000,
  log: {},
  async send(path, body) { const r = await fetch('http://127.0.0.1:8378/' + path, { method: 'POST', body, headers: { 'Content-Type': 'text/plain' } }); if (!r.ok) throw Error(path); },
  enc(c) { c = Math.min(1, Math.max(0, c)); return c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; },
  /* parts = [geometry, matrix or null, tag]; file: count, then x y z, r g b, fx fy, tag per vertex, as floats */
  async mesh(name, parts) {
    const n = parts.reduce((a, p) => a + p[0].attributes.position.count, 0), F = new Float32Array(1 + n * 9), v = new THREE.Vector3(); F[0] = n; let o = 1;
    for (const [g, m, tag = 0] of parts) { const P = g.attributes.position, K = g.attributes.color, Q = g.attributes.aFx, T = g.attributes.aTag; for (let i = 0; i < P.count; i++) { v.fromBufferAttribute(P, i); if (m) v.applyMatrix4(m); F[o++] = v.x; F[o++] = v.y; F[o++] = v.z; F[o++] = X.enc(K.getX(i)); F[o++] = X.enc(K.getY(i)); F[o++] = X.enc(K.getZ(i)); F[o++] = Q ? Q.getX(i) : 0; F[o++] = Q ? Q.getY(i) : 0; F[o++] = T && T.getX(i) || tag; } }
    await X.send(`tools/raw/${name}.bin`, F); X.log[name] = n / 3;
  },
  hex: (c) => [c.r, c.g, c.b].map((v) => Math.round(v * 1e5) / 1e5),
  wait: (ms) => new Promise((f) => setTimeout(f, ms))
};

/* Goals are little functions in the web version: try them on made-up cities to find out what each one counts. */
function goalOf(q) {
  const mk = (o = {}) => ({ lv: (id) => (o.lv || {})[id] || 0, s: { projects: o.projects || {}, guides: o.guides || {}, vips: o.vips || 0 } });
  const want = q.at(mk())[1], out = { text: q.text, gems: q.gems, want }, all = {};
  if (q.fall) return { ...out, kind: 'stars', id: 'falls' };
  if (q.inn) return { ...out, kind: 'hotel' };
  for (const l of LANDMARKS) { const h = q.at(mk({ lv: { [l.id]: 7 } }))[0]; if (h === 7) return { ...out, kind: 'level', id: l.id }; if (h === 1) return { ...out, kind: 'open', id: l.id }; all[l.id] = 100; }
  if (q.at(mk({ lv: all }))[0] > 0) return { ...out, kind: 'best', level: 100 };
  if (q.at(mk({ projects: { zz: 1 } }))[0] === 1) return { ...out, kind: 'projects' };
  for (const p of PROJECTS) if (q.at(mk({ projects: { [p.id]: 1 } }))[0] === 1) return { ...out, kind: 'project', id: p.id };
  if (q.at(mk({ guides: { a: 1, b: 1 } }))[0] === 2) return { ...out, kind: 'guides' };
  if (q.at(mk({ vips: 5 }))[0] === 5) return { ...out, kind: 'vips' };
  throw Error('goal ' + q.text);
}

/* Copies of small models the web version keeps out of reach inside its functions. */
const EXTRA = {
  /* two horses in harness, a curved front, wheels with spokes, the driver leaning into the reins with his cloak behind him */
  chariot(i) { const color = [C.red, C.blue, '#2f9e57', C.white][i], skin = '#d69a6d', k = new Kit(80 + i);
    for (const x of [-0.3, 0.3]) { k.horse(x, 0, 1.1, 0.8, i % 2 ? '#8a5638' : '#f2e6d2', { mane: i % 2 ? C.dark : '#b08a5c' }); k.box(x, 0.98, 1.28, 0.38, 0.07, 0.1, color); k.beam([x, 1.4, 1.95], [x * 0.35, 0.98, 0], 0.025, C.dark); k.cyl(x, 1.62, 1.72, 0.01, 0.05, 0.22, 5, color); }
    k.box(0, 1.06, 1.2, 0.8, 0.06, 0.08, C.woodDark); k.beam([0, 0.34, -0.1], [0, 1.05, 1.2], 0.07, C.woodDark); k.box(0, 0.3, -0.32, 0.72, 0.07, 0.72, C.woodDark);
    const P = (a, y) => [Math.sin(a) * 0.4, y, -0.34 + Math.cos(a) * 0.42]; for (let q = -4; q < 4; q++) { const a = q * 0.4, b = a + 0.4, h = (v) => 0.98 - Math.abs(v) * 0.2; k.quad(P(a, 0.36), P(b, 0.36), P(b, h(b)), P(a, h(a)), color); k.quad(P(b, 0.36), P(a, 0.36), P(a, h(a)), P(b, h(b)), C.woodDark); k.beam(P(a, h(a)), P(b, h(b)), 0.05, C.gold); } k.box(0, 0.6, 0.09, 0.2, 0.2, 0.03, C.gold, { rz: Math.PI / 4 });
    for (const e of [-1, 1]) { const x = e * 0.47; for (let q = 0; q < 10; q++) { const a = q * Math.PI / 5, b = a + Math.PI / 5; k.beam([x, 0.31 + Math.sin(a) * 0.29, -0.34 + Math.cos(a) * 0.29], [x, 0.31 + Math.sin(b) * 0.29, -0.34 + Math.cos(b) * 0.29], 0.06, C.gold); if (q < 5) k.beam([x, 0.31 - Math.sin(a) * 0.27, -0.34 - Math.cos(a) * 0.27], [x, 0.31 + Math.sin(a) * 0.27, -0.34 + Math.cos(a) * 0.27], 0.035, C.woodDark); } k.cyl(x - 0.06, 0.31, -0.34, 0.07, 0.07, 0.12, 6, C.gold, { rz: -Math.PI / 2 }); }
    for (const x of [-0.09, 0.09]) k.box(x, 0.36, -0.36, 0.12, 0.34, 0.14, skin); k.cyl(0, 0.66, -0.35, 0.17, 0.24, 0.24, 8, color); k.cyl(0, 0.88, -0.33, 0.19, 0.16, 0.34, 8, color); k.cyl(0, 0.86, -0.33, 0.19, 0.19, 0.06, 8, C.gold);
    for (const e of [-1, 1]) { k.beam([e * 0.2, 1.16, -0.32], [e * 0.22, 0.98, -0.12], 0.09, skin); k.beam([e * 0.22, 0.98, -0.12], [e * 0.1, 1, 0.06], 0.08, skin); }
    k.quad([-0.17, 1.2, -0.48], [0.17, 1.2, -0.48], [0.26, 0.72, -0.84], [-0.26, 0.72, -0.84], color); k.quad([0.17, 1.2, -0.5], [-0.17, 1.2, -0.5], [-0.26, 0.72, -0.86], [0.26, 0.72, -0.86], color);
    k.ball(0, 1.38, -0.3, 0.19, skin); k.dome(0, 1.4, -0.31, 0.215, 0.22, 8, C.gold); k.box(0, 1.58, -0.33, 0.05, 0.15, 0.34, color); return k.geometry(); },
  /* feet apart, sword up, shield before the body */
  fighter(i) { const color = [C.red, C.blue][i], skin = '#d69a6d', k = new Kit(90 + i);
    for (const e of [-1, 1]) { const f = e * 0.1; k.beam([e * 0.1, 0.44, 0], [e * 0.15, 0.24, f + 0.05], 0.14, skin); k.beam([e * 0.15, 0.24, f + 0.05], [e * 0.16, 0.05, f], 0.12, C.goldDark); k.box(e * 0.16, 0, f + 0.05, 0.13, 0.07, 0.24, C.woodDark); }
    k.cyl(0, 0.36, 0, 0.17, 0.27, 0.22, 8, color); k.cyl(0, 0.55, 0, 0.18, 0.18, 0.07, 8, C.gold); k.cyl(0, 0.61, 0, 0.21, 0.16, 0.36, 8, i ? skin : C.goldDark); k.box(0, 0.9, 0, 0.46, 0.09, 0.2, C.goldDark);
    k.beam([-0.23, 0.92, 0], [-0.3, 0.72, 0.14], 0.11, skin); k.beam([-0.3, 0.72, 0.14], [-0.22, 0.72, 0.32], 0.1, skin); k.beam([0.23, 0.92, 0], [0.36, 0.82, 0.16], 0.11, skin); k.beam([0.36, 0.82, 0.16], [0.34, 1.02, 0.34], 0.1, skin);
    if (i) { k.cyl(-0.2, 0.72, 0.36, 0.28, 0.28, 0.05, 10, color, { rx: Math.PI / 2 }); k.cyl(-0.2, 0.72, 0.41, 0.02, 0.1, 0.06, 8, C.gold, { rx: Math.PI / 2 }); }
    else { for (const [x, ry] of [[-0.32, -0.45], [-0.2, 0], [-0.08, 0.45]]) k.box(x, 0.4, 0.38 - Math.abs(ry) * 0.08, 0.14, 0.66, 0.04, color, { ry }); k.box(-0.2, 0.67, 0.42, 0.1, 0.12, 0.04, C.gold); }
    k.box(0.34, 1.02, 0.35, 0.16, 0.04, 0.06, C.gold); k.beam([0.34, 1.02, 0.35], [0.3, 1.5, 0.52], 0.045, '#e8eef2', 0.02);
    k.ball(0, 1.13, 0, 0.19, skin); k.dome(0, 1.15, -0.01, 0.225, 0.23, 8, C.gold); k.cyl(0, 1.13, 0, 0.25, 0.27, 0.035, 8, C.goldDark); k.box(0, 1.34, -0.03, 0.05, 0.16, 0.4, color); return k.geometry(); },
  bag(i) { const k = new Kit(70 + i); k.ao = false; if (i < 4) { const c = ['#3f4752', '#4b5563', '#39414c', '#566070'][i]; k.ball(0, 0.26, 0, 0.36, c, { detail: 1, sy: 0.85 }); k.cyl(0, 0.5, 0, 0.05, 0.14, 0.2, 5, c); k.box(0, 0.5, 0, 0.16, 0.05, 0.16, '#ffc629'); } else if (i === 4) { k.box(0, 0, 0, 0.6, 0.42, 0.5, '#c79a62', { ry: 0.4 }); k.box(0, 0.42, 0.05, 0.6, 0.04, 0.3, '#b08550', { ry: 0.4, rx: 0.3 }); } else { k.cyl(0, 0.05, 0, 0.1, 0.1, 0.4, 6, '#57b47a', { rx: 1.5 }); k.box(0.3, 0.02, 0.1, 0.3, 0.1, 0.2, '#e8483f', { ry: 0.6 }); k.ball(-0.25, 0.08, 0.2, 0.1, '#f0a92e', { detail: 0 }); } return k.geometry(); }
};

/* Only what stands still in the town, after a change to houses, trees or street furniture that leaves the plan of the city as it is.
   plots and service: from data/<city>.json, for the houses that came later. Then res://models/_b.gd -- town:<city> and tile_models.gd. */
/* Switch to that city at once (no flight over the globe), even if the save has not opened it yet; the save of the page is never touched. */
async function openCity(to) { Game.save = () => {}; if (!to || to === CITY.id) return; Game.travel(to); view.enterCity(); if (CITY.id !== to) throw new Error('could not open ' + to); await X.wait(1500); }
async function exportPlots(to, plots, service) { await openCity(to); const g = plotHouses(plots, service).geometry(); await X.mesh(`${CITY.id}/plots`, [[g, new THREE.Matrix4()]]); await X.send(`tools/raw/${CITY.id}/plots.homes`, new Float32Array(g.userData.homes)); return g.attributes.position.count / 3; }
/* The houses around the town, of the same kind as those in it: OUTER of them, 6.5 x 5.85 m, every other one a floor lower. scripts/main.gd puts them
   where data/<city>.json has its "around_house", a little wider or taller each. */
const OUTER = 8, FLOORS = { rome: [2, 3], paris: [2, 3], cairo: [2, 3], berlin: [2, 3], kyoto: [2, 2], gastein: [2, 3], shanghai: [3, 4] };
async function exportOuter(to) {
  await openCity(to); const n = [];
  const own = CITY.theme.outer || [];      // a town can have a set of its own (estates.js)
  for (let i = 0; i < (own.length || OUTER); i++) { const k = new Kit(300 + i), x = 400 + i * 37, z = 400 + i * 53; k.at(x, 0, z, 0, () => own.length ? own[i].build(k, own[i].h) : anyHouse(k, 6.5, 5.85, FLOORS[CITY.id][i % 2])); const g = k.geometry(); n.push(g.attributes.position.count / 3); await X.mesh(`${CITY.id}/outer${i}`, [[g, new THREE.Matrix4().makeTranslation(-x, 0, -z)]]); }
  if (CITY.theme.harbour) { const k = new Kit(77); CITY.theme.harbour(k); const g = k.geometry(); n.push(g.attributes.position.count / 3); await X.mesh(`${CITY.id}/outer_harbour`, [[g, null]]); }
  return n;
}
async function exportTown(to, plots, service) {
  await openCity(to);
  const probe = new THREE.Group(); buildWorld(probe); probe.updateMatrixWorld(true); const carpets = Object.values(view.world.carpets).map((m) => view.root.children.indexOf(m) - 1);
  const list = probe.children.filter((m, i) => m.isMesh && !m.isInstancedMesh && !carpets.includes(i) && m.material === MAT && !m.userData.transit); list.splice(-9); const out = [];
  for (let i = 0; i < list.length; i++) { if (!list[i].geometry.attributes.position.count) continue; await X.mesh(`${CITY.id}/static${i}`, [[list[i].geometry, list[i].matrixWorld]]); await X.send(`tools/raw/${CITY.id}/static${i}.homes`, new Float32Array(list[i].geometry.userData.homes || [])); out.push([i, list[i].geometry.attributes.position.count / 3]); }
  if (plots) out.push(['plots', await exportPlots(CITY.id, plots, service)]);
  return out;
}

/* Sights without a fence, a queue or gates in the Godot version: people come and go as they like. */
const OPEN_SITES = ['trevi', 'steps'];

/* The map of the lamp light of a city: pour() adds a lamp, cut() sends what is not dark and tells where it lies. */
function lampLight(P) {
  const { send, r3 } = X;
  const LS = 0.4, w = Math.ceil((MAP.a * 2 + 24) / LS), d = Math.ceil((MAP.b * 2 + 24) / LS), x0 = MAP.x - w * LS / 2, z0 = MAP.z - d * LS / 2, col = new THREE.Color();
  const blank = () => new Float32Array(w * d * 3), put = (sum, i, j, p) => { const k = (j * w + i) * 3; sum[k] += col.r * p; sum[k + 1] += col.g * p; sum[k + 2] += col.b * p; };
  const pour = (sum, x, z, size, color, reach) => { col.set(color); const r = reach ?? 3.6 + 3.1 * size, power = 0.95 * Math.min(1.25, size); for (let j = Math.max(1, Math.floor((z - r - z0) / LS)); j <= Math.min(d - 2, Math.ceil((z + r - z0) / LS)); j++) for (let i = Math.max(1, Math.floor((x - r - x0) / LS)); i <= Math.min(w - 2, Math.ceil((x + r - x0) / LS)); i++) { const a = x0 + (i + 0.5) * LS - x, b = z0 + (j + 0.5) * LS - z, q = 1 - (a * a + b * b) / (r * r); if (q > 0) put(sum, i, j, q * q * power); } };
  const halo = ([x, y, z, c, size]) => { col.set(c); return [x, y, z, col.r, col.g, col.b, 3.4 * size].map(r3); };
  const cut = async (sum, name) => { let i0 = w, i1 = 0, j0 = d, j1 = 0; for (let j = 0; j < d; j++) for (let k = 0; k < w; k++) if (sum[(j * w + k) * 3]) { i0 = Math.min(i0, k); i1 = Math.max(i1, k); j0 = Math.min(j0, j); j1 = Math.max(j1, j); } if (i1 < i0) { i0 = j0 = 0; i1 = j1 = 0; } const pw = i1 - i0 + 1, ph = j1 - j0 + 1, out = new Float32Array(pw * ph * 3); for (let j = 0; j < ph; j++) out.set(sum.subarray(((j + j0) * w + i0) * 3, ((j + j0) * w + i0 + pw) * 3), j * pw * 3); await send(`tools/raw/${P}/${name}.f32`, out); return [i0, j0, pw, ph]; };
  return { LS, w, d, x0, z0, col, blank, put, pour, halo, cut };
}

/* The light of one attraction at one look: its floodlights, lamps and flames. */
async function lightSight(P, l, q, st) {
  const { LS, w, d, x0, z0, col, blank, put, pour, halo, cut } = lampLight(P), sum = blank(), R = Math.hypot(l.w, l.d) / 2 + 4, c = Math.cos(l.ry), s = Math.sin(l.ry), power = 0.12 + 0.035 * q, list = [...st.glows, ...st.flames.map(([x, y, z]) => [x, y + 0.4, z, '#ff9a3c', 1])]; col.set(l.glow);
  for (let j = Math.floor((l.z - R - z0) / LS); j < (l.z + R - z0) / LS; j++) for (let k = Math.floor((l.x - R - x0) / LS); k < (l.x + R - x0) / LS; k++) { if (j < 0 || k < 0 || j >= d || k >= w) continue; const a = x0 + (k + 0.5) * LS - l.x, b = z0 + (j + 0.5) * LS - l.z, u = Math.max(0, Math.abs(c * a - s * b) - l.w / 2 + 3), v = Math.max(0, Math.abs(s * a + c * b) - l.d / 2 + 3), e = 1 - Math.hypot(u, v) / 7; if (e > 0) put(sum, k, j, e * e * (3 - 2 * e) * power); }
  for (const e of list) pour(sum, e[0], e[2], e[4], e[3]); Object.assign(st, { patch: await cut(sum, `lamps_${l.id}_${q}`), halos: list.map(halo) });
}

/* The cabins of a lift, see eiffelLifts() in js/paris.js */
const liftCars = (v, round) => v.cars ? { cars: v.cars.map((c) => ({ ...c, off: X.r3(c.off), pts: round(c.pts), ...(c.ways ? { ways: c.ways.map((e) => e.map(round)) } : {}) })) } : {};

/* One attraction at one look: its mesh, with the border unless it is open to all, and what the game has to know about it. */
async function exportLook(P, l, q) {
  const { r3, mesh } = X, M = (n) => `${P}/${n}`, round = (a) => a.map((p) => p.map(r3));
  const m = view.model(l, q), b = q && !OPEN_SITES.includes(l.id) ? view.border(l, q) : null, w = (a) => { const [x, z] = toWorld(l, a[0], a[2]); return [x, a[1], z, ...a.slice(3)]; }; await mesh(M(`${l.id}_${q}`), [[m.geo, null], ...(b ? [[b.geo, null]] : [])]);
  if (l.dark && q) { SHUT.on = true; const k = new Kit(100 + q), o = { jets: [], flames: [], spin: [], move: [], h: 5 }; k.inner = q > 1 ? -0.06 : 0; l.build(k, q, o); SHUT.on = false; await mesh(M(`${l.id}_${q}_dark`), [[k.geometry(), null], ...(b ? [[b.geo, null]] : [])]); }
  const st = { h: m.out.h, jets: m.out.jets.map(w), flames: m.out.flames.map(w), spin: [], glows: [...m.glows, ...(b ? b.glows : [])].map(w) };
  for (let i = 0; i < m.out.spin.length; i++) { const sp = m.out.spin[i], k = new Kit(3); sp.fn(k); await mesh(M(`${l.id}_${q}_spin${i}`), [[k.geometry(), null]]); st.spin.push({ x: sp.x, y: sp.y, z: sp.z, ry: sp.ry, speed: sp.speed }); }
  if (m.out.move.length) st.move = [];
  for (let i = 0; i < m.out.move.length; i++) { const v = m.out.move[i], k = new Kit(3); v.fn(k); await mesh(M(`${l.id}_${q}_move${i}`), [[k.geometry(), null]]); st.move.push({ mode: v.mode, n: v.n, sec: v.sec, off: v.off || 0, pts: round(v.pts), ...liftCars(v, round) }); }
  if (m.out.chariots) st.chariots = m.out.chariots; if (m.out.fighters) st.fighters = true; if (m.out.beacon) st.beacon = m.out.beacon; if (m.out.sparks) st.sparks = round(m.out.sparks);
  return st;
}

/* Only the looks of the attractions, after a change to how they are built that leaves the ways of the people alone:
   models, pictures and light. Then tools/sights.py puts the numbers into data/<city>.json and `_b.gd -- sights <city>` makes the models. */
/* only the boats: `node tools/browser.js boats <city>`, then `_b.gd -- boats <city>` */
async function exportBoats() { const G = view.world.group.boats.children; for (let i = 0; i < G.length; i++) await X.mesh(`${CITY.id}/boat${i}`, [[G[i].geometry, null]]); return G.length; }
/* only the trains: `node tools/browser.js trains <city>`, then `_b.gd -- trains <city>` */
async function exportTrains() { const all = railModels(); for (const [n, k] of all) await X.mesh(`${CITY.id}/${n}`, [[k.geometry(), null]]); await X.send(`tools/raw/${CITY.id}/trains.json`, JSON.stringify(railData())); return all.map(([n, k]) => `${n} ${k.pos.length / 9}`); }
async function exportSights(ids) {
  const P = CITY.id, D = {};
  for (const l of LANDMARKS) {
    if (ids && !ids.includes(l.id)) continue; D[l.id] = [];
    for (let q = 0; q <= 5; q++) { const st = await exportLook(P, l, q); if (q) { await lightSight(P, l, q, st); await exportPicture(P, l, q); } delete st.glows; D[l.id].push(st); }
  }
  const t = view.world.parking;      // the car park as well, when asked for: `sights <city> parking`
  if (t && ids && ids.includes('parking')) {
    const { blank, pour, halo, cut } = lampLight(P); D.parking = { at: [t.x, t.z, t.ry], tall: t.tall, looks: [] };
    for (let q = -1; q <= 5; q++) { const k = new Kit(92), sum = blank(); k.at(t.x, 0, t.z, t.ry, () => t.build(k, q, {})); await X.mesh(`${P}/parking_${q < 0 ? 'site' : q}`, [[k.geometry(), null]]); for (const e of k.glows) pour(sum, e[0], e[2], e[4], e[3]); D.parking.looks.push({ patch: await cut(sum, `lamps_parking_${q + 1}`), halos: k.glows.map(halo) }); }
  }
  /* the station and the airport, when asked for: only how they look. Their lamps and all numbers stay */
  for (const h of TRANSIT[P] || []) if (ids && ids.includes(h.id) && !h.back) { for (let q = -1; q <= 5; q++) { const k = new Kit(92); k.at(h.x, 0, h.z, h.ry, () => h.build(k, q, {})); await X.mesh(`${P}/${h.id}_${q < 0 ? 'site' : q}`, [[k.geometry(), null]]); } if (h.kind === 'plane') for (let i = 0; i < 3; i++) { const q = new Kit(94); buildPlane(q, ...trLook().fleet[i]); await X.mesh(`${P}/plane${i}`, [[q.geometry(), null]]); } if (h.kind === 'plane') { const q = new Kit(95); apronPush(q, trLook().accent); await X.mesh(`${P}/push`, [[q.geometry(), null]]); } (D.hubs = D.hubs || []).push(h.id); }
  await X.send(`tools/raw/${P}/sights.json`, JSON.stringify(D)); return Object.keys(D);
}
async function exportPicture(P, l, q) { UI.makeThumb(l, q); const b = await (await fetch(UI.thumbs[l.id + q])).blob(); await X.send(`icons/${P}_${l.id}_${q}.png`, b); }

async function exportCity(to) {
  await openCity(to);
  const P = CITY.id, M = (n) => `${P}/${n}`, { r3, mesh, send } = X, round = (a) => a.map((p) => p.map(r3));
  view.setPreview(0); view.root.updateMatrixWorld(true);
  const D = { id: P, sites: {}, statics: [], trees: [] }, planes = [], kids = view.root.children, probe = new THREE.Group(); buildWorld(probe); const n = probe.children.length, W = view.world, carpets = Object.values(W.carpets);
  /* ---- the town and the country ---- */
  const own = kids.slice(1, 1 + n), solidMeshes = own.filter((m) => m.isMesh && !m.isInstancedMesh && !carpets.includes(m) && m.material === MAT && !m.userData.transit), birds = solidMeshes.splice(-9);
  for (let i = 0; i < solidMeshes.length; i++) { if (!solidMeshes[i].geometry.attributes.position.count) continue; await mesh(M('static' + i), [[solidMeshes[i].geometry, solidMeshes[i].matrixWorld]]); if ((solidMeshes[i].geometry.userData.homes || []).length) await send(`tools/raw/${P}/static${i}.homes`, new Float32Array(solidMeshes[i].geometry.userData.homes)); await send(`tools/raw/${P}/static${i}.stands`, new Float32Array(solidMeshes[i].geometry.userData.stands || [])); const project = solidMeshes[i].userData.project; D.statics.push({ name: 'static' + i, cast: solidMeshes[i].castShadow, ...(project ? { project } : {}) }); }
  /* the plan of the town in numbers, for tools/town_ground.py, which makes the streets, pavements, squares and gardens from it */
  await send(`tools/raw/${P}/town.json`, JSON.stringify({ map: MAP, river: { ...RIVER, half: RIVER_HALF, y: WATER_Y }, nodes: Object.fromEntries(Object.entries(NODES).filter(([n]) => Streets.deg[n] !== 0)), lanes: Streets.walks.map((e) => ({ half: e.foot, pts: round(e.pts) })), rings: RINGS, piazza: PIAZZA || null, park: CITY.plan().park || null, hills: CITY.plan().hills || [], yards: CITY.plan().yards || [], ground: solidMeshes.indexOf(own.find((m) => m.geometry && m.geometry === W.ground.geometry)),
    edges: Streets.edges.filter((e) => !e.outer).map((e) => ({ a: e.a, b: e.b, ring: e.ring || null, bridge: !!e.bridge, pave: e.pave || 0, rank: e.rank || 2, wide: e.wide, front: e.front, ...(e.main ? { strip: MEDIAN, bays: e.bays, strips: Streets.strips(e).map((q) => q.map(r3)) } : e.bays ? { bays: e.bays } : {}), ...(e.alley ? { alley: true } : {}), pts: round(e.pts) })), decks: Streets.decks.map((e) => ({ a: e.a, b: e.b, len: r3(e.len), pts: e.pts.map((p, i) => [...p.map(r3), r3(deckAt(e, i / (e.pts.length - 1) * e.len))]) })), feet: [window.metro, window.viaduct].flatMap((m) => m ? m.feet.map((q) => q.map(r3)) : []), hole: W.parking ? W.parking.grid.cut : null,
    plots: LANDMARKS.map((l) => ({ id: l.id, inRing: !!l.inRing, out: round(plotOutline(PLOTS[l.id]).map(([x, z]) => toWorld(l, x, z))) })), homes: W.homes.map((h) => [h.x, h.z, h.w, h.d, h.ry].map(r3)), stops: W.stops.map((q) => [q.x, q.z, q.ry].map(r3)), lamps: round(W.lamps), alley: round(W.alley), carts: round(W.carts) }));
  if (W.alleyTree) await mesh(M('alley'), [[W.alleyTree, null]]);
  const trees = own.filter((m) => m.isInstancedMesh); for (let i = 0; i < trees.length; i++) { await mesh(M('tree' + i), [[trees[i].geometry, null]]); D.trees.push({ name: 'tree' + i, at: Array.from(trees[i].instanceMatrix.array, r3) }); }
  const clouds = own.filter((m) => m.isMesh && m.material !== MAT); D.clouds = clouds.map((m) => m.userData); await mesh(M('bird'), [[birds[0].geometry, null]]);
  /* ---- city projects: hidden until bought ---- */
  /* for scripts/river.gd: where the river ends, its two colours, and how wide it is if not RIVER_HALF; `mouth`: where a stream runs into it */
  const RIVER_LOOK = {
    rome: { ends: [-244, 264], water: ['#2b8a84', '#4ba89c'] }, paris: { ends: [-244, 264], water: ['#357f8c', '#569caa'] }, kyoto: { ends: [-244, 264], water: ['#3d9380', '#5db09b'] },
    cairo: { ends: [-244, 264], water: ['#2a789a', '#4696b4'] }, berlin: { ends: [-244, 264], water: ['#3f6f6a', '#5f8f86'] }, shanghai: { ends: [-244, 264], water: ['#256f8c', '#3f93ab'] }, gastein: { wide: 3.9, ends: [-400, 400], water: ['#2f9c93', '#4fbfb2'] } };
  const G = W.group; D.extras = {};
  await mesh(M('gelato'), G.gelato.children.map((m) => [m.geometry, m.matrixWorld])); await mesh(M('cafes'), G.lights.children.map((m) => [m.geometry, m.matrixWorld]));
  for (let i = 0; i < G.boats.children.length; i++) await mesh(M('boat' + i), [[G.boats.children[i].geometry, null]]);
  const balloons = G.balloon ? G.balloon.children : [];      /* not every city has them */
  for (let i = 0; i < balloons.length; i++) await mesh(M('balloon' + i), [[balloons[i].geometry, null]]);
  if (P === 'gastein') { const { x, z, ry, seat: [a, b] } = LOST, q = ry + 0.5, u = a + 0.15 * Math.sin(0.5), v = b + 0.15 * Math.cos(0.5); await mesh(M('pair'), [[lostPair().geometry(), null]]); D.extras.pair = [x + u * Math.cos(ry) + v * Math.sin(ry), LOST_SEAT, z - u * Math.sin(ry) + v * Math.cos(ry), q].map(r3); }
  if ((window.folk || []).length) D.folk = window.folk.map((q) => q.map(r3));
  const plan = CITY.plan(); D.extras.boats = plan.boats; if (CITY.theme.climbs) D.extras.ring = { x: PIAZZA.x, z: PIAZZA.z, r: RING.r, y: RING.y, ups: CITY.theme.climbs().map((w) => w.map((p) => p.map(r3))) };
  for (const l of LANDMARKS) for (const p of plotOutline(PLOTS[l.id], 0)) { const [x, z] = toWorld(l, ...p), d = Streets.nearest(x, z).d - ROAD.kerb; if (d < 0.3) throw new Error(`the plot of ${l.id} reaches over the kerb at (${r3(x)}, ${r3(z)}): ${r3(d)}`); }
  if (window.metro) { const m = window.metro; D.extras.metro = { pts: m.pts.flatMap((p) => [r3(p[0]), r3(p[1])]), stops: m.stops.map((s) => [s.i, s.side, s.out]), top: METRO.top, car: METRO.car + METRO.gap }; for (const h of [0, 1]) { const q = new Kit(94); metroCar(q, !!h); await mesh(M('metro_' + (h ? 'head' : 'car')), [[q.geometry(), null]]); } const c = new Kit(95); ropeCabin(c); await mesh(M('rope_cabin'), [[c.geometry(), null]]); } if ((window.towers || []).length) D.extras.towers = (window.beams || []).map((q, i) => [...q, ['#27e6ff', '#ff4fd0', '#dff4ff', '#27e6ff', '#ff4fd0', '#5a8cff'][(i >> 1) % 6]]); /* where the beams of scripts/light_show.gd start */ D.extras.balloons = balloons.map((m) => m.userData); D.extras.river = { x: RIVER.x, amp: RIVER.amp, freq: RIVER.freq, phase: RIVER.phase, half: RIVER_HALF, y: WATER_Y, ...(plan.river.level != null ? { spans: BRIDGES.map((b) => [b.x, b.z, Math.cos(b.ry), -Math.sin(b.ry)].map(X.r3)) } : {}), ...RIVER_LOOK[P], ...(MOUTH ? { mouth: [...MOUTH.z, MOUTH.reach] } : {}) };
  /* ---- bus stops, the round that joins them in the shortest order, and the traffic lights ---- */
  await mesh(M('bus_stops'), G.bus.children.map((m) => [m.geometry, m.matrixWorld])); await mesh(M('lights'), G.signals.children.map((m) => [m.geometry, m.matrixWorld])); await mesh('bus', [[busMesh().geometry, null]]);
  { const T = view.traffic, S = W.stops.map((q) => { const [a, b] = q.s > 0 ? [q.e.a, q.e.b] : [q.e.b, q.e.a]; return { a, b, d: T.nearest(T.lane(a, b), ...q.mid) }; }), n = S.length, way = S.map((p, i) => S.map((q, j) => i === j ? null : T.plan(p, q))), cost = way.map((r, i) => r.map((s, j) => s ? s.reduce((a, q) => a + q.len, 0) - S[i].d - T.lane(S[j].a, S[j].b).len + S[j].d : 1e9));
    const best = new Map([['1|0', [0, null]]]); for (let m = 1; m < 1 << n; m += 2) for (let i = 0; i < n; i++) { const c = best.get(m + '|' + i); if (!c) continue; for (let j = 1; j < n; j++) if (!(m >> j & 1)) { const k = (m | 1 << j) + '|' + j, d = c[0] + cost[i][j]; if (!best.has(k) || d < best.get(k)[0]) best.set(k, [d, m + '|' + i]); } }
    let end = null; for (let i = 1; i < n; i++) { const k = (1 << n) - 1 + '|' + i, d = best.get(k)[0] + cost[i][0]; if (!end || d < end[0]) end = [d, k]; } if (end[0] > 1e8) throw Error('no bus round'); const order = []; for (let k = end[1]; k; k = best.get(k)[1]) order.unshift(+k.split('|')[1]);
    const ids = [], stops = []; order.forEach((i, o) => { const j = order[(o + 1) % n], q = W.stops[i], legs = way[i][j].filter((s) => !s.node); stops.push({ id: q.id, hub: q.hub, leg: ids.length, d: r3(S[i].d), stand: q.stand.map(r3), door: q.door.map(r3), along: q.along.map(r3), ry: r3(q.ry) }); for (const l of legs.slice(0, -1)) ids.push(l.a); });
    for (const q of stops) q.leg %= ids.length;   // the last stop may lie on the street the round begins in
    D.bus = { route: ids, stops, count: P === 'rome' ? 5 : 3, length: r3(end[0]) }; }
  D.signals = W.lights.map((j) => ({ node: j.n, phases: j.phases, arms: j.arms.map((a) => ({ from: a.from, phase: a.phase, zebra: W.zebras.findIndex((z) => z.arm && z.arm[0] === a.e && z.arm[1] === a.end), post: a.post ? [a.post.x, a.post.z, a.post.ry].map(r3) : null })) })); D.lightY = LIGHT_Y;
  /* ---- station and airport: the empty site, then one look for each number of stars; what moves there is separate ---- */
  D.map = { x: MAP.x, z: MAP.z, a: MAP.a, b: MAP.b };
  const hubs = [...(TRANSIT[P] || []), W.parking].filter(Boolean);
  if (hubs.length) {
    D.transit = []; for (const t of hubs) { const looks = [], flow = [], sprays = []; for (let s = -1; s <= 5; s++) { const out = t.back ? { move: [], jets: [] } : {}; const k = new Kit(92); k.at(t.x, 0, t.z, t.ry, () => t.build(k, s, out)); await mesh(M(`${t.id}_${s < 0 ? 'site' : s}`), [[k.geometry(), null]]); looks.push(k.glows); 
      if (t.back) { const f = []; for (let i = 0; i < out.move.length; i++) { const v = out.move[i], q = new Kit(3); v.fn(q); await mesh(M(`${t.id}_${s + 1}_move${i}`), [[q.geometry(), null]]); f.push({ mode: v.mode, n: v.n, sec: v.sec, off: v.off || 0, pts: round(v.pts), ...liftCars(v, round) }); } flow.push({ move: f }); sprays.push(out.jets.map((j) => { const [x, z] = toWorld(t, j[0], j[2]); return [x, j[1], z, ...j.slice(3)].map(r3); })); } } const [cx, cz] = toWorld(t, t.box[0], t.box[1]); D.transit.push({ id: t.id, name: t.name, kind: t.kind, x: t.x, z: t.z, ry: t.ry, cx, cz, w: t.box[2], d: t.box[3], tall: t.tall, node: t.node, text: t.text, costs: t.costs, looks, ...(t.line ? { line: t.line } : {}), ...(t.exit ? { exit: t.exit } : {}), ...(t.rail ? { rail: { top: VIA.top, floor: VIA.top + VIA.platform, tracks: window.viaduct.tracks.map(round) } } : {}), ...(t.back ? { flow, sprays } : {}) }); }
    /* the car park: where its cars leave the lane and come back to it, and the ramp between the street and the dark */
    if (W.parking) { const q = W.parking, T = view.traffic, [a, b] = q.s > 0 ? [q.e.a, q.e.b] : [q.e.b, q.e.a], l = T.lane(a, b), at = (x) => T.nearest(l, ...q.at(x, PARK.d / 2 + 4 - ROAD.off)); Object.assign(D.transit.at(-1), { lane: { a, b }, in: r3(at(PARK.ramp + PARK.lane + PARK.run)), out: r3(at(PARK.ramp - PARK.lane - PARK.run)), ramp: PARK }); }
  }
  if (TRANSIT[P]) {
    await exportTrains(); trLook().fleet.forEach((c, i) => { const q = new Kit(94); buildPlane(q, ...c); planes[i] = q; }); for (let i = 0; i < 3; i++) await mesh(M('plane' + i), [[planes[i].geometry(), null]]); { const q = new Kit(95); apronPush(q, trLook().accent); await mesh(M('push'), [[q.geometry(), null]]); }
  }
  /* ---- city services: the places where something could happen (the services themselves are gone from the game) ---- */
  const S = view.services, posts = Object.values(S.posts), pth = view.people.paths; D.services = {};
  const beat = (q) => { const out = []; for (const dir of [-1, 1]) { const side = []; for (let j = 1; j < 9; j++) { const p = q.e.pts[q.i + dir * j]; if (!p) break; const x = p[0] + p[2] * 2.95 * q.s, z = p[1] + p[3] * 2.95 * q.s; if (!pth.stand(x, z)) break; side.push([x, 0.12, z]); } out.push(side); } return round([...out[0].reverse(), [q.e.pts[q.i][0] + q.e.pts[q.i][2] * 2.95 * q.s, 0.12, q.e.pts[q.i][1] + q.e.pts[q.i][3] * 2.95 * q.s], ...out[1]]); };
  for (const p of posts) {
    const spots = S.reach(p).map((q) => Object.assign({ x: r3(q.x), z: r3(q.z), kerb: q.kerb.map(r3), k: { a: q.k.a, b: q.k.b, d: r3(q.k.d) } }, q.house ? { house: true, h: r3(q.h), roof: round(q.roof) } : { v: q.v.map(r3) }, p.id === 'police' ? { beat: beat(q) } : {}));
    D.services[p.id] = { x: r3(p.q.x), z: r3(p.q.z), ry: r3(p.q.ry), home: p.home.map(r3), door: p.door.map(r3), face: r3(p.face), n: p.n.map(r3), lane: p.lane, out: r3(p.out), back: r3(p.back), run: r3(p.run), len: SERVICE_LOOK[p.id].len, spots };
  }
  /* ---- the famous guest: clothes and a few walks through town ---- */
  const inst = kids.slice(1 + n), bodies = inst.filter((m) => m.isInstancedMesh && !m.material.isShaderMaterial); await mesh(M('toga'), [[bodies[8].geometry, null]]);
  D.vip = { name: CITY.vip.name, cap: CITY.vip.cap, walks: [] };
  for (let i = 0; i < 12; i++) { const a = CITY.vip.from[i % 3], b = CITY.vip.to[(i * 2 + 1) % CITY.vip.to.length], [mx, mz] = NODES[CITY.vip.mid[i % CITY.vip.mid.length]], k = i % 3, A = pth.route(a, k, mx, mz), B = pth.route(b, k, mx, mz); if (A && B) D.vip.walks.push([round(A), round(B)]); }
  /* ---- attractions ---- */
  const PP = view.people, paths = PP.paths, glowsOf = {};
  for (const l of LANDMARKS) {
    const s = D.sites[l.id] = {}; for (const k in l) if (typeof l[k] !== 'function') s[k] = l[k]; s.full = true; s.stages = []; s.lookAt = toWorld(l, ...l.look);
    for (let q = 0; q <= 5; q++) {
      const st = await exportLook(P, l, q); s.stages.push(st); if (!q) continue;
      const Q = paths.site(l, q); st.spots = Q.spots.map((o) => Q.place(o).map(r3)); st.enter = Q.spots.map((o) => round(Q.enter(o))); st.leave = Q.spots.map((o) => round(Q.leave(o, 0))); st.exit = [Q.exits[0].x, Q.exits[0].z];
    }
    if (view.sites[l.id].shut) await mesh(M(l.id + '_closed'), [[view.sites[l.id].shut.geometry, null]]);
    const h = PP.places[l.id]; Object.assign(s, { head: [h.gx, h.gz], dir: [h.dx, h.dz] });
    /* the queue and all the ways between the places are worked out by tools/queues.py and tools/routes.gd */
    view.select(l); const rim = kids[0].children.at(-1); await mesh(M(l.id + '_frame'), [[rim.geometry, null]]); for (let q = 1; q <= 5; q++) { await exportPicture(P, l, q); }
  }
  view.select(null); D.entrances = ENTRANCES;
  /* where people come into town, one spot for each side of the street, and the doors of the houses the locals come out of */
  D.starts = {}; { const g = paths.grid, at = (c) => c < 0 ? null : [g.X0 + (c % g.W + 0.5) * g.S, g.Z0 + (Math.floor(c / g.W) + 0.5) * g.S].map(r3); for (const e of new Set([...ENTRANCES, ...(W.parking ? ['parking'] : [])])) D.starts[e] = [0, 1, 2].map((k) => at(paths.tree(e, k).start)).filter(Boolean);
    /* cut off here, but tools/town_ground.py opens more pavement: then on its two sides */
    for (const e in D.starts) if (!D.starts[e].length && NODES[e]) { const [x, z] = NODES[e], q = Streets.edges.find((l) => !l.outer && (l.a === e || l.b === e)), p = q.a === e ? q.pts[0] : q.pts.at(-1); D.starts[e] = [1, -1, 1].map((d) => [r3(x + p[2] * 2.5 * d), r3(z + p[3] * 2.5 * d)]); } }
  D.doors = W.homes.map((q) => [q.x + Math.sin(q.ry) * (q.d / 2 + 1.5), q.z + Math.cos(q.ry) * (q.d / 2 + 1.5)]).filter(([x, z]) => paths.stand(x, z)).map((p) => p.map(r3));
  /* and the houses that stand wall to wall (tools/web/js/blocks.js): a door wherever one of their two sides has room to walk in front of it */
  for (const b of (window.bodies || []).filter((q) => Array.isArray(q[0]))) for (const [i, o] of [[1, 4], [4, 1]]) {
    const [x, z] = b[i], dx = x - b[o][0], dz = z - b[o][1], l = Math.hypot(dx, dz) || 1, p = [x + dx / l * 1.5, z + dz / l * 1.5].map(r3);
    if (paths.stand(...p) && !D.doors.some((q) => Math.hypot(q[0] - p[0], q[1] - p[1]) < 9)) { D.doors.push(p); break; }
  }
  if (view.sites.circus) { for (let i = 0; i < 4; i++) await mesh(M('chariot' + i), [[EXTRA.chariot(i), null]]); for (let i = 0; i < 2; i++) await mesh(M('fighter' + i), [[EXTRA.fighter(i), null]]); D.extras.circus = { half: CIR.half }; }
  const g = paths.grid, Z = new Uint8Array(g.W * g.H); for (let j = 0; j < g.H; j++) for (let i = 0; i < g.W; i++) Z[j * g.W + i] = paths.zebra(g.X0 + (i + 0.5) * g.S, g.Z0 + (j + 0.5) * g.S); await send(`tools/raw/${P}/walk.map`, new Blob([g.ok, Z])); D.grid = { S: g.S, X0: g.X0, Z0: g.Z0, W: g.W, H: g.H };
  /* ---- traffic ---- */
  const T = view.traffic, all = [], id = new Map(), zi = new Map(W.zebras.map((p, i) => [p, i])), add = (s, o) => { if (id.has(s)) return id.get(s); id.set(s, all.length); all.push(Object.assign({ pts: s.pts.map((p) => [r3(p[0]), r3(p[1])]), zebras: s.zebras.map((q) => [zi.get(q.z.p), r3(q.d)]) }, o)); return all.length - 1; }, dirs = [], turns = [];
  const high = (e, l) => ({ up: l.pts.map((p) => { let best = 1e9, at = 0; e.pts.forEach((q, i) => { const d = Math.hypot(q[0] - p[0], q[1] - p[1]); if (d < best) { best = d; at = i; } }); return r3(deckAt(e, at / (e.pts.length - 1) * e.len)); }) });      // how high above the ground, for each point
  for (const e of Streets.roads) { dirs.push([e.a, e.b, e]); if (!e.oneway) dirs.push([e.b, e.a, e]); } for (const [a, b, e] of dirs) add(T.lane(a, b), { a, b, ring: !!e.ring, outer: !!e.outer, street: r3(e.len), ...(e.twin ? { two: true } : {}), ...(e.air ? high(e, T.lane(a, b)) : {}) });
  for (const [a, b] of dirs) if (Streets.deg[b] > 2) for (const [c, d] of dirs) if (c === b && d !== a) { const t = T.turn(a, b, d); turns.push(t); add(t, { node: b, from: id.get(t.from), to: id.get(t.to), bend: r3(t.bend) }); }
  for (const t of turns) all[id.get(t)].clash = turns.filter((u) => u !== t && u.node === t.node && u.from !== t.from && t.pts.some((p) => u.pts.some((q) => Math.hypot(p[0] - q[0], p[1] - q[1]) < 1.75))).map((u) => id.get(u)); D.traffic = { paths: all, deg: Streets.deg, zebras: W.zebras.length, counts: CITY.traffic };
  /* ---- light of the lamps: the town, the cafes and one patch per attraction and look, as in night.js ---- */
  const { LS, w, d, x0, z0, blank, pour, halo, cut } = lampLight(P); D.lamps = { w, h: d, x0, z0, S: LS };
  const port = new Kit(77); if (CITY.theme.harbour) CITY.theme.harbour(port); const town = [...W.glows.filter((q) => !W.parkGlows.includes(q)), ...port.glows, ...posts.map((p) => [p.q.x + p.n[0] * 3.6, 2.6, p.q.z + p.n[1] * 3.6, SERVICE_LOOK[p.id].glow, 1.15])], base = blank(); for (const q of town) pour(base, q[0], q[2], q[4], q[3]);
  if (CITY.theme.roadGlow) { const [c, s, r] = CITY.theme.roadGlow; for (const e of [...Streets.edges, ...Streets.decks]) for (let i = 1; i < e.pts.length; i += 3) pour(base, e.pts[i][0], e.pts[i][1], s, c, r); }      // the streets for cars lie in golden light
  await send(`tools/raw/${P}/lamps.f32`, base); D.halos = town.map(halo);
  const cafe = blank(); for (const q of W.cafeGlows) pour(cafe, q[0], q[2], q[4], q[3]); D.cafes = { patch: await cut(cafe, 'lamps_cafes'), halos: W.cafeGlows.map(halo) };
  if (W.layers.length) D.layers = {}; for (const { id, glows, spots } of W.layers) { const l = blank(); for (const q of glows) pour(l, q[0], q[2], q[4], q[3], q[5]); D.layers[id] = { patch: await cut(l, 'lamps_' + id), halos: glows.map(halo), spots: (spots.length ? spots : glows).filter((_, i) => i % 3 === 0).map((q) => [r3(q[0]), r3(q.length > 3 ? q[2] : q[1])]) }; }
  if (W.parkGlows.length) { const park = blank(); for (const q of W.parkGlows) pour(park, q[0], q[2], q[4], q[3], q[5]); D.park = { patch: await cut(park, 'lamps_park'), halos: W.parkGlows.map(halo) }; }
  for (const l of LANDMARKS) for (let q = 1; q <= 5; q++) await lightSight(P, l, q, D.sites[l.id].stages[q]);
  for (const t of D.transit || []) for (let q = 0; q < t.looks.length; q++) { const g = t.looks[q], sum = blank(); for (const e of g) pour(sum, e[0], e[2], e[4], e[3]); t.looks[q] = { patch: await cut(sum, `lamps_${t.id}_${q}`), halos: g.map(halo) }; }
  for (const i in D.sites) for (const st of D.sites[i].stages) delete st.glows;
  /* ---- the city itself: names, words, projects and goals ---- */
  const C0 = CITY; D.city = { id: P, name: C0.name, country: C0.country, lat: C0.lat, lon: C0.lon, pin: C0.pin || [C0.lat, C0.lon], stars: C0.stars, hero: C0.hero, tagline: C0.tagline, text: C0.text, stages: C0.stages, start: C0.start || null,
    projects: PROJECTS.map((p) => ({ id: p.id, cost: p.cost, mult: p.mult, icon: p.icon, name: p.name, text: p.text })), goals: QUESTS.map(goalOf), tourists: C0.touristLines, guides: C0.guideLines };
  Object.assign(D, { map: MAP, haze: X.hex(new THREE.Color(W.land.haze)) });
  /* a city can have its own light (same columns as SKY in night.js) */
  if (CITY.light) { const c = (v) => X.hex(new THREE.Color(v)); Object.assign(D, { sun: CITY.light.sun, sky: CITY.light.sky.map(([h, sun, p, up, down, q, haze, m, n]) => ({ h, sun: c(sun), p, up: c(up), down: c(down), q, haze: c(haze), m, n })) }); }
  await send(`data/${P}.json`, JSON.stringify(D)); return { city: P, models: Object.keys(X.log).length, json: JSON.stringify(D).length };
}

/* One model for everybody; the shader shows only what each of them wears: tourists a camera, hat and pack, locals a shopping bag. */
async function exportPerson(bodies) {
  if (!bodies) { const probe = new THREE.Group(); buildWorld(probe); bodies = view.root.children.slice(1 + probe.children.length).filter((m) => m.isInstancedMesh && !m.material.isShaderMaterial); }
  const cam = new Kit(71), bag = new Kit(72); cam.ao = bag.ao = false;
  cam.box(0, 0.13, 0.22, 0.27, 0.17, 0.12, '#2b2e38'); cam.box(0, 0.3, 0.22, 0.1, 0.05, 0.08, '#2b2e38'); cam.box(0, 0.16, 0.3, 0.12, 0.12, 0.08, '#8fc7e8'); for (const d of [-1, 1]) cam.box(d * 0.13, 0.27, 0.17, 0.045, 0.24, 0.04, '#c9372f', { rz: d * -0.3 });
  bag.box(0.4, -0.3, 0.02, 0.1, 0.27, 0.27, '#d9b27c'); for (const d of [-0.07, 0.07]) bag.box(0.4, -0.03, 0.02 + d, 0.03, 0.13, 0.03, '#8a6440');
  await X.mesh('person', [...bodies.slice(0, 10).filter((m, i) => i !== 8).map((m, i) => [m.geometry, null, i]), [cam.geometry(), null, 9], [bag.geometry(), null, 10]]);   // leg leg body head hairA hairB hat pack flag camera bag
}

/* What every city shares: people, vehicles, the globe, icons and the rules of the game. */
async function exportShared() {
  Game.save = () => {}; const { mesh, send, r3 } = X, kids = view.root.children, probe = new THREE.Group(); buildWorld(probe); const n = probe.children.length;
  const inst = kids.slice(1 + n), bodies = inst.filter((m) => m.isInstancedMesh && !m.material.isShaderMaterial);
  await exportPerson(bodies);
  const cars = {}; let at = 10; for (const id in CAR_KINDS) { await mesh('car_' + id, [[bodies[at].geometry, null, 1], [bodies[at + 1].geometry, null, 0]]); at += 2; cars[id] = { len: CAR_KINDS[id].len, speed: CAR_KINDS[id].speed, colors: CAR_KINDS[id].colors }; }
  const own = view.traffic.cars.filter((c) => c.mesh && !c.service); for (const c of own.filter((c) => c.id === 'vespa').slice(0, 6).map((c, i) => [c, i])) await mesh('vespa' + c[1], [[c[0].mesh.geometry, null]]);
  await mesh('bus', [[own.find((c) => c.id === 'bus').mesh.geometry, null]]);
  const trucks = {}; for (const id in TRUCKS) { const g = truckMesh(id); await mesh('truck_' + id, [[g.geometry, null]]); for (let i = 0; i < 2; i++) await mesh(`truck_${id}_lamp${i}`, [[g.userData.lamps[i].geometry, null]]); }
  for (let i = 0; i < 6; i++) await mesh('bag' + i, [[EXTRA.bag(i), null]]);
  /* ---- the globe ---- */
  if (!Globe.scene) Globe.build();
  await mesh('globe_plane', [[Globe.plane.geometry, null]]);      // the Earth itself comes from tools/globe.py
  /* ---- icons ---- */
  for (const k in ICONS) { const box = k.startsWith('cash') ? 'width="192" height="160" viewBox="0 4 48 40"' : 'width="162" height="162" viewBox="-3 -3 54 54"', strip = (s) => s.replace(/^<svg[^>]*>/, `<svg xmlns="http://www.w3.org/2000/svg" ${box}>`); await send(`icons/${k}.svg`, strip(icon(k, 1))); if (!k.startsWith('cash_')) await send(`icons/${k}_s.svg`, strip(icon(k))); }
  /* ---- the rules ---- */
  const hex = X.hex, D = {
    cities: CITIES.map((c) => c.id), cars, look: { SKIN, HAIR, SHIRT, PANTS }, globe: { R: Globe.R, puffs: Globe.puffs.map((m) => m.userData) },
    sky: SKY.map((k) => ({ h: k.h, sun: hex(k.sun), p: k.p, up: hex(k.up), down: hex(k.down), q: k.q, haze: hex(k.haze), m: k.m, n: k.n })), windows: WINDOWS, busy: BUSY, day: DAY,
    stageLevels: STAGE_LEVELS, stageMult: STAGE_MULT, lateStep: LATE_STEP, group: GROUP, starBonus: STAR_BONUS, festa: FESTA, offline: OFFLINE, queue: QUEUE_LINES,
    services: SERVICES, service: { max: SERVICE.max, growth: SERVICE.growth, looks: SERVICE.looks, gems: Array.from({ length: SERVICE.max + 1 }, (_, i) => SERVICE.gems(i)) },
    serviceLook: SERVICE_LOOK, station: STATION
  };
  await send('data/world.json', JSON.stringify(D)); return { models: Object.keys(X.log).length };
}

/* One icon, for when a new one has been drawn. */
async function exportIcon(k) { const s = (t) => t.replace(/^<svg[^>]*>/, '<svg xmlns="http://www.w3.org/2000/svg" width="162" height="162" viewBox="-3 -3 54 54">'); await X.send(`icons/${k}.svg`, s(icon(k, 1))); await X.send(`icons/${k}_s.svg`, s(icon(k))); }

/* Every city in turn, flying there as a player would, then what they share. */
/* The flight is drawn on the globe, so the world menu has to be open for it to land. */
async function goTo(id) { if (CITY.id === id) return; UI.openWorld(); await X.wait(300); await view.travel(id); await X.wait(1500); }
async function exportAll() {
  Game.save = () => {}; Game.w.openAll = true; const done = [];
  for (const id of CITIES.map((c) => c.id)) { await goTo(id); done.push(await exportCity()); }
  await goTo('rome'); done.push(await exportShared()); return done;
}
