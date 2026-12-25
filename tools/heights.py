"""The hills of a town. Everything in the game is planned on a flat map: streets, ways, cars, people. This is how high the ground lies at each
   spot of that map, and the graphics card lifts whatever is drawn there (g_ground in shaders/lowpoly.gdshaderinc), so nothing else has to know.

     from heights import Hills; h = Hills('paris'); h.save()        called by tools/town_ground.py, after exportCity()

   reads   `hills` of the plan of the city (tools/raw/<city>/town.json): [x, z, half its length, half its width, turned how far, height]
   writes  data/<city>_hills.bin: for each knot of a net, how high it is and how steep it is to the east and to the south (three numbers of 16 bits and a spare one)
   Level are: the river with its banks and bridges, the airport, the railway, every sight and every roundabout."""
import json, math, os, shutil, sys
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.affinity import rotate, translate
from shapely.ops import unary_union
import shapely

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NET = 3.0             # metres from knot to knot; the ground is cut along this net (tools/town_ground.py)
STEEP = 0.12          # how much a street goes up, to the east and to the south; at an angle it is a little more
WILD = 0.24           # and the ground between the streets
HUMP, BROAD = 1.0, 7.7  # how much a bridge goes up, and how far to each side of its middle
ROUND = 66.0          # metres around the town that belong to it
areas = lambda g: [q for q in getattr(g, 'geoms', [g]) if q.geom_type == 'Polygon' and q.area > 1e-4]
soft = lambda t: (t := np.clip(t, 0, 1)) * t * (3 - 2 * t)

