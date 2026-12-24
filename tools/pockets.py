"""Fills the empty corners of a city: gardens and small places in the shape of the gap they lie in.

     cp tools/clash.gd models/_x.gd; OUT=/tmp/clash godot --headless --path . --script res://models/_x.gd -- paris; rm models/_x.gd*
     python tools/pockets.py paris /tmp/clash [map.png]        (needs numpy, scipy, shapely, Pillow)

After tools/life.py and before tools/tile_models.gd. Nobody's way gets longer: whatever people walk along or stand at (ways, errands, lines,
doors, stops, crossings, lights, benches, the pavement along the street) keeps its room, and only what is left over is used. What is built
on is marked as ground nobody walks on ("cells" in data/<city>_streets.json). Writes tools/raw/<city>/pockets.bin, one mesh of its own.
What there is to see depends on the city: DECK."""
import glob, json, math, os, sys
import numpy as np
import shapely
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, label
from shapely import affinity
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from heights import Hills
from town_ground import Ground, FACETS, areas, opened, rgb

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PX = 0.2                    # size of a cell of the map
LEAF, TWIG = 0.045, 0.02    # how far leaves and flowers sway

# ---------------------------------------------------------------- shapes
class Kit:
    """Draws in metres around the origin; put() says where that is and which way it faces."""
    def __init__(self, R): self.v = []; self.R = R; self.put(0, 0, 0, 0)
    def put(self, x, y, z, ry, s=1.0): self.at = (x, y, z, math.cos(ry) * s, math.sin(ry) * s, s)
    def _p(self, p): x, y, z, c, i, s = self.at; return (x + p[0] * c + p[2] * i, y + p[1] * s, z - p[0] * i + p[2] * c)
    def tri(self, a, b, c, col, sway=0.0):
        col = rgb(col) if isinstance(col, str) else col
        for q in (a, b, c): self.v.append((*self._p(q), *col, sway if q[1] > 0.12 else 0.0, 0.0, 0.0))
    def solid(self, faces, col, sway=0.0, vary=0.0):
        """faces: lists of corners; each is turned so that it looks away from the middle"""
        m = np.mean([p for f in faces for p in f], 0); col = rgb(col) if isinstance(col, str) else col
        for f in faces:
            k = 1 + self.R.uniform(-vary, vary); c = tuple(min(1, q * k) for q in col)
            for i in range(1, len(f) - 1):
                a, b, d = np.array(f[0], float), np.array(f[i], float), np.array(f[i + 1], float); n = np.cross(b - a, d - a)
                if np.dot(n, n) < 1e-12: continue
                if np.dot(n, (a + b + d) / 3 - m) < 0: b, d = d, b
                self.tri(tuple(a), tuple(b), tuple(d), c, sway)
    def box(self, x0, y0, z0, x1, y1, z1, col, bottom=False):
        P = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k]); f = [[P(0, 1, 0), P(1, 1, 0), P(1, 1, 1), P(0, 1, 1)]] + [[P(i, 0, 0), P(i, 0, 1), P(i, 1, 1), P(i, 1, 0)] for i in (0, 1)] + [[P(0, 0, k), P(1, 0, k), P(1, 1, k), P(0, 1, k)] for k in (0, 1)]
        self.solid(f + ([[P(0, 0, 0), P(1, 0, 0), P(1, 0, 1), P(0, 0, 1)]] if bottom else []), col)
    def drum(self, x, z, y0, y1, r0, r1, col, n=8, turn=0.0, sway=0.0, vary=0.0, lid=True):
        a = [turn + i * 2 * math.pi / n for i in range(n)]; lo = [(x + math.cos(q) * r0, y0, z + math.sin(q) * r0) for q in a]; hi = [(x + math.cos(q) * r1, y1, z + math.sin(q) * r1) for q in a] if r1 > 1e-3 else None
        if hi: self.solid([[lo[i], lo[(i + 1) % n], hi[(i + 1) % n], hi[i]] for i in range(n)] + ([hi] if lid else []), col, sway, vary)
        else: self.solid([[lo[i], lo[(i + 1) % n], (x, y1, z)] for i in range(n)], col, sway, vary)
    def bar(self, a, b, r, col, n=4):
        a, b = np.array(a, float), np.array(b, float); d = b - a; d /= np.linalg.norm(d); u = np.cross(d, (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0)); u /= np.linalg.norm(u); w = np.cross(d, u)
        e = [u * math.cos(q) * r + w * math.sin(q) * r for q in (i * 2 * math.pi / n + math.pi / 4 for i in range(n))]; self.solid([[tuple(a + e[i]), tuple(a + e[(i + 1) % n]), tuple(b + e[(i + 1) % n]), tuple(b + e[i])] for i in range(n)], col)
    def ball(self, x, y, z, r, col, flat=1.0, sway=0.0, n=6, rows=3, rough=0.12, vary=0.09):
        """A crown or a rock: rings of corners, a little out of place"""
        R = self.R; ring = []
        for j in range(1, rows + 1):
            h = math.pi * j / (rows + 1); ring.append([(x + math.cos(q) * math.sin(h) * r * k, y - math.cos(h) * r * flat * k, z + math.sin(q) * math.sin(h) * r * k) for i in range(n) for q, k in [((i + j * 0.5) * 2 * math.pi / n, 1 + R.uniform(-rough, rough))]])
        lo, hi = (x, y - r * flat, z), (x, y + r * flat, z); f = [[lo, ring[0][i], ring[0][(i + 1) % n]] for i in range(n)] + [[hi, ring[-1][i], ring[-1][(i + 1) % n]] for i in range(n)]
        for a, b in zip(ring, ring[1:]):
            for i in range(n): f += [[a[i], a[(i + 1) % n], b[i]], [a[(i + 1) % n], b[(i + 1) % n], b[i]]]
        self.solid(f, col, sway, vary)
    def bloom(self, x, y, z, r, col, sway=TWIG):
        """A blossom: four small faces, seen from above"""
        P = [(x + math.cos(i * math.pi / 2) * r, y - r * .4, z + math.sin(i * math.pi / 2) * r) for i in range(4)]
        for i in range(4): self.tri(P[i], (x, y + r * .6, z), P[(i + 1) % 4], col, sway)
    def extrude(self, g, y0, y1, col, top=None, inner=True):
        """A shape seen from above, made into a low wall or a hedge; in place already"""
        for p in areas(g):
            p = shapely.geometry.polygon.orient(p.simplify(0.03))
            for t in shapely.constrained_delaunay_triangles(p).geoms:
                (a, b, c) = list(t.exterior.coords)[:3]
                if (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]) > 0: b, c = c, b
                k = 1 + self.R.uniform(-0.05, 0.05); self.tri(*[(q[0], y1, q[1]) for q in (a, b, c)], tuple(min(1, v * k) for v in rgb(top or col)))
            for ring in (p.exterior, *(p.interiors if inner else ())):
                q = list(ring.coords)
                for a, b in zip(q, q[1:]):
                    A, B, C, D = (a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1]); k = 1 + self.R.uniform(-0.05, 0.05); c = tuple(v * k * 0.94 for v in rgb(col)); self.tri(A, C, B, c); self.tri(A, D, C, c)

pick = lambda R, L: L[int(R.integers(len(L)))]
GREEN = ['#5f9f3e', '#6fb048', '#7fbf52', '#4f8f3a']; WOOD = '#8a5a34'; DARK = '#5a3b24'; IRON = '#2f3a4a'

# ---------------------------------------------------------------- plants
def trunk(K, h, r=0.13, col=DARK): K.drum(0, 0, -0.05, h, r, r * 0.7, col, 5, lid=False)
def round_tree(K, S): s = K.R.uniform(0.85, 1.15); c = pick(K.R, S['leaf']); trunk(K, 1.3 * s); K.ball(0, 2.35 * s, 0, 1.12 * s, c, 1.05, LEAF, 7)
def two_ball(K, S): c = pick(K.R, S['leaf']); trunk(K, 1.5); K.ball(-0.3, 2.1, 0.1, 0.85, c, 0.95, LEAF); K.ball(0.42, 2.7, -0.15, 0.8, c, 0.95, LEAF)
def cypress(K, S): s = K.R.uniform(0.8, 1.15); trunk(K, 0.5, 0.1); K.drum(0, 0, 0.35, 1.3 * s, 0.32, 0.46, '#3f7a3c', 6, 0, TWIG, 0.08, False); K.drum(0, 0, 1.3 * s, 3.9 * s, 0.46, 0, '#478643', 6, 0, LEAF, 0.08)
def pine(K, S):                                       # the umbrella pines of Rome
    s = K.R.uniform(0.9, 1.15); K.bar((0, -0.05, 0), (0.15, 2.7 * s, 0.05), 0.12, '#8a5b3c', 5)
    for x, z, y, r in ((0, 0, 3.0, 1.15), (0.75, 0.3, 2.85, 0.7), (-0.7, -0.2, 2.8, 0.75)): K.ball(x, y * s, z, r, pick(K.R, ['#4f8a3c', '#5b9843']), 0.42, LEAF, 7, 2)
