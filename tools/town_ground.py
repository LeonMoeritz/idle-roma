"""The ground of a town as one closed picture: carriageways with round corners, kerbs, pavements, squares, courtyards and lawns are cut
   out of ONE area, so nothing lies on top of anything else, nothing has a hard corner and nothing is left over between the streets.

     python3 tools/town_ground.py <city>        after exportCity(), before tools/queues.py

   reads   tools/raw/<city>/town.json (the plan), walk.map (where people can go), static*.bin
   writes  tools/raw/<city>/static<n>.bin (the ground), walk.map (nobody stands on a rounded corner of the road)
   It is made of triangles in slightly different shades, like the water. Over them lies the picture of tools/floor.py. Needs numpy, scipy and shapely."""
import json, math, os, sys
import bays
import numpy as np
import shapely
from scipy.spatial import Delaunay
from shapely.ops import substring
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import unary_union
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heights import Hills
from waterside import Waterside, THICK as WALL

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LANE, KERB, WALK = 1.92, 0.18, 3.0               # half widths as in world.js: the carriageway; the kerb stone; everything
ROUND, SOFT = 2.8, 1.2                           # corners where streets meet; corners of the pavement
TAR_Y, KERB_Y, WALK_Y, SQUARE_Y, BASE_Y = 0.124, 0.13, 0.1, 0.1, 0.055
PLAIN, FACETS = 0, 21
BAY = '#8f8a83'             # the ground shader lays small dark setts where it sees this colour (made_of() in shaders/lowpoly.gdshaderinc)
STYLE = {
    # tar: the streets; pave: the pavement; foot: the band round the houses; base: courtyards; square: around the sights
    'paris': dict(tar='#7c7e80', under='#958d82', kerb='#e3dccc', pave='#c8bda9', base='#ccb998', square='#d2c2a2', trim='#e9dfca', lawn='#7fb548', path='#e2cda0',
                  river=dict(stone='#cdbd9f', cap='#eadfc8', moss='#75785a'), foot='#b3a78f'),
    'cairo': dict(tar='#8b8078', under='#a8906e', kerb='#f0dcb4', pave='#dbbd8a', base='#e2bf84', square='#e4c691', trim='#f6e4bd', lawn='#cdb676', path='#edd19a',
                  river=dict(stone='#dcbd88', cap='#f2dcae', moss='#7d7a55'), foot='#c9a673'),
    'kyoto': dict(tar='#797b7d', under='#8b8b84', kerb='#dcd9cd', pave='#bfbbae', base='#d3cebd', square='#cdc8b8', trim='#e9e6da', lawn='#7cb152', path='#ddd6c2',
                  river=dict(stone='#a9a89c', cap='#d6d3c6', moss='#6c7a58'), foot='#aaa698'),
    'rome': dict(tar='#827d78', under='#9c8a74', kerb='#ecdcbc', pave='#d2b88f', base='#dcb883', square='#dcbf91', trim='#f2e2c2', lawn='#86b548', path='#e6cc98',
                 river=dict(stone='#d8bd92', cap='#f0ddb6', moss='#7b7a55'), foot='#bd9c74'),
    'shanghai': dict(tar='#74777f', under='#7f838c', kerb='#ced2d8', pave='#a9adb5', base='#a1a5ad', square='#a9adb4', trim='#c9cdd3', lawn='#76b653', path='#c2c5cb',
                  river=dict(stone='#9aa0a9', cap='#cfd4da', moss='#5f7468'), foot='#8b9099', lawns=(1.4, 14)),
}
# the shader lays cobbles where a face has exactly the colour of `tar` or `pave` (cobbles() in shaders/lowpoly.gdshaderinc): there every face keeps its shade
STYLE['berlin'] = dict(tar='#6f7174', under='#79746a', kerb='#b9b4a8', pave='#bab2a4', base='#9f9786', square='#b3aa99', trim='#c4bdae', lawn='#879d50', path='#b9ab87',
                       river=dict(stone='#a39b8a', cap='#bfb7a6', moss='#5f6a4e'), foot='#8f8a83', mosaic=True, worn=True)      # worn: patched streets, stains, litter and weeds, see wear(); mosaic: large light slabs between bands of small dark stones
STYLE['gastein'] = dict(tar='#918b82', under='#8a8576', kerb='#a39c8e', pave='#d6cfbd', base='#cfc6b2', square='#c2b8a8', trim='#b7b0a0', lawn='#7fbb50', path='#cdbf9c', foot='#b0a695', stone='#b9b5aa', cobbled=True)
dim = lambda c, f: tuple(min(1, v * float(f)) for v in c)
rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
def areas(g): return [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and q.area > 1e-3]
def closed(g, r): return g.buffer(r, quad_segs=6).buffer(-r, quad_segs=6)
def opened(g, r): return g.buffer(-r, quad_segs=6).buffer(r, quad_segs=6)
def tapered(l, half, ends, over=2.5):
    """A street as a surface. `ends`: half its width at both ends; where that is less (a wide street that meets a narrow one) it gets narrower over the last metres,
       or its corners stick out on the far side of the other street"""
    whole = l.buffer(half, quad_segs=8, cap_style='flat', join_style='round'); L = l.length; cut = [over if e < half - 1e-6 and L > 3 * over else 0 for e in ends]
    if not any(cut): return whole
    parts = [substring(l, cut[0], L - cut[1]).buffer(half, quad_segs=8, cap_style='flat', join_style='round')]
    for i, e in enumerate(ends):
        for k in range(8 if cut[i] else 0):
            a, b = k / 8 * over, (k + 1) / 8 * over + 0.02; q = substring(l, a, b) if i == 0 else substring(l, L - b, L - a); parts.append(q.buffer(e + (half - e) * (k + 0.5) / 8, cap_style='flat'))
    return unary_union(parts)

