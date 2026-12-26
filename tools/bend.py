"""Leads the ways of the people round everything that stands on them: posts, pillars, the end of a railing. Runs last, when the whole city stands.

    OUT=/tmp/solid.bin godot --headless --path . --script res://tools/solid.gd -- shanghai
    python3 tools/bend.py shanghai /tmp/solid.bin        (needs numpy; --again: once more, from the ways as they were before the first time)

What stands on the walking map (data/<city>_walk.bin) without being known there is taken off it, so that nobody strolls or steps aside through it either.
Where there is no way round, it goes where least is in the way and is counted; tools/walk_through.py lists the places.
"""
import heapq, json, os, shutil, sys
import numpy as np
from solid_map import Solid

city, solid = sys.argv[1:3]
DATA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
PATH = os.path.join(DATA, city + '_streets.json')
KEPT = os.path.join(DATA, '..', 'tools', 'raw', city, 'before_bend')
for f in (PATH, os.path.join(DATA, city + '_walk.bin')):
    os.makedirs(KEPT, exist_ok=True); own = os.path.join(KEPT, os.path.basename(f))
    if '--again' in sys.argv: shutil.copy(own, f)
    else: shutil.copy(f, own)
raw_text = open(PATH).read()
data = json.loads(raw_text)
grid = json.load(open(os.path.join(DATA, city + '.json')))['grid']
S = Solid(solid, 0.2)
C = S.cell
g = {k: grid[k] for k in ('W', 'H', 'S', 'X0', 'Z0')}
raw = np.fromfile(os.path.join(DATA, city + '_walk.bin'), np.uint8)
N = g['W'] * g['H']
walk = raw[:N].reshape(g['H'], g['W'])

ix = (((np.arange(S.size[0]) + 0.5) * C + S.low[0] - g['X0']) / g['S']).astype(int)
iz = (((np.arange(S.size[1]) + 0.5) * C + S.low[1] - g['Z0']) / g['S']).astype(int)
inside = ((ix >= 0) & (ix < g['W']))[:, None] & ((iz >= 0) & (iz < g['H']))[None]
ground = inside & (walk[np.clip(iz, 0, g['H'] - 1)][:, np.clip(ix, 0, g['W'] - 1)].T > 0)

lanes = np.zeros_like(ground)      # where cars drive: nobody steps there to get round something
near = [(i, j) for i in range(-7, 8) for j in range(-7, 8) if (i * i + j * j) * C * C <= 1.35 ** 2]
for path in data['traffic']['paths']:
    if path.get('up'): continue
    line = np.array(path['pts'], float)[:, :2]
    for p, q in zip(line[:-1], line[1:]):
        for c in S.at(p + np.linspace(0, 1, int(np.linalg.norm(q - p) / C) + 2)[:, None] * (q - p)):
            for i, j in near:
                if 0 <= c[0] + i < S.size[0] and 0 <= c[1] + j < S.size[1]: lanes[c[0] + i, c[1] + j] = True

REACH, EXTRA = 30, 4.0      # cells the search may leave the place to each side; metres a way may get longer
known = {}


def spots(a, b):
    n = int(np.linalg.norm(b - a) / 0.08) + 1
    return a + np.linspace(0, 1, n + 1)[:, None] * (b - a)


def price(c, tube):
    """What a step onto this cell costs: 1 on free ground; close to something or off the walking map much more, so that it is only taken where there is no other way"""
    return 1.0 + 9.0 * S.wide[c] + 50.0 * S.full[c] + (0.0 if c in tube else 400.0 if lanes[c] else 0.0 if ground[c] else 40.0)


def detour(a, b, tube):
    """The cheapest way from cell a to cell b, as cells; None if it is much longer than the old one"""
    key = (a, b)
    if key in known: return known[key]
    low = np.minimum(a, b) - REACH; high = np.maximum(a, b) + REACH
    best, back, heap, done = {a: 0.0}, {}, [(0.0, a)], set()
    while heap:
        c = heapq.heappop(heap)[1]
        if c in done: continue
        done.add(c)
        if c == b: break
        for i in (-1, 0, 1):
            for j in (-1, 0, 1):
                q = (c[0] + i, c[1] + j)
                if q in done or not (low[0] <= q[0] <= high[0] and low[1] <= q[1] <= high[1]): continue
                e = best[c] + (1.41421 if i and j else 1.0) * price(q, tube)
                if e >= best.get(q, 1e9): continue
                best[q] = e; back[q] = c; heapq.heappush(heap, (e + np.hypot(q[0] - b[0], q[1] - b[1]), q))
    way = [b]; c = b
    while c in back: c = back[c]; way.append(c)
    long_ = sum(np.hypot(p[0] - q[0], p[1] - q[1]) for p, q in zip(way, way[1:])) * C
    known[key] = way[::-1] if long_ <= np.hypot(a[0] - b[0], a[1] - b[1]) * C + EXTRA else None
    return known[key]


