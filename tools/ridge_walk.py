"""The trail on the back of the dragon: a sandy path along a ridge of the green mountains behind Hong Kong, with people on it, a pavilion where the view is best, and paragliders that
circle beside it (scripts/gliders.gd). Called by jungle() in tools/outskirts.py."""
import math, random

def trail(at, ok, start, turn, level):
    """goes along the slope that looks at the town, up and down a little, in both directions from a spot, as long as ok(x, z) holds"""
    both = []
    for way in (0, math.pi):
        x, z = start; t = turn + way; L = []
        for i in range(36):
            y = level + 3.5 * math.sin(i / 5 + way); t = max((t + k * 0.09 for k in range(-5, 6)), key=lambda q: -abs(at(x + 3 * math.cos(q), z + 3 * math.sin(q)) - y) - 0.6 * abs(at(x + 7 * math.cos(q), z + 7 * math.sin(q)) - y) - 1.6 * abs(q - t)); x += 1.5 * math.cos(t); z += 1.5 * math.sin(t)
            if abs(at(x, z) - y) > 7 or not ok(x, z) or any(math.hypot(x - a, z - b) < 6 for a, b in L[:-5] + (both[0][5:] if both else [])): break      # never back to where it was
            L.append((x, z))
        both.append(L)
    return both[1][::-1] + [start] + both[0]

def find(at, ok, far, seed=3):
    """the longest walk that is well seen from the town"""
    q = random.Random(seed); best = (-1e9, [])
    for _ in range(5000):
        x, z = q.uniform(-170, 20), q.uniform(-170, 20); y = at(x, z)
        if not 15 < y < 32 or not ok(x, z): continue
        u, v = at(x + 1, z) - at(x - 1, z), at(x, z + 1) - at(x, z - 1)
        if u + v > -0.3: continue             # falls towards the town, where the camera looks from
        L = trail(at, ok, (x, z), math.atan2(u, -v), y); worth = 1.2 * math.dist(L[0], L[-1]) - 0.8 * sum(far(*p) for p in L) / len(L)
        if worth > best[0]: best = (worth, L)
    return best[1]

def furnish(Mesh, rgb, at, L, floor):
    """people, signs and the pavilion; floor[i] = how high the path is there. Gives back the triangles and where the pavilion stands"""
    g = Mesh(); q = random.Random(8); shirts = ['#e0527a', '#f4f1ea', '#2f8fae', '#ffb01f', '#e8623c', '#6fae55']
    def box(x, y, z, w, h, d, col, t=0.0, glow=0.0):
        c, s = math.cos(t), math.sin(t); P = [(x + u * w / 2 * c + v * d / 2 * s, z - u * w / 2 * s + v * d / 2 * c) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]; m = Mesh(); col = rgb(col) if isinstance(col, str) else col
        for a, b in zip(P, P[1:] + P[:1]): m.quad((a[0], y, a[1]), (a[0], y + h, a[1]), (b[0], y + h, b[1]), (b[0], y, b[1]), col, glow)
        m.quad(*[(p[0], y + h, p[1]) for p in P], col, glow); g.v.extend(m.outward((x, y + h / 2, z)).v)
    def roof(x, y, z, r, h, col, n=6):
        m = Mesh(); P = [(x + r * math.cos(i * 2 * math.pi / n), y, z + r * math.sin(i * 2 * math.pi / n)) for i in range(n)]
        for i, (a, b) in enumerate(zip(P, P[1:] + P[:1])): m.tri(a, b, (x, y + h, z), tuple(c * (0.94 + 0.06 * (i % 2)) for c in rgb(col)))
        g.v.extend(m.outward((x, y - 1, z)).v)
    def man(x, y, z, t, i):
        for e in (-0.09, 0.09): box(x + e * math.cos(t), y, z - e * math.sin(t), 0.13, 0.4, 0.16, '#46566e', t)
        box(x, y + 0.38, z, 0.38, 0.44, 0.24, shirts[i % 6], t); box(x - 0.2 * math.sin(t), y + 0.44, z - 0.2 * math.cos(t), 0.28, 0.34, 0.18, shirts[(i + 3) % 6], t); box(x, y + 0.82, z, 0.23, 0.24, 0.23, '#e8b48c', t); roof(x, y + 1.02, z, 0.3, 0.16, '#e8cf8f', 5)
    top = max(range(4, len(L) - 4), key=lambda i: at(*L[i])); i = 3; n = 0
    while i < len(L) - 2:
        if abs(i - top) > 3:
            (x, z), (u, v) = L[i], L[i + 1]; t = math.atan2(u - x, v - z) + (math.pi if n % 3 == 1 else 0)
            for k in range(1 + n % 2): man(x + k * 0.75 * math.sin(t) + 0.12 * math.cos(t), floor[i], z + k * 0.75 * math.cos(t) - 0.12 * math.sin(t), t, n + k * 2)
            n += 1
        i += q.randrange(4, 8)
    x, z = L[top]; y = floor[top]; m = Mesh(); P = [(x + 2.3 * math.cos(a), z + 2.3 * math.sin(a)) for a in [k * math.pi / 4 + 0.39 for k in range(8)]]      # the look-out: a round floor on a wall of stones
    for a, b in zip(P, P[1:] + P[:1]): m.tri((a[0], y + 0.05, a[1]), (b[0], y + 0.05, b[1]), (x, y + 0.05, z), rgb('#cfc4ac')); m.quad((a[0], y + 0.05, a[1]), (b[0], y + 0.05, b[1]), (b[0], y - 2.6, b[1]), (a[0], y - 2.6, a[1]), rgb('#8d8678'))
    g.v.extend(m.outward((x, y - 1, z)).v)
    for k in range(6): a = k * math.pi / 3; box(x + 1.15 * math.cos(a), y + 0.05, z + 1.15 * math.sin(a), 0.12, 1.75, 0.12, '#c8402e', -a)
    roof(x, y + 1.75, z, 1.85, 0.75, '#2f9e7c'); roof(x, y + 2.4, z, 0.45, 0.5, '#e0a02c'); box(x, y + 0.05, z, 0.9, 0.34, 0.34, '#a9814f'); box(x, y + 1.5, z, 0.2, 0.2, 0.2, '#ffd9a0', 0, -1.7); man(x + 1.75, y + 0.05, z + 0.5, 0.8, 1); man(x + 0.6, y + 0.05, z + 1.8, 0.6, 4)
    for e in (1, len(L) - 2): (x_, z_) = L[e]; box(x_ + 0.75, floor[e] - 0.6, z_, 0.09, 1.9, 0.09, '#6d5647'); box(x_ + 0.75, floor[e] + 0.85, z_, 0.75, 0.26, 0.07, '#2f7a48', 0.7)
    return g, (x, y, z)

