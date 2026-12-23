"""The ground of a town as one closed picture: carriageways with round corners, gutters, kerbs, pavements, squares, courtyards and lawns are cut
   out of ONE area, so nothing lies on top of anything else, nothing has a hard corner and nothing is left over between the streets.

     python3 tools/town_ground.py <city>        after exportCity(), before tools/queues.py

   reads   tools/raw/<city>/town.json (the plan), walk.map (where people can go), static*.bin
   writes  tools/raw/<city>/static<n>.bin (the ground), walk.map (nobody stands on a rounded corner of the road)
   What is painted on it (setts, slabs, grass) is a kind of its own in shaders/panes.gdshaderinc: no triangles, no textures. Needs numpy and shapely."""
import json, math, os, sys
import numpy as np
import shapely
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heights import Hills

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANE, KERB, WALK = 1.92, 0.18, 3.0               # half widths as in world.js: the carriageway; the kerb stone; everything
GUTTER = 0.3                                     # the darker strip along the kerb
ROUND, SOFT = 2.8, 1.2                           # corners where streets meet; corners of the pavement
TAR_Y, KERB_Y, WALK_Y, SQUARE_Y, BASE_Y = 0.124, 0.13, 0.1, 0.05, 0.03
PLAIN, SETTS, SLABS, SQUARE, GRAVEL, LAWN, ASPHALT = 0, 15, 16, 17, 18, 19, 20
STYLE = {
    'paris': dict(tar='#848a98', gutter='#747a88', kerb='#f4ecdb', walk='#ddd0b6', base='#dfc596', square='#cdb893', trim='#f6eedd', lawn='#86bd4c', path='#efdcb0', road=SETTS),
}
rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
def areas(g): return [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and q.area > 1e-3]
def closed(g, r): return g.buffer(r, quad_segs=6).buffer(-r, quad_segs=6)
def opened(g, r): return g.buffer(-r, quad_segs=6).buffer(r, quad_segs=6)

class Ground:
    def __init__(self, hills):
        c = hills.cells(); self.v = []; self.fields = np.array([box(*q) for q in c]); self.net = shapely.STRtree(self.fields) if c else None
    @staticmethod
    def tag(kind, a=0.0, b=0.0):
        """Where on a painted face, see Kit.shape in tools/web/js/kit.js and _uv2 in tools/build_models.gd"""
        if not kind: return 0.0
        q = lambda x: min(511, round(abs(x) / 0.02)); return kind * 1048576 + q(a) * 2048 + q(b) * 4 + (2 if a >= 0 else 0) + (1 if b >= 0 else 0)
    def tri(self, P, y, col, kind=PLAIN, uv=None):
        (a, b, c) = P
        if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) > 0: P = (a, c, b); uv = uv and (uv[0], uv[2], uv[1])      # looks up
        for i, p in enumerate(P): self.v.append((p[0], y, p[1], *col, 0.0, 0.0, self.tag(kind, *(uv[i] if uv else (0, 0)))))
    def fill(self, g, y, col, kind=PLAIN):
        for p in areas(g):
            for q in self.cut(p.simplify(0.01)):
                for t in shapely.constrained_delaunay_triangles(q).geoms: self.tri(list(t.exterior.coords)[:3], y, col, kind)
    def cut(self, p):
        """Along the net of the hills (tools/heights.py), where the ground is bent"""
        near = self.net.query(p, 'intersects') if self.net is not None else []
        if not len(near): return [p]
        fields = self.fields[near]; parts = list(shapely.intersection(fields, p)); rest = p.difference(unary_union(fields)); return [q for g in (*parts, rest) for q in areas(g)]
    def save(self, path): a = np.array(self.v, np.float32).ravel(); np.concatenate([[len(self.v)], a]).astype(np.float32).tofile(path)

def triangles(path): return np.fromfile(path, np.float32)[1:].reshape(-1, 3, 9)

