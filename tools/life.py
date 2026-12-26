"""Finds the places where people stop on their way through a city: chairs of the cafes, food carts, benches, spots for photos.

    SOLID=/tmp/solid.bin ROOF=/tmp/roof.bin python tools/life.py rome [map.png]      (needs numpy, scipy and Pillow; both files written by tools/solid.gd)

Runs after tools/crossings.py and tools/routes.gd and writes "life" into data/<city>_streets.json, for scripts/life.gd:
  seats    [kind, group, x, y, z, direction, x, z, x, z, ...]   kind 0 cafe, 1 bench, 2 photo, 5 to listen, 7 out of the rain; then the way there from the pavement
  calls    [[group, x, z, x, z, ...], ...]                      from the ways of others near a cafe to its table, for guests at noon
  carts    [[x, z, direction, [x, z, x, z, ...]], ...]          places in line, the first at the cart
  benches  [[x, z, direction], ...]                             to be built
  stages   [[x, z, direction], ...]                             musicians; those who listen have seats of kind 5
  stalls   [[x, z, direction, [x, z, x, z, ...]], ...]          market stalls and their lines
  flocks   [[x, z], ...]                                        where pigeons look for crumbs
  meet     {sight: [x, z, x, z, ...]}                           where groups wait for each other at the way out
Nothing stands in the way of anybody: benches lean on walls and spots for photos keep off the ways people walk.
"""
import json, sys, os, math
import numpy as np
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
from PIL import Image, ImageDraw

BENCH_FROM_WAY = 0.95     # metres between the middle of a bench and the nearest line people walk along
BENCHES = 34
APART = 7.0               # between two benches
# where the food carts of models/<city>/gelato.res stand, and which way they face (as the sight they stand at)
CARTS = {'rome': [(39.07, -23.17, .73), (34.27, -47.57, .1), (-6.47, -8.18, .12), (41.74, 29.27, 1.35), (74.28, 42.67, .5), (-47.36, -39.81, .55), (42.37, 59.58, .08), (-67.8, -15.51, .45)],
         'paris': [(-2.05, -24.2, .5), (-34.17, 26.45, .35), (-2.2, 43.57, .3), (-35.69, -22.9, 0.6)],
         'cairo': [(15.06, -16.2, .6), (53.54, -12.09, -.3), (-37.06, 36.22, .3), (12.03, 39.74, .35), (-27.3, -13.51, .45)],
         'kyoto': [(31.34, -23.79, .6), (-30.67, 28.56, .4), (-32.85, -24.01, .5), (52.36, -2.39, .5), (51.61, 40.24, .45)],
         'shanghai': [],
         'gastein': [(-40.11, 30.06, 1.2), (60.09, -2.91, .45), (61.6, -30.7, 0), (-40.68, -29.08, .1), (-63.8, -13.8, 1.57)]}
city = sys.argv[1]
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
D = json.load(open(f'{ROOT}/{city}.json')); T = json.load(open(f'{ROOT}/{city}_streets.json'))
PLAN = json.load(open(f'{ROOT}/../tools/raw/{city}/town.json'))      # as tools/export.js wrote it
g = D['grid']; W, H, S, X0, Z0 = g['W'], g['H'], g['S'], g['X0'], g['Z0']
raw = np.frombuffer(open(f'{ROOT}/{city}_walk.bin', 'rb').read(), np.uint8)
ok = raw[:W * H].copy()
def mark(runs, kind):
    for i in range(0, len(runs), 2): ok[int(runs[i]):int(runs[i]) + int(runs[i + 1])] = kind
mark(T['cells'], 0); mark(T['paved'], 1)
for s in T['stripes']: mark(s, 3)
ok = ok.reshape(H, W)
def cell(x, z): return int((x - X0) // S), int((z - Z0) // S)
def walk(x, z):
    i, j = cell(x, z)
    return 0 <= i < W and 0 <= j < H and ok[j, i] in (1, 2)
def clear(a, b):
    n = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1]) / .1))
    return all(walk(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) for k in range(n + 1))
