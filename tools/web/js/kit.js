/* Low-poly modelling kit.
   Every model is a pile of coloured primitives merged into one mesh, so a
   whole landmark costs a single draw call. Per-vertex "fx" drives the shader:
   x > 0 sways in the wind, x < 0 ripples like water.
   y > 0 glows (below 0.2 only by day, from 0.2 to 0.3 brightest after dark), y from 0 to -1 is a window that lights up
   at night (the closer to 0, the more often), y < -1 glows in its own colour at night with strength -y - 1.
   y = -1 exactly is glass that never lights up: in the game it mirrors a little sky by day. */

const C = {
  trav: '#ecd9b4', travLight: '#f7ead0', travDark: '#cdb286', marble: '#fffaf0', marbleShade: '#e6dccb',
  terra: '#d96b3b', terraDark: '#b8512b', ochre: '#f0ad4e', salmon: '#ee9b7a', rose: '#e4806f', cream: '#fbe3b0',
  gold: '#ffc629', goldDark: '#e09a12', bronze: '#63a894', bronzeDark: '#3f7d6e', lead: '#8fa3b5', leadDark: '#6d8196',
  water: '#37bdea', waterLight: '#8fe3f8', dark: '#5d3d33', darkWarm: '#7a4a38', wood: '#a86a3c', woodDark: '#7b4a29',
  grass: '#93c84d', grassDark: '#6fae3f', pine: '#3f9a54', pineDark: '#2d7c48', cypress: '#2f7f4f', leaf: '#62b545',
  red: '#d92f36', redDark: '#a81f2d', purple: '#7d2f86', white: '#ffffff', sand: '#f2d18c', sandDark: '#dcb169',
  dirt: '#b98a55', soil: '#9a6a44', rock: '#7d6a66', road: '#f6e7c9', roadEdge: '#d9bf92', pave: '#ecd3a4',
  grey: '#a9a5a8', greyDark: '#77757c', iron: '#3f4252', pink: '#ff6fa3', blue: '#2f7de0', glass: '#bfe9f7'
};

const fxUniforms = { uTime: { value: 0 }, uWind: { value: 1 }, uNight: { value: 0 }, uWin: { value: 0 }, uLamps: { value: null }, uBox: { value: new THREE.Vector4(0, 0, 0, 0) } };
/* A random window: negative, so it is dark by day. lo, hi = how early in the evening it may light up. */
const dusk = (() => { let r = null; return (lo = 0.03, hi = 0.97) => { r = r || rng(9); return -(lo + (hi - lo) * r()); }; })();

