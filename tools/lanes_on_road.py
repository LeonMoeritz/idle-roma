"""Is there road under every car? Takes the ground of the models from above and looks what lies under the lanes, every half metre.

     python tools/lanes_on_road.py <city> [...]     after tools/outskirts.py and tools/verge.py; ends with 1 if cars drive over anything else"""
import json, os, sys
import numpy as np
import shapely
from town_ground import STYLE, rgb

HALF = 400      # as in tools/outskirts.py

def inside(city, x, z):
    e = np.fromfile(f'tools/raw/{city}/edge.f32', '<f4'); n = int(len(e) ** 0.5); at = lambda q: np.clip(((q + HALF) / (2 * HALF) * n).astype(int), 0, n - 1)
    return e.reshape(n, n)[at(z), at(x)] < 0

def look(city):
    raw = f'tools/raw/{city}/'; own = 'static%s' % json.load(open(raw + 'town.json'))['ground']; V = []
    for n in (own, 'around_ground', 'pockets'):
        if not os.path.exists(raw + n + '.bin'): continue
        v = np.fromfile(raw + n + '.bin', '<f4')[1:].reshape(-1, 3, 9)
        if os.path.exists(raw + n + '.what'): v = v[np.fromfile(raw + n + '.what', np.uint8) > 0]      # 0 = not in the game
        if n == own: v = v[inside(city, v[:, :, 0].mean(1), v[:, :, 2].mean(1))]      # the ground of the centre ends at the border
        V.append(v)
    v = np.concatenate(V); P = v[:, :, :3].astype(float); k = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); up = np.abs(k[:, 1]) / np.maximum(np.linalg.norm(k, axis=1), 1e-9)
    m = (up > 0.7) & (P[:, :, 1].max(1) < 1.2); P, c = P[m], v[m][:, 0, 3:6]; T = shapely.polygons(P[:, :, (0, 2)]); tree = shapely.STRtree(T); y = P[:, :, 1].mean(1)
    tar = np.array(rgb(STYLE[city]['tar'])); streets = json.load(open(f'data/{city}_streets.json', encoding='utf-8')); bad = []; n = 0
    for q in streets['traffic']['paths']:                  # of a road on pillars only the ends lie on the ground
        L = shapely.LineString([p[:2] for p in q['pts']]); d = np.arange(0, L.length, 0.5); d = d if 'up' not in q else d[(d < 7) | (d > L.length - 7)]; at = shapely.line_interpolate_point(L, d); n += len(at); i, j = tree.query(at, 'intersects')
        for a in range(len(at)):
            h = j[i == a]
            if not len(h): continue
            t = h[y[h].argmax()]; paint = c[t].min() > 0.75
            if paint and len(h) > 1: h = h[h != t]; t = h[y[h].argmax()]
            g = c[t]; grey = g.max() - g.min() < 0.14 and g.max() < 0.62      # asphalt, a bridge or rails: anything grey
            if not grey and np.abs(g - tar).max() > 0.12: bad.append((round(at[a].x), round(at[a].y), tuple(np.round(g, 2).tolist()), q.get('a', q.get('node')), q.get('b')))
    seen = {}
    for b in bad: seen.setdefault((b[3], b[4]), []).append(b)
    print(city, n, 'spots on the lanes,', len(bad), 'of them not on road'); [print('   ', k, len(w) / 2, 'm, from', w[0][:3], 'to', w[-1][:2]) for k, w in seen.items()]
    return len(bad)

if __name__ == '__main__': sys.exit(any([look(c) for c in sys.argv[1:]]))