def palm(K, S):
    s = K.R.uniform(0.8, 1.15); h = 3.1 * s; b = K.R.uniform(-0.3, 0.3); P = [(b * t * t, h * t - 0.05, 0) for t in (0, 0.35, 0.7, 1)]
    for a, q, r in zip(P, P[1:], (0.15, 0.13, 0.11)): K.bar(a, q, r, '#a87c50', 5)
    for i in range(8):
        a = i * 0.785 + 0.2; u, w = math.cos(a), math.sin(a); c = pick(K.R, ['#5da243', '#6bb04c', '#4f9340']); x, y, _ = P[-1]; m = (x + u * 0.8, y + 0.28, w * 0.8); e = (x + u * 1.5, y - 0.45, w * 1.5); l, r_ = (m[0] - w * 0.2, m[1] - 0.08, m[2] + u * 0.2), (m[0] + w * 0.2, m[1] - 0.08, m[2] - u * 0.2)
        for A, B, C in (((x, y, 0), l, m), ((x, y, 0), m, r_), (l, e, m), (m, e, r_)): K.tri(A, B, C, c, LEAF); K.tri(A, C, B, c, LEAF)
    for i in range(3): K.ball(P[-1][0] + 0.16 * math.cos(i * 2.1), h - 0.18, 0.16 * math.sin(i * 2.1), 0.1, '#c9772f', n=4, rows=1)
def blossom_tree(K, S): c = pick(K.R, S['bloom']); K.bar((0, -0.05, 0), (0.12, 1.4, 0), 0.12, DARK, 5); K.bar((0.1, 1.3, 0), (-0.45, 2.0, 0.2), 0.07, DARK); K.ball(0.25, 2.35, -0.1, 0.95, c, 0.8, LEAF, 7); K.ball(-0.6, 2.2, 0.25, 0.62, c, 0.8, LEAF)
def fir(K, S):
    s = K.R.uniform(0.75, 1.15); trunk(K, 0.5, 0.12)
    for y, h, r in ((0.35, 1.2, 0.95), (1.05, 1.15, 0.75), (1.75, 1.25, 0.52)): K.drum(0, 0, y * s, (y + h) * s, r * s, 0, pick(K.R, ['#3f7d46', '#478a4c', '#387240']), 7, K.R.uniform(0, 1), TWIG, 0.07)
def birch(K, S):
    trunk(K, 2.0, 0.1, '#ece8dc'); [K.box(-0.1, y, -0.09, 0.1, y + 0.06, 0.1, '#4a4540') for y in (0.5, 1.0, 1.45)]; K.ball(0, 2.5, 0, 0.85, '#94c750', 1.25, LEAF, 6)
def bamboo(K, S):
    for i in range(9):
        a, r = i * 2.4, 0.16 * math.sqrt(i); x, z = math.cos(a) * r, math.sin(a) * r; h = K.R.uniform(1.9, 2.9); e = (x * 1.5, h, z * 1.5); K.bar((x, -0.05, z), e, 0.045, pick(K.R, ['#8dbb55', '#a3c763', '#7aa94a']), 3)
        for k in (0.75, 1.0): K.ball(x * (1 + .5 * k), h * k, z * (1 + .5 * k), 0.26, pick(K.R, ['#7cba4d', '#8cc75a']), 0.6, LEAF, 4, 1)
def shrub(K, S): r = K.R.uniform(0.28, 0.45); K.ball(0, r * 0.65, 0, r, pick(K.R, S['leaf']), 0.85, TWIG, 5, 2)
def bush_bloom(K, S):
    r = K.R.uniform(0.3, 0.42); K.ball(0, r * 0.65, 0, r, pick(K.R, S['leaf']), 0.85, TWIG, 5, 2); c = pick(K.R, S['flower'])
    for i in range(5): a = i * 2.4; K.bloom(math.cos(a) * r * 0.68, r * (0.95 + 0.12 * (i % 3)), math.sin(a) * r * 0.68, 0.11, c)
def flowers(K, S, n=3, c=None):
    c = c or pick(K.R, S['flower'])
    for i in range(n):
        a = i * 2.4 + K.R.uniform(0, 6); r = 0.13 * math.sqrt(i); x, z, h = math.cos(a) * r, math.sin(a) * r, K.R.uniform(0.2, 0.32); K.drum(x, z, 0, h * 0.8, 0.07, 0, pick(K.R, GREEN), 3, a, TWIG, 0, False); K.bloom(x, h, z, 0.1, c)
def rock(K, S): r = K.R.uniform(0.2, 0.42); K.ball(0, r * 0.25, 0, r, pick(K.R, S['rock']), 0.7, n=5, rows=2, rough=0.22, vary=0.12)
def pot(K, S, what=None): K.drum(0, 0, 0, 0.36, 0.17, 0.25, S['pot'], 6); K.drum(0, 0, 0.36, 0.42, 0.28, 0.28, S['pot'], 6); (what or (lambda: K.ball(0, 0.72, 0, 0.33, pick(K.R, S['leaf']), 1, TWIG, 6, 2)))()
def lemon(K, S): pot(K, S, lambda: (K.bar((0, 0.4, 0), (0, 0.9, 0), 0.04, DARK, 3), K.ball(0, 1.15, 0, 0.4, '#5c9c3c', 1, TWIG, 6, 2), [K.ball(0.36 * math.cos(i * 1.6), 1.0 + 0.1 * (i % 3), 0.36 * math.sin(i * 1.6), 0.07, '#ffd23e', n=4, rows=1) for i in range(4)]))

# ---------------------------------------------------------------- things to do and to look at: drawn around the origin, front to +z
def bench(K, S, x=0, z=0, turn=0):
    c = S['wood']; f = (lambda a, b, d: (x + a * math.cos(turn) + d * math.sin(turn), b, z - a * math.sin(turn) + d * math.cos(turn)))
    for d in (-0.12, 0.06): K.solid([[f(-.7, .36, d), f(.7, .36, d), f(.7, .36, d + .15), f(-.7, .36, d + .15)], [f(-.7, .31, d + .15), f(.7, .31, d + .15), f(.7, .36, d + .15), f(-.7, .36, d + .15)], [f(-.7, .3, d), f(.7, .3, d), f(.7, .3, d + .15), f(-.7, .3, d + .15)]], c)
    for h in (0.5, 0.68): K.solid([[f(-.7, h, -.2), f(.7, h, -.2), f(.7, h + .13, -.24), f(-.7, h + .13, -.24)], [f(-.7, h, -.25), f(.7, h, -.25), f(.7, h + .13, -.29), f(-.7, h + .13, -.29)]], c)
    for a in (-.52, .52): K.solid([[f(a - .04, 0, -.2), f(a + .04, 0, -.2), f(a + .04, .8, -.27), f(a - .04, .8, -.27)], [f(a - .04, 0, .16), f(a + .04, 0, .16), f(a + .04, .34, .16), f(a - .04, .34, .16)], [f(a - .04, 0, -.22), f(a - .04, 0, .16), f(a - .04, .34, .16), f(a - .04, .34, -.22)]], IRON)
def basin(K, S, r, h, water='#4fb6e0'):
    K.drum(0, 0, -0.05, h, r + 0.05, r, S['stone'], 10, lid=False); a = [i * 2 * math.pi / 10 for i in range(10)]
    P = lambda k, q, y: (math.cos(q) * k, y, math.sin(q) * k)
    for i in range(10):
        p, q = a[i], a[(i + 1) % 10]; K.tri(P(r, p, h), P(r - .16, q, h), P(r, q, h), S['light']); K.tri(P(r, p, h), P(r - .16, p, h), P(r - .16, q, h), S['light']); K.tri(P(r - .16, p, h), P(r - .16, q, h - .1), P(r - .16, q, h), S['stone']); K.tri(P(r - .16, p, h), P(r - .16, p, h - .1), P(r - .16, q, h - .1), S['stone'])
        m = (r - .16) * 0.55; k = [1 + K.R.uniform(-.13, .13) for _ in range(3)]; c = rgb(water); s = lambda j: tuple(min(1, v * k[j]) for v in c); j = (p + q) / 2
        K.tri(P(r - .16, p, h - .1), P(m, j, h - .08), P(r - .16, q, h - .1), s(0)); K.tri(P(r - .16, q, h - .1), P(m, j, h - .08), P(m, j + .628, h - .08), s(1)); K.tri((0, h - .07, 0), P(m, j + .628, h - .08), P(m, j, h - .08), s(2))
