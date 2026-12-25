"""The streets around the centre (tools/outskirts.py) as one network. Every road is a line with a class; pavements, kerbs and
   carriageways are the outlines of ALL lines together, so roads run into each other without steps, gaps or things lying on top of
   each other. Junctions are the places where the lines meet: crossings and lane markings are measured from there, with the sizes
   of the town (tools/web/js/world.js). Needs shapely."""
import math, random
import numpy as np
import shapely
from shapely.geometry import LineString, Point, Polygon, box
from shapely.geometry.polygon import orient
from shapely.ops import linemerge, unary_union

TAR, EDGE, WALK = 0.12, 0.108, 0.096             # heights: a hair lower than in the town, whose streets lie over the ends of these
DASH, STRIPE = 0.138, 0.14
# half widths: carriageway, pavement. The kerb is always as wide as in the town.
ROAD, AVENUE, LANE = (1.92, 3.0), (2.7, 4.0), (1.2, 2.0)
KERB = 0.18
STONE = ASPHALT = 21.0 * 1048576     # ground under the picture of tools/floor.py, see shaders/panes.gdshaderinc
ROUND = 1.1                                      # corners where two roads meet

def soft(pts, times=2):
    """The same line without corners; its ends stay"""
    for _ in range(times):
        if len(pts) < 3: return pts
        pts = [pts[0]] + [(a[0] * k + b[0] * (1 - k), a[1] * k + b[1] * (1 - k)) for a, b in zip(pts, pts[1:]) for k in (0.75, 0.25)][1:-1] + [pts[-1]]
    return pts

def lines_of(g):
    if g.is_empty: return []
    return [q for q in getattr(g, 'geoms', [g]) if q.geom_type in ('LineString', 'LinearRing') and q.length > 0.02]
def areas_of(g): return [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and q.area > 1e-4]
def heading(line, s, e=0.6):
    a, b = line.interpolate(max(0, s - e)), line.interpolate(min(line.length, s + e)); l = a.distance(b) or 1; return (b.x - a.x) / l, (b.y - a.y) / l
def crossing_angle(a, b, p): u, v = heading(a, a.project(p)), heading(b, b.project(p)); return abs(u[0] * v[1] - u[1] * v[0])      # sine of it
def closed(g, r): return g.buffer(r, quad_segs=4).buffer(-r, quad_segs=4)

