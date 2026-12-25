"""Opens every paved spot of a city that is free to those on foot: squares, courts, lanes, paths through gardens, not only the strips along the streets.

     cp tools/roam_ground.gd models/_r.gd; OUT=/tmp/rome.bin godot --headless --path . --script res://models/_r.gd -- rome; rm models/_r.gd*
     python3 tools/roam.py rome /tmp/rome.bin [map.png]        (needs numpy, scipy, Pillow)

Runs last, on the finished city (make_city.sh does it), and changes nothing of what is there. Writes data/<city>_roam.json: "cells" (runs of the walking
map: first cell, how many) and, as in tools/routes.gd, "ways" and "errands" that lead over the new ground; the game adds them to its own."""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import binary_dilation, binary_opening, distance_transform_edt, label
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra

city, dump = sys.argv[1:3]
D = json.load(open(f'data/{city}.json')); D.update(json.load(open(f'data/{city}_streets.json')))
g = D['grid']; W, H, S, X0, Z0 = int(g['W']), int(g['H']), g['S'], g['X0'], g['Z0']
rng = np.random.default_rng(7)

ok = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:W * H].copy()
def fill(runs, what):
    for i in range(0, len(runs), 2): ok[int(runs[i]):int(runs[i]) + int(runs[i + 1])] = what
fill(D['cells'], 0); fill(D['paved'], 1)
for q in D['stripes']: fill(q, 3)
ok = ok.reshape(H, W)

# ---------------------------------------------------------------- what is there
FINE = 2      # cells of half the size: walls are thin
T = np.fromfile(dump, np.float32).reshape(-1, 8); T = T[np.lexsort((T[:, 6], T[:, 7] == 4))]
floor = Image.new('L', (W * FINE, H * FINE)); way = Image.new('L', floor.size); draw = {True: ImageDraw.Draw(floor), False: ImageDraw.Draw(way)}
P = (T[:, :6].reshape(-1, 3, 2) - [X0, Z0]) / S * FINE
seen = (P.min(1) < [W * FINE, H * FINE]).all(1) & (P.max(1) > 0).all(1)
for p, k in zip(P[seen], T[seen, 7]): draw[k < 4].polygon([tuple(q) for q in p], fill=int(k), outline=int(k))
floor = np.asarray(floor)[FINE // 2::FINE, FINE // 2::FINE]; way = np.asarray(way).reshape(H, FINE, W, FINE).max((1, 3)) > 0

def disk(r): n = math.ceil(r / S); y, x = np.mgrid[-n:n + 1, -n:n + 1]; return x * x + y * y <= (r / S) ** 2
def cell(x, z): return int((z - Z0) / S), int((x - X0) / S)
def mask(): return Image.new('L', (W, H))
no = mask(); pen = ImageDraw.Draw(no)
def box(x, z, w, d, ry):
    c, s = math.cos(ry), math.sin(ry)
    pen.polygon([((x + a * c + b * s - X0) / S, (z - a * s + b * c - Z0) / S) for a, b in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))], fill=1)
for s in D['sites'].values():
    box(s['x'], s['z'], s['w'] + 1, s['d'] + 1, s['ry'])      # the grounds of a sight belong to its visitors ...
    line = [((x - X0) / S, (z - Z0) / S) for x, z in s['slots'] + [s['tail']]]      # ... and nobody walks through its line
    if len(line) > 1: pen.line(line, fill=1, width=round(1.5 / S))
for t in D['transit']: box(t['x'], t['z'], t['w'] + 1, t['d'] + 1, t['ry'])
if D.get('service'): box(D['service']['x'], D['service']['z'], 9, 9, D['service']['ry'])
for w in D['traffic']['paths']:            # nor does anybody stroll where the cars turn into a yard
    q = [((x - X0) / S, (z - Z0) / S) for x, z in w['pts']]
    if len(q) > 1 and not any(w.get('up') or []): pen.line(q, fill=1, width=round(2.6 / S), joint='curve')
no = np.asarray(no) > 0

free = (floor == 1) & ~binary_dilation(way, disk(0.3)) & ~binary_dilation(floor == 2, disk(0.5)) & ~no
free[:2] = free[-2:] = False; free[:, :2] = free[:, -2:] = False
new = binary_opening(free | (ok > 0), disk(0.4)) & free & (ok == 0)
parts, n = label(new | (ok > 0), np.ones((3, 3)))
known = np.bincount(parts.ravel(), (ok > 0).ravel(), n + 1); new &= known[parts] > 400      # only what hangs together with the pavements
spots, n = label(new, np.ones((3, 3))); size = np.bincount(spots.ravel(), minlength=n + 1); new &= size[spots] * S * S > 2.0
ok[new] = 2
edge = distance_transform_edt(ok > 0) * S; ok[new & (edge < 0.4)] = 1

# ---------------------------------------------------------------- ways over it
def graph(cheap, taste):
    cost = np.choose(ok, [0, 1.5, 1.0, 2.4]).astype(float); cost[new] *= cheap; cost *= taste
    no_ = np.arange(W * H).reshape(H, W); a, b, c = [], [], []
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        y, x = slice(0, H - dy), slice(max(0, -dx), W - max(0, dx)); y2, x2 = slice(dy, H), slice(max(0, dx), W - max(0, -dx))
        both = (ok[y, x] > 0) & (ok[y2, x2] > 0)
        if dy and dx: both &= (ok[y2, x] > 0) & (ok[y, x2] > 0)
        a.append(no_[y, x][both]); b.append(no_[y2, x2][both]); c.append(((cost[y, x] + cost[y2, x2]) / 2 * math.hypot(dx, dy))[both])
    a, b, c = map(np.concatenate, (a, b, c)); return csr_matrix((np.r_[c, c], (np.r_[a, b], np.r_[b, a])), (W * H, W * H))