function makeLowPolyMaterial(opts) {
  const m = new THREE.MeshLambertMaterial(Object.assign({ vertexColors: true, flatShading: true }, opts));
  m.flood = new THREE.Vector4(0, 0, 0, 1);   // floodlight after dark: colour, and how high it reaches
  m.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, fxUniforms, { uFlood: { value: m.flood } });
    s.vertexShader = s.vertexShader
      .replace('#include <common>', '#include <common>\nattribute vec2 aFx; varying float vGlow; varying vec3 vAt; uniform float uTime; uniform float uWind;')
      .replace('#include <project_vertex>', `#include <project_vertex>
        vec4 wq = vec4(transformed, 1.0);
        #ifdef USE_INSTANCING
          wq = instanceMatrix * wq;
        #endif
        vAt = (modelMatrix * wq).xyz;`)
      .replace('#include <begin_vertex>', `#include <begin_vertex>
        vGlow = aFx.y;
        if (aFx.x > 0.0) {
          float w = sin(uTime * 2.4 + position.x * 0.9 + position.y * 1.1 + position.z * 0.7) * aFx.x * uWind;
          transformed.x += w; transformed.z += w * 0.6;
        } else if (aFx.x < 0.0) {
          transformed.y += (sin(uTime * 2.0 + position.x * 1.7 + position.z * 1.1) + sin(uTime * 1.3 - position.x * 0.8 + position.z * 2.1)) * -aFx.x * 0.5;
        }`);
    s.fragmentShader = s.fragmentShader
      .replace('#include <common>', '#include <common>\nvarying float vGlow; varying vec3 vAt; uniform float uNight; uniform float uWin; uniform sampler2D uLamps; uniform vec4 uBox; uniform vec4 uFlood;')
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        if (vGlow > 0.0) totalEmissiveRadiance += diffuseColor.rgb * vGlow * mix(1.0, vGlow < 0.195 ? 0.3 : vGlow < 0.3 ? 3.0 : 1.5, uNight);
        else if (vGlow > -1.0) totalEmissiveRadiance += vec3(1.0, 0.56, 0.17) * step(0.001, -vGlow) * smoothstep(-vGlow - 0.02, -vGlow, uWin);
        else totalEmissiveRadiance += diffuseColor.rgb * (-vGlow - 1.0) * uNight;
        if (uNight > 0.0) {
          vec3 wn = (vec4(normal, 0.0) * viewMatrix).xyz;
          vec3 lamp = texture2D(uLamps, (vAt.xz - uBox.xy) * uBox.zw).rgb * 2.0 * (1.0 - smoothstep(2.6, 8.5, vAt.y));
          vec3 flood = uFlood.rgb * (0.22 + 0.9 * exp(-max(0.0, vAt.y) / uFlood.w)) * (0.8 + 0.28 * dot(wn, vec3(-0.6, 0.0, 0.8)) - 0.4 * max(0.0, wn.y));
          totalEmissiveRadiance += diffuseColor.rgb * (lamp * (0.8 + 0.2 * wn.y) + max(vec3(0.0), flood)) * uNight;
        }`);
  };
  return m;
}
const MAT = makeLowPolyMaterial({ side: THREE.DoubleSide });

/* Small deterministic random, so the city looks the same on every visit. */
function rng(seed) {
  let s = seed >>> 0;
  return () => { s = (s + 0x6d2b79f5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

const geoCache = new Map();
function cached(key, make) {
  if (!geoCache.has(key)) { let g = make(); if (g.index) g = g.toNonIndexed(); geoCache.set(key, g.attributes.position.array); }
  return geoCache.get(key);
}

/* roofs of the sights: 7 = tiles, 8 = sheets of zinc (PANE in houses.js), and their colours; true: the flat top of a mansard */
const ROOFS_OF = {
  rome: [[7, '#cd6a44'], [7, '#d96b3b'], [7, '#c95d35'], [7, '#b8512b']],
  kyoto: [[7, '#4d566a'], [7, '#5d6a80'], [7, '#465166'], [7, '#4b6f86'], [7, '#4a6b86'], [7, '#3f6f7a'], [7, '#4f6f8f'], [7, '#62718a'], [7, '#566379'], [7, '#4a5163'], [7, '#c98a24'], [7, '#7a6350'], [7, C.gold]],
  paris: [[8, '#7f92ab'], [8, '#647891']],
  berlin: [[7, '#8e5344'], [7, '#9a6350'], [7, '#74493f'], [7, '#66676c'], [7, '#706761'], [8, '#5f6a78']],
  gastein: [[7, '#6f5a4c'], [7, '#5d5049'], [7, '#6d5e55'], [7, '#7d6c5c'], [7, '#5a4436'], [7, '#74675e'], [7, '#7a5548'], [7, '#7a4a40'], [7, '#a8352f'], [7, '#b3473a'], [8, '#5f6b80'], [8, '#4a4f5c'], [8, '#4e5462'], [8, '#4f6b58'], [8, '#76829a', true], [8, '#666b75', true], [7, '#5b6472'], [8, '#8c95a0']],
};
/* Where a corner lies on a painted face, as one number: kind, 50ths of a metre to the side and up, and the two signs. For the kinds 16 to 19 a float has no last
   digit left (2 ** 24), so there the height goes in 25ths and the last digit stays 0. _uv2() in tools/build_models.gd reads it. */
const faceTag = (kind, a, b, right, up) => kind * 1048576 + a * 2048 + (kind < 16 || kind > 19 ? b * 4 + right * 2 + up : Math.min(255, Math.round(b / 2)) * 8 + right * 4 + up * 2);
/* the flag of the country a city lies in: its bands from the pole outwards (up) or from the top down, and what is painted on it [colour, x, y, size, is it a star] */
const FLAGS = {
  rome: { bands: ['#2f9e57', '#ffffff', '#d8342c'], up: true }, paris: { bands: ['#2456b8', '#ffffff', '#d8342c'], up: true }, gastein: { bands: ['#d8342c', '#ffffff', '#d8342c'] },
  berlin: { bands: ['#2a2a30', '#d8342c', '#ffc93a'] }, cairo: { bands: ['#d8342c', '#ffffff', '#2a2a30'], mark: ['#e0a92e', 0.5, 0.5, 0.14] },
  kyoto: { bands: ['#ffffff'], mark: ['#d8342c', 0.5, 0.5, 0.3] }, shanghai: { bands: ['#d8281f'], mark: ['#ffd23a', 0.2, 0.7, 0.2, true] } };
class Kit {
  constructor(seed = 1) {
    this.pos = []; this.col = []; this.fx = []; this.parts = []; this.tags = []; this.homes = []; this.stands = [];
    this.m = new THREE.Matrix4(); this.stack = [];
    this.rand = rng(seed); this.jitter = 0.035; this.sway = 0; this.glow = 0; this.ao = true;
    this.inner = 0; this.glows = [];   // glow of arched recesses; lamps as [x, y, z, colour, size] for the night, and how many metres their light reaches if that does not follow from the size
  }
  /* Remember a source of light for after dark. */
  mark(x, y, z, color = '#ffb55e', size = 1, ...reach) { const e = this.m.elements; this.glows.push([e[0] * x + e[4] * y + e[8] * z + e[12], e[1] * x + e[5] * y + e[9] * z + e[13], e[2] * x + e[6] * y + e[10] * z + e[14], color, size, ...reach]); return this; }
  /* Run fn inside a moved/rotated/scaled frame. */
  at(x, y, z, ry, fn, s = 1, rx = 0, rz = 0) {
    this.stack.push(this.m.clone());
    this.m.multiply(new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry || 0, rz, 'YXZ')), new THREE.Vector3(s, s, s)));
    fn(this);
    this.m = this.stack.pop();
    return this;
  }
  /* A house at x, z: fn builds it. Remembers which triangles are its own (exportTown in tools/export.js). */
  home(x, z, fn) { const from = this.tags.length / 3; fn(this); this.homes.push(from, this.tags.length / 3, x, z); return this; }
  /* Something else that stands upright on a slope, as a house does, but is none: a temple, a mosque (settle() in tools/heights.py). */
  upright(x, z, fn) { const from = this.tags.length / 3; fn(this); this.stands.push(from, this.tags.length / 3, x, z); return this; }
  /* Set glow/sway for the parts added inside fn. */
  lit(g, fn) { const o = this.glow; this.glow = g; fn(this); this.glow = o; return this; }
  wave(w, fn) { const o = this.sway; this.sway = w; fn(this); this.sway = o; return this; }

  raw(arr, color, local, swayFn) {
    const m = local ? Kit._t.multiplyMatrices(this.m, local) : this.m, e = m.elements;
    const c = Kit._c.set(color), j = 1 + (this.rand() - 0.5) * 2 * this.jitter; this.parts.push(this.pos.length / 9);
    for (let i = 0; i < arr.length; i += 3) {
      const x = arr[i], y = arr[i + 1], z = arr[i + 2];
      const wy = e[1] * x + e[5] * y + e[9] * z + e[13];
      this.pos.push(e[0] * x + e[4] * y + e[8] * z + e[12], wy, e[2] * x + e[6] * y + e[10] * z + e[14]);
      const a = this.ao ? 0.8 + 0.2 * Math.min(1, Math.max(0, (wy - 0.1) / 1.1)) : 1;
      this.col.push(c.r * j * a, c.g * j * a, c.b * j * a);
      this.fx.push(swayFn ? swayFn(x, y, z) : this.sway, this.glow); this.tags.push(0);
    }
    return this;
  }
  _mat(x, y, z, sx, sy, sz, o) {
    const q = new THREE.Quaternion().setFromEuler(new THREE.Euler(o.rx || 0, o.ry || 0, o.rz || 0, 'YXZ'));
    return new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), q, new THREE.Vector3(sx, sy, sz));
  }
  /* x,z = centre, y = underside. */
  box(x, y, z, w, h, d, color, o = {}) {
    const t = o.taper == null ? 1 : o.taper;
    const a = cached('box' + t, () => {
      const g = new THREE.BoxGeometry(1, 1, 1).translate(0, 0.5, 0), p = g.attributes.position;
      for (let i = 0; i < p.count; i++) if (p.getY(i) > 0.5) { p.setX(i, p.getX(i) * t); p.setZ(i, p.getZ(i) * t); }
      return g;
    });
    return this.raw(a, color, this._mat(x, y, z, w, h, d, o));
  }
  cyl(x, y, z, r1, r0, h, seg, color, o = {}) {
    const k = r0 ? r1 / r0 : 0, base = r0 || r1;
    const ratio = r0 ? Math.round(k * 1000) / 1000 : -1;
    const a = cached(`cyl${ratio}|${seg}|${o.open ? 1 : 0}`, () =>
      new THREE.CylinderGeometry(ratio < 0 ? 1 : ratio, ratio < 0 ? 0 : 1, 1, seg, 1, !!o.open).translate(0, 0.5, 0));
    return this.raw(a, color, this._mat(x, y, z, base, h, base * (o.sz || 1), o));
  }
  ball(x, y, z, r, color, o = {}) {
    const d = o.detail == null ? 1 : o.detail;
    const a = cached('ico' + d, () => new THREE.IcosahedronGeometry(1, d));
    return this.raw(a, color, this._mat(x, y, z, r * (o.sx || 1), r * (o.sy || 1), r * (o.sz || 1), o));
  }
  dome(x, y, z, r, h, seg, color, o = {}) {
    const rings = o.rings || 5, a = cached(`dome${seg}|${rings}|${o.cut || 0}`, () =>
      new THREE.SphereGeometry(1, seg, rings, 0, Math.PI * 2, o.cut || 0, Math.PI / 2 - (o.cut || 0)));
    return this.raw(a, color, this._mat(x, y, z, r, h, r, o));
  }
  torus(x, y, z, r, tube, seg, color, o = {}) {
    const k = Math.round((tube / r) * 1000) / 1000;
    const a = cached(`tor${k}|${seg}`, () => new THREE.TorusGeometry(1, k, 5, seg).rotateX(Math.PI / 2));
    return this.raw(a, color, this._mat(x, y, z, r, r, r * (o.sz || 1), o));
  }
  /* Gable roof or pediment: ridge runs along z, gable faces +z/-z. */
  gable(x, y, z, w, h, d, color, o = {}) {
    const a = cached('gable', () => {
      const s = new THREE.Shape(); s.moveTo(-0.5, 0); s.lineTo(0.5, 0); s.lineTo(0, 1); s.closePath();
      return new THREE.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false }).translate(0, 0, -0.5);
    });
    return this.raw(a, color, this._mat(x, y, z, w, h, d, o));
  }
  hip(x, y, z, w, h, d, color, o = {}) {
    const k = 0.5 - Math.min(0.5, (d * 0.5) / w);
    const a = cached('hip' + k.toFixed(3), () => {
      const g = new THREE.BufferGeometry(), A = [-.5, 0, -.5], B = [.5, 0, -.5], D = [.5, 0, .5], E = [-.5, 0, .5], R = [-k, 1, 0], S = [k, 1, 0];
      g.setAttribute('position', new THREE.Float32BufferAttribute([E, D, S, E, S, R, B, A, R, B, R, S, A, E, R, D, B, S, A, B, D, A, D, E].flat(), 3));
      return g;
    });
    return this.raw(a, color, this._mat(x, y, z, w, h, d, o));
  }
  /* Wall panel with an arched opening and a dark recess behind it. */
  arch(x, y, z, w, h, d, ow, oh, color, o = {}) {
    const key = ['arch', w, h, ow, oh].map((v) => typeof v === 'number' ? v.toFixed(2) : v).join('|');
    const a = cached(key, () => {
      const s = new THREE.Shape(); s.moveTo(-w / 2, 0); s.lineTo(-ow / 2, 0); s.lineTo(-ow / 2, oh - ow / 2);
      s.absarc(0, oh - ow / 2, ow / 2, Math.PI, 0, true); s.lineTo(ow / 2, 0); s.lineTo(w / 2, 0); s.lineTo(w / 2, h); s.lineTo(-w / 2, h); s.closePath();
      return new THREE.ExtrudeGeometry(s, { depth: 1, bevelEnabled: false, curveSegments: o.seg || 6 }).translate(0, 0, -0.5);
    });
    this.raw(a, color, this._mat(x, y, z, 1, 1, d, o));
    if (o.back) this.at(x, y, z, o.ry || 0, (k) => k.lit(k.glow || k.inner, () => k.box(0, 0, -d * 0.36, ow * 0.98, oh * 0.98, d * 0.2, o.back)));
    return this;
  }
  column(x, y, z, r, h, color, o = {}) {
    const cap = o.cap || color, seg = o.seg || 8;
    this.box(x, y, z, r * 2.7, r * 0.7, r * 2.7, cap);
    this.cyl(x, y + r * 0.7, z, r * 0.84, r, h - r * 1.7, seg, color);
    this.cyl(x, y + h - r * 1.15, z, r * 1.3, r * 0.85, r * 0.55, seg, cap);
    this.box(x, y + h - r * 0.6, z, r * 2.8, r * 0.6, r * 2.8, cap);
    return this;
  }
  /* Filled polygon [[x,z]...], extruded down by h from y. */
  slab(pts, y, h, top, side, o = {}) {
    const v = pts.map((p) => new THREE.Vector2(p[0], p[1])), tri = THREE.ShapeUtils.triangulateShape(v, []), t = [], s = [];
    for (const f of tri) {
      const [a, b, c] = f.map((i) => pts[i]), up = (c[1] - a[1]) * (b[0] - a[0]) - (c[0] - a[0]) * (b[1] - a[1]);
      for (const p of up > 0 ? [a, c, b] : [a, b, c]) t.push(p[0], y, p[1]);
    }
    this.raw(t, top);
    if (h) {
      pts.forEach((p, i) => {
        const q = pts[(i + 1) % pts.length];
        if (o.skip && o.skip(p, q)) return;
        s.push(p[0], y, p[1], q[0], y, q[1], q[0], y - h, q[1], p[0], y, p[1], q[0], y - h, q[1], p[0], y - h, p[1]);
      });
      this.raw(s, side || top); this.parts.pop(); /* top and sides stay one part */
    }
    return this;
  }
  /* Flat faces must point up, or the shadow bias pushes them into their own shadow. */
  quad(a, b, c, d, color, swayFn) {
    const up = (c[2] - a[2]) * (b[0] - a[0]) - (c[0] - a[0]) * (b[2] - a[2]);
    return this.raw(up > 1e-6 ? [...a, ...c, ...b, ...a, ...d, ...c] : [...a, ...b, ...c, ...a, ...c, ...d], color, null, swayFn);
  }

  /* A flat piece that shaders/panes.gdshaderinc draws something on (PANE says what). Two triangles, whatever is on it.
     pts = its corners, anticlockwise from outside; o = its middle; r, u = one metre to the right and one upwards on it. */
  shape(kind, pts, [ox, oy, oz], [rx, ry, rz], [ux, uy, uz], color) {
    const arr = [], tag = [], S = 50 * Kit._s.setFromMatrixScale(this.m).x, code = (v) => { const q = Math.round(v * S); return [Math.min(511, Math.abs(q)), q > 0 ? 1 : 0]; };
    for (let i = 1; i < pts.length - 1; i++) for (const p of [pts[0], pts[i], pts[i + 1]]) { const [x, y, z] = [p[0] - ox, p[1] - oy, p[2] - oz], [a, right] = code(x * rx + y * ry + z * rz), [b, up] = code(x * ux + y * uy + z * uz); arr.push(...p); tag.push(faceTag(kind, a, b, right, up)); }
    const ao = this.ao, n = this.tags.length; this.ao = false; this.raw(arr, color); this.ao = ao; tag.forEach((v, i) => { this.tags[n + i] = v; }); return this;
  }
  /* The same for a rectangle: r = half of it to the right, u = half of it upwards. */
  pane(kind, [x, y, z], r, u, color) {
    const P = (a, b) => [x + a * r[0] + b * u[0], y + a * r[1] + b * u[1], z + a * r[2] + b * u[2]], unit = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); };
    return this.shape(kind, [P(-1, -1), P(1, -1), P(1, 1), P(-1, 1)], [x, y, z], unit(r), unit(u), color);
  }
  /* ... and for four corners anywhere (first bottom left, then anticlockwise): a side of a tower that turns or gets narrower. What is on it is that of a rectangle of the mean size. */
  skin(kind, q, color) {
    const S = 50 * Kit._s.setFromMatrixScale(this.m).x, d = (a, b) => Math.hypot(a[0] - b[0], a[1] - b[1], a[2] - b[2]), a = Math.min(511, Math.round((d(q[0], q[1]) + d(q[3], q[2])) / 4 * S)), b = Math.min(511, Math.round((d(q[0], q[3]) + d(q[1], q[2])) / 4 * S));
    const n = this.tags.length, ao = this.ao; this.ao = false; this.raw([0, 1, 2, 0, 2, 3].flatMap((i) => q[i]), color); this.ao = ao; [0, 1, 2, 0, 2, 3].forEach((i, j) => { this.tags[n + j] = faceTag(kind, a, b, i === 1 || i === 2 ? 1 : 0, i > 1 ? 1 : 0); }); return this;
  }

  /* ---- shared props ---- */
  flag(x, y, z, h, color, o = {}) {
    const w = o.w || 1.1, fh = o.fh || 0.7, ry = o.ry || 0;
    this.cyl(x, y, z, 0.05, 0.06, h, 5, o.pole || C.woodDark);
    this.ball(x, y + h, z, 0.11, C.gold, { detail: 0 });
    return this.at(x, y + h - fh - 0.08, z, ry, (k) => {
      const land = o.land && typeof CITY !== 'undefined' && CITY && FLAGS[CITY.id], wave = (px) => 0.02 + px * 0.13;
      if (land) {
        const { bands, up, mark } = land, N = bands.length;
        bands.forEach((c, b) => { const t = []; for (let i = 0; i < (up ? 2 : 4); i++) { const [p, q, l, m] = up ? [(b + i / 2) / N * w, (b + (i + 1) / 2) / N * w, 0, fh] : [i / 4 * w, (i + 1) / 4 * w, fh * (1 - (b + 1) / N), fh * (1 - b / N)]; t.push(p, l, 0, q, l, 0, q, m, 0, p, l, 0, q, m, 0, p, m, 0); } k.raw(t, c, null, wave); });
        if (mark) for (const side of [1, -1]) { const [c, x0, y0, r, star] = mark, n = star ? 10 : 12, t = []; for (let i = 0; i < n; i++) { const P = (j) => { const u = Math.PI / 2 + j * 2 * Math.PI / n, d = fh * r * (star && j % 2 ? 0.4 : 1); return [w * x0 + Math.cos(u) * d, fh * y0 + Math.sin(u) * d, side * 0.02]; }; const e = P(i), f = P(i + 1); t.push(w * x0, fh * y0, side * 0.02, ...(side > 0 ? [...e, ...f] : [...f, ...e])); } k.raw(t, c, null, wave); }
        return;
      }
      const n = 4, a = [];
      for (let i = 0; i < n; i++) { const p = (i / n) * w, q = ((i + 1) / n) * w; a.push(p, 0, 0, q, 0, 0, q, fh, 0, p, 0, 0, q, fh, 0, p, fh, 0); }
      k.raw(a, color, null, (px) => 0.02 + px * 0.13);
      if (o.stripe) k.raw(a.map((v, i) => i % 3 === 1 ? fh * 0.35 + v * 0.3 : i % 3 === 2 ? 0.015 : v), o.stripe, null, (px) => 0.02 + px * 0.13);
    });
  }
  /* Long vertical banner hanging against a wall, facing +z. */
  banner(x, y, z, w, h, color, trim = C.gold, ry = 0) {
    return this.at(x, y, z, ry, (k) => {
      k.box(0, h, 0, w * 1.2, 0.1, 0.12, C.woodDark);
      const f = (px, py) => Math.max(0.004, (1 - py / h) * 0.05);
      k.quad([-w / 2, 0.25, 0.05], [w / 2, 0.25, 0.05], [w / 2, h, 0.05], [-w / 2, h, 0.05], color, f);
      k.raw([-w / 2, 0.25, 0.05, 0, 0, 0.05, 0, 0.25, 0.05, 0, 0.25, 0.05, 0, 0, 0.05, w / 2, 0.25, 0.05], trim, null, f);
      k.quad([-w / 4, h * 0.5, 0.07], [0, h * 0.5 - w / 4, 0.07], [w / 4, h * 0.5, 0.07], [0, h * 0.5 + w / 4, 0.07], trim, f);
    });
  }
  statue(x, y, z, s, color, o = {}) {
    return this.at(x, y, z, o.ry || 0, (k) => {
      if (o.base !== false) { const c = o.baseColor || C.travLight; k.box(0, 0, 0, 0.9, 0.12, 0.9, c); k.box(0, 0.12, 0, 0.72, 0.17, 0.72, c); k.box(0, 0.29, 0, 0.82, 0.06, 0.82, c); }
      const b = o.base === false ? 0 : 0.35;      // a robe with a fold thrown over the shoulder, weight on one leg
      k.loft([[0.02, b, 0, 0.33, 0.27, 1.57], [0.03, b + 0.5, 0.01, 0.23, 0.19, 1.57], [0, b + 0.82, 0, 0.18, 0.14, 1.57], [0, b + 1.12, 0.01, 0.25, 0.16, 1.57], [0, b + 1.26, 0, 0.12, 0.1, 1.57]], color, 7);
      k.beam([0.2, b + 1.2, 0.06], [-0.2, b + 0.72, 0.15], 0.13, color, 0.09); k.beam([-0.2, b + 0.72, 0.13], [-0.16, b + 0.08, 0.24], 0.11, color, 0.08); k.cyl(0, b + 1.2, 0, 0.07, 0.09, 0.14, 6, color);
      k.ball(0, b + 1.46, 0.01, 0.16, color, { detail: 1, sy: 1.2 }); k.ball(0, b + 1.52, -0.04, 0.165, color, { detail: 0, sy: 1.05 });
      if (o.pose === 'raise') { k.beam([0.22, b + 1.14, 0], [0.42, b + 1.32, 0.08], 0.12, color); k.beam([0.42, b + 1.32, 0.08], [0.5, b + 1.68, 0.1], 0.1, color); } else { k.beam([0.23, b + 1.14, 0], [0.36, b + 0.84, 0.02], 0.12, color); k.beam([0.36, b + 0.84, 0.02], [0.3, b + 0.86, 0.3], 0.1, color); }
      k.beam([-0.23, b + 1.14, 0], [-0.33, b + 0.86, 0.04], 0.12, color); k.beam([-0.33, b + 0.86, 0.04], [-0.12, b + 0.8, 0.2], 0.1, color);
      if (o.staff) k.cyl(0.62, b, 0.05, 0.04, 0.04, 2.1, 5, o.staff);
      if (o.wings) for (const d of [-1, 1]) k.box(d * 0.42, b + 0.72, -0.2, 0.62, 0.8, 0.08, o.wings, { rz: d * -0.55, ry: d * 0.35, taper: 0.45 });
    }, s);
  }
  /* a rounded body along a line of rings [x, y, z, half width, half height, leans by]: animals */
  loft(rings, color, n = 6) {
    const at = rings.map(([x, y, z, w, h, t = 0]) => Array.from({ length: n }, (_, i) => { const a = (i + 0.5) / n * Math.PI * 2, u = Math.sin(a) * h; return [x + Math.cos(a) * w, y + u * Math.cos(t), z - u * Math.sin(t)]; }));
    const out = [], side = (a, b, c, m) => { const u = b.map((v, i) => v - a[i]), w = c.map((v, i) => v - a[i]), d = [0, 1, 2].reduce((t, i) => t + (u[(i + 1) % 3] * w[(i + 2) % 3] - u[(i + 2) % 3] * w[(i + 1) % 3]) * (a[i] + b[i] + c[i] - 3 * m[i]), 0); out.push(...a, ...(d < 0 ? c : b), ...(d < 0 ? b : c)); };
    for (let r = 0; r + 1 < at.length; r++) { const m = [0, 1, 2].map((i) => (rings[r][i] + rings[r + 1][i]) / 2); for (let i = 0; i < n; i++) { const q = (i + 1) % n; side(at[r][i], at[r][q], at[r + 1][q], m); side(at[r][i], at[r + 1][q], at[r + 1][i], m); } }
    for (const [r, m] of [[at[0], rings[1]], [at.at(-1), rings.at(-2)]]) for (let i = 1; i + 1 < n; i++) side(r[0], r[i], r[i + 1], m);
    return this.raw(out, color);
  }
  /* rear: 1 = on its hind legs, stand: 1 = on all four, else at a gallop */
  horse(x, y, z, s, color, o = {}) {
    return this.at(x, y, z, o.ry || 0, (k) => {
      const rear = o.rear ? -0.5 : 0, mane = o.mane || C.dark;
      k.at(0, 0.75, 0, 0, () => {
        k.loft([[0, 0.22, -0.62, 0.1, 0.12], [0, 0.24, -0.46, 0.21, 0.24], [0, 0.2, -0.08, 0.2, 0.21], [0, 0.22, 0.3, 0.21, 0.25], [0, 0.32, 0.52, 0.13, 0.19]], color);
        k.loft([[0, 0.3, 0.42, 0.14, 0.21, 0.8], [0, 0.66, 0.66, 0.1, 0.15, 0.9], [0, 0.96, 0.8, 0.085, 0.12, 0.9]], color);
        k.loft([[0, 1.05, 0.76, 0.08, 0.1, 0.45], [0, 0.97, 0.94, 0.1, 0.12, 0.45], [0, 0.82, 1.16, 0.065, 0.075, 0.45], [0, 0.77, 1.25, 0.06, 0.06, 0.45]], color);
        for (const a of [-1, 1]) k.cyl(a * 0.055, 1.1, 0.76, 0.002, 0.035, 0.13, 4, color);
        for (let i = 0; i < 4; i++) k.box(0, 0.52 + i * 0.16, 0.44 + i * 0.09, 0.06, 0.2, 0.15, mane, { rx: 0.45 });
        k.beam([0, 0.36, -0.6], [0, 0.18, -0.86], 0.1, mane); k.beam([0, 0.2, -0.85], [0, -0.28, -0.96], 0.12, mane);
        for (const a of [-1, 1]) for (const f of [1, -1]) {      // hip, knee, hoof
          const go = o.stand ? 0 : rear ? (f > 0 ? 0.5 : -0.05) : a * f * 0.34, hip = [a * 0.13, 0.12, f * 0.4], knee = [a * 0.14, rear && f > 0 ? -0.12 : -0.3, f * 0.4 + go * 0.75 + (f > 0 ? 0.05 : -0.04)], hoof = [a * 0.14, rear && f > 0 ? -0.4 : -0.68, f * 0.4 + go * (rear && f > 0 ? 0.5 : 1)];
          k.beam(hip, knee, 0.15, color); k.beam(knee, hoof, 0.09, color); k.box(hoof[0], hoof[1] - 0.05, hoof[2] + 0.02, 0.12, 0.09, 0.15, mane);
        }
      }, 1, rear);
    }, s);
  }
  lamp(x, z, h = 2.6, y = 0.1) {
    this.cyl(x, y, z, 0.08, 0.2, 0.35, 6, C.iron); this.cyl(x, y, z, 0.05, 0.07, h, 6, C.iron);
    this.lit(0.8, () => this.cyl(x, y + h, z, 0.2, 0.13, 0.38, 6, '#ffe9a3'));
    this.mark(x, y + h + 0.2, z); return this.cyl(x, y + h + 0.36, z, 0.03, 0.26, 0.2, 6, C.iron);
  }
  bench(x, z, ry = 0, y = 0.1) {
    return this.at(x, y, z, ry, (k) => { for (const d of [-0.17, 0, 0.17]) k.box(0, 0.36, d, 1.5, 0.06, 0.14, C.ochre); for (const d of [-0.58, 0.58]) { k.box(d, 0.3, 0, 0.08, 0.06, 0.48, C.iron); for (const e of [-1, 1]) k.beam([d, 0, e * 0.21], [d, 0.31, e * 0.13], 0.07, C.iron); } });
  }
  pot(x, y, z, s = 1, flower) {
    return this.at(x, y, z, 0, (k) => {
      k.cyl(0, 0, 0, 0.3, 0.2, 0.42, 7, C.terra);
      k.wave(0.015, () => { k.ball(0, 0.62, 0, 0.34, flower || C.leaf, { detail: 0 }); if (flower) k.ball(0.05, 0.5, 0.04, 0.32, C.leaf, { detail: 0 }); });
    }, s);
  }
  umbrellaPine(x, z, s = 1, y = 0.02) {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      k.cyl(0, 0, 0, 0.13, 0.26, 3, 6, C.wood, { rz: 0.05 });
      k.cyl(0.1, 2.2, 0, 0.07, 0.1, 1.3, 5, C.wood, { rz: -0.7 }); k.cyl(-0.1, 2.3, 0, 0.07, 0.1, 1.2, 5, C.wood, { rz: 0.7 });
      k.wave(0.04, () => {
        k.ball(0, 3.5, 0, 1.75, C.pine, { sy: 0.38 }); k.ball(0.95, 3.35, 0.3, 1.05, C.pineDark, { sy: 0.42 }); k.ball(-0.95, 3.3, -0.2, 1.1, C.pineDark, { sy: 0.42 }); k.ball(0.1, 3.85, 0, 1.15, '#54b250', { sy: 0.36 });
      });
    }, s);
  }
  cypress(x, z, s = 1, y = 0.02) {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      k.cyl(0, 0, 0, 0.12, 0.15, 0.5, 5, C.woodDark);
      k.wave(0.03, () => { k.cyl(0, 0.35, 0, 0.62, 0.4, 1.1, 7, C.cypress); k.cyl(0, 1.45, 0, 0.02, 0.62, 2.8, 7, C.cypress); });
    }, s);
  }
  tree(x, z, s = 1, y = 0.02, fruit) {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      k.cyl(0, 0, 0, 0.12, 0.18, 1.1, 6, C.wood);
      k.wave(0.03, () => {
        k.ball(0, 1.75, 0, 0.95, C.leaf); k.ball(0.5, 1.5, 0.3, 0.6, C.grassDark); k.ball(-0.45, 1.6, -0.3, 0.62, C.grassDark);
        if (fruit) for (let i = 0; i < 7; i++) { const a = i * 0.9; k.ball(Math.cos(a) * 0.85, 1.5 + (i % 3) * 0.3, Math.sin(a) * 0.85, 0.13, fruit, { detail: 0 }); }
      });
    }, s);
  }
  /* a tree of a street: a clear trunk, so that people pass below, and a crown narrow enough for the houses behind */
  plane(x, z, s = 1, y = 0.1, colors = [C.leaf, C.grassDark]) {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      k.cyl(0, 0, 0, 0.09, 0.14, 1.9, 5, C.wood);
      k.wave(0.03, () => { k.ball(0, 2.5, 0, 0.95, colors[0], { sy: 1.12 }); k.ball(0.42, 2.1, 0.2, 0.6, colors[1], { detail: 0 }); k.ball(-0.36, 2.95, -0.22, 0.62, colors[0], { detail: 0 }); });
    }, s);
  }
  bush(x, z, s = 1, y = 0.02, color) {
    return this.wave(0.015, (k) => { k.ball(x, y + 0.3 * s, z, 0.55 * s, color || C.grassDark, { sy: 0.8, ry: k.rand() * 6 }); k.ball(x + 0.45 * s, y + 0.22 * s, z + 0.1, 0.38 * s, C.leaf, { sy: 0.8 }); });
  }
  rubble(x, z, r, n, color) {
    for (let i = 0; i < n; i++) {
      const a = this.rand() * 6.28, d = Math.sqrt(this.rand()) * r, s = 0.2 + this.rand() * 0.45;
      this.box(x + Math.cos(a) * d, 0.08, z + Math.sin(a) * d, s, s * 0.7, s * 1.2, color, { ry: this.rand() * 6, rz: this.rand() * 0.3 });
    }
    return this;
  }
  /* Short posts and rails between two points. */
  rail(x0, z0, x1, z1, y, h, color, o = {}) {
    const L = Math.hypot(x1 - x0, z1 - z0), n = Math.max(1, Math.round(L / (o.gap || 0.7))), ry = -Math.atan2(z1 - z0, x1 - x0);
    for (let i = 0; i <= n; i++) { const t = i / n; this.box(x0 + (x1 - x0) * t, y, z0 + (z1 - z0) * t, o.post || 0.16, h, o.post || 0.16, color, { ry }); }
    return this.box((x0 + x1) / 2, y + h, (z0 + z1) / 2, L + 0.25, o.cap || 0.14, o.capW || 0.3, o.capColor || color, { ry });
  }

  /* Straight bar between two points in space, for lattices, ropes and roof ridges. */
  beam(a, b, t, color, t2) {
    const d = Kit._v.set(b[0] - a[0], b[1] - a[1], b[2] - a[2]), L = d.length() || 0.001, q = new THREE.Quaternion().setFromUnitVectors(Kit._up, d.divideScalar(L));
    const u = cached('box1', () => new THREE.BoxGeometry(1, 1, 1).translate(0, 0.5, 0));
    return this.raw(u, color, new THREE.Matrix4().compose(new THREE.Vector3(...a), q, new THREE.Vector3(t, L, t2 || t)));
  }
  /* Japanese roof: shallow at the eaves, steep at the top, corners turned up. */
  jroof(x, y, z, w, d, h, color, o = {}) {
    return this.at(x, y, z, o.ry || 0, (k) => {
      const up = o.up == null ? 0.32 : o.up, W = w / 2, D = d / 2, rx = o.ridge == null ? Math.max(0, W - D * 0.9) : o.ridge, trim = o.trim || '#4d5566', cl = (v) => Math.max(-rx, Math.min(rx, v));
      const A = [[-W, up, -D], [0, 0, -D], [W, up, -D], [W, 0, 0], [W, up, D], [0, 0, D], [-W, up, D], [-W, 0, 0]], B = A.map(([a, , c], i) => [(a + cl(a)) / 2, h * 0.36 + (i % 2 ? 0 : up * 0.3), c * 0.5]), T = A.map(([a]) => [cl(a), h, 0]);
      k.box(0, -0.1, 0, w * 0.88, 0.1, d * 0.88, o.under || '#8a3b2c');
      for (let i = 0; i < 8; i++) { const j = (i + 1) % 8; k.quad(A[i], A[j], B[j], B[i], color); k.quad(B[i], B[j], T[j], T[i], color); k.beam(A[i], A[j], 0.1, trim); if (i % 2 === 0) { k.beam(A[i], B[i], 0.13, trim); k.beam(B[i], T[i], 0.13, trim); } }
      if (rx) { k.box(0, h - 0.05, 0, rx * 2 + 0.3, 0.24, 0.26, trim); for (const e of [-1, 1]) k.box(e * (rx + 0.1), h, 0, 0.18, 0.45, 0.2, o.tip || trim, { rz: e * -0.3 }); }
    });
  }
  palm(x, z, s = 1, y = 0.02) {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      let px = 0, py = 0; for (let i = 0; i < 4; i++) { const nx = px + 0.1 + i * 0.07, ny = py + 0.95; k.beam([px, py, 0], [nx, ny + 0.05, 0], 0.27 - i * 0.035, i % 2 ? '#b98a55' : C.wood); px = nx; py = ny; }
      k.wave(0.05, () => { for (let i = 0; i < 8; i++) k.at(px, py, 0, i * 0.785 + (i % 2) * 0.2, () => { const c = i % 2 ? '#4da354' : '#63b84a', r = 0.3; k.quad([0, 0.05, -0.05], [0, 0.05, 0.05], [1, 0.42 - (i % 2) * 0.1, r], [1, 0.42 - (i % 2) * 0.1, -r], c); k.quad([1, 0.42 - (i % 2) * 0.1, -r], [1, 0.42 - (i % 2) * 0.1, r], [2, -0.35, 0.06], [2, -0.35, -0.06], c); }); });
      for (const a of [0, 2, 4]) k.ball(px + Math.cos(a) * 0.18, py - 0.1, Math.sin(a) * 0.18, 0.14, '#a5622c', { detail: 0 });
    }, s);
  }
  blossom(x, z, s = 1, y = 0.02, color = '#ffb3cf', light = '#ffd6e5') {
    return this.at(x, y, z, this.rand() * 6, (k) => {
      k.beam([0, 0, 0], [0.1, 1.1, 0], 0.26, '#6b4436'); k.beam([0.1, 1, 0], [0.75, 1.9, 0.2], 0.14, '#6b4436'); k.beam([0.1, 1, 0], [-0.6, 1.8, -0.15], 0.14, '#6b4436');
      k.wave(0.035, () => { k.ball(0, 2.25, 0, 1.05, color, { sy: 0.72 }); k.ball(0.85, 1.95, 0.25, 0.72, light, { sy: 0.75 }); k.ball(-0.8, 1.9, -0.2, 0.75, color, { sy: 0.75 }); k.ball(0.15, 2.65, -0.2, 0.7, light, { sy: 0.7 }); });
    }, s);
  }
  bamboo(x, z, s = 1, y = 0.02) {
    return this.at(x, y, z, this.rand() * 6, (k) => k.wave(0.05, () => { for (let i = 0; i < 6; i++) { const a = i * 1.05, r = 0.2 + (i % 3) * 0.24, h = 3 + (i * 7 % 4) * 0.45, bx = Math.cos(a) * r, bz = Math.sin(a) * r; k.cyl(bx, 0, bz, 0.06, 0.08, h, 5, i % 2 ? '#8ccf5a' : '#6db548'); k.ball(bx + 0.1, h * 0.8, bz, 0.4, i % 2 ? '#7cc653' : '#5fae46', { detail: 0, sy: 1.5 }); k.ball(bx - 0.1, h * 1.02, bz + 0.1, 0.34, '#93d864', { detail: 0, sy: 1.6 }); } }), s);
  }
  poplar(x, z, s = 1, y = 0.02, color = '#5cab4a') {
    return this.at(x, y, z, this.rand() * 6, (k) => { k.cyl(0, 0, 0, 0.12, 0.17, 0.9, 5, C.wood); k.wave(0.035, () => { k.ball(0, 2.2, 0, 0.78, color, { sy: 2.05 }); k.ball(0.15, 3.1, 0.05, 0.5, C.leaf, { sy: 1.8 }); }); }, s);
  }
  fir(x, z, s = 1, y = 0.02, color = '#3d8f58') {
    return this.at(x, y, z, this.rand() * 6, (k) => { k.cyl(0, 0, 0, 0.14, 0.18, 0.7, 5, C.woodDark); k.wave(0.025, () => { for (let i = 0; i < 3; i++) k.cyl(0, 0.55 + i * 0.95, 0, 0.04, 1.15 - i * 0.28, 1.5, 7, i % 2 ? C.pine : color); }); }, s);
  }
  torii(x, z, w, h, color, o = {}) {
    return this.at(x, o.y || 0, z, o.ry || 0, (k) => {
      const t = w * 0.085; for (const d of [-1, 1]) { k.cyl(d * w * 0.4, 0, 0, t * 0.85, t, h, 7, color); k.cyl(d * w * 0.4, 0, 0, t * 1.35, t * 1.4, h * 0.1, 7, o.foot || '#3a2f3a'); }
      k.box(0, h * 0.76, 0, w * 0.96, t * 1.3, t * 1.1, color); k.box(0, h * 0.8, 0, t * 1.1, h * 0.2, t * 0.9, o.plate || color); k.box(0, h, 0, w * 1.1, t * 1.3, t * 1.7, color); k.box(0, h + t * 1.3, 0, w * 1.18, t * 0.9, t * 2.1, o.cap || '#3a2f3a'); for (const d of [-1, 1]) k.box(d * w * 0.58, h + t * 1.5, 0, w * 0.14, t * 0.9, t * 2.1, o.cap || '#3a2f3a', { rz: d * 0.28 });
    });
  }
  /* Paper or brass lantern, glowing. */
  lantern(x, y, z, r, color = '#ff5340') { this.mark(x, y, z, '#ff7a45', Math.min(0.8, 0.35 + r)); this.lit(0.55, () => this.ball(x, y, z, r, color, { sy: 1.15 })); this.cyl(x, y + r * 0.95, z, r * 0.55, r * 0.55, r * 0.25, 6, C.dark); return this.cyl(x, y - r * 1.2, z, r * 0.55, r * 0.55, r * 0.25, 6, C.dark); }

  /* Two parts with faces in the same plane flicker: the graphics card picks one at random for every pixel.
     This finds such faces and lifts the smaller one a hair, so models can be piled up from overlapping blocks freely. */
  settle(lift = 0.012, hot = null) {
    const P = this.pos, n = P.length / 9, N = new Float64Array(n * 5), key = new Int32Array(n), at = new Int32Array(n), planes = new Map();
    let bits = 10; while (1 << bits < n * 6) bits++; const owner = new Int32Array(1 << bits), slot = (k, q) => (Math.imul(k, 0x9E3779B1) ^ Math.imul(q, 0x85EBCA6B)) >>> (32 - bits);
    for (let p = 0, t = 0; t < n; t++) {
      while (p + 1 < this.parts.length && this.parts[p + 1] <= t) p++;
      const i = t * 9, ux = P[i + 3] - P[i], uy = P[i + 4] - P[i + 1], uz = P[i + 5] - P[i + 2], vx = P[i + 6] - P[i], vy = P[i + 7] - P[i + 1], vz = P[i + 8] - P[i + 2];
      let x = uy * vz - uz * vy, y = uz * vx - ux * vz, z = ux * vy - uy * vx; const L = Math.sqrt(x * x + y * y + z * z); if (L < 1e-5) continue; x /= L; y /= L; z /= L;
      const d = x * P[i] + y * P[i + 1] + z * P[i + 2], e = t * 5; N[e] = x; N[e + 1] = y; N[e + 2] = z; N[e + 3] = d; N[e + 4] = L;
      key[t] = ((Math.round(x * 100) + 128) << 16) | ((Math.round(y * 100) + 128) << 8) | (Math.round(z * 100) + 128); at[t] = Math.floor(d / 0.06); const s = slot(key[t], at[t]); owner[s] = !owner[s] || owner[s] === p + 1 ? p + 1 : -1;
    }
    for (let p = 0, t = 0; t < n; t++) {
      while (p + 1 < this.parts.length && this.parts[p + 1] <= t) p++;
      /* most faces have no other part anywhere near their plane */
      if (!key[t]) continue; let alone = true; for (let q = -1; q < 2; q++) { const o = owner[slot(key[t], at[t] + q)]; if (o && o !== p + 1) alone = false; } if (alone) continue;
      const i = t * 9, e = t * 5, d = N[e + 3], L = N[e + 4]; let list = planes.get(key[t]); if (!list) planes.set(key[t], list = []);
      /* triangles of one part in one plane make one face */
      let f = null; for (let q = list.length - 1; q >= 0 && list[q].p === p; q--) if (Math.abs(list[q].d - d) < 0.001) { f = list[q]; break; }
      if (!f) list.push(f = { p, d, at: d, area: 0, t: [], n: [N[e], N[e + 1], N[e + 2]], c: i }); f.t.push(t); f.area += L;
    }
    const moves = [];
    for (const list of planes.values()) {
      if (list.length < 2) continue; list.sort((a, b) => a.d - b.d);
      for (let a = 0, b; a < list.length; a = b) { for (b = a + 1; b < list.length && list[b].d - list[b - 1].d < lift * 2.5; b++); if (b - a < 2) continue; const c = list.slice(a, b); if (!hot || c.some((f) => hot.has(f.p))) this._stack(c, lift, moves, hot); }
    }
    for (const f of moves) {
      const by = f.at - f.d, [x, y, z] = f.n, corners = [], from = this.parts[f.p] * 9, to = f.p + 1 < this.parts.length ? this.parts[f.p + 1] * 9 : P.length, has = (i) => { for (const c of corners) if (P[c] === P[i] && P[c + 2] === P[i + 2] && P[c + 1] === P[i + 1]) return true; return false; };
      for (const t of f.t) for (let i = t * 9; i < t * 9 + 9; i += 3) if (!has(i)) corners.push(i);
      f.v = []; for (let i = from; i < to; i += 3) if (has(i)) f.v.push(i); f.by = [x * by, y * by, z * by];
    }
    for (const f of moves) for (const i of f.v) { P[i] += f.by[0]; P[i + 1] += f.by[1]; P[i + 2] += f.by[2]; }
    /* lifting a face stretches its neighbours, which can make two of those overlap: look once more */
    if (moves.length && !hot) this.settle(lift, new Set(moves.map((f) => f.p)));
  }
  /* Give every face of one plane its own height wherever it overlaps another one: big faces first, details on top. */
  _stack(faces, lift, moves, hot) {
    const P = this.pos, K = this.col, n = faces[0].n.map(Math.abs), [u, v] = n[1] >= n[0] && n[1] >= n[2] ? [0, 2] : n[0] >= n[2] ? [2, 1] : [0, 1], S = 1.5, grid = new Map(), wide = []; let stamp = 0;
    const apart = (a, b) => { for (let e = 0; e < 3; e++) { const i = e * 2, j = (i + 2) % 6, x = a[j + 1] - a[i + 1], y = a[i] - a[j], L = Math.hypot(x, y) || 1; let a0 = 1e9, a1 = -1e9, b0 = 1e9, b1 = -1e9; for (let q = 0; q < 6; q += 2) { const s = (a[q] * x + a[q + 1] * y) / L, t = (b[q] * x + b[q + 1] * y) / L; if (s < a0) a0 = s; if (s > a1) a1 = s; if (t < b0) b0 = t; if (t > b1) b1 = t; } if (a1 < b0 + 0.006 || b1 < a0 + 0.006) return true; } return false; };
    faces.sort((a, b) => Math.round((a.d - b.d) * 500) || b.area - a.area || a.p - b.p);
    for (const f of faces) {
      const tris = f.t.map((t) => { const i = t * 9, q = [P[i + u], P[i + v], P[i + 3 + u], P[i + 3 + v], P[i + 6 + u], P[i + 6 + v]]; q.f = f; q.i = i; q.x0 = Math.floor(Math.min(q[0], q[2], q[4]) / S); q.x1 = Math.floor(Math.max(q[0], q[2], q[4]) / S); q.y0 = Math.floor(Math.min(q[1], q[3], q[5]) / S); q.y1 = Math.floor(Math.max(q[1], q[3], q[5]) / S); q.wide = (q.x1 - q.x0 + 1) * (q.y1 - q.y0 + 1) > 400; return q; }), under = new Map(), [fx, fy, fz] = f.n;
      let all = !hot || hot.has(f.p); /* second time round only what moved can be in the way */
      const test = (q, o) => { if (o.by === stamp || o.f === f) return; o.by = stamp; if (!all && !hot.has(o.f.p)) return; if (under.has(o.f) || Math.abs(K[o.f.c] - K[f.c]) + Math.abs(K[o.f.c + 1] - K[f.c + 1]) + Math.abs(K[o.f.c + 2] - K[f.c + 2]) < 0.002) return; if (o.x1 < q.x0 || o.x0 > q.x1 || o.y1 < q.y0 || o.y0 > q.y1) return; if (apart(q, o) || apart(o, q)) return;
        /* how high the other face lies right here, as the two may not be perfectly parallel */
        const i = q.i, m = o.f.n; under.set(o.f, o.f.at - ((m[0] - fx) * (P[i] + P[i + 3] + P[i + 6]) + (m[1] - fy) * (P[i + 1] + P[i + 4] + P[i + 7]) + (m[2] - fz) * (P[i + 2] + P[i + 5] + P[i + 8])) / 3); };
      const look = () => { under.clear(); for (const q of tris) { stamp++; for (const o of wide) test(q, o); if (q.wide) { for (const cell of grid.values()) for (const o of cell) test(q, o); continue; } for (let x = q.x0; x <= q.x1; x++) for (let y = q.y0; y <= q.y1; y++) for (const o of grid.get(x * 8192 + y) || []) test(q, o); } };
      look(); if (!all && [...under.values()].some((h) => Math.abs(h - f.at) < lift * 0.95)) { all = true; look(); }
      const used = [...under.values()].sort((a, b) => a - b), free = (h) => used.every((q) => Math.abs(q - h) > lift * 0.95); for (const q of used) if (Math.abs(q - f.at) < lift * 0.95) f.at = q + lift;
      if (f.at - f.d > lift * 5) { f.at = f.d; for (let i = 0; i < 6; i++) if (free(f.d + i * lift)) { f.at = f.d + i * lift; break; } }
      if (f.at > f.d) moves.push(f);
      for (const q of tris) { if (q.wide) { wide.push(q); continue; } for (let x = q.x0; x <= q.x1; x++) for (let y = q.y0; y <= q.y1; y++) { const c = x * 8192 + y, cell = grid.get(c); cell ? cell.push(q) : grid.set(c, [q]); } }
    }
  }

  /* What slopes and has the colour of a roof is one with tiles or sheets of zinc, on temples, stations and sights as on the houses (roofOf() in houses.js). */
  roofed(city) {
    const P = this.pos, K = this.col, T = this.tags, at = (v) => { const q = Math.round(v * 50); return [Math.min(511, Math.abs(q)), q > 0 ? 1 : 0]; }, pure = (r, g, b) => { const q = [r, g, b].map((v) => Math.pow(v, 1 / 2.2)), m = Math.max(...q) || 1; return [...q.map((v) => v / m), m]; };
    const list = ROOFS_OF[city].map(([kind, hex, level]) => { const c = new THREE.Color(hex); return [kind, ...pure(c.r, c.g, c.b), !!level]; });
    for (let p = 0; p < this.parts.length; p++) {
      const from = this.parts[p], to = p + 1 < this.parts.length ? this.parts[p + 1] : P.length / 9, planes = [], [r, g, b, m] = pure(K[from * 9], K[from * 9 + 1], K[from * 9 + 2]);
      const as = list.find((q) => Math.abs(q[1] - r) < 0.03 && Math.abs(q[2] - g) < 0.03 && Math.abs(q[3] - b) < 0.03 && Math.abs(q[4] / m - 1) < 0.12); if (!as) continue;
      for (let t = from; t < to; t++) {
        const i = t * 9; if (T[t * 3] || this.fx[t * 6] || this.fx[t * 6 + 1]) continue;
        const u = [P[i + 3] - P[i], P[i + 4] - P[i + 1], P[i + 5] - P[i + 2]], v = [P[i + 6] - P[i], P[i + 7] - P[i + 1], P[i + 8] - P[i + 2]], n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]], l = Math.hypot(...n); if (l < 0.4) continue;
        const s = n[1] < 0 ? -1 / l : 1 / l, N = n.map((q) => q * s); if (as[5] ? N[1] < 0.997 || P[i + 1] < 3 || l < 3 : N[1] < 0.3 || N[1] > 0.997) continue;
        const d = N[0] * P[i] + N[1] * P[i + 1] + N[2] * P[i + 2]; let f = planes.find((q) => Math.abs(q.d - d) < 0.01 && q.N[0] * N[0] + q.N[1] * N[1] + q.N[2] * N[2] > 0.999); if (!f) planes.push(f = { d, N, E: u, t: [] }); f.t.push(t);
      }
      for (const { N, E, t } of planes) {      // R along the eaves, U up the slope; counted from the middle of the eaves
        const h = Math.hypot(N[0], N[2]), e = Math.hypot(E[0], E[2]), R = as[5] ? [E[0] / e, 0, E[2] / e] : [N[2] / h, 0, -N[0] / h], U = as[5] ? [-R[2], 0, R[0]] : [-N[0] * N[1] / h, h, -N[2] * N[1] / h]; let lo = null, mid = 0, n = 0;
        for (const q of t) for (let i = q * 9; i < q * 9 + 9; i += 3) { if (!lo || P[i + 1] < lo[1]) lo = [P[i], P[i + 1], P[i + 2]]; mid += R[0] * P[i] + R[2] * P[i + 2]; n++; } const x0 = mid / n, y0 = U[0] * lo[0] + U[1] * lo[1] + U[2] * lo[2];
        const across = (i) => R[0] * P[i] + R[2] * P[i + 2] - x0, above = (i) => U[0] * P[i] + U[1] * P[i + 1] + U[2] * P[i + 2] - y0, wide = t.some((q) => [0, 3, 6].some((c) => Math.abs(across(q * 9 + c)) > 10 || above(q * 9 + c) > 10));
        for (const q of t) for (let c = 0; c < 3; c++) {      // a tag reaches 10 m: on a bigger roof each triangle counts from a joint near its own middle
          const i = q * 9 + c * 3, e = q * 9, dx = wide ? Math.round((across(e) + across(e + 3) + across(e + 6)) / 3 / 5.2) * 5.2 : 0, dy = wide ? Math.round((above(e) + above(e + 3) + above(e + 6)) / 3 / 5.72) * 5.72 : 0, [a, right] = at(across(i) - dx), [b, up] = at(above(i) - dy); T[q * 3 + c] = as[0] * 1048576 + a * 2048 + b * 4 + right * 2 + up;
        }
      }
    }
  }
  geometry() {
    this.settle(); if (typeof CITY !== 'undefined' && CITY && ROOFS_OF[CITY.id]) this.roofed(CITY.id); const g = new THREE.BufferGeometry(); g.userData.homes = this.homes; g.userData.stands = this.stands;
    g.setAttribute('position', new THREE.Float32BufferAttribute(this.pos, 3));
    g.setAttribute('color', new THREE.Float32BufferAttribute(this.col, 3));
    g.setAttribute('aFx', new THREE.Float32BufferAttribute(this.fx, 2)); g.setAttribute('aTag', new THREE.Float32BufferAttribute(this.tags, 1));
    g.computeVertexNormals();
    g.computeBoundingSphere();
    return g;
  }
  mesh(o = {}) {
    const m = new THREE.Mesh(this.geometry(), o.material || MAT);
    m.castShadow = o.cast !== false; m.receiveShadow = true;
    return m;
  }
}
Kit._c = new THREE.Color();
Kit._t = new THREE.Matrix4();
Kit._v = new THREE.Vector3();
Kit._s = new THREE.Vector3();
Kit._up = new THREE.Vector3(0, 1, 0);
