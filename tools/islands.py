"""Islands between the lanes: where a junction has more road than its lanes need, a kerb, green and lights part the streets, and no paint.

     python tools/islands.py <city> ...       after tools/hatch.py (step 7 of tools/make_city.sh); then build_models.gd -- lines

   reads and writes  data/<city>_streets.json: the barred areas that are wide enough leave `hatch` and become
                     islands = [[x, z, x, z ...] ...] (their kerbs, for scripts/roads.gd) and island_halos (their lamps, as `halos` of the city)
   writes            tools/raw/<city>/islands.bin -> models/<city>/islands.res"""
import json, math, os, sys
import numpy as np
import shapely
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import pockets as P
from hatch import areas, bars, LINE

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RIM, ROUND, LEAST = 0.1, 0.3, 1.1      # the kerb stays so far inside the area; its corners; smaller ones are not worth a kerb
KERB, BED = 0.27, 0.33                 # heights
NIGHT = lambda g: -1.0 - g             # gives light by night only, as SHINE in tools/web/js/shanghai.js
RAINBOW = ['#ff3f8e', '#ff8a3a', '#ffd84a', '#3fe0a0', '#19c8ff', '#7a5bff']

class Kit(P.Kit):
    glow = 0.0
    def tri(self, a, b, c, col, sway=0.0):
        n = len(self.v); super().tri(a, b, c, col, sway)
        if self.glow: self.v[n:] = [(*q[:7], self.glow, q[8]) for q in self.v[n:]]
    def lit(self, g, fn): self.glow = NIGHT(g); fn(); self.glow = 0.0

def axis(p):
    """The line along the middle of an island, from one nose to the other, with the room to each side"""
    r = np.array(p.minimum_rotated_rectangle.exterior.coords)[:4]; a, b = r[1] - r[0], r[2] - r[1]; u = a if np.hypot(*a) > np.hypot(*b) else b; long_ = np.hypot(*u); u = u / long_; w = np.array([-u[1], u[0]]); c = r.mean(0); out = []
    for t in np.arange(-long_ / 2 + 0.1, long_ / 2, 0.2):
        s = p.intersection(LineString([c + u * t - w * 20, c + u * t + w * 20]))
        if s.is_empty: continue
        s = max(getattr(s, 'geoms', [s]), key=lambda q: q.length); out.append((*np.array(s.coords).mean(0), s.length / 2))
    return np.array(out), math.atan2(-u[1], u[0])

def arch(K, r, high, wide, cols):
    """A rainbow of light: bands one inside the other, each with a dark back"""
    n = 10
    for j, col in enumerate(cols):
        q = r - j * wide; at = lambda i, o, z: ((q - o) * math.cos(math.pi * i / n), high + (q - o) * math.sin(math.pi * i / n) * 1.1, z)
        for i in range(n):
            for z, back in ((0.05, False), (-0.05, True)):
                f = [at(i, 0, z), at(i + 1, 0, z), at(i + 1, wide * 0.8, z), at(i, wide * 0.8, z)]; f = f[::-1] if back else f
                K.lit(1.5, lambda: (K.tri(f[0], f[1], f[2], col), K.tri(f[0], f[2], f[3], col)))
    for e in (-1, 1): K.box(e * r - 0.09, 0, -0.08, e * r + 0.09, high + 0.04, 0.08, '#2b3140')

def lanterns(K, h=2.5):
    K.drum(0, 0, 0, 0.3, 0.13, 0.1, '#2b3140', 6); K.drum(0, 0, 0.3, h, 0.045, 0.04, '#2b3140', 6)
    K.bar((-0.55, h - 0.05, 0), (0.55, h - 0.05, 0), 0.035, '#2b3140'); K.drum(0, 0, h, h + 0.16, 0.1, 0.0, '#e0b04a', 6)
    for e in (-0.5, 0.5):
        K.bar((e, h - 0.05, 0), (e, h - 0.22, 0), 0.015, '#e0b04a', 3); K.lit(0.9, lambda: K.ball(e, h - 0.45, 0, 0.21, '#e8352e', 0.85, n=8, rows=3, rough=0, vary=0.02)); K.drum(e, 0, h - 0.29, h - 0.24, 0.1, 0.1, '#e0b04a', 6); K.drum(e, 0, h - 0.76, h - 0.62, 0.02, 0.05, '#e0b04a', 4)