def dense(p, step=.3):
    out = []
    for a, b in zip(p[:-1], p[1:]):
        n = max(1, int(np.hypot(*(b - a)) / step)); out += [a + (b - a) * k / n for k in range(n)]
    return out + [p[-1]]

# ---- what has to stay free ----
lines = []
for w in list(T['ways'].values()): lines += [np.array(q, float).reshape(-1, 2) for q in w]
lines += [np.array(q, float).reshape(-1, 2) for q in T['errands']]
lines = [q for q in lines if len(q)]
walked = np.array(sum((dense(p) for p in lines), []))
walked = np.unique(np.round(walked, 1), axis=0); ways = cKDTree(walked)
roads = cKDTree(np.array(sum((dense(np.array(q['pts'], float), .5) for q in D['traffic']['paths']), [])))
keep = []                       # other things that people stand at
for s in D['sites'].values():
    keep += [s['tail'], s['post'], s['head']] + [q[:2] for q in s['slots']]
    for st in s['stages']: keep += [st['exit']] if 'exit' in st else []
keep += [d[:2] for d in D['doors']]
for q in (T.get('bus') or D['bus'])['stops']: keep += [q['stand'], q['door']]
keep += [[c['x'], c['z']] for c in T['crossings']]
keep = cKDTree(np.array(keep, float))
# where cars cross the pavement, at the car park and at the city service: [plot, middle, half the width, front], in the frame of the plot (_on_drive() in scripts/parking.gd and scripts/services.gd)
drives = [(q, q['ramp']['ramp'], q['ramp']['half'] + 1.2, q['ramp']['d'] / 2) for q in D['transit'] if q['kind'] == 'parking'] + ([(D['service'], -2.2, 1.15, 3.0)] if D.get('service') else [])
def driven(x, z, more):          # nobody stands still there: the cars could not get out
    for q, mid, half, front in drives:
        a, b, c, s = x - q['x'], z - q['z'], math.cos(q['ry']), math.sin(q['ry']); u, v = a * c - b * s, a * s + b * c
        if abs(u - mid) < half + more and front - .4 - more < v < front + 3.5: return True
    return False
seats = []

# ---- chairs: three at each table, as tools/web/js/world.js puts them ----
def pavement(x, z, far=4.0):
    """the nearest pavement"""
    best = (1e9, None); i, j = cell(x, z); n = int(far / S)
    for b in range(max(0, j - n), min(H, j + n + 1)):
        for a in range(max(0, i - n), min(W, i + n + 1)):
            if ok[b, a] != 2 and not (ok[b, a] == 1): continue
            px, pz = X0 + (a + .5) * S, Z0 + (b + .5) * S
            d = math.hypot(px - x, pz - z) + (.25 if ok[b, a] == 1 else 0)
            if d < best[0]: best = (d, (px, pz))
    return best[1] if best[0] < far else None
cafes = 0
for i, h in enumerate(D['cafes']['halos']):
    x, z = h[0], h[2]; p = pavement(x, z)
    if not p: print('no way to cafe', i); continue
    cafes += 1
    a0 = math.atan2(p[0] - x, p[1] - z)
    for j in range(3):
        a = i + j * 2.1
        turn = (a - a0 + math.pi) % (2 * math.pi) - math.pi
        way = []                 # round the table, then onto the chair from the side
        end = turn - math.copysign(.62, turn); n = max(1, math.ceil(abs(end) / .6))
        for k in range(n + 1):
            b = a0 + end * k / n
            way += [x + math.sin(b) * 1.05, z + math.cos(b) * 1.05]
        way += [x + math.sin(a0 + end) * .7, z + math.cos(a0 + end) * .7]
        seats.append([0, i, x + math.sin(a) * .64, .39, z + math.cos(a) * .64, (a + math.pi) % (2 * math.pi), *p, *way])

