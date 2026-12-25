"""What the mountains around Bad Gastein are made of: their shape (Massif), rock (Rock), the trees on them and the animals' pastures. Used by alps() in
tools/outskirts.py, which knows the town at their foot.

    python3 tools/alps.py <picture.png>     the shape alone, seen from above with light from the north west, on a round town: to try numbers out"""
import math, random, sys
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import ConvexHull, cKDTree

rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))
def step(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def smax(a, b, k):
    """The higher of two hills, flowing into each other over k metres; nothing changes where one of them is flat ground"""
    k = k * min(1.0, max(0.0, (min(a, b) + 0.3) / 4)); h = max(k - abs(a - b), 0) / k if k > 0 else 0; return max(a, b) + h * h * k / 4

class Noise:
    def __init__(self, seed): self.T = np.random.default_rng(seed).random((128, 128))
    def __call__(self, x, z):
        i, j = np.floor(x).astype(int), np.floor(z).astype(int); u, v = x - i, z - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); q = lambda a, b: self.T[a & 127, b & 127]
        return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - v) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * v
    def many(self, x, z, n=4): return sum(self(x * 2 ** k + 17.3 * k, z * 2 ** k + 9.1 * k) * 0.5 ** k for k in range(n)) / sum(0.5 ** k for k in range(n))

class Massif:
    """The shape of the mountains on a grid of G metres. First ridges and valleys that grow steeper with the distance to the town, then rain: water runs down, gathers, and cuts
    gullies that join each other; what gets too steep slides. In the end walls of rock where the mountain is hard. closed(x, z): 0 = stays open (river, road), 1 = mountain"""
    G, HALF = 3.0, 390.0
    def __init__(self, dist, closed, seed=5):
        a = np.arange(-self.HALF, self.HALF + 1, self.G); self.n = n = len(a); X, Z = np.meshgrid(a, a); N = Noise(seed); e = np.array([dist(x, z) for x, z in zip(X.ravel(), Z.ravel())]).reshape(n, n); V = np.array([closed(x, z) for x, z in zip(X.ravel(), Z.ravel())]).reshape(n, n)
        x, z = X + 16 * (N.many(X / 46, Z / 46) - 0.5) * 2, Z + 16 * (N.many(X / 46 + 40, Z / 46 + 70) - 0.5) * 2      # nothing runs straight
        ridge = 1 - np.abs(2 * N.many(x / 105 + 3, z / 105 + 8, 2) - 1) * 1.8; ridge = np.clip(ridge, 0, 1); spur = np.clip(1 - np.abs(2 * N.many(x / 48 + 21, z / 48 + 5, 2) - 1) * 1.6, 0, 1); soft = N.many(X / 60 + 50, Z / 60 + 33, 2)
        t = np.maximum(e - 2, 0); up = 0.34 * np.minimum(t, 14) * (0.6 + 0.8 * soft) + 0.74 * np.clip(t - 9, 0, 42) + 0.34 * np.clip(t - 22, 0, 60) + 0.25 * np.clip(t - 90, 0, 80)
        h = up * (0.5 + 0.62 * ridge + 0.42 * spur) + 26 * ridge ** 2 * step(40, 95, e) + 4.5 * (spur - 0.4) * step(8, 26, e); h = h * V + 0.2 * (1 - V) * np.minimum(h, 6)
        h = np.maximum(h, 0); h = self.rain(h, step(9, 30, e) * V, X, Z, N)
        # walls: a stretch of the slope is gathered into a few steep steps with ledges between them. How high they are and where they begin differs from place to place, or they looked like terraces
        hard = step(0.5, 0.63, N.many(X / 42 + 90, Z / 42 + 12, 2)) * step(9, 20, e) * V; L = 12 + 9 * N(X / 50 + 8, Z / 50 + 60); a, b = np.gradient(gaussian_filter(h, 2), self.G); hard = hard * (1 - step(0.75, 1.15, np.hypot(a, b))); w = (h + 9 * (N.many(X / 23 + 61, Z / 23 + 27, 2) - 0.5) * 2) / L; f = w - np.floor(w); wall = (step(0.3, 0.62, f) - f) * L; h = h + wall * hard * 0.85
        h += (N.many(X / 9 + 4, Z / 9 + 44, 2) - 0.5) * 2.4 * step(3, 16, e) * V
        self.h = np.maximum(h, 0) * step(0.5, 5, e); self.h = np.where(self.h > 92, 92 + (self.h - 92) * 0.5, self.h)
    def rain(self, h, much, X, Z, N, rounds=45):
        n = self.n; G = self.G; q = np.random.default_rng(3); h = h + q.random((n, n)) * 0.4; D = [(-1, -1), (-1, 0), (-1, 1), (0, -1), (0, 1), (1, -1), (1, 0), (1, 1)]
        for r in range(rounds):
            P = np.pad(h, 1, constant_values=1e9); fall = np.stack([(h - P[1 + a:1 + a + n, 1 + b:1 + b + n]) / (G * math.hypot(a, b)) for a, b in D]); k = fall.argmax(0); s = np.maximum(fall.max(0), 0)
            to = (np.arange(n * n).reshape(n, n) + np.array([a * n + b for a, b in D])[k]).ravel(); to[s.ravel() <= 0] = -1; water = [1.0] * (n * n); to_ = to.tolist()
            for i in np.argsort(-h.ravel()).tolist():
                if to_[i] >= 0: water[to_[i]] += water[i]
            w = np.minimum(np.array(water).reshape(n, n), 260); cut = np.minimum(0.2 * w ** 0.45 * s, 0.4 * s * G); h = h - cut * much
            smooth = gaussian_filter(h, 0.8); a, b = np.gradient(smooth, G); steep = np.hypot(a, b); h += (smooth - h) * (0.12 + 0.5 * step(1.0, 1.6, steep)) * np.minimum(1, much * 3)
        return h
    def at(self, x, z):
        u, v = (x + self.HALF) / self.G, (z + self.HALF) / self.G; i, j = min(max(int(u), 0), self.n - 2), min(max(int(v), 0), self.n - 2); u -= i; v -= j; h = self.h
        return float((h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - v) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * v)

