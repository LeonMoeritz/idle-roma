/* Tourists, guides and VIPs. Every body part is one instanced mesh, so a few
   hundred people cost about ten draw calls. Also the particle effects. */

const SKIN = ['#f7cfa8', '#eab98a', '#c98d5e', '#8f5d3f', '#6b4330', '#f3c39b'];
const HAIR = ['#3a2a2a', '#6b4128', '#c98a3a', '#f0c75e', '#8a3b24', '#24242e', '#d8d3cf'];
const SHIRT = ['#e8483f', '#ffffff', '#3d8bea', '#ffc629', '#36b08f', '#f58ab0', '#8a5fd0', '#ff8f3d', '#58c7e8', '#f6e3bd'];
const PANTS = ['#3a4a7a', '#4d4f63', '#c9a46a', '#7a5238', '#e9e0d0', '#2f6f8f'];
const MAX_PEOPLE = 330;

/* Unused instances would show up black and piled at the map origin: make every slot white and zero-sized. */
function whiten(m, n) { const w = new THREE.Color('#fff'), z = new THREE.Matrix4().makeScale(0, 0, 0); for (let i = 0; i < n; i++) { m.setColorAt(i, w); m.setMatrixAt(i, z); } }

function buildPeople(scene, world) {
  const part = (fn, n = MAX_PEOPLE, cast = true) => {
    const k = new Kit(2); k.ao = false; k.jitter = 0.01; fn(k);
    const m = new THREE.InstancedMesh(k.geometry(), MAT, n); m.castShadow = cast; m.receiveShadow = false; m.frustumCulled = false;
    whiten(m, n); m.instanceMatrix.setUsage(THREE.DynamicDrawUsage); scene.add(m); return m;
  };
  const W = '#ffffff';
  const P = {
    leg1: part((k) => { k.box(-0.1, -0.4, 0, 0.16, 0.4, 0.19, W); k.box(-0.1, -0.42, 0.04, 0.17, 0.1, 0.27, '#4a4a55'); }),
    leg2: part((k) => { k.box(0.1, -0.4, 0, 0.16, 0.4, 0.19, W); k.box(0.1, -0.42, 0.04, 0.17, 0.1, 0.27, '#4a4a55'); }),
    body: part((k) => { k.box(0, 0, 0, 0.44, 0.48, 0.3, W, { taper: 0.82 }); for (const d of [-1, 1]) k.box(d * 0.26, 0.05, 0.02, 0.12, 0.38, 0.15, '#f1ece6', { rz: d * 0.16 }); }),
    head: part((k) => { k.box(0, 0, 0, 0.46, 0.22, 0.42, W, { taper: 1.06 }); k.box(0, 0.22, 0, 0.488, 0.2, 0.445, W, { taper: 0.82 }); for (const d of [-0.1, 0.1]) k.box(d, 0.13, 0.222, 0.055, 0.085, 0.02, '#2a2020'); }),
    hairA: part((k) => { k.box(0, 0.26, -0.02, 0.54, 0.2, 0.5, W, { taper: 0.78 }); k.box(0, 0.08, -0.2, 0.5, 0.22, 0.12, W); k.box(0.08, 0.28, 0.2, 0.3, 0.1, 0.12, W); }),
    hairB: part((k) => { k.box(0, 0.26, -0.02, 0.54, 0.2, 0.5, W, { taper: 0.78 }); k.box(0, -0.12, -0.22, 0.48, 0.42, 0.14, W); for (const d of [-1, 1]) k.box(d * 0.25, -0.02, -0.05, 0.07, 0.34, 0.28, W); k.ball(0, 0.52, -0.12, 0.13, W, { detail: 0 }); }),
    hat: part((k) => { k.cyl(0, 0.32, 0, 0.42, 0.44, 0.05, 10, W); k.cyl(0, 0.36, 0, 0.22, 0.28, 0.18, 10, W); k.cyl(0, 0.355, 0, 0.285, 0.29, 0.06, 10, '#b4443c'); }),
    pack: part((k) => { k.box(0, 0.04, -0.23, 0.34, 0.38, 0.18, W); k.box(0, 0.08, -0.34, 0.22, 0.16, 0.06, '#e8e0d8'); }),
    toga: part(CITY.vip.model, 6),   // what the city's famous guest wears
    flag: part((k) => { k.cyl(0.34, 0, 0.1, 0.025, 0.025, 1.5, 5, C.woodDark); k.raw([0.34, 1.5, 0.1, 0.34, 1.12, 0.1, 0.92, 1.31, 0.1], C.red, null, (x) => (x - 0.3) * 0.12); }, 16)
  };
  const list = [], zero = new THREE.Matrix4().makeScale(0, 0, 0), col = new THREE.Color();
  const r = Math.random, pick = (a) => a[Math.floor(r() * a.length)];

  const paths = buildPaths(world), KINDS = paths.kinds;
  const free = []; for (let i = MAX_PEOPLE - 1; i >= 0; i--) free.push(i);
  let togas = [0, 1, 2, 3, 4, 5], flags = [...Array(16).keys()];
  function paint(p) {
    const set = (m, c, i = p.i) => { m.setColorAt(i, col.set(c)); m.instanceColor.needsUpdate = true; };
    set(P.leg1, p.pants); set(P.leg2, p.pants); set(P.body, p.shirt); set(P.head, p.skin); set(P.hairA, p.hair); set(P.hairB, p.hair); set(P.hat, p.hatC); set(P.pack, p.packC);
  }
  function make(o) {
    if (!free.length) return null;
    const p = Object.assign({ i: free.pop(), x: 0, y: 0.12, z: 0, ry: 0, ph: r() * 9, speed: 2.1 + r() * 0.9, size: 0.94 + r() * 0.2, grow: 0, moving: false, t: 0, wob: 0.03 + r() * 0.36, show: 1,
      skin: pick(SKIN), hair: pick(HAIR), shirt: pick(SHIRT), pants: pick(PANTS), long: r() < 0.45, hatted: r() < 0.28, hatC: pick(['#f7dfa6', '#ffffff', '#f3b35c', '#e8483f']), packed: r() < 0.35, packC: pick(['#e8483f', '#3d8bea', '#36b08f', '#ffb52e', '#7a5238']) }, o);
    if (r() < 0.14 && !o.kind) p.size *= 0.72;
    paint(p); list.push(p); return p;
  }
  function drop(p) {
    list.splice(list.indexOf(p), 1); for (const k of ['leg1', 'leg2', 'body', 'head', 'hairA', 'hairB', 'hat', 'pack']) P[k].setMatrixAt(p.i, zero); free.push(p.i);
    if (p.toga != null) { P.toga.setMatrixAt(p.toga, zero); togas.push(p.toga); } if (p.flag != null) { P.flag.setMatrixAt(p.flag, zero); flags.push(p.flag); }
  }

  /* ---- matrices ---- */
  const M = new THREE.Matrix4(), B = new THREE.Matrix4(), T = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), v = new THREE.Vector3(), s3 = new THREE.Vector3(), one = new THREE.Vector3(1, 1, 1), zeroQ = new THREE.Quaternion();
  function draw(p, t) {
    const w = p.moving ? Math.sin(p.ph) : 0, bob = p.moving ? Math.abs(Math.cos(p.ph)) * 0.07 : Math.sin(t * 2 + p.i) * 0.012, sc = p.size * Math.min(1, p.grow) * p.show * 1.12;
    if (p.lie || p.tilt > 0) p.tilt = Math.max(0, Math.min(1, (p.tilt == null ? 1 : p.tilt) + (p.lie ? 0.06 : -0.04))); const down = p.tilt || 0;
    e.set(-Math.PI / 2 * down, p.ry, p.moving ? w * 0.05 : 0, 'YXZ'); q.setFromEuler(e); B.compose(v.set(p.x, p.h + (0.42 - 0.22 * down + bob) * sc + (p.hop || 0), p.z), q, s3.set(sc, sc, sc));
    const limb = (m, a) => { e.set(a, 0, 0); q.setFromEuler(e); T.compose(v.set(0, 0, 0), q, one); M.multiplyMatrices(B, T); m.setMatrixAt(p.i, M); };
    limb(P.leg1, w * 0.75); limb(P.leg2, -w * 0.75);
    if (p.toga != null) { P.body.setMatrixAt(p.i, zero); P.toga.setMatrixAt(p.toga, B); } else P.body.setMatrixAt(p.i, B);
    T.compose(v.set(0, 0.47, 0.01), zeroQ, one); M.multiplyMatrices(B, T); P.head.setMatrixAt(p.i, M);
    P.hairA.setMatrixAt(p.i, p.long ? zero : M); P.hairB.setMatrixAt(p.i, p.long ? M : zero); P.hat.setMatrixAt(p.i, p.hatted ? M : zero); P.pack.setMatrixAt(p.i, p.packed ? B : zero);
    if (p.flag != null) P.flag.setMatrixAt(p.flag, B);
  }

  /* ---- behaviour ---- */
  const places = {}, beside = (h, d, o) => [h.gx + h.dx * d + h.dz * o, h.gz + h.dz * d - h.dx * o];   // d = towards the street, o = sideways
  for (const l of LANDMARKS) {
    const [gx, gz] = toWorld(l, ...l.gate), [ex, ez] = toWorld(l, l.gate[0] + l.q[0], l.gate[1] + l.q[1]), h = places[l.id] = { l, gx, gz, dx: ex - gx, dz: ez - gz, inside: [], queue: [], left: 0, guide: null, slots: [], tail: null, post: null };
    /* the queue is as long as the space in front of the street allows */
    for (let d = 0.6; d < 5; d += 0.8) { const row = [beside(h, d, -0.4), beside(h, d, 0.4)]; if (!row.every(([x, z]) => paths.stand(x, z))) break; h.slots.push(...row); } if (!h.slots.length) h.slots.push(beside(h, 0.6, 0));
    const usable = ([x, z]) => paths.stand(x, z) && paths.route(ENTRANCES[0], 0, x, z); for (const d of [4.5, 4.8, 5.2, 4.1, 3.7, 3.3, 2.9]) if (!h.tail) { const p = beside(h, d, 0); if (usable(p)) h.tail = p; }
    for (const o of [-2, -2.4, 2.9, 3.3]) if (!h.post) { const p = beside(h, 0.9, o * Math.sign(l.exit)); if (paths.stand(...p)) h.post = p; }
  }
  const slot = (h, n) => h.slots[Math.min(n, h.slots.length - 1)], stageNow = (id) => view.stage(id), map = (h) => paths.site(h.l, stageNow(h.l.id) || 1);
  /* how many people an attraction holds right now, and how long its queue gets: fewer at night, none when it is closed */
  let crowd = 1; const capOf = (h) => Game.isOpenAt(h.l) ? Math.max(1, Math.round(GROUP[stageNow(h.l.id)] * crowd)) : 0, lineOf = (h) => Game.isOpenAt(h.l) ? Math.max(1, Math.round(Math.min(4 + stageNow(h.l.id), h.slots.length) * crowd)) : 0;
  const go = (p, pts) => { p.path = pts; p.leg = 0; p.from = null; p.skip = 0; p.hidden = false; };
  const putAt = (p, q) => { [p.x, p.y, p.z] = q; p.h = p.y; };
  const face = (p, h) => { const [lx, lz] = toWorld(h.l, ...h.l.look); p.want = Math.atan2(lx - p.x, lz - p.z) + (r() - 0.5) * 0.7; };
  /* Of a few good places, the one with the most room around it. */
  function choose(h) {
    let best = null, most = -1; const spots = map(h).spots;
    for (let i = 0; i < 7; i++) { const q = pick(spots); let room = 9; for (const o of h.inside) if (o.spot) room = Math.min(room, Math.hypot(o.spot.x - q.x, o.spot.z - q.z)); if (room > most) { most = room; best = q; } } return best;
  }
  function arrive(h) {
    const pts = h.tail && map(h).ok && paths.route(pick(ENTRANCES), Math.floor(r() * KINDS), ...h.tail); if (!pts) return;
    const p = make({ place: h, state: 'walk' }); if (!p) return; putAt(p, pts[0]); go(p, paths.stroll(pts, p.wob).slice(1)); h.coming = (h.coming || 0) + 1;
  }
  function leave(p) {
    const h = p.place, m = map(h), e = Math.floor(r() * m.exits.length), out = m.exits[e], way = paths.route(pick(ENTRANCES), Math.floor(r() * KINDS), out.x, out.z); if (!way) { p.t = 2; return; }
    h.inside.splice(h.inside.indexOf(p), 1); h.left++; p.state = 'leave'; const a = m.leave(p.spot, e); go(p, [...a, ...paths.stroll(way.slice().reverse(), p.wob)]); p.yard = a.length;
  }
  function away(p, h) { const way = h.tail && paths.route(pick(ENTRANCES), Math.floor(r() * KINDS), ...h.tail); if (!way) { p.state = 'gone'; return; } p.state = 'leave'; p.yard = 0; p.speed *= 0.9; go(p, paths.stroll(way.slice().reverse(), p.wob)); }
  function enter(p, h) { p.state = 'enter'; p.spot = choose(h); h.inside.push(p); go(p, map(h).enter(p.spot)); }
  function step(p, dt) {
    /* behind a wall, on the way to a seat */
    if (p.skip > 0) { p.moving = false; p.skip -= dt; if (p.skip > 0) return false; putAt(p, p.path[p.leg]); p.hidden = false; p.leg++; p.from = null; return p.leg >= p.path.length; }
    const tgt = p.path && p.path[p.leg]; if (!tgt) { p.moving = false; return true; }
    if (!p.from) p.from = [p.x, p.y, p.z];
    const dx = tgt[0] - p.x, dz = tgt[2] - p.z, d = Math.hypot(dx, dz), mv = p.speed * dt, total = Math.hypot(tgt[0] - p.from[0], tgt[2] - p.from[2]) || 1;
    /* At the kerb: wait while the crossing belongs to the cars. Whoever has waited for a moment asks to cross, and the next car stops. */
    if (p.y < 0.2 && api.traffic) {
      const n = d < 0.65 && p.path[p.leg + 1], e = n ? Math.hypot(n[0] - tgt[0], n[2] - tgt[2]) || 1 : 1, f = n ? (0.65 - d) / e : 0.65 / (d || 1);
      const i = n ? paths.zebra(tgt[0] + (n[0] - tgt[0]) * f, tgt[2] + (n[2] - tgt[2]) * f) : paths.zebra(p.x + dx * f, p.z + dz * f);
      if (i && !paths.zebra(p.x, p.z) && api.traffic.taken(i)) { p.moving = false; p.held = (p.held || 0) + dt; p.asks = p.held > 0.5 ? i : 0; return false; }
    }
    /* let the fire engine out of its garage first */
    if (p.y < 0.2 && d > 0.01 && p.kind !== 'crew' && api.services && api.services.drive(p.x + dx / d * 0.6, p.z + dz / d * 0.6) && !api.services.drive(p.x, p.z)) { p.moving = false; return false; }
    p.held = 0; p.asks = 0;
    if (d <= mv) { p.x = tgt[0]; p.y = tgt[1]; p.z = tgt[2]; p.leg++; p.from = null; if (tgt[3] && p.path[p.leg]) { const n = p.path[p.leg]; p.hidden = true; p.skip = 0.6 + Math.hypot(n[0] - p.x, n[2] - p.z) / p.speed * 0.6; return false; } return p.leg >= p.path.length; }
    p.x += dx / d * mv; p.z += dz / d * mv; p.y = p.from[1] + (tgt[1] - p.from[1]) * Math.min(1, 1 - (d - mv) / total); p.want = Math.atan2(dx, dz); p.moving = true; p.ph += dt * p.speed * 4.2; return false;
  }
  function update(t, dt) {
    crowd = Math.min(1, Game.busy() / 1.35);
    for (const id in places) {
      const h = places[id], s = stageNow(id);
      if (!s) { if (h.inside.length || h.queue.length) clear(h); continue; }
      const open = Game.isOpenAt(h.l), cap = capOf(h), line = lineOf(h); h.t = (h.t || 0) - dt;
      /* closing time: nobody new, the queue goes home and the others make their way to the exit */
      if (!open) { for (const p of h.queue.splice(0)) away(p, h); if (h.open) for (const p of h.inside) p.t = Math.min(p.t, 0.5 + r() * 7); } h.open = open;
      if (open && h.inside.length + h.queue.length + (h.coming || 0) < cap + line + 2 && h.t <= 0) { arrive(h); h.t = 0.35 + r() * 0.7; }
      h.queue.forEach((p, n) => { const [x, z] = slot(h, n); if (p.slot !== n) { p.slot = n; go(p, [[x, 0.15, z]]); } });
      const first = h.queue[0]; h.adm = (h.adm || 0) - dt;
      if (first && first.ready && h.inside.length < cap && h.adm <= 0) { h.queue.shift(); enter(first, h); h.adm = 0.35; }
      if (open && Game.s.guides[id] && !h.guide && h.post && flags.length) { const g = make({ kind: 'guide', state: 'guide', place: h, shirt: C.red, pants: '#e9e0d0', hatted: true, hatC: '#f7dfa6', packed: false, size: 1.12, flag: flags.pop(), x: h.post[0], z: h.post[1], y: 0.15, grow: 0 }); if (g) { g.want = Math.atan2(h.dx, h.dz); h.guide = g; } }
      if (h.guide && (!open || !Game.s.guides[id])) { h.guide.state = 'gone'; h.guide = null; }
    }
    for (let n = list.length - 1; n >= 0; n--) {
      const p = list[n], h = p.place; p.grow += dt * 3;
      const done = p.state === 'look' || p.state === 'guide' ? false : step(p, dt);
      if (done) {
        if (p.state === 'walk') { h.coming--; p.state = 'queue'; p.ready = false; p.slot = -1; h.queue.push(p); }
        else if (p.state === 'queue') { p.ready = true; p.want = Math.atan2(-h.dx, -h.dz); }
        else if (p.state === 'enter') { p.state = 'look'; p.t = 5 + r() * 9; face(p, h); }
        else if (p.state === 'leave' || p.state === 'stroll') p.state = 'gone';
      }
      if (p.state === 'look') { p.moving = false; p.t -= dt; p.hop = Math.max(0, Math.sin(t * 7 + p.i) * (p.cheer > 0 ? 0.22 : 0)); p.cheer = (p.cheer || 0) - dt; if (p.t <= 0 && h.inside.length > capOf(h) * 0.5) { p.hop = 0; leave(p); } }
      if (p.state === 'gone') { p.out = (p.out == null ? 1 : p.out) - dt * 3; p.grow = p.out; if (p.out <= 0) { if (p === vip.p) vip.p = null; drop(p); continue; } }
      if (p.want != null) { let d = p.want - p.ry; d = Math.atan2(Math.sin(d), Math.cos(d)); p.ry += d * Math.min(1, dt * 8); }
      p.h = p.h == null || Math.abs(p.y - p.h) > 1.2 ? p.y : p.h + (p.y - p.h) * Math.min(1, dt * 14); p.show = Math.max(0, Math.min(1, p.show + (p.hidden ? -dt : dt) * 5));
      draw(p, t);
    }
    for (const k in P) P[k].instanceMatrix.needsUpdate = true;
  }
  function clear(h) { for (const p of list.filter((q) => q.place === h && q.kind !== 'guide')) drop(p); h.inside = []; h.queue = []; h.coming = 0; }
  /* Put a crowd in place at once, for first load and newly opened sites. */
  function seed(id) {
    const h = places[id], s = stageNow(id); if (!s || !map(h).ok) return;
    crowd = Math.min(1, Game.busy() / 1.35); h.open = Game.isOpenAt(h.l); const n = Math.round(capOf(h) * 0.7); for (let i = h.inside.length; i < n; i++) { const p = make({ place: h, state: 'look', t: 3 + r() * 10 }); if (!p) return; p.spot = choose(h); h.inside.push(p); putAt(p, map(h).place(p.spot)); face(p, h); p.ry = p.want; }
    for (let i = h.queue.length; i < lineOf(h) - 1; i++) { const p = make({ place: h, state: 'queue' }); if (!p) return; h.queue.push(p); const [x, z] = slot(h, i); putAt(p, [x, 0.15, z]); p.slot = -1; }
  }
  /* After a stage change the old viewpoints may be inside walls. */
  function reseat(id) {
    const h = places[id], group = h.inside; h.inside = [];
    for (const p of group) { p.state = 'look'; p.hop = 0; p.t = 4 + r() * 8; p.spot = choose(h); h.inside.push(p); go(p, null); putAt(p, map(h).place(p.spot)); p.grow = 0; face(p, h); p.ry = p.want; }
    for (const p of list) if (p.place === h && p.state === 'leave' && p.leg < p.yard) { go(p, p.path.slice(p.yard)); putAt(p, p.path[0]); p.yard = 0; p.grow = 0; }
  }
  function cheer(id, sec = 2.5) { for (const p of places[id].inside) p.cheer = sec; }
  const vip = { p: null, next: 45 };
  function spawnVip() {
    if (vip.p || !togas.length) return; const a = pick(CITY.vip.from), b = pick(CITY.vip.to);
    const p = make({ kind: 'vip', state: 'stroll', toga: togas.pop(), size: 1.45, speed: 1.7, hatted: false, packed: false, long: false, hair: '#d8d3cf', pants: '#f7cfa8', wob: 0 }); if (!p) return;
    const [mx, mz] = NODES[pick(CITY.vip.mid)], k = Math.floor(r() * KINDS), A = paths.route(a, k, mx, mz), B = paths.route(b, k, mx, mz); if (!A || !B) { p.state = 'gone'; return; }
    putAt(p, A[0]); go(p, paths.stroll([...A.slice(1), ...B.slice().reverse().slice(1)], 0.15)); vip.p = p; return p;
  }
  const api = { update, list, places, paths, traffic: null, services: null, add(o) { const p = make(o); if (p) putAt(p, [p.x, p.y, p.z]); return p; }, send: go, seed, reseat, cheer, vip, spawnVip, reset() { while (list.length) drop(list[0]); for (const id in places) { const h = places[id]; h.inside = []; h.queue = []; h.coming = 0; h.guide = null; } vip.p = null; } };
  return api;
}

