/* Only the park of Rome (tools/web/js/park.js), without a browser and without exporting the whole city: writes tools/raw/rome/park.bin
   in the format of tools/export.js. Needs three.js 0.160 somewhere node finds it: THREE=/path/to/three/build/three.cjs node tools/park.js
   Then: cp tools/park_swap.gd models/_p.gd && godot --headless --path . --script res://models/_p.gd ; rm models/_p.gd*
   and tools/tile_models.gd for rome. */
const vm = require('vm'), fs = require('fs'), path = require('path'), js = path.join(__dirname, 'web/js/');
const THREE = require(path.resolve(process.env.THREE || 'node_modules/three/build/three.cjs')), box = vm.createContext({ THREE, console, Math });
const run = (code, name) => vm.runInContext(code, box, { filename: name });
for (const f of ['kit.js', 'landmarks.js', 'park.js']) run(fs.readFileSync(js + f, 'utf8'), f);
const rome = fs.readFileSync(js + 'rome.js', 'utf8'), line = (word) => rome.split('\n').find((l) => l.trim().startsWith(word)).trim().replace(/,$/, '');
run(`const ROME_THEME = { ${line('pavilion(k)')} };`, 'rome.js');
const [px, pz] = JSON.parse(/park: (\[[^\]]+\])/.exec(rome)[1]), k = run(`(() => { const k = new Kit(66); k.rand = rng(66); romePark(k, ${px}, ${pz}); return k; })()`, 'park');
const enc = (c) => { c = Math.min(1, Math.max(0, c)); return c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; }, n = k.pos.length / 3, F = new Float32Array(1 + n * 9); F[0] = n;
for (let i = 0, o = 1; i < n; i++) { for (let c = 0; c < 3; c++) F[o++] = k.pos[i * 3 + c]; for (let c = 0; c < 3; c++) F[o++] = enc(k.col[i * 3 + c]); F[o++] = k.fx[i * 2]; F[o++] = k.fx[i * 2 + 1]; F[o++] = 0; }
fs.mkdirSync(path.join(__dirname, 'raw/rome'), { recursive: true }); fs.writeFileSync(path.join(__dirname, 'raw/rome/park.bin'), F); console.log('park', n / 3, 'triangles');
