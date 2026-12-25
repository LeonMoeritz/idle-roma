"""Barred areas (sign 298 of the StVO): where a junction has more road than its lanes need, it is hatched, so everyone sees where
the streets part.

     python tools/hatch.py -- <city> ...     draws the bars of the areas anew that are there already: needs nothing of a build
     python tools/hatch.py <city> ...        after the traffic is planned (step 7 of tools/make_city.sh); needs numpy and shapely

   reads   tools/raw/<city>/shapes.json (the carriageway), bays.json, data/<city>_streets.json (the lanes and the crossings)
   writes  data/<city>_streets.json: hatch = triangles as x, z, x, z ..., drawn by scripts/roads.gd"""
import json, math, os, sys
import numpy as np
import shapely
from shapely.affinity import affine_transform
from shapely.geometry import LineString, Point, Polygon
from shapely.ops import unary_union

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FREE, RIM = 1.12, 0.3                 # what a lane needs to each side of its middle; as far from the kerb
LINE, BAR, STEP, BACK = 0.13, 0.34, 1.05, 0.75      # the line around it; a bar, how far to the next one, and how much it leans back per metre
SMALL_BAR, SMALL_STEP = 0.24, 0.72    # the same in a small area: straight bars side by side, all of them slanting one way
ARROWS = 5.5, 2.2                     # an area so long and so wide has room for arrows
LEAST, THIN = 3.2, 0.52               # smaller or thinner than this looks like a mistake

def areas(g): return [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and not q.is_empty]

def bars(p):
    """The bars of one area: arrows with their tip towards the narrow end, where the streets part"""
    r = np.array(p.minimum_rotated_rectangle.exterior.coords)[:4]; a, b = r[1] - r[0], r[2] - r[1]; u = a if np.hypot(*a) > np.hypot(*b) else b; long_ = np.hypot(*u); u = u / long_; c = r.mean(0)
    half = lambda d: p.intersection(Polygon([c + v for v in (np.array([-d[1], d[0]]) * 99, np.array([-d[1], d[0]]) * 99 + d * 99, np.array([d[1], -d[0]]) * 99 + d * 99, np.array([d[1], -d[0]]) * 99)])).area
    if half(u) < half(-u): u = -u      # u leads from the tip to the wide end
    w = np.array([-u[1], u[0]]); q = affine_transform(p, [u[0], u[1], w[0], w[1], -u @ c, -w @ c]); x0, y0, x1, y1 = q.bounds; out = []
    def middle(x): s = q.intersection(LineString([(x, y0 - 1), (x, y1 + 1)])); return None if s.is_empty else (s.bounds[1] + s.bounds[3]) / 2
    if x1 - x0 < ARROWS[0] or y1 - y0 < ARROWS[1] or p.area < 0.42 * (x1 - x0) * (y1 - y0):
        inner = q.buffer(-LINE * 0.6); wide = y1 - y0; x = x0 - wide + 0.4
        while x < x1:
            bar = Polygon([(x, y0), (x + wide, y1), (x + wide + SMALL_BAR * 1.41, y1), (x + SMALL_BAR * 1.41, y0)]).intersection(inner); x += SMALL_STEP * 1.41
            out += [g for g in areas(bar) if g.area > 0.07 and g.area > 0.74 * SMALL_BAR * max(math.dist(a, b) for a in g.exterior.coords for b in g.exterior.coords)]      # no wedges along the rim
        return affine_transform(unary_union(out), [u[0], w[0], u[1], w[1], c[0], c[1]])
    x = x0 + 0.55
    while x < x1 + (y1 - y0) * BACK:
        m = middle(min(x, x1 - 0.05)); m = 0.0 if m is None else m; f = 9.0
        out.append(Polygon([(x, m), (x + f * BACK, m + f), (x + f * BACK + BAR, m + f), (x + BAR, m), (x + f * BACK + BAR, m - f), (x + f * BACK, m - f)])); x += STEP
    return affine_transform(unary_union(out).intersection(q.buffer(-LINE * 0.6)), [u[0], w[0], u[1], w[1], c[0], c[1]])

def main(city):
    file = f'{ROOT}/data/{city}_streets.json'; T = json.load(open(file, encoding='utf-8')); raw = f'{ROOT}/tools/raw/{city}/'; tar = shapely.from_wkt(json.load(open(raw + 'shapes.json'))['tar']); used = []
    for q in T['traffic']['paths']: used.append(LineString([p[:2] for p in q['pts']]).buffer(FREE))
    for q in T['crossings']:
        n, f, h = np.array([q['dx'], q['dz']]), np.array([-q['dz'], q['dx']]), q['half'] + 1; c = np.array([q['x'], q['z']]); used.append(Polygon([c + n * a + f * b for a, b in ((-h, -1.7), (h, -1.7), (h, 1.7), (-h, 1.7))]))
    if os.path.exists(raw + 'bays.json'): used += [Point(q[0], q[1]).buffer(1.9) for q in json.load(open(raw + 'bays.json'))]
    for s in T['bus'].get('stops', []) if isinstance(T.get('bus'), dict) else []: used += [Point(s[k][0], s[k][1]).buffer(4.5) for k in ('stand',) if k in s]
    rest = tar.buffer(-RIM).difference(unary_union(used)); found = []
    for p in areas(rest.buffer(-THIN)):
        p = areas(p.buffer(THIN * 0.99, join_style='mitre', mitre_limit=6).intersection(rest).simplify(0.06))
        if not p: continue
        p = max(p, key=lambda v: v.area); p = Polygon(p.exterior)
        if p.area > LEAST and p.length ** 2 / p.area < 60: found.append(p)
    draw(T, file, found, city)

def redraw(city):
    file = f'{ROOT}/data/{city}_streets.json'; T = json.load(open(file, encoding='utf-8')); h = T.get('hatch', [])
    old = unary_union([Polygon([(h[i], h[i + 1]), (h[i + 2], h[i + 3]), (h[i + 4], h[i + 5])]).buffer(0.004) for i in range(0, len(h) - 5, 6)])
    draw(T, file, [Polygon(p.exterior).buffer(-0.004, join_style='mitre').simplify(0.01) for p in areas(old)], city)

def draw(T, file, found, city):
    tri = []
    for p in found:
        for g in areas(unary_union([p.difference(p.buffer(-LINE, join_style='mitre')), bars(p)])):
            for t in shapely.constrained_delaunay_triangles(g).geoms: tri += [round(v, 3) for c in list(t.exterior.coords)[:3] for v in c]
    T['hatch'] = tri; json.dump(T, open(file, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(city, len(found), 'barred areas,', len(tri) // 6, 'triangles:', ' '.join(f'({p.centroid.x:.0f},{p.centroid.y:.0f}) {p.area:.0f}' for p in sorted(found, key=lambda v: -v.area)[:14]))

if __name__ == '__main__':
    again = '--' in sys.argv
    for c in sys.argv[1:]:
        if c != '--': redraw(c) if again else main(c)