def jet(K, y, h): K.drum(0, 0, y, y + h, 0.035, 0.05, '#dff5ff', 4, lid=False); K.drum(0, 0, y + h * .75, y + h, 0.05, 0.2, '#eefaff', 5, sway=TWIG); [K.ball(.3 * math.cos(i * 1.26), y + h * .45, .3 * math.sin(i * 1.26), .05, '#eefaff', n=4, rows=1) for i in range(5)]
def fountain(K, S): basin(K, S, 1.35, 0.42); K.drum(0, 0, 0.2, 0.85, 0.2, 0.13, S['light'], 6); K.drum(0, 0, 0.85, 1.0, 0.18, 0.55, S['light'], 8, lid=False); K.drum(0, 0, 0.96, 0.97, 0.5, 0.5, '#7fd0f0', 8); jet(K, 0.97, 0.5)
def trough(K, S): K.box(-.95, 0, -.35, .95, .5, .35, S['wood']); K.box(-.85, .47, -.26, .85, .51, .26, '#6cc6ea'); K.box(-.1, 0, -.62, .1, 1.3, -.42, DARK); K.bar((0, 1.0, -.45), (0, .95, -.05), .05, IRON); K.bar((0, .95, -.06), (0, .5, -.02), .03, '#dff5ff', 3); K.ball(0, 1.42, -.52, .16, pick(K.R, S['flower']), n=5, rows=2)
def statue(K, S):
    K.box(-.42, 0, -.42, .42, .14, .42, S['light']); K.box(-.32, .14, -.32, .32, .82, .32, S['stone']); K.box(-.38, .82, -.38, .38, .92, .38, S['light']); c = S.get('bronze', '#5e9c86')
    K.drum(0, 0, .92, 1.5, .23, .13, c, 6); K.drum(0, 0, 1.4, 1.75, .15, .2, c, 6); K.ball(0, 1.95, 0, .13, c, 1.15, n=5, rows=2, rough=.03); K.bar((.18, 1.7, 0), (.45, 2.1, .1), .05, c); K.bar((-.18, 1.7, 0), (-.3, 1.35, .15), .05, c)
def morris(K, S): K.drum(0, 0, 0, .25, .52, .5, '#24543f', 10); K.drum(0, 0, .25, 1.75, .45, .45, '#f0e6cf', 10, lid=False); K.drum(0, 0, 1.75, 1.95, .56, .6, '#24543f', 10, lid=False); K.drum(0, 0, 1.95, 2.45, .6, .12, '#2f6b50', 10, vary=.05); K.ball(0, 2.53, 0, .1, '#e8b63c', n=5, rows=2); [K.solid([[(math.cos(a - .28) * .47, y, math.sin(a - .28) * .47), (math.cos(a + .28) * .47, y, math.sin(a + .28) * .47), (math.cos(a + .28) * .47, y + h, math.sin(a + .28) * .47), (math.cos(a - .28) * .47, y + h, math.sin(a - .28) * .47)], [(0, y, 0)] * 3], c) for a, y, h, c in ((.6, .45, 1.1, '#d4434a'), (1.9, .5, .9, '#3c6fc4'), (3.1, .45, 1.1, '#f0b43c'), (4.4, .6, .8, '#3f9a78'), (5.5, .45, 1.1, '#a5509c'))]
def boules(K, S):
    for a, b in (((-2.1, -1.05), (2.1, -.95)), ((-2.1, .95), (2.1, 1.05)), ((-2.1, -.95), (-2.0, .95)), ((2.0, -.95), (2.1, .95))): K.box(a[0], 0, a[1], b[0], .14, b[1], S['wood'])
    for i, (x, z) in enumerate(((.9, .2), (1.15, -.15), (.7, -.35), (1.35, .3), (-.3, .1), (.35, .45))): K.ball(x, .1, z, .075, ('#aeb6c2', '#6f7886')[i % 2], n=5, rows=2, rough=0, vary=.05)
    K.ball(1.05, .07, .08, .04, '#e8553c', n=4, rows=1); bench(K, S, 0, -1.35)
def chess(K, S):
    for x in (-.95, .95):
        K.drum(x, 0, 0, .62, .1, .1, S['stone'], 6); K.box(x - .36, .62, -.36, x + .36, .69, .36, S['light']); 
        for i in range(4):
            for j in range(4):
                if (i + j) % 2: a, b = x - .28 + i * .14, -.28 + j * .14; K.tri((a, .697, b), (a, .697, b + .14), (a + .14, .697, b + .14), '#3b4658'); K.tri((a, .697, b), (a + .14, .697, b + .14), (a + .14, .697, b), '#3b4658')
        for i in range(5): K.drum(x + K.R.uniform(-.25, .25), K.R.uniform(-.25, .25), .69, .82, .035, .015, ('#f7f1e2', '#2c3342')[i % 2], 4)
        for z in (-.68, .68): K.drum(x, z, 0, .38, .17, .19, S['wood'], 6)
def bikes(K, S):
    for i in range(4):
        x = -.9 + i * .6; c = pick(K.R, ['#d4434a', '#3c8fc4', '#4fae6a', '#f0b43c', '#e8e4da']); K.solid([[(x - .02, 0, -.5), (x - .02, .5, -.5), (x - .02, .5, -.15), (x - .02, 0, -.15)], [(x + .02, 0, -.5), (x + .02, .5, -.5), (x + .02, .5, -.15), (x + .02, 0, -.15)]], '#8b96a6')
        for z in (-.42, .42):
            r = .27; w = [(x, r + math.sin(a) * r, z + math.cos(a) * r) for a in (k * .785 for k in range(8))]
            for k in range(8): p, q = w[k], w[(k + 1) % 8]; e = lambda u, s: (x + s, r + (u[1] - r) * .78, z + (u[2] - z) * .78); K.solid([[(x + s, p[1], p[2]), (x + s, q[1], q[2]), e(q, s), e(p, s)] for s in (-.025, .025)], IRON)
        for a, b in (((x, .27, -.42), (x, .62, -.12)), ((x, .62, -.12), (x, .62, .3)), ((x, .62, .3), (x, .27, .42)), ((x, .3, 0), (x, .62, .3)), ((x, .3, 0), (x, .62, -.12))): K.bar(a, b, .03, c, 3)
        K.box(x - .06, .7, -.24, x + .06, .76, .0, DARK); K.bar((x - .2, .82, .3), (x + .2, .82, .3), .02, IRON, 3); K.bar((x, .6, .3), (x, .82, .3), .02, IRON, 3)
def playground(K, S):
    a, b = '#e8553c', '#3c8fc4'      # a slide with a small tower, and a swing
    for x in (-1.75, -.95):
        for z in (-.4, .4): K.bar((x, 0, z), (x, 1.75, z), .05, S['wood'])
    K.box(-1.8, .85, -.45, -.9, .92, .45, '#f0b43c', True); K.solid([[(-1.9, 1.7, -.55), (-.8, 1.7, -.55), (-1.35, 2.2, 0)], [(-1.9, 1.7, .55), (-.8, 1.7, .55), (-1.35, 2.2, 0)], [(-1.9, 1.7, -.55), (-1.9, 1.7, .55), (-1.35, 2.2, 0)], [(-.8, 1.7, -.55), (-.8, 1.7, .55), (-1.35, 2.2, 0)]], a, vary=.06)
    K.solid([[(-.9, .9, -.25), (-.9, .9, .25), (.35, .1, .25), (.35, .1, -.25)], [(-.9, .82, -.25), (-.9, .82, .25), (.35, .04, .25), (.35, .04, -.25)], [(-.9, .82, .25), (-.9, 1.02, .25), (.35, .2, .25), (.35, .04, .25)], [(-.9, .82, -.25), (-.9, 1.02, -.25), (.35, .2, -.25), (.35, .04, -.25)]], b)
    for i in range(3): K.bar((-1.82 - .1 * (2 - i), .2 + i * .28, -.3), (-1.82 - .1 * (2 - i), .2 + i * .28, .3), .03, IRON, 3)
    for x in (.8, 2.1): K.bar((x, 0, -.55), (x, 1.7, 0), .045, a); K.bar((x, 0, .55), (x, 1.7, 0), .045, a)
    K.bar((.75, 1.7, 0), (2.15, 1.7, 0), .045, a)
    for x in (1.15, 1.7): K.box(x - .17, .4, -.09, x + .17, .45, .09, '#2f3a4a', True); [K.bar((x + d, .45, 0), (x + d, 1.68, 0), .012, '#8b96a6', 3) for d in (-.14, .14)]
def pergola(K, S):
    for x in (-1.2, 1.2):
        for z in (-.7, .7): K.box(x - .07, 0, z - .07, x + .07, 1.95, z + .07, S['light'])
    for z in (-.7, .7): K.box(-1.45, 1.95, z - .06, 1.45, 2.07, z + .06, S['wood'])
    for i in range(6): x = -1.25 + i * .5; K.box(x - .04, 2.07, -1, x + .04, 2.15, 1, S['wood'])
    for i in range(7): K.ball(-1.2 + .4 * i, 2.15 + .06 * (i % 2), (-.65, .6, .1)[i % 3], .34, pick(K.R, [*S['leaf'], pick(K.R, S['bloom'])]), .5, TWIG, 5, 2)
    bench(K, S, 0, -.35)
