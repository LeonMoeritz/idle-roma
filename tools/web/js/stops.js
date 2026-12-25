/* Two city projects that belong to the streets: bus stops beside every sight (and the station and airport),
   and traffic lights at every junction. Their places are fixed when the town is laid out, so houses leave room. */

/* How much of a street's end belongs to the junction, as in traffic.js. */
const streetEnd = (e, end) => Streets.deg[end ? e.b : e.a] < 3 ? 3.5 : Math.max(4.1, e.cross[end] + 1.15);

/* One stop per target, on the nearest straight piece of kerb long enough for a bus.
   s = 1: buses drive from e.a to e.b, s = -1: the other way; the stop is on their right. */
function placeStops(free, markBox, atDoor, zebras) {
  const goals = [...LANDMARKS.map((l) => ({ id: l.id, at: toWorld(l, l.gate[0] + l.q[0] * 4, l.gate[1] + l.q[1] * 4) })), ...(TRANSIT[CITY.id] || []).filter((t) => t.kind !== 'falls').map((t) => ({ id: t.id, node: t.node, at: NODES[t.node] }))], out = [];
  /* people come out of the sights here */
  const exits = LANDMARKS.flatMap((l) => { const { x, z, nx, nz } = fenceOf(l).exit; return [1, 2.5, 4, 5.5].map((d) => toWorld(l, x + nx * d, z + nz * d)); });
  for (const g of goals) {
    let best = null, most = 38;
    for (const e of Streets.edges) { if (e.stub || e.alley || e.main) continue;
      if (e.outer || e.ring || e.bridge || (e.a + e.b).includes('gate')) continue; const n = e.pts.length - 1;
      for (let i = 1; i < n; i++) for (const s of [1, -1]) {
        const p = e.pts[i], d = e.len * i / n; if (d < streetEnd(e, 0) + 2.7 || d > e.len - streetEnd(e, 1) - 2.7) continue;
        const x = p[0] + p[2] * (4.4 + e.wide) * s, z = p[1] + p[3] * (4.4 + e.wide) * s, far = Math.hypot(x - g.at[0], z - g.at[1]); if (far >= most) continue; const ry = Math.atan2(-p[2] * s, -p[3] * s);
        if (!free(x, z, 3.4, 0.9, ry) || atDoor(x, z) || exits.some((q) => Math.hypot(q[0] - x, q[1] - z) < 3.6) || zebras.some((q) => Math.hypot(q[0] - p[0], q[1] - p[1]) < 3.8) || out.some((q) => Math.hypot(q.x - x, q.z - z) < 7)) continue;
        most = far; best = { id: g.id, node: 'bus_' + g.id, hub: g.node || null, x, z, ry, e, s, mid: [p[0] + p[2] * ROAD.off * s, p[1] + p[3] * ROAD.off * s], stand: [p[0] + p[2] * 2.95 * s, p[1] + p[3] * 2.95 * s], door: [p[0] + p[2] * 2.3 * s, p[1] + p[3] * 2.3 * s], along: [p[3] * s, -p[2] * s] };
      }
    }
    if (best) { out.push(best); markBox(best.x, best.z, 4.4, 1.8, best.ry); } else console.warn('no bus stop for ' + g.id);
  }
  return out;
}
function buildStop(k) {   // +z faces the street
  k.box(0, 0.05, -0.1, 3.5, 0.08, 1.3, '#d8c9b0'); for (const x of [-1.5, 1.5]) k.box(x, 0.1, -0.5, 0.12, 2.2, 0.12, '#3f4a5a'); k.box(0, 0.55, -0.52, 2.9, 1.35, 0.06, '#a9dcea'); k.box(0, 2.3, -0.15, 3.5, 0.14, 1.35, '#d92f36'); k.box(0, 2.44, -0.15, 3.3, 0.06, 1.15, '#f4f1ea');
  k.box(-0.3, 0.45, -0.25, 1.9, 0.1, 0.42, C.wood); for (const x of [-1.05, 0.45]) k.box(x, 0.1, -0.25, 0.1, 0.36, 0.3, '#3f4a5a');
  k.cyl(1.75, 0.05, 0.75, 0.06, 0.08, 2.5, 6, '#3f4a5a'); k.box(1.75, 2.1, 0.75, 0.75, 0.75, 0.12, C.gold); for (const z of [0.68, 0.82]) { k.box(1.75, 2.28, z, 0.5, 0.36, 0.04, '#d92f36'); k.box(1.75, 2.42, z, 0.4, 0.14, 0.06, C.white); } k.mark(0, 2.1, 0.1, '#ffe0a8', 0.8);
}

/* Lights stand on the right just before the crossing. Streets that lie opposite each other are green together. */
function placeLights() {
  const out = []; let nr = 0;
  for (const n of Object.keys(NODES)) {
    if (Streets.deg[n] < 3) continue; const arms = Streets.edges.flatMap((e) => [e.a === n ? { e, end: 0, from: e.b } : null, e.b === n ? { e, end: 1, from: e.a } : null]).filter(Boolean); if (arms.some((a) => a.e.ring || a.e.outer)) continue; if (arms.filter((a) => !a.e.alley || a.end).length < 3) continue;      // only two streets lead there, the third goes away from it: no lights
   
    for (const a of arms) { const P = a.e.pts, i = Math.min(3, P.length - 1), q = a.end ? P[P.length - 1 - i] : P[i]; a.dir = Math.atan2(q[1] - NODES[n][1], q[0] - NODES[n][0]); }
    const off = (a, b) => { const d = a.dir - b.dir; return Math.abs(Math.PI - Math.abs(Math.atan2(Math.sin(d), Math.cos(d)))); }, pairs = []; let left = arms.slice(), phases = 0; for (let i = 0; i < arms.length; i++) for (let j = 0; j < i; j++) pairs.push([off(arms[i], arms[j]), arms[i], arms[j]]);
    for (const [d, a, b] of pairs.sort((x, y) => x[0] - y[0])) if (d < 0.9 && left.includes(a) && left.includes(b)) { a.phase = b.phase = phases++; left = left.filter((q) => q !== a && q !== b); } for (const a of left) a.phase = phases++;
    const J = { n, nr: nr++, phases, arms: [] }; out.push(J);
    for (const a of arms) {
      const cross = a.e.alley && !a.end ? 0 : a.e.cross[a.end], arm = { from: a.from, phase: a.phase, e: a.e, end: a.end, post: null }; J.arms.push(arm); if (!cross) continue; const at = cross + 1, p = Streets.cut(a.e.pts, a.end ? a.e.len - at : at, 0.01)[0], s = a.end ? 1 : -1, o = (a.e.bridge ? 3.2 : 3.3) + a.e.wide, x = p[0] + p[2] * o * s, z = p[1] + p[3] * o * s;
      if (Streets.nearest(x, z).d > 2.5) arm.post = { x, z, ry: Math.atan2(-p[3] * s, p[2] * s) };   // facing the cars that come towards the junction
    }
  }
  return out;
}
const LIGHT_Y = [3.05, 2.65, 2.25];   // red, yellow, green
function buildLight(k) { k.cyl(0, 0.08, 0, 0.09, 0.13, 1.95, 6, '#3f4a5a'); k.box(0, 1.98, 0, 0.5, 1.36, 0.3, '#2c3440'); k.box(0, 3.32, 0, 0.6, 0.1, 0.42, '#3f4a5a'); }