def cloud(K):
    """An auspicious cloud in red lacquer on a stone foot, its edge drawn in light"""
    K.box(-0.7, 0, -0.22, 0.7, 0.24, 0.22, '#d7dade')
    for x, y, r in ((-0.42, 0.62, 0.34), (0.05, 0.9, 0.46), (0.5, 0.6, 0.3)):
        n = 12; ring = [(x + math.cos(i * 6.2832 / n) * r, y + math.sin(i * 6.2832 / n) * r) for i in range(n)]
        for z in (-0.09, 0.09): K.solid([[(a, b, z) for a, b in ring]], '#c8262b') if False else [K.tri(*(((x, y, z), (*ring[i], z), (*ring[(i + 1) % n], z)) if z > 0 else ((x, y, z), (*ring[(i + 1) % n], z), (*ring[i], z))), '#d0302f') for i in range(n)]
        for i in range(n): a, b = ring[i], ring[(i + 1) % n]; f = [(*a, -0.09), (*a, 0.09), (*b, 0.09), (*b, -0.09)]; K.lit(1.2, lambda: (K.tri(f[0], f[2], f[1], '#ffc04a'), K.tri(f[0], f[3], f[2], '#ffc04a')))

def nose(K, modern):
    """What drivers see first: a bollard with the arrow that says on which side to pass (sign 222)"""
    K.drum(0, 0, 0, 0.62, 0.09, 0.08, '#2b3140' if modern else '#e9e6dc', 8); K.drum(0, 0, 0.2, 0.32, 0.1, 0.1, '#ffc21a', 8, lid=False); (K.lit(1.2, lambda: K.drum(0, 0, 0.42, 0.52, 0.095, 0.095, '#ffc21a', 8, lid=False)) if modern else None)
    n = 12
    for z in (0.1, -0.1):
        s = 1 if z > 0 else -1; q = [(math.cos(i * 6.2832 / n) * 0.23, 0.86 + math.sin(i * 6.2832 / n) * 0.23, z * 0.3) for i in range(n)]
        for i in range(n): a, b = (q[i], q[(i + 1) % n]) if s > 0 else (q[(i + 1) % n], q[i]); K.tri((0, 0.86, z * 0.3), a, b, '#1f5fd8')
        z = z * 0.3 + 0.012 * s; d = lambda x, y: (x * s, 0.86 + y, z); f = lambda a, b, c: K.tri(a, b, c, '#ffffff') if s > 0 else K.tri(a, c, b, '#ffffff')
        f(d(0.13, -0.13), d(0.11, 0.05), d(-0.05, -0.11)); f(d(-0.12, 0.09), d(0.02, -0.05), d(0.05, -0.02)); f(d(-0.12, 0.09), d(0.05, -0.02), d(-0.09, 0.12))

STYLE = {      # the kerb, what lies on it, what grows there, what stands in the middle where there is room
    'shanghai': dict(kerb='#d9dde2', bed='#4d6b45', grow=['hedge', 'grass', 'flowers', 'hedge'], stand=['arch', 'lanterns', 'pine', 'arch', 'cloud', 'lanterns'], bloom=['#e8476a', '#ffb01f', '#ff7ab8'], light=True),
    'rome': dict(kerb='#ecdcbc', bed='#a98f68', grow=['lavender', 'shrub', 'flowers'], stand=['cypress', 'pot'], bloom=['#e8476a', '#ffffff', '#ffb01f']),
    'paris': dict(kerb='#e3dccc', bed='#6d9a48', grow=['hedge', 'flowers', 'flowers'], stand=['tree', 'pot'], bloom=['#e8476a', '#ffffff', '#b07ad8']),
    'cairo': dict(kerb='#f0dcb4', bed='#e2bf84', grow=['agave', 'dry', 'rock'], stand=['palm', 'pot'], bloom=['#e8476a', '#ffb01f']),
    'kyoto': dict(kerb='#dcd9cd', bed='#7f9a52', grow=['shrub', 'rock', 'grass'], stand=['pine', 'lantern'], bloom=['#e884c0', '#ffffff']),
    'berlin': dict(kerb='#c3beb2', bed='#7d8f4c', grow=['grass', 'shrub', 'flowers'], stand=['tree'], bloom=['#ffd84a', '#ffffff']),
    'gastein': dict(kerb='#cfccc0', bed='#78b04c', grow=['flowers', 'grass', 'rock'], stand=['fir', 'pot'], bloom=['#e8476a', '#ffffff', '#ffd84a'])}

