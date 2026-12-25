"""The cable car from the Big Buddha of Hong Kong up into the mountains (Ngong Ping 360): the station at the edge of town, the masts, both ropes and
the station near the top. tools/outskirts.py calls it; extras.ropeway in data/<city>.json is the loop the cabins follow (scripts/ropeway.gd)."""
import math
import numpy as np

SIDE, EVERY = 1.25, 25.0      # from the middle to a rope; metres from mast to mast

def build(Mesh, rgb, at, ok, free, near, top):
    """at(x, z) = height of the ground, ok(x, z) = the lower station fits there, free(x, z) = no house stands there yet, near = it wants to be close to this, top = (x0, x1, z0, z1): where the other one looks for the highest spot
    Returns the triangles, the loop of the cabins, and where nothing may grow or stand: [(x, z, r)]"""
    spots = [(x, z) for x in range(int(near[0]) - 45, int(near[0]) + 10, 2) for z in range(int(near[1]) - 35, int(near[1]) + 25, 2) if ok(x, z)]
    if not spots: return None
    B = np.array(max(((x, z) for x in range(top[0], top[1], 2) for z in range(top[2], top[3], 2)), key=lambda p: at(*p) - 0.1 * abs(math.dist(p, near) - 115)), float)
    def cost(p):                              # near the Buddha, with no house in the way of the ropes and none in front of it as the camera looks
        q = np.array(p, float); w = (B - q) / np.hypot(*(B - q)); return math.dist(p, near) + 5 * sum(not free(*(q + w * d)) for d in range(8, 60, 4)) + 6 * sum(not free(p[0] + d, p[1] + d) for d in (5, 9, 13))
    A = np.array(min(spots, key=cost), float)
    L = float(np.hypot(*(B - A))); u = (B - A) / L; s = np.array([-u[1], u[0]]); g = Mesh(); white, steel, dark, glass, stone = (rgb(c) for c in ('#eef2f5', '#c3ccd6', '#4a5364', '#a9d8ea', '#b8b4aa'))
    P = lambda a, b, y: (float(A[0] + u[0] * a + s[0] * b), float(y), float(A[1] + u[1] * a + s[1] * b)); land = lambda a, b=0.0: at(*P(a, b, 0)[::2])
    def body(low, high, y0, y1, col, glow=0.0):      # low, high = (a0, a1, b0, b1) at the foot and at the top
        m = Mesh(); c = lambda q, y: [P(q[i], q[j], y) for i, j in ((0, 2), (1, 2), (1, 3), (0, 3))]; p, q = c(low, y0), c(high, y1)
        for i in range(4): j = (i + 1) % 4; m.quad(p[i], p[j], q[j], q[i], col, glow)
        m.quad(*q, col, glow); m.quad(*p, col, glow); g.v += m.outward(np.mean(p + q, axis=0)).v
    def bar(a0, a1, b0, b1, y0, y1, col, glow=0.0): body((a0, a1, b0, b1), (a0, a1, b0, b1), y0, y1, col, glow)
    n = max(2, round(L / EVERY)); marks = [0.0] + [L * i / n for i in range(1, n)] + [L]; high = [land(0) + 7.4] + [land(a) + 9.5 for a in marks[1:-1]] + [land(L) + 6.2]
    def rope(a):
        i = min(n - 1, max(0, int(np.searchsorted(marks, a, 'right')) - 1)); t = (a - marks[i]) / (marks[i + 1] - marks[i]); t = min(1, max(0, t)); return high[i] + (high[i + 1] - high[i]) * t - 4 * 1.1 * t * (1 - t)
    for _ in range(60):                       # no cabin brushes the trees
        low = min(np.arange(3, L - 3, 1.5), key=lambda a: rope(a) - max(land(a, -2), land(a), land(a, 2)))
        if rope(low) - max(land(low, -2), land(low), land(low, 2)) > 7.2: break
        i = min(range(1, n), key=lambda i: abs(marks[i] - low)); high[i] += 0.6
    for a, h in zip(marks[1:-1], high[1:-1]):
        f = land(a) - 1.5; body((a - 0.75, a + 0.75, -0.75, 0.75), (a - 0.28, a + 0.28, -0.28, 0.28), f, h + 0.5, steel); bar(a - 0.22, a + 0.22, -SIDE - 0.3, SIDE + 0.3, h + 0.3, h + 0.7, white); bar(a - 1, a + 1, -1, 1, f, land(a) + 0.5, stone)
        for o in (-SIDE, SIDE): bar(a - 0.9, a + 0.9, o - 0.12, o + 0.12, h + 0.05, h + 0.32, dark)
        bar(a - 0.16, a + 0.16, -0.16, 0.16, h + 0.75, h + 1.1, rgb('#ff4a3a'), -2.7)
    for a, out in ((0.0, -1), (L, 1)):        # both stations: a floor on a base, glass, a long white wing of a roof that is open towards the ropes
        h = high[0 if a == 0 else -1]; f = h - 3.3; q = sorted((a - out * 3.2, a + out * 6.4)); r = sorted((a - out * 0.4, a + out * 5.8)); base = min(land(a + i, j) for i in (-4, 0, 6) for j in (-4, 0, 4)) - 2
        body((q[0], q[1], -4, 4), (q[0], q[1], -3.7, 3.7), base, f, stone); bar(q[0] - 0.15, q[1] + 0.15, -3.9, 3.9, f, f + 0.22, white); bar(*r, -3.1, 3.1, f + 0.22, f + 3.0, glass, -0.35)
        for i in range(5):
            x = r[0] + (r[1] - r[0]) * i / 4
            for o in (-3.15, 3.15): bar(x - 0.09, x + 0.09, o - 0.09, o + 0.09, f + 0.2, f + 4.1, white)
        w = sorted((a - out * 3.9, a + out * 6.9)); body((w[0], w[1], -4.4, 4.4), (w[0] + 0.3, w[1] - 0.3, -1.2, 1.2), f + 4.1, f + 5.3, white); bar(w[0] - 0.05, w[1] + 0.05, -4.45, 4.45, f + 3.95, f + 4.12, rgb('#19e3ff'), -2.4)
        for k in range(int((f - base) / 2.4)): bar(q[0] + 0.7, q[1] - 0.7, -3.98, 3.98, base + 1.2 + k * 2.4, base + 2.2 + k * 2.4, rgb('#8fa3b3'), -0.4)
    step = np.linspace(-1.5, L + 1.5, round((L + 3) / 3) + 1); T = 0.045
    for o in (-SIDE, SIDE):
        for a, b in zip(step, step[1:]):
            p, q = P(a, o, rope(a)), P(b, o, rope(b)); d = np.array([s[0], 0, s[1]]) * T; k = lambda v, e: tuple(np.array(v) + e)
            for e in (d, np.array([0, T, 0])): g.quad(k(p, -e), k(q, -e), k(q, e), k(p, e), dark); g.quad(k(p, e), k(q, e), k(q, -e), k(p, -e), dark)
    turn = [i / 8 * math.pi for i in range(1, 8)]; loop = [P(a, SIDE, rope(a)) for a in step] + [P(L + 1.5 + math.sin(t) * SIDE, math.cos(t) * SIDE, rope(L)) for t in turn] + [P(a, -SIDE, rope(a)) for a in step[::-1]] + [P(-1.5 - math.sin(t) * SIDE, -math.cos(t) * SIDE, rope(0)) for t in turn]
    keep = [(*P(a, 0, 0)[::2], 3.4) for a in marks[1:-1]] + [(*P(a, 0, 0)[::2], 9.5) for a in (1.5, L - 1.5)] + [(*P(a, 0, 0)[::2], 5.5) for a in range(8, int(L), 4) if rope(a) - land(a) < 30] + [(A[0] + d, A[1] + d, 6.5) for d in (9, 14)]
    print('cable car: %.0f m long, from %s to %s, up %.0f m, %d masts, %d triangles' % (L, A, B, high[-1] - high[0], n - 1, len(g.v) // 3)); return g, [[round(v, 2) for v in p] for p in loop], keep