def table(K, S):
    c = pick(K.R, S['cloth']); K.drum(0, 0, 0, .55, .05, .05, IRON, 4); K.drum(0, 0, .55, .6, .42, .42, S['light'], 8); K.bar((0, .6, 0), (0, 1.85, 0), .035, S['wood'], 4); n = 8; a = [i * 2 * math.pi / n for i in range(n)]
    for i in range(n):
        p, q = a[i], a[(i + 1) % n]; A, B, T = (math.cos(p) * 1.05, 1.62, math.sin(p) * 1.05), (math.cos(q) * 1.05, 1.62, math.sin(q) * 1.05), (0, 2.02, 0); k = c if i % 2 else '#fbf6ea'; K.tri(A, T, B, k, TWIG); K.tri(A, B, T, k, TWIG)
    for t in (0.4, 2.5, 4.6): x, z = math.cos(t) * .72, math.sin(t) * .72; K.box(x - .16, 0, z - .16, x + .16, .34, z + .16, S['wood']); K.box(x + math.cos(t) * .13 - .05, .34, z + math.sin(t) * .13 - .05, x + math.cos(t) * .13 + .05, .72, z + math.sin(t) * .13 + .05, S['wood'])
def books(K, S): K.box(-.85, 0, -.3, .85, .62, .3, '#24543f'); K.box(-.95, .62, -.36, .95, .7, .36, '#2f6b50'); K.solid([[(-.95, .7, -.36), (.95, .7, -.36), (.95, 1.45, -.5), (-.95, 1.45, -.5)], [(-.95, .7, -.44), (.95, .7, -.44), (.95, 1.45, -.56), (-.95, 1.45, -.56)]], '#24543f'); [K.box(-.86 + i * .145, .7, z, -.74 + i * .145, .7 + K.R.uniform(.16, .27), z + .16, pick(K.R, ['#d4434a', '#3c6fc4', '#f0b43c', '#f4ecd8', '#3f9a78', '#7a4a9c'])) for i in range(12) for z in (-.26, .06)]
def flower_cart(K, S):
    K.box(-.7, .4, -.38, .7, .62, .38, S['wood'], True); [K.drum(x, z, 0, .4, .04, .04, DARK, 4) for x in (-.6, .6) for z in (-.3, .3)]
    for x in (-.5, 0, .5):
        for z in (-.2, .18): K.drum(x, z, .62, .82, .11, .15, S['pot'], 5); K.ball(x, .95, z, .19, pick(K.R, S['flower']), .8, TWIG, 5, 2)
    for x in (-.66, .66): K.bar((x, .6, -.34), (x, 1.75, -.34), .035, S['wood']); K.bar((x, .6, .34), (x, 1.6, .34), .035, S['wood'])
    c = S['cloth'][0]; [K.solid([[(-.85 + i * .34, 1.78, -.5), (-.51 + i * .34, 1.78, -.5), (-.51 + i * .34, 1.52, .55), (-.85 + i * .34, 1.52, .55)], [(-.85 + i * .34, 1.75, -.5), (-.51 + i * .34, 1.75, -.5), (-.51 + i * .34, 1.49, .55), (-.85 + i * .34, 1.49, .55)]], c if i % 2 else '#fbf6ea') for i in range(5)]
def ruin(K, S):
    for x, z, h in ((-.9, 0, 1.9), (0, .1, .8), (.95, -.1, 1.35)):
        K.box(x - .28, 0, z - .28, x + .28, .14, z + .28, S['light']); K.drum(x, z, .14, h, .2, .18, S['stone'], 8, vary=.05)
        if h > 1.8: K.box(x - .27, h, z - .27, x + .27, h + .16, z + .27, S['light'])
    K.bar((.1, .17, .75), (1.0, .17, .55), .17, S['stone'], 7); K.ball(-.45, .12, .7, .22, S['stone'], .7, n=5, rows=2, rough=.25)
def scooters(K, S):
    for i in range(3):
        x = -.65 + i * .65; c = pick(K.R, ['#4fb6a8', '#e8553c', '#f4ecd8', '#f0c04c'])
        for z in (-.38, .42): K.solid([[(x + s, .14 + .14 * math.sin(a), z + .14 * math.cos(a)) for a in (k * 1.047 for k in range(6))] for s in (-.04, .04)], '#2c3342')
        K.box(x - .13, .2, -.58, x + .13, .5, -.08, c, True); K.box(x - .1, .5, -.55, x + .1, .58, -.05, DARK); K.box(x - .12, .2, -.1, x + .12, .26, .3, c, True); K.solid([[(x - .15, .2, .3), (x + .15, .2, .3), (x + .12, .78, .22), (x - .12, .78, .22)], [(x - .15, .2, .36), (x + .15, .2, .36), (x + .12, .78, .28), (x - .12, .78, .28)]], c); K.bar((x - .22, .84, .24), (x + .22, .84, .24), .025, IRON, 3); K.ball(x, .8, .3, .07, '#fff3c4', n=4, rows=1)
def jars(K, S):
    for x, z, s in ((0, 0, 1), (.5, .2, .75), (-.45, .28, .8), (.15, -.5, .65)): c = pick(K.R, S['clay']); K.drum(x, z, 0, .34 * s, .13 * s, .3 * s, c, 7, lid=False); K.drum(x, z, .34 * s, .62 * s, .3 * s, .11 * s, c, 7, lid=False); K.drum(x, z, .62 * s, .76 * s, .11 * s, .15 * s, c, 7)