/* ---------- particles: confetti, dust, water jets, flames ---------- */
function buildFx(scene) {
  const make = (n, fn, glow) => { const k = new Kit(4); k.ao = false; k.glow = glow || 0; fn(k); const m = new THREE.InstancedMesh(k.geometry(), MAT, n); m.frustumCulled = false; whiten(m, n); m.count = n; scene.add(m); return m; };
  const BITS = 420, DROPS = 320, FL = 96, bits = make(BITS, (k) => k.box(0, -0.5, 0, 1, 1, 0.35, '#fff'), 0.25), drops = make(DROPS, (k) => k.ball(0, 0, 0, 1, '#dff6ff', { detail: 0 }), 0.35), fl = make(FL, (k) => k.ball(0, 0, 0, 1, '#fff', { detail: 0 }), 1);
  const ps = [], M = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), v = new THREE.Vector3(), s = new THREE.Vector3(), c = new THREE.Color(), zero = new THREE.Matrix4().makeScale(0, 0, 0);
  let next = 0; const R = Math.random;
  function burst(x, y, z, n, colors, o = {}) {
    for (let i = 0; i < n; i++) { const a = R() * 6.28, sp = (o.speed || 5) * (0.4 + R() * 0.8), w = o.w || 0; ps[next] = { x: x + (R() - 0.5) * w, y: y + R() * (o.h || 0.5), z: z + (R() - 0.5) * (o.d || w), vx: Math.cos(a) * sp * (o.spread || 0.6), vy: (o.up == null ? 1 : o.up) * sp, vz: Math.sin(a) * sp * (o.spread || 0.6), g: o.g == null ? 9 : o.g, drag: o.drag || 0, life: (o.life || 1.6) * (0.7 + R() * 0.6), t: 0, size: (o.size || 0.24) * (0.6 + R() * 0.8), r: R() * 6, puff: o.puff }; bits.setColorAt(next, c.set(colors[i % colors.length])); next = (next + 1) % BITS; }
    bits.instanceColor.needsUpdate = true;
  }
  function update(t, dt, jets, flames) {
    for (let i = 0; i < BITS; i++) { const p = ps[i]; if (!p) continue; p.t += dt; if (p.t > p.life) { bits.setMatrixAt(i, zero); ps[i] = null; continue; } p.vy -= p.g * dt; const k = Math.exp(-p.drag * dt); p.vx *= k; p.vz *= k; if (p.drag && p.vy < -2.2) p.vy = -2.2; p.x += p.vx * dt; p.y += p.vy * dt; p.z += p.vz * dt; if (p.y < 0.15) { p.y = 0.15; p.vy = 0; p.vx *= 0.8; p.vz *= 0.8; } const f = p.t / p.life, sc = p.puff ? p.size * (0.5 + f * 2) * (1 - f) * 1.8 : p.size * Math.min(1, (1 - f) * 3); e.set(p.r + p.t * 6, p.r * 2 + p.t * 5, p.t * 4); q.setFromEuler(e); M.compose(v.set(p.x, p.y, p.z), q, s.set(sc, sc, sc)); bits.setMatrixAt(i, M); }
    bits.instanceMatrix.needsUpdate = true;
    let n = 0; e.set(0, 0, 0); q.identity();
    for (const j of jets) { const [x, y, z, dx, dz, up, cnt, life] = j, T = life || 2 * Math.sqrt(2 * up / 9) * 1.25; for (let i = 0; i < cnt && n < DROPS; i++) { const u = ((t / T + i / cnt) % 1) * T, vy = Math.sqrt(2 * 9 * up), a = i * 2.4, sp = 0.35; const sc = 0.11 + 0.06 * (u / T); M.compose(v.set(x + (dx + Math.cos(a) * sp) * u, Math.max(0.3, y + vy * u - 4.5 * u * u), z + (dz + Math.sin(a) * sp) * u), q, s.set(sc, sc * 1.3, sc)); drops.setMatrixAt(n++, M); } }
    for (; n < drops._n; n++) drops.setMatrixAt(n, zero); drops._n = DROPS; drops.instanceMatrix.needsUpdate = true;
    n = 0; for (const [x, y, z, big = 1] of flames) for (let i = 0; i < 4 && n < FL; i++) { const u = (t * 1.5 + i * 0.25 + Math.abs(x)) % 1, sc = 0.21 * big * (1 - u) * (0.8 + Math.sin(t * 20 + i) * 0.2); M.compose(v.set(x + Math.sin(t * 8 + i * 2) * 0.08 * big, y + u * 0.9 * big, z), q, s.set(sc, sc * 1.4, sc)); fl.setMatrixAt(n, M); fl.setColorAt(n, c.set(u < 0.4 ? '#ffd23c' : u < 0.7 ? '#ff9320' : '#f2512b')); n++; }
    for (; n < FL; n++) fl.setMatrixAt(n, zero); fl.instanceMatrix.needsUpdate = true; fl.instanceColor.needsUpdate = true;
  }
  drops._n = DROPS;
  return { burst, update };
}
