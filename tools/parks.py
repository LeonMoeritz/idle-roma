"""Where people walk through the park of a city, sit down in it, and how they get there; and the way to the door of its hotel.

    NEAR=/tmp/near.bin python tools/parks.py rome [map.png]      (needs numpy, scipy and Pillow; the file is written by tools/park_near.gd)
    python tools/parks.py where rome                             x, z and how far, for tools/park_near.gd

Runs after tools/life.py, whenever the streets, the park or the hotel have changed. Writes data/<city>_parks.json, for scripts/stroll.gd:
  mid      [x, z]                                       the middle of the pond
  loop     [x, y, z, ...]                               once round it; the first point comes after the last one
  round    can one walk all the way round? If not, they turn round at its ends
  gates    [{at: [x, z], way: [x, y, z, ...], n}, ...]  from the pavement to point n of the loop
  seats    [[bench, n, x, y, z, direction, x, y, z], ...]  nearest point of the loop, the seat, and where they stand in front of it
  ways     {"p:0>t:forum": [[x, z, ...]], ...}          p:<gate>, the other names as in tools/routes.gd
  hotel    {site, way: [x, y, z, ...]}                  from the way out of that sight to its door
"""
import json, sys, os, math
import numpy as np
from scipy.ndimage import distance_transform_edt, median_filter
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
FAR = 24
PI2 = math.pi * 2
# the shore of the ponds, the walk around them and the benches, as in tools/web/js/park.js and world.js (`plan.park`)
def rome_shore(a): q = 1 + .15 * math.sin(2 * a + .5) + .1 * math.sin(3 * a + 2.4) + .035 * math.sin(5 * a + 1); return .7 + math.cos(a) * 5 * q, .7 + math.sin(a) * 3.35 * q
def rome_edge(a): q = .97 + .04 * math.sin(a * 3 + .5) + .025 * math.sin(a * 5 + 1); return math.cos(a) * 11.4 * q, math.sin(a) * 9.1 * q
PARIS_LAWN = [7.7, 7.0, 6.7, 6.6, 6.8, 6.8, 7.0, 7.4, 8.0, 8.8, 9.2, 10.5, 11.2, 10.1, 10.7, 9.5, 8.3, 7.6, 7.2, 7.1, 7.2, 7.5, 8.1, 9.1, 10.3, 10.3, 9.9, 10.0, 10.4, 10.4, 10.1, 10.1, 9.5, 9.1, 8.6, 8.1]
def paris_shore(a): q = 1 + .12 * math.sin(2 * a + 2.3) + .09 * math.sin(3 * a + .4) + .035 * math.sin(5 * a + 2); return .1 + math.cos(a) * 4.5 * q, .1 + math.sin(a) * 3.9 * q
def paris_edge(a): u = (a / PI2 % 1) * 36; i = int(u); q = PARIS_LAWN[i % 36] * (1 - u + i) + PARIS_LAWN[(i + 1) % 36] * (u - i); return math.cos(a) * q, math.sin(a) * q
def spot(shore, edge):
    def at(a, t): (p, q), (r, s) = shore(a), edge(a + .3 * t * t * math.sin(a * 2 + 1.2)); return p + (r - p) * t, q + (s - q) * t
    return at
def own(shore, edge, benches): f = spot(shore, edge); return {'shore': shore, 'walk': lambda a: f(a, .24), 'benches': [(*f(a, t), math.atan2(shore(a)[0] - f(a, t)[0], shore(a)[1] - f(a, t)[1])) for a, t in benches]}
COMMON = {'shore': lambda a: (6.5 * math.cos(a), 4.5 * math.sin(a)), 'walk': lambda a: (8.3 * math.cos(a), 6.3 * math.sin(a)),
          'benches': [(math.cos(a) * 7.4, math.sin(a) * 5.4, math.atan2(-math.cos(a), -math.sin(a))) for a in (.9, 2.2, 3.9)]}
PARKS = {'rome': ((84, -55), own(rome_shore, rome_edge, ((1.04, .36), (1.85, .33), (5.2, .33)))), 'paris': ((-61.3, 14), own(paris_shore, paris_edge, ((.72, .48), (1.75, .38), (2.1, .36), (1.08, .48), (3.86, .36)))),
         'kyoto': ((6.5, -12.5), COMMON), 'cairo': ((62, 5), COMMON), 'berlin': ((-60, -4), COMMON)}