def near(x, z):
    j, i = cell(x, z); y0, x0 = max(0, j - 24), max(0, i - 24); part = ok[y0:j + 25, x0:i + 25]; q = np.argwhere((part == 1) | (part == 2))
    if not len(q): return None
    k = q[np.argmin(np.hypot(q[:, 0] + y0 - j, q[:, 1] + x0 - i))]; return int((k[0] + y0) * W + k[1] + x0)
def mid(c): return X0 + (c % W + 0.5) * S, Z0 + (c // W + 0.5) * S
def straight(a, b, least):
    (x, z), (u, v) = mid(a), mid(b); m = max(1, math.ceil(math.hypot(u - x, v - z) / 0.1)); t = np.linspace(0, 1, m + 1)
    return (ok[((z + (v - z) * t - Z0) / S).astype(int), ((x + (u - x) * t - X0) / S).astype(int)] >= least).all()
def corners(c):
    out, i = [c[0]], 0
    while i < len(c) - 1:
        j, least = i + 1, 2
        for q in range(i + 1, min(len(c), i + 60)):
            least = min(least, ok.flat[c[q]], ok.flat[c[i]])
            if straight(c[i], c[q], least): j = q
            elif q - j > 8: break
        out.append(c[j]); i = j
    return out
def flat(first, c, last):
    pts = [first] + [mid(q) for q in corners(c)[1:-1]] + [last]; return [round(v, 2) for p in pts for v in p]
class Net:
    def __init__(self, cheap, taste): self.g = graph(cheap, taste); self.had = {}
    def path(self, a, b):
        if a not in self.had: self.had[a] = dijkstra(self.g, indices=a, return_predecessors=True)
        far, before = self.had[a]
        if not np.isfinite(far[b]): return None
        out = [b]
        while out[-1] != a: out.append(int(before[out[-1]]))
        return out[::-1]
def length(w): return sum(math.dist(w[i - 2:i], w[i:i + 2]) for i in range(2, len(w), 2))
def share(c): return new.flat[c].mean()

spots, n = label(new & (edge > 0.6), np.ones((3, 3))); at = {}
for k in range(1, n + 1):
    q = np.argwhere(spots == k)
    if len(q) * S * S < 5: continue
    for y, x in q[rng.choice(len(q), min(4, 1 + len(q) // 500), replace=False)]: at.setdefault(k, []).append(int(y * W + x))
places = [c for q in at.values() for c in q]
blocks = rng.choice([1.0, 1.5], (H // 36 + 1, W // 36 + 1))
nets = [Net(0.6, 1.0), Net(0.75, np.kron(blocks, np.ones((36, 36)))[:H, :W])]

ways = {}
for key, had in D['ways'].items():
    w = had[0]
    if not w: continue
    a, b = near(*w[:2]), near(*w[-2:])
    if a is None or b is None: continue
    for net in nets:
        c = net.path(a, b)
        if c and share(c) > 0.06:
            q = flat(w[:2], c, w[-2:])
            if length(q) < 1.3 * length(w) + 8 and q not in ways.get(key, []): ways.setdefault(key, []).append(q)
errands = []
ends = [near(*p) for p in D['doors']] + [near(*p) for k, q in D['starts'].items() if k.startswith('gate') for p in q[:1]]; ends = sorted({e for e in ends if e is not None})
for c in places:                       # every place lies on somebody's way
    net = nets[int(rng.integers(2))]; far = {e: math.dist(mid(c), mid(e)) for e in ends}; good = [e for e in ends if 14 < far[e] < 60]
    for _ in range(12):
        if len(good) < 2: break
        a, b = (int(q) for q in rng.choice(good, 2, replace=False)); u, v = net.path(c, a), net.path(c, b)
        if not u or not v or len(set(u) & set(v)) > 0.35 * min(len(u), len(v)): continue      # there and back the same way is no way through
        errands.append(flat(mid(a), u[::-1], mid(c)) + flat(mid(c), v, mid(b))[2:]); break

runs, q = [], np.flatnonzero(new.ravel())
for k in np.split(q, np.flatnonzero(np.diff(q) > 1) + 1):
    if len(k): runs += [int(k[0]), len(k)]
json.dump({'cells': runs, 'ways': ways, 'errands': errands}, open(f'data/{city}_roam.json', 'w'), separators=(',', ':'))
before = (ok > 0).sum() - new.sum()
print(f'{city}: {before * S * S:.0f} m2 to walk on before, {new.sum() * S * S:.0f} m2 more in {len(at)} places; {sum(map(len, ways.values()))} new ways for {len(ways)} of {len(D["ways"])}, {len(errands)} errands')
if len(sys.argv) > 3:
    pic = np.zeros((H, W, 3), np.uint8); pic[floor == 1] = (92, 84, 74); pic[floor == 2] = (50, 50, 58); pic[floor == 3] = (40, 70, 40); pic[way] = (20, 20, 20); pic[ok > 0] = (200, 160, 60); pic[ok == 3] = (255, 255, 255); pic[new] = (70, 210, 240)
    im = Image.fromarray(pic); pen = ImageDraw.Draw(im)
    for w in errands: pen.line([((w[i] - X0) / S, (w[i + 1] - Z0) / S) for i in range(0, len(w), 2)], fill=(255, 60, 90))
    im.save(sys.argv[3])
