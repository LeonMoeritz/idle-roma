"""Lays out the waiting line of every sight that sells tickets. Each has its own style: ropes that wind to and fro, a rail,
   a hedge, or just people one behind the other. A line gets longer with its level but keeps its style.
   python tools/queues.py [city ...]     reads data/<city>.json and tools/raw/<city>/walk.map and writes
     tools/raw/<city>/<sight>_line<0..5>.bin   ropes, posts and the ticket desk, for tools/build_models.gd
     data/<city>_walk.bin                      the walking map without the ground the lines need
     data/<city>.json                          per sight "slots" (first in line first), "tail" (where people join) and "post" (the guide)
   Then run tools/routes.gd, which works out all the ways between these places, and: python tools/queues.py join [city ...]
   Last: python tools/queues.py extra [city ...]     the second ticket desk and the sign of the fast lane, both in the style of
     the line, where no way of anybody passes: tools/raw/<city>/<sight>_desk.bin and _fast.bin, and per sight "fast", the way
     from the end of the line past it to the way out. Then tools/build_models.gd with the word "lines"."""
import json, math, os, shutil, sys
import numpy as np

STEP, FIRST, MORE, LEVELS = 0.56, 6, 2, 6      # metres between two people; people in line at level 0; more with each level
MOST = FIRST + MORE * (LEVELS - 1)
SMALL = 0.74     # desks, ropes and signs are drawn for people of the old size: so much smaller they fit those of today (Glide.SCALE)

# shape: snake = to and fro between ropes, along = beside the fence, out = straight towards the street, wrap = round the flower bed; then what stands beside it, its colours, and who sells the tickets
STYLE = {
    'pantheon': ('snake', 'rope', ('#e0b545', '#b3202c'), 'desk', '#b3202c'),
    'forum': ('wrap', 'stone', ('#e8d6b0', '#8d7a60'), 'parasol', '#d9853b'),
    'colosseum': ('snake', 'belt', ('#5a6270', '#c9372f'), 'kiosk', '#c9372f'),
    'castel': ('out', 'chain', ('#4a4f5c', '#7b8494'), 'sentry', '#8a2f3a'),
    'circus': ('snake', 'wood', ('#8a5a35', '#b07a48'), 'stall', '#d8452f'),
    'peter': ('snake', 'rope', ('#e0b545', '#6b3fa0'), 'sentry', '#f2c230'),
    'moulin': ('out', 'rope', ('#e0b545', '#c2182f'), 'kiosk', '#c2182f'),
    'arc': ('wrap', 'chain', ('#42557a', '#8c97a8'), 'parasol', '#2f62c9'),
    'dame': ('along', None, (), 'desk', '#6f7f98'),
    'louvre': ('snake', 'belt', ('#8c98a6', '#26324a'), 'glass', '#9fd8ea'),
    'eiffel': ('snake', 'crowd', ('#a8b0ba', '#a8b0ba'), 'kiosk', '#8a6a48'),
    'therme': ('along', 'hedge', ('#5f9a48', '#b98a5a'), 'glass', '#7cc7d8'),
    'hirt': ('out', None, (), 'desk', '#a86a3c'),
    'stollen': ('wrap', 'wood', ('#6a4a34', '#8a6446'), 'hut', '#8a5a38'),
    'ski': ('snake', 'crowd', ('#d8452f', '#e8ecef'), 'hut', '#c9372f'),
    'steg': ('out', 'chain', ('#7b5a40', '#c9a56a'), 'hut', '#a8754a'),
    'sphinx': ('out', 'palm', ('#a87a48', '#e0c48a'), 'parasol', '#2f8fb0'),
    'khan': ('along', None, (), 'stall', '#b3413a'),
    'simbel': ('snake', 'palm', ('#a87a48', '#e0c48a'), 'stall', '#3a7fb0'),
    'citadel': ('wrap', 'stone', ('#ead2a4', '#a88a60'), 'sentry', '#2f7f6f'),
    'giza': ('snake', 'belt', ('#c79a4a', '#2f62c9'), 'kiosk', '#d9a03a'),
    'inari': ('out', 'bamboo', ('#b9a85a', '#cfc27a'), 'counter', '#d8432f'),
    'zen': ('wrap', 'pebble', ('#8f948c', '#b5b8ae'), 'counter', '#4a5a6a'),
    'kinkaku': ('snake', 'bamboo', ('#b9a85a', '#cfc27a'), 'counter', '#c9a23a'),
    'pagoda': ('along', None, (), 'counter', '#a8332a'),
    'castle': ('snake', 'wood', ('#3f3a44', '#6a5a50'), 'counter', '#3a5a8a'),
    'gallery': ('along', None, (), 'stall', '#e8b230'),
    'tor': ('out', 'rope', ('#c9a24a', '#8a2f3a'), 'desk', '#8a2f3a'),
    'reichstag': ('snake', 'crowd', ('#a8b0ba', '#a8b0ba'), 'sentry', '#3f4a5c'),
    'berlinerdom': ('wrap', 'chain', ('#4a6a60', '#8fa89c'), 'desk', '#4f8f7c'),
    'fernsehturm': ('snake', 'belt', ('#c4cad2', '#c9372f'), 'kiosk', '#c9372f'),
    'pearl': ('snake', 'belt', ('#c4cad2', '#c2487c'), 'kiosk', '#c2487c'),
    'garden': ('out', 'bamboo', ('#b9a85a', '#cfc27a'), 'counter', '#a8332a'),
    'bund': ('along', None, (), 'counter', '#8a6a3a'),
    'jingan': ('out', 'rope', ('#c9a24a', '#c8282a'), 'counter', '#c8282a'),
    'trees': ('along', None, (), 'stall', '#5fae55'),
    'stars': ('wrap', 'chain', ('#3f4f7a', '#7fd0ff'), 'desk', '#2f3f8a'),
    'dream': ('snake', 'rope', ('#e8b8d0', '#8a5bff'), 'kiosk', '#e0527a'),
    'tower': ('snake', 'belt', ('#c4cad2', '#19b4d8'), 'kiosk', '#19b4d8'),
}
OPEN = ('trevi', 'steps')      # no tickets, no line