HOTELS = {'gastein': ('hirt', (-4.85, 1.62))}        # the sight, and the middle one of the glass doors in its own frame (buildHirt in tools/web/js/gastein.js)

city = sys.argv[-1] if sys.argv[1] == 'where' else sys.argv[1]
D = json.load(open(f'{ROOT}/{city}.json'))
site = D['sites'][HOTELS[city][0]] if city in HOTELS else None
if city not in PARKS and not site: sys.exit()
X, Z = PARKS[city][0] if city in PARKS else (site['x'], site['z'])
if sys.argv[1] == 'where': print(X, Z, FAR); sys.exit()

# ---- what stands there, in squares of ten centimetres ----
R = .1; N = int(2 * FAR / R)
tri = np.fromfile(os.environ['NEAR'], np.float32).reshape(-1, 3, 3)
def px(x, z): return (x - X + FAR) / R, (z - Z + FAR) / R
def at(x, z): i, j = px(x, z); return min(N - 1, max(0, int(j))), min(N - 1, max(0, int(i)))
flat = [[px(v[0], v[2]) for v in t] for t in tri]
low, high = tri[:, :, 1].min(1), tri[:, :, 1].max(1)
n = np.cross(tri[:, 1] - tri[:, 0], tri[:, 2] - tri[:, 0]); up = np.abs(n[:, 1]) / (np.linalg.norm(n, axis=1) + 1e-9)
im = Image.new('F', (N, N)); d = ImageDraw.Draw(im)
for i in np.argsort(high):
    if up[i] > .7 and high[i] < 1.1: d.polygon(flat[i], fill=float(tri[i, :, 1].mean()))
ground = median_filter(np.array(im), 13)               # without what is small and lies about
im = Image.new('1', (N, N)); d = ImageDraw.Draw(im)
for i, t in enumerate(tri):
    g = ground[at(t[:, 0].mean(), t[:, 2].mean())]
    if high[i] < g + .3 or low[i] > g + 1.0: continue       # (they walk under the crowns of trees)
    d.polygon(flat[i], fill=1); d.line([*flat[i], flat[i][0]], fill=1)
solid = np.array(im)

def pull(cells, room, least, most):
    """the cells of a way -> its corners, straight where there is room, no stretch longer than `most`"""
    def fine(a, b):
        k = max(1, int(max(abs(a[0] - b[0]), abs(a[1] - b[1])) * 1.5)); return all(room[round(a[0] + (b[0] - a[0]) * q / k), round(a[1] + (b[1] - a[1]) * q / k)] >= least for q in range(k + 1))
    out = [cells[0]]; i = 0
    while i < len(cells) - 1:
        j = i + 1
        for q in range(i + 1, min(len(cells), i + most)):
            if fine(cells[i], cells[q]): j = q
            elif q - j > 8: break
        out.append(cells[j]); i = j
    return out
