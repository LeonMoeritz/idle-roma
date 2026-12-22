"""Makes sure phones never show an old version: the game file is named after the version, and the page looks for a newer
   one when it opens and whenever somebody comes back to it. It also takes a brake out of Godot's web page, see SWAP.
   And it lets the sound sleep, see QUIET. The font and the picture of web/shell.html are put beside it.
   python tools/stamp.py <folder of the web export> <version>"""
import os, re, shutil, sys

CHECK = """<script>
(function () {
	const mine = 'VERSION';
	let busy = false;
	function check() {
		if (busy) return;
		busy = true;
		fetch('version.txt?' + Date.now(), { cache: 'no-store' }).then((r) => r.ok ? r.text() : mine).then((t) => {
			const now = t.trim();
			// an address nobody has opened yet cannot come from the phone's memory; never try the same one twice
			if (/^[0-9a-z]+$/.test(now) && now !== mine && new URLSearchParams(location.search).get('v') !== now) location.replace(location.pathname + '?v=' + now);
		}).catch(() => {}).finally(() => { busy = false; });
	}
	check();
	document.addEventListener('visibilitychange', () => { if (!document.hidden) check(); });
	window.addEventListener('pageshow', (e) => { if (e.persisted) check(); });
}());
</script>
"""

# Godot mixes sound all the time, 350 times a second, even when there is none, and every time the processor has to wake up.
# So the sound sleeps until something is to be heard, and falls asleep again when it is over.
QUIET = """<script>
(function () {
	const Context = window.AudioContext || window.webkitAudioContext;
	if (!Context) return;
	const until = new WeakMap();
	function sleep(ctx) {
		setTimeout(() => {
			if (ctx.state !== 'running') return;
			if (performance.now() < (until.get(ctx) || 0)) sleep(ctx); else ctx.suspend();
		}, 1000);
	}
	const start = AudioBufferSourceNode.prototype.start;
	AudioBufferSourceNode.prototype.start = function (...a) {
		const ctx = this.context, sec = this.loop || !this.buffer ? 1e6 : this.buffer.duration / (this.playbackRate.value || 1);
		until.set(ctx, Math.max(until.get(ctx) || 0, performance.now() + sec * 1000 + 500));
		if (ctx.state === 'suspended') ctx.resume();
		return start.apply(this, a);
	};
	window.AudioContext = class extends Context {
		constructor(...a) {
			super(...a);
			this.addEventListener('statechange', () => { if (this.state === 'running') sleep(this); });
			if (this.state === 'running') sleep(this);
		}
	};
}());
</script>
"""

# Godot draws the finished picture into a buffer of its own first and copies it to the page at the end of each frame. For
# that Emscripten asks the graphics card two questions, and the processor has to wait for the answers: a fifth of all its
# work. The browser shows a picture only when it is complete anyway, so the detour is not needed.
SWAP = 'if(contextAttributes.explicitSwapControl&&!contextAttributes.renderViaOffscreenBackBuffer){contextAttributes.renderViaOffscreenBackBuffer=true}'

folder, version = sys.argv[1], sys.argv[2][:10]
page = os.path.join(folder, 'index.html'); s = open(page, encoding='utf-8').read(); pack = f'index-{version}.pck'
def swap(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
swap('"index.pck":', f'"{pack}":')
swap('"executable":"index"', f'"executable":"index","mainPack":"{pack}"')
swap('<script src="index.js">', f'<script src="index.js?v={version}">')
swap('</head>', CHECK.replace('VERSION', version) + QUIET + '</head>')
code = os.path.join(folder, 'index.js'); js = open(code, encoding='utf-8').read()
assert js.count(SWAP) == 1, 'a new version of Godot? look for renderViaOffscreenBackBuffer in index.js'
open(code, 'w', encoding='utf-8', newline='').write(js.replace(SWAP, 'contextAttributes.renderViaOffscreenBackBuffer=false;'))
os.rename(os.path.join(folder, 'index.pck'), os.path.join(folder, pack))
open(page, 'w', encoding='utf-8', newline='').write(s)
home = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
for a, b in [('fonts/LilitaOne-Regular.ttf', 'title.ttf'), ('icons/rome_colosseum_5.png', 'title.png')]: shutil.copyfile(os.path.join(home, a), os.path.join(folder, b))
open(os.path.join(folder, 'version.txt'), 'w').write(version)
print('version', version)