# ---- rock
TONE = np.array([(0.47, 0.475, 0.48), (0.555, 0.555, 0.555), (0.63, 0.625, 0.605), (0.695, 0.685, 0.65)])
def stone(x, y, z, more=0.0):
    """The colour of rock at a spot: layers that rise and fall a little, one tone running into the next; the same everywhere, so that a boulder, a wall and the rock round a tunnel are one mountain"""
    u = 1.45 + 0.85 * math.sin(y * 0.8 + 1.8 * math.sin(z * 0.11) + 1.5 * math.sin(x * 0.09)) + 0.45 * math.sin(x * 0.31 + z * 0.27) + more; u = min(max(u, 0), 2.999); i = int(u); return tuple(map(float, TONE[i] * (1 - u + i) + TONE[i + 1] * (u - i)))

def lump(m, at, size, q, moss=0.35, n=13, turn=None):
    """A piece of rock with flat faces and sharp edges: what a cloth pulled tight over some points looks like. size: half of it along x, y, z before it is turned. Moss and grass on top"""
    P = q.normal(size=(n, 3)); P /= np.linalg.norm(P, axis=1, keepdims=True); P = np.sign(P) * np.abs(P) ** 0.8 * q.uniform(0.82, 1.08, (n, 1)) * np.array(size); a = q.uniform(0, 6.28) if turn is None else turn; c, s = math.cos(a), math.sin(a)
    P = np.c_[P[:, 0] * c + P[:, 2] * s, P[:, 1], P[:, 2] * c - P[:, 0] * s] + np.array(at); mid = P.mean(0); hull = ConvexHull(P); green = q.random() < moss
    for t, e in zip(hull.simplices, hull.equations):
        if e[1] < -0.75: continue
        a_, b_, c_ = P[t]
        if np.dot(np.cross(b_ - a_, c_ - a_), e[:3]) < 0: b_, c_ = c_, b_
        g = (a_ + b_ + c_) / 3; col = stone(*g, q.uniform(-0.35, 0.35) + 0.35 * e[1])
        if green and e[1] > 0.72: col = rgb(('#7fa04a', '#76a04a', '#8aa552')[int(q.integers(3))])
        m.tri(tuple(map(float, a_)), tuple(map(float, b_)), tuple(map(float, c_)), col)