def glider(Mesh, rgb, cols):
    """a paraglider, flies towards +z; the pilot hangs at 0"""
    g = Mesh(); N = 8; P = [(2.5 * math.sin(a), 2.0 + 0.95 * math.cos(a)) for a in [(-1 + 2 * i / N) * 1.25 for i in range(N + 1)]]
    for i, ((x, y), (X, Y)) in enumerate(zip(P, P[1:])):
        e = lambda k: 0.62 * math.sqrt(max(0.12, 1 - (abs(k - N / 2) / (N / 2)) ** 2)); c = rgb(cols[min(i, N - 1 - i) % len(cols)]); a, b = e(i), e(i + 1); m = Mesh()
        m.quad((x, y, a), (X, Y, b), (X, Y + 0.12, 0.1), (x, y + 0.12, 0.1), c); m.quad((x, y + 0.12, 0.1), (X, Y + 0.12, 0.1), (X, Y, -b), (x, y, -a), tuple(q * 0.92 for q in c)); g.v.extend(m.outward((0, 0, 0)).v)
    for i in (0, 2, 4, 6, 8):
        x, y = P[i]; s = 0.012; m = Mesh(); m.quad((x - s, y, 0), (x + s, y, 0), (0.16 * (1 if x > 0 else -1) + s, 0.45, 0), (0.16 * (1 if x > 0 else -1) - s, 0.45, 0), rgb('#4a4f5a')); g.v.extend(m.v)
    def box(x0, x1, y0, y1, z0, z1, col):
        m = Mesh(); c = rgb(col); p = lambda i, j, k: ((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
        for f in ((0, 0, 0, 0, 1, 0, 1, 1, 0, 1, 0, 0), (0, 0, 1, 0, 1, 1, 1, 1, 1, 1, 0, 1), (0, 0, 0, 0, 1, 0, 0, 1, 1, 0, 0, 1), (1, 0, 0, 1, 1, 0, 1, 1, 1, 1, 0, 1), (0, 1, 0, 1, 1, 0, 1, 1, 1, 0, 1, 1), (0, 0, 0, 1, 0, 0, 1, 0, 1, 0, 0, 1)): m.quad(*[p(*f[i:i + 3]) for i in (0, 3, 6, 9)], c)
        g.v.extend(m.outward(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2)).v)
    box(-0.2, 0.2, -0.05, 0.42, -0.24, 0.02, cols[1]); box(-0.17, 0.17, -0.06, 0.1, 0.02, 0.6, '#2b3140'); box(-0.12, 0.12, 0.42, 0.68, -0.18, 0.06, '#f4f1ea')
    return g
