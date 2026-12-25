"""Plants the trees along the streets of a city.

    python tools/alley.py paris      (needs numpy, scipy)

after tools/crossings.py and before tools/routes.gd with streets:paris: crossings, lights, signs, desks and lines come first, trees stand
where room is left, and people walk round them. tools/export.js writes the places to choose from (`alley` in tools/raw/<city>/town.json)
and the tree itself (alley.bin). They end up as `alley` in "trees" of data/<city>.json, drawn as one mesh many times over, and as holes in
the ground people walk on ("cells" in data/<city>_streets.json). Run tools/crossings.py again before running this a second time.
"""
import json, math, os, sys
import numpy as np
import shapely
from scipy.ndimage import distance_transform_edt, label
from scipy.spatial import cKDTree

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
TRUNK = 0.3      # people keep off so far from the middle

def runs(m):
    f = m.ravel(); i = np.flatnonzero(np.diff(np.r_[0, f.astype(np.int8), 0])); return [int(x) for a, b in zip(i[::2], i[1::2]) for x in (a, b - a)]

def main(city):
    data, more = f'{ROOT}/data/{city}.json', f'{ROOT}/data/{city}_streets.json'
    D, T = json.load(open(data, encoding='utf-8')), json.load(open(more, encoding='utf-8'))
    wish = json.load(open(f'{ROOT}/tools/raw/{city}/town.json')).get('alley') or []
    D['trees'] = [t for t in D['trees'] if t['name'] != 'alley']
    if not wish: json.dump(D, open(data, 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False); return print(city, 'has no trees along its streets')
    keep = []        # x, z, how far trees keep off
    for j in T['signals']:
        for a in j['arms']: keep += [(*a[k][:2], 1.3) for k in ('post', 'twin') if a.get(k)]
    keep += [(*p['pts'][-1][:2], 3.3) for p in T['traffic']['paths'] if 'node' not in p]                  # the sign at the corner can be seen
    keep += [(q['x'], q['z'], q['r'] + 0.8) for q in D.get('desks', [])]
    for s in D['sites'].values(): keep += [(*s[k][:2], 1.4) for k in ('tail', 'post', 'head')] + [(*q[:2], 1.0) for q in s['slots']] + [(*s['stages'][-1]['exit'][:2], 1.4)]
    for s in T['bus']['stops']: keep += [(*s['stand'], 3.0), (*s['door'], 3.0)]
    keep += [(*d[:2], 1.3) for d in D['doors']] + [(*c, 1.0) for v in D['starts'].values() for c in v]
    keep += [(q['x'], q['z'], math.hypot(q['w'], q['d']) / 2 + 0.5) for q in D['plots'] if 'w' in q]
    bays = f'{ROOT}/tools/raw/{city}/bays.json'; keep += [(*q[:2], 1.55) for q in (json.load(open(bays)) if os.path.exists(bays) else [])]          # where cars park
    town = f'{ROOT}/tools/raw/{city}/town.json'
    for e in (json.load(open(town)).get('decks') or []) if os.path.exists(town) else []: keep += [(p[0], p[1], 5.0) for p in e['pts']]          # no crown through a road on pillars
    keep += [tuple(q) for q in (json.load(open(town)).get('feet') or [])] if os.path.exists(town) else []          # the portals of the ring line
    # crowns stay out of the houses
    from plots import homes, raster
    tall = [v[i][(v[i][:, :, 1].max(1) > 1.6) & (v[i][:, :, 1].min(1) < 4)] for _, i, v in homes(city)]; crown = np.fromfile(f'{ROOT}/tools/raw/{city}/alley.bin', np.float32)[1:].reshape(-1, 9); wide = np.hypot(crown[:, 0], crown[:, 2]).max() * 0.9
    free = distance_transform_edt(~raster(np.concatenate(tall))) / 5 if tall else np.full((1300, 1300), 99.0)
    shapes = f'{ROOT}/tools/raw/{city}/shapes.json'; tar = shapely.from_wkt(json.load(open(shapes))['tar']) if os.path.exists(shapes) else shapely.Polygon()        # the pit lies behind the kerb
    K = np.array(keep, float); left = []
    for x, z, ry in wish:
        if free[int((z + 130) * 5), int((x + 130) * 5)] < wide: continue
        if tar.distance(shapely.Point(x, z)) < 0.45: continue
        if (np.hypot(K[:, 0] - x, K[:, 1] - z) < K[:, 2]).any(): continue
        if any(abs((x - c['x']) * c['dx'] + (z - c['z']) * c['dz']) < c['half'] + 1.6 and abs(-(x - c['x']) * c['dz'] + (z - c['z']) * c['dx']) < 2.0 for c in T['crossings']): continue
        left.append((x, z, ry))
    g = D['grid']; W, H, S = g['W'], g['H'], g['S']; off = np.zeros(W * H, bool)
    for i, n in zip(T['cells'][::2], T['cells'][1::2]): off[int(i):int(i) + int(n)] = True
    X, Z = np.meshgrid(g['X0'] + (np.arange(W) + .5) * S, g['Z0'] + (np.arange(H) + .5) * S)
    # a tree on a narrow pavement must not cut it in two
    walk = np.fromfile(f'{ROOT}/data/{city}_walk.bin', np.uint8)[:W * H] > 0; walk[off] = False
    for q in [T['paved'], *T['stripes']]:
        for i, n in zip(q[::2], q[1::2]): walk[int(i):int(i) + int(n)] = True
    pieces = lambda m: label(m.reshape(H, W))[0]; was = pieces(walk); main_ = np.bincount(was.ravel())[1:].argmax() + 1; cells = np.c_[X.ravel(), Z.ravel()]
    for _ in range(20):
        if not left: break
        under = cKDTree(np.array(left)[:, :2]).query(cells)[0] < TRUNK; now = pieces(walk & ~under); size = np.bincount(now.ravel()); size[0] = 0
        lost = (was == main_) & (now > 0) & (now != size.argmax()) & (size[now] >= 24)
        if not lost.any(): break
        near = cKDTree(cells[lost.ravel()]).query(np.array(left)[:, :2])[0]; b = int(near.argmin()); print(city, 'no tree at', [round(float(v), 1) for v in left[b][:2]], ': it would close the pavement'); left.pop(b)
    R = np.random.default_rng(3); at = []
    for x, z, ry in left:
        s = R.uniform(0.92, 1.12); a = ry + R.integers(4) * math.pi / 2; c, i = math.cos(a) * s, math.sin(a) * s       # its pit lies along the kerb
        at += [round(v, 3) for v in (c, 0, -i, 0, 0, s * R.uniform(0.94, 1.08), 0, 0, i, 0, c, 0, x, 0.1, z, 1)]
    D['trees'].append({'name': 'alley', 'at': at})
    if left: off |= cKDTree(np.array(left)[:, :2]).query(np.c_[X.ravel(), Z.ravel()])[0] < TRUNK
    T['cells'] = runs(off)
    json.dump(D, open(data, 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False); json.dump(T, open(more, 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False)
    print(city, len(left), 'of', len(wish), 'trees along the streets')

for c in sys.argv[1:]: main(c)