def edge_lines(area, ends, step=1.5):
    """The outline of the carriageway as lines, open where a road leaves town. ends: [(x, z, tangent)]"""
    def at_end(a, b):
        m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        return any(all(abs((p[0] - x) * t[0] + (p[1] - z) * t[1]) < 0.06 and math.dist(p, (x, z)) < LANE + 0.2 for p in (a, b, m)) for x, z, t in ends)
    out = []
    for poly in areas(area):
        for ring in (poly.exterior, *poly.interiors):
            C = list(ring.coords)[:-1]; n = len(C); gone = [at_end(C[i], C[(i + 1) % n]) for i in range(n)]
            if not any(gone): out.append((C, True)); continue
            k = gone.index(True); C = C[k + 1:] + C[:k + 1]; gone = gone[k + 1:] + gone[:k + 1]; run = [C[0]]
            for i in range(n):
                if gone[i]:
                    if len(run) > 1: out.append((run, False))
                    run = [C[(i + 1) % n]]
                else: run.append(C[(i + 1) % n])
    fine = []
    for C, round_ in out:
        L = LineString(C + C[:1] if round_ else C).simplify(0.012); D = [L.coords[0]]
        for a, b in zip(L.coords, L.coords[1:]):
            m = max(1, math.ceil(math.dist(a, b) / step)); D += [(a[0] + (b[0] - a[0]) * i / m, a[1] + (b[1] - a[1]) * i / m) for i in range(1, m + 1)]
        fine.append((D[:-1] if round_ else D, round_))
    return fine

