"""Do the stripes of all crossings lie on the road, and does none lie beside another? In town (data/<city>_streets.json) and around it.

    python3 tools/stripes.py <city> ...        after tools/bars.py; needs tools/raw/<city>. Ends with 1 if something is wrong."""
import json, sys
import numpy as np
import shapely
from shapely.geometry import Polygon
from shapely.ops import unary_union

TAR, STRIPE = 0.12, 0.14        # heights around the town, see tools/street_net.py
wrong = 0
for city in sys.argv[1:]:
    v = np.fromfile(f'tools/raw/{city}/around_ground.bin', '<f4')[1:].reshape(-1, 3, 9); at = lambda y: shapely.polygons(v[(np.abs(v[:, :, 1] - y) < 5e-4).all(1)][:, :, (0, 2)].astype(float))
    town = shapely.from_wkt(json.load(open(f'tools/raw/{city}/shapes.json'))['tar']); road = shapely.union_all(shapely.buffer(at(TAR), 0.01)).union(town); bad = []; places = []
    bars = list(getattr(unary_union(shapely.buffer(at(STRIPE), 0.005)), 'geoms', []))
    for q in getattr(unary_union([b.buffer(0.5) for b in bars]), 'geoms', []): places.append(('outside', q.convex_hull.buffer(-0.5)))
    for q in json.load(open(f'data/{city}_streets.json', encoding='utf-8'))['crossings']:
        n = (q['dx'], q['dz']); box = lambda a, b, l: Polygon([(q['x'] + n[0] * u + n[1] * w, q['z'] + n[1] * u - n[0] * w) for u, w in ((a, -l), (b, -l), (b, l), (a, l))])
        places.append((q['arm'], box(*q['kerb'], 0.8))); bars += [box(b[0] - 0.18, b[0] + 0.18, 0.8) for b in q['bars']]
    bad += [('over the kerb', b.centroid) for b in bars if b.difference(road).area > 0.03]
    for i, (name, q) in enumerate(places):
        if name == 'outside' and not 2.8 < q.minimum_rotated_rectangle.area < 8: bad.append(('not one whole crossing', q.centroid))
        bad += [(f'{name} beside {o}', q.centroid) for o, p in places[:i] if q.distance(p) < (0.8 if name == o == 'outside' else 1.6)]
    print(city, len(places), 'crossings,', len(bars), 'stripes;', len(bad), 'wrong'); wrong += len(bad)
    for what, p in bad[:12]: print('  ', what, round(p.x), round(p.y))
sys.exit(wrong > 0)