def grow(K, what, S, L):
    R = K.R
    if what == 'hedge': h = 0.42 + R.uniform(0, 0.08); K.solid([[(-0.4, h, -0.2), (0.4, h, -0.2), (0.4, h, 0.2), (-0.4, h, 0.2)]] + [[(x0, 0, z0), (x1, 0, z1), (x1 * 0.94, h, z1 * 0.9), (x0 * 0.94, h, z0 * 0.9)] for x0, z0, x1, z1 in ((-0.43, -0.24, 0.43, -0.24), (0.43, -0.24, 0.43, 0.24), (0.43, 0.24, -0.43, 0.24), (-0.43, 0.24, -0.43, -0.24))], P.pick(R, S['leaf']), P.TWIG, 0.05)
    elif what in ('grass', 'dry', 'lavender'):
        c = {'grass': ['#7fae4c', '#95bf58', '#6b9c45'], 'dry': ['#c9b36a', '#b9a55c'], 'lavender': ['#8f74c9', '#a287d6', '#7a9a5a']}[what]
        for i in range(9): a, h, o = R.uniform(0, 6.28), R.uniform(0.3, 0.55), R.uniform(0, 0.28); x, z = math.cos(a * 3) * o, math.sin(a * 3) * o * 0.7; u, w = math.cos(a) * 0.05, math.sin(a) * 0.05; T = (x + R.uniform(-.14, .14), h, z + R.uniform(-.14, .14)); K.tri((x - u, 0, z - w), T, (x + u, 0, z + w), P.pick(R, c), P.TWIG); K.tri((x + u, 0, z + w), T, (x - u, 0, z - w), P.pick(R, c), P.TWIG)
    elif what == 'flowers': [K.ball(x, 0.13, z, 0.16, P.pick(R, S['leaf']), 0.8, P.TWIG, 5, 2) for x, z in ((-.25, .08), (.05, -.1), (.3, .1))]; [K.bloom(R.uniform(-.4, .4), R.uniform(.24, .36), R.uniform(-.2, .2), .085, P.pick(R, L['bloom'])) for _ in range(8)]
    elif what == 'agave': P.agave(K, S)
    elif what == 'rock': P.rock(K, S)
    else: P.shrub(K, S)

def stand(K, what, S, room, halos, at):
    x, z = at; name = {'pine': P.cloud_pine, 'cypress': P.cypress, 'tree': P.round_tree, 'fir': P.fir, 'palm': P.palm, 'lantern': P.lantern, 'pot': P.pot}
    if what == 'arch':
        arch(K, 1.15, 0.5, 0.13, RAINBOW); halos += [[x, 1.5, z, 1.0, 0.45, 0.85, 3.2]]
    elif what == 'lanterns': lanterns(K); halos += [[x, 2.35, z, 1.0, 0.35, 0.16, 3.0]]
    elif what == 'cloud': cloud(K); halos += [[x, 1.1, z, 1.0, 0.62, 0.25, 2.2]]
    else: name[what](K, S)