def straight(way, tube):
    """Only the corners of it"""
    cost = np.cumsum([0.0] + [np.hypot(p[0] - q[0], p[1] - q[1]) * price(q, tube) for p, q in zip(way, way[1:])])
    def dear(i, j):
        q = S.at(spots(S.middle(way[i]), S.middle(way[j])))
        return sum(price(c, tube) for c in map(tuple, q)) * np.hypot(way[i][0] - way[j][0], way[i][1] - way[j][1]) / len(q)
    out, i = [S.middle(way[0])], 0
    while i < len(way) - 1:
        j = len(way) - 1
        while j > i + 1 and dear(i, j) > cost[j] - cost[i] + 2.0: j -= max(1, (j - i) // 6)
        out.append(S.middle(way[j])); i = j
    return out


left = set()


def bend(pts):
    """The same way round what stands on it, and how many places were mended"""
    line, leg = [], []
    for i in range(len(pts) - 1):
        p = spots(pts[i], pts[i + 1]); line.append(p if not i else p[1:]); leg += [i] * len(line[-1])
    line = np.concatenate(line); hit = S.hits(line)
    if not hit.any(): return pts, 0
    cells = S.at(line); tube = None; out, i, done, last, n = [pts[0]], 0, 0, 0, len(line)
    while i < n:
        if not hit[i]: i += 1; continue
        j = i
        while j < n and hit[max(0, j - 6):j + 6].any(): j += 1
        a, b = i - 1, j
        if a < 0 or b >= n: i = j + 1; continue      # it begins or ends there: a seat, a counter
        if tube is None: tube = {(c[0] + u, c[1] + v) for c in cells for u in (-2, -1, 0, 1, 2) for v in (-2, -1, 0, 1, 2)}
        a, b = max(last, a - 6), min(n - 1, b + 6)
        while hit[a] and a > last: a -= 1
        while hit[b] and b < n - 1: b += 1
        if hit[a] or hit[b]: i = j + 1; continue
        way = detour(tuple(cells[a]), tuple(cells[b]), tube)
        if way is None: left.add((round(line[i][0]), round(line[i][1]))); i = j + 1; continue
        out += [pts[k] for k in range(leg[last] + 1, leg[a] + 1)] + straight(way, tube)
        if any(S.wide[c] for c in way): left.add((round(line[i][0]), round(line[i][1])))
        done += 1; last = b; i = max(b, j) + 1
    out += [pts[k] for k in range(leg[last] + 1, len(pts))]
    keep = [out[0]]
    for p in out[1:]:
        if np.linalg.norm(p - keep[-1]) > 0.05: keep.append(p)
    return keep, done


def mend(flat):
    pts = [np.array(p, float) for p in np.array(flat, float).reshape(-1, 2)]
    if len(pts) < 2: return flat, 0
    out, done = bend(pts)
    return ([round(float(v), 2) for p in out for v in p] if done else flat), done


mended = 0
for key, list_ in data['ways'].items():
    for i, w in enumerate(list_): list_[i], n = mend(w); mended += n
for i, w in enumerate(data['errands']): data['errands'][i], n = mend(w); mended += n

# the walking map: a cell with something in its middle is no ground, unless a way that could not be bent needs it
mid = np.stack(np.meshgrid((np.arange(g['W']) + 0.5) * g['S'] + g['X0'], (np.arange(g['H']) + 0.5) * g['S'] + g['Z0'], indexing='ij'), -1).reshape(-1, 2)
taken = S.hits(mid, thin=True).reshape(g['W'], g['H']).T & (walk > 0)
share = taken.sum() / (walk > 0).sum(); print(f'{city}: {share:.1%} of the walking map has something on it' + ('   <- FAR TOO MUCH, is a model in the wrong place?' if share > 0.08 else ''))
walk[taken] = 0
raw[:N] = walk.ravel()
if '--dry' not in sys.argv:
    raw.tofile(os.path.join(DATA, city + '_walk.bin'))
    open(PATH, 'w').write(json.dumps(data, separators=(',', ':'), ensure_ascii=False) + ('\n' if raw_text.endswith('\n') else ''))
print('%s: %d bends round things that stand in the way, no way round at %d places, %d cells of the walking map taken' % (city, mended, len(left), taken.sum()))
if left: print('  ' + ' '.join('(%d,%d)' % p for p in sorted(left)[:20]))