def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
def shade(c, f): return tuple(min(1, v * f) for v in c)

class Kit:
    """Triangles in the raw format of tools/export.js: x y z, r g b, sway, glow, tag"""
    def __init__(self): self.v = []
    def hull(self, faces, col, glow=0.0):
        mid = np.mean([p for f in faces for p in f], axis=0)
        for f in faces:
            for i in range(1, len(f) - 1):
                a, b, c = (np.array(q, float) for q in (f[0], f[i], f[i + 1]))
                if np.dot(np.cross(b - a, c - a), (a + b + c) / 3 - mid) < 0: b, c = c, b
                for p in (a, b, c): self.v.append((*p, *col, 0.0, glow, 0.0))
    def prism(self, ring0, y0, ring1, y1, col, glow=0.0):
        A = [(x, y0, z) for x, z in ring0]; B = [(x, y1, z) for x, z in ring1]; n = len(A)
        self.hull([[A[i], A[(i + 1) % n], B[(i + 1) % n], B[i]] for i in range(n)] + [B, A], col, glow)
    def post(self, x, z, r, y0, y1, col, r1=None, n=6):
        ring = lambda q: [(x + math.cos(i * math.tau / n) * q, z + math.sin(i * math.tau / n) * q) for i in range(n)]
        self.prism(ring(r), y0, ring(r if r1 is None else r1), y1, col)
    def ball(self, x, y, z, r, col, sy=1.0):
        P = [(x + r, y, z), (x, y, z + r), (x - r, y, z), (x, y, z - r)]; t, b = (x, y + r * sy, z), (x, y - r * sy, z)
        self.hull([[P[i], P[(i + 1) % 4], q] for i in range(4) for q in (t, b)], col)
    def beam(self, a, b, w, h, col):
        """A bar from a to b (x y z); w wide, h high"""
        a, b = np.array(a, float), np.array(b, float); d = b - a; l = math.hypot(d[0], d[2])
        if l < 1e-3: return
        s = np.array([-d[2] / l, 0, d[0] / l]) * w / 2; u = np.array([0, h / 2, 0])
        A = [a - s - u, a + s - u, a + s + u, a - s + u]; B = [q + d for q in A]
        self.hull([[A[i], A[(i + 1) % 4], B[(i + 1) % 4], B[i]] for i in range(4)] + [A, B], col)
    def save(self, path):
        a = np.array(self.v, np.float32).ravel(); np.concatenate([[len(self.v)], a]).astype(np.float32).tofile(path)

class At:
    """A place with its own directions: across (x) and to the front (z)"""
    def __init__(self, k, o, f): self.k, self.o, self.f = k, o, f; self.r = (f[1], -f[0])
    def p(self, x, z): return (self.o[0] + self.r[0] * x + self.f[0] * z, self.o[1] + self.r[1] * x + self.f[1] * z)
    def box(self, x, z, w, d, y0, y1, col, w1=None, d1=None, glow=0.0):
        ring = lambda a, b: [self.p(x - a / 2, z - b / 2), self.p(x + a / 2, z - b / 2), self.p(x + a / 2, z + b / 2), self.p(x - a / 2, z + b / 2)]
        self.k.prism(ring(w, d), y0, ring(w if w1 is None else w1, d if d1 is None else d1), y1, col, glow)
    def post(self, x, z, r, y0, y1, col, r1=None, n=6): self.k.post(*self.p(x, z), r, y0, y1, col, r1, n)

