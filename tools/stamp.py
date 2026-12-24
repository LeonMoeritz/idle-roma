"""Makes sure phones never show an old version: the game file is named after the version, and the page looks for a newer
   one when it opens and whenever somebody comes back to it. It also takes a brake out of Godot's web page, see SWAP.
   And it lets the sound sleep, see QUIET. The font and the film of web/shell.html are put beside it.
   Every city becomes a file of its own, so that nobody has to wait for cities they do not play, see split().
   python tools/stamp.py <folder of the web export> <version>"""
import hashlib, json, os, re, shutil, struct, sys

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
	window.touristTycoonCheck = check;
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

CITIES = ['rome', 'paris', 'kyoto', 'cairo', 'gastein', 'berlin']

def read_pack(path):
    """The files of a Godot pack: name -> content."""
    d = open(path, 'rb').read()
    magic, kind, _, _, _, flags, base, at = struct.unpack_from('<4s5I2Q', d)
    assert (magic, kind, flags) == (b'GDPC', 4, 2), f'a new version of Godot? unknown kind of pack: {magic} {kind} {flags}'
    files = {}
    count, = struct.unpack_from('<I', d, at); at += 4
    for _ in range(count):
        n, = struct.unpack_from('<I', d, at); at += 4
        name = d[at:at + n].rstrip(b'\0').decode(); at += n
        start, size, md5, flag = struct.unpack_from('<2Q16sI', d, at); at += 36
        files[name] = d[base + start:base + start + size]
        assert flag == 0 and hashlib.md5(files[name]).digest() == md5, name
    return d[:24], files

def pack_of(head, files):
    """A pack with these files. `head`: the first bytes of the one they come from, with the version of Godot."""
    body, index = bytearray(), bytearray(struct.pack('<I', len(files)))
    for name in sorted(files):
        data, n = files[name], name.encode()
        n += b'\0' * (-len(n) % 4)
        index += struct.pack('<I', len(n)) + n + struct.pack('<2Q16sI', len(body), len(data), hashlib.md5(data).digest(), 0)
        body += data + b'\0' * (-len(data) % 16)
    return head + struct.pack('<2Q', 112, 112 + len(body)) + b'\0' * 72 + body + index

def split(path):
    """Takes the cities out of the pack. Their files are named after what is in them: a new version of the game does not
       make anybody download a city again that is still the same. Pictures (icons/) stay: the world menu shows all cities."""
    head, files = read_pack(path)
    made = {}
    for c in CITIES:
        mine = {n for n in files if n.startswith((f'models/{c}/', f'data/{c}.', f'data/{c}_', f'textures/{c}_'))}
        for n in list(mine):          # what Godot has converted lies elsewhere
            if n.endswith(('.import', '.remap')): mine |= {q for q in re.findall(r'"res://([^"]+)"', files[n].decode()) if q in files}
        assert f'data/{c}.json' in mine and f'models/{c}/town.scn' in mine, c
        data = pack_of(head, {n: files.pop(n) for n in mine})
        name = f'{c}-{hashlib.sha256(data).hexdigest()[:12]}.pck'
        open(os.path.join(folder, name), 'wb').write(data)
        made[c] = [name, len(data)]
    rest = {n.split('/')[1] for n in files if n.startswith('models/') and n.count('/') > 1}
    assert not rest, f'cities missing in CITIES: {rest}'
    open(path, 'wb').write(pack_of(head, files))
    return made

folder, version = sys.argv[1], sys.argv[2][:10]
page = os.path.join(folder, 'index.html'); s = open(page, encoding='utf-8').read(); pack = f'index-{version}.pck'
def swap(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
main = os.path.join(folder, 'index.pck')
cities = split(main)
assert len(re.findall(r'"index\.pck":\d+', s)) == 1
s = re.sub(r'"index\.pck":\d+', ','.join(f'"{n}":{size}' for n, size in [(pack, os.path.getsize(main)), *cities.values()]), s)
swap('"executable":"index"', f'"executable":"index","mainPack":"{pack}"')
swap('<script src="index.js">', f'<script src="index.js?v={version}">')
swap('</head>', f'<script>window.touristTycoonPacks = {json.dumps(cities)};</script>\n' + CHECK.replace('VERSION', version) + QUIET + '</head>')
code = os.path.join(folder, 'index.js'); js = open(code, encoding='utf-8').read()
assert js.count(SWAP) == 1, 'a new version of Godot? look for renderViaOffscreenBackBuffer in index.js'
open(code, 'w', encoding='utf-8', newline='').write(js.replace(SWAP, 'contextAttributes.renderViaOffscreenBackBuffer=false;'))
os.rename(main, os.path.join(folder, pack))
open(page, 'w', encoding='utf-8', newline='').write(s)
home = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
for a, b in [('fonts/LilitaOne-Regular.ttf', 'title.ttf'), *[(f'web/title_{s}.{t}', f'title_{s}.{t}') for s in ('wide', 'tall') for t in ('mp4', 'webp')]]: shutil.copyfile(os.path.join(home, a), os.path.join(folder, b))
open(os.path.join(folder, 'version.txt'), 'w').write(version)
print('version', version)
