"""Makes sure phones never show an old version: the game file is named after the version, and the page looks for a newer
   one when it opens and whenever somebody comes back to it. It also takes a brake out of Godot's web page, see SWAP.
   And it lets the sound sleep, see QUIET. The font and the picture of web/shell.html are put beside it.
   Every city becomes a file of its own, so that nobody has to wait for cities they do not play, see split(). All these files are
   packed as .xz, see store(): the page unpacks them (web/boot/unpack.js), half as much to download as with what Pages does itself.
   python tools/stamp.py <folder of the web export> <version>
   Afterwards tools/shader_list.js writes down which shader programs the game asks for, and this puts the list beside the page:
   python tools/stamp.py <folder> shaders <list.json>
   Needs Python 3.14 or the package zstandard."""
import concurrent.futures, hashlib, json, lzma, os, re, shutil, struct, sys

_unzstd_fn = None

def _unzstd(data):
    global _unzstd_fn
    if _unzstd_fn is None:
        try:
            from compression import zstd
            _unzstd_fn = zstd.decompress
        except ImportError:
            import zstandard
            _unzstd_fn = lambda b: zstandard.ZstdDecompressor().decompressobj().decompress(b)
    return _unzstd_fn(data)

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

CITIES = ['rome', 'paris', 'kyoto', 'cairo', 'gastein', 'berlin', 'shanghai']
folder = ''

def moved(d):
    """An unpacked model begins with four letters more, and the file knows where in it each of its parts lies: four further on
       (ResourceLoaderBinary::open)."""
    at = 0
    def number(kind, size):
        nonlocal at
        n, = struct.unpack_from('<' + kind, d, at); at += size
        return n
    def text():
        nonlocal at
        n = number('I', 4); at += n
    def shift():
        n = number('Q', 8)
        if n: struct.pack_into('<Q', d, at - 8, n + 4)
    assert number('I', 4) == 0 and number('I', 4) == 0        # not the other way round, no 64 bit numbers
    at += 8
    assert number('I', 4) == 6, 'a new version of Godot? unknown kind of resource'
    text(); shift()
    flags = number('I', 4); at += 8      # the uid
    if flags & 8: text()                 # the class of the script
    at += 44
    for _ in range(number('I', 4)): text()
    for _ in range(number('I', 4)):
        text(); text()
        if flags & 2: at += 8
    for _ in range(number('I', 4)):
        text(); shift()
    return bytes(d)

def loose(data):
    """A file of Godot without the compression it has inside: in blocks of 4 KB it saves little, and nothing can press it any further."""
    if data[:4] == b'RSCC':       # models, fonts (FileAccessCompressed)
        mode, block, total = struct.unpack_from('<3I', data, 4)
        assert mode == 2, 'a new version of Godot? not zstd any more'
        count = total // block + 1
        sizes = struct.unpack_from(f'<{count}I', data, 16); at = 16 + 4 * count
        out = bytearray()
        for n in sizes:
            out += _unzstd(data[at:at + n]); at += n
        assert len(out) == total and data[at:] == b'RSCC', (len(out), total)
        return b'RSRC' + moved(out)
    if data[:4] == b'GDSC' and data[8:12] != bytes(4):      # scripts; 0 = not compressed
        out = _unzstd(data[12:])
        assert len(out) == struct.unpack_from('<I', data, 8)[0]
        return data[:8] + bytes(4) + out
    return data

def store(name, data, out_folder=None):
    """Packs it and puts it into the folder. Named after what is in it: whoever has it already keeps it. -> [name, size, size unpacked]"""
    target = folder if out_folder is None else out_folder
    small = lzma.compress(data, format=lzma.FORMAT_XZ, check=lzma.CHECK_CRC32, filters=[{'id': lzma.FILTER_LZMA2, 'preset': 9 | lzma.PRESET_EXTREME, 'dict_size': 1 << 24}])
    file = f'{name}-{hashlib.sha256(data).hexdigest()[:12]}.xz'
    open(os.path.join(target, file), 'wb').write(small)
    return [file, len(small), len(data)]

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