def outcrop(m, x, z, size, ground, q):
    """Rock that comes out of the hillside: a few pieces lean on each other along the slope, smaller ones have come down below them"""
    a = math.atan2(ground(x, z + 1.5) - ground(x, z - 1.5), ground(x + 1.5, z) - ground(x - 1.5, z)); ux, uz = math.cos(a), math.sin(a)
    for k in range(int(q.integers(2, 5))):
        o = (k - 1.2) * size * q.uniform(0.9, 1.3); p = q.uniform(-0.4, 0.5) * size; u, v = x - uz * o + ux * p, z + ux * o + uz * p; r = size * q.uniform(0.7, 1.15); h = r * q.uniform(0.7, 1.25); lump(m, (u, min(ground(u, v), ground(u - ux * r * 0.7, v - uz * r * 0.7)) + h * 0.25, v), (r, h, r * q.uniform(0.7, 1.0)), q)
    for k in range(int(q.integers(2, 6))):
        o, p = q.uniform(-1.6, 1.6) * size, -size * q.uniform(1.2, 2.8); u, v = x - uz * o + ux * p, z + ux * o + uz * p; r = q.uniform(0.2, 0.55); lump(m, (u, ground(u, v) + r * 0.2, v), (r, r * 0.8, r), q, 0.15, 9)

def frame(x, z, dx, dz):
    """From the frame of a mouth (metres to its side, height, metres into the mountain) to the town"""
    return lambda s, y, q: (x + s * dz + q * dx, y, z - s * dx + q * dz)

def facing(m, t, eye, col):
    """A triangle that shows its face to somebody who stands at eye"""
    a, b, c = (np.array(p, float) for p in t)
    if np.dot(np.cross(b - a, c - a), np.array(eye) - (a + b + c) / 3) < 0: b, c = c, b
    m.tri(tuple(map(float, a)), tuple(map(float, b)), tuple(map(float, c)), col)

def bite(t, where, wide, q0, q1, inside, touches, small=0.55):
    """What is left of a triangle of the ground where an opening goes through it. where: the frame of the opening, wide: half of it, from q0 to q1 into the mountain"""
    q = [where(p[0], p[2]) for p in t]
    if max(o[0] for o in q) < q0 or min(o[0] for o in q) > q1 or min(o[1] for o in q) > wide or max(o[1] for o in q) < -wide or not touches(t): return [t]
    L = [math.dist(t[k], t[(k + 1) % 3]) for k in range(3)]; k = L.index(max(L))
    if L[k] < small: return [] if inside(*(sum(p[k] for p in t) / 3 for k in range(3))) else [t]
    a, b, c = t[k], t[(k + 1) % 3], t[(k + 2) % 3]; m = tuple((u + v) / 2 for u, v in zip(a, b)); A, B = (a, m, c), (m, b, c); x, y = (bite(q, where, wide, q0, q1, inside, touches, small) for q in (A, B))
    return [t] if x == [A] and y == [B] else x + y

def cave(m, at, R, high, low, q, deep=11.0, bed=-3.3, front=0.0, base=0.0, flat=0.8, block=1.9, ground=None):
    """Where water comes out of the mountain, or goes into it: a mouth of natural rock, black inside. R: half its width, high: of the vault, low: where its walls begin, below the water, bed: how deep that is, front: where the bed begins. base: how high its water lies (high is counted from there), flat: the smaller, the flatter its roof, block: how big the rocks around it are"""
    N = 11; ring = [(-1.0, low)] + [(-math.cos(i / N * math.pi) * (1 + 0.1 * math.sin(i * 2.3)), max(low + 0.8, base + high * max(0.0, math.sin(i / N * math.pi)) ** flat * (1 + (0.08 if flat > 0.7 else 0.17) * math.sin(i * 1.7 + 1)))) for i in range(N + 1)] + [(1.0, low)]; rows = []
    for k, d in enumerate((*(d * min(1, deep / 9) for d in (-0.6, 1.8, 4.2, 7.0)), deep)): w = R * (1 - 0.05 * k); rows.append([at(s * w * q.uniform(0.95, 1.05), base + (y - base) * (1 - 0.05 * k) + (q.uniform(-0.2, 0.2) if y > low else 0), d + q.uniform(-0.35, 0.35)) for s, y in ring])
    shade = [0.72, 0.42, 0.22, 0.1]
    for k, (A, B) in enumerate(zip(rows, rows[1:])):
        for i in range(len(ring) - 1):
            for t in ((A[i], B[i], B[i + 1]), (A[i], B[i + 1], A[i + 1])): c = stone(*np.mean(t, 0)); facing(m, t, at(0, base + high * 0.3, 0), tuple(v * shade[k] for v in c))
    for i in range(1, len(ring) - 1): facing(m, (rows[-1][0], rows[-1][i], rows[-1][i + 1]), at(0, base + high * 0.3, 0), (0.03, 0.035, 0.045))
    floor = [at(s * R * 1.7, bed, d) for d in (front, deep + 1) for s in (-1, 1)]
    for t in ((floor[0], floor[1], floor[2]), (floor[1], floor[3], floor[2])): facing(m, t, at(0, base + high * 4, 0), (0.1, 0.16, 0.18))      # the bed below the water
    # behind the boulders a face of rock spreads out from the edge of the mouth and runs into the mountain: nothing shows of where the ground ends
    skirt = [[at(s * R * f, low if y <= low else base + (y - base) * (1 + (f - 1) * R / max(high, 4.0)) + (q.uniform(-0.25, 0.25) if f > 1 else 0), d) for s, y in ring] for f, d in ((0.97, -0.1), (1.35, 0.9), (1.75, 2.6), (2.2, 4.4))[:3 if ground else 4]]
    for A, B in zip(skirt, skirt[1:]):
        for i in range(len(ring) - 1):
            for t in ((A[i], B[i], B[i + 1]), (A[i], B[i + 1], A[i + 1])): facing(m, t, at(0, base + high * 0.4, -30), stone(*np.mean(t, 0), q.uniform(-0.3, 0.3)))
    collar(m, at, [(s * R, y) for s, y in ring[1:-1]], q, low, block, *((0.3, 1) if ground else ()), ground=ground)