def main(city):
    raw = f'{ROOT}/tools/raw/{city}/'; T = json.load(open(raw + 'town.json')); S = STYLE[city]; hills = Hills(city); hills.save(); g = Ground(hills); C = {k: rgb(v) for k, v in S.items() if isinstance(v, str)}
    m, rv = T['map'], T['river']; p = m.get('p', 2.8); river_x = lambda z: rv['x'] + rv['amp'] * math.sin(rv['freq'] * (z + rv['phase']))
    town = Polygon([(m['x'] + m['a'] * math.copysign(abs(math.cos(t)) ** (2 / p), math.cos(t)), m['z'] + m['b'] * math.copysign(abs(math.sin(t)) ** (2 / p), math.sin(t))) for t in np.linspace(0, math.tau, 181)[:-1]])
    zs = np.arange(-m['b'] - 4, m['b'] + 4.1, 1.0) + m['z']; river = Polygon([(river_x(z) - rv['half'], z) for z in zs] + [(river_x(z) + rv['half'], z) for z in zs[::-1]])
    land = town.difference(river); lines = [(e, LineString([q[:2] for q in e['pts']])) for e in T['edges']]
    # ---- streets ----
    cap = lambda r: unary_union([l.buffer(r, quad_segs=8, cap_style='flat', join_style='round') for _, l in lines] + [Point(n).buffer(r, quad_segs=8) for k, n in T['nodes'].items() if not k.startswith(('gate', 'far'))])
    ends = []
    for e, l in lines:
        for k, i in ((e['a'], 0), (e['b'], -1)):
            if k.startswith('gate'): a, b = l.coords[i], l.coords[1 if i == 0 else -2]; d = math.dist(a, b); ends.append((*a, ((b[0] - a[0]) / d, (b[1] - a[1]) / d)))
    decks = unary_union([l.buffer(3.4, cap_style='flat') for e, l in lines if e['bridge']]); dry = land.union(decks)
    first = cap(LANE); tar = closed(first, ROUND)
    tar = unary_union([Polygon(q.exterior, [h for h in q.interiors if Polygon(h).area > 14]) for q in areas(tar)]); tar = opened(tar, 1.0).union(first).simplify(0.01)
    walk = tar.buffer(WALK - LANE, quad_segs=8); behind = [Point(x - t[0] * 4, z - t[1] * 4).buffer(4, cap_style='square') for x, z, t in ends]
    walk = walk.difference(unary_union([Polygon([(x - t[1] * s - t[0] * d, z + t[0] * s - t[1] * d) for s, d in ((-6, 0), (6, 0), (6, 6), (-6, 6))]) for x, z, t in ends])).intersection(dry)
    g.fill(tar.buffer(-GUTTER, quad_segs=6), TAR_Y, C['tar'], S['road'])
    def strip(line, round_, a, b, y, col, kind, inside=None):
        """A ribbon beside the kerb line, a to b metres away from the carriageway; the pattern runs along it"""
        P = np.array(line); n = len(P); nxt = np.roll(P, -1, 0) - P; prv = P - np.roll(P, 1, 0)
        if not round_: nxt[-1] = prv[-1]; prv[0] = nxt[0]
        u = nxt / np.maximum(np.linalg.norm(nxt, axis=1, keepdims=True), 1e-9) + prv / np.maximum(np.linalg.norm(prv, axis=1, keepdims=True), 1e-9); u /= np.maximum(np.linalg.norm(u, axis=1, keepdims=True), 1e-9)
        w = nxt / np.maximum(np.linalg.norm(nxt, axis=1, keepdims=True), 1e-9); k = 1 / np.maximum((u * w).sum(1), 0.6); N = np.stack([u[:, 1], -u[:, 0]], 1) * k[:, None]
        mid = P[n // 2] + N[n // 2] * 0.05
        if tar.contains(Point(mid)): N = -N
        s = 0.0
        for i in range(n if round_ else n - 1):
            j = (i + 1) % n; l = float(np.linalg.norm(P[j] - P[i]))
            if l < 1e-6: continue
            q = [tuple(P[i] + N[i] * a), tuple(P[j] + N[j] * a), tuple(P[j] + N[j] * b), tuple(P[i] + N[i] * b)]; m_ = (b - a) / 2; uv = [(s, -m_), (s + l, -m_), (s + l, m_), (s, m_)]
            if np.dot(np.subtract(q[2], q[3]), P[j] - P[i]) < 0: q[2] = q[3] = tuple((np.array(q[2]) + q[3]) / 2)
            if inside is None or (Q := Polygon(q)).is_valid and inside.contains(Q): g.tri((q[0], q[1], q[2]), y, col, kind, (uv[0], uv[1], uv[2])); g.tri((q[0], q[2], q[3]), y, col, kind, (uv[0], uv[2], uv[3]))
            elif Q.is_valid:
                d = (P[j] - P[i]) / l; at = lambda c: (float(s + np.dot(np.subtract(c, P[i]), d)), float(np.clip(np.dot(np.subtract(c, P[i]), N[i]) - a - m_, -m_, m_)))
                for part in areas(Q.intersection(inside)):
                    for t in shapely.constrained_delaunay_triangles(part).geoms: t = list(t.exterior.coords)[:3]; g.tri(t, y, col, kind, [at(c) for c in t])
            s += l
            if s > 7.2: s -= 7.2                 # the numbers of a corner reach ten metres; the pattern repeats every 1.2
    kerbs = edge_lines(tar, ends)
    for line, round_ in kerbs:
        strip(line, round_, -GUTTER - 0.02, 0.0, TAR_Y, C['gutter'], PLAIN); strip(line, round_, 0.0, KERB, KERB_Y, C['kerb'], PLAIN, dry); strip(line, round_, KERB, WALK - LANE, WALK_Y, C['walk'], SLABS, dry)
    # the line in the middle, as long strokes that stop well before a junction
    deg = {}
    for e in T['edges']:
        for k in (e['a'], e['b']): deg[k] = deg.get(k, 0) + 1
    for e, l in lines:
        if e['ring'] or e['bridge']: continue
        a, b = (6.4 if deg[k] > 2 else 0.6 for k in (e['a'], e['b'])); room = l.length - a - b; k = int(room / 2.4)
        for i in range(k):
            s = a + room * (i + 0.5) / k; q = l.interpolate(s); u = l.interpolate(s + 0.55), l.interpolate(s - 0.55); d = (u[0].x - u[1].x, u[0].y - u[1].y); n = math.hypot(*d); d = (d[0] / n, d[1] / n)
            P = [(q.x + d[0] * x - d[1] * w, q.y + d[1] * x + d[0] * w) for x, w in ((-0.6, -0.06), (0.6, -0.06), (0.6, 0.06), (-0.6, 0.06))]; g.tri((P[0], P[1], P[2]), 0.138, rgb('#fff3d6')); g.tri((P[0], P[2], P[3]), 0.138, rgb('#fff3d6'))
    # ---- squares round the sights, and the islands of the roundabouts ----
    free = land.difference(walk); hole = unary_union([Polygon(h).buffer(0) for h in T['hole']]) if T['hole'] else Polygon(); free = free.difference(hole)
    plots = [Polygon(q['out']) for q in T['plots'] if not q['inRing']]; islands = [q for q in areas(free) if any(q.contains(Point(r['x'], r['z'])) for r in [*T['rings'], *([T['piazza']] if T['piazza'] else [])])]
    square = unary_union([q.buffer(2.7, quad_segs=6) for q in plots]).intersection(free).union(unary_union(islands).buffer(-0.45))
    trim = unary_union([q.buffer(3.15, quad_segs=6) for q in plots]).intersection(free).union(unary_union(islands)).difference(square)
    # ---- lawns: where nobody walks ----
    city_ = json.load(open(f'{ROOT}/data/{city}.json')); D = city_['grid']; W, H = D['W'], D['H']; both = np.fromfile(raw + 'walk.map', np.uint8); ok, zebra = both[:W * H].reshape(H, W).copy(), both[W * H:].reshape(H, W).copy()
    X, Z = np.meshgrid(D['X0'] + (np.arange(W) + 0.5) * D['S'], D['Z0'] + (np.arange(H) + 0.5) * D['S'])
    r = math.ceil(1.6 / D['S']); wide = np.zeros((H, W), bool)       # beside a crossing the way to it stays open: tools/crossings.py finds the final places
    for j, i in zip(*np.nonzero(zebra)): wide[max(0, j - r):j + r + 1, max(0, i - r):i + r + 1] = True
    before = int((ok > 0).sum()); on = shapely.contains_xy(tar.buffer(0.12).difference(decks.buffer(1.5)), X, Z) & (zebra == 0) & (ok > 0) & ~wide
    post = np.array(T.get('lamps') or np.zeros((0, 2))); on |= (ok > 0) & (shapely.distance(shapely.multipoints(post), shapely.points(X, Z)) < 0.3) if len(post) else False; ok[on] = 0; np.concatenate([ok.ravel(), zebra.ravel()]).tofile(raw + 'walk.map')
    # what stands there: walls near the ground
    own = f"static{T['ground']}.bin"; walls = []; low = []
    for f in sorted(os.listdir(raw)):
        if not (f.startswith('static') and f.endswith('.bin') and f != own): continue
        t = triangles(raw + f); y = t[:, :, 1]; low.append(t[(y.min(1) < 1.6) & (y.max(1) > 0.24)][:, :, (0, 2)]); t = t[(y.min(1) < 1.2) & (y.max(1) > 1.3) & (np.ptp(t[:, :, 0], 1) < 14) & (np.ptp(t[:, :, 2], 1) < 14)]; walls.append(t[:, :, (0, 2)])
    walls = np.concatenate(walls); walls = shapely.linestrings(walls[:, (0, 1, 2)].reshape(-1, 3, 2)); walls = walls[shapely.intersects(walls, town.buffer(5))]
    built = closed(unary_union(shapely.buffer(walls, 0.12, quad_segs=1)), 0.25); built = unary_union([Polygon(q.exterior) for q in areas(built) if Polygon(q.exterior).area > 5])
    # people can walk wherever there is pavement and nothing stands on it
    low = np.concatenate(low); low = shapely.linestrings(low[:, (0, 1, 2)].reshape(-1, 3, 2)); low = low[shapely.intersects(low, town.buffer(1))]
    things = [Point(q[0], q[1]).buffer(r) for L, r in ((T['stops'], 2.3), (T.get('carts') or [], 1.2), (T.get('lamps') or [], 0.3), ([(h[0], h[2]) for h in city_['cafes']['halos']], 1.3), (city_['doors'], 0)) for q in L if r]
    things += [Point(a['post'][0], a['post'][1]).buffer(0.35) for j in city_['signals'] for a in j['arms'] if a.get('post')] + [Polygon(q['out']).buffer(0.3) for q in T['plots']]
    paved = walk.difference(unary_union([tar.buffer(0.3), built.buffer(0.3), hole.buffer(0.6), river.buffer(0.5), unary_union(shapely.buffer(low, 0.25, quad_segs=1)), *things]))
    more = shapely.contains_xy(paved, X, Z) & (ok == 0) & (zebra == 0); ok[more] = 1; np.concatenate([ok.ravel(), zebra.ravel()]).tofile(raw + 'walk.map'); print(int(more.sum()), 'more cells of pavement to walk on')
    feet = unary_union([box(x - 0.26, z - 0.26, x + 0.26, z + 0.26) for x, z in zip(X[ok > 0], Z[ok > 0])]); used = unary_union([walk.buffer(1.6), closed(feet, 0.8).buffer(0.5), square.union(trim).buffer(0.8), built.buffer(0.55), river.buffer(1.4), hole.buffer(1.5)])
    lawn = MultiPolygon([q for q in areas(opened(free.difference(used), 0.8).simplify(0.03)) if q.area > 7]); border = lawn.buffer(-0.16, quad_segs=4)
    big = MultiPolygon([q for q in areas(border) if q.buffer(-2.6).area > 25]); way = big.buffer(-1.5, quad_segs=5).difference(big.buffer(-2.5, quad_segs=5))      # a round walk through the larger gardens
    g.fill(lawn.difference(border), 0.06, C['trim']); g.fill(border.difference(way), 0.055, C['lawn'], LAWN); g.fill(way, 0.052, C['path'], GRAVEL)
    g.fill(square, SQUARE_Y, C['square'], SQUARE); g.fill(trim, SQUARE_Y + 0.004, C['trim'])
    under = lambda q: q.buffer(-0.25, quad_segs=2)      # what is lower goes a little way under what is higher: no gaps between them
    g.fill(land.difference(unary_union([under(walk), under(lawn), under(square.union(trim)), hole])), BASE_Y, C['base'], S.get('court', GRAVEL))
    way_ = shapely.multilinestrings([l for _, l in lines]); n = sum(hills.settle(raw + f[:-4], way_) for f in sorted(os.listdir(raw)) if f.startswith('static') and f.endswith('.bin')); print(n, 'houses stand on slopes')
    # the banks of the river are kept
    old = triangles(raw + own) if not os.path.exists(raw + 'ground.old') else triangles(raw + 'ground.old')
    if not os.path.exists(raw + 'ground.old'): os.rename(raw + own, raw + 'ground.old')
    bank = old[old[:, :, 1].min(1) < -0.05]; g.v += [tuple(q) for q in bank.reshape(-1, 9).tolist()]; g.save(raw + own); print(len(old), 'triangles before,', len(g.v) // 3, 'now; lawns', round(lawn.area), 'square metres, houses', round(built.area))
    return locals()

if __name__ == '__main__':
    q = main(sys.argv[1]); print(len(q['g'].v) // 3, 'triangles; people keep off', int(q['on'].sum()), 'of', q['before'], 'cells')
