/* Runs the exporter (tools/export.js) in a browser of its own: no server, no window. Used by tools/make_city.sh.

     node tools/browser.js city <city>      the whole city   -> tools/raw/<city>/, data/<city>.json
     node tools/browser.js plots <city>     only the houses on the plots of the services, after tools/plots.py and tools/stations.py

     node tools/browser.js outer <city>                the houses around the town (outer0-7), then `_b.gd -- outer <city>`
     node tools/browser.js trains <city>               only the trains (js/trains.js), then `_b.gd -- trains <city>`
     node tools/browser.js boats <city>                only the boats, then `_b.gd -- boats <city>`
     node tools/browser.js sights <city> [sight ...]   only the looks of the sights, then tools/sights.py and `_b.gd -- sights <city>`

   The pictures of the sights (icons/) stay as they are; ICONS=1 takes them anew. Without a graphics card they get specks, so look at them.
   Needs playwright with Chromium and three.js 0.160: THREE=<path to three.min.js>, else it is fetched. */
const { chromium } = require('playwright'), fs = require('fs'), path = require('path');
const ROOT = path.dirname(__dirname), WEB = ROOT + '/tools/web', [what, city, ...ids] = process.argv.slice(2), KIND = { '.js': 'text/javascript', '.css': 'text/css', '.html': 'text/html' };
if (!['city', 'plots', 'outer', 'sights', 'boats', 'trains'].includes(what) || !city) { console.log('node tools/browser.js city|plots|outer|sights <city>'); process.exit(1); }
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), p = await b.newPage({ viewport: { width: 200, height: 120 } }); let bad = 0;
  p.on('pageerror', (e) => { bad++; console.log('pageerror ' + e.message + '\n' + (e.stack || '').split('\n').slice(0, 4).join('\n')); });
  await p.route('http://127.0.0.1:8377/**', (r) => { const f = WEB + new URL(r.request().url()).pathname; fs.existsSync(f) ? r.fulfill({ path: f, contentType: KIND[path.extname(f)] }) : r.abort(); });
  await p.route('http://127.0.0.1:8378/**', (r) => { const f = path.join(ROOT, new URL(r.request().url()).pathname); if (f.startsWith(ROOT + '/icons/') && fs.existsSync(f) && !process.env.ICONS) return r.fulfill({ body: '', headers: { 'Access-Control-Allow-Origin': '*' } }); fs.mkdirSync(path.dirname(f), { recursive: true }); fs.writeFileSync(f, r.request().postDataBuffer() || Buffer.alloc(0)); r.fulfill({ body: '', headers: { 'Access-Control-Allow-Origin': '*' } }); });
  if (process.env.THREE) await p.route('https://cdn.jsdelivr.net/npm/three@*/**', (r) => r.fulfill({ path: process.env.THREE, contentType: 'text/javascript' }));
  await p.route(/fonts\.(googleapis|gstatic)\.com/, (r) => r.abort());
  await p.goto('http://127.0.0.1:8377/index.html'); await p.waitForFunction(() => typeof view !== 'undefined' && view.world, null, { timeout: 90000 }); await p.waitForTimeout(1500); await p.addScriptTag({ path: ROOT + '/tools/export.js' });
  const D = what === 'plots' ? JSON.parse(fs.readFileSync(`${ROOT}/data/${city}.json`)) : {}; console.log(city, JSON.stringify(await p.evaluate(([w, c, a, s, i]) => (w === 'city' ? exportCity(c) : w === 'boats' ? openCity(c).then(exportBoats) : w === 'trains' ? openCity(c).then(exportTrains) : w === 'sights' ? openCity(c).then(() => exportSights(i.length ? i : undefined)) : w === 'outer' ? exportOuter(c) : exportPlots(c, a, s)), [what, city, D.plots, D.service, ids])));
  await b.close(); process.exit(bad ? 1 : 0);
})().catch((e) => { console.log('FAILED', e.message); process.exit(1); });
