// Opens the web version once and writes down every shader program that Godot has built by the time the city is on screen,
// so that the page can give them to the graphics card at once, while the game is being downloaded (web/boot/shaders.js).
// Six lists: with a graphics card, without, and for "low" (Quality.LOW), drawn as fine as the screen and less fine (Quality.PIXELS): the shaders differ.
// The page must have been through tools/stamp.py, which afterwards puts the list beside it.
// It is also the test that the game runs in a browser: it ends with 2 if a script is broken there, as when our small engine lacks a class (tools/engine).
// node tools/shader_list.js <folder of the page> <list.json> [path of Chrome]      needs playwright or playwright-core
const { chromium } = (() => { try { return require('playwright'); } catch (e) { return require('playwright-core'); } })();
const http = require('http'), fs = require('fs'), path = require('path');
const [, , folder, out, chrome] = process.argv;
const TYPES = { '.html': 'text/html', '.js': 'text/javascript', '.wasm': 'application/wasm' };
const QUIET = 12000, LONGEST = 240000;       // milliseconds without a new program: that was all

function record(card) {     // runs in the page, before anything else
	const P = WebGL2RenderingContext.prototype, list = window.shaderList = { context: null, texts: [], programs: [], last: 0 };
	const at = new Map(), index = (t) => { if (!at.has(t)) at.set(t, list.texts.push(t) - 1); return at.get(t); };
	const wrap = (k, f) => { const old = P[k]; P[k] = function (...a) { f.call(this, ...a); return old.apply(this, a); }; };
	wrap('shaderSource', function (s, t) { s.isText = t; s.isVertex = this.getShaderParameter(s, this.SHADER_TYPE) === this.VERTEX_SHADER; });
	wrap('attachShader', (p, s) => { (p.has = p.has || []).push(s); });
	wrap('transformFeedbackVaryings', (p) => { p.other = true; });
	wrap('linkProgram', (p) => {
		const v = p.has.find((s) => s.isVertex), f = p.has.find((s) => !s.isVertex);
		if (p.other || v.isText.length + f.isText.length < 400) return;     // the empty one of shaders.js
		list.programs.push([index(v.isText), index(f.isText)]);
		list.last = performance.now();
	});
	for (const k of ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'clear', 'blitFramebuffer']) P[k] = () => {};      // nobody looks at the picture, and without it this is quick
	const get = HTMLCanvasElement.prototype.getContext;
	HTMLCanvasElement.prototype.getContext = function (kind, how) { if (kind === 'webgl2' && how && this.id === 'canvas' && !list.context) list.context = { ...how }; return get.call(this, kind, how); };
	// the shaders are others when the processor has to draw, as it does here (scripts/quality.gd)
	const ask = P.getParameter;
	if (card) P.getParameter = function (k) { return k === 0x9246 || k === this.RENDERER ? 'a graphics card' : ask.call(this, k); };
}

let broken = false;
async function look(browser, url, card, fine, low) {
	const page = await browser.newPage({ viewport: { width: 412, height: 915 }, deviceScaleFactor: fine ? 1 : 3.5 });
	page.on('pageerror', (e) => console.log(String(e).slice(0, 300)));
	page.on('console', (m) => { if (/SCRIPT ERROR|is disabled|Unknown class/.test(m.text())) { broken = true; console.log(m.text().slice(0, 300)); } });
	await page.addInitScript(record, card);
	await page.addInitScript((yes) => localStorage.setItem('touristTycoonLow', yes ? '1' : '0'), low);
	const start = Date.now();
	await page.goto(url);
	for (;;) {
		await new Promise((r) => setTimeout(r, 1000));
		const [still, up] = await page.evaluate(() => { const l = document.getElementById('load'); return [performance.now() - window.shaderList.last, !l || l.classList.contains('gone')]; });
		if (up && still > QUIET) { console.log(`up after ${Math.round((Date.now() - start) / 1000)} s`); break; }
		if (Date.now() - start > LONGEST) { if (!up) throw new Error('the game does not start'); break; }
	}
	const found = await page.evaluate(() => window.shaderList);
	await page.close();
	return found;
}

(async () => {
	const server = http.createServer((q, r) => {
		const file = path.join(folder, path.normalize(decodeURIComponent(q.url.split('?')[0])).replace(/\/$/, '/index.html'));
		fs.readFile(file, (e, data) => { r.writeHead(e ? 404 : 200, { 'content-type': TYPES[path.extname(file)] || 'application/octet-stream' }); r.end(data); });
	});
	await new Promise((r) => server.listen(0, '127.0.0.1', r));
	const browser = await chromium.launch({ executablePath: chrome, args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
	const all = { context: null, texts: [], programs: {} };
	for (const kind of ['card fine', 'card', 'none fine', 'none', 'low fine', 'low']) {
		const { context, texts, programs } = await look(browser, `http://127.0.0.1:${server.address().port}/`, !kind.startsWith('none'), kind.endsWith('fine'), kind.startsWith('low'));
		if (broken) process.exit(2);     // it does not even run: nothing to publish
		if (!context || programs.length < 40) throw new Error(`only ${programs.length} programs`);
		all.context = context;
		all.programs[kind] = programs.map((p) => p.map((i) => { const t = texts[i]; return all.texts.includes(t) ? all.texts.indexOf(t) : all.texts.push(t) - 1; }));
		console.log(`${kind}: ${programs.length} shader programs`);
	}
	fs.writeFileSync(out, JSON.stringify(all));
	await browser.close();
	server.close();
})().catch((e) => { console.error(e); process.exit(1); });
