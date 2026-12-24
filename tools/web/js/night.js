/* Day and night. The sun, the sky light and the haze follow the clock; after dark every lamp in town shines into one
   picture of the city seen from above (the light map), and each surface looks up there how brightly it is lit. */

/* hour, sun or moon colour and strength, light from the sky, from the ground, their strength, haze colour, how much of it, night 0..1 */
const NIGHT = ['#93a8ff', 0.5, '#7688e0', '#332c5c', 0.95, '#141d44', 1, 1], NOON = ['#fff0d2', 2.15, '#dff1ff', '#f2b98a', 1.65, '#ffffff', 0, 0];
const SKY = [
  [0, ...NIGHT], [4.7, ...NIGHT],
  [6, '#ffab8c', 1.05, '#b3aee8', '#80607f', 1.2, '#cf9fb2', 0.75, 0.5],
  [7.4, '#ffd9a8', 1.9, '#e2ebff', '#f0b48c', 1.5, '#ffe3cb', 0.4, 0],
  [9, ...NOON], [16.6, ...NOON],
  [18.2, '#ffbd74', 2.05, '#ecdcf0', '#f0a27e', 1.45, '#ffc896', 0.55, 0.06],
  [19.4, '#ff8a62', 1.2, '#b3a3e2', '#93628a', 1.15, '#d08aa2', 0.8, 0.55],
  [20.6, ...NIGHT], [24, ...NIGHT]
].map(([h, a, p, b, c, q, d, m, n]) => ({ h, sun: new THREE.Color(a), p, up: new THREE.Color(b), down: new THREE.Color(c), q, haze: new THREE.Color(d), m, n }));
/* share of the windows with a light on */
const WINDOWS = [[0, 0.42], [1.5, 0.22], [4.5, 0.14], [6, 0.4], [7, 0.25], [7.8, 0], [17.4, 0], [18.4, 0.25], [19.6, 0.7], [21, 0.9], [22.5, 0.72], [24, 0.42]];
const onCurve = (c, h) => { let i = 0; while (i < c.length - 2 && c[i + 1][0] <= h) i++; const [a, u] = c[i], [b, v] = c[i + 1]; return u + (v - u) * (h - a) / (b - a); };

/* Beams of the headlights on the road: one flat shape for every vehicle. */
function makeBeams(scene, n) {
  const g = new THREE.BufferGeometry(), P = [], U = [], rows = 5, at = (i, s) => { const t = i / rows; P.push(s * (0.55 + t * 1.15), 0, t * 5.2); U.push(s, t); };
  for (let i = 0; i < rows; i++) for (const [a, b, c] of [[[i, -1], [i + 1, -1], [i + 1, 1]], [[i, -1], [i + 1, 1], [i, 1]]]) { at(...a); at(...b); at(...c); }
  g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2));
  const m = new THREE.InstancedMesh(g, new THREE.ShaderMaterial({
    uniforms: { uNight: fxUniforms.uNight }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide,
    vertexShader: 'varying vec2 u; void main() { u = uv; gl_Position = projectionMatrix * modelViewMatrix * instanceMatrix * vec4(position, 1.0); }',
    fragmentShader: 'varying vec2 u; uniform float uNight; void main() { float a = (1.0 - u.y) * (1.0 - u.y) * (1.0 - u.x * u.x); gl_FragColor = vec4(vec3(1.0, 0.86, 0.58) * a * 0.62 * uNight, 1.0); }'
  }), n);
  m.frustumCulled = false; m.visible = false; m.renderOrder = 2; const z = new THREE.Matrix4().makeScale(0, 0, 0); for (let i = 0; i < n; i++) m.setMatrixAt(i, z); scene.add(m); return m;
}