# ---- from where guests come to a table: the ways of others within a few steps, never across a road ----
import heapq
CALL = 30.0; CALLS = 8
calls = []
for i, p in {c[1]: (c[6], c[7]) for c in seats if c[0] == 0}.items():
    start = cell(*p); far = {start: 0.0}; back = {}; heap = [(0.0, start)]; ends = []
    while heap:
        d, c = heapq.heappop(heap)
        if d > far[c]: continue
        x, z = X0 + (c[0] + .5) * S, Z0 + (c[1] + .5) * S
        if d > 1.5 and ways.query((x, z))[0] < .2 and all(math.hypot(x - q[0], z - q[1]) > 3.2 for q, _ in ends) and not any(math.hypot(x - q['x'], z - q['z']) < q['half'] + 1.2 for q in T['crossings']): ends.append(((x, z), c))
        if len(ends) >= CALLS: break
        for u, v in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            n = (c[0] + u, c[1] + v)
            if not (0 <= n[0] < W and 0 <= n[1] < H) or ok[n[1], n[0]] not in (1, 2): continue
            e = d + S * math.hypot(u, v) * (1 if ok[n[1], n[0]] == 2 else 1.5)
            if e < CALL and e < far.get(n, 1e9): far[n] = e; back[n] = c; heapq.heappush(heap, (e, n))
    for q, c in ends:
        pts = [q]
        while c != start: c = back[c]; pts.append((X0 + (c[0] + .5) * S, Z0 + (c[1] + .5) * S))
        pts[-1] = tuple(p); road = [pts[0]]; k = 0
        while k < len(pts) - 1:
            n = len(pts) - 1
            while n > k + 1 and not clear(pts[k], pts[n]): n -= 1
            road.append(pts[n]); k = n
        calls.append([i] + [v for q in road for v in q])
    print('cafe', i, 'called from', len(ends), 'places')

# ---- benches: beside the pavement, in the gaps between the houses, facing the street ----
R = .1; N = int(max(W, H) * S / R) + 40
im = Image.new('1', (N, N)); d = ImageDraw.Draw(im)
for q in (np.fromfile(os.environ['SOLID'], np.float32).reshape(-1, 3, 2) - [X0, Z0]) / R:
    if q.min() > -50 and q.max() < N + 50: d.polygon([tuple(p) for p in q], fill=1); d.line([tuple(p) for p in (*q, q[0])], fill=1)      # a wall is only a line from above
free = distance_transform_edt(~np.array(im)) * R           # metres to the next thing between knee and head
def room(x, z):
    i, j = int((x - X0) / R), int((z - Z0) / R)
    return free[j, i] if 0 <= i < N and 0 <= j < N else 0
off = distance_transform_edt(ok == 0) * S                  # metres to the next pavement
flat = distance_transform_edt(ok > 0) * S                  # and to where it ends
cand = []
for j in range(4, H - 4):
    for i in range(4, W - 4):
        if not .4 <= off[j, i] <= .7: continue
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
        gx = off[j, i - 2] - off[j, i + 2]; gz = off[j - 2, i] - off[j + 2, i]; n = math.hypot(gx, gz)
        if n < .7: continue
        gx /= n; gz /= n                                   # towards the pavement
        if any(room(x + gz * t - gx * b, z - gx * t - gz * b) < .18 for t in (-.55, -.28, 0, .28, .55) for b in (-.15, 0, .2)): continue
        if not all(walk(x + gz * t + gx * .75, z - gx * t + gz * .75) for t in (-.6, 0, .6)): continue
        if roads.query((x, z))[0] < 3.6 or keep.query((x, z))[0] < 2.6: continue
        if any(roads.query((x - gx * t, z - gz * t))[0] < 3.6 for t in (1, 2, 3)): continue      # no road behind it
        r = ways.query((x, z))[0]
        if r < BENCH_FROM_WAY or driven(x, z, .8): continue
        cand.append((x, z, math.atan2(gx, gz)))
