"""Paints the big city around the playable centre: blurred roofs, streets, the river and parks, seen from above.
   python tools/outskirts.py [city ...]     reads data/<city>.json, writes textures/<city>_around.png and _lights.png
   In _around.png the alpha channel is the distance to the border of the centre: 128 = on it, 8 steps = one metre,
   brighter = outside. The shader (lowpoly.gdshaderinc) shows this picture for everything beyond the border.
   It also takes trees and lamps beyond the border out of data/<city>.json; tools/build_models.gd does that for the ground."""
import json, math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HALF, OUT, BIG = 400.0, 1024, 4096      # the picture covers 800 x 800 metres
K = BIG / (2 * HALF)
STYLE = {   # ground, street, roofs, walls, trees, water, share of parks, shape of the houses
    'rome': dict(ground='#dcc59b', street='#a39a94', roofs=['#d9562f', '#c94e2c', '#e06a3c', '#cf5a34', '#b9482b', '#dd7a4c'], walls='#ecd9b4', trees=['#5f9a3e', '#4f8a3a', '#78ad4a', '#3f7340'], grass='#93c553', park=0.09, flat=0.05),
    'paris': dict(ground='#d9d0bd', street='#a5a19f', roofs=['#6d7b95', '#5f6d88', '#7c89a0', '#66738c', '#8592a6'], walls='#efe5cf', trees=['#5f9a3e', '#74ab4c', '#4f8a3a', '#e79ab4'], grass='#8fc256', park=0.10, flat=0.03),
    'cairo': dict(ground='#e6c78c', street='#b5a287', roofs=['#e8cf9d', '#dcbc83', '#f0dcb0', '#d3ad74', '#e3c28d'], walls='#c99f66', trees=['#6f9c45', '#5d8a3c', '#86ad52'], grass='#b7bf66', park=0.05, flat=1.0),
    'kyoto': dict(ground='#cfc7b4', street='#9d9891', roofs=['#4d5a6d', '#445063', '#58667a', '#657286', '#6d5a4c'], walls='#e6dcc6', trees=['#5b9544', '#3f7d4a', '#f2a3bd', '#f7b9cc', '#dd6238'], grass='#86bb55', park=0.17, flat=0.0),
}
WATER, SHORE = '#38b8ea', '#d8cba6'
PLACES = {'rome': [(-140, 82, -56, 130), (105, -28, 129, 3)]}   # the airport and the station reach over the border

def rgb(h): return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def shade(c, k): return tuple(max(0, min(255, int(v * k))) for v in c)

def border(city, m, n=OUT // 4):
    """Distance to the border of the centre in metres, > 0 outside, for the middle of every pixel."""
    a = (np.arange(n) + 0.5) / n * 2 * HALF - HALF
    x, z = np.meshgrid(a, a)
    A, B, p = m['a'] + 7, m['b'] + 7, m.get('p', 2.8)
    t = np.linspace(0, 2 * math.pi, 361)[:-1]
    px = m['x'] + A * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / p); pz = m['z'] + B * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / p)
    d = np.full(x.shape, 1e9, np.float32)
    for i in range(len(t)):
        ax, az = px[i], pz[i]; bx, bz = px[(i + 1) % len(t)] - ax, pz[(i + 1) % len(t)] - az
        u = np.clip(((x - ax) * bx + (z - az) * bz) / (bx * bx + bz * bz + 1e-9), 0, 1)
        d = np.minimum(d, (x - ax - u * bx) ** 2 + (z - az - u * bz) ** 2)
    d = np.sqrt(d) * np.where((np.abs(x - m['x']) / A) ** p + (np.abs(z - m['z']) / B) ** p < 1, -1, 1)
    big = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((OUT, OUT), Image.BICUBIC))   # it changes evenly, so a coarse grid will do
    d = big(d); a = (np.arange(OUT) + 0.5) / OUT * 2 * HALF - HALF; x, z = np.meshgrid(a, a)
    for x0, z0, x1, z1 in PLACES.get(city, []):
        r = 9; qx = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 - 5 + r; qz = np.abs(z - (z0 + z1) / 2) - (z1 - z0) / 2 - 5 + r
        e = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r
        k = 16; h = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - h * h * k / 4   # flows into the round border
    return d