def collar(m, at, rim, q, low=-0.6, size=1.9, out=1.0, rows=2, ground=None):
    """Rock all around an opening, so that it belongs to the mountain and nothing shows of where the ground was cut open for it. rim: its edge from the left foot over the top to the right one.
       ground(x, z): how high the mountain is; a rock that would hang in the air is left out"""
    L = [0.0]
    for a, b in zip(rim, rim[1:]): L.append(L[-1] + math.dist(a, b))
    for r in range(rows):
        n = max(5, int(L[-1] / (size * 1.05))) + r * 3
        for k in range(n + 1):
            t = L[-1] * k / n; x, y = (float(np.interp(t, L, [p[i] for p in rim])) for i in (0, 1)); x2, y2 = (float(np.interp(min(L[-1], t + 0.3), L, [p[i] for p in rim])) - float(np.interp(max(0, t - 0.3), L, [p[i] for p in rim])) for i in (0, 1)); l = math.hypot(x2, y2) or 1; nx, ny = -y2 / l, x2 / l
            w = size * q.uniform(0.8, 1.25) * (1 + 0.25 * r); o = out + w * (0.55 + 1.35 * r) + q.uniform(-0.15, 0.25); a = at(x + nx * o, max(low, y + ny * o), 0.75 + 1.0 * r + q.uniform(-0.45, 0.45)); 
            if ground and max(ground(a[0] + i * w * 0.7, a[2] + j * w * 0.7) for i in (-1, 0, 1) for j in (-1, 0, 1)) < a[1] - 0.2 * w: continue
            lump(m, a, (w * 1.1, w, w * 1.0), q, 0.3 + 0.3 * r)