rng = np.random.default_rng(3); rng.shuffle(cand)
benches = []
for x, z, a in cand:
    if len(benches) >= BENCHES or any(math.hypot(x - b[0], z - b[1]) < APART for b in benches): continue
    if any(math.hypot(x - c[2], z - c[4]) < 3.5 for c in seats): continue
    benches.append([x, z, a])
for i, (x, z, a) in enumerate(benches):
    for side in (-.28, .28):
        px, pz = x + math.cos(a) * side, z - math.sin(a) * side
        seats.append([1, i, px, .41, pz, a, px + math.sin(a) * .7, pz + math.cos(a) * .7])

# ---- photos: in front of a sight, off the ways ----
for n, s in enumerate(D['sites'].values()):
    c = np.array(s['lookAt'], float); found = []
    for j in range(2, H - 2, 2):
        for i in range(2, W - 2, 2):
            if ok[j, i] != 2: continue
            x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
            far = math.hypot(x - s['x'], z - s['z']); half = max(s['w'], s['d']) / 2
            if not half + 1 < far < half + 13: continue
            v = np.array([x - s['x'], z - s['z']]) / far
            if v @ np.array(s['dir']) < .25: continue            # from the front
            if ways.query((x, z))[0] < .85 or ways.query((x, z))[0] > 3 or keep.query((x, z))[0] < 1.6: continue
            if flat[j, i] < .4 or driven(x, z, .5): continue
            if any(math.hypot(x - c_['x'], z - c_['z']) < c_['half'] + 2 for c_ in T['crossings']): continue       # nobody stands in front of a crossing
            found.append((x, z))
    rng.shuffle(found); mine = []
    for x, z in found:
        if len(mine) >= 5 or any(math.hypot(x - a, z - b) < 1.2 for a, b in mine): continue
        mine.append((x, z)); seats.append([2, n, x, .12, z, math.atan2(c[0] - x, c[1] - z), x, z])
    print(list(D['sites'])[n], 'photos', len(mine))

# ---- food carts: the line stands in front, along the counter if there is no other room ----
carts = []
for x, z, a in PLAN['carts'] if PLAN.get('carts') else CARTS[city]:
    f = np.array([math.sin(a), math.cos(a)]); r = np.array([math.cos(a), -math.sin(a)]); m = np.array([x, z]); best = []
    for side in (1, -1):
        for front in (f * side,):
            first = m + front * .78
            if not walk(*first): continue
            for way in (front, r, -r, (front + r) / 1.414, (front - r) / 1.414):
                line = [first]
                while len(line) < 4 and walk(*(line[-1] + way * .56)) and ok[cell(*(line[-1] + way * .56))[::-1]] == 2: line.append(line[-1] + way * .56)
                loose = np.mean([min(1.2, ways.query(q)[0]) for q in line])
                best.append((len(line) + loose, line, side))
    if not best: print('no room at the cart', x, z); continue
    b = max(best, key=lambda q: q[0])
    carts.append([x, z, a if b[2] > 0 else a + math.pi, [float(v) for q in b[1] for v in q]])
# ---- where those who belong together wait for each other, at the way out of every sight ----
lines_ = [(c[3][k], c[3][k + 1]) for c in carts for k in range(0, len(c[3]), 2)]
meet = {}
for id, s in D['sites'].items():
    e = np.array(next(st['exit'] for st in s['stages'] if st.get('exit')), float); mine = []
    for off_way, far in ((.6, 9), (.4, 9), (.4, 14), (.2, 14)):        # off the ways of the others, if there is room
        found = []
        for j in range(H):
            z = Z0 + (j + .5) * S
            if abs(z - e[1]) > far: continue
            for i in range(W):
                x = X0 + (i + .5) * S; d = math.hypot(x - e[0], z - e[1])
                if ok[j, i] != 2 or d > far or ways.query((x, z))[0] < off_way or keep.query((x, z))[0] < 1.0 or flat[j, i] < .3 or driven(x, z, .5) or not clear(e, (x, z)): continue
                if any(math.hypot(x - c[2], z - c[4]) < .8 for c in seats) or any(math.hypot(x - a, z - b) < .7 for a, b in lines_): continue
                if any(math.hypot(x - c_['x'], z - c_['z']) < c_['half'] + 1.5 for c_ in T['crossings']): continue
                found.append((d, x, z))
        for _, x, z in sorted(found):
            if len(mine) < 14 and all(math.hypot(x - a, z - b) >= .57 for a, b in mine): mine.append((x, z))
        if len(mine) >= 10: break
    meet[id] = [v for q in mine for v in q]
    print(id, 'places to meet', len(mine))