class Net:
    def __init__(self, avenue, dist, reach, laid=None):
        """avenue: its middle, a closed line of points; dist(x, z): metres behind the border; reach: nothing is seen further out;
           laid: the pieces of the avenue that are really built, if it is not the whole line (`parted` in outskirts.py)"""
        self.avenue = LineString([*avenue, avenue[0]]); self.town = Polygon(avenue); self.dist, self.reach = dist, reach
        laid = [LineString(q) for q in laid or [[*avenue, avenue[0]]]]; self.laid = unary_union(laid); self.roads = [(q, AVENUE) for q in laid]; self.paths = []; self.mouths = []

    def road(self, pts, kind=ROAD): self.roads.append((LineString(pts), kind))
    def path(self, polygon): self.paths.append(polygon)        # a walk without a road

    def lanes(self, cuts, blocked, start=15.5):
        """cuts: [(points, wide?)], the streets between the blocks. They may start this far from the avenue and never enter `blocked`.
           What would end in the open goes on into the avenue if it heads there, otherwise back to the last junction."""
        mains = [q for q, k in self.roads if k is not AVENUE]; near = self.town.buffer(start); far = self.town.buffer(self.reach); pieces = []; used = []
        for pts, wide in cuts:
            a, b = pts[:2], pts[-2:]; longer = lambda p, q: (p[0] + (p[0] - q[0]) * 0.6 / math.dist(p, q), p[1] + (p[1] - q[1]) * 0.6 / math.dist(p, q))
            line = LineString([longer(*a), *pts, longer(b[1], b[0])]); free = line.intersection(far).difference(near).difference(blocked)
            for m in mains:                      # across a road at a good angle or not at all: no lane runs along beside one
                zone = m.buffer(9.5)
                if not free.intersects(zone): continue
                for part in lines_of(linemerge(lines_of(free.intersection(zone))) if len(lines_of(free.intersection(zone))) > 1 else free.intersection(zone)):
                    at = part.intersection(m.buffer(0.35)); at = [q.centroid for q in getattr(at, 'geoms', [at]) if not q.is_empty]
                    if len(at) == 1 and crossing_angle(part, m, at[0]) > 0.6 and all(at[0].distance(q) > 15 for q in used): used.append(at[0])
                    else: free = free.difference(part.buffer(0.01))
            pieces += [(q, wide) for q in lines_of(free) if q.length > 2]
        # into the avenue, square to it
        ways = []; junctions = [p for m in mains for p in [m.intersection(self.avenue)] if not p.is_empty]; junctions = [q for p in junctions for q in getattr(p, 'geoms', [p])]
        for q, wide in pieces:
            for end, other in ((0, 1), (-1, -2)):
                p = q.coords[end]; e = Point(p).distance(self.avenue)
                if not start - 0.4 < e < start + 0.4: continue
                before = q.interpolate(4 if end == 0 else q.length - 4); l = Point(p).distance(before) or 1; u = ((p[0] - before.x) / l, (p[1] - before.y) / l)
                aim = self.avenue.interpolate(self.avenue.project(Point(p[0] + u[0] * 6, p[1] + u[1] * 6))); s = self.avenue.project(aim); t = heading(self.avenue, s); n = (-t[1], t[0])
                if self.town.contains(Point(aim.x + n[0], aim.y + n[1])): n = (-n[0], -n[1])      # looks out of town
                if self.laid.distance(aim) > 0.5: continue
                k = -(u[0] * n[0] + u[1] * n[1])
                if k < 0.45: continue
                c1, c2 = (p[0] + u[0] * 6, p[1] + u[1] * 6), (aim.x + n[0] * 8, aim.y + n[1] * 8)
                B = [tuple((1 - w) ** 3 * p[i] + 3 * (1 - w) ** 2 * w * c1[i] + 3 * (1 - w) * w * w * c2[i] + w ** 3 * (aim.x, aim.y)[i] for i in (0, 1)) for w in np.linspace(0, 1, 14)]
                B.append((aim.x - n[0] * 0.4, aim.y - n[1] * 0.4)); ways.append((k, aim, LineString(B), wide))
        for k, aim, way, wide in sorted(ways, key=lambda q: -q[0]):
            if any(aim.distance(p) < 17 for p in self.mouths + junctions) or way.intersects(blocked) or any(way.distance(m) < 8 for m in mains): continue
            self.mouths.append(aim); pieces.append((way, wide))
        # one piece for every way from junction to junction; nothing ends in the open
        self.big = len(self.roads); lines = self.roads + [(q, ROAD if w else LANE) for q, w in pieces]; tree = shapely.STRtree([q for q, _ in lines]); self.net = []
        for q in lines_of(unary_union([q for q, _ in lines])):
            p = q.interpolate(0.5, normalized=True); i = int(min(tree.query(p.buffer(0.05)), key=lambda i: (lines[i][0].distance(p) > 0.02, i))); self.net.append((q, lines[i][1], i))
        while True:
            at = self.ends(); dead = {i for v in at.values() if len(v) == 1 for i, e in v if self.net[i][2] >= self.big and self.dist(*self.net[i][0].coords[-e]) < self.reach - 25}
            if not dead: break
            self.net = [q for i, q in enumerate(self.net) if i not in dead]
        self.net = [(q, k, i) for q, k, i in self.net if i < self.big or not (math.dist(q.coords[0], q.coords[-1]) < 18 and all(self._main(Point(q.coords[e])) is not None for e in (0, -1)))]      # no little loops beside a road
        for _ in range(60):                      # two junctions a few steps apart become one
            at = self.ends(); near = lambda c: (round(c[0], 2), round(c[1], 2))
            short = next((n for n, (q, _, i) in enumerate(self.net) if i >= self.big and q.length < 8 and near(q.coords[0]) != near(q.coords[-1]) and all(self._main(Point(q.coords[e])) is None and len(at[near(q.coords[e])]) > 1 for e in (0, -1))), None)
            if short is None: break
            a, b = self.net[short][0].coords[0], self.net[short][0].coords[-1]; m = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
            for c in (a, b):
                for n, e in at[near(c)]:
                    if n != short: q, k, i = self.net[n]; C = list(q.coords); C[-e] = m; self.net[n] = LineString(C), k, i
            del self.net[short]
        while True:                              # no junction any more where only two pieces of one road are left
            pair = next((v for v in self.ends().values() if len(v) == 2 and v[0][0] != v[1][0]), None)
            if not pair: break
            (i, e), (j, f) = pair; a, b = list(self.net[i][0].coords), list(self.net[j][0].coords); a = a if e else a[::-1]; b = b[::-1] if f else b; k = min(i, j, key=lambda n: self.net[n][2])
            self.net = [q for n, q in enumerate(self.net) if n not in (i, j)] + [(LineString(a + b[1:]), *self.net[k][1:])]
        self.net = [(self._bent(q) if i >= self.big else q, k, i) for q, k, i in self.net]
        self.roads = self.roads[:self.big] + [(q, k) for q, k, i in self.net if i >= self.big]

    def _main(self, p):
        """Which of the big roads a place lies on"""
        return next((i for i, (m, _) in enumerate(self.roads[:self.big]) if m.distance(p) < 0.03), None)

    def _bent(self, q):
        """A lane that turns a corner does so in a bend; it begins and ends as before"""
        n = max(2, round(q.length / 5)); return LineString(soft([q.coords[0]] + [q.interpolate(i / n, normalized=True).coords[0] for i in range(1, n)] + [q.coords[-1]], 3))

    def ends(self):
        """Where pieces end: place -> [(piece, 0 = it begins there, 1 = it ends there)]"""
        at = {}
        for i, (q, *_) in enumerate(self.net):
            for e, c in enumerate((q.coords[0], q.coords[-1])): at.setdefault((round(c[0], 2), round(c[1], 2)), []).append((i, e))
        return at

    def build(self, water, walk_extra):
        """water: no road but the avenue goes over it; walk_extra: more pavement (the wide walk with trees)"""
        cap = lambda q, r: q.buffer(r, quad_segs=5, cap_style='flat', join_style='round')
        far = self.town.buffer(self.reach); first = unary_union([cap(q, k[0]) for q, k in self.roads]); tar = closed(first, ROUND)
        # a lane that joins at a sharp angle leaves no needle of pavement
        tar = unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > 14]) for p in areas_of(tar)])
        walk = unary_union([cap(q, k[1]) for q, k in self.roads] + [walk_extra, *self.paths, tar.buffer(0.85, quad_segs=4)]); walk = closed(walk, ROUND)
        walk = unary_union([Polygon(p.exterior, [h for h in p.interiors if Polygon(h).area > 10]) for p in areas_of(walk)])
        over = cap(self.laid, AVENUE[1]); dry = water.difference(over)
        # roads begin with a straight end at the gates: rounding never reaches into the town
        self.tar = tar.difference(dry).intersection(far); self.walk = walk.difference(dry).intersection(far)
        self.edge = tar.buffer(KERB, quad_segs=4, join_style='mitre', mitre_limit=1.5).intersection(self.walk)
        self._mark()

    def _mark(self):
        """Where crossings and the line in the middle go"""
        net = [q for q, _, _ in self.net]; kinds = [(i, k) for _, k, i in self.net]; at = self.ends(); key = lambda c: (round(c[0], 2), round(c[1], 2))
        self.zebras, self.dashes, self.stones = [], [], []; tree = shapely.STRtree(net)
        for i, q in enumerate(net):
            kind = kinds[i][1]; L = q.length; free = [0.0, L]
            for e, c in ((0, q.coords[0]), (1, q.coords[-1])):
                arms = at[key(c)]
                if len(arms) < 3: continue
                others = [j for j, _ in arms if j != i]; widest = max(kinds[j][1][0] for j in others); turn = lambda s: s if e == 0 else L - s
                # as in town every arm of a junction has a crossing; a big road has none where only a lane joins it
                big = lambda j: kinds[j][0] < self.big
                crossing = kind is not LANE and self.dist(*c) < 75 and L > 9 and not (big(i) and not any(big(j) and kinds[j][0] != kinds[i][0] for j in others))
                body = unary_union([net[j].buffer(kinds[j][1][0], cap_style='flat') for j in others]); s = widest + 0.9; hit = None
                # not two side by side: neither across streets that part at a sharp angle nor where two junctions are close to each other; a little further out there may be room
                beside = lambda r, v, k: any(r.distance(o[4]) < (1.7 if o[6] == k else 5) or o[6] == k and o[5][0] * v[0] + o[5][1] * v[1] > 0.64 for o in self.zebras)
                while crossing and s < min(13, L / 2 - 0.8):      # only where the road has its own two kerbs: from one to the other, no further
                    p = q.interpolate(turn(s)); u = heading(q, turn(s)); w = kind[0]; across = []
                    for a in (-.6, 0, .6):
                        c_ = (p.x + u[0] * a, p.y + u[1] * a); on = [t for t in lines_of(LineString([(c_[0] + u[1] * 9, c_[1] - u[0] * 9), (c_[0] - u[1] * 9, c_[1] + u[0] * 9)]).intersection(self.tar)) if t.distance(Point(c_)) < 0.1]
                        if not on: break
                        across.append(sorted((x - c_[0]) * -u[1] + (z - c_[1]) * u[0] for x, z in (on[0].coords[0], on[0].coords[-1])))
                    if len(across) == 3:
                        lo, hi = max(t[0] for t in across), min(t[1] for t in across); r = Polygon([(p.x + u[0] * a - u[1] * b, p.y + u[1] * a + u[0] * b) for a, b in ((-.6, lo), (.6, lo), (.6, hi), (-.6, hi))])
                        if max(t[1] - t[0] for t in across) < 2 * w + 0.5 and hi - lo > 2 * w - 0.5 and r.distance(body) > 0.45 and not beside(r, v_ := tuple(k * (1 if e == 0 else -1) for k in u), key(c)): hit = (p, u, lo, hi, r, v_, key(c)); break
                    s += 0.15
                if crossing and hit: self.zebras.append(hit); free[e] = turn(s + 1.35)
                else: free[e] = turn(widest + 1.6)
            if free[1] <= free[0]: continue
            n = max(1, round(L / 1.2)); step = L / n
            for k in range(n + 1):
                s = k * step
                p = q.interpolate(s); out = self.dist(p.x, p.y)
                if not free[0] + 0.5 < s < free[1] - 0.5: continue
                # two that part at a sharp angle are one wide place at first: a line only where the road is on its own
                if k % 2 == 0 and kind is not LANE and out < 105 and not any(j != i and net[j].distance(p) < kind[0] + kinds[j][1][0] + 0.1 for j in tree.query(p.buffer(6))): self.dashes.append((p, heading(q, s)))
                if out < 45 and kind is not LANE: self.stones.append((p, heading(q, s), kind, out))

    def draw(self, g, S, ground, town=None):
        """Into the mesh; town = carriageways, pavements and the whole town that are there already (tools/town_ground.py), which these go on from in the same materials. No layer lies on another one, apart from a hand's breadth: nothing flickers from afar."""
        a = self.town.buffer(self.reach).bounds; C = 32
        if town:
            tar_, walk_, land = town; cut = lambda q, there=unary_union([tar_, walk_]).buffer(-0.06): q.difference(there).buffer(-0.12, join_style='mitre').buffer(0.12, join_style='mitre')      # no splinters beside them
            self.walk, self.edge, self.tar = cut(self.walk, unary_union(town).buffer(-0.06)), cut(self.edge), cut(self.tar)
        R_ = random.Random(5); shade = lambda c: (lambda k: tuple(min(1, v * k) for v in c))(1 + R_.uniform(-0.03, 0.03))      # facets, as in town
        def fill(area, y, col, tag=0.0):
            area = shapely.simplify(shapely.set_precision(area, 0.001), 0.015)
            for x in np.arange(math.floor(a[0] / C) * C, a[2], C):
                for z in np.arange(math.floor(a[1] / C) * C, a[3], C):
                    for p in areas_of(area.intersection(box(x, z, x + C, z + C))):
                        for t in shapely.constrained_delaunay_triangles(p).geoms:
                            c = t.exterior.coords
                            if t.area > 1e-5: g.tri(*[(q[0], y, q[1]) for q in c[:3]], shade(col) if tag else col, 0.0, tag)
        walk, edge, tar = S['kerb'], S['edge'], S['tar']
        fill(self.walk.difference(self.edge.buffer(-0.06)), WALK, walk, STONE if town else 0.0); fill(self.edge.difference(self.tar.buffer(-0.06)), EDGE, edge); fill(self.tar, TAR, tar, ASPHALT if town else 0.0)
        for p in (orient(q) for q in areas_of(shapely.simplify(self.walk, 0.015))):          # the side of the pavement
            for ring in (p.exterior, *p.interiors):
                c = list(ring.coords)[:-1]; n = len(c); N = []       # a gentle slope down to the ground instead of a step, which was a dark line all along the street
                for i in range(n):
                    (ax, ay), (bx, by) = [((q[1] - p[1]) / d, (p[0] - q[0]) / d) for p, q in ((c[i - 1], c[i]), (c[i], c[(i + 1) % n])) for d in [math.dist(p, q) or 1]]; k = 0.24 / max(0.5, 1 + ax * bx + ay * by); N.append((c[i][0] + (ax + bx) * k, c[i][1] + (ay + by) * k))
                for i in range(n):
                    u, v, o, w = c[i], c[(i + 1) % n], N[i], N[(i + 1) % n]
                    # as pale as its top: seen from afar a dark side is a line in the paving
                    if self.dist((u[0] + v[0]) / 2, (u[1] + v[1]) / 2) < 45: ground.quad((u[0], WALK, u[1]), (v[0], WALK, v[1]), (w[0], -0.01, w[1]), (o[0], -0.01, o[1]), walk); ground.quad((o[0], -0.01, o[1]), (w[0], -0.01, w[1]), (w[0], -0.13, w[1]), (o[0], -0.13, o[1]), walk)      # its outside is on the right of the ring
        def bar(p, u, o, long, wide, y, col):
            P = lambda a, b: (p.x + u[0] * a - u[1] * (o + b), y, p.y + u[1] * a + u[0] * (o + b)); g.quad(P(-long / 2, -wide / 2), P(long / 2, -wide / 2), P(long / 2, wide / 2), P(-long / 2, wide / 2), col)
        for p, u, lo, hi, *_ in self.zebras:
            n = int((hi - lo - 0.46) / 0.72) + 1      # as tools/bars.py does it in town
            for i in range(n): bar(p, u, (lo + hi) / 2 + (i - (n - 1) / 2) * 0.72, 1.15, 0.36, STRIPE, S['white'])
        for p, u in self.dashes: bar(p, u, 0, 1.05, 0.13, DASH, S['cream'])
        R = random.Random(3)                     # darker setts and lighter slabs as in town; they thin out towards the haze
        for p, u, kind, out in [] if town else self.stones:
            k = 1 if out < 5 else 1 - (out - 5) / 40
            if R.random() < 0.45 * k: bar(p, u, (R.random() - 0.5) * 2 * (kind[0] - 0.45), 0.55 + R.random() * 0.7, 0.35 + R.random() * 0.4, 0.13, S['setts'][R.randrange(2)])
            for s in (-1, 1):
                o = s * (kind[0] + 0.63); q = Point(p.x - u[1] * o, p.y + u[0] * o); col = S['slabs'][R.randrange(2)]; l = 0.65 + R.random() * 0.3
                if R.random() < 0.4 * k and self.plain.contains(q.buffer(0.62)): bar(p, u, o, l, 0.75, 0.106, col)

    @property
    def plain(self):
        if not hasattr(self, '_plain'): self._plain = self.walk.difference(self.edge.buffer(0.02)); shapely.prepare(self._plain)
        return self._plain