def main(city):
    file = f'{ROOT}/data/{city}_streets.json'; T = json.load(open(file, encoding='utf-8')); D = json.load(open(f'{ROOT}/data/{city}.json', encoding='utf-8')); L = STYLE[city]; S = dict({'pot': '#c46a3c'} | P.STYLE[city]); S.setdefault('leaf', P.GREEN); R = np.random.default_rng(7); K = Kit(R)
    h = T.get('hatch', []); old = [Polygon(p.exterior).buffer(-0.004, join_style='mitre').simplify(0.01) for p in areas(unary_union([Polygon([(h[i], h[i + 1]), (h[i + 2], h[i + 3]), (h[i + 4], h[i + 5])]).buffer(0.004) for i in range(0, len(h) - 5, 6)]))] + [Polygon(np.array(q).reshape(-1, 2)).buffer(RIM) for q in T.get('islands', [])]
    m = D['extras'].get('metro'); feet = []
    if m: pts = np.array(m['pts']).reshape(-1, 2); line = LineString([*pts, pts[0]])
    paint, made, halos, count, no = [], [], [], {}, 0
    for p in sorted(old, key=lambda q: -q.area):
        g = areas(p.buffer(-RIM - ROUND).buffer(ROUND, quad_segs=5)); g = max(g, key=lambda q: q.area) if g else None
        if g is None or g.area < LEAST: paint += [p] if p.area > 2.5 else []; continue
        g = shapely.geometry.polygon.orient(g.simplify(0.015)); made.append(g); inner = g.buffer(-0.17); K.put(0, 0, 0, 0)
        K.extrude(g, 0.05, KERB, L['kerb'], inner=False)
        if L.get('light'):      # a line of light runs round it under the edge
            q = list(g.buffer(0.012).exterior.coords)[::-1]
            for a, b in zip(q, q[1:]): c = '#19e3ff' if no % 2 == 0 else '#ff5fb8'; A, B, C, E = (a[0], .19, a[1]), (b[0], .19, b[1]), (b[0], .235, b[1]), (a[0], .235, a[1]); K.lit(1.5, lambda: (K.tri(A, B, C, c), K.tri(A, C, E, c), K.tri(A, C, B, c), K.tri(A, E, C, c)))
        if not inner.is_empty: K.extrude(inner, KERB - 0.02, BED, L['bed'])
        A, ry = axis(g); under = bool(m) and line.distance(g) < 1.4; at = lambda i: (A[i][0], A[i][1]); n = len(A); step = 0.2; d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(A[:, :2], axis=0).T))]); busy = []
        turn = lambda i: math.atan2(-(A[min(n - 1, i + 2)][1] - A[max(0, i - 2)][1]), A[min(n - 1, i + 2)][0] - A[max(0, i - 2)][0])
        for e, i in ((-1, 0), (1, n - 1)):      # the noses, where cars come straight at them
            i = next((j for j in (range(n) if e < 0 else range(n - 1, -1, -1)) if A[j][2] > 0.24 and min(d[j], d[-1] - d[j]) > 0.3), None)
            if i is not None and d[-1] > 2.4 and (e < 0 or d[-1] > 5): K.put(*at(i)[:1], KERB, at(i)[1], turn(i) + (math.pi / 2 if e > 0 else -math.pi / 2)); nose(K, L.get('light', False)); busy.append((d[i], 0.45)); count['sign'] = count.get('sign', 0) + 1
        s = 1.7 + (no % 3) * 0.5; k = no
        while s < d[-1] - 1.2:
            i = int(np.searchsorted(d, s)); i = min(i, n - 1); room = A[i][2]; what = L['stand'][k % len(L['stand'])]
            if what == 'arch' and (under or room < 0.3 or s < 2 or d[-1] - s < 2): what = 'lanterns'
            if what in ('pine', 'tree', 'fir', 'palm', 'cloud') and (room < 0.55 or under and what != 'cloud'): what = 'lanterns' if L.get('light') else 'pot'
            if what == 'cloud' and room < 0.5: what = 'lanterns'
            K.put(at(i)[0], BED, at(i)[1], turn(i), 0.72 if what in ('pine', 'tree', 'fir', 'palm', 'cypress') and room < 1 else 1.0); stand(K, what, S, room, halos, at(i)); count[what] = count.get(what, 0) + 1
            busy.append((s, {'arch': 1.45, 'cloud': 0.95, 'lanterns': 0.35}.get(what, 0.4))); k += 1; s += 3.6 if L.get('light') else 4.4
        s = 0.55; k = no
        while s < d[-1] - 0.4:
            i = min(int(np.searchsorted(d, s)), n - 1); room = A[i][2]
            if room > 0.36 and all(abs(s - q) > w + 0.35 for q, w in busy):
                rows = max(1, int((room - 0.2) / 0.36)); a = turn(i)
                for j in range(rows):
                    o = (j - (rows - 1) / 2) * 0.72; x, z = at(i)[0] + math.sin(a) * o, at(i)[1] + math.cos(a) * o
                    if not inner.buffer(-0.2).contains(Point(x, z)): continue
                    K.put(x, BED, z, a, 0.8 if room < 0.5 else 1.0); grow(K, L['grow'][(k + j) % len(L['grow'])], S, L)
            s += 0.88; k += 1
        no += 1
    tri = [round(v, 3) for p in paint for g in areas(unary_union([p.difference(p.buffer(-LINE, join_style='mitre')), bars(p)])) for t in shapely.constrained_delaunay_triangles(g).geoms for c in list(t.exterior.coords)[:3] for v in c]
    T['hatch'] = tri; T['islands'] = [[round(v, 3) for c in list(g.exterior.coords)[:-1] for v in c] for g in made]; T['island_halos'] = [[round(v, 3) for v in q] for q in halos]
    json.dump(T, open(file, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':')); raw = f'{ROOT}/tools/raw/{city}/'; os.makedirs(raw, exist_ok=True); v = np.array(K.v, np.float32).reshape(-1, 9)
    np.concatenate([[len(v)], v.ravel()]).astype(np.float32).tofile(raw + 'islands.bin'); print(city, len(made), 'islands,', len(paint), 'barred areas left,', len(v) // 3, 'triangles;', count)

if __name__ == '__main__': [main(c) for c in sys.argv[1:]]