def spices(K, S):
    K.box(-1.05, 0, -.45, 1.05, .1, .45, '#b5673a')
    for i in range(6): x, z = -.7 + (i % 3) * .7, -.2 + (i // 3) * .42; K.drum(x, z, .1, .36, .17, .21, '#d9bd8a', 7, lid=False); K.drum(x, z, .33, .55, .2, 0, ('#d8472f', '#f0a42c', '#8fae3c', '#7a3a24', '#f4d24c', '#b5483c')[i], 7)
def carpets(K, S):
    for x in (-1.1, 1.1): K.bar((x, 0, 0), (x, 1.5, 0), .05, WOOD)
    K.bar((-1.2, 1.5, 0), (1.2, 1.5, 0), .045, WOOD)
    for i, c in enumerate(('#b5312f', '#2c6f9c', '#d98a2c')):
        x = -.72 + i * .72; f = lambda a, y0, y1, w, k: K.solid([[(a - w, y0, .06), (a + w, y0, .06), (a + w, y1, .06), (a - w, y1, .06)], [(a - w, y0, -.06), (a + w, y0, -.06), (a + w, y1, -.06), (a - w, y1, -.06)]], k); f(x, .25, 1.54, .31, c); 
        for s in (-1, 1): K.solid([[(x - .22, .4, .07 * s), (x + .22, .4, .07 * s), (x, .9, .07 * s)], [(x - .22, 1.4, .07 * s), (x + .22, 1.4, .07 * s), (x, .9, .07 * s)], [(x, .9, 0)] * 3], '#f4d9a4')
    K.box(-.9, 0, .5, .1, .06, 1.1, '#b5312f'); K.bar((.35, .1, .7), (1.0, .1, .75), .1, '#2c6f9c', 6)
def tent(K, S):
    P = [(-1.3, -1), (1.3, -1), (1.3, 1), (-1.3, 1)]; [K.bar((x, 0, z), (x, 1.45, z), .045, WOOD) for x, z in P]; c = S['cloth']
    for i in range(4):
        a, b = P[i], P[(i + 1) % 4]; m = ((a[0] + b[0]) / 2, 1.4, (a[1] + b[1]) / 2); T = (0, 2.25, 0); A, B = (a[0] * 1.1, 1.42, a[1] * 1.1), (b[0] * 1.1, 1.42, b[1] * 1.1)
        for p, q, k in ((A, m, c[0]), (m, B, c[1])): K.tri(p, T, q, k, TWIG); K.tri(p, q, T, k, TWIG)
    K.box(-1.1, 0, -.8, 1.1, .05, .8, '#b5312f'); [K.box(x - .22, .05, z - .22, x + .22, .24, z + .22, k) for x, z, k in ((-.8, -.5, '#f0a42c'), (.8, -.5, '#2c8fa8'), (-.8, .4, '#2c8fa8'), (.8, .4, '#f0a42c'))]; K.drum(0, 0, .05, .25, .3, .3, '#d9a441', 8); K.drum(0, 0, .25, .42, .09, .05, '#c9d2dc', 6)
def camel(K, S):                                     # lies in the shade and chews
    c = '#d2a062'; K.ball(0, .38, 0, .5, c, .72, n=7, rows=3, rough=.05); K.ball(0, .8, -.05, .26, c, .9, n=6, rows=2, rough=.05); K.bar((.4, .45, 0), (.78, .95, 0), .1, c, 5); K.ball(.92, 1.03, 0, .15, c, .75, n=5, rows=2, rough=.03); K.box(-.28, .62, -.42, .24, .7, .42, '#b5312f'); K.box(-.2, .7, -.43, -.1, .73, .43, '#f0c04c'); [K.box(x - .22, 0, z - .07, x + .22, .13, z + .07, '#c08e52') for x in (-.3, .3) for z in (-.38, .38)]; [K.solid([[(.86, 1.12, s * .07), (.92, 1.12, s * .07), (.88, 1.26, s * .1)], [(.86, 1.12, s * .1), (.92, 1.12, s * .1), (.88, 1.26, s * .1)]], c) for s in (-1, 1)]
def well(K, S): basin(K, S, .62, .6); [K.box(x - .06, 0, -.06, x + .06, 1.7, .06, S['wood']) for x in (-.62, .62)]; K.bar((-.62, 1.3, 0), (.62, 1.3, 0), .05, DARK); K.bar((0, 1.3, 0), (0, .9, 0), .015, '#d9bd8a', 3); K.drum(0, 0, .72, .92, .1, .13, S['wood'], 6); [K.solid([[(-.85, 1.6, s * .62), (.85, 1.6, s * .62), (.85, 2.1, 0), (-.85, 2.1, 0)], [(-.85, 1.55, s * .62), (.85, 1.55, s * .62), (.85, 2.05, 0), (-.85, 2.05, 0)]], S['roof'], vary=.04) for s in (-1, 1)]
def zen(K, S):                                       # raked gravel with rocks
    n = 18; c = rgb('#efe9da')
    for j, r in enumerate((1.75, 1.45, 1.15, .85)):
        for i in range(n):
            a, b = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n; k = (1.0, .93)[j % 2]; q = tuple(v * k for v in c); P = lambda t, e: (math.cos(t) * e * 1.15, .055, math.sin(t) * e * .8); lo = r - .3 if j < 3 else 0
            K.tri(P(a, r), P(b, lo) if lo else (0, .055, 0), P(b, r), q)
            if lo: K.tri(P(a, r), P(a, lo), P(b, lo), q)
    for x, z, r in ((-.35, .05, .42), (.3, -.15, .28), (.05, .35, .18), (1.15, .3, .24)): K.ball(x, r * .45, z, r, pick(K.R, S['rock']), 1.05, n=5, rows=2, rough=.2, vary=.12)
    K.ball(-.8, .05, .3, .24, '#7ab04c', .35, n=6, rows=1)
def lantern(K, S): c = '#a9aca6'; K.drum(0, 0, 0, .12, .34, .3, c, 6); K.drum(0, 0, .12, .72, .12, .1, c, 6); K.drum(0, 0, .72, .82, .16, .3, c, 6); K.drum(0, 0, .82, 1.08, .19, .19, '#ffe3a0', 6, lid=False); K.drum(0, 0, 1.08, 1.34, .44, .08, c, 6, vary=.05); K.ball(0, 1.4, 0, .08, c, n=5, rows=1)
def pond(K, S):
    P = [(math.cos(a) * r * 1.7, math.sin(a) * r * 1.15) for a, r in ((i * .5236, (1, .92, 1.02, .85, .95, 1.03, .9, 1, .88, 1.02, .94, .98)[i]) for i in range(12))]
    for i in range(12):
        a, b = P[i], P[(i + 1) % 12]; m = .5; k = 1 + K.R.uniform(-.13, .13), 1 + K.R.uniform(-.13, .13), 1 + K.R.uniform(-.13, .13); c = lambda j: tuple(min(1, v * k[j]) for v in rgb('#4fb0cf')); A, B, C, D = (a[0], .05, a[1]), (b[0], .05, b[1]), (b[0] * m, .06, b[1] * m), (a[0] * m, .06, a[1] * m)
        K.tri(A, D, B, c(0)); K.tri(B, D, C, c(1)); K.tri((0, .06, 0), C, D, c(2))
        K.ball(a[0] * 1.05, .06, a[1] * 1.05, K.R.uniform(.14, .26), pick(K.R, S['rock']), .7, n=5, rows=1, rough=.2, vary=.1)
    for x, z, t in ((-.5, .2, .4), (.45, -.3, 2.2), (.1, .45, 3.5)): u, w = math.cos(t), math.sin(t); K.tri((x + u * .2, .075, z + w * .2), (x - u * .1 + w * .07, .075, z - w * .1 - u * .07), (x - u * .1 - w * .07, .075, z - w * .1 + u * .07), pick(K.R, S.get('fish', ['#f08a3c', '#fbf3e4'])))
    for x, z in ((.9, .15), (-.95, -.25), (.75, .4)): K.drum(x, z, .06, .08, .17, .17, '#6fb048', 7); K.ball(x, .13, z, .06, '#f7b7cf', n=4, rows=1)
def tea(K, S): K.box(-.9, 0, -.45, .9, .34, .45, S['wood']); K.box(-.95, .34, -.5, .95, .39, .5, '#c8322f'); K.bar((-.6, 0, -.65), (-.6, 2.0, -.65), .04, S['wood']); n = 10; [(K.tri(A, (-.6, 2.12, -.65), B, '#d8413c' if i % 2 else '#c8322f', TWIG), K.tri(A, B, (-.6, 2.12, -.65), '#a82a28', TWIG)) for i in range(n) for A, B in [((-.6 + 1.15 * math.cos(i * .6283), 1.75, -.65 + 1.15 * math.sin(i * .6283)), (-.6 + 1.15 * math.cos((i + 1) * .6283), 1.75, -.65 + 1.15 * math.sin((i + 1) * .6283)))]]; K.drum(.3, .05, .39, .5, .1, .08, '#4a6f5c', 6); [K.drum(x, z, .39, .45, .04, .055, '#f7f1e2', 5) for x, z in ((.05, .2), (.55, .2))]
def torii(K, S): c = '#d8413c'; [K.drum(x, 0, 0, 1.75, .09, .08, c, 6) for x in (-.7, .7)]; K.box(-.9, 1.35, -.06, .9, 1.47, .06, c, True); K.box(-1.1, 1.75, -.1, 1.1, 1.9, .1, c, True); K.box(-1.2, 1.9, -.13, 1.2, 1.97, .13, '#3a3f48'); [K.box(x - .13, 0, -.13, x + .13, .12, .13, '#3a3f48') for x in (-.7, .7)]
def woodpile(K, S):
    for j in range(4):
        for i in range(6 - (j == 3)): x = -.75 + i * .3 + (.15 if j == 3 else 0); K.bar((x, .15 + j * .27, -.4), (x, .15 + j * .27, .4), .145, '#a06a3c', 6); K.solid([[(x + .13 * math.cos(q), .15 + j * .27 + .13 * math.sin(q), .405) for q in (k * 1.047 for k in range(6))], [(x, .15 + j * .27, .3)] * 3], '#e6c48f')
    [K.solid([[(-1, 1.45, -.55), (1, 1.45, -.55), (1, 1.22, .6), (-1, 1.22, .6)], [(-1, 1.4, -.55), (1, 1.4, -.55), (1, 1.17, .6), (-1, 1.17, .6)]], S['roof'])]; [K.box(x - .04, 0, z - .04, x + .04, 1.3, z + .04, DARK) for x in (-.95, .95) for z in (-.45, .45)]
def hay(K, S): [K.solid([[(x + .38 * math.cos(q), y + .38 * math.sin(q), s) for q in (k * .785 for k in range(8))] for s in (z - .32, z + .32)] + [[(x + .38 * math.cos(k * .785), y + .38 * math.sin(k * .785), z - .32), (x + .38 * math.cos(k * .785 + .785), y + .38 * math.sin(k * .785 + .785), z - .32), (x + .38 * math.cos(k * .785 + .785), y + .38 * math.sin(k * .785 + .785), z + .32), (x + .38 * math.cos(k * .785), y + .38 * math.sin(k * .785), z + .32)] for k in range(8)], '#e5c65c', vary=.06) for x, y, z in ((-.42, .38, 0), (.42, .38, .1), (0, 1.02, .05))]
def rocks(K, S): [K.ball(x, r * .3, z, r, pick(K.R, S['rock']), .8, n=6, rows=2, rough=.2, vary=.12) for x, z, r in ((0, 0, .6), (.65, .2, .4), (-.5, .4, .3), (.2, -.55, .32))]; [flowers_at(K, S, x, z) for x, z in ((.1, .65), (-.75, -.1), (.75, -.4))]
def flowers_at(K, S, x, z):
    c = pick(K.R, S['flower'])
    for i in range(3): a = i * 2.1; K.drum(x + .1 * math.cos(a), z + .1 * math.sin(a), 0, .2, .06, 0, pick(K.R, GREEN), 3, a, TWIG, 0, False); K.bloom(x + .1 * math.cos(a), .26, z + .1 * math.sin(a), .09, c)
def rosette(K, S):                                   # a round bed in rings of colour
    c = [pick(K.R, S['flower']) for _ in range(3)]; K.drum(0, 0, -.02, .12, 1.15, 1.1, S['light'], 12); K.drum(0, 0, .12, .16, 1.0, .95, '#7a5233', 12)
    for j, (r, n) in enumerate(((.8, 14), (.5, 9), (.22, 4))): [K.bloom(r * math.cos(i * 2 * math.pi / n + j), .3 + .05 * j, r * math.sin(i * 2 * math.pi / n + j), .15, c[j]) for i in range(n)]
    K.ball(0, .5, 0, .24, pick(K.R, S['leaf']), 1.1, TWIG, 6, 2)

# name: (radius it needs, how it is drawn)
THINGS = dict(fountain=(1.75, fountain), statue=(.9, statue), morris=(.85, morris), boules=(2.35, boules), chess=(1.5, chess), bikes=(1.25, bikes), playground=(2.4, playground), pergola=(1.65, pergola), table=(1.2, table), books=(1.05, books), flower_cart=(1.0, flower_cart), trough=(1.1, trough),
              ruin=(1.45, ruin), scooters=(1.05, scooters), jars=(.85, jars), spices=(1.2, spices), carpets=(1.4, carpets), tent=(1.75, tent), camel=(1.1, camel), well=(1.0, well), zen=(2.05, zen), lantern=(.5, lantern), pond=(2.0, pond), tea=(1.35, tea), torii=(1.2, torii), woodpile=(1.15, woodpile), hay=(1.0, hay), rocks=(1.0, rocks), rosette=(1.3, rosette), seat=(.95, bench))
BASE = dict(wood='#a4703f', stone='#cdbd9f', light='#eadfc8', leaf=['#6fb048', '#5f9f3e', '#83bd55'], bloom=['#f7b7cf', '#fbdbe6'], flower=['#e8475c', '#ffd23e', '#ffffff', '#e58ad0', '#8a7be0'], rock=['#a7a49a', '#8f8d86', '#bcb6a8'], pot='#c46a3c', cloth=['#d4434a', '#2f6b50', '#3c6fc4'], roof='#8a4b34', rim='#e6dbc6', lawn='#7fb548', gravel='#e2cda0')
STYLE = {
    'paris': dict(trees=[round_tree, round_tree, two_ball, cypress, blossom_tree], lawn_things=['fountain', 'rosette', 'statue', 'seat', 'pergola', 'rosette', 'playground', 'seat'], hard_things=['boules', 'chess', 'morris', 'bikes', 'books', 'table', 'flower_cart', 'table', 'morris', 'seat'], small=[shrub, bush_bloom, bush_bloom, flowers, flowers], hedge='#4f8f3a', hard=0.4),
    'rome': dict(trees=[pine, cypress, pine, round_tree], lawn_things=['ruin', 'fountain', 'rosette', 'seat', 'statue', 'ruin', 'pergola'], hard_things=['scooters', 'table', 'jars', 'well', 'table', 'flower_cart', 'seat', 'jars'], small=[lemon, shrub, bush_bloom, flowers, rock], hedge='#5b8f3c', hard=0.45, stone='#d9c08f', light='#f2e2bd', gravel='#e8c98d', lawn='#93b84e', rim='#ecd9af', clay=['#c46a3c', '#d98a55', '#a9573a'], flower=['#e8475c', '#ff8a3c', '#ffffff', '#e05aa8']),
    'cairo': dict(trees=[palm, palm, palm, round_tree], lawn_things=['well', 'seat', 'fountain', 'camel', 'jars'], hard_things=['tent', 'spices', 'carpets', 'camel', 'jars', 'table', 'well', 'jars'], small=[shrub, pot, bush_bloom, rock], hedge='#6fa045', hard=0.75, stone='#d8b170', light='#f0d9a4', gravel='#edcd93', lawn='#a3ba55', rim='#e9cc93', rock=['#cda56a', '#b98f57', '#dcb87e'], clay=['#c46a3c', '#d98a55', '#e2b071'], cloth=['#b5312f', '#f4e2b8', '#2c8fa8'], flower=['#e8475c', '#ff8a3c', '#e05aa8']),
    'kyoto': dict(trees=[blossom_tree, blossom_tree, bamboo, round_tree, two_ball], lawn_things=['pond', 'lantern', 'tea', 'zen', 'torii', 'lantern', 'rocks'], hard_things=['zen', 'tea', 'lantern', 'bikes', 'zen', 'seat'], small=[shrub, shrub, rock, bush_bloom, bamboo], hedge='#5b9443', hard=0.35, stone='#b4b3aa', light='#d4d2c6', gravel='#e9e3d2', lawn='#86b04e', rim='#c5c3b8', leaf=['#7cb04a', '#d8693c', '#e08a3c', '#5f9f3e'], bloom=['#f7b7cf', '#fbd3e0', '#f29bbd'], flower=['#f29bbd', '#ffffff', '#8a7be0'], pot='#4a6f8c', roof='#4b5560'),
    'gastein': dict(soft=True, trees=[fir], leafy=[birch, round_tree], lawn_things=['seat', 'trough', 'seat', 'playground'], hard_things=['seat'], small=[flowers], hedge='#4f8f45', hard=0, stone='#a9a89c', light='#d5d3c6', gravel='#d6cdb4', lawn='#86c257', rim='#b9b7aa', wood='#8a5a34', cloth=['#c8322f', '#fbf6ea', '#3f7a4c'], pot='#8a5a34', roof='#6b4630', fish=['#7f8d93', '#b98a5c']),
}

# ---------------------------------------------------------------- where there is room
def runs(m): f = m.ravel(); i = np.flatnonzero(np.diff(np.r_[0, f.astype(np.int8), 0])); return [int(x) for a, b in zip(i[::2], i[1::2]) for x in (a, b - a)]

class Room:
    def __init__(self, city, dump, far):
        self.raw = f'{ROOT}/tools/raw/{city}/'; self.D = json.load(open(f'{ROOT}/data/{city}.json', encoding='utf-8')); self.T = json.load(open(f'{ROOT}/data/{city}_streets.json', encoding='utf-8')); self.P = json.load(open(self.raw + 'town.json')); m = self.D['map']
        self.X0, self.Z0 = m['x'] - m['a'] - far, m['z'] - m['b'] - far; self.W, self.H = round(2 * (m['a'] + far) / PX), round(2 * (m['b'] + far) / PX)
        t = np.fromfile(dump + '.bin', np.float32).reshape(-1, 10); names = open(dump + '.txt').read().split(); names = np.array(names); t = t[names[t[:, 9].astype(int)] != 'pockets']; own = ~np.char.startswith(names, 'static')[t[:, 9].astype(int)]; t = t[:, :9].reshape(-1, 3, 3)      # not what an earlier run put there
        g = np.fromfile(self.raw + 'around_ground.bin', np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]; t = np.concatenate([t, g]); own = np.r_[own, np.zeros(len(g), bool)]
        x, z = t[:, :, 0], t[:, :, 2]; near = (x.max(1) > self.X0) & (x.min(1) < self.X0 + self.W * PX) & (z.max(1) > self.Z0) & (z.min(1) < self.Z0 + self.H * PX); t, own = t[near], own[near]; lo, hi = t[:, :, 1].min(1), t[:, :, 1].max(1)
        flat = hi < 0.17; self.level = np.full((self.H, self.W), -9.0, np.float32); im = Image.new('F', (self.W, self.H), -9.0); d = ImageDraw.Draw(im); s = np.flatnonzero(flat & (lo > -0.3) & ~own)
        for i in s[np.argsort(hi[s], kind='stable')]: d.polygon(self.px(t[i][:, (0, 2)]), fill=float(hi[i]))
        self.level = np.asarray(im).copy(); road = self.level > 0.115
        self.solid = self.draw(t[(~flat & (lo < 2.0)) | own & (lo < 2.0)]); self.high = self.draw(t[~flat & (hi > 2.0)])
        homes = []                                        # the houses around the town are drawn many times over: known by their places
        for a in (self.D.get('around') or {}).get('houses', {}).values():
            for i in range(0, len(a), 7):
                x_, z_, ry, w, deep = a[i:i + 5]; c, k = math.cos(ry), math.sin(ry); homes.append([(x_ + u * w * c + v * deep * k, z_ - u * w * k + v * deep * c) for u, v in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))])
        for q in self.D['trees']:
            for i in range(0, len(q['at']), 16):
                a = q['at'][i:i + 16]
                if q['name'].startswith('around'): homes.append([(a[12] + .5 * math.cos(k), a[14] + .5 * math.sin(k)) for k in (0, 2.1, 4.2)])
        for q in homes: self.poly(self.solid, q); self.poly(self.high, q)
        for q in self.P['plots']: self.poly(self.solid, Polygon(q['out']).buffer(.4).exterior.coords)
        off = lambda m_: distance_transform_edt(~m_) * PX; self.off = off
        inside = np.zeros((self.H, self.W), bool); a, b = (round((v - o) / PX) for v, o in ((m['x'] - m['a'], self.X0), (m['z'] - m['b'], self.Z0))); inside[b:self.H - b, a:self.W - a] = True; self.inside = inside
        self.to_road, self.to_solid, self.to_high = off(road), off(self.solid), off(self.high); free = (self.level > -0.2) & ~road & (self.to_solid > 0.5) & (self.to_road > np.where(inside, 2.5, 1.7))
        self.block = ~free; T, D = self.T, self.D; L = T.get('life') or {}
        for w in T['ways'].values(): [self.line(q, .95) for q in w]
        for q in T['errands']: self.line(q, .95)
        for q in L.get('seats', []): self.line(q[6:] + [q[2], q[4]] if len(q) > 7 else [q[2], q[4], q[2], q[4]], .75)
        for q in L.get('calls', []): self.line(q[1:], .75)
        for q in L.get('carts', []) + L.get('stalls', []): self.line([q[0], q[1], *q[3]], 1.2)
        for q in L.get('meet', {}).values(): self.line(q, .8)
        pts = [(*q[:2], 1.2) for q in L.get('benches', [])] + [(*q[:2], 2.4) for q in L.get('stages', [])] + [(*q[:2], 1.9) for q in L.get('stalls', [])] + [(*q[:2], 1.3) for q in L.get('flocks', [])]
        for s in D['sites'].values(): pts += [(*s[k][:2], 1.9) for k in ('tail', 'post', 'head')] + [(*q[:2], 1.3) for q in s['slots']] + [(*st['exit'][:2], 1.9) for st in s['stages'] if 'exit' in st]
        for q in T['bus']['stops']: pts += [(*q['stand'], 2.6), (*q['door'], 2.6)]
        pts += [(*d_[:2], 1.7) for d_ in D['doors']] + [(*c, 1.3) for v in D['starts'].values() for c in v] + [(q['x'], q['z'], 1.8) for q in D.get('desks', [])]
        for j in T['signals']: pts += [(*a[k][:2], 1.3) for a in j['arms'] for k in ('post', 'twin') if a.get(k)]
        for c in T['crossings']: pts += [(c['x'] + c['dx'] * k * (c['half'] + 1), c['z'] + c['dz'] * k * (c['half'] + 1), 2.3) for k in (-1, 1)]
        pts += [(q['x'], q['z'], math.hypot(q['w'], q['d']) / 2 + 1) for q in D['plots'] if 'w' in q]; [self.line([x_, z_, x_, z_], r) for x_, z_, r in pts]
        self.block |= self.level > np.where(inside, 0.08 if STYLE[city].get('soft') else 9, 0.05)                 # out there the pavement is as wide as it is drawn; in a town of gardens the lawns end at it
    def px(self, p): return [((x - self.X0) / PX, (z - self.Z0) / PX) for x, z in p]
    def draw(self, t):
        im = Image.new('L', (self.W, self.H)); d = ImageDraw.Draw(im)
        for q in t[:, :, (0, 2)]: d.polygon(self.px(q), fill=1, outline=1)
        return np.asarray(im) > 0
    def line(self, p, r):
        p = np.array(p, float).reshape(-1, 2)
        if not len(p): return
        g = LineString(p) if len(p) > 1 and np.ptp(p, 0).max() > 1e-6 else Point(p[0]); self.stamp(self.block, g.buffer(r, quad_segs=3))
    def stamp(self, m, g):
        for q in areas(g):
            a = np.array(self.px(q.exterior.coords)); x0, z0 = np.maximum(np.floor(a.min(0)).astype(int) - 1, 0); x1, z1 = np.minimum(np.ceil(a.max(0)).astype(int) + 2, (self.W, self.H))
            if x1 <= x0 or z1 <= z0: continue
            im = Image.new('L', (int(x1 - x0), int(z1 - z0))); ImageDraw.Draw(im).polygon([tuple(v) for v in a - (x0, z0)], fill=1, outline=1); m[z0:z1, x0:x1] |= np.asarray(im) > 0
    def poly(self, m, p): self.stamp(m, Polygon(p).buffer(0))
    def gaps(self):
        """The outlines of what is left over, with round corners"""
        out = []
        for lo, hi, y in ((0.04, 0.115, 0.1), (-0.03, 0.04, 0.0), (-0.2, -0.03, -0.12)):
            m = ~self.block & (self.level > lo) & (self.level <= hi); lab, n = label(m)
            size = np.bincount(lab.ravel()); 
            for i in np.flatnonzero(size > 3.2 / PX ** 2):
                if i == 0: continue
                z, x = np.nonzero(lab == i); x0, z0 = x.min(), z.min(); w = np.zeros((np.ptp(z) + 1, np.ptp(x) + 1), bool); w[z - z0, x - x0] = True; r = runs(np.pad(w, ((0, 0), (0, 1)))); k = w.shape[1] + 1
                g = unary_union([box(self.X0 + (x0 + a % k) * PX, self.Z0 + (z0 + a // k) * PX, self.X0 + (x0 + a % k + b) * PX, self.Z0 + (z0 + a // k + 1) * PX + 1e-3) for a, b in zip(r[::2], r[1::2])])
                for q in areas(g.buffer(-0.62, quad_segs=5).buffer(0.55, quad_segs=5)): q = Polygon(q.exterior, [h for h in q.interiors if Polygon(h).area > .4]).simplify(0.11); q.area > 2.6 and out.append((q, y))
        return out

# ---------------------------------------------------------------- what becomes of a gap
def meadow(room, gap, y, S, K, R, trees, used, count, things):
    """In the mountains nothing is fenced in: the lawn stays as it is. Trees of one kind stand together in the middle of a garden, flowers grow in one bed along
    the wall of a house, and only a large garden has something to sit or play on"""
    town = y > 0; left = gap.buffer(-.35)
    if left.is_empty: return
    if town and gap.area > 34:
        c = shapely.maximum_inscribed_circle(left); n = next((n for n in [str(v) for v in R.permutation(S['lawn_things'])] if things[n][0] < c.length - .2), None)
        if n and (gap.area > 60 or R.random() < .5):
            p = c.coords[0]; e = gap.exterior.interpolate(gap.exterior.project(Point(p))); K.put(p[0], y, p[1], math.atan2(p[0] - e.x, p[1] - e.y)); things[n][1](K, S); count[n] = count.get(n, 0) + 1; left = left.difference(Point(p).buffer(things[n][0] + .5)); used.append(Point(p).buffer(things[n][0]))
    if left.is_empty: return
    kinds = S['leafy'] if R.random() < .4 else S['trees']; kind = pick(R, kinds); c = shapely.maximum_inscribed_circle(left); heart = np.array(c.coords[0]); most = min(5, int(gap.area / 15)) if town else min(4, int(gap.area / 60)); b = left.bounds; mine = 0
    for i in range(90):                         # round the widest spot, close to each other
        if mine >= most: break
        p = heart + R.normal(0, 1.1 + .02 * i, 2) if i else heart; j, k = int((p[1] - room.Z0) / PX), int((p[0] - room.X0) / PX)
        if not (0 <= j < room.H and 0 <= k < room.W) or not left.contains(Point(p)) or room.to_high[j, k] < 1.7 or any(math.dist(p, q) < 2.1 for q in trees): continue
        K.put(p[0], y, p[1], R.uniform(0, 6.28), R.uniform(.8, 1.2)); kind(K, S); trees.append(tuple(p)); mine += 1; count['tree'] = count.get('tree', 0) + 1; used.append(Point(p).buffer(.6))
    if not town: return
    ring = left.exterior if left.geom_type == 'Polygon' else max(left.geoms, key=lambda q: q.area).exterior; col = {**S, 'flower': [pick(R, S['flower'])] * 2 + ['#ffffff']}; run = 0
    for d in np.arange(0, ring.length, .55):
        q = ring.interpolate(d); j, k = min(room.H - 1, max(0, int((q.y - room.Z0) / PX))), min(room.W - 1, max(0, int((q.x - room.X0) / PX)))
        if room.to_high[j, k] > 1.5 or run > 9: continue
        K.put(q.x, y, q.y, R.uniform(0, 6.28), R.uniform(.85, 1.1)); flowers(K, col); run += 1; count['flowers'] = count.get('flowers', 0) + 1

def build(city, dump, picture=None):
    S = {**BASE, **STYLE[city]}; far = 24; room = Room(city, dump, far); R = np.random.default_rng(11); K = Kit(R); hills = Hills(city) if os.path.exists(room.raw + 'town.json') else None
    G = Ground(hills); G.R = R; decks = {'lawn': [], 'hard': []}; count = {}; gone = np.zeros((room.H, room.W), bool); used = []; trees = []
    def nxt(kind, r_max):
        """The next thing of the pile that fits; what does not fit waits for a larger gap"""
        d = decks[kind]
        if len(d) < 4: d += [str(v) for v in R.permutation(S[kind + '_things'])]
        for i, n in enumerate(d):
            if THINGS[n][0] <= r_max: return d.pop(i)
    heading = lambda p, g: (lambda a, b: math.atan2(a.x - b.x, a.y - b.y))(Point(p), g.exterior.interpolate(g.exterior.project(Point(p))))      # its back to the nearest edge
    todo = sorted(room.gaps(), key=lambda q: -q[0].area)
    for gap, y in todo:
        if S.get('soft'): meadow(room, gap, .055 if y > .05 else y, S, K, R, trees, used, count, THINGS); continue
        town = y > 0.05; pieces = [gap]
        c = shapely.maximum_inscribed_circle(gap); r = c.length; mid = Point(c.coords[0])
        if town and gap.area > 75 and r > 4.0:                     # a park: paths cross in the middle
            b = np.array(gap.minimum_rotated_rectangle.exterior.coords); e = b[1] - b[0]; a = math.atan2(e[1], e[0]); w = 0.75
            star = unary_union([LineString([(mid.x - math.cos(q) * 90, mid.y - math.sin(q) * 90), (mid.x + math.cos(q) * 90, mid.y + math.sin(q) * 90)]).buffer(w) for q in (a, a + math.pi / 2)] + [mid.buffer(2.55)])
            pieces = [q for q in areas(opened(gap.difference(star), 0.6)) if q.area > 2.6]; place = gap.intersection(star); G.facets(place, y + .012, rgb(S['gravel']), .9, .06); n = pick(R, ['fountain', 'statue', 'pergola'] if city != 'kyoto' else ['pond', 'zen']); n = n if n in S['lawn_things'] + ['fountain'] else S['lawn_things'][0]
            K.put(mid.x, y + .012, mid.y, a); THINGS[n][1](K, S); count[n] = count.get(n, 0) + 1; room.stamp(gone, mid.buffer(THINGS[n][0]))
            for i in range(4):
                if n != 'pergola': q = a + math.pi / 4 + i * math.pi / 2; K.put(mid.x + 2.15 * math.cos(q), y + .012, mid.y + 2.15 * math.sin(q), math.pi * 1.5 - q); bench(K, S)
        for g in pieces:
            c = shapely.maximum_inscribed_circle(g); hard = R.random() < S['hard'] and g.area < 60 and c.length > 0.95; left = g.buffer(-0.1); placed = 0
            if hard:                                       # a small place: gravel in a flat row of stones, things to do
                G.facets(g, y + .014, rgb(S['gravel']), 1.0, .06); K.put(0, 0, 0, 0); K.extrude(g.difference(g.buffer(-.13)), y, y + .05, S['rim'], inner=False)
            else:                                          # a garden: a kerb of stone, grass a hand higher than the pavement
                K.put(0, 0, 0, 0); K.extrude(g.difference(g.buffer(-.15)), y - .02, y + .13, S['rim'], inner=False); inner = g.buffer(-.14); G.facets(inner, y + .085, rgb(S['lawn']), 1.3 if town else 2.2, .1, (.05, .03, 0))
                wall = [room.to_high[min(room.H - 1, max(0, int((p[1] - room.Z0) / PX))), min(room.W - 1, max(0, int((p[0] - room.X0) / PX)))] for p in g.exterior.coords]
                if g.area > 9 and R.random() < .75:        # a hedge along the houses behind it, or on the long side
                    P = list(g.exterior.coords); back = unary_union([LineString([P[i], P[i + 1]]).buffer(.75) for i in range(len(P) - 1) if min(wall[i], wall[i + 1]) < 1.5]) if min(wall) < 1.5 else Polygon()
                    h = opened(g.buffer(-.22).difference(g.buffer(-.6)).intersection(back), .1) if not back.is_empty else back
                    h = unary_union([q for q in areas(h) if q.area > .5]); 
                    if not h.is_empty: K.extrude(h, y + .06, y + .62, S['hedge']); left = left.difference(h.buffer(.1))
            base = y + (.014 if hard else .085); most = max(1, int(g.area / (14 if hard else 26))) if town else int(g.area / 90 + R.random())
            while placed < most:
                c = max((shapely.maximum_inscribed_circle(q) for q in areas(left)), key=lambda q: q.length, default=None)
                if c is None or c.length < .8: break
                n = nxt('hard' if hard else 'lawn', c.length); 
                if n is None: break
                r = THINGS[n][0]; p = c.coords[0]; K.put(p[0], base, p[1], heading(p, g)); THINGS[n][1](K, S); left = left.difference(Point(p).buffer(r)); placed += 1; count[n] = count.get(n, 0) + 1
            # trees, where their crowns have room; then small plants up to the edge
            b = left.bounds if not left.is_empty else None
            if b is None or left.area < .3: used.append(g); continue
            tries = int(g.area * 3) + 12; low = left.buffer(-.15); mine = []
            for i in range(tries):
                p = (R.uniform(b[0], b[2]), R.uniform(b[1], b[3])); j, k = int((p[1] - room.Z0) / PX), int((p[0] - room.X0) / PX)
                if len(mine) >= max(1, g.area / ((18 if hard else 14) if town else 30)): break
                if not low.contains(Point(p)) or room.to_high[j, k] < 1.75 or any(math.dist(p, q) < 2.5 for q in trees): continue
                K.put(p[0], base, p[1], R.uniform(0, 6.28)); pick(R, S['trees'])(K, S); trees.append(p); mine.append(p); left = left.difference(Point(p).buffer(.3)); count['tree'] = count.get('tree', 0) + 1
            low = left.buffer(-.28); small = []
            many = max(1, int(g.area / 9)) if hard else int(g.area * (.3 if town else .06)) + 1
            for i in range(many * 6):
                if len(small) >= many or low.is_empty: break
                q = g.exterior.interpolate(R.uniform(0, g.exterior.length)); d = R.uniform(.35, .75) if R.random() < .7 else R.uniform(.7, 2.5); a = R.uniform(0, 6.28); p = (q.x + math.cos(a) * d, q.y + math.sin(a) * d)
                if not low.contains(Point(p)) or any(math.dist(p, s_) < .62 for s_ in small): continue
                f = pick(R, S['small']); f = shrub if hard and f is flowers else f; K.put(p[0], base, p[1], R.uniform(0, 6.28), R.uniform(.85, 1.15)); f(K, S); small.append(p)
            used.append(g)
        used += [gap] if town and gap.area > 75 and r > 4.0 else []
    G.lay(); v = np.array(K.v + [(*q[:8], q[8]) for q in G.v], np.float32); np.concatenate([[len(v)], v.ravel()]).astype(np.float32).tofile(room.raw + 'pockets.bin')
    D, T = room.D, room.T; D['statics'] = [q for q in D['statics'] if q['name'] != 'pockets'] + [{'name': 'pockets', 'cast': True}]
    g = D['grid']; W, H, C = g['W'], g['H'], g['S']; off = np.zeros(W * H, bool)
    for i, n in zip(T['cells'][::2], T['cells'][1::2]): off[int(i):int(i) + int(n)] = True
    X, Z = np.meshgrid(g['X0'] + (np.arange(W) + .5) * C, g['Z0'] + (np.arange(H) + .5) * C); all_ = unary_union(used).buffer(.2); shapely.prepare(all_); mine = shapely.contains_xy(all_, X.ravel(), Z.ravel()); T['cells'] = runs(off | mine)
    json.dump(D, open(f'{ROOT}/data/{city}.json', 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False); json.dump(T, open(f'{ROOT}/data/{city}_streets.json', 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False)
    print(city, 'triangles: ground', len(G.v) // 3); print(city, len(used), 'gaps filled,', round(sum(q.area for q in used)), 'square metres,', len(v) // 3, 'triangles;', dict(sorted(count.items())))
    if picture:
        im = np.full((room.H, room.W, 3), 235, np.uint8); im[room.block] = (205, 205, 205); im[room.level > .115] = (130, 130, 140); im[room.solid] = (90, 90, 100); m = np.zeros((room.H, room.W), bool); [room.stamp(m, q) for q in used]; im[m] = (120, 190, 90); Image.fromarray(im).save(picture)

if __name__ == '__main__': build(sys.argv[1], sys.argv[2], *sys.argv[3:4])