G = 0.1   # height of the paving
WHITE, DARK, WOOD = rgb('#fbf4e4'), rgb('#4a3a34'), rgb('#9a6a42')
def desk(a, kind, c):
    c = rgb(c); d = shade(c, 0.72)
    if kind == 'desk':          # a small counter with a lamp
        a.box(0, 0, 1.06, 0.56, G, G + 0.08, shade(WOOD, 0.6)); a.box(0, 0, 0.98, 0.48, G + 0.08, G + 0.78, WOOD); a.box(0, 0, 1.14, 0.62, G + 0.78, G + 0.85, shade(WOOD, 0.7))
        for x in (-0.32, 0.0, 0.32): a.box(x, 0.25, 0.26, 0.04, G + 0.18, G + 0.68, shade(WOOD, 1.18)); a.box(x, 0.275, 0.18, 0.03, G + 0.24, G + 0.62, c if x == 0 else shade(WOOD, 0.85))
        a.post(-0.4, 0, 0.09, G + 0.85, G + 0.88, d, None, 8); a.post(-0.4, 0, 0.025, G + 0.88, G + 1.12, DARK); a.box(-0.4, 0, 0.24, 0.24, G + 1.1, G + 1.28, rgb("#ffe9ae"), 0.1, 0.1, 0.5)
        a.box(0.02, 0.02, 0.3, 0.2, G + 0.85, G + 0.88, WHITE); a.box(0.02, 0.02, 0.02, 0.21, G + 0.85, G + 0.89, d); a.box(0.38, -0.02, 0.2, 0.26, G + 0.85, G + 1.0, d); a.post(0.24, 0.18, 0.05, G + 0.85, G + 0.9, (0.93, 0.7, 0.25), None, 8)
    elif kind == 'parasol':
        a.box(0, 0, 0.9, 0.5, G, G + 0.76, WHITE); a.box(0, 0.27, 0.9, 0.05, G + 0.24, G + 0.6, c); a.post(0, -0.32, 0.04, G, G + 2.2, DARK)
        for i in range(8):
            p, q = (a.p(math.cos(t) * 1.05, math.sin(t) * 1.05 - 0.32) for t in (i * math.tau / 8, (i + 1) * math.tau / 8)); t = a.p(0, -0.32)
            a.k.hull([[(p[0], G + 1.92, p[1]), (q[0], G + 1.92, q[1]), (t[0], G + 2.42, t[1])], [(p[0], G + 1.92, p[1]), (q[0], G + 1.92, q[1]), (t[0], G + 1.96, t[1])]], c if i % 2 else WHITE)
    elif kind == 'kiosk':
        a.box(0, 0, 1.15, 1.0, G, G + 1.0, WHITE); a.box(0, -0.08, 1.05, 0.8, G + 1.0, G + 1.55, DARK); a.box(0, 0.5, 1.2, 0.24, G + 0.92, G + 1.0, WOOD)
        for x in (-0.53, 0.53): a.box(x, 0.42, 0.08, 0.1, G + 1.0, G + 1.6, WHITE)
        a.box(0, 0, 1.15, 1.0, G + 1.55, G + 1.7, c); a.box(0, 0.05, 1.5, 1.4, G + 1.7, G + 2.15, c, 0.15, 0.15)
    elif kind == 'sentry':      # tall and narrow, with stripes
        for i in range(4): a.box(0, 0, 0.8, 0.8, G + i * 0.45, G + i * 0.45 + 0.45, c if i % 2 else WHITE)
        a.box(0, 0.4, 0.46, 0.04, G + 0.1, G + 1.55, DARK); a.box(0, 0, 0.98, 0.98, G + 1.8, G + 2.3, d, 0.06, 0.06)
    elif kind == 'stall':
        a.box(0, 0, 1.25, 0.6, G, G + 0.75, WOOD); a.box(0, 0, 1.35, 0.7, G + 0.75, G + 0.82, shade(WOOD, 0.75))
        for x in (-0.6, 0.6): a.post(x, -0.3, 0.04, G, G + 1.95, DARK, None, 5); a.post(x, 0.42, 0.04, G, G + 1.6, DARK, None, 5)
        for i in range(5):
            x0, x1 = -0.72 + i * 0.288, -0.72 + (i + 1) * 0.288; P = [a.p(x0, -0.42), a.p(x1, -0.42), a.p(x1, 0.6), a.p(x0, 0.6)]; Y = [G + 2.0, G + 2.0, G + 1.56, G + 1.56]
            a.k.hull([[(p[0], y + e, p[1]) for p, y in zip(P, Y)] for e in (0, 0.06)], c if i % 2 == 0 else WHITE)
    elif kind == 'glass':
        a.box(0, 0, 1.05, 0.9, G, G + 0.7, shade(c, 0.6)); a.box(0, 0, 0.98, 0.84, G + 0.7, G + 1.65, c, glow=0.25); a.box(0, 0, 1.25, 1.1, G + 1.65, G + 1.78, WHITE)
    elif kind == 'hut':         # planks and a pitched roof
        for i in range(5): a.box(0, 0, 1.05, 0.9, G + i * 0.32, G + i * 0.32 + 0.32, c if i % 2 else shade(c, 0.86))
        a.box(0, 0.46, 0.62, 0.05, G + 0.85, G + 1.35, DARK); a.box(0, 0.52, 0.8, 0.2, G + 0.78, G + 0.85, WOOD); a.box(0, 0, 1.4, 1.3, G + 1.6, G + 2.2, rgb('#6b5146'), 1.4, 0.04)
    elif kind == 'counter':     # a wooden counter with a short curtain
        a.box(0, 0, 1.1, 0.6, G, G + 0.78, rgb('#6b4a38')); a.box(0, 0, 1.2, 0.7, G + 0.78, G + 0.85, rgb('#a98767'))
        for x in (-0.5, 0.5): a.post(x, 0, 0.045, G + 0.85, G + 1.75, rgb('#6b4a38'), None, 5)
        for i in range(3): a.box(-0.32 + i * 0.32, 0.02, 0.28, 0.04, G + 1.3, G + 1.62, c)
        a.box(0, 0, 1.5, 0.95, G + 1.75, G + 2.02, rgb('#4b4550'), 1.2, 0.3)

