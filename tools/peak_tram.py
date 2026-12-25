"""The Peak Tram of Hong Kong: a station at the foot of the mountain, one steep straight track with a passing place in the middle, the station up at the view, and the car.
tools/outskirts.py calls it; extras.peak_tram in data/<city>.json has the ways of both cars (scripts/peak_tram.gd)."""
import math
import numpy as np

HALF, LOOP, WAY = 0.62, 9.0, 1.3      # from the middle of a track to a rail; how long the passing place is to each side; how far each car goes aside there

def solid(Mesh, P):
    """body(low, high, y0, y1): a block between two rectangles (a0, a1, b0, b1), along and across the track; bar(): the same one straight up"""
    g = Mesh()
    def body(low, high, y0, y1, col, glow=0.0):
        m = Mesh(); c = lambda q, y: [P(q[i], q[j], y) for i, j in ((0, 2), (1, 2), (1, 3), (0, 3))]; p, q = c(low, y0), c(high, y1)
        for i in range(4): j = (i + 1) % 4; m.quad(p[i], p[j], q[j], q[i], col, glow)
        m.quad(*q, col, glow); g.v += m.outward(np.mean(p + q, axis=0)).v
    return g, body, lambda a0, a1, b0, b1, y0, y1, col, glow=0.0: body((a0, a1, b0, b1), (a0, a1, b0, b1), y0, y1, col, glow)

