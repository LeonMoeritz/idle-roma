"""Plans the crossings of a city as they are laid out in real streets.

    python tools/crossings.py rome [map.png]      (needs numpy, scipy and, for the map, Pillow)

and after that tools/routes.gd with streets:rome, which works out every way people walk anew. Writes data/<city>_streets.json.
The rules, after the German guidelines for crossings (R-FGUe 2001) and town streets (RASt 06):
  - from pavement to pavement, at right angles to the street, behind the rounding of the corner, never on the narrow kerb of a bridge
  - one car's length off the junction or the roundabout where the street is long enough: who turns into the street waits there for
    people without blocking the junction, and who comes out of it looks for a gap while people walk behind them; else right at the corner
  - not two side by side across streets that meet at a sharp angle (beside)
  - not two behind each other in the same street (APART), but across opposite arms of a junction, none on a stretch too short for a car to wait on
  - at a junction across every arm where people would otherwise walk round more than ROUND, but only two where three streets
    meet; with fewer (47 instead of 61) all ways became twice as long, and everybody crowded at the few that were left
  - then wherever it shortens the ways between the sights, gates and stations by more than WORTH on average: people want to cross there.
    Without these few the ways in Paris were 240 instead of 135 metres long, and only half as many people got to see a sight
"""
import json, sys, os
import shapely
import numpy as np
from scipy.ndimage import label
from scipy.spatial import cKDTree
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra, connected_components

APART = 16.0     # metres between two crossings of the same street
ROUND = 20.0     # metres people may have to walk round
WORTH = 1.4      # metres a crossing has to save on an average way of the tourists
HALF = 1.0       # half the width of a crossing
STOP = 1.7       # from the stop line to the middle of the crossing
SHORT = 8.6      # no crossing on shorter streets
BACK = 4.3       # from the corner to the middle of a crossing with room for a car between it and the junction
TIP = 1.05       # metres between people and the middle of a car that turns

city = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
D = json.load(open(f'{ROOT}/{city}.json'))
g = D['grid']; W, H, S, X0, Z0 = g['W'], g['H'], g['S'], g['X0'], g['Z0']
raw = np.frombuffer(open(f'{ROOT}/{city}_walk.bin', 'rb').read(), np.uint8)
ok = raw[:W * H].reshape(H, W).copy()
zeb = raw[W * H:2 * W * H].reshape(H, W)
paths = D['traffic']['paths']; deg = D['traffic']['deg']
lanes = {(q['a'], q['b']): q for q in paths if 'node' not in q}
rings = {q['a'] for q in paths if 'node' not in q and q['ring']}
lights = {j['node']: j for j in D['signals']}