# ---- small scenes ----
crossed = lambda x, z, more: any(math.hypot(x - q['x'], z - q['z']) < q['half'] + more for q in T['crossings']) or driven(x, z, more)
meets = [(m[k], m[k + 1]) for m in meet.values() for k in range(0, len(m), 2)]
def taken(x, z, r): return any(math.hypot(x - c[2], z - c[4]) < r for c in seats) or any(math.hypot(x - a, z - b) < r for a, b in lines_) or any(math.hypot(x - a, z - b) < r * .8 for a, b in meets)
def free_line(a, b, r=.2):       # nothing stands between the two
    n = max(1, int(math.hypot(b[0] - a[0], b[1] - a[1]) / .1))
    return all(room(a[0] + (b[0] - a[0]) * k / n, a[1] + (b[1] - a[1]) * k / n) >= r for k in range(n + 1))
open_ = []                       # free places beside the ways of others, on the pavement or a square: metres to the next way, x, z, towards it
for j in range(4, H - 4, 2):
    for i in range(4, W - 4, 2):
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
        if off[j, i] > 3 or room(x, z) < .5: continue
        w, k = ways.query((x, z)); q = walked[k]
        if .8 < w < 6 and roads.query((x, z))[0] > 3.2 and free_line((x, z), q): open_.append((w, x, z, math.atan2(q[0] - x, q[1] - z)))
busy = lambda x, z: len(ways.query_ball_point((x, z), 7))
open_.sort(key=lambda q: -busy(q[1], q[2]))
# musicians, and those who stop to listen in two half circles in front of them
# what stands at the stations and the car park is taller and wider than what the map of the pavement knows
big = []
for q in D['transit']:
    f = f'{ROOT}/../tools/raw/{city}/{q["id"]}_5.bin'
    if os.path.exists(f):
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]; v = v[(v[:, :, 1].min(1) < 2) & (v[:, :, 1].max(1) > .25)]; big += [v[:, a, [0, 2]] * (1 - t) + v[:, (a + 1) % 3][:, [0, 2]] * t for a in range(3) for t in (0, .25, .5, .75)]
f = f'{ROOT}/../tools/raw/{city}/service_3.bin'
if os.path.exists(f) and 'service' in D:         # the station of the city service, where it stands
    q = D['service']; c_, s_ = math.cos(q['ry']), math.sin(q['ry']); v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]; v = v[(v[:, :, 1].min(1) < 2) & (v[:, :, 1].max(1) > .25)]
    v = np.stack([q['x'] + v[:, :, 0] * c_ + v[:, :, 2] * s_, q['z'] - v[:, :, 0] * s_ + v[:, :, 2] * c_], 2); big += [v[:, a] * (1 - t) + v[:, (a + 1) % 3] * t for a in range(3) for t in (0, .25, .5, .75)]
