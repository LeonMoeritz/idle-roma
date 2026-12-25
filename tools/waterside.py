"""The river inside a town: quay walls with a parapet, and stone bridges with arches the water runs on under. Used by tools/town_ground.py.

A bridge is planned flat like everything else; tools/heights.py lifts it in the middle, so there is air between the arches and the water."""
import math
import numpy as np
from shapely.geometry import LineString, Polygon
from shapely.ops import unary_union

PARAPET, THICK, DEEP = 0.5, 0.36, 3.4      # how high the wall along the quay is, how thick, and how far down it goes
DECK = 3.4                                 # half the width of a bridge
COURSES = 6                                # stone in courses, shaders/panes.gdshaderinc
rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
dim = lambda c, f: tuple(v * f for v in c)

class Waterside:
    def __init__(self, g, T, S, inside, fit=False):
        """g = the ground (tools/town_ground.py), T = town.json, S = colours: stone, cap, moss. inside(x, z) = is it in town?
        fit = the parapets of the bridges end at the wall of the quay, not all at the same length: their last pillars stood in the pavement of the corners. What a city
        puts on those pillars itself has to follow (`bridgeEnd()` in tools/web/js/streets.js)"""
        self.fit = fit; self.g, self.r, self.S, self.inside = g, T['river'], {k: rgb(v) for k, v in S.items()}, inside; self.level = T['river']['y']; self.over = []; self.deck, self.piece = DECK, 4      # quarters of a metre that make one piece of wall
        for e in T['edges']:
            if not e['bridge']: continue
            a, b = np.array(e['pts'][0][:2]), np.array(e['pts'][-1][:2]); u = (b - a) / np.linalg.norm(b - a); self.over.append((tuple((a + b) / 2), tuple(u)))
    def mid(self, z): r = self.r; return r['x'] + r['amp'] * math.sin(r['freq'] * (z + r['phase']))
    def face(self, P, look, col, kind=0, at=None):
        """A flat shape of 3 or 4 corners that looks towards `look`; at = where each corner is on the pattern, in metres"""
        P = [np.array(p, float) for p in P]; at = at or [(0, 0)] * len(P)
        n = np.cross(P[1] - P[0], P[2] - P[0]); n = n if np.linalg.norm(n) > 1e-9 else np.cross(P[2] - P[0], P[-1] - P[0])
        if np.dot(n, look) < 0: P, at = P[::-1], at[::-1]
        for i in range(1, len(P) - 1):
            for k in (0, i, i + 1): self.g.v.append((*P[k], *col, 0.0, 0.0, self.g.tag(kind, *at[k])))
    def bar(self, a, b, w, y0, y1, col, ends=False):
        """A low wall from a to b (x, z)"""
        a, b = np.array(a, float), np.array(b, float); d = (b - a) / max(1e-6, np.linalg.norm(b - a)); n = np.array([-d[1], d[0]]) * w / 2; at = lambda p, s, y: (p[0] + n[0] * s, y, p[1] + n[1] * s)
        for s in (-1, 1): self.face([at(a, s, y0), at(b, s, y0), at(b, s, y1), at(a, s, y1)], (n[0] * s, 0, n[1] * s), col)
        self.face([at(a, -1, y1), at(b, -1, y1), at(b, 1, y1), at(a, 1, y1)], (0, 1, 0), dim(col, 1.04))
        if ends:
            for p, s in ((a, -1), (b, 1)): self.face([at(p, -1, y0), at(p, 1, y0), at(p, 1, y1), at(p, -1, y1)], (d[0] * s, 0, d[1] * s), col)
    def by_bridge(self, x, z):
        """How far beside the middle of the next bridge that is"""
        out = 99.0
        for c, u in self.over:
            d = (x - c[0], z - c[1])
            if abs(d[0] * u[0] + d[1] * u[1]) < self.r['half'] + 3: out = min(out, abs(-d[0] * u[1] + d[1] * u[0]))
        return out
    def end(self, c, u, k, d):
        """How far from the middle of a bridge the last pillar of its parapet stands; k = which end, d = which side"""
        if not self.fit: return self.r['half'] + 0.55
        o = d * (DECK - 0.13); bank = k * (1 if u[0] > 0 else -1); s = self.r['half']
        for _ in range(30): x, z = c[0] + u[0] * k * s - u[1] * o, c[1] + u[1] * k * s + u[0] * o; s -= 0.7 * bank * (x - self.mid(z) - bank * self.r['half']) / abs(u[0])
        return s + 0.1      # so its far side is that of the wall
    def pillars(self):
        """The last pillars of the parapets, seen from above"""
        out = []
        for c, u in self.over:
            for k in (-1, 1):
                for d in (-1, 1): s, o = k * self.end(c, u, k, d), d * (DECK - 0.13); out.append(Polygon([(c[0] + u[0] * a - u[1] * b, c[1] + u[1] * a + u[0] * b) for a, b in ((s - 0.34, o - 0.37), (s + 0.34, o - 0.37), (s + 0.34, o + 0.37), (s - 0.34, o + 0.37))]))
        return unary_union(out)
    def solid(self):
        """What nobody walks through at the bridges: parapets and their pillars, seen from above. The walls of the quays: `river` of tools/town_ground.py and THICK"""
        out = [self.pillars()]
        for c, u in self.over:
            at = lambda s, o: (c[0] + u[0] * s - u[1] * o, c[1] + u[1] * s + u[0] * o)
            for d in (-1, 1):
                o = d * (DECK - 0.13); a, b = -self.end(c, u, -1, d), self.end(c, u, 1, d); out.append(LineString([at(a, o), at(b, o)]).buffer(0.15, cap_style='flat'))
        return unary_union(out)
    def quays(self, z0, z1):
        r, S = self.r, self.S; run = lambda o, zs: [(self.mid(z) + o, z) for z in zs]
        for k in (-1, 1):
            zs = np.arange(z0, z1 + 0.01, 0.25); P = [p for p in run(k * r['half'], zs)]
            keep = [self.inside(*p) for p in P]; s = 0.0; i = 0
            N = []                                                     # straight away from the water, so that the wall has the same width everywhere
            for j in range(len(P)): a, b = P[max(0, j - 1)], P[min(len(P) - 1, j + 1)]; d = math.dist(a, b); t = ((b[0] - a[0]) / d, (b[1] - a[1]) / d); N.append((k * t[1], -k * t[0]))
            while i < len(P) - 1:
                if not keep[i]: i += 1; continue                       # the wall begins and ends to the hand where it shall
                clear = lambda j: self.by_bridge(*P[j]) > self.deck - 0.25
                j = i + 1                                              # pieces of a metre, but one ends exactly where a bridge begins
                while j < len(P) - 1 and j - i < self.piece and clear(j) == clear(i) and keep[j + 1]: j += 1
                if keep[i] and keep[j]:
                    a, b, na, nb = P[i], P[j], N[i], N[j]; l = math.dist(a, b); high = clear(i) and clear(j); top = PARAPET if high else 0.02; look = (-na[0], 0, -na[1]); line = self.level + 0.34
                    for y0, y1, c in ((line, top, S['stone']), (self.level - 0.5, line, S['moss'])):
                        n = max(1, math.ceil((y1 - y0) / 1.6))
                        for q in range(n):
                            u, v = y0 + (y1 - y0) * q / n, y0 + (y1 - y0) * (q + 1) / n; w = lambda y: y - self.level - 0.4
                            self.face([(a[0], u, a[1]), (b[0], u, b[1]), (b[0], v, b[1]), (a[0], v, a[1])], look, c, COURSES, [(s, w(u)), (s + l, w(u)), (s + l, w(v)), (s, w(v))])
                    if high:
                        o = lambda p, n, d, y: (p[0] + n[0] * d, y, p[1] + n[1] * d)
                        self.face([o(a, na, THICK, 0.0), o(b, nb, THICK, 0.0), o(b, nb, THICK, top), o(a, na, THICK, top)], (na[0], 0, na[1]), dim(S['stone'], 0.97))
                        E = [(-0.06, top - 0.02), (-0.06, top + 0.1), (THICK + 0.06, top + 0.1), (THICK + 0.06, top - 0.02)]      # the coping
                        for (d0, y0), (d1, y1), look_ in ((E[0], E[1], (-na[0], 0, -na[1])), (E[1], E[2], (0, 1, 0)), (E[2], E[3], (na[0], 0, na[1]))): self.face([o(a, na, d0, y0), o(b, nb, d0, y0), o(b, nb, d1, y1), o(a, na, d1, y1)], look_, S['cap'])
                    s = (s + l) % 7.2
                i = j
    def bridge(self, c, u, spans=3):
        """Arches, piers, a parapet with balusters; c = its middle, u = the way across the river"""
        half, S, g = self.r['half'], self.S, self; L = half + 0.55; v = (-u[1], u[0]); at = lambda s, o, y: (c[0] + u[0] * s + v[0] * o, y, c[1] + u[1] * s + v[1] * o)
        pier = 0.85; wide = np.array([1.0, 1.25, 1.0] if spans == 3 else [1.0] * spans); wide = wide / wide.sum() * (2 * half - pier * (spans - 1)); foot = self.level + 0.12; edges = []; x = -half; E = {(k, d): self.end(c, u, k, d) for k in (-1, 1) for d in (-1, 1)}
        for w in wide: edges.append((x, x + w)); x += w + pier
        crown = lambda i: -0.42 + 0.06 * (i == spans // 2)
        def under(s):
            for i, (a, b) in enumerate(edges):
                if a < s < b: q = (2 * s - a - b) / (b - a); return foot + (crown(i) - foot) * math.sqrt(max(0.0, 1 - q * q) ) ** 0.9
            return self.level - 0.6
        cuts_ = sorted({round(float(s), 3) for a, b in edges for s in (a + (b - a) * (0.5 - 0.5 * np.cos(np.linspace(0, math.pi, 13))))} | {-L, L} | {round(float(s), 3) for s in np.arange(-L, L, 0.8)})
        for d in (-1, 1):
            out = (v[0] * d, 0, v[1] * d); o = d * DECK; A, B = -E[-1, d], E[1, d]; cuts = [A, *(s for s in cuts_ if A + 0.01 < s < B - 0.01), B]
            for a, b in zip(cuts, cuts[1:]):
                m = (a + b) / 2; hollow = any(p < m < q for p, q in edges); ya, yb = (under(a + 1e-4), under(b - 1e-4)) if hollow else (self.level - 0.6,) * 2
                self.face([at(a, o, ya), at(b, o, yb), at(b, o, 0.1), at(a, o, 0.1)], out, S['stone'], COURSES, [(a, ya + 1), (b, yb + 1), (b, 1.1), (a, 1.1)])
                self.face([at(a, o + d * 0.09, -0.1), at(b, o + d * 0.09, -0.1), at(b, o + d * 0.09, 0.12), at(a, o + d * 0.09, 0.12)], out, S['cap']); self.face([at(a, o, -0.1), at(b, o, -0.1), at(b, o + d * 0.09, -0.1), at(a, o + d * 0.09, -0.1)], (0, -1, 0), dim(S['stone'], 0.7))      # a band of stone
                if hollow:                                             # the stones of the arch, a little in front of the wall, and the vault
                    e = lambda s, y: at(s, o + d * 0.05, y); t = lambda s, y: min(y + 0.2, -0.1)
                    self.face([e(a, ya), e(b, yb), e(b, t(b, yb)), e(a, t(a, ya))], out, S['cap'])
                    if d > 0: self.face([at(a, -DECK, ya), at(b, -DECK, yb), at(b, DECK, yb), at(a, DECK, ya)], (0, -1, 0), dim(S['stone'], 0.5))
            for (_, a), (b, _) in zip(edges, edges[1:]):               # the piers: pointed towards the current
                m = (a + b) / 2; top = foot + 0.5
                for e in (a, b): self.face([at(e, o, self.level - 0.6), at(m, o + d * 0.62, self.level - 0.6), at(m, o + d * 0.62, top), at(e, o, top)], (u[0] * (e - m) + out[0], 0, u[1] * (e - m) + out[2]), S['stone'])
                self.face([at(a, o, top), at(m, o + d * 0.62, top), at(m, o, top + 0.4)], (-u[0] + out[0], 2, -u[1] + out[2]), S['cap']); self.face([at(b, o, top), at(m, o + d * 0.62, top), at(m, o, top + 0.4)], (u[0] + out[0], 2, u[1] + out[2]), S['cap'])
            # the parapet
            o = d * (DECK - 0.13); n = round((B - A) / 0.42); flat = lambda s: at(s, o, 0)[::2]
            for i in range(n):
                a, b = A + (B - A) * i / n, A + (B - A) * (i + 1) / n; self.bar(flat(a), flat(b), 0.26, 0.08, 0.2, S['stone']); self.bar(flat(a), flat(b), 0.3, 0.58, 0.7, S['cap'])
                m = (a + b) / 2; self.bar(flat(m - 0.075), flat(m + 0.075), 0.15, 0.2, 0.58, S['cap'], True)
            for s in (A, B): self.bar(flat(s - 0.28), flat(s + 0.28), 0.62, 0.0, 0.92, S['stone'], True); self.bar(flat(s - 0.34), flat(s + 0.34), 0.74, 0.92, 1.04, S['cap'], True)
    def build(self, z0, z1):
        self.quays(z0, z1)
        for c, u in self.over: self.bridge(c, u)