def build(Mesh, rgb, at, ok, free, near, stand):
    """at(x, z) = height of the ground, ok(x, z) = flat and empty enough for the lower station, free(x, z) = no house there, near = close to this, stand = what is there already [(x, z, r)]
    Returns the triangles, both ways [[x, y, z], ...] from below, where nothing may grow or stand, and where street lamps belong"""
    best = None
    for x in range(int(near[0]) - 60, int(near[0]) + 12, 2):
        for z in range(int(near[1]) - 40, int(near[1]) + 50, 2):
            if not ok(x, z): continue
            for t in range(0, 360, 10):
                u, v = math.cos(math.radians(t)), math.sin(math.radians(t))
                for L in (44, 52, 60, 68):
                    h = [at(x + u * a, z + v * a) for a in range(0, L + 1, 4)]; up = h[-1] - h[0]
                    if not 18 < up < 0.72 * L or any(math.dist((x + u * a, z + v * a), q[:2]) < q[2] + 4 for a in range(0, L + 8, 4) for q in stand): continue
                    if any(not free(x + u * a, z + v * a) for a in range(6, L, 4)): continue
                    bump = max(abs(y - (h[0] + up * i / (len(h) - 1))) for i, y in enumerate(h))
                    facing = -(u + v) / 1.414      # the camera sees the slope that comes down towards it
                    worth = up + 9 * facing - 1.6 * bump - 0.35 * math.dist((x, z), near) - 5 * sum(not free(x + d, z + d) for d in (6, 10, 14))
                    if best is None or worth > best[0]: best = worth, x, z, u, v, L, h
    if not best: return None
    _, x, z, u, v, L, h = best; land = lambda a, b=0.0: at(x + u * a - v * b, z + v * a + u * b); P = lambda a, b, y: (float(x + u * a - v * b), float(y), float(z + v * a + u * b))
    g, body, bar = solid(Mesh, P); stone, dark, steel, white, green, glass, wood = (rgb(c) for c in ('#8f8b81', '#55524f', '#c9d0d8', '#f1eee6', '#1f7a55', '#ffe0a8', '#7a5a42'))
    step = np.arange(0, L + 0.1, 2.0); ground = np.array([land(a) for a in step]); line = np.convolve(np.pad(ground, 4, mode='edge'), np.ones(9) / 9, 'valid')
    line = np.maximum.accumulate(line); line[:3] = line[2]; line[-3:] = line[-3]; line += max(0.5, float(np.max(np.minimum(ground - line, 1.4)))); high = lambda a: float(np.interp(a, step, line))
    aside = lambda a: WAY * max(0.0, min(1.0, (LOOP - abs(a - L / 2)) / 4.5))
    for a, b in zip(step, step[1:]):          # a bed of concrete, on pillars where the ground falls away
        w0, w1, y0, y1 = 1.15 + aside(a), 1.15 + aside(b), high(a), high(b); m = Mesh(); low = min(land(a), land(b), land(a, w0), land(a, -w0)); deep = min(1.0, max(0.35, y0 - low + 0.3)) if y0 - low < 2.2 else 0.5
        p = [P(a, -w0, y0), P(b, -w1, y1), P(b, w1, y1), P(a, w0, y0)]; q = [(c[0], c[1] - deep, c[2]) for c in p]
        m.quad(*p, stone)
        for i in range(4): j = (i + 1) % 4; m.quad(p[i], p[j], q[j], q[i], tuple(np.array(stone) * 0.86))
        g.v += m.outward(np.mean(p + q, axis=0)).v
        if y0 - low >= 2.2 and int(a / 2) % 3 == 0: bar(a - 0.35, a + 0.35, -0.8, 0.8, low - 1, y0 - 0.4, stone)
    for i, a in enumerate(np.arange(0.5, L, 1.0)):      # sleepers and rails, one track or two
        for s in ((-1, 1) if aside(a) > 0.02 else (0,)):
            o = s * aside(a); y = high(a); bar(a - 0.17, a + 0.17, o - 0.85, o + 0.85, y, y + 0.07, dark)
            for r in (-HALF, HALF):
                q = [P(a - 0.5, s * aside(a - 0.5) + r + d, high(a - 0.5) + 0.15) for d in (-0.06, 0.06)] + [P(a + 0.5, s * aside(a + 0.5) + r + d, high(a + 0.5) + 0.15) for d in (0.06, -0.06)]; m = Mesh(); m.quad(*q, steel); g.v += m.outward(np.array([0, -1e6, 0])).v
    for i, a in enumerate(np.arange(6, L - 5, 6.5)):      # lamps along the track
        o = (1.5 + aside(a)) * (1 if i % 2 else -1); y = land(a, o); bar(a - 0.06, a + 0.06, o - 0.06, o + 0.06, y - 0.6, high(a) + 1.7, dark); body((a - 0.2, a + 0.2, o - 0.2, o + 0.2), (a - 0.12, a + 0.12, o - 0.12, o + 0.12), high(a) + 1.7, high(a) + 2.1, rgb('#ffdca0'), -2.6)
    # the square in front: the car of 1888 on a piece of track, beds of flowers, guests with bags
    old = car(Mesh, rgb, '#a5342f', '#e9d7ae', 0.86); c = P(-3, 0, 0); c = c[0] + 9.5, c[2] + 9.5; t = math.pi / 4; y = max(at(c[0] + i, c[1] + j) for i in (-3, 3) for j in (-3, 3)) + 0.34; Q = lambda a, b, y_: (c[0] + b * math.cos(t) + a * math.sin(t), y_, c[1] - b * math.sin(t) + a * math.cos(t)); g.v += [(*Q(q[2], q[0], q[1] + y), *q[3:]) for q in old.v]
    g2, body2, bar2 = solid(Mesh, Q); bar2(-3.4, 3.4, -1.3, 1.3, y - 1.2, y - 0.06, stone); bar2(-3.2, 3.2, -0.66, -0.56, y - 0.06, y + 0.02, steel); bar2(-3.2, 3.2, 0.56, 0.66, y - 0.06, y + 0.02, steel)
    for s in (-1, 1):
        bar2(-2.6, 2.6, s * 3.6 - 0.6, s * 3.6 + 0.6, y - 1.2, y - 0.05, rgb('#c9c4b6')); bar2(-2.5, 2.5, s * 3.6 - 0.5, s * 3.6 + 0.5, y - 0.05, y + 0.1, rgb('#4c9a47'))
        for i in range(8): a = -2.2 + i * 0.63; body2((a - 0.24, a + 0.24, s * 3.6 - 0.32, s * 3.6 + 0.32), (a - 0.1, a + 0.1, s * 3.6 - 0.12, s * 3.6 + 0.12), y + 0.08, y + 0.5, rgb(('#e25a7e', '#f4c542', '#f6f0ea', '#d8463c')[i % 4]))
    for i, (a, o) in enumerate(((-4.4, 1.0), (-4.7, 1.7), (4.3, -1.4), (0.6, 2.2), (-1.2, -2.3), (4.6, 1.2))):
        w = rgb(('#e2504a', '#3f8fd0', '#f2c14e', '#6a4fa3', '#3aa07a', '#ef8f4a')[i]); f = at(*Q(a, o, 0)[::2]) + 0.06; bar2(a - 0.12, a + 0.12, o - 0.16, o + 0.16, f, f + 0.45, rgb('#4a5364')); body2((a - 0.15, a + 0.15, o - 0.2, o + 0.2), (a - 0.12, a + 0.12, o - 0.16, o + 0.16), f + 0.45, f + 0.9, w); bar2(a - 0.12, a + 0.12, o - 0.12, o + 0.12, f + 0.92, f + 1.17, rgb('#f0c49a'))
    g.v += g2.v; lamps = [Q(a, o, 0)[::2] for a, o in ((3.5, 3.6), (-3.5, -3.6))]
    # below: a hall in white and green, open towards the track, a clock tower and a round sign
    y = high(0); low = min(land(a, b) for a in (-8, -3, 2) for b in (-3, 0, 3)) - 1.5
    bar(-8, 1.6, -3.4, 3.4, low, y + 0.1, stone); bar(-7.6, -4.2, -3, 3, y + 0.1, y + 3.1, white); bar(-7.7, -7.55, -2.4, 2.4, y + 0.5, y + 2.4, glass, -1.75); bar(-7, -4.8, -3.08, 3.08, y + 0.6, y + 2.3, glass, -1.75)
    ground0 = max(land(a, b) for a in (-8, 1) for b in (-3.4, 3.4))
    if y - ground0 > 1.9:                     # the ticket hall under it: lit doors and windows all round
        for a in np.arange(-6.6, 1.0, 1.9): bar(a - 0.62, a + 0.62, -3.46, 3.46, ground0 + 0.1, min(y - 0.35, ground0 + 2.1), glass, -1.75)
        for o in (-1.7, 0, 1.7): bar(-8.06, -7.9, o - 0.6, o + 0.6, ground0 + 0.1, min(y - 0.35, ground0 + 2.1), glass, -1.75)
    for a in (-3.6, -1.2, 1.2):
        for o in (-2.9, 2.9): bar(a - 0.12, a + 0.12, o - 0.12, o + 0.12, y + 0.1, y + 3.1, green)
    body((-8, 1.7, -3.6, 3.6), (-7.4, 1.4, -0.5, 0.5), y + 3.1, y + 4.7, green); bar(-8.05, 1.75, -3.65, 3.65, y + 2.95, y + 3.12, white); bar(-7.9, 1.6, -3.7, 3.7, y + 2.86, y + 2.95, rgb('#ffcf6a'), -2.2)
    bar(-7.4, -5.6, -4.6, -3, low, y + 5.6, white); body((-7.6, -5.4, -4.8, -2.8), (-6.6, -6.4, -3.9, -3.7), y + 5.6, y + 7.2, green); bar(-7.5, -5.5, -4.7, -2.9, y + 4.2, y + 5.2, rgb('#ffe9b8'), -1.8)
    # above: a terrace on a wall, a hall that opens like a bowl, people at the rail see the whole town
    y = high(L); low = min(land(a, b) for a in (L - 1, L + 4, L + 9) for b in (-5, 0, 5)) - 2
    bar(L - 0.4, L + 10, -5.4, 5.4, low, y + 0.1, stone); body((L + 2.6, L + 7.6, -2.4, 2.4), (L + 1.4, L + 8.8, -4.4, 4.4), y + 0.1, y + 3.0, white); body((L + 2.2, L + 8.0, -3.0, 3.0), (L + 1.3, L + 8.9, -4.5, 4.5), y + 1.0, y + 2.6, glass, -1.75)
    body((L + 0.7, L + 9.5, -5.1, 5.1), (L + 0.2, L + 10, -5.8, 5.8), y + 3.0, y + 3.7, rgb('#dfe6ec')); bar(L + 0.15, L + 10.05, -5.85, 5.85, y + 3.66, y + 3.8, rgb('#19e3ff'), -2.4); bar(L + 0.6, L + 9.6, -5.4, 5.4, y + 3.8, y + 3.9, wood)
    for o in np.arange(-5.2, 5.3, 1.3): bar(L - 0.3, L - 0.22, o - 0.04, o + 0.04, y + 0.1, y + 0.75, steel)
    bar(L - 0.32, L - 0.2, -5.3, -1.6, y + 0.7, y + 0.8, steel); bar(L - 0.32, L - 0.2, 1.6, 5.3, y + 0.7, y + 0.8, steel)
    for i, (a, o) in enumerate(((L + 0.3, -4.4), (L + 0.3, -3.1), (L + 0.4, 2.6), (L + 0.3, 3.9), (L + 3, 5.0), (L + 6, -5.0))):      # guests
        c = rgb(('#e2504a', '#3f8fd0', '#f2c14e', '#6a4fa3', '#3aa07a', '#ef8f4a')[i]); bar(a - 0.12, a + 0.12, o - 0.16, o + 0.16, y + 0.1, y + 0.5, rgb('#4a5364')); body((a - 0.15, a + 0.15, o - 0.2, o + 0.2), (a - 0.12, a + 0.12, o - 0.16, o + 0.16), y + 0.5, y + 0.95, c); bar(a - 0.12, a + 0.12, o - 0.12, o + 0.12, y + 0.97, y + 1.22, rgb('#f0c49a'))
    ways = [[[round(c, 2) for c in P(a, s * aside(a), high(a) + 0.16)] for a in np.arange(3.4, L - 3.3, 1.0)] for s in (-1, 1)]
    keep = [(*P(a, 0, 0)[::2], 3.4 + aside(a)) for a in range(2, int(L), 3)] + [(*P(-3, 0, 0)[::2], 8.0), (*P(L + 5, 0, 0)[::2], 8.5)] + [(P(-3, 0, 0)[0] + d, P(-3, 0, 0)[2] + d, 6.0) for d in (7, 12)]
    print('peak tram: from', (x, z), 'up %.0f m on %.0f m,' % (high(L) - high(0), L), len(g.v) // 3, 'triangles'); return g, ways, keep, lamps

def car(Mesh, rgb, paint='#1f7a55', roof='#f4f0e4', size=1.0):
    """The car, 5.6 m long, its front at +z: green below, a long window, a white roof"""
    g, body, bar = solid(Mesh, lambda a, b, y: (float(b) * size, float(y) * size, float(a) * size)); green, white, glass, dark, gold = (rgb(c) for c in (paint, roof, '#ffe3ae', '#39414d', '#ffcf5a'))
    bar(-2.6, 2.6, -0.62, 0.62, 0, 0.3, dark); bar(-2.8, 2.8, -0.88, 0.88, 0.3, 1.05, green); bar(-2.82, 2.82, -0.9, 0.9, 0.92, 1.02, gold); bar(-2.72, 2.72, -0.84, 0.84, 1.05, 1.95, glass, -1.7)
    for a in (-2.76, -1.66, -0.55, 0.55, 1.66, 2.76):
        for o in (-0.85, 0.85): bar(a - 0.07, a + 0.07, o - 0.04, o + 0.04, 1.05, 1.95, green)
    body((-2.95, 2.95, -0.98, 0.98), (-2.7, 2.7, -0.7, 0.7), 1.95, 2.25, white); bar(-2.2, 2.2, -0.26, 0.26, 2.25, 2.36, green)
    for a in (-1.5, 0, 1.5): bar(a - 0.35, a + 0.35, -0.5, 0.5, 2.24, 2.44, dark)
    for a in (-2.84, 2.84):
        for o in (-0.55, 0.55): bar(a - 0.05, a + 0.05, o - 0.13, o + 0.13, 0.5, 0.74, gold, -2.6)
    return g