class Ground:
    def __init__(self, hills):
        c = hills.cells() if hills else []; self.v = []; self.fields = np.array([box(*q) for q in c]); self.net = shapely.STRtree(self.fields) if c else None; self.later = []; self.R = np.random.default_rng(3); self.hills = hills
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
    def facets(self, g, y, col, size=1.25, vary=0.07, tint=(0, 0, 0)):
        """The same as the water: triangles that differ a little in shade. Their edges follow the outline, so the ground belongs to the walls and kerbs that stand on it"""
        R = self.R
        for p in areas(shapely.set_precision(g.simplify(0.025), 0.004)):
            x0, z0, x1, z1 = p.bounds
            if p.area < 0.05: continue
            nx, nz = max(1, int((x1 - x0) / size)), max(1, int((z1 - z0) / size / 0.9)); X, Z = np.meshgrid(x0 + (np.arange(nx) + 0.5) * size, z0 + (np.arange(nz) + 0.5) * size * 0.9); X[1::2] += size / 2; Q = np.stack([X.ravel(), Z.ravel()], 1) + R.uniform(-0.34, 0.34, (X.size, 2)) * size
            inner = p.buffer(-0.38 * size); Q = Q[shapely.contains_xy(inner, Q[:, 0], Q[:, 1])] if not inner.is_empty else Q[:0]; edge = np.unique(np.concatenate([np.array(q.coords)[:-1] for ring in (p.exterior, *p.interiors) for q in [ring.segmentize(size * 1.1)]]), axis=0)
            V = np.concatenate([edge, Q]); T = Delaunay(V).simplices; t = shapely.polygons(V[T]); shapely.prepare(p); full = shapely.covers(p, t); part = ~full & shapely.intersects(p, t); m = V[T].mean(1)
            soft_ = np.sin(m[:, 0] * 0.21 + 1.3 * np.sin(m[:, 1] * 0.13)) * np.sin(m[:, 1] * 0.19 + 1.1 * np.sin(m[:, 0] * 0.11)); a = vary * (R.uniform(-1, 1, len(T)) * 0.8 + 0.35 * soft_); b = R.uniform(0, 1, len(T)) ** 2
            shade = lambda i: tuple(min(1, v * (1 + a[i]) + b[i] * w) for v, w in zip(col, tint))
            for i in np.nonzero(full)[0]: self.later.append((V[T[i]], y, shade(i)))
            for i in np.nonzero(part)[0]:
                for q in areas(shapely.intersection(p, t[i])):
                    for w in shapely.constrained_delaunay_triangles(q).geoms:
                        if w.area > 2e-4: self.later.append((np.array(w.exterior.coords)[:3], y, shade(i)))
    def lay(self):
        """The facets, cut along the net of the hills where one bends; the pieces keep their shade"""
        if self.net is not None and self.later:      # one that hardly bends stays whole: 5 mm are not seen, and nothing lies closer to it than that
            Q = np.array([q[0] for q in self.later], float)[:, :, :2]; h = lambda p: self.hills.at(p[:, 0], p[:, 1]); H = np.stack([h(Q[:, i]) for i in range(3)], 1); off = np.zeros(len(Q))
            for w in ((.5, .5, 0), (0, .5, .5), (.5, 0, .5), (1 / 3, 1 / 3, 1 / 3), (.75, .25, 0), (.25, .75, 0), (0, .75, .25), (0, .25, .75), (.75, 0, .25), (.25, 0, .75)): off = np.maximum(off, np.abs(h(np.einsum('nij,i->nj', Q, np.array(w))) - H @ np.array(w)))
        for n, (P, y, col) in enumerate(self.later):
            if self.net is None or off[n] < 0.005: self.tri([tuple(q[:2]) for q in P], y, col, FACETS); continue
            t = Polygon(P); near = self.net.query(t, 'intersects') if self.net is not None else []
            if not len(near) or len(near) == 1 and self.fields[near[0]].covers(t): self.tri([tuple(q) for q in P], y, col, FACETS); continue
            for q in self.cut(t):
                for w in shapely.constrained_delaunay_triangles(q).geoms:
                    if w.area > 1e-5: self.tri(list(w.exterior.coords)[:3], y, col, FACETS)
        self.later = []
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

