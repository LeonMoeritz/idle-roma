/* The world menu's globe: a low-poly Earth with the real attraction models standing on it. */

/* Very rough coastlines as [longitude, latitude]. */
const COASTS = [
  [[-168, 66], [-156, 71], [-128, 70], [-110, 68], [-94, 69], [-82, 67], [-94, 59], [-82, 55], [-79, 52], [-78, 60], [-70, 61], [-64, 58], [-56, 52], [-66, 49], [-61, 46], [-70, 43], [-74, 40], [-76, 35], [-81, 31], [-80, 25], [-83, 29], [-90, 30], [-97, 27], [-97, 21], [-91, 18], [-87, 21], [-88, 16], [-83, 14], [-82, 9], [-78, 8], [-85, 11], [-95, 16], [-105, 20], [-110, 26], [-114, 31], [-110, 23], [-117, 32], [-124, 40], [-124, 48], [-134, 57], [-150, 60], [-160, 56], [-165, 61]],
  [[-78, 8], [-72, 12], [-62, 10], [-52, 5], [-50, 0], [-35, -6], [-39, -15], [-41, -22], [-48, -27], [-57, -36], [-65, -42], [-69, -52], [-74, -50], [-73, -38], [-70, -18], [-81, -5], [-79, 2]],
  [[-17, 15], [-16, 24], [-9, 32], [-5, 36], [10, 37], [11, 33], [20, 31], [32, 31], [35, 28], [39, 18], [43, 12], [51, 12], [43, -1], [40, -12], [35, -22], [31, -30], [19, -35], [14, -22], [13, -8], [9, 2], [4, 6], [-8, 4], [-14, 10]],
  [[44, -13], [50, -15], [47, -25], [44, -23]],
  [[-9, 43], [-9, 37], [-5, 36], [0, 39], [4, 43], [9, 44], [12, 42], [16, 38], [18, 40], [13, 45], [19, 42], [23, 36], [27, 40], [36, 36], [35, 31], [39, 21], [44, 13], [55, 17], [59, 23], [51, 25], [48, 30], [57, 26], [67, 25], [73, 20], [77, 8], [80, 14], [88, 22], [94, 17], [98, 9], [103, 1], [101, 13], [106, 9], [109, 13], [106, 20], [114, 22], [121, 29], [120, 36], [126, 35], [129, 36], [128, 40], [140, 50], [141, 59], [156, 58], [160, 53], [163, 60], [178, 64], [178, 69], [140, 73], [105, 78], [70, 73], [55, 69], [42, 67], [31, 70], [20, 70], [11, 63], [5, 60], [10, 55], [13, 56], [18, 60], [22, 65], [25, 60], [20, 55], [9, 54], [3, 51], [-4, 48], [-1, 44]],
  [[-6, 50], [1, 51], [0, 54], [-3, 58], [-6, 57], [-4, 54]], [[-10, 52], [-6, 52], [-6, 55], [-10, 54]], [[-24, 65], [-14, 65], [-18, 63]],
  [[-55, 60], [-43, 60], [-22, 70], [-20, 80], [-40, 83], [-65, 79], [-55, 70]],
  [[130, 31], [132, 34], [136, 34], [140, 35], [142, 40], [140, 42], [145, 44], [142, 46], [139, 39], [134, 36]],
  [[95, 5], [106, -6], [101, -3]], [[109, 1], [118, 5], [117, -4], [111, -3]], [[106, -6], [115, -8], [106, -7.5]], [[120, 0], [124, 1], [122, -5], [119, -4]], [[120, 18], [124, 12], [126, 7], [121, 10]], [[131, -1], [141, -3], [150, -10], [138, -8]],
  [[114, -22], [122, -18], [131, -11], [136, -12], [141, -11], [146, -19], [153, -26], [150, -37], [140, -38], [130, -32], [116, -35]], [[145, -41], [148, -41], [147, -43]], [[173, -35], [178, -38], [174, -41], [167, -46], [172, -41]],
  [[80, 10], [82, 7], [80, 6]]
];