big = cKDTree(np.concatenate(big)) if big else None
beside = lambda x, z, r: big is not None and big.query((x, z))[0] < r
stages = []
for w, x, z, a in open_:
    if beside(x, z, 1.8): continue
    if len(stages) >= 4 or any(math.hypot(x - q[0], z - q[1]) < 30 for q in stages) or not 1.6 < w < 5: continue
    if keep.query((x, z))[0] < 2.2 or taken(x, z, 1.6) or crossed(x, z, 2.5): continue
    best = []
    for turn in (0, .5, -.5, 1, -1):
        mine = []
        for r, n in ((1.4, 5), (2.0, 6)):
            for k in range(n):
                b = a + turn + (k - (n - 1) / 2) * .64 / r; u, v = x + math.sin(b) * r, z + math.cos(b) * r
                if room(u, v) < .3 or roads.query((u, v))[0] < 2.9 or ways.query((u, v))[0] < .3 or keep.query((u, v))[0] < 1.0 or taken(u, v, .62) or crossed(u, v, 1.2) or not free_line((x, z), (u, v)): continue
                q = pavement(u, v)
                if q and free_line(q, (u, v), .15): mine.append((u, v, *q))
        if len(mine) > len(best): best = mine; way_ = a + turn
    if len(best) < 6: continue
    stages.append([x, z, way_])
    for u, v, e, f in best: seats.append([5, len(stages) - 1, u, .12, v, math.atan2(x - u, z - v), e, f, u, v])
print('musicians', len(stages), 'places to listen', sum(q[0] == 5 for q in seats))
# market stalls: a table of 1.7 x 0.7 m with its back to a wall or a lawn, a line along its front
stalls = []
for j in range(4, H - 4):
    for i in range(4, W - 4):
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S; w, q = ways.query((x, z))
        if not 1.7 < w < 5 or room(x, z) < .5 or keep.query((x, z))[0] < 2.6 or crossed(x, z, 2.5) or roads.query((x, z))[0] < 3.6: continue
        if beside(x, z, 1.8) or any(math.hypot(x - q_[1], z - q_[2]) < 26 for q_ in stalls) or any(math.hypot(x - q_[0], z - q_[1]) < 5 for q_ in stages) or taken(x, z, 2.2): continue
        a = math.atan2(walked[q][0] - x, walked[q][1] - z); fx, fz = math.sin(a), math.cos(a)
        at = lambda r, f: (x + fz * r + fx * f, z - fx * r + fz * f)                  # so far to the right, so far to the front
        if any(room(*at(r, f)) < .2 for r in (-1, -.5, 0, .5, 1) for f in (-.85, -.4, 0, .5)): continue
        if any(roads.query(at(r, f))[0] < 2.6 for r in (-1, 1) for f in (-.85, .5)): continue
        for side in (1, -1):
            line = []
            for k in range(4):
                p = at(side * (-.54 + k * .6), .78)
                if not walk(*p) or ways.query(p)[0] < .3 or keep.query(p)[0] < 1 or taken(*p, .62) or crossed(*p, 1.2) or k and not clear(line[-1], p): break
                line.append(p)
            if len(line) >= 3: break
        if len(line) >= 3: stalls.append([busy(x, z), x, z, a, [float(v) for p in line for v in p]])
stalls = [q[1:] for q in sorted(stalls, key=lambda q: -q[0])[:5]]
print('market stalls', len(stalls))
# where people take shelter from the rain: under eaves, awnings and arches, beside the ways of the others
im = Image.new('1', (N, N)); d = ImageDraw.Draw(im)
for q in (np.fromfile(os.environ['ROOF'], np.float32).reshape(-1, 3, 2) - [X0, Z0]) / R:
    if q.min() > -50 and q.max() < N + 50: d.polygon([tuple(p) for p in q], fill=1); d.line([tuple(p) for p in (*q, q[0])], fill=1)      # a wall is only a line from above
roof = distance_transform_edt(np.array(im)) * R            # metres to where the roof ends
dry_ = []
for j in range(4, H - 4):
    for i in range(4, W - 4):
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
        a_, b_ = int((x - X0) / R), int((z - Z0) / R)
        if not (0 <= a_ < N and 0 <= b_ < N) or roof[b_, a_] < .04 or off[j, i] > 1.5 or room(x, z) < .3: continue
        w, k = ways.query((x, z))
        if not .5 < w < 5 or keep.query((x, z))[0] < 1 or taken(x, z, .55) or crossed(x, z, 1.4) or roads.query((x, z))[0] < 2.4: continue
        if any(math.hypot(x - q[0], z - q[1]) < 3 for q in stages + stalls): continue
        dry_.append((w, x, z, walked[k]))