class Net:
    """ways over a map of costs, 0 = nobody can go there"""
    def __init__(self, cost):
        self.shape = cost.shape; H, W = cost.shape; ids = np.arange(H * W).reshape(H, W); a, b, c = [], [], []
        def S(m, dj, di): return m[max(0, -dj):H - max(0, dj), max(0, -di):W - max(0, di)], m[max(0, dj):H + min(0, dj), max(0, di):W + min(0, di)]
        for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
            (p, q), (i, j) = S(cost, dj, di), S(ids, dj, di); ok = (p > 0) & (q > 0)
            if dj and di: ok &= (cost[:-1, 1:] > 0) & (cost[1:, :-1] > 0) if di > 0 else (cost[:-1, :-1] > 0) & (cost[1:, 1:] > 0)
            a.append(i[ok]); b.append(j[ok]); c.append(((p + q) / 2 * math.hypot(dj, di))[ok])
        self.g = coo_matrix((np.concatenate(c), (np.concatenate(a), np.concatenate(b))), (H * W, H * W)).tocsr()
    def go(self, a): self.far, self.back = dijkstra(self.g, directed=False, indices=a[0] * self.shape[1] + a[1], return_predecessors=True); self.far = self.far.reshape(self.shape); return self
    def to(self, b):
        k = b[0] * self.shape[1] + b[1]; out = []
        if not np.isfinite(self.far[b]): return []
        while k >= 0: out.append((k // self.shape[1], k % self.shape[1])); k = self.back[k]
        return out[::-1]
def metres(c): return X - FAR + (c[1] + .5) * R, Z - FAR + (c[0] + .5) * R
def tall(c, floor=0.0): return max(floor, float(ground[c]) + .02)
r3 = lambda v: round(float(v), 3)
def line(cells, floor=0.0):
    """with the height of the ground, and a corner at least every metre so that they follow it"""
    out = []
    for a, b in zip(cells[:-1], cells[1:]):
        k = max(1, math.ceil(math.hypot(a[0] - b[0], a[1] - b[1]) * R / 1.0))
        for q in range(k): c = (round(a[0] + (b[0] - a[0]) * q / k), round(a[1] + (b[1] - a[1]) * q / k)); out.append((metres(c)[0], tall(c, floor), metres(c)[1]))
    c = cells[-1]; return out + [(metres(c)[0], tall(c, floor), metres(c)[1])]
flatten = lambda q: [r3(v) for p in q for v in p]
out = {}

if city in PARKS:
    P = PARKS[city][1]; T = json.load(open(f'{ROOT}/{city}_streets.json'))
    g = D['grid']; W, H, S, X0, Z0 = g['W'], g['H'], g['S'], g['X0'], g['Z0']
    ok = np.frombuffer(open(f'{ROOT}/{city}_walk.bin', 'rb').read(), np.uint8)[:W * H].copy()
    def mark(runs, kind):
        for i in range(0, len(runs), 2): ok[int(runs[i]):int(runs[i]) + int(runs[i + 1])] = kind
    mark(T['cells'], 0); mark(T['paved'], 1)
    for s in T['stripes']: mark(s, 3)
    ok = ok.reshape(H, W)
    # ---- where there is room: not in the water, not on a road ----
    im = Image.new('1', (N, N)); d = ImageDraw.Draw(im); d.polygon([px(X + P['shore'](i / 90 * PI2)[0], Z + P['shore'](i / 90 * PI2)[1]) for i in range(90)], fill=1)
    pond = np.array(im); xs = X - FAR + (np.arange(N) + .5) * R; zs = Z - FAR + (np.arange(N) + .5) * R
    gi, gj = np.floor((xs - X0) / S).astype(int), np.floor((zs - Z0) / S).astype(int)
    inside = ((gi >= 0) & (gi < W))[None, :] & ((gj >= 0) & (gj < H))[:, None]; street = np.where(inside, ok[np.clip(gj, 0, H - 1)][:, np.clip(gi, 0, W - 1)], 0)
    roads = [np.array(q['pts'], float) for q in D['traffic']['paths']]; dots = np.concatenate([a + (b - a) * np.linspace(0, 1, max(2, int(np.hypot(*(b - a)) / .5)))[:, None] for q in roads for a, b in zip(q[:-1], q[1:])])
    drive = cKDTree(dots).query(np.stack(np.meshgrid(xs, zs), 2).reshape(-1, 2))[0].reshape(N, N)
    room = distance_transform_edt(~(solid | pond)) * R
    LEAST = .3
    free = (room >= LEAST) & ((drive > 2.6) | np.isin(street, (1, 2)))
    walk = np.array([P['walk'](i / 360 * PI2) for i in range(360)]) + [X, Z]
    off = cKDTree(walk).query(np.stack(np.meshgrid(xs, zs), 2).reshape(-1, 2))[0].reshape(N, N)           # metres to the gravel
    net = Net(np.where(free & (off < 3), 1 + 2 * np.clip(.7 - room, 0, 1) + np.clip(off, 0, 2), 0))
    # ---- once round the pond ----
    stops = []
    for i in range(0, 360, 36):
        j = np.argwhere(free & (np.hypot(xs[None, :] - walk[i][0], zs[:, None] - walk[i][1]) < 2.2))
        if len(j): stops.append(tuple(j[np.argmin([np.hypot(*(np.array(metres(c)) - walk[i])) - min(.6, room[tuple(c)]) for c in j])]))
    legs = [net.go(a).to(b) for a, b in zip(stops, stops[1:] + stops[:1])]; shut = [i for i, w in enumerate(legs) if not w]
    if shut:                                   # no way through somewhere: from there round to the other side, and back
        most = max(range(len(shut)), key=lambda i: (shut[(i + 1) % len(shut)] - shut[i] - 1) % len(legs)); k = shut[most] + 1; m = (shut[(most + 1) % len(shut)] - shut[most] - 1) % len(legs)
        legs = (legs + legs)[k:k + m]; print('not all the way round:', m, 'of 10 parts')
    cells = [c for w in legs for c in w[:-1]] + legs[-1][-1:]
    loop = line(pull(cells, room, LEAST, 16)); loop = loop if shut else loop[:-1]; L = np.array(loop); out['round'] = not shut
    # ---- gates: the nearest pavement in different directions ----
    seen = np.full((N, N), np.inf); first = {}
    open_net = Net(np.where(free, 1 + 2 * np.clip(.7 - room, 0, 1), 0)); knots = [at(q[0], q[2]) for q in loop]
    for k in range(0, len(knots), 3): first[k] = open_net.go(knots[k]).far.copy(); seen = np.minimum(seen, first[k])
    walked = cKDTree(np.array([(w[i], w[i + 1]) for v in T['ways'].values() for w in v for i in range(0, len(w), 2)]))
    good = [tuple(c) for c in np.argwhere((street == 2) & np.isfinite(seen) & (seen * R < 16))[::7]]
    good = [c for c in good if not any(math.hypot(metres(c)[0] - q['x'], metres(c)[1] - q['z']) < q['half'] + 1.5 for q in T['crossings']) and walked.query(metres(c))[0] < 9]
    gates = []
    for c in sorted(good, key=lambda c: seen[c]):
        a = math.atan2(metres(c)[1] - Z, metres(c)[0] - X)
        if len(gates) >= 3 or any(abs((a - b + math.pi) % PI2 - math.pi) < 1.1 for b, _ in gates): continue
        gates.append((a, c))
    ways = {}; cost = np.where(ok == 3, 2.4, np.where(ok == 1, 1.5, ok / 2.0)); town = Net(cost)
    def near(x, z):
        i, j = int((x - X0) // S), int((z - Z0) // S); best = (1e9, None)
        for b in range(max(0, j - 24), min(H, j + 25)):
            for a in range(max(0, i - 24), min(W, i + 25)):
                if ok[b, a] not in (1, 2): continue
                q = math.hypot(X0 + (a + .5) * S - x, Z0 + (b + .5) * S - z) + (.2 if ok[b, a] == 1 else 0)
                if q < best[0]: best = (q, (b, a))
        return best[1]
    def corners(cells):
        out = [cells[0]]; i = 0
        while i < len(cells) - 1:
            j = i + 1; least = 2
            for q in range(i + 1, min(len(cells), i + 60)):
                a, b = cells[i], cells[q]; least = min(least, ok[a], ok[b]); k = max(1, math.ceil(math.hypot(a[0] - b[0], a[1] - b[1]) * S / .1))
                if all(ok[int(a[0] + .5 + (b[0] - a[0]) * u / k), int(a[1] + .5 + (b[1] - a[1]) * u / k)] >= least for u in range(k + 1)): j = q
                elif q - j > 8: break
            out.append(cells[j]); i = j
        return [(round(X0 + (c[1] + .5) * S, 2), round(Z0 + (c[0] + .5) * S, 2)) for c in out]
    out['gates'] = []; none = []
    for n_, (a, c) in enumerate(gates):
        k = min(first, key=lambda k: first[k][c]); w = open_net.go(c).to(knots[k]); x, z = metres(c)
        out['gates'].append({'at': [r3(x), r3(z)], 'way': flatten(line(pull(w, room, LEAST, 60), 0.0)), 'n': k})
        town.go(near(x, z)); goals = {f't:{i}': s['tail'] for i, s in D['sites'].items()} | {f'x:{i}': s['stages'][1]['exit'] for i, s in D['sites'].items()} | {f'g:{i}': s[0] for i, s in D['starts'].items()}
        for name, p in goals.items():
            w = town.to(near(*p))
            if not w: none.append(f'p:{n_}>{name}'); continue
            q = corners(w); q[0] = (r3(x), r3(z)); q[-1] = (round(p[0], 2), round(p[1], 2)); ways[f'p:{n_}>{name}'] = [[v for e in q for v in e]]
    # ---- benches ----
    level = tri[up > .95]
    def top(x, z, floor):
        """the highest level face there that somebody can sit on"""
        a, b, c = (level[:, k][:, [0, 2]] for k in range(3)); u, v, w = b - a, c - a, np.array([x, z]) - a
        area = u[:, 0] * v[:, 1] - u[:, 1] * v[:, 0]; area[np.abs(area) < 1e-9] = np.inf
        p, q = (w[:, 0] * v[:, 1] - w[:, 1] * v[:, 0]) / area, (u[:, 0] * w[:, 1] - u[:, 1] * w[:, 0]) / area
        y = level[:, 0, 1][(p >= 0) & (q >= 0) & (p + q <= 1) & np.isfinite(area)]
        return max(y[(y > floor + .15) & (y < floor + .7)], default=floor + .42)
    seats = []
    for i, (x, z, a) in enumerate(P['benches']):
        x += X; z += Z; f = (math.sin(a), math.cos(a))
        for side in (-.28, .28):
            sx, sz = x + f[1] * side, z - f[0] * side; dx, dz = sx + f[0] * .55, sz + f[1] * .55
            seats.append([i, int(np.argmin(np.hypot(L[:, 0] - dx, L[:, 2] - dz))), r3(sx), r3(top(sx, sz, tall(at(dx, dz))) + .03), r3(sz), r3(a), r3(dx), r3(tall(at(dx, dz))), r3(dz)])
    out |= {'mid': [r3(X + np.mean([P['shore'](i / 9 * PI2)[0] for i in range(9)])), r3(Z + np.mean([P['shore'](i / 9 * PI2)[1] for i in range(9)]))], 'loop': flatten(loop), 'seats': seats, 'ways': ways}
    print(city, 'loop', len(loop), 'points,', round(float(np.hypot(*np.diff(np.vstack([L, L[:1]])[:, [0, 2]], axis=0).T).sum()), 1), 'm, up to', round(L[:, 1].max(), 2), 'high; gates', [(q['at'], len(q['way']) // 3) for q in out['gates']], 'seats', len(seats), 'ways', len(ways), 'no way', none, 'narrowest', round(float(min(room[k] for k in knots)), 2))
if site:
    c, s = math.cos(site['ry']), math.sin(site['ry']); (lx, lz) = HOTELS[city][1]; door = (site['x'] + c * lx + s * lz, site['z'] - s * lx + c * lz)
    e = site['stages'][1]['exit']; room = distance_transform_edt(~solid) * R; a, b = at(*e), at(site['x'] + c * lx + s * (lz + .45), site['z'] - s * lx + c * (lz + .45))
    free = room >= .2; free[b] = True; w = Net(np.where(free, 1 + 3 * np.clip(.6 - room, 0, 1), 0)).go(a).to(b); assert w, 'no way to the door of the hotel'
    way = line(pull(w, room, .2, 60), .11); way[0] = (e[0], .11, e[1]); way.append((door[0], way[-1][1], door[1])); out['hotel'] = {'site': site['id'], 'way': flatten(way)}
    print(city, 'hotel', out['hotel'])
json.dump(out, open(f'{ROOT}/{city}_parks.json', 'w'), separators=(',', ':'))
if len(sys.argv) > 2:
    im = Image.fromarray(np.clip(90 + ground * 200, 0, 255).astype(np.uint8)).convert('RGB').resize((N * 2, N * 2)); d = ImageDraw.Draw(im); f = lambda x, z: tuple(2 * v for v in px(x, z))
    im.paste((40, 40, 40), mask=Image.fromarray((solid * 255).astype(np.uint8)).resize((N * 2, N * 2)))
    if 'loop' in out:
        d.line([f(q[0], q[2]) for q in loop + loop[:out['round']]], fill=(255, 210, 0), width=3)
        for q in out['gates']: d.line([f(*q['way'][i:i + 3:2]) for i in range(0, len(q['way']), 3)], fill=(255, 0, 0), width=3)
        for q in seats: x, z = f(q[2], q[4]); d.ellipse((x - 4, z - 4, x + 4, z + 4), fill=(0, 200, 255)); d.line([(x, z), f(q[6], q[8])], fill=(0, 200, 255))
        for w in ways.values(): d.line([f(w[0][i], w[0][i + 1]) for i in range(0, len(w[0]), 2)], fill=(0, 90, 255))
    if site: q = out['hotel']['way']; d.line([f(*q[i:i + 3:2]) for i in range(0, len(q), 3)], fill=(255, 0, 0), width=3)
    im.save(sys.argv[2])