def clear(g, files):
    """Beds, steps and drives that end just as high as the new ground would flicker in it: they are lifted a finger's breadth"""
    v = np.array(g.v, float)[:, :3].reshape(-1, 3, 3); v = v[(np.ptp(v[:, :, 1], 1) < 1e-3) & (v[:, 0, 1] > 0)]; tree = shapely.STRtree(shapely.polygons(v[:, :, (0, 2)])); lifted = 0
    for f in files:
        q = np.fromfile(f, np.float32); t = q[1:].reshape(-1, 3, 9); y = t[:, :, 1]; flat = np.flatnonzero((np.ptp(y, 1) < 1e-3) & (y[:, 0] > 0.03) & (y[:, 0] < 0.2)); fresh = {}; level = set()
        if not len(flat): continue
        for w in [(a / 8 + 1 / 24, b / 8 + 1 / 24, (7 - a - b) / 8 + 1 / 24) for a in range(8) for b in range(8 - a)]:
            p = np.einsum('nij,i->nj', t[flat][:, :, (0, 2)].astype(float), np.array(w)); i, j = tree.query(shapely.points(p), 'within'); d = v[j, 0, 1] - y[flat[i], 0]; hit = (d > -0.012) & (d < 0.035)
            for a, b, e in zip(i[hit], j[hit], d[hit]):
                fresh[flat[a]] = max(fresh.get(flat[a], 0), v[b, 0, 1] + 0.02)
                if e < 0.012: level.add(flat[a])
        fresh = {a: h for a, h in fresh.items() if a in level}      # clear of every ground it reaches over, but only if it is level with one
        if not fresh: continue
        key = np.round(t[:, :, :3].reshape(-1, 3) * 200).astype(int); to = {}
        for n, h in fresh.items():
            for k in range(3): c = tuple(key[n * 3 + k]); to[c] = max(to.get(c, 0), h)
        for n, c in enumerate(map(tuple, key)):          # the sides go up with the top
            if c in to: t[n // 3, n % 3, 1] = to[c]
        q.tofile(f); lifted += len(fresh)
    return lifted

def stream(raw, T, land):
    """What the exporter has cut out of the ground for the stream and its pool: where the old ground has a hole"""
    f = raw + ('ground.old' if os.path.exists(raw + 'ground.old') else f"static{T['ground']}.bin"); t = triangles(f); t = t[t[:, :, 1].min(1) > -0.1][:, :, (0, 2)].astype(float); a = shapely.polygons(t); a = a[shapely.area(a) > 1e-6]
    gone = land.difference(shapely.union_all(shapely.buffer(a, 0.01, quad_segs=1)).buffer(0.05)); return unary_union([q.buffer(0.06) for q in areas(gone) if q.area > 1.5])

PAVE = 1.4                                       # Bad Gastein: so wide is the pavement, kerb included; behind it the gardens begin
def footways(ok, D, zebra, tar, plaza, X, Z, keys):
    """Where people walk in a town of gardens: on the pavement, on the squares, and from there on a narrow path to each door. Returns the cells and the paths among them"""
    from scipy import ndimage, sparse
    from scipy.sparse.csgraph import dijkstra
    H, W = ok.shape; main_ = ok & (shapely.contains_xy(unary_union([tar.buffer(PAVE, quad_segs=8), plaza]), X, Z) | ndimage.binary_dilation(zebra > 0, iterations=7)); lab, n = ndimage.label(main_, np.ones((3, 3))); size = np.bincount(lab.ravel()); size[0] = 0
    at = np.arange(H * W).reshape(H, W); rows, cols, cost = [], [], []; near = ndimage.distance_transform_edt(ok); dear = np.where(main_, 0.05, 1.0 + 1.6 * np.clip(1 - near / 3, 0, 1))      # rather in the middle of a gap than along its walls
    for dj, di, l in ((0, 1, 1), (1, 0, 1), (1, 1, 1.4142), (1, -1, 1.4142)):
        a, b = (slice(0, H - dj), slice(max(0, -di), W - max(0, di))), (slice(dj, H), slice(max(0, di), W + min(0, di))); both = ok[a] & ok[b]; rows.append(at[a][both]); cols.append(at[b][both]); cost.append(l * (dear[a][both] + dear[b][both]) / 2)
    G = sparse.csr_matrix((np.concatenate(cost), (np.concatenate(rows), np.concatenate(cols))), (H * W, H * W)); start = at[lab == size.argmax()]; dist, prev, _ = dijkstra(G, False, start, True, min_only=True)
    path = np.zeros(H * W, bool); spots = np.argwhere(ok); far = 0
    ends = [spots[np.hypot(D['X0'] + (spots[:, 1] + 0.5) * D['S'] - x, D['Z0'] + (spots[:, 0] + 0.5) * D['S'] - z).argmin()] for x, z in keys] + [np.argwhere(lab == i)[0] for i in range(1, n + 1) if i != size.argmax() and size[i] > 40]
    for j, i in ends:
        k = at[j, i]
        if not np.isfinite(dist[k]): far += 1; continue
        while k >= 0: path[k] = True; k = prev[k] if prev[k] >= 0 else -1
    path = ndimage.binary_dilation(path.reshape(H, W), ndimage.generate_binary_structure(2, 1), 2) & ok; print('footways: doors', len(keys), 'cut off', far, 'cells before', int(ok.sum()), 'now', int((main_ | path).sum())); return main_ | path, path & ~main_

def fence(g, shore, paths, free, verge, green):
    """Posts and two rails of wood between the paths and the edge of the water, where the two are close to each other. verge: ground along the edge that becomes grass"""
    WOOD = rgb('#8a5f3c'); g.fill(verge, 0.11, green)      # 1 cm above the paving: at 4 mm the two flickered
    def side(a, b, y0, y1, col):             # an upright face from a to b, seen from its left
        F_ = [(a[0], y1, a[1]), (b[0], y1, b[1]), (b[0], y0, b[1]), (a[0], y0, a[1])]
        for i in (0, 1, 2, 0, 2, 3): g.v.append((*F_[i], *col, 0.0, 0.0, 0.0))
    def beam(a, b, y0, y1, half):            # a piece of wood: four sides and its top
        a, b = np.array(a, float), np.array(b, float); u = (b - a) / (np.hypot(*(b - a)) or 1); n = np.array([-u[1], u[0]]) * half; q = [a + n, b + n, b - n, a - n]; mid = (a + b) / 2
        for i in range(4):
            e, f = q[i], q[(i + 1) % 4]; n_ = np.cross((f[0] - e[0], 0, f[1] - e[1]), (0, -1, 0)); m_ = (e + f) / 2 - mid; col = [v * (0.82 + 0.08 * (i % 2)) for v in WOOD]
            side(*((e, f) if n_[0] * m_[0] + n_[2] * m_[1] > 0 else (f, e)), y0, y1, col)
        g.fill(Polygon(q), y1, WOOD)
    for r in areas(verge):                   # the ground is as thick as it is high: no gap above the rock
        c_ = list(r.exterior.segmentize(1.5).coords)
        for a, b in zip(c_, c_[1:]):
            if shore.distance(Point((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)) > 0.02: continue
            n = np.array([b[1] - a[1], a[0] - b[0]]) / (math.dist(a, b) or 1) * 0.05; wet = shore.contains(Point((a[0] + b[0]) / 2 + n[0], (a[1] + b[1]) / 2 + n[1])); side(*((a, b) if wet else (b, a)), -0.1, 0.11, [v * 0.72 for v in green])
    long_ = 0.0
    for l in shapely.get_parts(paths.buffer(0.24, quad_segs=5).difference(shore.buffer(0.2, quad_segs=5)).boundary):
        n = max(2, round(l.length / 0.3)); P = [l.interpolate(i / n, normalized=True) for i in range(n + 1)]; good = []; inner = paths.buffer(-0.05)
        for i, p in enumerate(P):
            d = shore.distance(p); w = shapely.ops.nearest_points(shore, p)[0]; e, f = P[max(0, i - 1)], P[min(n, i + 1)]; turned = abs((f.x - e.x) * (w.x - p.x) + (f.y - e.y) * (w.y - p.y)) / (e.distance(f) * d + 1e-9)      # 0: along the water, 1: straight away from it
            good.append(d < 1.7 and turned < 0.4 and free.contains(p) and not LineString([p, w]).intersects(inner))
        if all(good): good[0] = False
        k = good.index(False); order = [(k + i) % n for i in range(n)] if P[0].distance(P[-1]) < 0.01 else range(n + 1); run = []
        for i in [*order, None]:
            if i is not None and good[i]: run.append(P[i].coords[0]); continue
            if len(run) > 9:
                s = LineString(run).simplify(0.05); m = max(1, round(s.length / 1.7)); Q = [s.interpolate(j / m, normalized=True).coords[0] for j in range(m + 1)]; long_ += s.length
                for j, c_ in enumerate(Q): u = np.subtract(Q[min(j + 1, m)], Q[max(j - 1, 0)]); u = u / (np.hypot(*u) or 1) * 0.055; beam(np.subtract(c_, u), np.add(c_, u), 0.0, 0.78, 0.055)
                for a, b in zip(Q, Q[1:]): beam(a, b, 0.58, 0.67, 0.03); beam(a, b, 0.3, 0.38, 0.03)
            run = []
    print(round(long_), 'metres of fence along the water')

def rejoin(ok, zebra, band, step):
    """Pavement a post, a tree or the corner of a wall cuts in two: where the ends lie less than 0.9 m apart and there is pavement in between (band), people squeeze past. Returns how many places"""
    from scipy import ndimage
    n = 0; r = int(round(0.9 / step / 2)) + 1; near = np.ones((2 * r + 1, 2 * r + 1), bool)
    for _ in range(20):
        lab, count = ndimage.label((ok > 0) | (zebra > 0)); size = np.bincount(lab.ravel()); size[0] = 0; main = size.argmax(); done = 0
        for k in np.argsort(-size):
            if k == main or size[k] < 24: continue
            own = ndimage.binary_dilation(lab == k, near); gap = band & (ok == 0) & own & ndimage.binary_dilation((lab > 0) & (lab != k), near)
            for q in range(1, ndimage.label(gap, np.ones((3, 3)))[1] + 1):
                spot = ndimage.label(gap, np.ones((3, 3)))[0] == q; touch = set(np.unique(lab[ndimage.binary_dilation(spot)])) - {0}
                if k in touch and len(touch) > 1: ok[spot] = 1; done += 1
        n += done
        if not done: break
    return n

def promenade(raw, to):
    """The walk along the river that the plan of the city draws (tools/web/js/gastein.js): out of the models, and as a shape that goes on until it meets the pavement (to)"""
    kept = raw + 'promenade.old'
    if not os.path.exists(kept):
        found = [np.zeros((0, 3, 9), np.float32)]
        for f in sorted(os.listdir(raw)):
            if not (f.startswith('static') and f.endswith('.bin')): continue
            a = np.fromfile(raw + f, np.float32); t = a[1:].reshape(-1, 3, 9); q = (np.abs(t[:, :, 1] - 0.05) < 0.003).all(1) & (np.abs(t[:, 0, 3:6] - (0.865, 0.815, 0.67)).max(1) < 0.05)
            if q.any(): found.append(t[q].copy()); t[q] = t[q][:, :1]; a.tofile(raw + f)      # each becomes a dot: others count the triangles of this file
        np.concatenate(found).tofile(kept)
    t = np.fromfile(kept, np.float32).reshape(-1, 3, 9)[:, :, [0, 2]].astype(float)
    if not len(t): return Polygon()
    out = [Polygon(q).buffer(0.02) for q in t]; count = {}
    for q in t:
        for i in range(3): count.setdefault(tuple(sorted(tuple(np.round(v, 2)) for v in (q[i], q[(i + 1) % 3]))), []).append(q.mean(0))
    for (a, b), m_ in count.items():
        if len(m_) > 1 or not 1.55 < math.dist(a, b) < 1.85: continue      # an end of it: as wide as the walk, and nothing behind it
        mid = np.add(a, b) / 2; near = np.array(shapely.ops.nearest_points(to, Point(mid))[0].coords[0]); d = near - mid; l = np.hypot(*d)      # 0: it is there already
        if 0.05 < l < 7: ahead = mid - m_[0]; ahead = ahead / np.hypot(*ahead); bend = mid + ahead * min(1.2, l * 0.5); out.append(LineString([mid - ahead * 0.4, mid, *[(1 - u) ** 2 * mid + 2 * u * (1 - u) * bend + u * u * (near + d / l * 0.6) for u in np.linspace(0.15, 1, 7)]]).buffer(math.dist(a, b) / 2, cap_style='flat'))
    return closed(unary_union(out), 0.6)

def wear(g, tar, paving, foot, lines, decks, busy, C):
    """A town where nobody tidies up for the picture: patches and cracks in the asphalt, manholes, pavement that was dug up and closed with tar, stains, litter, weeds along the walls"""
    near = {}                                            # what lies in every field of 3 m, so that nothing is laid on something else
    def free(p, room=0.0):
        a, b, c, d = (int(v // 3) for v in p.bounds); keys = [(i, j) for i in range(a, c + 1) for j in range(b, d + 1)]
        if any(p.intersects(q) for k in keys for q in near.get(k, ())): return False
        [near.setdefault(k, []).append(p.buffer(room) if room else p) for k in keys]; return True
    R = np.random.default_rng(1989); road = tar.buffer(-0.2).difference(decks.buffer(0.3)); taken = []
    quad = lambda x, z, d, a, b: Polygon([(x + d[0] * u - d[1] * v, z + d[1] * u + d[0] * v) for u, v in ((-a, -b), (a * R.uniform(.85, 1), -b), (a, b * R.uniform(.8, 1)), (-a * R.uniform(.9, 1), b))])
    for e, l in lines:
        s = R.uniform(1, 5)
        while s < l.length - 1:
            q, n = l.interpolate(s), l.interpolate(min(l.length, s + .5)); d = np.array([n.x - q.x, n.y - q.y]); k = np.hypot(*d); s += R.uniform(3.0, 8.5)
            if k < 1e-6: continue
            d /= k; o = R.uniform(-1.3, 1.3); x, z = q.x - d[1] * o, q.y + d[0] * o; what = R.random()
            if what < .55: p, c, y = quad(x, z, d, R.uniform(.5, 2.1), R.uniform(.3, .8)), dim(C['tar'], R.choice([.78, .84, .9, 1.12])), .131
            elif what < .68: p, c, y = Point(x, z).buffer(.27, quad_segs=3), dim(C['tar'], .62), .131
            else:
                P = [(x, z)]; w = d if R.random() < .6 else np.array([-d[1], d[0]])
                for _ in range(int(R.integers(3, 8))): w = w + R.normal(0, .35, 2); w = w / np.hypot(*w); P.append((P[-1][0] + w[0] * R.uniform(.25, .6), P[-1][1] + w[1] * R.uniform(.25, .6)))
                p, c, y = LineString(P).buffer(.028, quad_segs=1), dim(C['tar'], .66), .131
            p = p.intersection(road)
            if p.is_empty or not p.is_valid or not free(p, .06): continue
            taken.append(p); g.fill(p, y, c)
    ground = paving.difference(foot.buffer(.05)).buffer(-.12); b = ground.bounds; shapely.prepare(ground); mine = []; n = 0
    for i in range(26000):
        x, z = R.uniform(b[0], b[2]), R.uniform(b[1], b[3])
        if not shapely.contains_xy(ground, x, z): continue
        n += 1; a = R.uniform(0, 6.28); d = (math.cos(a), math.sin(a)); what = R.random()
        if what < .05: p, c = quad(x, z, d, R.uniform(.4, 1.3), R.uniform(.3, .7)), dim(C['tar'], R.choice([.95, 1.08]))                 # closed with tar
        elif what < .22: p, c = Polygon([(x + math.cos(t) * r_, z + math.sin(t) * r_) for t, r_ in ((j * .785, R.uniform(.12, .55)) for j in range(8))]), dim(C['pave'], R.choice([.84, .9, .93]))
        elif what < .62: p, c = quad(x, z, d, R.uniform(.05, .11), R.uniform(.04, .08)), rgb(str(R.choice(['#d8d3c6', '#c9b48c', '#8a5a44', '#5d6f7a', '#b5463c', '#e2ddd0'])))           # paper, a lid, a pizza box
        else: p, c = quad(x, z, d, R.uniform(.03, .07), R.uniform(.03, .05)), dim(C['pave'], .68)
        if not ground.contains(p) or not p.is_valid or not free(p, .01): continue
        mine.append(p); g.fill(p, WALK_Y + .007, c)
    green = [rgb(v) for v in ('#7d8a42', '#6b7a38', '#98944c')]; tufts = 0
    for q in areas(foot):
        for ring in (q.exterior, *q.interiors):
            for s in np.arange(R.uniform(0, 2), ring.length, .8):
                p = ring.interpolate(s + R.uniform(-.3, .3))
                if R.random() < .55 or not shapely.contains_xy(ground, p.x, p.y) and R.random() < .5 or busy.contains(p): continue
                c = green[int(R.integers(3))]; tufts += 1
                for j in range(4): a = R.uniform(0, 6.28); u, w = math.cos(a), math.sin(a); r_, h = R.uniform(.05, .13), R.uniform(.09, .16); T_ = [(p.x - w * .035, WALK_Y + .01, p.y + u * .035), (p.x + w * .035, WALK_Y + .01, p.y - u * .035), (p.x + u * r_, WALK_Y + h, p.y + w * r_)]; [g.v.append((*v, *c, 0.0, 0.0, 0.0)) for v in T_]
    print(len(taken), 'patches and cracks in the streets,', len(mine), 'things on the pavement,', tufts, 'tufts of weeds')

def double(l, half, a, b):
    """Two yellow lines along both kerbs of an alley: nobody may stop there"""
    if l.length < a + b + 2: return []
    s = substring(l, a, l.length - b); return [(s.buffer(half - o, cap_style='flat').difference(s.buffer(half - o - 0.07, cap_style='flat')), '#f0c33c') for o in (0.1, 0.24)]
def arrows(l):
    """One way: an arrow on the ground now and then"""
    out = []
    for d in np.arange(7.5, l.length - 6, 12.5):
        p, q = l.interpolate(d - 0.7), l.interpolate(d + 0.7); u = np.array([q.x - p.x, q.y - p.y]); u /= np.hypot(*u); n = np.array([-u[1], u[0]]); c = np.array([p.x, p.y])
        out.append((Polygon([c + u * a + n * b for a, b in ((0, -0.06), (0.85, -0.06), (0.85, -0.24), (1.5, 0), (0.85, 0.24), (0.85, 0.06), (0, 0.06))]), '#fff3d6'))
    return out
def main(city):
    if not json.load(open(f'{ROOT}/tools/raw/{city}/town.json')).get('hills') and os.path.exists(f'{ROOT}/data/{city}_hills.bin'): os.remove(f'{ROOT}/data/{city}_hills.bin')      # those of an earlier plan would lift the new town
    raw = f'{ROOT}/tools/raw/{city}/'; T = json.load(open(raw + 'town.json')); S = STYLE[city]; hills = Hills(city) if T.get('hills') else None; hills and hills.save(); g = Ground(hills); even = S.get('cobbled'); C = {k: rgb(v) for k, v in S.items() if isinstance(v, str)}
    m, rv = T['map'], T['river']; channel = rv.get('y', -0.85) < -1; p = m.get('p', 2.8); river_x = lambda z: rv['x'] + rv['amp'] * math.sin(rv['freq'] * (z + rv['phase']))
    town = Polygon([(m['x'] + m['a'] * math.copysign(abs(math.cos(t)) ** (2 / p), math.cos(t)), m['z'] + m['b'] * math.copysign(abs(math.sin(t)) ** (2 / p), math.sin(t))) for t in np.linspace(0, math.tau, 181)[:-1]])
    for e in T['edges']:                        # a street that leaves the round of the town takes it along, with its kerbs and pavements
        q = np.array([v[:2] for v in e['pts']]); q = q[(np.abs(q[:, 0] - m['x']) / m['a']) ** p + (np.abs(q[:, 1] - m['z']) / m['b']) ** p > 1.12] if not (e['a'] + e['b']).count('gate') else q[:0]
        if len(q) > 3: town = closed(town.union(LineString(q).buffer(8)), 12)
    zs = np.arange(-m['b'] - 4, m['b'] + 4.1, 1.0) + m['z']; river = Polygon([(river_x(z) - rv['half'], z) for z in zs] + [(river_x(z) + rv['half'], z) for z in zs[::-1]])
    land = town.difference(river.buffer(0.05) if channel else river)      # the paving ends inside the wall of the quay, or slivers of it stick out on the water
    brook = Polygon()
    if even: brook = stream(raw, T, land); land = land.difference(brook)
    lines = [(e, LineString([q[:2] for q in e['pts']])) for e in T['edges']]
    # ---- streets ----
    span = lambda k: (sorted((e.get('wide', 0) for e in T['edges'] if k in (e['a'], e['b'])), reverse=True) + [0])[:2]      # a junction is as wide as the second widest street there; `wide`: see KINDS in tools/web/js/streets.js
    cap = lambda r: unary_union([tapered(l, r + e.get('wide', 0), [r + (e.get('wide', 0) if k.startswith(('gate', 'far')) else min(span(k))) for k in (e['a'], e['b'])]) for e, l in lines] + [Point(n).buffer(r + min(span(k)), quad_segs=8) for k, n in T['nodes'].items() if not k.startswith(('gate', 'far'))])
    ends = []
    for e, l in lines:
        for k, i in ((e['a'], 0), (e['b'], -1)):
            if k.startswith('gate'): a, b = l.coords[i], l.coords[1 if i == 0 else -2]; d = math.dist(a, b); ends.append((*a, ((b[0] - a[0]) / d, (b[1] - a[1]) / d)))
    decks = unary_union([l.buffer(3.4, cap_style='flat') for e, l in lines if e['bridge']]); dry = land.union(decks)
    near = town.buffer(1.2); water = Waterside(g, T, S['river'], lambda x, z: near.contains(Point(x, z)), fit=city in ('rome', 'paris', 'cairo', 'kyoto', 'shanghai')) if channel else None
    # parapets and pillars with 0.2 m to spare, and the walls of the quays: nobody walks there. With more the pavements lose a row of cells and get too narrow for the crossings
    # at Ponte Sant'Angelo (tools/crossings.py): the way to the Castel became 120 m longer
    stone = water.solid().buffer(0.2, quad_segs=2).union(river.buffer(WALL + 0.09).difference(unary_union([l.buffer(3.15, cap_style='square') for e, l in lines if e['bridge']]))) if channel and water.fit else Polygon()      # the other cities: once their bridges end at the quay as well, or the way over them is cut
    first = cap(LANE); tar = closed(first, ROUND)
    tar = unary_union([Polygon(q.exterior, [h for h in q.interiors if Polygon(h).area > 14]) for q in areas(tar)]); tar = opened(tar, 1.0).union(first).simplify(0.01)
    if channel and water.fit: tar = opened(tar.difference(water.solid().buffer(0.85)), 0.5).union(first).simplify(0.01)      # the rounding of a corner leaves a way past the last pillar of a parapet
    parks, lines_, stand, rim = (Polygon(), [], Polygon(), Polygon()) if even else bays.plan(raw, T, json.load(open(f'{ROOT}/data/{city}.json')), tar, land, river, triangles)      # the kerb steps back where cars park
    if not parks.is_empty: tar = opened(closed(tar.union(parks), 0.35), 0.3).union(first).union(parks.buffer(-0.12)).simplify(0.01)
    green = unary_union([substring(l, a, b).buffer(e['strip'], quad_segs=6) for e, l in lines for a, b in e.get('strips', [])]); tar = tar.difference(green)      # the strip between the two directions of a main street
    walk = tar.buffer(WALK - LANE, quad_segs=8).union(unary_union([l.buffer(e['front'] - 0.1, cap_style='flat') for e, l in lines if e.get('wide')])).difference(green); behind = [Point(x - t[0] * 4, z - t[1] * 4).buffer(4, cap_style='square') for x, z, t in ends]
    yards = unary_union([box(x - w / 2, z - d / 2, x + w / 2, z + d / 2) for x, z, w, d in T.get('yards') or []]).intersection(land)      # a market place and its lanes: pavement away from the streets
    walk = walk.difference(unary_union([Polygon([(x - t[1] * s - t[0] * d, z + t[0] * s - t[1] * d) for s, d in ((-6, 0), (6, 0), (6, 6), (-6, 6))]) for x, z, t in ends])).intersection(dry)
    lanes = unary_union([LineString([p[:2] for p in q['pts']]).buffer(q['half'] - 0.1, cap_style='flat', join_style='round') for q in T.get('lanes') or []]).intersection(land).difference(tar.buffer(WALK - LANE))      # streets for people: pavement from wall to wall
    if not lanes.is_empty: walk = walk.union(lanes.buffer(0.02))
    # one surface for all of them, main street or lane: no line and no other shade where two meet
    beyond = [Polygon([(x - t[1] * s - t[0] * d, z + t[0] * s - t[1] * d) for s, d in ((-LANE, 0), (LANE, 0), (LANE, 4), (-LANE, 4))]) for x, z, t in ends]      # a road that leaves town goes on there
    core = tar.buffer(0.02)                      # under the kerb, and over the ends of the roads outside: no gap
    if even: g.fill(core, TAR_Y, C['tar'], FACETS)
    else:
        stand = stand.intersection(core); g.facets(core.difference(stand), TAR_Y, C['tar'], 2.2, 0.03)
        if not stand.is_empty: rim = rim.intersection(stand); g.fill(stand.difference(rim), TAR_Y, rgb(BAY), FACETS); g.fill(rim, TAR_Y, 0.35 * np.array(C['tar']) + 0.65 * np.array(C['kerb']))      # paved with setts, a row of kerb stones laid flat along the street
    shaft = unary_union([Polygon([(t['x'] + a * math.cos(t['ry']) + b * math.sin(t['ry']), t['z'] - a * math.sin(t['ry']) + b * math.cos(t['ry'])) for a, b in ((p['ramp'] - p['half'], p['foot'] - 1.2), (p['ramp'] + p['half'], p['foot'] - 1.2), (p['ramp'] + p['half'], p['top']), (p['ramp'] - p['half'], p['top']))])
        for t in json.load(open(f'{ROOT}/data/{city}.json')).get('transit', []) if t['kind'] == 'parking' for p in [t['ramp']] if p['deep'] > 0])      # the ramp of the car park goes down through it
    g.fill(land.buffer(0.3).difference(unary_union([shaft, *([river.buffer(0.02).difference(decks)] if channel else [])])), -0.04, C['under'])      # where facets meet there can be a pinhole: nobody shall see the sky through it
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
        strip(line, round_, 0.0, KERB, KERB_Y, C['kerb'], PLAIN, dry)
    # the line in the middle, as long strokes that stop well before a junction
    deg = {}; marks = []
    for e in T['edges']:
        for k in (e['a'], e['b']): deg[k] = deg.get(k, 0) + 1
    for e, l in lines:
        if e.get('alley'): marks += double(l, LANE + e['wide'], *((2.6 if deg[k] < 3 else 4.6) for k in (e['a'], e['b']))) + arrows(l)
        if e['ring'] or e['bridge'] or e.get('wide'): continue
        a, b = (6.4 if deg[k] > 2 else 0.6 for k in (e['a'], e['b'])); room = l.length - a - b; k = int(room / 2.4)
        for i in range(k):
            s = a + room * (i + 0.5) / k; q = l.interpolate(s); u = l.interpolate(s + 0.55), l.interpolate(s - 0.55); d = (u[0].x - u[1].x, u[0].y - u[1].y); n = math.hypot(*d); d = (d[0] / n, d[1] / n)
            P = [(q.x + d[0] * x - d[1] * w, q.y + d[1] * x + d[0] * w) for x, w in ((-0.6, -0.06), (0.6, -0.06), (0.6, 0.06), (-0.6, 0.06))]; g.fill(Polygon(P), 0.138, rgb('#fff3d6'))      # it bends with the road on a hill, or half of it goes under
    for q in lines_: g.fill(q.intersection(tar), 0.138, rgb('#fff3d6'))
    for q, c in marks: g.fill(q.intersection(tar), 0.138, rgb(c))
    if not green.is_empty: g.facets(green.buffer(0.02 - KERB), 0.16, C['lawn'], 1.1, 0.1, (0.05, 0.03, 0))
    # ---- squares round the sights, and the islands of the roundabouts ----
    free = land.difference(walk); hole = unary_union([Polygon(h).buffer(0) for h in T['hole']]) if T['hole'] else Polygon(); hole = hole.union(green); free = free.difference(hole)
    plots = [Polygon(q['out']) for q in T['plots'] if not q['inRing']]; islands = [q for q in areas(free) if any(q.contains(Point(r['x'], r['z'])) for r in [*T['rings'], *([T['piazza']] if T['piazza'] else [])])]
    square = unary_union([q.buffer(2.7, quad_segs=6) for q in plots]).intersection(free).union(unary_union(islands).buffer(-0.45))
    trim = unary_union(islands).difference(square)
    # ---- lawns: where nobody walks ----
    city_ = json.load(open(f'{ROOT}/data/{city}.json')); D = city_['grid']; W, H = D['W'], D['H']; both = np.fromfile(raw + 'walk.map', np.uint8); ok, zebra = both[:W * H].reshape(H, W).copy(), both[W * H:].reshape(H, W).copy()
    X, Z = np.meshgrid(D['X0'] + (np.arange(W) + 0.5) * D['S'], D['Z0'] + (np.arange(H) + 0.5) * D['S'])
    r = math.ceil(1.6 / D['S']); wide = np.zeros((H, W), bool)       # beside a crossing the way to it stays open: tools/crossings.py finds the final places
    for j, i in zip(*np.nonzero(zebra)): wide[max(0, j - r):j + r + 1, max(0, i - r):i + r + 1] = True
    before = int((ok > 0).sum()); on = shapely.contains_xy(tar.buffer(0.12).difference(decks.buffer(1.5)), X, Z) & (zebra == 0) & (ok > 0) & ~wide
    trodden = Polygon()
    if even:
        keys = [q['stages'][1]['exit'] for q in city_['sites'].values()] + [p for l in city_['starts'].values() for p in l] + city_['doors'] + [s['stand'] for s in city_['bus']['stops']] + [q['head'] for q in city_['sites'].values()]
        plaza = unary_union([Polygon(q['out']).buffer(3.6) for q in T['plots']] + [tar.buffer(3.4).intersection(Point(q['head']).buffer(15)) for q in city_['sites'].values()] + [Point(s[0], s[1]).buffer(2.4) for s in T['stops']] + [Point(h[0], h[2]).buffer(1.9) for h in city_['cafes']['halos']] + [decks.buffer(1.6)] + ([unary_union([Polygon(h).buffer(0) for h in T['hole']]).buffer(1.4)] if T['hole'] else [])
            + [box(-q['w'] / 2 - 1, 0, q['w'] / 2 + 1, q['d'] / 2 + 5).__class__([(q['x'] + a * math.cos(q['ry']) + b * math.sin(q['ry']), q['z'] - a * math.sin(q['ry']) + b * math.cos(q['ry'])) for a, b in ((-q['w'] / 2 - 1, 0), (q['w'] / 2 + 1, 0), (q['w'] / 2 + 1, q['d'] / 2 + 5), (-q['w'] / 2 - 1, q['d'] / 2 + 5))]) for q in city_['transit'] if q['id'] != 'falls'])
        ok[shapely.contains_xy(unary_union(beyond), X, Z)] = 0      # nobody walks round the end of a road that goes on out of town
        trail = promenade(raw, tar.buffer(PAVE, quad_segs=8)); on_trail = (ok > 0) & shapely.contains_xy(trail.buffer(-0.05), X, Z) if not trail.is_empty else ok < 0
        ok[~(footways(ok > 0, D, zebra, tar, plaza, X, Z, keys)[0] | on_trail)] = 0
        lab_ = unary_union([box(x - 0.13, z - 0.13, x + 0.13, z + 0.13) for x, z in zip(X[ok > 0], Z[ok > 0])]); trodden = closed(lab_, 0.4).union(trail.difference(river.buffer(0.3)))
    post = np.array(T.get('lamps') or np.zeros((0, 2))); on |= (ok > 0) & (shapely.distance(shapely.multipoints(post), shapely.points(X, Z)) < 0.3) if len(post) else False; on |= (ok > 0) & (zebra == 0) & shapely.contains_xy(stone, X, Z); ok[on] = 0; np.concatenate([ok.ravel(), zebra.ravel()]).tofile(raw + 'walk.map')
    # what stands there: walls near the ground
    own = f"static{T['ground']}.bin"; walls = []; low = []; tall = []
    for f in sorted(os.listdir(raw)):
        if not (f.startswith('static') and f.endswith('.bin') and f != own): continue
        t = triangles(raw + f); y = t[:, :, 1]; tall.append(t[(y.min(1) < 0.35) & (y.max(1) > 2.1)][:, :, (0, 2)]); low.append(t[(y.min(1) < 1.6) & (y.max(1) > 0.24)][:, :, (0, 2)]); t = t[(y.min(1) < 1.2) & (y.max(1) > 1.3) & (np.ptp(t[:, :, 0], 1) < 14) & (np.ptp(t[:, :, 2], 1) < 14)]; walls.append(t[:, :, (0, 2)])
    walls = np.concatenate(walls); walls = shapely.linestrings(walls[:, (0, 1, 2)].reshape(-1, 3, 2)); walls = walls[shapely.intersects(walls, town.buffer(5))]
    built = closed(unary_union(shapely.buffer(walls, 0.12, quad_segs=1)), 0.25); built = unary_union([Polygon(q.exterior) for q in areas(built) if Polygon(q.exterior).area > 5])
    homes = []
    for f in sorted(os.listdir(raw)):                      # the walls of every house, also where a plinth or a shop front parts them low down
        if not f.endswith('.homes') or not f.startswith('static'): continue
        t = triangles(raw + f[:-6] + '.bin')
        for a, b in np.fromfile(raw + f, np.float32).reshape(-1, 4)[:, :2].astype(int):
            for low_ in (0.35, 0.7, 1.1):
                q = t[a:b]; q = q[(q[:, :, 1].min(1) < low_) & (q[:, :, 1].max(1) > low_ + 0.15)][:, :, (0, 2)]
                if len(q) and shapely.multipoints(q.reshape(-1, 2)).convex_hull.area > 5: break
            if len(q): w = shapely.linestrings(q[:, (0, 1, 2)].reshape(-1, 3, 2)); hull = shapely.multipoints(q.reshape(-1, 2)).convex_hull; w = closed(unary_union(shapely.buffer(w, 0.06, quad_segs=1)), 0.2); homes.append(w if sum(Polygon(o.exterior).area for o in areas(w)) > 0.6 * hull.area else hull)
    tall = np.concatenate(tall); tall = shapely.linestrings(tall[:, (0, 1, 2)].reshape(-1, 3, 2)); houses = closed(unary_union([*shapely.buffer(tall[shapely.intersects(tall, town.buffer(5))], 0.06, quad_segs=1), *homes]), 0.2); houses = unary_union([Polygon(q.exterior) for q in areas(houses) if Polygon(q.exterior).area > 5])
    # people can walk wherever there is pavement and nothing stands on it
    low = np.concatenate(low); low = shapely.linestrings(low[:, (0, 1, 2)].reshape(-1, 3, 2)); low = low[shapely.intersects(low, town.buffer(1))]
    things = [Point(q[0], q[1]).buffer(r) for L, r in ((T['stops'], 2.3), (T.get('lamps') or [], 0.3), ([(h[0], h[2]) for h in city_['cafes']['halos']], 1.3), (city_['doors'], 0)) for q in L if r]
    things += [Point(a['post'][0], a['post'][1]).buffer(0.35) for j in city_['signals'] for a in j['arms'] if a.get('post')] + [Polygon(q['out']).buffer(0.3) for q in T['plots']]
    paved = (walk.union(tar.buffer(PAVE).intersection(dry)) if even else walk).union(yards).difference(unary_union([tar.buffer(0.3), built.buffer(0.3), hole.buffer(0.6), river.buffer(0.5), stone, *(q.buffer(0.3) for q in beyond if even), unary_union(shapely.buffer(low, 0.25, quad_segs=1)), *things]))
    more = shapely.contains_xy(paved, X, Z) & (ok == 0) & (zebra == 0); ok[more] = 1
    joined = rejoin(ok, zebra, shapely.contains_xy(walk.union(yards).difference(unary_union([tar.buffer(0.12), opened(built, 0.35).buffer(0.12), hole, stone, river.buffer(0.45)])), X, Z), D['S'])      # opened: a lamp that touches the hedge of a house is no wall
    np.concatenate([ok.ravel(), zebra.ravel()]).tofile(raw + 'walk.map'); print(joined, 'places where people squeeze past a post;', int(more.sum()), 'more cells of pavement to walk on')
    feet = unary_union([box(x - 0.26, z - 0.26, x + 0.26, z + 0.26) for x, z in zip(X[ok > 0], Z[ok > 0])]); used = unary_union([walk.buffer(1.6), closed(feet, 0.8).buffer(0.5), square.union(trim).buffer(0.8), built.buffer(0.55), river.buffer(1.4), hole.buffer(1.5)])
    if even: walk = tar.buffer(PAVE, quad_segs=8).intersection(walk.union(land)).union(yards); used = unary_union([walk, trodden.buffer(0.12), square.union(trim).buffer(0.25), closed(built, 0.9).buffer(0.3), hole.buffer(0.5), river.buffer(0.42), brook.buffer(0.3)])
    wide, least = S.get('lawns', (0.5 if even else 0.8, 7)); apron = Polygon()      # lawns: a town of stone has none in the strips left over between its walks, nor round its airport
    if 'lawns' in S: apron = unary_union([Polygon([(q['x'] + a * math.cos(q['ry']) + b * math.sin(q['ry']), q['z'] - a * math.sin(q['ry']) + b * math.cos(q['ry'])) for w, d in [(q['w'] / 2 + 0.5, q['d'] / 2)] for a, b in ((-w, -d - 8), (w, -d - 8), (w, d + 25), (-w, d + 25))]) for q in city_.get('transit', []) if q['id'] == 'airport'])
    lawn = MultiPolygon([q for q in areas(opened((land.difference(tar).difference(hole) if even else free).difference(used).difference(apron), wide).simplify(0.03)) if q.area > least])
    if even: lawn = unary_union([lawn, *(q for q in areas(opened(unary_union([river, brook]).buffer(2.2).intersection(land).difference(unary_union([tar, used, lawn])), 0.12)) if q.area > 0.8)]); lawn = MultiPolygon(areas(lawn))      # grass, not gravel, on the narrow strip between a path and the water
    border = lawn.buffer(-0.16, quad_segs=4)
    if even: border = unary_union([border, lawn.intersection(town.exterior.buffer(0.45))]).buffer(0)      # the meadow goes on outside: no edging across it
    big = MultiPolygon([q for q in areas(border) if q.buffer(-2.6).area > 25 and not even]); way = big.buffer(-1.5, quad_segs=5).difference(big.buffer(-2.5, quad_segs=5))      # a round walk through the larger gardens
    g.fill(lawn.difference(border), 0.066, C['trim']); g.facets(border.difference(way), 0.055, C['lawn'], 1.7, 0.1, (0.05, 0.03, 0)); g.facets(way, 0.052, C['path'], 1.2, 0.07)
    g.facets(square, SQUARE_Y, C['square'], 1.7, 0.075); g.fill(trim, SQUARE_Y + 0.004, C['trim'])
    under = lambda q: q.buffer(-0.25, quad_segs=2)      # what is lower goes a little way under what is higher: no gaps between them
    # behind the pavement the same stones go on up to the houses; what the houses close in is a courtyard
    rest = land.difference(unary_union([under(walk), under(lawn), under(square.union(trim)), hole])); block = closed(built, 3.2); block = unary_union([Polygon(q.exterior) for q in areas(block)])
    court = opened(block.difference(built).difference(walk.buffer(1.2)), 0.5); court = unary_union([q for q in areas(court) if q.area > 9])
    court = court.intersection(rest).difference(lawn.buffer(-0.12)); inside = lambda q: q.buffer(-0.02)      # from the kerb to the walls it is one pavement
    paving = unary_union([rest.difference(court), walk.difference(tar.buffer(KERB - 0.04, quad_segs=8)).intersection(dry)]).difference(inside(lawn)).difference(inside(square.union(trim)))
    if even:                                     # setts on the pavement and up to a wall close behind it, gravel on the paths and round the houses
        setts = paving.intersection(unary_union([walk, closed(walk.union(houses), 0.7).difference(houses), decks.buffer(1.6)]).buffer(0.02)); setts = unary_union([q for q in areas(opened(setts, 0.2)) if q.area > 0.5]); g.fill(setts, WALK_Y, C['pave'], FACETS); g.facets(paving.difference(setts).difference(town.exterior.buffer(0.7)), WALK_Y - 0.006, C['path'], 1.3, 0.06)
        g.fill(town.buffer(0.35).difference(town.buffer(-1.6)).difference(unary_union([river.buffer(0.2), brook.buffer(0.2), hole, tar])), 0.0, C['lawn'])      # where the town ends there is meadow below its lawns, or a line of the dark layer shows
        # a low wall of stone where a house stands at the edge; elsewhere the meadow runs down to the water (tools/relief.py), with a fence of wood where people walk beside it
        shore = unary_union([river, brook]); rim = unary_union([shore.buffer(0.03 * i, quad_segs=6).intersection(town.buffer(-0.35 * i)) for i in range(1, 13)]).difference(shore).difference(unary_union([decks.buffer(0.35, cap_style='flat'), tar.buffer(PAVE + 0.6).intersection(brook.buffer(1.5))])); rim = rim.intersection(unary_union([walk.buffer(1), tar.buffer(1), houses.buffer(1), brook.buffer(0.4)])); rim = unary_union([q for q in areas(rim) if q.area > 0.9]); wall = opened(rim.intersection(houses.buffer(1)), 0.05); g.fill(wall, 0.24, C['stone'])
        fence(g, shore, unary_union([walk, tar, trodden]).difference(shore), town.buffer(-0.4).difference(unary_union([decks.buffer(0.35, cap_style='flat'), wall.buffer(0.1), houses.buffer(0.5)])), rim.difference(wall), C['lawn'])
        for q in areas(wall):
            for ring in (q.exterior, *q.interiors):
                c_ = list(ring.simplify(0.02).segmentize(1.5).coords)
                for a, b in zip(c_, c_[1:]):
                    n = (b[1] - a[1], a[0] - b[0]); l = math.hypot(*n) or 1; n = (n[0] / l, n[1] / l); m_ = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
                    if q.contains(Point(m_[0] + n[0] * 0.03, m_[1] + n[1] * 0.03)): n = (-n[0], -n[1])
                    F_ = [(a[0], 0.24, a[1]), (b[0], 0.24, b[1]), (b[0], 0.0, b[1]), (a[0], 0.0, a[1])]; u, v_ = np.subtract(F_[1], F_[0]), np.subtract(F_[2], F_[0]); flip = np.dot(np.cross(u, v_), (n[0], 0, n[1])) < 0
                    for t in ((0, 1, 2), (0, 2, 3)):
                        for i in (t[::-1] if flip else t): g.v.append((*F_[i], *(v * 0.9 for v in C['stone']), 0.0, 0.0, 0.0))
    else:
        red = opened(lanes.buffer(-0.5), 0.6).intersection(paving) if not lanes.is_empty else Polygon(); small = Polygon()
        if S.get('mosaic'):                      # one shade only: shaders/lowpoly.gdshaderinc knows the small stones by it (cobbled())
            small = unary_union([tar.buffer(KERB + 0.36, quad_segs=6), houses.buffer(0.72, join_style='mitre')]).intersection(paving); small = MultiPolygon([q for q in areas(opened(small.difference(red), 0.06).simplify(0.02)) if q.area > 0.15]); g.fill(small, WALK_Y, C['foot'], FACETS)
        g.facets(paving.difference(red).difference(small), WALK_Y, C['pave'], 1.7, 0.07)
        if not red.is_empty: g.facets(red, WALK_Y, C.get('lane', C['pave']), 1.5, 0.08)      # pavers of their own in the middle, the grey slabs go on along the houses
    g.facets(court, BASE_Y, C['base'], 1.5, 0.09)
    foot = houses.buffer(0.34, join_style='mitre').difference(houses.buffer(-0.1)).difference(tar.buffer(KERB)).intersection(land)      # every house stands in a band of stone
    g.fill(foot, WALK_Y + 0.016, C['foot'], FACETS)
    if S.get('worn'): wear(g, tar, paving.difference(trim.buffer(.05)), foot, lines, decks, tar.buffer(0.2), C)
    g.lay()
    print(clear(g, [raw + f for f in sorted(os.listdir(raw)) if f.startswith('static') and f.endswith('.bin') and f != own]), 'level faces lifted off the ground')
    way_ = shapely.multilinestrings([l for _, l in lines]); n = sum(hills.settle(raw + f[:-4], way_) for f in sorted(os.listdir(raw)) if f.startswith('static') and f.endswith('.bin')) if hills else 0; print(n, 'houses stand on slopes')
    # the banks of the river are kept
    old = triangles(raw + own) if not os.path.exists(raw + 'ground.old') else triangles(raw + 'ground.old')
    if not os.path.exists(raw + 'ground.old'): os.rename(raw + own, raw + 'ground.old')
    if channel: water.build(m['z'] - m['b'] - 1, m['z'] + m['b'] + 1)
    else:
        bank = old[old[:, :, 1].min(1) < -0.05]
        if even: y_ = np.round(bank[:, :, 1], 2); bank = bank[~(np.abs(y_[:, :, None] - np.array([0.0, -0.3, -1.15])) < 0.006).any(2).all(1)]      # tools/relief.py builds its walls anew, of rock (walls())
        g.v += [tuple(q) for q in bank.reshape(-1, 9).tolist()]
    json.dump({k: shapely.to_wkt(v, rounding_precision=3) for k, v in dict(tar=tar, walk=walk, built=houses, lawn=lawn, river=river, stone=stone.union(green), corners=water.pillars().buffer(1.3).intersection(walk).difference(unary_union([stone, tar.buffer(0.05)])) if channel else Polygon(), decks=decks, square=square, town=town, court=court, **({'brook': brook, 'rim': rim, 'way': way, 'trail': trail} if even else {})).items()}, open(raw + 'shapes.json', 'w'))
    g.save(raw + own); print(len(old), 'triangles before,', len(g.v) // 3, 'now; lawns', round(lawn.area), 'square metres, houses', round(built.area))
    return locals()

if __name__ == '__main__':
    q = main(sys.argv[1]); print(len(q['g'].v) // 3, 'triangles; people keep off', int(q['on'].sum()), 'of', q['before'], 'cells')