function buildNight(root, world, sites, posts, lights) {
  const S = 0.4, w = Math.ceil((MAP.a * 2 + 24) / S), d = Math.ceil((MAP.b * 2 + 24) / S), x0 = MAP.x - w * S / 2, z0 = MAP.z - d * S / 2, sum = new Float32Array(w * d * 3), px = new Uint8Array(w * d * 4).fill(255);
  const tex = new THREE.DataTexture(px, w, d); tex.magFilter = tex.minFilter = THREE.LinearFilter; fxUniforms.uLamps.value = tex; fxUniforms.uBox.value.set(x0, z0, 1 / (w * S), 1 / (d * S));
  const col = new THREE.Color();
  /* a soft round pool of light, r metres wide */
  function pour(x, z, r, color, power) {
    col.set(color); const i0 = Math.max(1, Math.floor((x - r - x0) / S)), i1 = Math.min(w - 2, Math.ceil((x + r - x0) / S)), j0 = Math.max(1, Math.floor((z - r - z0) / S)), j1 = Math.min(d - 2, Math.ceil((z + r - z0) / S));
    for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) { const a = x0 + (i + 0.5) * S - x, b = z0 + (j + 0.5) * S - z, q = 1 - (a * a + b * b) / (r * r); if (q <= 0) continue; const p = q * q * power, k = (j * w + i) * 3; sum[k] += col.r * p; sum[k + 1] += col.g * p; sum[k + 2] += col.b * p; }
  }
  /* the floodlights of an attraction also brighten its forecourt */
  function wash(l, color, power) {
    col.set(color); const R = Math.hypot(l.w, l.d) / 2 + 4, c = Math.cos(l.ry), s = Math.sin(l.ry);
    for (let j = Math.max(1, Math.floor((l.z - R - z0) / S)); j < Math.min(d - 1, (l.z + R - z0) / S); j++) for (let i = Math.max(1, Math.floor((l.x - R - x0) / S)); i < Math.min(w - 1, (l.x + R - x0) / S); i++) {
      const a = x0 + (i + 0.5) * S - l.x, b = z0 + (j + 0.5) * S - l.z, u = Math.max(0, Math.abs(c * a - s * b) - l.w / 2 + 3), v = Math.max(0, Math.abs(s * a + c * b) - l.d / 2 + 3), q = 1 - Math.hypot(u, v) / 7; if (q <= 0) continue;
      const p = q * q * (3 - 2 * q) * power, k = (j * w + i) * 3; sum[k] += col.r * p; sum[k + 1] += col.g * p; sum[k + 2] += col.b * p;
    }
  }
  /* glow in the air around every lamp */
  const halo = new THREE.Points(new THREE.BufferGeometry(), new THREE.ShaderMaterial({
    uniforms: { uNight: fxUniforms.uNight, uPix: { value: 1 } }, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: 'attribute vec4 aC; varying vec3 c; uniform float uPix; void main() { c = aC.rgb; vec4 p = modelViewMatrix * vec4(position, 1.0); gl_PointSize = aC.a * uPix / -p.z; gl_Position = projectionMatrix * p; }',
    fragmentShader: 'varying vec3 c; uniform float uNight; void main() { float r = length(gl_PointCoord - 0.5) * 2.0; if (r > 1.0) discard; float q = 1.0 - r; gl_FragColor = vec4(c * (q * q * 0.42 + pow(q, 6.0) * 0.6) * uNight, 1.0); }'
  })); halo.frustumCulled = false; halo.renderOrder = 3; root.add(halo);

  const POWER = [0, 0.2, 0.29, 0.37, 0.44, 0.52];
  /* Work out the light map again: after an attraction or a project has changed. */
  function refresh() {
    sum.fill(0); const P = [], A = [], add = (x, y, z, color, size, reach) => { pour(x, z, reach ?? 3.6 + 3.1 * size, color, 0.95 * Math.min(1.25, size)); col.set(color); P.push(x, y, z); A.push(col.r, col.g, col.b, 3.4 * size); };
    for (const g of world.glows) add(...g); if (world.group.lights.visible) for (const g of world.cafeGlows) add(...g);
    for (const id in posts) { const p = posts[id]; add(p.q.x + p.n[0] * 3.6, 2.6, p.q.z + p.n[1] * 3.6, SERVICE_LOOK[id].glow, 1.15); }
    for (const id in sites) {
      const v = sites[id], l = v.l, s = v.s; if (s <= 0) { v.mat.flood.set(0, 0, 0, 1); continue; } const tint = l.glow || '#ffc37a';
      wash(l, tint, 0.12 + 0.035 * s); for (const [x, y, z, c, size] of v.glows) { const [a, b] = toWorld(l, x, z); add(a, y, b, c, size); } for (const [x, y, z] of v.out.flames) { const [a, b] = toWorld(l, x, z); add(a, y + 0.4, b, '#ff9a3c', 1); }
      col.set(tint); v.mat.flood.set(col.r * POWER[s], col.g * POWER[s], col.b * POWER[s], Math.max(5, v.out.h * 0.55));
    }
    for (let i = 0; i < w * d; i++) for (let q = 0; q < 3; q++) px[i * 4 + q] = Math.min(255, sum[i * 3 + q] * 127.5); tex.needsUpdate = true;
    halo.geometry.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); halo.geometry.setAttribute('aC', new THREE.Float32BufferAttribute(A, 4)); halo.geometry.setDrawRange(0, P.length / 3);
  }
  const { hemi, sun, fog } = lights, day = new THREE.Color(world.land.haze);
  return {
    refresh, night: 0,
    update(camera, H, ratio) {
      const h = Game.hour(); let i = 0; while (SKY[i + 1].h <= h && i < SKY.length - 2) i++; const a = SKY[i], b = SKY[i + 1], u = (h - a.h) / (b.h - a.h), t = u * u * (3 - 2 * u), mix = (k) => a[k] + (b[k] - a[k]) * t;
      sun.color.lerpColors(a.sun, b.sun, t); sun.intensity = mix('p'); hemi.color.lerpColors(a.up, b.up, t); hemi.groundColor.lerpColors(a.down, b.down, t); hemi.intensity = mix('q');
      fog.color.lerpColors(a.haze, b.haze, t); fog.color.lerpColors(day, fog.color, mix('m')); this.night = fxUniforms.uNight.value = mix('n'); fxUniforms.uWin.value = onCurve(WINDOWS, h);
      halo.visible = this.night > 0.02; halo.material.uniforms.uPix.value = H * ratio / (2 * Math.tan(camera.fov * Math.PI / 360));
    },
    dispose() { tex.dispose(); halo.material.dispose(); }
  };
}
