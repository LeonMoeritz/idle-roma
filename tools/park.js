/* Only the park of Rome or Paris (tools/web/js/park.js), without a browser and without exporting the whole city: writes tools/raw/<city>/park.bin
   in the format of tools/export.js, the light of its lamps (lamps_park.f32) and "park" in data/<city>.json. Needs three.js 0.160 somewhere node finds it: THREE=/path/to/three/build/three.cjs node tools/park.js <rome|paris>
   Then: cp tools/park_swap.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd -- <city> ; rm models/_p.gd*
   and tools/tile_models.gd for that city. */
const vm = require('vm'), fs = require('fs'), path = require('path'), js = path.join(__dirname, 'web/js/'), city = process.argv[2] || 'rome';
const THREE = require(path.resolve(process.env.THREE || 'node_modules/three/build/three.cjs')), box = vm.createContext({ THREE, console, Math });
const run = (code, name) => vm.runInContext(code, box, { filename: name });
for (const f of ['kit.js', 'landmarks.js', 'park.js']) run(fs.readFileSync(js + f, 'utf8'), f);
const rome = fs.readFileSync(js + 'rome.js', 'utf8'), line = (word) => rome.split('\n').find((l) => l.trim().startsWith(word)).trim().replace(/,$/, '');
run(`const ROME_THEME = { ${line('pavilion(k)')} };`, 'rome.js');
const plan = fs.readFileSync(js + city + '.js', 'utf8'), [px, pz] = JSON.parse(/park: (\[[^\]]+\])/.exec(plan)[1]), k = run(`(() => { const k = new Kit(66); k.rand = rng(66); ${city}Park(k, ${px}, ${pz}); return k; })()`, 'park');
const enc = (c) => { c = Math.min(1, Math.max(0, c)); return c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; }, n = k.pos.length / 3, F = new Float32Array(1 + n * 9); F[0] = n;
for (let i = 0, o = 1; i < n; i++) { for (let c = 0; c < 3; c++) F[o++] = k.pos[i * 3 + c]; for (let c = 0; c < 3; c++) F[o++] = enc(k.col[i * 3 + c]); F[o++] = k.fx[i * 2]; F[o++] = k.fx[i * 2 + 1]; F[o++] = 0; }
fs.mkdirSync(path.join(__dirname, 'raw', city), { recursive: true }); fs.writeFileSync(path.join(__dirname, 'raw', city, 'park.bin'), F); fs.writeFileSync(path.join(__dirname, 'raw', city, 'park_rim.json'), JSON.stringify(k.rim)); console.log('park', n / 3, 'triangles');
/* the light of its lamps, worked out as in tools/export.js */
const light = fs.readFileSync(path.join(__dirname, 'export.js'), 'utf8').match(/^function lampLight[\s\S]*?^}/m)[0], map = /map: (\{[^}]+\})/.exec(plan)[1];
box.X = { r3: (v) => Math.round(v * 1000) / 1000, send: (to, data) => fs.writeFileSync(path.join(__dirname, '..', to), data) };
(async () => {
  const { blank, pour, halo, cut } = run(`const MAP = ${map}; ${light}; lampLight('${city}')`, 'export.js'), sum = blank(); for (const q of k.glows) pour(sum, q[0], q[2], q[4], q[3], q[5]);
  const park = JSON.stringify({ patch: await cut(sum, 'lamps_park'), halos: k.glows.map(halo) }), file = path.join(__dirname, `../data/${city}.json`), old = fs.readFileSync(file, 'utf8');
  fs.writeFileSync(file, old.replace(/,"park":\{"patch":[^{}]*\}/, '').replace(/\}\s*$/, `,"park":${park}}`)); console.log('lamps', k.glows.length);
})();
