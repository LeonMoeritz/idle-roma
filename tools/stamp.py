"""Makes sure phones never show an old version: the game file is named after the version, and the page looks for a newer
   one when it opens and whenever somebody comes back to it. Also puts the font and the picture of web/shell.html beside it.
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

folder, version = sys.argv[1], sys.argv[2][:10]
page = os.path.join(folder, 'index.html'); s = open(page, encoding='utf-8').read(); pack = f'index-{version}.pck'
def swap(a, b):
    global s
    assert s.count(a) == 1, (s.count(a), a); s = s.replace(a, b)
swap('"index.pck":', f'"{pack}":')
swap('"executable":"index"', f'"executable":"index","mainPack":"{pack}"')
swap('<script src="index.js">', f'<script src="index.js?v={version}">')
swap('</head>', CHECK.replace('VERSION', version) + '</head>')
os.rename(os.path.join(folder, 'index.pck'), os.path.join(folder, pack))
open(page, 'w', encoding='utf-8', newline='').write(s)
home = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
for a, b in [('fonts/LilitaOne-Regular.ttf', 'title.ttf'), ('icons/rome_colosseum_5.png', 'title.png')]: shutil.copyfile(os.path.join(home, a), os.path.join(folder, b))
open(os.path.join(folder, 'version.txt'), 'w').write(version)
print('version', version)