def paint(city):
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); S = STYLE[city]; R = random.Random(7); m = D['map']
    d = border(city, m)
    img = Image.new('RGB', (BIG, BIG), rgb(S['ground'])); g = ImageDraw.Draw(img)
    lit = Image.new('RGB', (BIG, BIG)); l = ImageDraw.Draw(lit)
    P = lambda x, z: ((x + HALF) * K, (z + HALF) * K)
    keep = np.zeros((OUT, OUT), bool)           # taken by water, roads and rails
    def mark(x, z, r):
        i, j, q = int((x + HALF) / 2 / HALF * OUT), int((z + HALF) / 2 / HALF * OUT), int(r / 2 / HALF * OUT) + 1
        if not (0 <= i < OUT and 0 <= j < OUT): return
        keep[max(0, j - q):j + q + 1, max(0, i - q):i + q + 1] = True
    def free(x, z):
        i, j = int((x + HALF) / 2 / HALF * OUT), int((z + HALF) / 2 / HALF * OUT)
        return 0 <= i < OUT and 0 <= j < OUT and not keep[j, i] and d[j, i] > -9
    def band(pts, w, c):
        g.line([P(*p) for p in pts], fill=c, width=int(w * K), joint='curve')
    # ---- the river, the roads out of town and the railway: known, so they carry on from the centre
    r = D['extras']['river']; river = [(r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']), z) for z in range(-410, 411, 4)]
    roads = []; seen = set()
    for q in D['traffic']['paths']:
        if not str(q.get('b')).startswith('far') or q['b'] in seen: continue
        seen.add(q['b']); pts = [tuple(p[:2]) for p in q['pts']]; (ax, az), (bx, bz) = pts[-6], pts[-1]; a = math.atan2(bz - az, bx - ax); x, z = pts[-1]; w = R.random() * 6
        for i in range(60): a += 0.045 * math.sin(i * 0.33 + w); x += 6 * math.cos(a); z += 6 * math.sin(a); pts.append((x, z))
        roads.append(pts)
    rail = [(t['x'], t['z']) for t in D['transit'] if t['kind'] == 'train']
    for pts, w in [(river, 10)] + [(q, 5) for q in roads]:
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            for i in range(4): mark(ax + (bx - ax) * i / 4, az + (bz - az) * i / 4, w)
    for x, z in rail:
        for i in range(0, 300, 2): mark(x + i, z, 8)
    # ---- quarters: a bent grid of blocks, houses around a yard in each of them
    bend = lambda x, z: (x + 13 * math.sin(z * 0.021 + 1) + 7 * math.sin(z * 0.053 + x * 0.02), z + 14 * math.sin(x * 0.019 + 2) + 6 * math.sin(x * 0.047 - z * 0.017))
    # cut again and again, never in the middle, until the pieces are the size of a block: no two quarters look alike
    blocks, cuts = [], []
    def cut(x0, z0, x1, z1, deep):
        w, h = x1 - x0, z1 - z0
        if max(w, h) < 46 and (w * h < 1500 or R.random() < 0.12): return blocks.append((x0, z0, x1, z1))
        k = 0.34 + R.random() * 0.32; wide = 6.2 if deep < 4 else 4.2 if deep < 7 else 2.8
        if w * (0.8 + R.random() * 0.4) > h: c = x0 + w * k; cuts.append(((c, z0), (c, z1), wide)); cut(x0, z0, c, z1, deep + 1); cut(c, z0, x1, z1, deep + 1)
        else: c = z0 + h * k; cuts.append(((x0, c), (x1, c), wide)); cut(x0, z0, x1, c, deep + 1); cut(x0, c, x1, z1, deep + 1)
    cut(-460, -460, 460, 460, 0)
    street = rgb(S['street']); trees = [rgb(c) for c in S['trees']]
    def tree(x, z, s):
        c = R.choice(trees); g.ellipse([*P(x - s + 0.6, z - s + 0.6), *P(x + s + 0.6, z + s + 0.6)], fill=shade(rgb(S['grass']), 0.6)); g.ellipse([*P(x - s, z - s), *P(x + s, z + s)], fill=c); g.ellipse([*P(x - s * 0.7, z - s * 0.8), *P(x + s * 0.3, z + s * 0.2)], fill=shade(c, 1.2))
    lanes = [([bend(a[0] + (b[0] - a[0]) * i / 40, a[1] + (b[1] - a[1]) * i / 40) for i in range(41)], w) for a, b, w in cuts]
    for q, w in lanes: band(q, w, street)
    for x0, z0, x1, z1 in blocks:
            U, V = x1 - x0, z1 - z0; nu = max(2, round((U - 6) / 8.5)); eu, ev = 3.6 / U, 3.6 / V
            at = lambda u, v: bend(x0 + u * U, z0 + v * V)
            if R.random() < S['park']:
                g.polygon([P(*at(u, v)) for u, v in [(.1, .1), (.5, .08), (.9, .1), (.9, .9), (.5, .92), (.1, .9)]], fill=rgb(S['grass']))
                for _ in range(22):
                    x, z = at(0.14 + R.random() * 0.72, 0.14 + R.random() * 0.72)
                    if free(x, z): tree(x, z, 1.2 + R.random() * 1.3)
                continue
            deep = min(0.3, 8.5 / V); nv = max(1, round((V - 6 - 2 * deep * V) / 8.5)); du, dv = (1 - 2 * eu) / nu, (1 - 2 * ev - 2 * deep) / nv; side = min(0.3, 8.5 / U)
            slots = [(eu + (q + 0.5) * du, v, du, deep, 0) for q in range(nu) for v in (ev + deep / 2, 1 - ev - deep / 2)]
            if dv * V > 3.5: slots += [(u, ev + deep + (q + 0.5) * dv, side, dv, 1) for q in range(nv) for u in (eu + side / 2, 1 - eu - side / 2)]
            if R.random() < 0.3 and min(U, V) > 30: slots.append((0.5, 0.5, 8 / U, 7 / V, 0))
            else:
                for _ in range(3):
                    x, z = at(0.35 + R.random() * 0.3, 0.42 + R.random() * 0.16)
                    if free(x, z): tree(x, z, 1.1 + R.random() * 0.8)
            for u, v, du, dv, turn in slots:
                x, z = at(u, v)
                if R.random() < 0.05 or not free(x, z): continue
                du *= 0.88 + R.random() * 0.12; dv *= 0.8 + R.random() * 0.25; h = 2.2 + R.random() * 3.4
                q = [at(u + a * du / 2, v + b * dv / 2) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                off = [(a + 0.55 * h, b + 0.12 * h) for a, b in q]
                hull = sorted(set(q + off)); lo, hi = [], []
                for s, o in ((hull, lo), (hull[::-1], hi)):
                    for p in s:
                        while len(o) > 1 and (o[-1][0] - o[-2][0]) * (p[1] - o[-2][1]) - (o[-1][1] - o[-2][1]) * (p[0] - o[-2][0]) <= 0: o.pop()
                        o.append(p)
                g.polygon([P(*p) for p in lo[:-1] + hi[:-1]], fill=shade(rgb(S['ground']), 0.55))
                c = rgb(R.choice(S['roofs'])); mid = lambda a, b: ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
                g.polygon([P(*p) for p in q], fill=shade(rgb(S['walls']), 0.95))
                q = [(a + (x - a) * 0.1, b + (z - b) * 0.1) for a, b in q]
                if R.random() < S['flat']:
                    g.polygon([P(*p) for p in q], fill=c); w = [(a + (x - a) * 0.3, b + (z - b) * 0.3) for a, b in q]; g.polygon([P(*p) for p in w], fill=shade(c, 0.88))
                elif turn: e, f = mid(q[0], q[1]), mid(q[3], q[2]); g.polygon([P(*p) for p in (q[0], e, f, q[3])], fill=shade(c, 1.1)); g.polygon([P(*p) for p in (e, q[1], q[2], f)], fill=shade(c, 0.74))
                else: e, f = mid(q[0], q[3]), mid(q[1], q[2]); g.polygon([P(*p) for p in (q[0], q[1], f, e)], fill=shade(c, 0.8)); g.polygon([P(*p) for p in (e, f, q[2], q[3])], fill=shade(c, 1.12))
                if R.random() < 0.3:      # a window or two still lit
                    a, b = x + (R.random() - 0.5) * 5, z + (R.random() - 0.5) * 5; s = 0.5 + R.random() * 0.5; l.ellipse([*P(a - s, b - s), *P(a + s, b + s)], fill=R.choice([(255, 176, 82), (255, 150, 60), (255, 205, 130)]))
    # ---- over the blocks: what is known, and street lamps along it
    band(river, 14.5, rgb(SHORE)); band(river, 11, rgb(WATER))
    for x, z in rail:
        band([(x, z), (x + 300, z)], 15, (150, 138, 122))
        for o in (-5, 0, 5): band([(x, z + o), (x + 300, z + o)], 1.1, (96, 88, 90))
    for pts in roads:
        band(pts, 6.4, shade(rgb(S['ground']), 1.05)); band(pts, 4.2, (141, 136, 144))
        gone = 0.0
        for (ax, az), (x, z) in zip(pts, pts[1:]):
            gone += math.dist((ax, az), (x, z))
            if gone < 13: continue
            gone = 0.0; l.ellipse([*P(x - 0.9, z - 0.9), *P(x + 0.9, z + 0.9)], fill=(255, 170, 80))
    for q, w in lanes:
        if w < 4: continue
        for i in range(0, 41, max(1, round(41 / (math.dist(q[0], q[-1]) / 16 + 1)))):
            x, z = q[i]
            if free(x, z): l.ellipse([*P(x - 0.7, z - 0.7), *P(x + 0.7, z + 0.7)], fill=(235, 140, 60))
    # ---- out of focus: a little at the border, more and more behind it
    def soft(pic, q): return np.asarray(pic.filter(ImageFilter.GaussianBlur(q * K)).resize((OUT, OUT), Image.BOX), np.float32)
    far = np.clip((d - 4) / 70, 0, 1)[..., None]; far = far * far * (3 - 2 * far)
    A = soft(img, 1.0) * (1 - far) + soft(img, 2.3) * far
    L = soft(lit, 0.8) * 2.2 * (1 - far) + soft(lit, 1.6) * 4.5 * far
    os.makedirs('textures', exist_ok=True)
    alpha = np.clip(128 + d * 8, 0, 255)[..., None]
    Image.fromarray(np.concatenate([A, alpha], 2).clip(0, 255).astype(np.uint8), 'RGBA').save(f'textures/{city}_around.png')
    Image.fromarray(L.clip(0, 255).astype(np.uint8)).save(f'textures/{city}_lights.png')
    # ---- nothing sharp may stand beyond the border
    def dist(x, z):
        i, j = int((x + HALF) / 2 / HALF * OUT), int((z + HALF) / 2 / HALF * OUT); return d[j, i] if 0 <= i < OUT and 0 <= j < OUT else 99
    for t in D['trees']: a = t['at']; t['at'] = [v for i in range(0, len(a), 16) if dist(a[i + 12], a[i + 14]) < -2.2 for v in a[i:i + 16]]
    D['halos'] = [h for h in D['halos'] if dist(h[0], h[2]) < 0]
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'trees', [len(t['at']) // 16 for t in D['trees']], 'halos', len(D['halos']))

for c in sys.argv[1:] or STYLE: paint(c)