porches = []; under = 0
for w, x, z, q in sorted(dry_, key=lambda q: q[0]):
    if any(s_[0] == 7 and math.hypot(x - s_[2], z - s_[4]) < .55 for s_ in seats): continue
    c = pavement(x, z)
    if not c or not free_line(c, (x, z), .15): continue
    n = next((k for k, p in enumerate(porches) if math.hypot(x - p[0], z - p[1]) < 2.6 and p[2] < 6), None)
    if n is None: n = len(porches); porches.append([x, z, 0])
    porches[n][2] += 1; under += 1
    seats.append([7, n, x, .12, z, math.atan2(q[0] - x, q[1] - z), *c, x, z])
print('places out of the rain', under, 'at', len(porches), 'spots')
# pigeons
flocks = []
for w, x, z, a in open_:
    if len(flocks) >= 14 or w < 1.5 or room(x, z) < 1.1 or keep.query((x, z))[0] < 2 or taken(x, z, 1.8) or crossed(x, z, 2): continue
    if any(math.hypot(x - q[0], z - q[1]) < 11 for q in flocks) or any(math.hypot(x - q[0], z - q[1]) < 5 for q in stages + stalls): continue
    flocks.append([x, z])
print('places for pigeons', len(flocks))
short = lambda v: round(v, 3) if isinstance(v, float) else v
deep = lambda q: [deep(v) if isinstance(v, (list, tuple)) else short(float(v)) if isinstance(v, (float, np.floating)) else int(v) for v in q]
T['life'] = {'seats': deep(seats), 'carts': deep(carts), 'benches': deep(benches), 'calls': deep(calls), 'meet': {k: deep(v) for k, v in meet.items()}, 'stages': deep(stages), 'stalls': deep(stalls), 'flocks': deep(flocks)}
json.dump(T, open(f'{ROOT}/{city}_streets.json', 'w'), separators=(',', ':'))
print(city, ': chairs', cafes * 3, 'benches', len(benches), 'of', len(cand), 'places; photos', sum(q[0] == 2 for q in seats), 'carts', len(carts), [len(c[3]) // 2 for c in carts])

if len(sys.argv) > 2:
    K = 3; im = Image.fromarray(np.array([[60, 60, 70], [190, 180, 160], [225, 215, 190], [255, 255, 255]], np.uint8)[ok]).resize((W * K, H * K), 0); d = ImageDraw.Draw(im)
    q = lambda x, z: ((x - X0) / S * K, (z - Z0) / S * K)
    for p in walked: a, b = q(*p); d.point((a, b), (90, 120, 220))
    for s in seats:
        a, b = q(s[2], s[4]); c = [(220, 60, 60), (30, 140, 60), (200, 40, 200), 0, 0, (0, 120, 220), 0, (90, 60, 160)][s[0]]; d.ellipse((a - 3, b - 3, a + 3, b + 3), c)
        e, f = q(s[2] + math.sin(s[5]) * .8, s[4] + math.cos(s[5]) * .8); d.line((a, b, e, f), c)
    for c in carts:
        for k in range(0, len(c[3]), 2): a, b = q(c[3][k], c[3][k + 1]); d.ellipse((a - 3, b - 3, a + 3, b + 3), (240, 150, 0))
        a, b = q(c[0], c[1]); d.rectangle((a - 5, b - 5, a + 5, b + 5), (240, 110, 0))
    for c, r in [(q, (0, 60, 200)) for q in stages] + [(q, (120, 60, 0)) for q in stalls] + [(q, (110, 110, 130)) for q in flocks]: a, b = q_ = q(c[0], c[1]); d.rectangle((a - 6, b - 6, a + 6, b + 6), r)
    im.save(sys.argv[2])