def filter_unused_icons(files, home_dir):
    """Drops non-hero icons/*.png (and their .import + .godot/imported/*.ctex remap targets) using data/cities.json."""
    if 'data/cities.json' in files:
        cities = json.loads(files['data/cities.json'].decode('utf-8'))
    else:
        cities = json.load(open(os.path.join(home_dir, 'data/cities.json'), encoding='utf-8'))
    heroes = {f'icons/{c}_{meta["hero"]}_5.png' for c, meta in cities.items()}
    keep_targets = set()
    for hp in heroes:
        imp = hp + '.import'
        if imp in files:
            keep_targets |= {q for q in re.findall(r'"res://([^"]+)"', files[imp].decode('utf-8', errors='ignore')) if q in files}
    drop_icons = []
    drop_targets = set()
    for n in list(files):
        if n.startswith('icons/') and n.endswith('.png.import') and n[:-7] not in heroes:
            drop_icons.append(n)
            for q in re.findall(r'"res://([^"]+)"', files[n].decode('utf-8', errors='ignore')):
                if q in files and q not in keep_targets:
                    drop_targets.add(q)
        elif n.startswith('icons/') and n.endswith('.png') and n not in heroes:
            drop_icons.append(n)
    for n in drop_icons:
        files.pop(n, None)
    for q in drop_targets:
        files.pop(q, None)
    return files, len(drop_icons), len(drop_targets)

def split(path, out_folder=None, home_dir=None):
    """Takes the pack apart into one with the game and one for each city. A new version of the game does not make anybody download
       a city again that is still the same. Only the 7 hero PNGs (from data/cities.json) stay in icons/ for the world menu. -> name: what store() says"""
    home_dir = home_dir or os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
    head, files = read_pack(path)
    files, drop_icons, drop_ctex = filter_unused_icons(files, home_dir)
    if drop_icons or drop_ctex:
        print(f'dropped  {drop_icons} unused icon entries and {drop_ctex} imported targets')
    files = {n: loose(d) for n, d in files.items()}
    made = {}
    for c in CITIES:
        mine = {n for n in files if n.startswith((f'models/{c}/', f'data/{c}.', f'data/{c}_', f'textures/{c}_'))}
        for n in list(mine):          # what Godot has converted lies elsewhere
            if n.endswith(('.import', '.remap')): mine |= {q for q in re.findall(r'"res://([^"]+)"', files[n].decode()) if q in files}
        assert f'data/{c}.json' in mine and f'models/{c}/town.scn' in mine, c
        made[c] = pack_of(head, {n: files.pop(n) for n in mine})
    rest = {n.split('/')[1] for n in files if n.startswith('models/') and n.count('/') > 1}
    assert not rest, f'cities missing in CITIES: {rest}'
    made['game'] = pack_of(head, files)
    os.remove(path)
    with concurrent.futures.ThreadPoolExecutor() as pool: return dict(zip(made, pool.map(lambda c: store(c, made[c], out_folder), made)))

if __name__ == '__main__':
    folder, version = sys.argv[1], sys.argv[2][:10]
    page = os.path.join(folder, 'index.html'); s = open(page, encoding='utf-8').read()
    def swap(a, b):
        global s
        assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
    home = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
    if version == 'shaders':
        swap('window.touristTycoonShaderList = null;', f'window.touristTycoonShaderList = {json.dumps(store("shaders", open(sys.argv[3], "rb").read(), folder))};')
        open(page, 'w', encoding='utf-8', newline='').write(s)
        sys.exit()
    packs = split(os.path.join(folder, 'index.pck'), folder, home)
    for n, p in packs.items(): print('%-8s %5.1f MB, unpacked %5.1f MB' % (n, p[1] / 1e6, p[2] / 1e6))
    s = re.sub(r'"index\.pck":\d+,?', '', s)
    swap('<script src="index.js">', f'<script src="index.js?v={version}">')
    swap('</head>', f'<script>window.touristTycoonPacks = {json.dumps(packs)}; window.touristTycoonShaderList = null;</script>\n' + CHECK.replace('VERSION', version) + QUIET
         + '<script>\n' + open(os.path.join(home, 'web/boot/shaders.js'), encoding='utf-8').read() + '</script>\n</head>')
    code = os.path.join(folder, 'index.js'); js = open(code, encoding='utf-8').read()
    assert js.count(SWAP) == 1, 'a new version of Godot? look for renderViaOffscreenBackBuffer in index.js'
    open(code, 'w', encoding='utf-8', newline='').write(js.replace(SWAP, 'contextAttributes.renderViaOffscreenBackBuffer=false;'))
    open(page, 'w', encoding='utf-8', newline='').write(s)
    for a, b in [('web/boot/unpack.js', 'unpack.js'), ('web/boot/xz.js', 'xz.js'), ('fonts/LilitaOne-Regular.ttf', 'title.ttf'), ('textures/title.webp', 'title.webp')]: shutil.copyfile(os.path.join(home, a), os.path.join(folder, b))
    open(os.path.join(folder, 'version.txt'), 'w').write(version)
    print('version', version)