def P(q): return np.array(q['pts'], float)
def cum(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
def length(q): return cum(P(q))[-1]
def at(p, d):
    c = cum(p)
    if d <= 0 or d >= c[-1]:
        a, b = (p[0], p[1]) if d <= 0 else (p[-2], p[-1])
        t = (b - a) / np.hypot(*(b - a))
        return p[0] + t * d if d <= 0 else p[-1] + t * (d - c[-1])
    i = int(np.clip(np.searchsorted(c, d) - 1, 0, len(p) - 2))
    return p[i] + (p[i + 1] - p[i]) * (d - c[i]) / (c[i + 1] - c[i])
def nearest(p, m):
    c = cum(p); best = (1e9, 0)
    for i in range(len(p) - 1):
        u = p[i + 1] - p[i]; t = float(np.clip((m - p[i]) @ u / max(1e-9, u @ u), 0, 1))
        best = min(best, (float(np.hypot(*(m - p[i] - u * t))), c[i] + (c[i + 1] - c[i]) * t))
    return best[1]
def cell(x, z): return int((x - X0) // S), int((z - Z0) // S)

# ---- the pavement, without crossings and without the tips of corners that cars cut ----
near_zeb = zeb > 0
ok[near_zeb | (ok == 3)] = 0
tips = np.zeros_like(ok, bool)
for q in paths:
    if 'node' not in q: continue
    line = []
    for w in (paths[q['from']], q, paths[q['to']]):
        p = P(w)
        for i in range(1, len(p)):
            n = max(1, round(np.hypot(*(p[i] - p[i - 1])) / 0.2))
            line += [p[i - 1] + (p[i] - p[i - 1]) * k / n for k in range(n)]
    for i in range(6, len(line) - 6):
        m = (line[i - 6] + line[i + 6]) / 2
        if np.hypot(*(line[i] - m)) < 0.04: continue
        cx, cz = cell(*m)
        for y in range(cz - 6, cz + 7):
            for x in range(cx - 6, cx + 7):
                if 0 <= x < W and 0 <= y < H and ok[y, x] and np.hypot(X0 + (x + .5) * S - m[0], Z0 + (y + .5) * S - m[1]) <= TIP: tips[y, x] = True
ok[tips] = 0
walk = (ok == 1) | (ok == 2)
# Where a crossing lay across the corner of a pavement, as at the ends of the bridges, the corner itself is pavement now.
mids = np.array([p for q in paths for i in range(1, len(q['pts'])) for a, b in [(np.array(q['pts'][i - 1]), np.array(q['pts'][i]))]
                 for k in [max(1, round(np.hypot(*(b - a)) / .2))] for p in [a + (b - a) * j / k for j in range(k)]])
cars = cKDTree(mids)
paved = np.zeros_like(walk)
shapes = os.path.join(ROOT, '..', 'tools', 'raw', city, 'shapes.json'); shapes = json.load(open(shapes)) if os.path.exists(shapes) else {}
gx, gz = np.meshgrid(X0 + (np.arange(W) + .5) * S, Z0 + (np.arange(H) + .5) * S); stone, corners = (shapely.contains_xy(shapely.from_wkt(shapes.get(k, 'POLYGON EMPTY')), gx, gz) for k in ('stone', 'corners'))      # parapets and walls at the river; the pavement round the last pillars of a bridge
# where people stand in line for a sight: nobody walks through there
queues = cKDTree(np.array([a + (b - a) * k / 6 for q in D['sites'].values() for w in [np.array([q['head']] + [v[:2] for v in q['slots']] + [q['tail']], float)]
                           for a, b in zip(w[:-1], w[1:]) for k in range(7)]))
zz, xx = np.nonzero(corners & ~walk & ~stone); far_ = np.c_[X0 + (xx + .5) * S, Z0 + (zz + .5) * S]
if len(zz): m = (cars.query(far_)[0] >= .9) & (queues.query(far_)[0] > .4); paved[zz[m], xx[m]] = True; walk |= paved
part_, n_ = label(walk, np.ones((3, 3)))
trees = {}
for i in range(1, n_ + 1):
    zz, xx = np.nonzero(part_ == i)
    if len(zz) > 3: trees[i] = cKDTree(np.c_[X0 + (xx + .5) * S, Z0 + (zz + .5) * S])
for i in trees:
    for j in trees:
        if j <= i: continue
        d, k = trees[j].query(trees[i].data, distance_upper_bound=2.4)
        if not np.isfinite(d).any(): continue
        a = trees[i].data[d.argmin()]; b = trees[j].data[k[d.argmin()]]
        line = [a + (b - a) * t for t in np.linspace(0, 1, 30)]
        if cars.query(line)[0].min() < 1.0: continue
        for v in line:
            cx, cz = cell(*v)
            for y in range(cz - 1, cz + 2):
                for x in range(cx - 1, cx + 2):
                    if not walk[y, x] and not stone[y, x] and cars.query((X0 + (x + .5) * S, Z0 + (y + .5) * S))[0] >= .95 and queues.query((X0 + (x + .5) * S, Z0 + (y + .5) * S))[0] > .4: paved[y, x] = True
ok[paved] = 1; walk |= paved
def pave(v):
    x, z = cell(*v)
    return 0 <= x < W and 0 <= z < H and walk[z, x]

# ---- where a crossing could be ----
bays = os.path.join(ROOT, '..', 'tools', 'raw', city, 'bays.json'); bays = np.array([q[:2] for q in (json.load(open(bays)) if os.path.exists(bays) else [])] or [[1e6, 1e6]])      # none where cars park, nor so close that they hide who wants to cross
def kerbs(c, t, most=4.2):
    """How far it is to the pavement on either side of the middle c of a street with direction t; None where no crossing fits."""
    n = np.array([-t[1], t[0]]); out = []
    if np.hypot(*(bays - c).T).min() < 5.4: return None
    for side in (1, -1):
        far = []
        for o in (-1.2, -.8, -.4, 0, .4, .8, 1.2):
            d = 1.0
            while d < most and not pave(c + t * o + n * side * d): d += .05
            if d >= most: return None
            far.append(d)
            if abs(o) < 1 and not all(pave(c + t * o + n * side * (d + k)) for k in (.25, .5, .7)): return None
        if max(far) - min(far) > .55: return None
        out.append(max(far[1:-1]))
    return out

keep_off = {}       # lane -> places on it that have to stay free: bus stops, the ramps of the car park
for s in D['bus']['stops']:
    r = D['bus']['route']; k = (r[s['leg']], r[(s['leg'] + 1) % len(r)])
    keep_off.setdefault(k, []).append((s['d'], 3.7))
for d in D['transit']:
    if 'lane' in d: keep_off.setdefault((d['lane']['a'], d['lane']['b']), []).append(((d['in'] + d['out']) / 2, abs(d['in'] - d['out']) / 2 + 3.2))      # and all the ground its cars turn on

def place(q, o, s):
    """A crossing s metres before the end of lane q (o: the lane the other way, None in a one-way street)."""
    if 'up' in q and s > 7: return None      # up there nobody crosses (tools/web/js/decks.js)
    p = P(q); l = cum(p)[-1]; a = at(p, l - s)
    c = a if o is None else (a + at(P(o), nearest(P(o), a))) / 2
    t = at(p, l - s + .3) - at(p, l - s - .3); t /= np.hypot(*t)
    for lane in (q, o):
        if lane is None: continue
        d = nearest(P(lane), c)
        if any(abs(d - x) < r for x, r in keep_off.get((lane['a'], lane['b']), [])): return None
    k = kerbs(c, t, 4.7 if o is not None and np.hypot(*(a - c)) > 1.6 else 4.2)      # (two lanes each way)
    if not k: return None
    n = np.array([-t[1], t[0]])
    if any(0 <= (i := cell(*(c + t * o)))[0] < W and 0 <= i[1] < H and stone[i[1], i[0]] for o in (-1.4, -.7, 0, .7, 1.4)): return None      # not through the green strip
    if min(queues.query(c + n * side * (d + e) + t * o)[0] for side, d in ((1, k[0]), (-1, k[1])) for e in (0, .5, 1) for o in (-1.2, -.6, 0, .6, 1.2)) < .8: return None
    if any(abs(c[0] + n[0] * side * (d + .5) - r['line']['x']) < 3.6 and min(abs(c[1] - z) for z in r['line']['cross']) < 9 for r in D['transit'] if 'line' in r for side, d in ((1, k[0]), (-1, k[1]))): return None      # people would wait on the rails
    return {'at': c + n * (k[0] - k[1]) / 2, 'dir': n, 'along': t, 'half': (k[0] + k[1]) / 2 + .12}

used = {}
for w in [w for k in D['ways'] for w in D['ways'][k]] + D['errands']:
    seen = set()
    for i in range(2, len(w), 2):
        a, b = np.array(w[i - 2:i]), np.array(w[i:i + 2]); n = max(1, int(np.ceil(np.hypot(*(b - a)) / .2)))
        for k in range(n):
            x, z = cell(*(a + (b - a) * k / n))
            if 0 <= x < W and 0 <= z < H and zeb[z, x]: seen.add(int(zeb[z, x]) - 1)
    for z in seen: used[z] = used.get(z, 0) + 1

cands = []
# (where a street with one lane begins, its crossing is found by looking back along it)
for (a, b), q in [*lanes.items(), *(((b, a), {**q, 'a': b, 'b': a, 'pts': q['pts'][::-1], 'away': True}) for (a, b), q in lanes.items() if (b, a) not in lanes and not q['ring'])]:
    if q['ring'] or q['outer'] or deg.get(b, 0) < 3: continue
    o = lanes.get((b, a)); l = length(q)
    ring = b in rings
    olds = {int(z[0]) for t in paths if 'node' in t and t['node'] == b and paths[t['from']] is q for z in t['zebras'][:1]}
    want = sum(used.get(z, 0) for z in olds)
    tries = [(s, True) for s in np.arange(3.7, min(8.4, l - 5.6), .1)] if ring else \
        [(s, True) for s in np.arange(BACK, min(BACK + 2.6, l - 5.0), .1)] + [(s, False) for s in np.arange(1.0, min(3.6, l - 7.2), .1)]
    if l < SHORT: tries = []
    tries = [(*t, False) for t in tries] + [(s, s >= BACK - .6, True) for s in np.arange(3.7 if ring else 1.0, l - 1.2, .1)]      # the last ones only where a pavement cannot be reached otherwise
    for s, back, last in tries:
        c = place(q, o, float(s))
        if not c: continue
        c.update(out=-c['along'] * np.sign(c['along'] @ (P(q)[-1] - P(q)[-2])), node=b, arm=a, ring=ring, back=bool(back), last=last, want=want, link=tuple(sorted((a, b))), long=l)
        cands.append(c)
        break
# in front of a sight in the middle of a street, where its people come out
for (a, b), q in lanes.items():
    if deg.get(b, 0) != 2 or q['outer']: continue
    olds = {int(z[0]) for z in q['zebras']}
    if not olds or not (q['ring'] or a < b): continue
    best = None
    for s in np.arange(0, 7, .2):
        c = place(q, None if q['ring'] else lanes.get((b, a)), float(s))
        if c: best = c; break
    if best:
        best.update(node='', arm=a + '>' + b, ring=False, back=False, last=False, want=sum(used.get(z, 0) for z in olds) * (3 if q['ring'] else 1), link=(a, b), long=99)
        cands.append(best)

# ---- which of them are needed ----
ids = -np.ones(walk.shape, int); ids[walk] = np.arange(walk.sum())
rows, cols, cost = [], [], []
for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
    A = ids[:H - dy, max(0, -dx):W - max(0, dx)]; B = ids[dy:, max(0, dx):W + min(0, dx)]
    m = (A >= 0) & (B >= 0)
    if dx and dy:      # not round a corner without touching it, as in tools/routes.gd
        m &= (ids[dy:, max(0, -dx):W - max(0, dx)] >= 0) & (ids[:H - dy, max(0, dx):W + min(0, dx)] >= 0)
    rows.append(A[m]); cols.append(B[m]); cost.append(np.full(m.sum(), S * np.hypot(dx, dy)))
rows, cols, cost = map(np.concatenate, (rows, cols, cost)); N = int(walk.sum())
blocks = connected_components(coo_matrix((cost, (rows, cols)), (N, N)), False)[1]
size = np.bincount(blocks)
def foot(c, side):
    for d in np.arange(c['half'] - .3, c['half'] + .8, .05):
        x, z = cell(*(c['at'] + c['dir'] * side * d))
        if walk[z, x]: return ids[z, x]
chosen = []
for c in cands: c['ends'] = (foot(c, 1), foot(c, -1))
cands = [c for c in cands if None not in c['ends'] and min(size[blocks[e]] for e in c['ends']) * S * S > 6]
def beside(c, o):
    """Two streets that run into a junction side by side: stripes across both of them lie next to each other or even meet, so only one gets them"""
    return bool(c['node'] and c['node'] == o['node'] and c['out'] @ o['out'] > .64 and np.hypot(*(c['at'] - o['at'])) < 11)
def fits(c, apart=APART):
    for o in chosen:
        d = np.hypot(*(c['at'] - o['at']))
        same = c['node'] and c['node'] == o['node']
        if d < 5.2 or beside(c, o) or (d < apart and not same and abs(c['along'] @ o['along']) > .7) or (c['link'] == o['link'] and c['long'] < 60): return False
        if apart == APART and c['node'] and c['node'] == o['node'] and sum(x['node'] == c['node'] for x in chosen) >= (2 if deg[c['node']] < 4 else 4): return False
    return True
def graph():
    e = [c['ends'] for c in chosen]; l = [c['half'] * 2 for c in chosen]
    return coo_matrix((np.r_[cost, l], (np.r_[rows, [x[0] for x in e]].astype(int), np.r_[cols, [x[1] for x in e]].astype(int))), (N, N)).tocsr()
cands.sort(key=lambda c: -c['want'])
joined = {int(b): int(b) for b in np.unique(blocks)}
def root(b):
    while joined[b] != b: b = joined[b]
    return b
for apart, last in ((APART, False), (9.0, False), (5.2, False), (5.2, True)):            # first of all every block has to be reached
    for c in cands:
        if c['last'] != last: continue
        a, b = (root(int(blocks[e])) for e in c['ends'])
        if a != b and not any(c is x for x in chosen) and fits(c, apart): chosen.append(c); joined[a] = b
need = len(chosen)
for c in cands:                            # then short ways
    if c['last'] or any(c is x for x in chosen) or not fits(c): continue
    if dijkstra(graph(), False, c['ends'][0], limit=ROUND)[c['ends'][1]] > ROUND: chosen.append(c)
# and at last where people want to go: the ways of the tourists, those from sight to sight count three times
zz, xx = np.nonzero(walk); spots = cKDTree(np.c_[X0 + (xx + .5) * S, Z0 + (zz + .5) * S])
def spot(x, z): k = spots.query((x, z))[1]; return int(ids[zz[k], xx[k]])
trips = [(spot(*w[0][:2]), spot(*w[0][-2:]), 3.0 if k[0] == 'x' and '>t:' in k else 1.0) for k, w in D['ways'].items()]
starts = sorted({t[0] for t in trips} | {t[1] for t in trips}); row = {a: i for i, a in enumerate(starts)}
ta, tb, tw = np.array([row[t[0]] for t in trips]), np.array([row[t[1]] for t in trips]), np.array([t[2] for t in trips])
tw /= tw.sum()
def apart_enough(c): return not any((d := np.hypot(*(c['at'] - o['at']))) < 5.2 or d < 9 and abs(c['along'] @ o['along']) > .7 or beside(c, o) for o in chosen)
while True:
    far = dijkstra(graph(), False, starts); now = far[ta, [starts[k] for k in tb]]; best = (WORTH, None)
    for c in cands:
        if any(c is x for x in chosen) or not apart_enough(c): continue
        e, f = c['ends']; then = np.minimum(far[ta, e] + far[tb, f], far[ta, f] + far[tb, e]) + c['half'] * 2
        less = float(np.nansum(np.where(np.isfinite(now), np.maximum(0, now - then), 0) * tw))
        if less > best[0]: best = (less, c)
    if best[1] is None: break
    chosen.append(best[1]); print('  shorter ways:', best[1]['arm'], best[1]['node'], best[1]['at'].round(1), round(best[0], 1), 'm')
print(city, 'an average way:', round(float((now * tw)[np.isfinite(now)].sum())), 'm')
print(city, ':', D['traffic']['zebras'], 'crossings before,', len(chosen), 'now,', need, 'of them join the blocks,', len(cands), 'places looked at')
big = {root(int(b)) for b in np.unique(blocks) if size[b] * S * S > 25}
main = max(big, key=lambda r: sum(size[b] for b in np.unique(blocks) if root(int(b)) == r))
for r in big - {main}:
    m = np.isin(blocks, [b for b in np.unique(blocks) if root(int(b)) == r]); zz, xx = np.nonzero(walk); print('nobody can reach', round(m.sum() * S * S), 'm2 around', round(X0 + xx[m].mean() * S), round(Z0 + zz[m].mean() * S))

# ---- lanes, turns and lights to go with them ----
cut = {}         # (a, b), 'start' or 'end' -> metres taken off that lane; they become part of the turns
for i, c in enumerate(chosen):
    c['id'] = i
    if c['node'] and not c['back']:
        k = (c['arm'], c['node'])
        if k in lanes: q = lanes[k]; cut[k, 'end'] = length(q) - nearest(P(q), c['at']) + STOP
        if k[::-1] in lanes: cut[k[::-1], 'start'] = nearest(P(lanes[k[::-1]]), c['at']) + STOP
def part(p, a, b):
    c = cum(p); mid = [p[i] for i in range(len(p)) if a + .02 < c[i] < b - .02]
    return np.array([at(p, a + 1e-9)] + mid + [at(p, b - 1e-9)])
fresh = []
for q in paths:
    n = dict(q); p = P(q); n['zebras'] = []
    if 'node' in q:
        f, t = paths[q['from']], paths[q['to']]
        a = cut.get(((f['a'], f['b']), 'end'), 0); b = cut.get(((t['a'], t['b']), 'start'), 0)
        if a: p = np.vstack([part(P(f), length(f) - a, length(f))[:-1], p])
        if b: p = np.vstack([p, part(P(t), 0, b)[1:]])
        for c in chosen:
            if c['back'] or c['node'] != q['node']: continue
            if c['arm'] == f['a'] and a: n['zebras'].append([c['id'], round(STOP, 3)])
            if c['arm'] == t['b'] and b: n['zebras'].append([c['id'], round(float(cum(p)[-1] - STOP), 3)])
    else:
        k = (q['a'], q['b']); l = length(q)
        p = part(p, cut.get((k, 'start'), 0), l - cut.get((k, 'end'), 0))
        for c in chosen:
            if c['node'] and not c['back'] or set(c['link']) != set(k) or (q['ring'] and c['link'] != k): continue
            n['zebras'].append([c['id'], round(float(nearest(p, c['at'])), 3)])
    n['pts'] = [[round(float(x), 3), round(float(y), 3)] for x, y in p]
    fresh.append(n)
# How far a car has to be on a turn until its tail is out of the way of a clashing one: then that one may go.
fine = {i: np.array([at(np.array(q['pts']), d) for d in np.arange(0, length(q), .25)]) for i, q in enumerate(fresh) if 'node' in q}
for i, q in enumerate(fresh):
    if 'node' not in q: continue
    q['past'] = []
    for o in q['clash']:
        u = fresh[int(o)]; t = paths[u['to']]
        if u['to'] == q['to']: d = length(u) - cut.get(((t['a'], t['b']), 'start'), 0)      # the same street: once it has turned
        else:
            hit = np.flatnonzero(cKDTree(fine[i]).query(fine[int(o)])[0] < 1.4); d = (hit[-1] + 1) * .25 if len(hit) else 0
        q['past'].append(round(float(d), 2))
def free(v): return all(pave(v + np.array(o)) for o in ((0, 0), (S, 0), (-S, 0), (0, S), (0, -S)))
_walls = f'{ROOT}/../tools/raw/{city}/shapes.json'          # from tools/town_ground.py: a light is half a metre wide, so it keeps that far from a house if it can
_walls = shapely.from_wkt(json.load(open(_walls))['built']) if os.path.exists(_walls) else None
def clear_of_walls(v, r=.7): return _walls is None or _walls.distance(shapely.Point(*v)) > r
BACK, FAR = (.1, .4, .8, 1.3, -.2), (1.8, 2.3, 2.8); signals = json.loads(json.dumps(D['signals'])); homeless = []
by_arm = {(c['node'], c['arm']): c for c in chosen if c['node']}
for j in signals:
    for a in j['arms']:
        c = by_arm.get((j['node'], a['from'])); a['zebra'] = c['id'] if c else -1
        q = lanes.get((a['from'], j['node']))
        if a['post'] and not (c and q) and not clear_of_walls(a['post'][:2], .6):      # no crossing here: it stands where the exporter put it, unless a house is in the way
            near_ = sorted(((dx, dz) for dx in np.arange(-1.6, 1.61, .1) for dz in np.arange(-1.6, 1.61, .1)), key=lambda o: np.hypot(*o)); was = np.array(a['post'][:2])
            v = next((v for r in (.6, .35) for o in near_ if free(v := was + o) and clear_of_walls(v, r)), was); a['post'] = [round(float(v[0]), 3), round(float(v[1]), 3), a['post'][2]]
        if not c or not q: continue
        p = P(q); e = at(p, nearest(p, c['at']) - STOP); t = c['along'] if (c['along'] @ (p[-1] - p[-2])) > 0 else -c['along']
        right = np.array([-t[1], t[0]]); a['was'] = a['post']; a['post'] = None
        for back, r in [(b, r) for r, B in ((.7, BACK), (.5, BACK), (.7, FAR), (.35, BACK), (0, BACK + FAR)) for b in B]:
            for side in np.arange(1.2, 3.4, .1):
                v = e - t * back + right * side
                if free(v) and (not r or clear_of_walls(v, r)):
                    a['post'] = [round(float(v[0]), 3), round(float(v[1]), 3), round(float(np.arctan2(-t[0], -t[1])), 3)]; break
            if a['post']: break
        for over, r in [(o, r) for r in (.4, 0) for o in (.35, .6, .9, 1.2)]:      # the pole across the street, beside the crossing, not on it
            for back in (1.25, 1.5, -1.25):
                v = c['at'] - right * (c['half'] + over) - t * back
                if free(v) and (not r or clear_of_walls(v, r)): a['twin'] = [round(float(v[0]), 3), round(float(v[1]), 3)]; break
            if 'twin' in a: break
        if not a['post']: homeless.append((j['node'], a['from']))
print('no room for a light:', homeless, 'nor across the street:', [(j['node'], a['from']) for j in signals for a in j['arms'] if a['zebra'] >= 0 and 'twin' not in a])
stops = json.loads(json.dumps(D['bus']))
for s in stops['stops']:
    r = stops['route']; s['d'] = round(s['d'] - cut.get(((r[s['leg']], r[(s['leg'] + 1) % len(r)]), 'start'), 0), 3)
transit = json.loads(json.dumps(D['transit']))
for d in transit:
    if 'lane' in d:
        for k in ('in', 'out'): d[k] = round(d[k] - cut.get(((d['lane']['a'], d['lane']['b']), 'start'), 0), 3)

def runs(m):
    f = m.ravel(); i = np.flatnonzero(np.diff(np.r_[0, f.astype(np.int8), 0])); return [int(x) for a, b in zip(i[::2], i[1::2]) for x in (a, b - a)]
xs, zs = np.meshgrid(X0 + (np.arange(W) + .5) * S, Z0 + (np.arange(H) + .5) * S)
stripes = []
for c in chosen:
    u = (xs - c['at'][0]) * c['dir'][0] + (zs - c['at'][1]) * c['dir'][1]; v = (xs - c['at'][0]) * c['along'][0] + (zs - c['at'][1]) * c['along'][1]
    stripes.append(runs((np.abs(u) < c['half'] + .05) & (np.abs(v) < HALF) & ~walk))
def bars(c):
    """The white stripes, cut off where the carriageway ends: [how far across, from, to] along the street; and where the kerb is on both sides"""
    f = os.path.join(ROOT, '..', 'tools', 'raw', city, 'shapes.json')
    if not os.path.exists(f): return {}
    import shapely
    from shapely.geometry import LineString
    global tar_
    if 'tar_' not in globals(): tar_ = shapely.from_wkt(json.load(open(f))['tar'])
    p = lambda u, v: tuple(c['at'] + c['dir'] * u + c['along'] * v)
    def span(a, b, g): q = LineString([a, b]).intersection(g); return max((r for r in getattr(q, 'geoms', [q]) if r.length), key=lambda r: r.length, default=None)
    q = span(p(-9, 0), p(9, 0), tar_)
    if q is None: return {}
    e = sorted(float((np.array(w) - c['at']) @ c['dir']) for w in q.coords); inner = tar_.buffer(-0.1); n = max(2, int((e[1] - e[0] - 0.1) / 0.84)); out = []
    for k in range(n):
        u = (e[0] + e[1]) / 2 + (k - (n - 1) / 2) * 0.84; ends = []
        for o in (-0.22, 0.0, 0.22):
            w = span(p(u + o, -0.95), p(u + o, 0.95), inner)
            if w is None: break
            ends.append(sorted(float((np.array(x) - c['at']) @ c['along']) for x in w.coords))
        if len(ends) == 3 and (b := min(x[1] for x in ends)) - (a := max(x[0] for x in ends)) > 0.7: out.append([round(u, 2), round(a, 2), round(b, 2)])
    return {'bars': out, 'kerb': [round(e[0], 2), round(e[1], 2)]}
off = raw[:W * H].reshape(H, W).copy()
bare = [round(float(x), 2) for i in range(1, int(zeb.max()) + 1) if (zeb == i).any() for x in (X0 + (np.nonzero(zeb == i)[1].mean() + .5) * S, Z0 + (np.nonzero(zeb == i)[0].mean() + .5) * S)]
out = {'before': D['traffic']['zebras'], 'cells': runs(((off > 0) & ~walk) | (zeb > 0)), 'stripes': stripes, 'bare': bare, 'paved': runs(paved),
       'crossings': [{'x': round(float(c['at'][0]), 3), 'z': round(float(c['at'][1]), 3), 'dx': round(float(c['dir'][0]), 4), 'dz': round(float(c['dir'][1]), 4), 'half': round(float(c['half']), 2),
                      'node': c['node'], 'arm': c['arm'], 'lit': c['node'] in lights, **bars(c)} for c in chosen],
       'traffic': {'paths': fresh, 'deg': deg, 'zebras': len(chosen), 'counts': D['traffic']['counts']}, 'signals': signals, 'bus': stops, 'transit': transit}
json.dump(out, open(f'{ROOT}/{city}_streets.json', 'w'), separators=(',', ':'))

if len(sys.argv) > 2:
    from PIL import Image, ImageDraw
    K = 12; im = np.zeros((H * K // 4, W * K // 4, 3), np.uint8); im[:] = (105, 105, 118)
    big_ = lambda m: np.kron(m, np.ones((K // 4, K // 4), bool)); im[big_(walk)] = (232, 212, 168); im[big_(tips)] = (190, 160, 130); im[big_(paved)] = (240, 150, 90)
    I = Image.fromarray(im); d = ImageDraw.Draw(I); T = lambda v: ((v[0] - X0) * K, (v[1] - Z0) * K)
    for q in fresh:
        d.line([T(p) for p in q['pts']], fill=(70, 100, 210) if 'node' not in q else (170, 90, 190))
        if 'node' not in q and (q['a'], q['b']) and ((q['a'], q['b']), 'end') in cut: x, y = T(q['pts'][-1]); d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(230, 40, 40))
    for c in chosen:
        for o in np.arange(-c['half'] + .2, c['half'] - .1, .6):
            q = [c['at'] + c['dir'] * (o + e) + c['along'] * f for e, f in ((0, -1), (.32, -1), (.32, 1), (0, 1))]; d.polygon([T(v) for v in q], fill=(255, 255, 255))
        d.text(T(c['at']), str(c['id']), fill=(0, 120, 0), font_size=17)
    for n in deg:
        q = [p['pts'][0] for p in paths if 'node' in p and p['node'] == n]
        if q: d.text(T(np.mean(q, 0)), n, fill=(0, 0, 0), font_size=15, anchor='mm')
    for j in signals:
        for a in j['arms']:
            if a['post']: x, y = T(a['post']); d.rectangle([x - 3, y - 3, x + 3, y + 3], fill=(255, 150, 0))
    I.save(sys.argv[2])
