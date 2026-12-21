/* Scene, camera, input, travelling between cities and the frame loop. */
const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
const view = {
  preview: 0, sites: {}, selected: null,
  /* What an attraction looks like right now (0 = building site). */
  stage(id) { return this.preview || Game.stage(id); }
};

function boot(snapshot) {
  Game.load(snapshot && (snapshot.v === 1 || snapshot.v === 2) ? snapshot : null);
  const canvas = document.getElementById('view');
  let renderer;
  try { renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' }); }
  catch (e) { document.getElementById('load').textContent = 'This game needs WebGL, which this browser has switched off.'; return; }
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFSoftShadowMap;
  const scene = new THREE.Scene(), camera = new THREE.PerspectiveCamera(28, 1, 5, 700);
  const hemi = new THREE.HemisphereLight('#dff1ff', '#f2b98a', 1.65); scene.add(hemi);
  const sun = new THREE.DirectionalLight('#fff0d2', 2.15); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.05;
  const SUN = new THREE.Vector3(-0.46, 1, 0.62).normalize(), SUNR = new THREE.Vector3(0, 1, 0).cross(SUN).normalize(), SUNU = SUN.clone().cross(SUNR), SHADOW = [20, 25, 31, 39, 48, 60, 75, 94, 117, 132]; scene.add(sun, sun.target);
  if (calm) fxUniforms.uWind.value = 0.2;

  /* ---- the city on screen: everything in root is thrown away and built again when you travel ---- */
  scene.fog = new THREE.Fog('#ffffff', 100, 500);
  let root, world, people, traffic, services, night, relight = false, fx, hits = [], rims = {}, frame, chariots = [], fighters = [];
  const geos = new Map();
  function model(l, s) {
    const key = l.id + s; if (geos.has(key)) return geos.get(key);
    const k = new Kit(100 + s), out = { jets: [], flames: [], spin: [], move: [], h: 5 }; k.inner = s > 1 ? -0.06 : 0; s ? l.build(k, s, out) : buildSite(k, l, out);
    const g = { geo: k.geometry(), out, glows: k.glows }; geos.set(key, g); return g;
  }
  function border(l, s) { const key = l.id + s + 'b'; if (!geos.has(key)) { const k = buildBorder(new Kit(40 + s), l, s); geos.set(key, { geo: k.geometry(), glows: k.glows }); } return geos.get(key); }
  let jets = [], flames = [];
  function refreshExtras() {
    jets = []; flames = [];
    for (const l of LANDMARKS) { const o = view.sites[l.id].out; for (const j of o.jets) { const [x, z] = toWorld(l, j[0], j[2]); jets.push([x, j[1], z, j[3], j[4], j[5], j[6]]); } for (const f of o.flames) { const [x, z] = toWorld(l, f[0], f[2]); flames.push([x, f[1], z]); } }
  }
  function refresh(l) {
    const v = view.sites[l.id], s = view.stage(l.id); if (v.s === s) return false;
    const m = model(l, s); v.mesh.geometry = m.geo; v.out = m.out; v.s = s; v.border.visible = world.carpets[l.id].visible = s > 0; v.glows = m.glows; if (s) { const b = border(l, s); v.border.geometry = b.geo; v.glows = m.glows.concat(b.glows); } refreshExtras(); relight = true;
    for (const q of v.spin) { v.mesh.remove(q.m); q.geometry.dispose(); }
    v.spin = m.out.spin.map((q) => { const k = new Kit(3); q.fn(k); const part = k.mesh(), hub = new THREE.Group(); hub.add(part); hub.position.set(q.x, q.y, q.z); hub.rotation.y = q.ry; v.mesh.add(hub); return { m: hub, part, speed: q.speed, geometry: part.geometry }; }); return true;
  }
  /* every attraction has its own material, because each is floodlit in its own colour */
  const mats = Array.from({ length: 8 }, () => makeLowPolyMaterial({ side: THREE.DoubleSide }));
  function buildSites() { LANDMARKS.forEach((l, i) => {
    const mat = mats[i], mesh = new THREE.Mesh(new THREE.BufferGeometry(), mat); mesh.castShadow = mesh.receiveShadow = true; mesh.position.set(l.x, 0, l.z); mesh.rotation.y = l.ry; root.add(mesh);
    const hit = new THREE.Mesh(new THREE.BoxGeometry(l.w, 6, l.d).translate(0, 3, 0)); hit.position.copy(mesh.position); hit.rotation.y = l.ry; hit.updateMatrixWorld(); hit.userData.l = l; hits.push(hit);
    const edge = new THREE.Mesh(new THREE.BufferGeometry(), mat); edge.castShadow = edge.receiveShadow = true; mesh.add(edge);
    let shut = null; if (l.hours) { shut = buildClosed(new Kit(45), l).mesh(); shut.visible = false; mesh.add(shut); }
    view.sites[l.id] = { l, mesh, mat, shut, glows: [], border: edge, out: { jets: [], flames: [], h: 4 }, s: -1, pop: 1, spin: [] };
  }); }
  const refreshProjects = () => PROJECTS.forEach((p) => { const on = !!Game.s.projects[p.id] || view.preview === 5; world.show(p.id, on); traffic.show(p.id, on); if (p.id === 'lights') relight = true; });

  /* Gold outline around the selected plot. */
  const rimOf = (l) => rims[l.id] || (rims[l.id] = (() => { const k = new Kit(1), p = PLOTS[l.id], o = plotOutline(p, -0.3); k.ao = false; k.jitter = 0; k.glow = 0.5; rim(k, [...o, o[0]], 0, 0.16, 0.24, C.gold); const m = k.mesh({ cast: false }); frame.add(m); return m; })());
  function select(l) {
    view.selected = l; frame.visible = !!l; if (!l) return;
    frame.position.set(l.x, 0.1, l.z); frame.rotation.y = l.ry; rimOf(l); for (const id in rims) rims[id].visible = id === l.id;
  }

  /* Circus chariots and Colosseum gladiators. */
  const makeChariots = () => [C.red, C.blue, '#2f9e57', C.white].map((color, i) => {
    const k = new Kit(80 + i); for (const x of [-0.28, 0.28]) k.horse(x, 0, 1.1, 0.8, i % 2 ? '#8a5638' : '#f2e6d2', { mane: i % 2 ? C.dark : '#b08a5c' });
    k.box(0, 0.3, -0.3, 0.8, 0.1, 0.8, C.woodDark); k.box(0, 0.35, 0.1, 0.8, 0.55, 0.1, color); for (const x of [-0.38, 0.38]) { k.box(x, 0.35, -0.2, 0.08, 0.4, 0.7, color); k.cyl(x * 1.25 - 0.05, 0.3, -0.3, 0.3, 0.3, 0.1, 8, C.gold, { rz: -Math.PI / 2 }); } k.box(0, 0.36, 0.6, 0.06, 0.06, 1.2, C.woodDark); k.box(0, 0.4, -0.3, 0.34, 0.75, 0.26, color); k.ball(0, 1.32, -0.3, 0.2, '#d69a6d'); k.dome(0, 1.34, -0.3, 0.23, 0.24, 7, C.gold);
    const m = k.mesh(); m.visible = false; root.add(m); return { m, u: i * 0.22, v: 0.042 + i * 0.0022, r: 2.4 + i * 0.8 };
  });
  const makeFighters = () => [C.red, C.blue].map((color, i) => { const k = new Kit(90 + i); k.box(-0.1, 0, 0, 0.16, 0.42, 0.18, '#d69a6d'); k.box(0.1, 0, 0, 0.16, 0.42, 0.18, '#d69a6d'); k.box(0, 0.36, 0, 0.5, 0.2, 0.36, color); k.box(0, 0.52, 0, 0.44, 0.4, 0.28, C.goldDark); k.ball(0, 1.14, 0, 0.21, '#d69a6d'); k.dome(0, 1.16, 0, 0.25, 0.26, 8, C.gold); k.box(0, 1.36, -0.02, 0.07, 0.24, 0.4, color); k.cyl(-0.32, 0.55, 0.2, 0.3, 0.3, 0.07, 10, color, { rx: Math.PI / 2 }); k.box(0.32, 0.7, 0.34, 0.06, 0.06, 0.75, '#e8eef2'); const m = k.mesh(); m.scale.setScalar(1.25); m.visible = false; root.add(m); return m; });
  function animateExtras(t, dt) {
    for (const id in view.sites) for (const q of view.sites[id].spin) q.part.rotation.z += dt * q.speed * (calm ? 0.2 : 1);
    if (!chariots.length) return; const c = view.sites.circus, n = c.out.chariots || 0, half = CIR.half;
    chariots.forEach((h, i) => {
      h.m.visible = i < n; if (i >= n) return; h.u = (h.u + dt * h.v * (1 + 0.18 * Math.sin(t * 0.7 + i * 2))) % 1;
      const r = h.r, L = 4 * half + 2 * Math.PI * r; let d = h.u * L, x, z, ry;
      if (d < 2 * half) { x = half - d; z = -r; ry = -Math.PI / 2; } else if ((d -= 2 * half) < Math.PI * r) { const a = -Math.PI / 2 - d / r; x = -half + Math.cos(a) * r; z = Math.sin(a) * r; ry = Math.atan2(Math.sin(a), -Math.cos(a)); } else if ((d -= Math.PI * r) < 2 * half) { x = -half + d; z = r; ry = Math.PI / 2; } else { d -= 2 * half; const a = Math.PI / 2 - d / r; x = half + Math.cos(a) * r; z = Math.sin(a) * r; ry = Math.atan2(Math.sin(a), -Math.cos(a)); }
      const [wx, wz] = toWorld(c.l, x, z); h.m.position.set(wx, 0.22 + Math.abs(Math.sin(t * 11 + i)) * 0.07, wz); h.m.rotation.y = ry + c.l.ry;
    });
    const col = view.sites.colosseum; fighters.forEach((m, i) => { m.visible = !!col.out.fighters; if (!m.visible) return; const a = t * 0.5 + i * Math.PI, lunge = 0.85 + Math.max(0, Math.sin(t * 4 + i * Math.PI)) * -0.3; m.position.set(col.l.x + Math.cos(a) * lunge, 0.4 + Math.abs(Math.sin(t * 6 + i)) * 0.1, col.l.z + Math.sin(a) * lunge); m.rotation.y = Math.atan2(-Math.cos(a), -Math.sin(a)); });
  }

  /* ---- camera ---- */
  const cam = { x: 31, z: -20, dist: 84, az: Math.PI / 4, tx: 31, tz: -22, tDist: 68, tAz: Math.PI / 4, el: 0.74, lift: 0, tLift: 0, side: 0, tSide: 0, follow: null };
  const limit = () => { cam.tx = Math.min(72, Math.max(-68, cam.tx)); cam.tz = Math.min(60, Math.max(-60, cam.tz)); cam.tDist = Math.min(225, Math.max(26, cam.tDist)); };
  let W = 1, H = 1;
  function resize() {
    W = canvas.clientWidth || innerWidth; H = canvas.clientHeight || innerHeight; renderer.setPixelRatio(Math.min(devicePixelRatio || 1, 2)); renderer.setSize(W, H, false);
    camera.aspect = W / H; camera.fov = W < H ? 34 : 28; camera.updateProjectionMatrix();
  }
  const ro = new ResizeObserver(resize); ro.observe(canvas); resize();
  function focus(l, close = true) { const back = Math.max(0, view.sites[l.id].out.h - 10) / 2 / Math.tan(cam.el); cam.follow = null; cam.tx = l.x - Math.sin(cam.tAz) * back; cam.tz = l.z - Math.cos(cam.tAz) * back; if (close) cam.tDist = Math.min(cam.tDist, (Math.max(l.w, l.d, view.sites[l.id].out.h * 1.05) + 14) * (W < H ? 2.1 : 1.75)); limit(); }
  function look(x, z, dist) { cam.follow = null; cam.tx = x; cam.tz = z; cam.tDist = Math.min(cam.tDist, dist * (W < H ? 1.25 : 1)); limit(); }
  const sv = new THREE.Vector3();
  function placeCamera(dt) {
    const k = calm ? 1 : 1 - Math.exp(-dt * 7); if (cam.follow) { cam.tx = cam.follow.x; cam.tz = cam.follow.z; if (cam.follow.state === 'gone') cam.follow = null; }
    for (const [a, b] of [['x', 'tx'], ['z', 'tz'], ['dist', 'tDist'], ['az', 'tAz'], ['lift', 'tLift'], ['side', 'tSide']]) cam[a] += (cam[b] - cam[a]) * k;
    const ce = Math.cos(cam.el), h = Math.sin(cam.el) * cam.dist, off = cam.lift * cam.dist, ox = Math.sin(cam.az) * off, oz = Math.cos(cam.az) * off;
    camera.position.set(cam.x + ox + Math.sin(cam.az) * ce * cam.dist, h, cam.z + oz + Math.cos(cam.az) * ce * cam.dist); camera.lookAt(cam.x + ox, 1, cam.z + oz); camera.updateMatrixWorld();
    /* Depth has limited precision: start it as far out as the zoom allows, or distant surfaces flicker into each other. */
    camera.near = Math.max(5, cam.dist * 0.2);
    /* Slide the picture sideways so an open side panel never covers the attraction. */
    camera.setViewOffset(W, H, cam.side, 0, W, H);
    /* Shadow frustum tracks the view, snapped to texels so edges do not crawl. */
    const S = sun.shadow.camera, rr = SHADOW.find((q) => q >= cam.dist * 0.64) || SHADOW.at(-1), texel = 2 * rr / 2048; if (S.right !== rr) { S.left = S.bottom = -rr; S.right = S.top = rr; S.near = 1; S.far = 330; S.updateProjectionMatrix(); sun.shadow.normalBias = Math.max(0.05, texel * 0.9); }
    scene.fog.near = cam.dist + 30; scene.fog.far = cam.dist + 340;
    /* whole texels as the sun sees them: along its own right and up directions, not along the map's */
    const a = cam.x * SUNR.x + cam.z * SUNR.z, b = cam.x * SUNU.x + cam.z * SUNU.z, da = Math.round(a / texel) * texel - a, db = Math.round(b / texel) * texel - b;
    sun.target.position.set(cam.x + SUNR.x * da + SUNU.x * db, SUNU.y * db, cam.z + SUNR.z * da + SUNU.z * db); sun.position.copy(sun.target.position).addScaledVector(SUN, 165);
  }
  const project = (x, y, z) => { sv.set(x, y, z).project(camera); return { x: (sv.x + 1) / 2 * W, y: (1 - sv.y) / 2 * H, ok: sv.z < 1 && Math.abs(sv.x) < 1.15 && Math.abs(sv.y) < 1.2 }; };
  const pan = (dx, dy) => { const s = 2 * Math.tan(camera.fov * Math.PI / 360) * cam.dist / H, rx = Math.cos(cam.az), rz = -Math.sin(cam.az), fx0 = Math.sin(cam.az), fz = Math.cos(cam.az); cam.tx -= (dx * rx + dy * fx0 / Math.sin(cam.el)) * s; cam.tz -= (dx * rz + dy * fz / Math.sin(cam.el)) * s; cam.follow = null; limit(); };

  /* ---- input ---- */
  const ptr = new Map(); let moved = 0, pinch = null;
  const ray = new THREE.Raycaster();
  function tap(x, y) {
    ray.setFromCamera(new THREE.Vector2(x / W * 2 - 1, 1 - y / H * 2), camera);
    if (people.vip.p) { const p = people.vip.p, s = project(p.x, 1.2, p.z); if (Math.hypot(s.x - x, s.y - y) < 46) { greetVip(); return; } }
    const h = ray.intersectObjects(hits)[0], u = h && h.object.userData; !u ? UI.close() : u.post ? UI.openServices(u.post) : UI.open(u.l);
  }
  canvas.addEventListener('pointerdown', (e) => { if (Globe.open) return Globe.press(e, canvas); canvas.setPointerCapture(e.pointerId); ptr.set(e.pointerId, [e.clientX, e.clientY]); if (ptr.size === 1) moved = 0; pinch = null; Sound.wake(); });
  canvas.addEventListener('pointermove', (e) => {
    if (Globe.open) return Globe.drag(e); const p = ptr.get(e.pointerId); if (!p) return; const dx = e.clientX - p[0], dy = e.clientY - p[1];
    if (ptr.size === 1) { moved += Math.abs(dx) + Math.abs(dy); p[0] = e.clientX; p[1] = e.clientY; if (moved < 7) return; if (e.buttons & 2 || e.shiftKey) cam.tAz -= dx * 0.008; else { pan(dx, dy); cam.x += (cam.tx - cam.x) * 0.5; cam.z += (cam.tz - cam.z) * 0.5; } }
    else { moved = 99; p[0] = e.clientX; p[1] = e.clientY; const [a, b] = [...ptr.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]), an = Math.atan2(b[1] - a[1], b[0] - a[0]), cx = (a[0] + b[0]) / 2, cy = (a[1] + b[1]) / 2; if (pinch) { cam.tDist *= pinch.d / d; let q = an - pinch.an; q = Math.atan2(Math.sin(q), Math.cos(q)); cam.tAz += q; pan(cx - pinch.cx, cy - pinch.cy); } pinch = { d, an, cx, cy }; limit(); }
  });
  const up = (e) => { if (Globe.open) return Globe.drop(); if (!ptr.has(e.pointerId)) return; const single = ptr.size === 1; ptr.delete(e.pointerId); pinch = null; if (e.type === 'pointerup' && single && moved < 7 && e.button !== 2) { const b = canvas.getBoundingClientRect(); tap(e.clientX - b.left, e.clientY - b.top); } };
  canvas.addEventListener('pointerup', up); canvas.addEventListener('pointercancel', up); canvas.addEventListener('contextmenu', (e) => e.preventDefault());
  canvas.addEventListener('wheel', (e) => { e.preventDefault(); if (Globe.open) return; cam.tDist *= Math.exp(Math.max(-80, Math.min(80, e.deltaY)) * 0.0016); limit(); }, { passive: false });
  const keys = new Set();
  addEventListener('keydown', (e) => { if (/INPUT|SELECT|TEXTAREA/.test(e.target.tagName)) return; const k = e.key.toLowerCase(); keys.add(k); if (k === 'escape') Globe.open ? UI.closeWorld() : UI.close(); if (k === 'q') cam.tAz += Math.PI / 4; if (k === 'e') cam.tAz -= Math.PI / 4; });
  addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase())); addEventListener('blur', () => keys.clear());
  const keyPan = (dt) => { if (Globe.open) return; const v = 620 * dt, f = (a, b) => keys.has(a) || keys.has(b); if (document.activeElement && document.activeElement.closest && document.activeElement.closest('.sheet')) return; if (f('a', 'arrowleft')) pan(v, 0); if (f('d', 'arrowright')) pan(-v, 0); if (f('w', 'arrowup')) pan(0, v); if (f('s', 'arrowdown')) pan(0, -v); };

  function greetVip() { const p = people.vip.p; if (!p) return; const c = Game.vipReward(), s = project(p.x, 2, p.z); UI.float(p, '+' + fmt(c), 'big'); fx.burst(p.x, 1.2, p.z, 40, [C.gold, '#fff3bd', C.purple], { speed: 5 }); Sound.play('vip'); UI.toast(`${CITY.vip.cap} tipped ${fmt(c)} bank notes and 3 gems`); p.state = 'gone'; people.vip.next = 70 + Math.random() * 60; cam.follow = null; return s; }

  /* ---- reactions to game events ---- */
  const confetti = [C.red, C.gold, C.white, C.purple, '#35b89a', C.pink];
  Game.on('upgrade', (l) => { const v = view.sites[l.id]; v.pop = 0; fx.burst(l.x, 0.4, l.z + 1, 12, ['#fff3dc', C.sand, C.gold], { w: l.w * 0.9, d: l.d * 0.9, speed: 3, life: 0.9, size: 0.3 }); Sound.play('up'); people.cheer(l.id, 1); });
  const grow = (l) => { refresh(l); people.reseat(l.id); people.seed(l.id); const v = view.sites[l.id]; v.pop = -0.6; fx.burst(l.x, 0.3, l.z, 110, ['#fff3dc', '#e9cfa2', '#d9bf92'], { w: l.w, d: l.d, speed: 2.8, life: 1, size: 0.5, g: 0.4, puff: true, up: 0.6 }); if (!calm) fx.burst(l.x, v.out.h * 0.6, l.z, 150, confetti, { w: l.w * 0.7, d: l.d * 0.7, speed: 11, spread: 0.45, life: 3, size: 0.32, drag: 1.1, g: 8 }); setTimeout(() => people.cheer(l.id, 4), 500); };
  Game.on('stage', (l) => { if (!view.preview) grow(l); focus(l); Sound.play('stage'); });
  Game.on('unlock', (l) => { if (!view.preview) grow(l); focus(l); Sound.play('stage'); });
  Game.on('project', (p) => { refreshProjects(); Sound.play('stage'); cam.tDist = Math.max(cam.tDist, 110); UI.toast(`${p.name} opened: income everywhere x${p.mult}`); });
  Game.on('hire', (l) => { Sound.play('up'); UI.toast(`${l.guideName} now guides ${l.name}: tours run twice as fast`); });
  Game.on('pay', (l, c) => { const v = view.sites[l.id], now = performance.now(); if (now - (v.lastPay || 0) < 900) { v.owed = (v.owed || 0) + c; return; } v.lastPay = now; UI.float({ x: l.x, z: l.z, y: v.out.h * 0.75 }, '+' + fmt(c + (v.owed || 0))); v.owed = 0; if (view.selected === l) Sound.play('coin'); });
  Game.on('service', (v) => { const { q } = services.posts[v.id]; Sound.play('up'); fx.burst(q.x, 0.4, q.z, 40, ['#fff3dc', '#e9cfa2', SERVICE_LOOK[v.id].main], { w: 8, d: 6, speed: 3.4, life: 1, size: 0.4, puff: true, g: 0.6 }); });
  Game.on('festa', () => { Sound.play('stage'); if (!calm) for (const l of LANDMARKS) if (view.stage(l.id)) fx.burst(l.x, 4, l.z, 40, confetti, { w: l.w, d: l.d, speed: 9, life: 2.6, drag: 1, size: 0.3 }); });
  Game.on('reset', () => { view.preview = 0; UI.close(); enterCity(); });
  view.setPreview = (s) => { view.preview = s; people.reset(); services.reset(); LANDMARKS.forEach((l) => { if (refresh(l)) view.sites[l.id].pop = 0; people.seed(l.id); }); refreshProjects(); };
  function enterCity() {
    if (root) { scene.remove(root); root.traverse((o) => { if (o.geometry) o.geometry.dispose(); if (o.isInstancedMesh) o.dispose(); }); world.land.dispose(); night.dispose(); for (const g of geos.values()) g.geo.dispose(); }
    geos.clear(); jets = []; flames = []; hits = []; rims = {}; chariots = []; fighters = []; view.sites = {}; view.selected = null; view.preview = 0;
    root = new THREE.Group(); scene.add(root); frame = new THREE.Group(); frame.visible = false; root.add(frame);
    world = buildWorld(root); people = buildPeople(root, world); traffic = buildTraffic(root, people, world); fx = buildFx(root); people.traffic = traffic; people.services = services = buildServices(root, world, people, traffic, fx); Object.assign(view, { world, people, traffic, services, fx, root });
    for (const id in services.posts) { const { q } = services.posts[id], hit = new THREE.Mesh(new THREE.BoxGeometry(STATION.w, 6, STATION.d).translate(0, 3, 0)); hit.position.set(q.x, 0, q.z); hit.rotation.y = q.ry; hit.updateMatrixWorld(); hit.userData.post = services.posts[id]; hits.push(hit); }
    buildSites(); LANDMARKS.forEach(refresh); if (view.sites.circus) { chariots = makeChariots(); fighters = makeFighters(); }
    refreshProjects(); LANDMARKS.forEach((l) => people.seed(l.id)); view.night = night = buildNight(root, world, view.sites, services.posts, { hemi, sun, fog: scene.fog });
    const [x, z] = CITY.start || [LANDMARKS[0].x, LANDMARKS[0].z + 5]; Object.assign(cam, { x, z, tx: x, tz: z, dist: 96, tDist: 68, az: Math.PI / 4, tAz: Math.PI / 4, lift: 0, tLift: 0, side: 0, tSide: 0, follow: null }); ptr.clear(); limit();
    UI.enter();
  }
  /* Fly to another city: the plane crosses the globe, a title card covers the rebuild, then the new city opens. */
  let flying = false;
  async function travel(id) {
    if (flying || id === CITY.id || !Game.isOpen(cityOf(id))) return; flying = true; const c = cityOf(id), wait = (ms) => new Promise((f) => setTimeout(f, ms));
    UI.flying(true); Sound.play('fly'); await Globe.fly(CITY, c, calm ? 0.3 : 2.4); const card = UI.curtain(c); await wait(380);
    Game.travel(id); enterCity(); UI.closeWorld(true); UI.flying(false); await wait(250); card.classList.add('out'); setTimeout(() => card.remove(), 600); flying = false; Sound.play('stage');
    if (Game.away) UI.toast(`${c.name} earned ${fmt(Game.away.coins)} bank notes while you were away`); else UI.welcome(c);
  }
  Object.assign(view, { travel, enterCity, focus, look, select, project, model, border, cam, renderer, scene, camera, greetVip, size: () => [W, H], followVip() { if (people.vip.p) { cam.follow = people.vip.p; cam.tDist = 48; } } });

  UI.init(); enterCity();
  if (window.claude && window.claude.hot && window.claude.hot.snapshot) window.claude.hot.snapshot(() => { Game.save(); return Game.w; });

  /* ---- loop ---- */
  let last = performance.now(), clock = 0, saveAt = 0, wall = Date.now(), uiAt = 0;
  function frameStep(now) {
    const real = (Date.now() - wall) / 1000; wall = Date.now();
    const dt = Math.max(0, Math.min(0.05, (now - last) / 1000)); last = now; clock += dt; fxUniforms.uTime.value = clock;
    /* A hidden tab gets no frames: short gaps pay in full, long ones count as time away. */
    if (real > OFFLINE.min) { Game.s.last = Date.now() - real * 1000; Game.welcomeBack(); } else Game.tick(Math.max(dt, real));
    keyPan(dt);
    for (const id in view.sites) { const v = view.sites[id]; if (v.pop < 1) { v.pop = Math.min(1, v.pop + dt * 2.2); const p = Math.max(0, v.pop), w = calm ? 0 : Math.sin(p * Math.PI * 3) * (1 - p) * 0.12, g = v.pop < 0 ? 0.05 + (v.pop + 0.6) / 0.6 * 0.95 : 1; v.mesh.scale.set(1 - w * 0.5, (1 + w) * g, 1 - w * 0.5); } }
    if (Globe.open) { fxUniforms.uNight.value = fxUniforms.uWin.value = 0; Globe.draw(renderer, W, H, clock, dt); UI.frameThumbs(); if ((uiAt -= dt) < 0) { uiAt = 0.25; UI.refreshWorld(); } if ((saveAt -= dt) < 0) { saveAt = 5; Game.save(); } return; }
    if (relight) { relight = false; night.refresh(); } night.update(camera, H, renderer.getPixelRatio()); for (const id in view.sites) { const v = view.sites[id]; if (v.shut) v.shut.visible = v.s > 0 && !Game.isOpenAt(v.l); }
    const vip = people.vip; if (!vip.p) { vip.next -= dt; if (vip.next <= 0) { people.spawnVip(); vip.next = 90; } }
    world.update(clock, cam.dist, camera.position); people.update(clock, dt); traffic.update(clock, dt); services.update(clock, dt); animateExtras(clock, dt); fx.update(clock, dt, jets.concat(services.now.jets), services.now.flames.concat(flames)); if (frame.visible) frame.position.y = 0.16 + Math.sin(clock * 3) * 0.05;
    placeCamera(dt); renderer.render(scene, camera); UI.frame(clock, dt); if ((uiAt -= dt) < 0) { uiAt = 0.2; UI.refresh(); }
    if ((saveAt -= dt) < 0) { saveAt = 5; Game.save(); }
  }
  renderer.setAnimationLoop(frameStep); view.step = frameStep;
  addEventListener('pagehide', () => Game.save()); document.addEventListener('visibilitychange', () => { if (document.hidden) Game.save(); });
  document.getElementById('load').remove();
  if (Game.away) UI.away(Game.away);
}