def beside(k, kind, cols, P):
    """Posts and what hangs between them along the points P"""
    a, b = (rgb(c) for c in cols); n = len(P)
    if kind == 'hedge':
        for i in range(n - 1):
            k.beam((P[i][0], G + 0.12, P[i][1]), (P[i + 1][0], G + 0.12, P[i + 1][1]), 0.32, 0.24, b); k.beam((P[i][0], G + 0.42, P[i][1]), (P[i + 1][0], G + 0.42, P[i + 1][1]), 0.28, 0.4, a)
        return
    for i, (x, z) in enumerate(P):
        if kind in ('rope', 'belt'): k.post(x, z, 0.16, G, G + 0.05, a); k.post(x, z, 0.045, G + 0.05, G + 0.86, a); k.ball(x, G + 0.92, z, 0.09, a) if kind == 'rope' else k.post(x, z, 0.075, G + 0.8, G + 0.92, shade(a, 0.7))
        elif kind == 'stone': k.post(x, z, 0.17, G, G + 0.62, a, 0.13); k.ball(x, G + 0.68, z, 0.15, a, 0.7)
        elif kind == 'chain': k.post(x, z, 0.09, G, G + 0.74, a, 0.07); k.ball(x, G + 0.8, z, 0.1, a)
        elif kind == 'bamboo': k.post(x, z, 0.06, G, G + 0.82, a, None, 5)
        elif kind == 'pebble': k.ball(x, G + 0.14, z, 0.2, a, 0.75)
        elif kind in ('wood', 'palm'): k.post(x, z, 0.075, G, G + 0.85, a, None, 5)
    for i in range(n - 1):
        (x, z), (u, w) = P[i], P[i + 1]; m = ((x + u) / 2, (z + w) / 2); l = math.hypot(u - x, w - z)
        if kind in ('rope', 'palm', 'chain', 'stone'):
            y, s, t = {'rope': (0.8, 0.17, 0.06), 'palm': (0.74, 0.16, 0.08), 'chain': (0.68, 0.2, 0.045), 'stone': (0.54, 0.14, 0.05)}[kind]; s *= min(1, l / 1.4)
            Q = [(x, G + y, z), (x + (m[0] - x) * 0.55, G + y - s * 0.8, z + (m[1] - z) * 0.55), (u + (m[0] - u) * 0.55, G + y - s * 0.8, w + (m[1] - w) * 0.55), (u, G + y, w)]
            for p, q in zip(Q, Q[1:]): k.beam(p, q, t, t, b)
        elif kind == 'belt': k.beam((x, G + 0.78, z), (u, G + 0.78, w), 0.035, 0.1, b)
        elif kind == 'wood': [k.beam((x, G + y, z), (u, G + y, w), 0.06, 0.1, b) for y in (0.4, 0.76)]
        elif kind == 'bamboo': [k.beam((x, G + y, z), (u, G + y, w), 0.06, 0.06, b) for y in (0.32, 0.68)]
        elif kind == 'pebble': k.ball(m[0], G + 0.1, m[1], 0.15, b, 0.7)
        elif kind == 'crowd':
            f = 0.06 / max(l, 0.1); A = (x + (u - x) * f, z + (w - z) * f); B = (u - (u - x) * f, w - (w - z) * f)
            for y in (0.14, 0.86): k.beam((A[0], G + y, A[1]), (B[0], G + y, B[1]), 0.05, 0.05, a)
            for j in range(int(l / 0.22) + 1): q = j / max(1, int(l / 0.22)); k.post(A[0] + (B[0] - A[0]) * q, A[1] + (B[1] - A[1]) * q, 0.022, G + 0.14, G + 0.86, a if j % 4 == 0 else b, None, 4)
            for q in (A, B): k.post(q[0], q[1], 0.035, G, G + 0.9, a, None, 4)

def small(k, draw, at=None, to=(0, 1)):
    """Draws something so much smaller: at a place of its own, or, for what stands along a line, only lower"""
    q = Kit(); draw(At(q, (0, 0), (0, 1)) if at else q); r = (to[1], -to[0])
    for x, y, z, *rest in q.v:
        if at: x, z = at[0] + (r[0] * x + to[0] * z) * SMALL, at[1] + (r[1] * x + to[1] * z) * SMALL
        k.v.append((x, G + (y - G) * SMALL, z, *rest))

def cut(P, s0, s1):
    """The part of a line of points between two distances from its start"""
    out, s = [], 0.0
    for (ax, az), (bx, bz) in zip(P, P[1:]):
        l = math.hypot(bx - ax, bz - az)
        if l < 1e-6: continue
        a, b = max(s0, s), min(s1, s + l)
        if b > a:
            for t in (a, b):
                q = (ax + (bx - ax) * (t - s) / l, az + (bz - az) * (t - s) / l)
                if not out or math.hypot(out[-1][0] - q[0], out[-1][1] - q[1]) > 1e-4: out.append(q)
        s += l
    return out
def length(P): return sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(P, P[1:]))
def shift(P, d):
    """The same line, d further to its right, with proper corners"""
    out = []
    for i, p in enumerate(P):
        n = []
        for a, b in ((i - 1, i), (i, i + 1)):
            if a < 0 or b >= len(P): continue
            u = (P[b][0] - P[a][0], P[b][1] - P[a][1]); l = math.hypot(*u) or 1; n.append((-u[1] / l, u[0] / l))
        q = n[0] if len(n) == 1 else (n[0][0] + n[1][0], n[0][1] + n[1][1]); f = 1 if len(n) == 1 else 1 / max(0.3, (q[0] ** 2 + q[1] ** 2) / 2)
        out.append((p[0] + q[0] * d * f, p[1] + q[1] * d * f))
    return out
def posts(P, gap=1.1):
    """Corners, and posts in between not too far apart"""
    out = [P[0]]
    for a, b in zip(P, P[1:]):
        l = math.hypot(b[0] - a[0], b[1] - a[1]); n = max(1, round(l / gap))
        out += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(1, n + 1)]
    return out