class Hills:
    def __init__(self, city):
        raw = f'{ROOT}/tools/raw/{city}/'; T = json.load(open(raw + 'town.json')); D = json.load(open(f'{ROOT}/data/{city}.json')); self.city = city; m, rv = T['map'], T['river']; p = m.get('p', 2.8)
        self.X0, self.Z0 = (math.floor(v / NET) * NET for v in (m['x'] - m['a'] - ROUND, m['z'] - m['b'] - ROUND)); self.W, self.H = math.ceil(2 * (m['a'] + ROUND) / NET) + 1, math.ceil(2 * (m['b'] + ROUND) / NET) + 1
        X, Z = np.meshgrid(self.X0 + np.arange(self.W) * NET, self.Z0 + np.arange(self.H) * NET); h = np.zeros(X.shape); P = shapely.points(X, Z)
        for x, z, a, b, turn, high in T.get('hills') or []:
            u, v = X - x, Z - z; c, s = math.cos(turn), math.sin(turn); h = np.maximum(h, high * soft(1 - np.sqrt(((u * c - v * s) / a) ** 2 + ((u * s + v * c) / b) ** 2)))
        end = np.minimum.reduce([X - self.X0, self.X0 + (self.W - 1) * NET - X, Z - self.Z0, self.Z0 + (self.H - 1) * NET - Z]); h *= soft(end / 24)
        rect = lambda q, w, d, x=0, z=0: translate(rotate(translate(box(-w / 2, -d / 2, w / 2, d / 2), x, z), -math.degrees(q['ry']), origin=(0, 0)), q['x'], q['z'])
        # the river, the airport and the railway lie as low as ever
        flat = [LineString([(rv['x'] + rv['amp'] * math.sin(rv['freq'] * (z + rv['phase'])), z) for z in np.arange(m['z'] - m['b'] - ROUND, m['z'] + m['b'] + ROUND, 2.0)]).buffer(rv['half'] + 7.5)]
        for q in D.get('transit', []):
            if q.get('rail'): flat += [rect(q, q['w'] + 2, q['d'] + 2)]      # its tracks go up and down with the town
            elif q['kind'] == 'train': flat += [rect(q, q['w'] + 2, q['d'] + 2), rect(q, 22, 260, 0, -130)]      # its tracks run off behind it
            if q['kind'] == 'plane': flat += [rect(q, q['w'] + 6, q['d'] + 6), rect(q, 150, 60, 0, 28)]
        flat = unary_union(flat); fixed = shapely.contains(flat, P) | (h <= 0.0); h[fixed] = 0.0
        # what has to lie level
        pads = [Polygon(q['out']) for q in T['plots']] + [Point(r['x'], r['z']).buffer(max(r.get('r', 0), r.get('a', 0), r.get('b', 0)) + 3.2) for r in [*T['rings'], *([T['piazza']] if T['piazza'] else [])]]
        pads += [rect(q, q['w'] + 2, q['d'] + 2) for q in D.get('transit', []) if q['kind'] == 'parking'] + [Polygon(q).buffer(1) for q in T['hole'] or []] + [rect(q, 9, 9) for q in D.get('services', {}).values()]
        if T.get('park'): pads.append(Point(*T['park']).buffer(10))
        pads = areas(unary_union([q.buffer(1.2) for q in pads])); inside = [shapely.distance(q, P) < NET * 0.75 for q in pads]
        ways = [np.array([q[:2] for q in e['pts']]) for e in T['edges']]; road = shapely.distance(shapely.multilinestrings([shapely.linestrings(e) for e in ways if len(e) > 1]), P); steep = np.where(road < 5.5, STEEP, WILD)
        for n in range(6000):       # what lies level gets one height, and from knot to knot it never goes up more than allowed; both in turns, until nothing changes
            was = h.copy()
            for q in inside: h[q] = h[q].mean() if not (q & fixed).any() else 0.0
            for a, b, l, k in ((h[:, :-1], h[:, 1:], np.minimum(steep[:, :-1], steep[:, 1:]), 1), (h[:-1], h[1:], np.minimum(steep[:-1], steep[1:]), 0)):
                for odd in (0, 1):
                    f = (slice(None), slice(odd, None, 2)) if k else slice(odd, None, 2); u, v = a[f], b[f]; d = v - u; over = np.sign(d) * np.maximum(np.abs(d) - l[f] * NET, 0) / 2; u += over; v -= over
            h[fixed] = 0.0
            if np.abs(h - was).max() < 0.0005: break
        k = np.pad(h, 1, 'edge'); smooth = h * 0.5 + 0.5 * (k[:-2, 1:-1] + k[2:, 1:-1] + k[1:-1, :-2] + k[1:-1, 2:]) / 4; still = fixed | np.logical_or.reduce(inside); h = np.where(still, h, smooth); h[np.abs(h) < 0.004] = 0
        for e in T['edges']:       # a bridge goes up to its middle, so there is air between its arches and the water
            if not e['bridge'] or rv.get('y', -0.85) > -1: continue
            a, b = np.array(e['pts'][0][:2]), np.array(e['pts'][-1][:2]); c = (a + b) / 2; u = (b - a) / np.linalg.norm(b - a); s, v = (X - c[0]) * u[0] + (Z - c[1]) * u[1], (Z - c[1]) * u[0] - (X - c[0]) * u[1]; long = rv['half'] + 4.2
            h = np.where((np.abs(s) < long) & (np.abs(v) < BROAD), h + HUMP * np.cos(np.clip(s / long, -1, 1) * math.pi / 2) ** 2, h)
        self.h = h; self.worst = max(float((np.abs(np.diff(self.at(e[:, 0], e[:, 1]))) / np.maximum(np.hypot(*np.diff(e, axis=0).T), 1e-6)).max(initial=0)) for e in ways if len(e) > 1); self.dx, self.dz = np.gradient(h, NET, axis=1), np.gradient(h, NET, axis=0)
    def at(self, x, z):
        """How high the ground is there, as the graphics card works it out: straight between the knots"""
        u, v = (np.asarray(x) - self.X0) / NET, (np.asarray(z) - self.Z0) / NET; i, j = np.clip(np.floor(u).astype(int), 0, self.W - 2), np.clip(np.floor(v).astype(int), 0, self.H - 2); a, b = np.clip(u - i, 0, 1), np.clip(v - j, 0, 1); h = self.h
        return (h[j, i] * (1 - a) + h[j, i + 1] * a) * (1 - b) + (h[j + 1, i] * (1 - a) + h[j + 1, i + 1] * a) * b
    def cells(self):
        """The fields of the net where the ground is bent, as [x0, z0, x1, z1]"""
        h = self.h; k = np.pad(h, 1, 'edge'); bent = np.maximum(np.abs(k[1:-1, :-2] + k[1:-1, 2:] - 2 * h), np.abs(k[:-2, 1:-1] + k[2:, 1:-1] - 2 * h)) > 0.006; bent |= np.abs(np.pad(h[1:, 1:] + h[:-1, :-1] - h[1:, :-1] - h[:-1, 1:], ((0, 1), (0, 1)))) > 0.006
        f = bent[:-1, :-1] | bent[1:, :-1] | bent[:-1, 1:] | bent[1:, 1:]
        return [(self.X0 + i * NET, self.Z0 + j * NET, self.X0 + (i + 1) * NET, self.Z0 + (j + 1) * NET) for j, i in zip(*np.nonzero(f))]
    def save(self):
        a = np.stack([self.h, self.dx, self.dz, np.zeros_like(self.h)], -1).astype(np.float16)
        with open(f'{ROOT}/data/{self.city}_hills.bin', 'wb') as f: np.array([self.W, self.H, self.X0, self.Z0, NET], np.float32).tofile(f); a.tofile(f)
        print(f'{self.city} hills: {self.h.min():.1f} to {self.h.max():.1f} m, steepest street {self.worst * 100:.0f} %, {len(self.cells())} of {self.W * self.H} fields bent')
    def split(self, v):
        """The ground around the town, corners of triangles with nine numbers each: large ones are cut along the net where it is bent"""
        fields = np.array([box(*q) for q in self.cells()]); v = v.reshape(-1, 3, 9)
        if not len(fields): return v.reshape(-1, 9)
        net = shapely.STRtree(fields); p = v[:, :, (0, 2)].astype(float); e, f = p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]; area = e[:, 0] * f[:, 1] - e[:, 1] * f[:, 0]; out = []; long = np.abs(p - np.roll(p, 1, 1)).max((1, 2))
        for i in range(len(v)):
            if long[i] < 0.6 or abs(area[i]) < 0.02: out.append(v[i]); continue
            t = Polygon(p[i]); near = net.query(t, 'intersects')
            if not len(near) or (len(near) == 1 and fields[near[0]].contains(t)): out.append(v[i]); continue
            for g in [*shapely.intersection(fields[near], t), t.difference(unary_union(fields[near]))]:
                for q in areas(g):
                    for w in shapely.constrained_delaunay_triangles(q).geoms:
                        c = np.array(w.exterior.coords)[:3] - p[i, 0]; a = (c[:, 0] * f[i, 1] - c[:, 1] * f[i, 0]) / area[i]; b = (e[i, 0] * c[:, 1] - e[i, 1] * c[:, 0]) / area[i]; n = v[i, 0] + a[:, None] * (v[i, 1] - v[i, 0]) + b[:, None] * (v[i, 2] - v[i, 0]); n[:, 8] = v[i, 0, 8]; out.append(n)
        return np.concatenate(out).astype(np.float32)
    def settle(self, path, streets):
        """Houses stand upright: what is above their feet is moved up or down as a whole, only the feet follow the ground. path: static<n>.bin with its .homes and .stands (temples and the like)"""
        homes = np.concatenate([np.fromfile(path + e, np.float32).reshape(-1, 4) for e in ('.homes', '.stands') if os.path.exists(path + e)] or [np.zeros((0, 4), np.float32)])
        if not len(homes) or not os.path.exists(path + '.bin'): return 0
        flat = path + '.flat'; flat = flat if os.path.exists(flat) else shutil.copy(path + '.bin', flat); a = np.fromfile(flat, np.float32); v = a[1:].reshape(-1, 9); n = 0
        for i, j, x, z in homes:
            q = v[int(i) * 3:int(j) * 3]; low = q[:, 1] < 0.35
            if not low.any(): continue
            feet = q[low][:, (0, 2)]; d = shapely.distance(shapely.points(feet), streets); front = feet[d < d.min() + 1.2]; y = self.at(front[:, 0], front[:, 1]); own = self.at(q[:, 0], q[:, 2])
            if np.ptp(own) < 0.005: continue
            q[~low, 1] += (y.max() * 0.7 + y.mean() * 0.3 - own)[~low]; n += 1
        a.tofile(path + '.bin'); return n

if __name__ == '__main__':       # settle <city> <name of a model in tools/raw/<city>>
    city, name = sys.argv[2:]; T = json.load(open(f'{ROOT}/tools/raw/{city}/town.json')); print(Hills(city).settle(f'{ROOT}/tools/raw/{city}/{name}', shapely.multilinestrings([shapely.linestrings([q[:2] for q in e['pts']]) for e in T['edges'] if len(e['pts']) > 1])), name, 'stand on slopes')