/* ---------- tiny synth ---------- */
const Sound = {
  ctx: null,
  wake() { if (Game.s.muted) return; try { this.ctx = this.ctx || new (window.AudioContext || window.webkitAudioContext)(); if (this.ctx.state === 'suspended') this.ctx.resume(); } catch (e) { /* no audio */ } },
  note(f, at, len, type, vol) { const c = this.ctx, o = c.createOscillator(), g = c.createGain(), t = c.currentTime + at; o.type = type; o.frequency.value = f; g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + 0.01); g.gain.exponentialRampToValueAtTime(0.0001, t + len); o.connect(g).connect(c.destination); o.start(t); o.stop(t + len + 0.05); },
  play(n) {
    if (Game.s.muted || !this.ctx || this.ctx.state !== 'running') return;
    if (n === 'coin') { this.note(988, 0, 0.09, 'triangle', 0.05); this.note(1319, 0.06, 0.16, 'triangle', 0.05); }
    if (n === 'up') [523, 659, 784].forEach((f, i) => this.note(f, i * 0.05, 0.14, 'triangle', 0.08));
    if (n === 'tap') this.note(620, 0, 0.06, 'triangle', 0.05);
    if (n === 'fly') [262, 330, 392, 494, 587, 740].forEach((f, i) => this.note(f, i * 0.16, 0.5, 'triangle', 0.05));
    if (n === 'vip') [784, 988, 1175, 1568].forEach((f, i) => this.note(f, i * 0.07, 0.25, 'triangle', 0.08));
    if (n === 'stage') [[392, 0], [523, 0.12], [659, 0.24], [784, 0.36], [1047, 0.5]].forEach(([f, t]) => { this.note(f, t, 0.4, 'square', 0.03); this.note(f, t, 0.5, 'triangle', 0.09); });
  }
};