def build(city):
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); g = D['grid']; W, H, S = g['W'], g['H'], g['S']
    raw = np.fromfile(f'tools/raw/{city}/walk.map', np.uint8); ok = raw[:W * H].reshape(H, W).copy()
    X, Z = np.meshgrid(g['X0'] + (np.arange(W) + 0.5) * S, g['Z0'] + (np.arange(H) + 0.5) * S)
    def at(m, p):
        i, j = int((p[0] - g['X0']) // S), int((p[1] - g['Z0']) // S); return m[j, i] if 0 <= i < W and 0 <= j < H else 0
    def near(P, r):
        """All squares within r of a line of points"""
        x, z = np.array(P).T; i0, i1 = (int(np.clip((v - g['X0']) // S, 0, W - 1)) for v in (x.min() - r - 1, x.max() + r + 1)); j0, j1 = (int(np.clip((v - g['Z0']) // S, 0, H - 1)) for v in (z.min() - r - 1, z.max() + r + 1))
        box = (slice(j0, j1 + 1), slice(i0, i1 + 1)); A, B = X[box], Z[box]; m = np.zeros(A.shape, bool)
        for a, b in zip(P, P[1:] if len(P) > 1 else P):
            u = (b[0] - a[0], b[1] - a[1]); l = u[0] ** 2 + u[1] ** 2; t = np.clip(((A - a[0]) * u[0] + (B - a[1]) * u[1]) / l, 0, 1) if l else 0; m |= (A - a[0] - u[0] * t) ** 2 + (B - a[1] - u[1] * t) ** 2 < r * r
        return box, m
    def local(m, p, to, R=12.0):
        """Can somebody at p walk to that place without going far?"""
        i0, j0 = int((p[0] - g['X0']) // S), int((p[1] - g['Z0']) // S); i1, j1 = int((to[0] - g['X0']) // S), int((to[1] - g['Z0']) // S); seen = {(j0, i0)}; todo = [(j0, i0)]
        while todo:
            j, i = todo.pop()
            if j == j1 and i == i1: return True
            if math.hypot(j - j0, i - i0) * S > R: continue
            for c in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
                if c not in seen and 0 <= c[0] < H and 0 <= c[1] < W and m[c]: seen.add(c); todo.append(c)
        return False
    def spread(m, p):
        """Everything that can be reached from there on foot"""
        a = (int((p[1] - g['Z0']) // S), int((p[0] - g['X0']) // S)); seen = np.zeros(m.shape, bool); seen[a] = True; todo = [a]
        while todo:
            j, i = todo.pop()
            for c in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
                if 0 <= c[0] < H and 0 <= c[1] < W and m[c] and not seen[c]: seen[c] = True; todo.append(c)
        return seen
    start = D['starts']['parking'][0]; keys = [q['stages'][1]['exit'] for q in D['sites'].values()] + [p for l in D['starts'].values() for p in l] + D['doors'] + [s['stand'] for s in D['bus']['stops']]
    whole = spread(ok > 0, start); keys = [p for p in keys if at(whole, p)]
    said = []
    for id, q in D['sites'].items():
        h, u = q['head'], q['dir']; v = (-u[1], u[0]); E = q['stages'][1]['exit']; ea = (E[0] - h[0]) * v[0] + (E[1] - h[1]) * v[1]; away = -1 if ea > 0 else 1
        P2 = lambda a, o: (h[0] + v[0] * a + u[0] * o, h[1] + v[1] * a + u[1] * o)
        if id in OPEN:
            q['slots'] = []; q['tail'] = next(p for o in (1.6, 2.0, 2.4, 1.2, 0.8, 2.8) if at(ok, p := P2(0, o)) in (1, 2)); q['post'] = next(p for a, o in ((1.9, 1), (-1.9, 1), (2.4, 1.2), (-2.4, 1.2), (1.5, 2), (-1.5, 2)) if at(ok, p := P2(a, o)) in (1, 2)); continue
        shape, kind, cols, booth, col = STYLE[id]; best = None
        fold = lambda side, o0, lanes, L: [(0, 0.4), (0, o0)] + [q for n in range(lanes) for q in [(side * L if n % 2 == 0 else 0, o0 + n * 0.8), (side * L if n % 2 == 0 else 0, o0 + (n + 1) * 0.8)][:2 if n < lanes - 1 else 1]]
        snakes = lambda sd: [(0, fold(sd, o, n, l)) for o in (0.8, 1.0, 1.25) for n in (3, 4, 2) for l in (3.4, 2.9, 2.5, 3.9, 2.1)]
        shapes = []
        for side in (away, -away):
            if shape == 'snake': new = snakes(side)
            elif shape == 'along': new = [(8, fold(side, o, n, l)) for o in (0.8, 1.0, 1.25) for n in (1, 2) for l in (8.8, 7.6, 6.5, 5.5, 4.6, 4, 3.4)]
            elif shape == 'out': new = [(8, [(0, 0.45), (0, o), (d * 8.5, o + t)]) for o in (4.6, 4.2, 3.8, 3.4, 3.0, 2.6) for d in (side,) for t in (0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4)]
            else: new = [(8, [(0, 0.45), (0, o), (side * a, o), (side * a, e), (side * 9.5, e + t)]) for o in (0.95, 1.3) for a in (3.6, 3.0, 2.4) for e in (4.4, 4.0, 3.6, 3.2) for t in (0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4)]
            shapes += [(bonus - (0 if side == away else 4), P) for bonus, P in new + ([] if shape == 'snake' else [(-9, P) for _, P in snakes(side)])]
        for bonus, P in shapes:
            P = [P2(*p) for p in P]; T = length(P); most = min(MOST, int((T - 0.15) / STEP))
            if most < 8: continue
            # where it stops being free
            s = 0.0
            while s < T and at(ok, cut(P, max(0, s - 0.01), s + 0.01)[0]) in (1, 2): s += 0.12
            most = min(most, int((s - 0.15) / STEP))
            if most < 8 or best and most * 10 + bonus <= best[0]: continue      # cannot get better
            Q = cut(P, 0, 0.15 + (most - 1) * STEP); m = ok > 0; box, near_ = near(Q, 0.52); m = m.copy(); m[box] &= ~near_
            if math.dist(E, min(Q, key=lambda p: math.dist(p, E))) < 1.35: continue
            # people join from any side that is still free
            end, prev = Q[-1], Q[-2]; f = math.atan2(end[1] - prev[1], end[0] - prev[0])
            tails = [t for d in (0, 0.6, -0.6, 1.2, -1.2, 1.6, -1.6) for r in (0.75, 0.95) if at(m, t := (end[0] + math.cos(f + d) * r, end[1] + math.sin(f + d) * r)) and at(ok, t) != 3]
            tail = next((t for t in tails if local(m, t, E)), None)
            if not tail: continue
            # whoever only walks by gets past it on the pavement, without stepping onto the road: a shorter line rather than a barrier
            by = m & (ok != 3); box, near_ = near(cut(P, 0, max(0.5, length(Q) - 1.0)), 0.85); by[box] &= ~near_; past = next((t for t in tails if local(by, t, E)), None); tail = past or tail
            score = most * 10 + bonus - (0 if past else 45)
            whole = spread(m, start)       # the town stays in one piece
            if not at(whole, tail) or not all(at(whole, p) for p in keys): continue
            if best is None or score > best[0]: best = (score, 1 if (Q[-1][0] - h[0]) * v[0] + (Q[-1][1] - h[1]) * v[1] > 0 else -1, Q, tail, most, bool(past))
        if not best: raise SystemExit(f'{city} {id}: no room for a line')
        _, side, Q, tail, most, past = best
        q['slots'] = [[round(v, 2) for v in cut(Q, max(0, 0.15 + i * STEP - 0.001), 0.15 + i * STEP + 0.001)[0]] for i in range(most)]; q['tail'] = [round(v, 2) for v in tail]
        box, m = near(Q, 0.52); ok[box][m] = 0
        # the ticket desk stands beside the head of the line, the guide on the free side of it
        shelters = json.load(open(f'tools/raw/{city}/town.json')).get('stops') or []
        spot = next((p for a, o in ((-1.75, 0.75), (-1.75, 1.2), (-2.1, 0.9), (-1.6, 1.8), (1.75, 0.2), (-1.5, 2.4)) if (p := P2(side * a, o)) and at(ok, p) and math.dist(p, E) > 1.7 and all(math.dist(p, t[:2]) > 3.3 for t in shelters) and all(math.dist(p, t) > 1.0 for t in Q) and math.dist(p, tail) > 1.3), None)
        turn = None
        if spot:
            f = (h[0] + u[0] * 0.5 - spot[0], h[1] + u[1] * 0.5 - spot[1]); l = math.hypot(*f); turn = (f[0] / l * 0.6 + u[0] * 0.8, f[1] / l * 0.6 + u[1] * 0.8); l = math.hypot(*turn); turn = (turn[0] / l, turn[1] / l); box, m = near([spot], 0.72); keep = ok[box].copy(); ok[box][m] = 0
            if not local((ok > 0) & ((ok != 3) | (not past)), tail, E): ok[box] = keep; spot = None
        post = next((p for a, o in ((-1.0, 1.9), (-1.2, 2.2), (-1.8, 2.3), (-2.6, 1.0), (-2.9, 1.6), (-0.9, 1.3), (1.2, 0.4), (-3.2, 0.9)) if at(ok, p := P2(side * a, o)) and math.dist(p, E) > 1.1 and math.dist(p, tail) > 0.8), P2(-side * 0.85, 0.9)); q['post'] = [round(v, 2) for v in post]
        for level in range(LEVELS):
            k = Kit(); n = min(most, FIRST + MORE * level); done = []
            if spot: small(k, lambda a: desk(a, booth, col), spot, turn)
            if kind:
                T = 0.15 + (n - 1) * STEP + 0.35; line = cut(Q, 0, T) if T < length(Q) else Q
                for side_ in (-1, 1):
                    R = posts(shift(line, 0.4 * side_)); R = [p for i, p in enumerate(R) if i == 0 or math.dist(p, R[i - 1]) > 0.25]; part = []
                    # not across the way in, not through the line itself, no rope twice
                    free = lambda p: math.dist(p, h) > 0.85 and min(math.dist(p, c) for c in dense) > 0.32
                    dense = [cut(line, max(0, s - 0.001), s + 0.001)[0] for s in np.arange(0, length(line), 0.15)]
                    for a, b in zip(R, R[1:]):
                        mid = ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2); good = free(a) and free(b) and free(mid) and not any(math.dist(mid, c) < 0.3 for c in done)
                        if good: done.append(mid); part = part or [a]; part.append(b)
                        if (not good or b is R[-1]) and len(part) > 1: small(k, lambda q: beside(q, kind, cols, part))
                        if not good: part = []
            if not k.v: k.hull([[(h[0], -2, h[1]), (h[0] + 0.01, -2, h[1]), (h[0], -2, h[1] + 0.01)]], WHITE)
            k.save(f'tools/raw/{city}/{id}_line{level}.bin')
        said.append(f"{id} {most}{'' if spot else ' (no desk)'}{'' if past else ' BLOCKS THE PAVEMENT'}")
    ok = carts(city, D, ok, near, spread, start, keys)
    raw = raw.copy(); raw[:W * H] = ok.ravel(); raw.tofile(f'data/{city}_walk.bin')
    D.pop('desks', None)      # this map knows nothing of them yet, see extra()
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'lines:', ', '.join(said))

def carts(city, D, ok, near, spread, start, keys):
    """The ice cream carts (gelato.bin) find a place of their own once the lines, desks and shelters have theirs: near a sight, clear of everything"""
    f = f'tools/raw/{city}/town.json'; T = json.load(open(f)); model = f'tools/raw/{city}/gelato.bin'
    if not T.get('carts'): return ok
    old = T.setdefault('carts_at', T['carts']); keep = model + '.flat'
    if not os.path.exists(keep): shutil.copy(model, keep)
    v = np.fromfile(keep, np.float32)[1:].reshape(-1, 3, 9); mine = np.argmin([np.hypot(v[:, :, 0].mean(1) - c[0], v[:, :, 2].mean(1) - c[1]) for c in old], 0); g = D['grid']; S = g['S']; H, W = ok.shape
    full = [(p, 1.9) for q in D['sites'].values() for p in q['slots']] + [(q['tail'], 2.0) for q in D['sites'].values()] + [(q['post'], 1.8) for q in D['sites'].values()] + [(q['stages'][1]['exit'], 2.2) for q in D['sites'].values()]
    full += [((q['x'], q['z']), q['r'] + 1.5) for q in D.get('desks', [])] + [(s[:2], 3.4) for s in T['stops']] + [(p[:2], 1.8) for p in D['doors']] + [(p, 2.0) for l in D['starts'].values() for p in l] + [(p[:2], 1.5) for p in T.get('lamps') or []]
    K = np.array([p for p, _ in full], float); R = np.array([r for _, r in full]); new = []; r0 = int(1.35 / S); out = []
    J, I = np.nonzero(ok > 0); X, Z = g['X0'] + (I + .5) * S, g['Z0'] + (J + .5) * S; free = (np.hypot(X[:, None] - K[:, 0], Z[:, None] - K[:, 1]) > R).all(1)
    for i, c in enumerate(old):
        spot = None; d = np.hypot(X - c[0], Z - c[1])
        for n in np.argsort(d + 100 * ~free):
            if not free[n] or d[n] > 14: break
            x, z = float(X[n]), float(Z[n])
            if any(math.dist((x, z), q[:2]) < 6 for q in new) or not (ok[J[n] - r0:J[n] + r0 + 1, I[n] - r0:I[n] + r0 + 1] > 0).all(): continue
            m = ok.copy(); box, k = near([(x, z)], 0.62); m[box][k] = 0; whole = spread(m > 0, start)
            if all(whole[int((p[1] - g['Z0']) // S), int((p[0] - g['X0']) // S)] for p in keys): spot = (x, z); ok = m; break
        if spot: new.append([round(spot[0], 3), round(spot[1], 3), c[2]]); q = v[mine == i].copy(); q[:, :, 0] += spot[0] - c[0]; q[:, :, 2] += spot[1] - c[1]; out.append(q)
    a = np.concatenate(out).ravel() if out else np.zeros(27, np.float32); np.concatenate([[len(a) // 9], a]).astype(np.float32).tofile(model); T['carts'] = new; json.dump(T, open(f, 'w'), separators=(',', ':')); print(city, len(new), 'of', len(old), 'carts have a place of their own')
    return ok

def join(city):
    """Puts the ways found by tools/routes.gd into the data of the city"""
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); D.update(json.load(open(f'tools/raw/{city}/ways.json', encoding='utf-8')))
    for q in D['sites'].values(): q.pop('routes', None)
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))

def fast_sign(a, col, cols):
    """The fast lane: a frame in the colours of the line, a board in those of the desk and a golden arrow on it: straight ahead"""
    c = rgb(col); f = rgb(cols[0]) if cols else WOOD; gold = rgb('#ffc629')
    a.box(0, 0, 0.62, 0.34, G, G + 0.1, shade(f, 0.75))
    for x in (-0.3, 0.3): a.post(x, 0, 0.045, G + 0.1, G + 1.95, f)
    a.box(0, 0, 0.78, 0.1, G + 1.12, G + 1.88, c); a.box(0, 0, 0.86, 0.14, G + 1.88, G + 1.97, f); a.box(0, 0, 0.72, 0.12, G + 1.05, G + 1.12, f)
    for z in (-0.06, 0.06):        # the arrow, on both sides
        P = [(0, 1.24), (0.08, 1.24), (0.08, 1.5), (0.21, 1.5), (0, 1.74), (-0.21, 1.5), (-0.08, 1.5), (-0.08, 1.24)]
        A, B = ([(*a.p(x, z * k)[:1], G + y, a.p(x, z * k)[1]) for x, y in P] for k in (0.8, 1.35)); m = [(a.p(0, z * k)[0], G + 1.48, a.p(0, z * k)[1]) for k in (0.8, 1.35)]
        for i in range(8): a.k.hull([[m[1], B[i], B[(i + 1) % 8]], [m[0], A[i], A[(i + 1) % 8]], [A[i], A[(i + 1) % 8], B[(i + 1) % 8], B[i]]], gold, 0.15)

def extra(city):
    import heapq, os
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); g = D['grid']; W, H, S = g['W'], g['H'], g['S']
    raw = np.fromfile(f'data/{city}_walk.bin', np.uint8); ok = raw[:W * H].reshape(H, W).copy()
    cell = lambda p: (int((p[1] - g['Z0']) // S), int((p[0] - g['X0']) // S))
    def at(p):
        j, i = cell(p); return ok[j, i] if 0 <= i < W and 0 <= j < H else 0
    # the desks and signs of the last run go first, and give their ground back: else they stood in the way of the new ones, which moved a little with every build until one found no room
    was = np.fromfile(f'tools/raw/{city}/walk.map', np.uint8)[:W * H].reshape(H, W)
    for d in D.get('desks', []):
        j0, i0 = cell((d['x'], d['z'])); n = int(d['r'] / S) + 2
        for j, i in [(j, i) for j in range(max(0, j0 - n), min(H, j0 + n + 1)) for i in range(max(0, i0 - n), min(W, i0 + n + 1))]:
            if not ok[j, i] and math.hypot(g['X0'] + (i + 0.5) * S - d['x'], g['Z0'] + (j + 0.5) * S - d['z']) < d['r']: ok[j, i] = was[j, i]
    for id in D['sites']:
        for k in ('desk', 'fast'):
            if os.path.exists(f := f'tools/raw/{city}/{id}_{k}.bin'): os.remove(f)
    # every way anybody takes, as points close to each other
    L = [w for v in D['ways'].values() for w in v] + D['errands']; more = f'data/{city}_streets.json'; T = {}
    if os.path.exists(more): T = json.load(open(more, encoding='utf-8')); L += [w for v in T.get('ways', {}).values() for w in v] + T.get('errands', [])
    L = [[(w[i], w[i + 1]) for i in range(0, len(w), 2)] for w in L] + [[(p[0], p[2]) for p in w] for q in D['sites'].values() for st in q['stages'][1:] for k in ('enter', 'leave') for w in st[k]]
    pts = [[a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t] for w in {tuple(w) for w in L} for a, b in zip(w, w[1:]) for t in np.linspace(0, 1, max(2, int(math.dist(a, b) / 0.2)))]
    # and where people rest or wait for each other
    flat = lambda v: [v] if isinstance(v, list) and v and all(isinstance(q, (int, float)) for q in v) else [f for q in (v.values() if isinstance(v, dict) else v if isinstance(v, list) else []) for f in flat(q)]
    pts += [[v[i], v[i + 1]] for v in flat(T.get('life', {}).get('meet', {})) for i in range(0, len(v) - 1, 2)] + [[v[6], v[7]] for v in T.get('life', {}).get('seats', [])]
    f = f'tools/raw/{city}/town.json'; P_ = json.load(open(f)) if os.path.exists(f) else {}; stands = [(t, 2.5) for t in P_.get('carts') or []] + [(t, 3.3) for t in P_.get('stops') or []]      # parasols and shelters are wider than their feet
    pts = np.array(pts); said = []; D['desks'] = []      # what is new here, for tools/clear_life.py
    for id, q in D['sites'].items():
        if id in OPEN: continue
        _, kind, cols, booth, col = STYLE[id]; h, u = q['head'], q['dir']; v = (-u[1], u[0]); E = q['stages'][1]['exit']; slots = q['slots']; near = pts[np.hypot(pts[:, 0] - h[0], pts[:, 1] - h[1]) < 25]
        P2 = lambda a, o: (h[0] + v[0] * a + u[0] * o, h[1] + v[1] * a + u[1] * o)
        def fits(p, r, away, tight=1):
            """Free ground all around, and nobody's way"""
            return all(math.dist(p, t[:2]) > w * tight for t, w in stands) and all(at((p[0] + math.cos(t) * r * f, p[1] + math.sin(t) * r * f)) in (1, 2) for t in np.arange(0, math.tau, 0.4) for f in (0.5, 1)) and np.hypot(near[:, 0] - p[0], near[:, 1] - p[1]).min() > away and min(math.dist(p, s) for s in slots) > away and math.dist(p, q['post']) > 0.9 and math.dist(p, q['tail']) > away
        def take(p, r):
            D['desks'].append({'x': round(p[0], 2), 'z': round(p[1], 2), 'r': r})
            for j in range(H):
                z = g['Z0'] + (j + 0.5) * S
                if abs(z - p[1]) < r:
                    for i in range(max(0, cell((p[0] - r, z))[1]), min(W, cell((p[0] + r, z))[1] + 1)):
                        if math.hypot(g['X0'] + (i + 0.5) * S - p[0], z - p[1]) < r: ok[j, i] = 0
        two = ((slots[0][0] + slots[1][0]) / 2, (slots[0][1] + slots[1][1]) / 2); turn = lambda p, to: (lambda f, l: (f[0] / l, f[1] / l))(*(lambda f: (f, math.hypot(*f)))((to[0] - p[0], to[1] - p[1])))
        near_by = lambda c, far, r, away, tight=1: next((p for p in sorted(((c[0] + math.cos(t) * d, c[1] + math.sin(t) * d) for d in np.arange(0.9, far, 0.2) for t in np.arange(0, math.tau, 0.2)), key=lambda p: math.dist(p, c)) if fits(p, r, away, tight)), None)
        # the fast lane: from where people join, round the line, to the way out
        a, b = cell(q['tail']), cell(E); best = {a: 0}; came = {}; todo = [(0, a)]
        while todo:
            d, c = heapq.heappop(todo)
            if c == b: break
            if d > best[c] or d > 45 / S: continue
            for j in (-1, 0, 1):
                for i in (-1, 0, 1):
                    n = (c[0] + j, c[1] + i)
                    if (i or j) and 0 <= n[0] < H and 0 <= n[1] < W and (ok[n] in (1, 2) or n == b) and (n not in best or best[n] > d + math.hypot(i, j)): best[n] = d + math.hypot(i, j); came[n] = c; heapq.heappush(todo, (best[n], n))
        q.pop('fast', None); sign = None
        if b in came:
            way = [b]
            while way[-1] != a: way.append(came[way[-1]])
            way = [(g['X0'] + (i + 0.5) * S, g['Z0'] + (j + 0.5) * S) for j, i in way[::-1]]
            clear = lambda p, r: all(at((p[0] + (r[0] - p[0]) * t, p[1] + (r[1] - p[1]) * t)) in (1, 2) for t in np.linspace(0, 1, max(2, int(math.dist(p, r) / 0.08))))
            out, i = [way[0]], 0
            while i < len(way) - 1: i = next((n for n in range(len(way) - 1, i, -1) if clear(way[i], way[n])), i + 1); out.append(way[i])
            q['fast'] = [round(v, 2) for p in out for v in p]; near = np.array(list(map(tuple, near)) + [(p[0], p[1]) for p in way])
        # the second desk: as near to the first two in line as there is room
        spot = near_by(two, 6.5, 0.46, 0.75) or near_by(two, 7.5, 0.44, 0.6) or near_by(two, 7.5, 0.42, 0.45) or near_by(slots[len(slots) // 2], 6.5, 0.42, 0.45, 0.62)
        if spot: k = Kit(); small(k, lambda a: desk(a, booth, col), spot, turn(spot, two)); k.save(f'tools/raw/{city}/{id}_desk.bin'); take(spot, 0.46)
        if 'fast' in q:                # and its sign, where they go in or where they leave the line
            sign = near_by(E, 5, 0.32, 0.6) or near_by(q['tail'], 5, 0.32, 0.6) or near_by(E, 6, 0.28, 0.45)
            if sign: k = Kit(); small(k, lambda a: fast_sign(a, col, cols), sign, u); k.save(f'tools/raw/{city}/{id}_fast.bin'); take(sign, 0.32)
        said.append(f"{id}{'' if spot else ' NO DESK'}{'' if 'fast' in q else ' NO WAY'}{'' if sign else ' NO SIGN'}")
    raw[:W * H] = ok.ravel(); raw.tofile(f'data/{city}_walk.bin')
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'extras:', ', '.join(said))

if __name__ == '__main__':
    todo = extra if 'extra' in sys.argv else join if 'join' in sys.argv else build
    for c in [a for a in sys.argv[1:] if a not in ('join', 'extra')] or ['rome', 'paris', 'cairo', 'kyoto', 'gastein', 'berlin', 'shanghai']: todo(c)