# ---- trees. v: sway. Between 0 and 0.0045 a leaf is still, and its number tells the shader that it turns golden in autumn and never blossoms (GOLD in shaders/lowpoly.gdshaderinc)
GOLD = 0.002
class Plant:
    def __init__(self, seed): self.v = []; self.q = random.Random(seed)
    def tri(self, a, b, c, col, sway=0.0): self.v += [(*p, *col, sway, 0.0, 0.0) for p in (a, b, c)]
    def trunk(self, r, high, col, n=4, to=(0, 0), r1=None):
        r1 = r * 0.5 if r1 is None else r1; ring = lambda y, r, o: [(o[0] + math.cos(i / n * 6.2832) * r, y, o[1] + math.sin(i / n * 6.2832) * r) for i in range(n)]; A, B = ring(-0.3, r, (0, 0)), ring(high, r1, to)
        for i in range(n): j = (i + 1) % n; self.tri(A[i], B[j], A[j], col); self.tri(A[i], B[i], B[j], col)
    def skirt(self, y, r, top, m, low, light, jag=0.68, droop=0.28, sway=0.0, turn=0.0, o=(0, 0)):
        """One storey of boughs: they reach out unevenly and hang down at their ends"""
        P = []
        for i in range(2 * m): a = turn + i / (2 * m) * 6.2832 + self.q.uniform(-0.1, 0.1); k = r * (self.q.uniform(0.9, 1.1) if i % 2 == 0 else jag * self.q.uniform(0.9, 1.1)); P.append((o[0] + math.cos(a) * k, y - (droop * r if i % 2 == 0 else 0), o[1] + math.sin(a) * k))
        for i in range(2 * m): self.tri(P[i], (o[0], top, o[1]), P[(i + 1) % (2 * m)], light if i % 4 < 2 else low, sway)
    def ball(self, at, r, dark, light, sway, squash=0.85, rough=0.14):
        """A round piece of a crown, lighter above"""
        g = (1 + 5 ** 0.5) / 2; V = [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]; k = 1 / math.hypot(1, g); a = self.q.random() * 6.28; c, s = math.cos(a), math.sin(a)
        W = [(lambda f: (at[0] + (x * c + z * s) * f, at[1] + y * f * squash, at[2] + (z * c - x * s) * f))(k * r * self.q.uniform(1 - rough, 1 + rough)) for x, y, z in V]
        for t in ((0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)):
            y = sum(V[i][1] for i in t) / 3 / g; w = min(1, max(0, 0.5 + 0.55 * y + self.q.uniform(-0.12, 0.12))); self.tri(*[W[i] for i in t], tuple(p * (1 - w) + q * w for p, q in zip(dark, light)), sway)
    def save(self, path):
        for i in range(0, len(self.v), 3): pass
        a = np.array(self.v, np.float32).ravel(); np.concatenate([[len(self.v)], a]).astype(np.float32).tofile(path)

def spruce(seed, high, wide, storeys, m, snow=False, bare=0.7):
    t = Plant(seed); dark, light = rgb('#286a47'), rgb('#38875a'); t.trunk(0.2, high * 0.5, rgb('#6b4a33'), 3)
    for k in range(storeys):
        u = k / storeys; y = bare + (high - bare) * u * 0.93; r = wide * (1 - u) ** 0.85 + 0.12; top = min(high, y + (high - bare) / storeys * 1.75); f = 0.86 + 0.2 * u
        t.skirt(y + 0.28 * r, r, top if k < storeys - 1 else high, m, tuple(c * f for c in dark), tuple(c * f for c in light), turn=k * 0.7)
        if snow: t.skirt(y + 0.36 * r, r * 0.8, top + 0.06, m, rgb('#e6eff8'), rgb('#f7fbff'), turn=k * 0.7)
    return t
def larch(seed, high=6.4):
    """Airy, light green, with drooping boughs; the only conifer that turns golden"""
    t = Plant(seed); t.trunk(0.17, high * 0.9, rgb('#7d5b42'), 3)
    for k in range(5): u = k / 5; y = 1.3 + (high - 1.3) * u * 0.95; r = 1.25 * (1 - u) ** 0.75 + 0.1; t.skirt(y + 0.15, r, y + 1.5 if k < 4 else high, 4, rgb('#6f9f45'), rgb('#8dbb58'), 0.55, 0.42, GOLD, k * 0.9)
    return t
def stone_pine(seed):
    """The Zirbe of the highest woods: dense and round, bluish, often with two tops"""
    t = Plant(seed); d, l = rgb('#245843'), rgb('#3f7d61'); t.trunk(0.24, 2.4, rgb('#6e503c'), 4)
    for at, r in (((0, 1.7, 0), 1.35), ((0.35, 2.9, 0.15), 1.12), ((-0.25, 3.8, -0.15), 0.85), ((0.05, 4.65, 0.0), 0.5)): t.ball(at, r, d, l, 0.0, 0.78, 0.2)
    return t
def birch(seed):
    t = Plant(seed); t.trunk(0.12, 3.4, rgb('#ece8dd'), 4, (0.15, 0.05)); d, l = rgb('#6d9f3f'), rgb('#9cc65c')
    for at, r in (((0.1, 2.7, 0.05), 1.0), ((0.4, 3.7, -0.1), 0.85), ((-0.2, 4.5, 0.1), 0.72)): t.ball(at, r, d, l, GOLD, 1.12, 0.2)
    return t
def maple(seed, k=1.0):
    t = Plant(seed); t.trunk(0.25 * k, 2.4 * k, rgb('#6f543f'), 4); d, l = rgb('#4f8436'), rgb('#7fb04a')
    for at, r in (((0, 3.1, 0), 1.5), ((0.95, 2.6, 0.3), 0.95), ((-0.8, 2.7, -0.45), 1.0), ((0.1, 4.2, -0.15), 0.95)): t.ball(tuple(p * k for p in at), r * k, d, l, 0.0035, 0.88, 0.17)
    return t
