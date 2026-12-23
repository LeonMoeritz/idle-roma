"""What stands inside a house, or houses inside each other. python tools/clash.py <city> <what clash.gd wrote, without .bin> [folder of tools/raw]
   Houses are known from tools/raw/<city>/static*.homes (exportTown in tools/export.js), so export and build the town first."""
import glob, sys
import numpy as np
city, src = sys.argv[1:3]; raw = (sys.argv[3] if len(sys.argv) > 3 else 'tools/raw') + '/' + city
C = 0.2                        # the size of a cell
def cells(tris):
    """the cells of 0.2 m that a surface goes through"""
    a, b, c = tris[:, 0], tris[:, 1], tris[:, 2]; n = np.ceil(np.maximum(np.linalg.norm(b - a, axis=1), np.linalg.norm(c - a, axis=1)) / (C * 0.6)).astype(int) + 1; out = []
    for k in np.unique(n):
        s = n == k; u, v = np.meshgrid(np.linspace(0, 1, k + 1), np.linspace(0, 1, k + 1)); w = u + v <= 1.0001; u, v = u[w], v[w]
        p = a[s][:, None] + (b[s] - a[s])[:, None] * u[None, :, None] + (c[s] - a[s])[:, None] * v[None, :, None]; out.append(np.unique(np.floor(p.reshape(-1, 3) / C).astype(int), axis=0))
    return np.unique(np.concatenate(out), axis=0) if out else np.zeros((0, 3), int)
D = np.fromfile(src + '.bin', np.float32).reshape(-1, 10); names = open(src + '.txt').read().split(); T = D[:, :9].reshape(-1, 3, 3); who = D[:, 9].astype(int)
homes = []; house_tris = set(); key = lambda t: tuple(sorted(map(tuple, np.round(t * 40).astype(int).tolist())))
for f in sorted(glob.glob(raw + '/static*.homes') + glob.glob(raw + '/plots.homes')):
    h = np.fromfile(f, np.float32).reshape(-1, 4)
    if not len(h): continue
    v = np.fromfile(f[:-6] + '.bin', np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]
    for a, b, x, z in h: homes.append((x, z, v[int(a):int(b)])); house_tris |= {key(t) for t in v[int(a):int(b)]}
present = {key(t) for t in T}; homes = [h for h in homes if sum(key(t) in present for t in h[2]) > len(h[2]) / 2]
is_house = np.array([key(t) in house_tris for t in T]); flat = T[:, :, 1].max(1) < 0.3; rest = ~is_house & ~flat
big = {}                       # cell -> house
for i, (x, z, v) in enumerate(homes):
    v = v[v[:, :, 1].max(1) > 0.3]
    for c in map(tuple, cells(v)): big.setdefault(c, set()).add(i)
bad = {}
pair = {}
for c, w in big.items():
    if len(w) > 1:
        if city in ('rome', 'paris'): continue      # rows of houses, wall to wall
        for a in w:
            for b in w:
                if a < b: pair[a, b] = pair.get((a, b), 0) + 1
lo = T.min(1); hi = T.max(1)
for i, (x, z, v) in enumerate(homes):
    a, b = v.reshape(-1, 3).min(0), v.reshape(-1, 3).max(0); s = np.where(rest & (lo < b).all(1) & (hi > a).all(1))[0]
    for w in np.unique(who[s]):
        q = s[who[s] == w]; hit = [c for c in map(tuple, cells(T[q])) if c in big and i in big[c]]
        if len(hit) > 2: m = np.mean(hit, 0) * C; bad.setdefault((names[w], round(m[0], 1), round(m[1], 1), round(m[2], 1)), (len(hit), round(float(x)), round(float(z))))
