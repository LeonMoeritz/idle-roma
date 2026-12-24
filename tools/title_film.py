"""Films the loading screen: records scenes of the running game and cuts them together. Run it again when the cities look different.
   python3 tools/title_film.py [scenes]     records everything, or only the scenes named (the others from the last time are used again), then cuts
   It needs godot, xvfb-run and ffmpeg (with libx264, libvpx, libtheora and libwebp); without a graphics card about half an hour. NOW=0: only cut.
   Makes web/title_wide.* and web/title_tall.* (a phone held upright gets a film of its own) with a first picture each, and
   textures/title.ogv for where there is no web page. Recordings stay in the folder FILM (/tmp/title_film)."""
import os, shutil, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ROOM = os.environ.get('FILM', '/tmp/title_film')
# in the order of the film, wide and close by turns: name, seconds, words for scripts/dev/pictures.gd (what `move` means stands there at _roll),
# and for the tall film other words where the same would not fit
SCENES = [
    ('colosseum', 2.6, 'city=rome hour=17.5 x=63.5 z=31.7 move=0.5,0.38,64,5;0.66,0.38,57,5', ''),
    ('market', 2.0, 'city=rome hour=10 scene=market move=0.45,0.28,11,1.3;0.62,0.27,9.5,1.3', ''),
    ('pagoda', 2.4, 'city=kyoto season=0 hour=7.4 x=68.5 z=19.4 move=0.6,0.36,54,9;0.44,0.36,49,9', ''),
    ('pond', 2.0, 'city=kyoto season=2 hour=17.5 x=-42 z=-43 x2=-43.5 z2=-43 move=0.5,0.3,23,2;0.62,0.29,20,2', ''),
    ('eiffel', 2.4, 'city=paris hour=18.5 x=-25 z=-46.5 move=0.6,0.38,88,15;0.76,0.38,80,15', 'move=0.6,0.57,112,14;0.76,0.57,102,14'),
    ('platform', 1.8, 'city=paris hour=17 x=-25 z=-46.5 cabin=1 move=0.7,0.32,31,7;0.84,0.32,29,11', 'move=0.7,0.52,38,8;0.84,0.52,35,12'),
    ('giza', 2.4, 'city=cairo hour=18 x=-60 z=6 move=0.72,0.36,76,6;0.56,0.36,69,6', ''),
    ('temple', 2.0, 'city=cairo hour=17.5 x=-66 z=14 x2=-64 z2=15 move=0.4,0.27,25,3;0.52,0.26,22,3', ''),
    ('slope', 2.4, 'city=gastein season=3 hour=8.5 x=-46 z=-40 move=0.5,0.36,76,12;0.62,0.36,69,12', ''),
    ('therme', 2.0, 'city=gastein hour=9.5 x=-46 z=21 move=0.5,0.31,33,2.5;0.64,0.3,29,2.5', ''),
    ('trevi', 2.0, 'city=rome hour=11 x=28.4 z=-20.6 move=0.1,0.3,20,3;0.26,0.28,17,3', ''),
    ('moulin', 2.2, 'city=paris hour=21 x=59.5 z=12 move=0.4,0.33,34,6;0.54,0.33,30,6', 'move=0.4,0.52,43,6;0.54,0.52,37,6'),
    ('night', 2.8, 'city=paris hour=22.1 x=-25 z=-46.5 move=0.62,0.38,92,17;0.78,0.38,86,17', 'move=0.62,0.57,117,15;0.78,0.57,109,15'),
]
SHAPES = {'wide': (1280, 720), 'tall': (720, 1280)}
QUICK = os.environ.get('QUICK')      # QUICK=1: two small pictures of each scene, to look for a good place

def record(job):
    name, secs, words, tall, shape = job
    w, h = SHAPES[shape]
    if QUICK: w, h, secs = w // 2, h // 2, 0.07
    folder = os.path.join(ROOM, f'{name}_{shape}')
    shutil.rmtree(folder, ignore_errors=True)
    os.makedirs(folder + '/home')
    words = dict(q.split('=') for q in words.split())
    if shape == 'tall':      # sees more above and below and less to the sides: from further away, and looking down a little more, so that no sky shows
        ends = [[float(v) for v in e.split(',')] for e in words['move'].split(';')]
        words |= {'wide': 40, 'move': ';'.join(f'{a},{round(t + 0.08, 3)},{round(d * 1.25, 2)},{y}' for a, t, d, y in ends)}
        words |= dict(q.split('=') for q in tall.split())
    subprocess.run(['xvfb-run', '-a', '-s', f'-screen 0 {w}x{h}x24', 'godot', '--audio-driver', 'Dummy', '--path', HOME, '--rendering-driver', 'opengl3',
        '--fixed-fps', '30', '--resolution', f'{w}x{h}', '--', f'shot={folder}/f.jpg', 'noplate=1', 'full=1', 'look=5', f'secs={secs}', *(f'{k}={v}' for k, v in words.items())],
        env={**os.environ, 'HOME': folder + '/home'}, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1800)
    n = len([f for f in os.listdir(folder) if f.endswith('.jpg')])
    print(name, shape, n, 'pictures', flush=True)
    assert n == round(secs * 30), name

def ffmpeg(*a): subprocess.run(['ffmpeg', '-y', '-v', 'error', *map(str, a)], check=True)

def cut(shape):
    w, h = SHAPES[shape]
    page = os.path.join(HOME, 'web', f'title_{shape}')
    parts = [x for name, *_ in SCENES for x in ('-framerate', 30, '-i', f'{ROOM}/{name}_{shape}/f_%04d.jpg')]
    join = ''.join(f'[{i}:v]' for i in range(len(SCENES))) + f'concat=n={len(SCENES)}:v=1,format=yuv420p[v]'
    # every cut starts with a whole picture, otherwise the first moments of a scene are mush
    ffmpeg(*parts, '-filter_complex', join, '-map', '[v]', '-c:v', 'libx264', '-preset', 'veryslow', '-crf', 33, '-profile:v', 'high', '-tune', 'animation',
        '-movflags', '+faststart', '-an', page + '.mp4')
    ffmpeg(*parts, '-filter_complex', join, '-map', '[v]', '-c:v', 'libvpx-vp9', '-crf', 47, '-b:v', 0, '-row-mt', 1, '-deadline', 'good', '-cpu-used', 1, '-g', 300, '-an', page + '.webm')
    ffmpeg('-i', f'{ROOM}/{SCENES[0][0]}_{shape}/f_0000.jpg', '-quality', 72, page + '.webp')
    if shape == 'wide': ffmpeg(*parts, '-filter_complex', join, '-map', '[v]', '-c:v', 'libtheora', '-q:v', 6, '-an', os.path.join(HOME, 'textures/title.ogv'))

if __name__ == '__main__':
    only = sys.argv[1:]
    if os.environ.get('NOW') != '0':
        jobs = [(*s, shape) for s in SCENES if not only or s[0] in only for shape in SHAPES]
        with ThreadPoolExecutor(max(1, (os.cpu_count() or 2) - 1)) as pool: list(pool.map(record, jobs))
    if not QUICK:
        for shape in SHAPES: cut(shape)