def dwarf_pine(seed):
    """Latschen: the last bushes below the bare rock"""
    t = Plant(seed)
    for at, r in (((0, 0.3, 0), 0.8), ((0.85, 0.22, 0.35), 0.6), ((-0.6, 0.2, 0.55), 0.55)): t.ball(at, r, rgb('#2f6a3f'), rgb('#4c8a4e'), 0.0, 0.72, 0.22)
    return t
def alpine_rose(seed):
    t = Plant(seed); t.ball((0, 0.16, 0), 0.52, rgb('#3f7a3a'), rgb('#5f9a48'), 0.0, 0.62, 0.2); q = t.q
    for i in range(9): a, r = i * 2.4, 0.13 + 0.12 * math.sqrt(i); x, z, y = math.cos(a) * r, math.sin(a) * r, 0.5 - r * r * 0.75; s = q.uniform(0.07, 0.11); c = rgb(q.choice(('#d9486f', '#e4607f', '#c93a62'))); t.tri((x - s, y, z - s), (x, y + 0.05, z + s), (x + s, y, z - s), c)
    return t
def snag(seed):
    """A dead tree: the storm has left the trunk, grey from sun and rain"""
    t = Plant(seed); c = rgb('#9a8d7f'); t.trunk(0.2, 3.9, c, 4, (0.25, 0.1), 0.05); q = t.q
    for y, a, l in ((1.7, 0.5, 0.9), (2.3, 2.7, 0.8), (2.8, 4.4, 0.6), (3.2, 1.5, 0.4)): x, z = 0.25 * y / 3.9, 0.1 * y / 3.9; e = (x + math.cos(a) * l, y + 0.3, z + math.sin(a) * l); t.tri((x, y - 0.09, z), (x, y + 0.09, z), e, c); t.tri((x + 0.06, y, z - 0.06), (x - 0.06, y, z + 0.06), e, tuple(v * 0.85 for v in c))
    return t
def log(seed):
    """A fallen trunk with moss on it, and its stump"""
    t = Plant(seed); n = 6; ring = lambda x, r: [(x, 0.2 + math.cos(i / n * 6.2832) * r, math.sin(i / n * 6.2832) * r + 0.12 * x) for i in range(n)]; A, B = ring(-1.7, 0.27), ring(1.6, 0.18); bark, moss, wood = rgb('#6b4d38'), rgb('#6f9a45'), rgb('#c9a273')
    for i in range(n): j = (i + 1) % n; c = moss if i in (0, 5) else bark; t.tri(A[i], A[j], B[j], c); t.tri(A[i], B[j], B[i], c); t.tri((-1.72, 0.2, -0.2), A[j], A[i], wood); t.tri((1.62, 0.2, 0.19), B[i], B[j], wood)
    return t
def forest(): return {'spruce0': spruce(1, 7.4, 1.45, 5, 5), 'spruce1': spruce(2, 6.0, 1.75, 4, 5), 'spruce2': spruce(3, 3.4, 1.05, 3, 4, bare=0.3), 'spruce3': spruce(4, 6.4, 1.5, 3, 4), 'larch': larch(5), 'pine': stone_pine(6), 'birch': birch(7), 'maple': maple(8), 'dwarf': dwarf_pine(9), 'rose': alpine_rose(10), 'snag': snag(11), 'log': log(12)}

if __name__ == '__main__':
    import time; from PIL import Image
    s = time.time(); m = Massif(lambda x, z: math.hypot(x / 1.2, z) - 62, lambda x, z: 1.0); a, b = np.gradient(m.h, m.G); l = np.clip((1 + a * 0.6 + b * 0.6) / np.sqrt(1 + a * a + b * b) / 1.36, 0, 1); print(round(time.time() - s, 1), 's, highest', m.h.max().round(), {e: [int(v) for v in np.percentile(m.h[np.abs(np.hypot((np.arange(m.n) * m.G - m.HALF)[None] / 1.2, (np.arange(m.n) * m.G - m.HALF)[:, None]) - 62 - e) < 2], (10, 50, 90))] for e in (10, 20, 30, 40, 50, 70, 100)})
    Image.fromarray((l * 255).astype(np.uint8)).resize((900, 900)).save(sys.argv[1])