print(city, len(homes), 'houses;', len(bad), 'things in houses,', sum(n > 40 for n in pair.values()), 'pairs of houses in each other')
for k, v in sorted(bad.items(), key=lambda q: -q[1][0])[:25]: print('  ', k, 'cells', v[0], 'house', v[1:])
for (a, b), n in sorted(pair.items(), key=lambda q: -q[1])[:8]: print('   houses', [round(float(q)) for q in homes[a][:2]], [round(float(q)) for q in homes[b][:2]], 'cells', n)
# ---- the attractions, stations and the waterside: nothing else may stand in them (what only touches shares a few cells at most) ----
tall = np.where(~flat & (T[:, :, 1].max(1) > 0.4))[0]; label = np.array(names, dtype=object)
own = lambda n: n.split('_')[0]; proud = sorted({own(n) for n in names if n.endswith(('_5', '_3'))}); found = []
for p in proud:
    mine = np.array([n in (p + '_5', p + '_3') for n in names])[who]; m = np.where(mine & (T[:, :, 1].max(1) > 0.4))[0]
    if not len(m): continue
    a, b = T[m].reshape(-1, 3).min(0), T[m].reshape(-1, 3).max(0); mc = {c for c in map(tuple, cells(T[m])) if c[1] >= 2}
    s = tall[(~mine[tall]) & (lo[tall] < b).all(1) & (hi[tall] > a).all(1)]
    s = s[np.array([own(names[w]) != p for w in who[s]], bool)] if len(s) else s
    for w in np.unique(who[s]):
        hit = np.array([c for c in map(tuple, cells(T[s[who[s] == w]])) if c in mc])
        while len(hit) > 3:                                    # one model may hold many things: heap by heap
            near = np.abs(hit - hit[0]).max(1) < 25; q = hit[near]; hit = hit[~near]
            if len(q) > 3: found.append((len(q), p, names[w], *(round(float(v) * C, 1) for v in q.mean(0))))
print(city, 'attractions:', len(found), 'places where something stands in them')
for q in sorted(found, reverse=True)[:30]: print('  ', q[1], 'and', q[2], 'at', q[3:], 'cells', q[0])
# ---- seen from above: the outlines of what stands about, thing by thing; roofs, parasols and the room inside a waiting line count too ----
import json, os
import shapely
from shapely.geometry import MultiPoint, Point
from shapely.ops import unary_union
def outlines(t, wide):
    """what hangs together is one thing; wide = what is between its parts belongs to it"""
    p = shapely.make_valid(shapely.linestrings(np.concatenate([t[:, :, (0, 2)], t[:, :1, (0, 2)]], 1))); g = unary_union(shapely.buffer(p, 0.04 + wide, quad_segs=2)); return [q.buffer(-0.04 - wide) for q in getattr(g, 'geoms', [g])]
heads = [n for n in sorted(set(names)) if not n.startswith(('static', 'tree', 'plots')) and n != 'signals']; things = []
for n in heads:
    for w in np.where(label == n)[0]:
        t = T[(who == w) & ~flat & (T[:, :, 1].max(1) > 0.3)]
        if len(t): things += [(n, q) for q in outlines(t, 0.62 if '_line' in n or '_fast' in n else 0.0) if q.area > 0.01]
data = os.path.join(raw, '../../../data', city + '_streets.json'); L = (json.load(open(data)) if os.path.exists(data) else {}).get('life') or {}
for k, r in (('stages', 0.6), ('stalls', 1.0)): things += [(k, Point(q[0], q[1]).buffer(r)) for q in L.get(k, []) if isinstance(q, list)]
for q in L.get('seats', []): things += [('bench', Point(q['at'][0], q['at'][1]).buffer(0.5))] if isinstance(q, dict) and 'at' in q else []
tree = shapely.STRtree([q for _, q in things]); seen = []; NEAR = 0.25
small = lambda n: n in ('lights', 'lamps', 'alley', 'signals')
for i, (n, q) in enumerate(things):
    for j in tree.query(q.buffer(NEAR), 'intersects'):
        m, o = things[j]
        if j <= i or own(n) == own(m) and n != 'alley' and n != 'lights' or small(n) and small(m) and q.distance(o) > 0: continue
        a = q.intersection(o); c = (a if a.area else o).centroid; seen.append((round(a.area, 2), round(q.distance(o), 2), n, m, round(c.x, 1), round(c.y, 1)))
print(city, len(things), 'things,', len(seen), f'overlap or stand closer than {NEAR} m, seen from above (area, gap)')
for s in sorted(seen, reverse=True)[:70]: print('  ', *s)