const Globe = {
  open: false, R: 10, yaw: 0, pitch: 0, tYaw: 0, tPitch: 0, zoom: 0, press0: null, sel: null, flight: null,
  ll(lat, lon, r) { const a = lat * Math.PI / 180, b = lon * Math.PI / 180; return new THREE.Vector3(Math.cos(a) * Math.sin(b) * r, Math.sin(a) * r, Math.cos(a) * Math.cos(b) * r); },
  isLand(lon, lat) {
    if (lat < -68) return true; let hit = false;
    for (const p of COASTS) { let c = false; for (let i = 0, j = p.length - 1; i < p.length; j = i++) { const [x0, y0] = p[i], [x1, y1] = p[j]; if ((y0 > lat) !== (y1 > lat) && lon < (x1 - x0) * (lat - y0) / (y1 - y0) + x0) c = !c; } if (c) hit = true; } return hit;
  },

  build() {
    const R = this.R, scene = this.scene = new THREE.Scene(), ball = this.ball = new THREE.Group(), rand = rng(8); this.cam = new THREE.PerspectiveCamera(30, 1, 1, 200);
    scene.add(new THREE.HemisphereLight('#e8f5ff', '#8a9fd0', 1.9)); const d = new THREE.DirectionalLight('#fff0d2', 2.1); d.position.set(-6, 8, 9); scene.add(d, ball);
    const g = new Kit(3); g.ao = false; g.jitter = 0.03; const src = new THREE.IcosahedronGeometry(1, 34).attributes.position.array, key = (a, b) => Math.round((a[0] + b[0]) * 4000) + '|' + Math.round((a[1] + b[1]) * 4000) + '|' + Math.round((a[2] + b[2]) * 4000), seen = new Map(), sea = [], up = 1.014;
    for (let i = 0; i < src.length; i += 9) {
      const v = [0, 3, 6].map((o) => [src[i + o], src[i + o + 1], src[i + o + 2]]), m = [0, 1, 2].map((q) => (v[0][q] + v[1][q] + v[2][q]) / 3), l = Math.hypot(...m), lat = Math.asin(m[1] / l) * 180 / Math.PI, lon = Math.atan2(m[0], m[2]) * 180 / Math.PI, n = rand();
      if (!this.isLand(lon, lat)) { g.raw(v.flat().map((q) => q * R), n < 0.15 ? '#3fb4e8' : n < 0.3 ? '#2f9fdc' : '#36a9e2'); continue; }
      const dry = (lat > 13 && lat < 33 && lon > -18 && lon < 62) || (lat > 36 && lat < 47 && lon > 60 && lon < 112) || (lat < -19 && lat > -31 && lon > 116 && lon < 144) || (lat < -17 && lat > -30 && lon > 13 && lon < 23), ice = lat > 70 || lat < -62 || (lon < -20 && lon > -62 && lat > 61), cold = lat > 57;
      g.raw(v.flat().map((q) => q * R * up), ice ? (n < 0.5 ? '#f6fbff' : '#e3f0fa') : dry ? (n < 0.5 ? '#f0cd86' : '#e6bb6c') : cold ? (n < 0.5 ? '#6fae6a' : '#82bd78') : n < 0.33 ? '#8fcb52' : n < 0.66 ? '#7fbf48' : '#a0d45c');
      for (const [a, b] of [[0, 1], [1, 2], [2, 0]]) { const id = key(v[a], v[b]); seen.has(id) ? seen.set(id, null) : seen.set(id, [v[a], v[b]]); }
    }
    for (const e of seen.values()) if (e) g.raw([...e[0].map((q) => q * R * up), ...e[1].map((q) => q * R * up), ...e[1].map((q) => q * R * 0.99), ...e[0].map((q) => q * R * up), ...e[1].map((q) => q * R * 0.99), ...e[0].map((q) => q * R * 0.99)], '#d9b77c');
    const add = (m) => { ball.add(m); return m; }; add(g.mesh({ cast: false }));
    const stand = (o, lat, lon, r, turn = 0) => { const p = this.ll(lat, lon, r); o.position.copy(p); o.quaternion.setFromUnitVectors(Kit._up, p.clone().normalize()).multiply(new THREE.Quaternion().setFromAxisAngle(Kit._up, turn)); return o; };
    /* mountains and woods, for scale */
    const hills = new Kit(4); hills.ao = false; for (const [lat, lon, n, s] of [[43, 45, 4, 0.8], [30, 86, 9, 1.4], [40, -110, 8, 1.1], [-20, -67, 6, 1.1], [-38, -71, 4, 1], [62, 60, 4, 0.8], [50, 95, 5, 1], [8, 38, 4, 0.9]]) for (let i = 0; i < n; i++) { const o = stand(new THREE.Object3D(), lat + (rand() - 0.5) * 9, lon + (rand() - 0.5) * 18, R * up - 0.02); o.updateMatrix(); hills.stack.push(hills.m); hills.m = o.matrix.clone(); const h = (0.35 + rand() * 0.4) * s; hills.cyl(0, 0, 0, 0, h * 0.75, h, 5, '#a59a92'); hills.cyl(0, h * 0.62, 0, 0, h * 0.3, h * 0.4, 5, '#ffffff'); hills.m = hills.stack.pop(); }
    for (let i = 0; i < 420; i++) { const lat = (rand() - 0.4) * 120, lon = rand() * 360 - 180; if (!this.isLand(lon, lat) || (lat > 12 && lat < 34 && lon > -18 && lon < 62) || lat > 64 || CITIES.some((c) => Math.hypot(c.lat - lat, c.lon - lon) < 6)) continue; const o = stand(new THREE.Object3D(), lat, lon, R * up - 0.02); o.updateMatrix(); hills.stack.push(hills.m); hills.m = o.matrix.clone(); hills.cyl(0, 0, 0, 0, 0.11, 0.3, 5, rand() < 0.5 ? C.pine : C.leaf); hills.m = hills.stack.pop(); }
    add(hills.mesh({ cast: false }));
    /* each city's finest attraction, finished, on a round base */
    this.pins = CITIES.map((c) => { const l = c.landmarks.find((q) => q.id === c.hero), k = new Kit(105), out = { jets: [], flames: [], h: 5 }; l.build(k, 5, out); const m = new THREE.Mesh(k.geometry(), MAT), s = 1.5 / Math.max(l.w, l.d, out.h * 0.9), o = new THREE.Group(); m.scale.setScalar(s); m.position.y = 0.06; m.rotation.y = 0.5; const b = new Kit(2); b.ao = false; b.cyl(0, -0.1, 0, 0.98, 1.02, 0.15, 18, C.gold); b.cyl(0, 0.03, 0, 0.9, 0.9, 0.03, 18, '#fff3dc'); o.add(m, b.mesh({ cast: false })); stand(o, ...(c.pin || [c.lat, c.lon]), R * up); ball.add(o); return { c, o, h: out.h * s }; });
    const p = new Kit(6); p.ao = false; p.box(0, 0, 0, 0.2, 0.2, 1, C.white, { taper: 0.9 }); p.ball(0, 0.1, 0.5, 0.12, C.white); p.box(0, 0.06, 0.05, 1.3, 0.04, 0.28, C.red); p.box(0, 0.1, -0.42, 0.5, 0.04, 0.16, C.red); p.box(0, 0.1, -0.42, 0.04, 0.32, 0.18, C.red); this.plane = p.mesh({ cast: false }); this.plane.visible = false; ball.add(this.plane);
    this.puffs = Array.from({ length: 12 }, (_, i) => { const q = new Kit(60 + i); q.ao = false; q.glow = 0.35; for (let j = 0; j < 4; j++) q.ball((j - 1.5) * 0.42, q.rand() * 0.15, (q.rand() - 0.5) * 0.4, 0.3 + q.rand() * 0.18, C.white, { detail: 0, sy: 0.6 }); const m = q.mesh({ cast: false }); ball.add(m); m.userData = { lat: (rand() - 0.5) * 110, lon: rand() * 360, v: 0.6 + rand() }; return m; });
    this.stand = stand;
  },
  show(c) { if (!this.scene) this.build(); this.open = true; this.zoom = 0; this.look(c, true); },
  /* Cities sit a little above the middle, so their landmarks are seen from the side. */
  look(c, now) { this.sel = c; const [lat, lon] = c.pin || [c.lat, c.lon]; this.turn(lat, lon); if (now) { this.yaw = this.tYaw - 1.1; this.pitch = this.tPitch; } },
  turn(lat, lon) { this.tYaw = -lon * Math.PI / 180; this.tPitch = Math.max(-0.6, Math.min(1, (lat - (innerWidth < innerHeight * 0.85 ? 4 : 20)) * Math.PI / 180)); const d = this.tYaw - this.yaw; this.yaw = this.tYaw - Math.atan2(Math.sin(d), Math.cos(d)); },
  press(e, canvas) { canvas.setPointerCapture(e.pointerId); this.press0 = [e.clientX, e.clientY]; },
  drag(e) { if (!this.press0) return; const s = 0.0042; this.tYaw += (e.clientX - this.press0[0]) * s; this.tPitch = Math.max(-1.1, Math.min(1.25, this.tPitch + (e.clientY - this.press0[1]) * s)); this.press0 = [e.clientX, e.clientY]; },
  drop() { this.press0 = null; },
  fly(a, b, sec) { return new Promise((done) => { const A = this.ll(...(a.pin || [a.lat, a.lon]), 1), B = this.ll(...(b.pin || [b.lat, b.lon]), 1); this.flight = { A, B, t: 0, from: performance.now(), sec, done, high: 0.06 + A.angleTo(B) * 0.14 }; this.sel = b; }); },
  draw(renderer, W, H, t, dt) {
    const k = 1 - Math.exp(-dt * 4.5); this.yaw += (this.tYaw - this.yaw) * k; this.pitch += (this.tPitch - this.pitch) * k; this.zoom += (1 - this.zoom) * (1 - Math.exp(-dt * 3));
    this.ball.rotation.set(this.pitch, 0, 0); this.ball.rotateY(this.yaw);
    const cam = this.cam, tall = W < H * 0.85; cam.aspect = W / H; cam.fov = 30; const dist = (tall ? 14 / Math.max(0.42, W / H) + 27 : 40) + (1 - this.zoom) * 26; cam.position.set(0, 0, dist); cam.lookAt(0, 0, 0); cam.setViewOffset(W, H, 0, H * (tall ? 0.105 : 0.085), W, H); cam.updateProjectionMatrix(); cam.updateMatrixWorld();
    for (const m of this.puffs) { const u = m.userData; this.stand(m, u.lat, u.lon + t * u.v, this.R * 1.09); }
    for (const p of this.pins) { const on = p.c === this.sel, s = (on ? 1.16 + Math.sin(t * 3) * 0.02 : 0.86) * (Game.isOpen(p.c) ? 1 : 0.86); p.s = (p.s || s) + (s - (p.s || s)) * k; p.o.scale.setScalar(p.s); }
    const f = this.flight; if (f) {
      f.t = Math.min(1, (performance.now() - f.from) / 1000 / f.sec); const at = (u) => { const e = u * u * (3 - 2 * u), w = f.A.angleTo(f.B), v = f.A.clone().multiplyScalar(Math.sin((1 - e) * w) / Math.sin(w)).add(f.B.clone().multiplyScalar(Math.sin(e * w) / Math.sin(w))); return v.multiplyScalar(this.R * (1.1 + Math.sin(e * Math.PI) * f.high)); }, p = at(f.t), n = at(Math.min(1, f.t + 0.02)), o = at(Math.max(0, f.t - 0.02)), dir = n.sub(o).normalize(), up = p.clone().normalize(), q = 180 / Math.PI; this.turn(Math.asin(up.y) * q, Math.atan2(up.x, up.z) * q); const x = new THREE.Vector3().crossVectors(up, dir).normalize();
      this.plane.visible = true; this.plane.position.copy(p); this.plane.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, new THREE.Vector3().crossVectors(dir, x), dir)); if (f.t >= 1) { this.flight = null; this.plane.visible = false; f.done(); }
    }
    renderer.render(this.scene, cam); this.ball.updateMatrixWorld(); const v = new THREE.Vector3(), q = new THREE.Vector3();
    for (const p of this.pins) { p.o.getWorldPosition(q); const front = q.z / this.R, sn = Math.max(0, q.y / this.R), cs = Math.sqrt(Math.max(0, 1 - sn * sn)); v.copy(q); /* just clear of the model as seen on screen */ v.y += p.s * Math.max(0.72 * cs + p.h * sn * 0.6, p.h * sn) + 0.14; v.x += q.x / this.R * p.h * p.s * 0.5; v.project(cam); UI.pin(p.c, (v.x + 1) / 2 * W, (1 - v.y) / 2 * H, front > 0.3); }
  }
};
