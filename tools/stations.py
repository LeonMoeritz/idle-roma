"""The city service: one station per city, in the style of that city, with its vehicle and its crew.
     Rome restorers, Paris police on bicycles, Cairo medics, Kyoto fire brigade, Bad Gastein mountain rescue,
     Berlin the street sweepers.
   python tools/stations.py [city ...]     writes to tools/raw/<city>/
     service_0.bin          the building site, service_1..3.bin the station: each level adds something
     service_car.bin        the vehicle, front to +z (Bad Gastein: service_car_snow.bin for the winter;
                            Paris: service_legs0/1.bin, two positions of the pedalling legs)
     service_crew.bin       two of the crew
   In the frame of the plot: x across, z to the street, the vehicle stands at DOOR and leaves straight ahead.
   and "service" (which of the "plots" it stands on) to data/<city>.json.
   Then tools/build_models.gd with the word "service", once tools/clear_plot.gd (takes the houses off that plot), tools/tile_models.gd."""
import json, math, os, random, sys
import numpy as np
from queues import At, Kit, rgb, shade

DOOR = -2.2                    # as in scripts/services.gd
G = 0.12
GLASS, WHITE, DARK, GOLD, GREY = rgb('#5c7f96'), rgb('#fbf6ea'), rgb('#3a3436'), rgb('#e8b83a'), rgb('#9aa0a8')
WOOD, WOODD, SKIN, BLACK, GREEN = rgb('#9a6a42'), rgb('#6b4a38'), rgb('#f0bf98'), rgb('#262a35'), rgb('#2e9e5b')
R = random.Random(4)
lit = lambda: -R.uniform(0.15, 0.9)      # a window: each has its own number
NIGHT = -2.0                             # glows after dark only

def tiled(t):
    """One triangle of a roof with tiles on it (kind 7), as roofed() in tools/web/js/kit.js does it for the sights: counted along the eaves and up the slope"""
    P = np.array([q[:3] for q in t], float); N = np.cross(P[1] - P[0], P[2] - P[0]); N /= max(np.linalg.norm(N), 1e-9); N = -N if N[1] < 0 else N
    if not 0.3 < N[1] < 0.997: return t
    h = math.hypot(N[0], N[2]); R = (N[2] / h, 0, -N[0] / h); U = (-N[0] * N[1] / h, h, -N[2] * N[1] / h); part = lambda v: (min(511, abs(round(v * 50))), int(round(v * 50) > 0)); out = []
    for q, p in zip(t, P): (a, right), (b, up) = part(np.dot(p, R)), part(np.dot(p, U)); out.append((*q[:8], float(7 * 1048576 + a * 2048 + b * 4 + right * 2 + up)))
    return out
class Plot(At):
    def __init__(s): super().__init__(Kit(), (0, 0), (0, 1))
    def gable(s, x, z, w, d, y, h, col, along='x', tiles=False):
        s.box(x, z, w, d, y - 0.08, y, shade(col, 0.75)); n = len(s.k.v); s.box(x, z, w, d, y, y + h, col, w if along == 'x' else 0.05, 0.05 if along == 'x' else d)
        if tiles and w * d > 4: s.k.v[n:] = [q for i in range(n, len(s.k.v), 3) for q in tiled(s.k.v[i:i + 3])]
    def window(s, x, z, w, y0, y1, frame, col=GLASS, side='z'):
        a, b = (w, 0.05) if side == 'z' else (0.05, w); o = 0.12
        s.box(x, z, a + (o if side == 'z' else 0), b + (o if side == 'x' else 0), y0 - 0.06, y1 + 0.06, frame)
        s.box(x + (0.035 if side == 'x' else 0), z + (0.035 if side == 'z' else 0), a, b, y0, y1, col, glow=lit())
    def bar(s, a, b, w, h, col): s.k.beam((*a,), (*b,), w, h, col)
    def lamp(s, x, y, z, r, col): s.k.ball(x, y, z, r, col); s.k.v[-24:] = [(*q[:7], NIGHT, q[8]) for q in s.k.v[-24:]]
    def dome(s, x, z, r, y, col, h=1.0, n=10):
        ring = [(math.cos(t) * r, math.sin(t) * r * h) for t in (0, 0.35, 0.7, 1.05, 1.35)]
        for (r0, y0), (r1, y1) in zip(ring, ring[1:]): s.post(x, z, r0, y + y0, y + y1, col, r1, n)
        s.post(x, z, ring[-1][0], y + ring[-1][1], y + r * h, col, 0.02, n)
    def arch(s, x, z, w, y0, y1, col, depth=0.06, k=(0.3, 0.6)):
        """A pointed opening (k = (0.36, 0.87) makes it round), dark, flat on a wall that looks to the front"""
        m = y0 + (y1 - y0) * 0.6; P = [(x - w / 2, y0), (x + w / 2, y0), (x + w / 2, m), (x + w * k[0], m + (y1 - m) * k[1]), (x, y1), (x - w * k[0], m + (y1 - m) * k[1]), (x - w / 2, m)]
        s.k.hull([[(p, q, z + depth) for p, q in P], [(p, q, z) for p, q in P]] + [[(*P[i], z), (*P[(i + 1) % 7], z), (*P[(i + 1) % 7], z + depth), (*P[i], z + depth)] for i in range(7)], col)
    def pot(s, x, z, leaf='#5f9a48', pot='#b5653a', r=0.22): s.post(x, z, r * 0.8, G, G + 0.3, rgb(pot), r); s.k.ball(x, G + 0.5, z, r * 1.35, rgb(leaf), 1.1)
    def floor(s, col): s.box(0, 0, 8.3, 5.9, 0.0, G, rgb(col)); s.box(DOOR, 2.0, 2.4, 1.9, G, G + 0.015, shade(rgb(col), 0.86))

def site(city, col):
    """Before it is built: a plot with a fence, a heap of what it will be made of, and a sign"""
    s = Plot(); s.floor(col); stuff = {'rome': '#efe6d6', 'paris': '#e6d7b8', 'cairo': '#e2bf8c', 'kyoto': '#a98060', 'gastein': '#8a5a38', 'berlin': '#b4553f', 'shanghai': '#9aa3b0'}[city]; c = rgb(stuff)
    for x in np.arange(-3.9, 4.0, 1.3): s.box(x, 2.75, 0.1, 0.1, G, G + 0.75, WOOD); s.box(x, -2.75, 0.1, 0.1, G, G + 0.75, WOOD)
    for z in (2.75, -2.75):
        for y in (0.35, 0.62): s.bar((-3.9, G + y, z), (3.9, G + y, z), 0.05, 0.1, WOOD)
    for x in (-3.9, 3.9):
        for y in (0.35, 0.62): s.bar((x, G + y, -2.75), (x, G + y, 2.75), 0.05, 0.1, WOOD)
    for i in range(3):                      # beams or blocks
        for j in range(3 - i): s.box(-2 + j * 0.62 + i * 0.31, -0.8, 0.54, 2.2 if city in ('kyoto', 'gastein') else 0.8, G + i * 0.4, G + i * 0.4 + 0.38, shade(c, 0.9 + 0.06 * ((i + j) % 3)))
    s.post(2.4, -1.0, 1.1, G, G + 0.6, rgb('#d9bd8c'), 0.15, 8)
    s.box(0.9, 1.6, 0.1, 0.1, G, G + 1.5, WOODD); s.box(2.1, 1.6, 0.1, 0.1, G, G + 1.5, WOODD); s.box(1.5, 1.66, 1.6, 0.08, G + 0.75, G + 1.6, WHITE); s.box(1.5, 1.72, 0.9, 0.03, G + 1.12, G + 1.24, rgb('#f08a24')); s.box(1.5, 1.72, 0.13, 0.03, G + 0.88, G + 1.48, rgb('#f08a24'))
    return s

# ---- Kyoto: the fire brigade, a wooden house under curved roofs with a watchtower ----
TILE = rgb('#4d566a'); RED = rgb('#d8372f')
def jroof(s, x, z, w, d, y, h, col=TILE):
    s.box(x, z, w * 0.94, d * 0.94, y - 0.08, y, WHITE); s.box(x, z, w + 0.5, d + 0.5, y, y + 0.1, shade(col, 0.8)); s.box(x, z, w + 0.5, d + 0.5, y + 0.1, y + h * 0.35, col, w * 0.86, d * 0.8)
    s.box(x, z, w * 0.86, d * 0.8, y + h * 0.35, y + h, col, w * 0.8, 0.06); s.box(x, z, w * 0.86, 0.16, y + h - 0.04, y + h + 0.12, shade(col, 0.65))
    for q in (-1, 1): s.box(x + q * w * 0.43, z, 0.14, 0.2, y + h, y + h + 0.24, shade(col, 0.6))
def lantern(s, x, y, z, k=1.0):
    s.post(x, z, 0.1 * k, y, y + 0.08 * k, BLACK, 0.16 * k, 8); s.post(x, z, 0.16 * k, y + 0.08 * k, y + 0.5 * k, rgb('#f4543f'), None, 8); s.k.v[-84:] = [(*q[:7], NIGHT, q[8]) for q in s.k.v[-84:]]; s.post(x, z, 0.16 * k, y + 0.5 * k, y + 0.58 * k, BLACK, 0.1 * k, 8)
def kyoto(l):
    s = Plot(); s.floor('#d9d6cc'); W = rgb('#fbf6ea')
    s.box(DOOR, -0.7, 3.2, 3.8, G, G + 0.05, GREY)                                   # the garage, open to the street
    s.box(DOOR, -2.55, 3.2, 0.12, G, 2.3, W)
    for x in (DOOR - 1.55, DOOR + 1.55): s.box(x, -0.7, 0.12, 3.8, G, 2.3, W); s.box(x, 1.2, 0.2, 0.2, G, 2.3, WOODD); s.box(x, -2.55, 0.2, 0.2, G, 2.3, WOODD); s.box(x, -0.7, 0.16, 3.8, 1.1, 1.22, WOODD)
    s.box(DOOR, 1.2, 3.3, 0.2, 2.1, 2.32, WOODD)
    for i in range(5): s.box(DOOR - 1.2 + i * 0.6, 1.24, 0.54, 0.05, 1.68, 2.1, RED if i % 2 == 0 else W)       # short curtain
    jroof(s, DOOR, -0.7, 3.5, 4.1, 2.35, 1.1)
    s.box(1.45, -0.9, 3.7, 3.4, G, 2.2, W)                                          # the watch room
    for x in (-0.35, 1.45, 3.25): s.box(x, 0.82, 0.16, 0.12, G, 2.2, WOODD)
    s.box(1.45, 0.82, 3.7, 0.12, G, 0.4, WOODD); s.box(1.45, 0.84, 3.7, 0.1, 1.72, 1.84, WOODD)
    s.window(0.55, 0.82, 1.3, 0.5, 1.6, WOODD, rgb('#f6ecd0')); s.box(2.35, 0.84, 1.1, 0.06, G, 1.66, WOODD); s.box(2.08, 0.88, 0.5, 0.04, 0.2, 1.58, rgb('#f6ecd0'), glow=lit()); s.box(2.63, 0.88, 0.5, 0.04, 0.2, 1.58, rgb('#f6ecd0'), glow=lit())
    for i in range(4): s.box(0.07 + i * 0.32, 0.89, 0.04, 0.03, 0.5, 1.6, WOODD)
    jroof(s, 1.45, -0.9, 4.0, 3.7, 2.2, 1.15)
    lantern(s, -0.35, 1.2, 1.08); lantern(s, 3.25, 1.2, 1.08)
    for i in range(3): s.post(3.55 - i * 0.42, 1.7, 0.19, G, G + 0.36, WOOD, 0.22, 8); s.post(3.55 - i * 0.42, 1.7, 0.225, G + 0.22, G + 0.27, RED, None, 8)       # water buckets
    s.post(3.34, 1.7, 0.19, G + 0.36, G + 0.7, WOOD, 0.22, 8)
    if l > 1:                                                                         # the watchtower with its bell
        x, z = 2.9, -1.7; top = 6.0
        for a in (-1, 1):
            for b in (-1, 1): s.k.hull([[(x + a * p + u, y, z + b * p + v) for u, v in ((-.06, -.06), (.06, -.06), (.06, .06), (-.06, .06))] for p, y in ((0.66, 2.4), (0.46, top))] + [[(x + a * p + u, y, z + b * p + v) for p, y, (u, v) in ((0.66, 2.4, e), (0.66, 2.4, f), (0.46, top, f), (0.46, top, e))] for e, f in (((-.06, -.06), (.06, -.06)), ((.06, -.06), (.06, .06)), ((.06, .06), (-.06, .06)), ((-.06, .06), (-.06, -.06)))], RED)
        for y, p in ((3.6, 0.6), (4.7, 0.53)): s.box(x, z + p, p * 2, 0.08, y, y + 0.1, WOODD); s.box(x, z - p, p * 2, 0.08, y, y + 0.1, WOODD); s.box(x + p, z, 0.08, p * 2, y, y + 0.1, WOODD); s.box(x - p, z, 0.08, p * 2, y, y + 0.1, WOODD)
        s.box(x, z, 1.5, 1.5, top - 0.6, top - 0.48, WOODD)
        for q in (-0.7, 0.7): s.box(x + q, z, 0.06, 1.46, top - 0.3, top - 0.22, RED); s.box(x, z + q, 1.46, 0.06, top - 0.3, top - 0.22, RED)
        s.post(x, z, 0.24, top + 0.05, top + 0.42, GOLD, 0.14, 8); jroof(s, x, z, 1.25, 1.25, top + 0.5, 0.75)
    if l > 2:                                                                         # the matoi, the standard of the brigade, a gate and a pine
        for x in (-0.35, 3.9): s.post(x, 2.35, 0.05, G, 2.7, BLACK, None, 6); s.post(x, 2.35, 0.3, 2.1, 2.5, WHITE, 0.3, 8); s.k.ball(x, 2.85, 2.35, 0.26, GOLD, 1.0); [s.box(x + math.cos(t) * 0.27, 2.35 + math.sin(t) * 0.27, 0.07, 0.07, 1.3, 2.1, WHITE if i % 2 else RED) for i, t in enumerate(np.arange(0, 6.2, math.tau / 8))]
        for i in range(5): lantern(s, 0.3 + i * 0.6, 1.72, 1.15, 0.7)
        s.post(1.6, 2.2, 0.09, G, 1.0, WOODD, 0.06); s.k.ball(1.45, 1.05, 2.2, 0.42, rgb('#3f7a4a'), 0.5); s.k.ball(1.85, 1.4, 2.2, 0.34, rgb('#4f8f55'), 0.5)
    return s

# ---- Shanghai: a fire station of glass and steel, three storeys of it hang over the red doors ----
def shanghai(l):
    s = Plot(); s.floor('#a9adb5'); ST, SD, GL, W = rgb('#dfe4e9'), rgb('#3a4152'), rgb('#5d86a8'), rgb('#f4f7f9'); CY, PK = rgb('#19e3ff'), rgb('#ff2f8e'); SH = -2.5; top = (3.4, 5.0, 6.6)[l - 1]
    s.box(DOOR, -0.7, 3.2, 3.8, G, G + 0.03, rgb('#7b7f88')); s.box(DOOR, -2.55, 3.2, 0.12, G, 2.6, SD)                                              # the hall for the engine, its red doors folded up
    for q in (-1, 1): s.box(DOOR + q * 1.55, -0.7, 0.14, 3.8, G, 2.6, ST); s.box(DOOR + q * 1.46, 1.2, 0.2, 0.2, G, 2.6, RED)
    for i in range(3): s.box(DOOR, 1.1 - i * 0.02, 2.8, 0.06, 2.0 + i * 0.2, 2.18 + i * 0.2, shade(RED, 1.0 if i % 2 else 0.85))
    s.box(1.65, -0.75, 4.4, 3.8, G, 2.6, ST)
    for i in range(3): x = 0.2 + i * 1.3; s.box(x, 1.16, 1.1, 0.05, 0.35, 2.2, GLASS, glow=lit()); s.box(x + 0.6, 1.18, 0.08, 0.08, G, 2.6, SD)
    s.box(1.5, 1.2, 0.9, 0.08, G, 2.0, RED); s.box(1.5, 1.25, 0.7, 0.04, 0.2, 1.9, GLASS, glow=lit())
    s.box(0.1, -0.7, 7.9, 4.1, 2.6, 2.82, W); s.box(0.1, 1.38, 7.9, 0.05, 2.62, 2.72, CY, glow=SH)
    y = 2.82
    while y < top - 0.1:                                                              # floors of glass, each a little further back
        k = (y - 2.82) * 0.12; s.box(0.1, -0.8 - k / 2, 7.4 - k, 3.7 - k, y, y + 1.42, GL)
        for i in range(8): x = 0.1 - (7.4 - k) / 2 + (i + 0.5) * (7.4 - k) / 8; s.box(x, 1.06 - k, 0.78, 0.04, y + 0.18, y + 1.24, GLASS, glow=lit())
        for i in range(4): z = -0.8 - k / 2 - (3.7 - k) / 2 + (i + 0.5) * (3.7 - k) / 4; s.box(0.1 + (7.4 - k) / 2 + 0.01, z, 0.04, 0.78, y + 0.18, y + 1.24, GLASS, glow=lit())
        s.box(0.1, -0.8 - k / 2, 7.6 - k, 3.9 - k, y + 1.42, y + 1.58, W); y += 1.6
    s.box(-1.9, 1.2, 1.9, 0.07, 2.95, 3.5, SD); s.box(-1.9, 1.25, 1.6, 0.03, 3.1, 3.35, RED, glow=SH)
    s.post(2.4, -1.0, 0.95, y - 0.02, y + 0.1, SD, None, 12); s.post(2.4, -1.0, 0.7, y + 0.1, y + 0.12, W, None, 12); s.post(2.4, -1.0, 0.55, y + 0.12, y + 0.14, SD, None, 12)      # helipad
    if l > 1:                                                                         # the drill tower with a ribbon of light
        x, z = 3.3, 0.6; s.box(x, z, 1.0, 1.0, 2.82, top + 2.2, ST); s.box(x, z, 1.14, 1.14, top + 2.2, top + 2.36, SD)
        for i in range(int((top + 2.0 - 3.0) / 0.75)): s.box(x, z + 0.51, 0.5, 0.03, 3.1 + i * 0.75, 3.55 + i * 0.75, GLASS, glow=lit())
        for q in (-1, 1): s.box(x + q * 0.47, z + 0.52, 0.07, 0.04, 2.9, top + 2.1, PK, glow=SH)
    if l > 2: s.post(3.3, 0.6, 0.05, top + 2.36, top + 4.0, GREY, 0.02, 6); s.box(3.3, 0.6, 0.12, 0.12, top + 4.0, top + 4.12, RED, glow=SH); [s.box(-3.4 + i * 0.5, 1.95, 0.3, 0.3, G, 0.55, SD) for i in range(3)]; [s.k.ball(-3.4 + i * 0.5, 0.75, 1.95, 0.24, rgb('#e884c0' if i % 2 else '#5fae55'), 0.8) for i in range(3)]
    return s

# ---- Paris: a police station, pale stone under a zinc roof, blue lamps ----
def paris(l):
    s = Plot(); s.floor('#d8d0be'); W, ST, Z, BL = rgb('#f1e4c8'), rgb('#d8c8a6'), rgb('#7587a4'), rgb('#2456b0'); H = 3.0 if l == 1 else 4.3
    s.box(DOOR, -2.5, 3.2, 0.1, G, 2.55, W); s.box(DOOR, -0.7, 2.9, 3.5, G, G + 0.03, shade(ST, 0.8))                                           # the bicycle shed, its blue doors folded back
    for q in (-1, 1):
        s.box(DOOR + q * 1.5, -0.75, 0.2, 3.6, G, 2.55, W); s.box(DOOR + q * 1.35, 1.0, 0.5, 0.16, G, 2.55, ST); s.box(DOOR + q * 1.42, 1.42, 0.08, 0.66, G, 2.0, BL); s.box(DOOR + q * 1.37, 1.42, 0.03, 0.46, 0.4, 1.8, rgb('#4a7ad0'))
        s.box(DOOR + q * 1.0, -1.9, 0.05, 1.1, 0.5, 0.56, GREY)
    s.box(DOOR, 1.0, 3.2, 0.16, 2.1, 2.55, ST); s.box(DOOR, 1.1, 1.5, 0.04, 2.2, 2.46, BL); s.box(DOOR, 1.13, 1.2, 0.02, 2.29, 2.37, WHITE)
    s.box(DOOR, -0.75, 3.4, 3.8, 2.55, 2.7, ST); s.box(DOOR, -0.75, 3.3, 3.7, 2.7, 3.25, Z, 2.7, 3.0)
    s.box(1.65, -0.75, 4.4, 3.9, G, H, W); s.box(1.65, -0.75, 4.5, 4.0, G, 0.5, ST)
    for y in np.arange(1.75, H, 1.3): s.box(1.65, -0.75, 4.55, 4.05, y, y + 0.1, ST)
    for q in (-0.5, 3.8):
        for i in range(int((H - 0.5) / 0.4)): s.box(q, 1.2, 0.3, 0.08, 0.55 + i * 0.4, 0.85 + i * 0.4, ST)
    s.box(1.65, -0.75, 4.75, 4.25, H, H + 0.18, ST); s.box(1.65, -0.75, 4.5, 4.0, H + 0.18, H + 1.15, Z, 3.7, 3.2); s.box(1.65, -0.75, 3.7, 3.2, H + 1.15, H + 1.35, shade(Z, 0.85), 3.3, 2.8)
    for x in (0.45, 1.65, 2.85):                                                        # dormers
        s.box(x, 1.0, 0.62, 0.7, H + 0.2, H + 0.85, W); s.window(x, 1.34, 0.36, H + 0.3, H + 0.75, WHITE); s.box(x, 1.02, 0.76, 0.84, H + 0.85, H + 1.05, Z, 0.2, 0.84)
    for y in ([] if l == 1 else [2.95]):
        for x in (0.2, 1.65, 3.1): s.window(x, 1.2, 0.6, y - 0.75, y + 0.2, WHITE); s.box(x, 1.34, 0.9, 0.04, y - 0.34, y - 0.3, DARK); [s.box(x - 0.42 + i * 0.14, 1.34, 0.03, 0.03, y - 0.76, y - 0.32, DARK) for i in range(7)]; s.box(x, 1.28, 0.9, 0.18, y - 0.82, y - 0.76, ST)
    for x in (0.2, 3.1): s.window(x, 1.2, 0.7, 0.7, 1.6, WHITE); [s.box(x + q * 0.52, 1.25, 0.24, 0.06, 0.66, 1.64, BL) for q in (-1, 1)]
    s.box(1.65, 1.24, 0.95, 0.12, G, 1.68, ST); s.box(1.65, 1.3, 0.72, 0.06, G, 1.5, BL); s.box(1.65, 1.5, 1.2, 0.6, G, G + 0.1, ST)
    s.box(1.65, 1.5, 1.5, 0.7, 1.72, 1.8, BL); s.box(1.65, 1.86, 1.3, 0.05, 1.8, 2.05, BL); s.box(1.65, 1.9, 1.0, 0.02, 1.87, 1.98, WHITE)
    for x in (0.95, 2.35): s.box(x, 1.4, 0.06, 0.2, 1.5, 1.58, DARK); s.lamp(x, 1.42, 1.56, 0.16, rgb('#5a9cff'))
    s.bar((-0.2, 2.2, 1.25), (-0.2, 3.1, 2.0), 0.05, 0.05, DARK)                         # the flag
    for i, c in enumerate((BL, WHITE, rgb('#d8372f'))): s.box(-0.2 + 0.05 + 0.24 * i + 0.12, 1.98, 0.24, 0.03, 2.5, 3.06, c)
    s.pot(-0.2, 1.9, '#4f8f55', '#33507f'); s.pot(3.7, 1.9, '#4f8f55', '#33507f')
    if l > 2:                                                                         # a corner tower with a clock, and a Morris column
        x, z = 3.5, 0.85; s.post(x, z, 0.75, G, H + 0.6, W, None, 8); s.post(x, z, 0.85, H + 0.6, H + 0.75, ST, None, 8); s.post(x, z, 0.82, H + 0.75, H + 2.2, Z, 0.06, 8); s.post(x, z, 0.03, H + 2.1, H + 2.8, GOLD)
        for y in (0.7, 2.2, 3.4): s.window(x, z + 0.7, 0.4, y, y + 0.75, WHITE)
        s.box(x, z + 0.74, 0.62, 0.06, H + 0.0, H + 0.55, GOLD); s.box(x, z + 0.78, 0.5, 0.05, H + 0.06, H + 0.49, WHITE, glow=NIGHT); s.box(x, z + 0.82, 0.04, 0.02, H + 0.26, H + 0.46, BLACK); s.box(x + 0.07, z + 0.82, 0.16, 0.02, H + 0.25, H + 0.29, BLACK)
        x, z = -0.5, 2.35; s.post(x, z, 0.3, G, 1.7, rgb('#2f5a48'), None, 8); s.post(x, z, 0.31, 0.5, 1.35, rgb('#f0d27a'), None, 8); s.post(x, z, 0.4, 1.7, 1.8, rgb('#2f5a48'), None, 8); s.dome(x, z, 0.32, 1.8, rgb('#2f5a48'))
    return s

# ---- Cairo: a clinic with domes, pointed arches and a shaded court ----
def cairo(l):
    s = Plot(); s.floor('#ead2a4'); W, T, TQ, CR = rgb('#f3e0b8'), rgb('#d9b57f'), rgb('#2f9c94'), GREEN      # a green cross: the red one is protected
    s.box(DOOR, -2.5, 3.2, 0.2, G, 2.2, W)
    for x in (DOOR - 1.5, DOOR + 1.5): s.box(x, -0.8, 0.2, 3.6, G, 2.2, W); s.box(x, 1.0, 0.34, 0.34, G, 2.2, T)
    s.box(DOOR, -0.8, 3.2, 3.6, 2.2, 2.4, T)
    for i in range(6): s.box(DOOR - 1.35 + i * 0.54, 1.0, 0.3, 0.2, 2.4, 2.65, W)
    for i in range(6): s.k.hull([[(DOOR - 1.5 + (i + e) * 0.5, y, z) for e, (y, z) in ((0, (2.2, 1.1)), (1, (2.2, 1.1)), (1, (1.75, 2.0)), (0, (1.75, 2.0)))], [(DOOR - 1.5 + (i + e) * 0.5, y - 0.05, z) for e, (y, z) in ((0, (2.2, 1.1)), (1, (2.2, 1.1)), (1, (1.75, 2.0)), (0, (1.75, 2.0)))]], TQ if i % 2 else WHITE)      # an awning
    s.box(1.65, -1.0, 4.3, 3.6, G, 2.5, W); s.box(1.65, -1.0, 4.45, 3.75, 2.5, 2.68, T)
    for i in range(8): s.box(-0.3 + i * 0.56, 0.83, 0.32, 0.16, 2.68, 2.98, W, 0.2); s.box(3.75, -2.6 + i * 0.45, 0.16, 0.26, 2.68, 2.98, W, 0.16, 0.14)
    s.arch(1.65, 0.8, 1.15, G, 2.05, T, 0.1); s.arch(1.65, 0.86, 0.85, G, 1.8, rgb('#7a4a30'), 0.08); s.box(1.65, 0.83, 3.9, 0.06, 0.32, 0.42, TQ)
    for x in (0.25, 3.05): s.arch(x, 0.8, 0.75, 0.62, 1.95, T, 0.08); s.arch(x, 0.86, 0.5, 0.72, 1.75, GLASS, 0.05); s.k.v[-72:] = [(*q[:7], -0.4, q[8]) for q in s.k.v[-72:]]
    s.post(1.65, -1.1, 1.25, 2.68, 3.1, W, None, 10); s.dome(1.65, -1.1, 1.2, 3.1, TQ, 1.05); s.post(1.65, -1.1, 0.05, 4.3, 4.75, GOLD); s.k.ball(1.65, 4.75, -1.1, 0.13, GOLD)
    s.box(1.65, 0.95, 0.72, 0.06, 2.05, 2.75, WHITE); s.box(1.65, 0.99, 0.5, 0.04, 2.32, 2.48, CR); s.box(1.65, 0.99, 0.16, 0.04, 2.15, 2.65, CR)
    for x in (0.65, 2.65): s.box(x, 0.98, 0.05, 0.3, 1.75, 1.8, DARK); s.lamp(x, 1.58, 1.08, 0.13, rgb('#ffce6a'))
    s.pot(-0.2, 1.35, '#6f9a4a'); s.pot(3.6, 1.35, '#6f9a4a')
    for i in range(3): s.post(3.1 + i * 0.4, 2.3, 0.1, G, G + 0.2, rgb('#b5653a'), 0.17, 8); s.post(3.1 + i * 0.4, 2.3, 0.17, G + 0.2, G + 0.4, rgb('#b5653a'), 0.07, 8)       # water jars
    if l > 1:                                                                         # sails for shade over benches
        for x, c in ((0.6, TQ), (2.5, WHITE)):
            P = [(x - 0.85, 2.05, 1.0), (x + 0.85, 1.85, 1.0), (x + 0.75, 1.7, 2.6), (x - 0.75, 1.9, 2.6)]; s.k.hull([P, [(a, b - 0.05, c_) for a, b, c_ in P]], c)
            for a, b, c_ in P[2:]: s.post(a, c_, 0.04, G, b, WOODD)
            s.box(x, 1.75, 1.0, 0.35, G + 0.3, G + 0.38, WOOD); s.box(x, 1.75, 0.8, 0.2, G, G + 0.3, T)
        for x in (0.0, 3.3): s.dome(x, -2.2, 0.5, 2.68, TQ, 1.0, 8)
    if l > 2:                                                                         # a slender tower and a palm
        x, z = 3.45, -0.1; s.box(x, z, 0.95, 0.95, G, 4.0, W); s.box(x, z, 1.15, 1.15, 4.0, 4.15, T); s.post(x, z, 0.42, 4.15, 5.6, W, None, 8); s.post(x, z, 0.6, 5.6, 5.72, T, None, 8); s.post(x, z, 0.3, 5.72, 6.2, W, None, 8); s.dome(x, z, 0.34, 6.2, TQ, 1.3, 8); s.post(x, z, 0.03, 6.6, 7.0, GOLD)
        s.arch(x, z + 0.47, 0.4, 2.9, 3.7, GLASS); s.box(x, z + 0.49, 0.97, 0.03, 2.6, 2.72, TQ)
        x, z = -0.35, 2.2; [s.post(x + i * 0.05, z, 0.12, G + i * 0.45, G + i * 0.45 + 0.47, rgb('#a87a48') if i % 2 else rgb('#8f6539'), 0.09) for i in range(6)]
        for i in range(7):
            t = i * math.tau / 7; c, d = math.cos(t), math.sin(t); y = G + 2.7; s.bar((x + 0.28, y, z), (x + 0.28 + c * 0.65, y + 0.2, z + d * 0.65), 0.24, 0.05, rgb('#5f9a48')); s.bar((x + 0.28 + c * 0.65, y + 0.2, z + d * 0.65), (x + 0.28 + c * 1.15, y - 0.25, z + d * 1.15), 0.18, 0.05, rgb('#4f8a3f'))
    return s

# ---- Berlin: the street sweepers, a depot of red brick with everything else in orange ----
ORANGE = rgb('#f4831f')
def berlin(l):
    s = Plot(); s.floor('#cdc6b8'); B, BD, S, Z = rgb('#b9583f'), rgb('#94432f'), rgb('#ead9b8'), rgb('#7f8791'); H = 2.7 if l == 1 else 4.1
    s.box(DOOR, -0.7, 3.0, 3.6, G, G + 0.03, rgb('#a29d94')); s.box(DOOR, -2.5, 3.2, 0.14, G, 2.5, B)                                     # the garage: an orange door rolled up under the lintel
    for q in (-1, 1): s.box(DOOR + q * 1.5, -0.75, 0.2, 3.6, G, 2.5, B); s.box(DOOR + q * 1.46, 1.02, 0.36, 0.2, G, 2.5, BD); s.box(DOOR + q * 1.46, 1.05, 0.4, 0.22, 1.2, 1.32, S)
    s.box(DOOR, 1.02, 3.28, 0.2, 2.12, 2.5, B)
    for i in range(3): s.box(DOOR, 0.92, 2.56, 0.08, 1.88 + i * 0.09, 1.96 + i * 0.09, shade(ORANGE, 1.0 if i % 2 else 0.86))
    s.box(DOOR, -0.75, 3.5, 3.9, 2.5, 2.64, S); s.box(DOOR, -0.75, 3.3, 3.7, 2.64, 2.86, B)
    for i in range(7): s.box(DOOR - 1.5 + i * 0.5, 1.02, 0.28, 0.22, 2.86, 3.08, B); s.box(DOOR - 1.5 + i * 0.5, 1.02, 0.32, 0.26, 3.08, 3.14, S)
    s.box(DOOR, 1.15, 1.5, 0.04, 2.2, 2.44, ORANGE); [s.box(DOOR - 0.5 + i * 0.25, 1.18, 0.14, 0.02, 2.27, 2.37, WHITE) for i in range(5)]
    s.box(1.65, -0.8, 4.3, 3.7, G, H, B); s.box(1.65, -0.8, 4.4, 3.8, G, 0.45, BD)
    for y in ([H - 0.42] if l == 1 else [2.3, H - 0.42]): s.box(1.65, -0.8, 4.38, 3.78, y, y + 0.12, S)
    for x in (-0.42, 3.72): s.box(x, 1.05, 0.3, 0.16, G, H, BD)
    s.box(1.65, -0.8, 4.6, 4.0, H, H + 0.14, S); s.box(1.65, -0.8, 4.3, 3.7, H + 0.14, H + 0.95, Z, 2.6, 2.0)
    for x in (0.55, 2.75):
        s.window(x, 1.08, 0.75, 0.75, 1.62, WHITE); s.box(x, 1.12, 0.95, 0.12, 0.62, 0.69, S); s.box(x, 1.1, 0.95, 0.06, 1.7, 1.8, S)
        if l > 1: s.window(x, 1.08, 0.75, 2.65, 3.4, WHITE); s.box(x, 1.12, 0.95, 0.12, 2.52, 2.59, S)
    if l > 1: s.window(1.65, 1.08, 0.6, 2.65, 3.4, WHITE)
    s.box(1.65, 1.08, 0.94, 0.1, G, 1.85, S); s.box(1.65, 1.14, 0.7, 0.06, G, 1.65, ORANGE); s.box(1.65, 1.18, 0.4, 0.03, 0.95, 1.5, GLASS, glow=lit()); s.box(1.65, 1.5, 1.2, 0.7, G, G + 0.09, S)
    for x in (1.05, 2.25): s.box(x, 1.2, 0.05, 0.26, 1.78, 1.83, DARK); s.lamp(x, 1.68, 1.3, 0.13, rgb('#ffc46a'))
    for i, c in enumerate((ORANGE, rgb('#3f7f5a'), rgb('#e8b83a'))):                          # the bins
        x = 2.55 + i * 0.52; s.box(x, 1.85, 0.36, 0.38, G + 0.06, G + 0.72, c, 0.42, 0.44); s.box(x, 1.85, 0.46, 0.48, G + 0.72, G + 0.8, shade(c, 0.8)); s.box(x, 2.05, 0.3, 0.06, G, G + 0.12, BLACK)
    for x in (-0.28, -0.08, 0.12): s.bar((x, G + 0.35, 1.75), (x, 1.75, 1.22), 0.05, 0.05, WOOD); s.box(x, 1.8, 0.16, 0.12, G, G + 0.38, rgb('#e0b35a'), 0.07, 0.07)       # brooms
    if l > 1:                                                                         # a clock in the middle of the roof
        s.box(1.65, 0.85, 1.1, 0.4, H + 0.1, H + 1.0, B); s.box(1.65, 0.85, 1.25, 0.5, H + 1.0, H + 1.12, S); s.gable(1.65, 0.85, 1.25, 0.5, H + 1.12, 0.4, Z, 'z')
        s.box(1.65, 1.07, 0.66, 0.05, H + 0.22, H + 0.88, S); s.box(1.65, 1.1, 0.54, 0.04, H + 0.28, H + 0.82, WHITE, glow=NIGHT); s.box(1.65, 1.13, 0.05, 0.02, H + 0.53, H + 0.76, BLACK); s.box(1.73, 1.13, 0.18, 0.02, H + 0.52, H + 0.57, BLACK)
    if l > 2:                                                                         # a round tower as at the bridge, and a broom as tall as a house on it
        x, z = 3.45, -0.1; s.post(x, z, 0.72, G, H + 1.4, B, None, 10); s.post(x, z, 0.84, H + 1.4, H + 1.56, S, None, 10); s.post(x, z, 0.76, 0.12, 0.45, BD, None, 10)
        for y in (2.3, H - 0.1): s.post(x, z, 0.76, y, y + 0.12, S, None, 10)
        for i in range(8): a = i * math.tau / 8 + 0.39; s.box(x + math.cos(a) * 0.68, z + math.sin(a) * 0.68, 0.2, 0.2, H + 1.56, H + 1.8, B)
        s.post(x, z, 0.62, H + 1.56, H + 2.9, rgb('#5f9f86'), 0.05, 10)
        s.bar((x, H + 2.8, z), (x, H + 4.3, z), 0.08, 0.08, WOOD); s.post(x, z, 0.13, H + 4.2, H + 4.34, ORANGE, 0.17, 8); s.post(x, z, 0.16, H + 4.34, H + 4.95, rgb('#e0b35a'), 0.36, 8)
        for y in (0.9, 3.0): s.window(x, z + 0.7, 0.36, y, y + 0.8, WHITE)
        s.pot(-0.3, 2.35, '#5f9a48', '#f4831f'); s.pot(0.55, 2.35, '#5f9a48', '#f4831f')
    return s

# ---- Bad Gastein: mountain rescue, a timber hut on a stone foot with a winch and a mast ----
def gastein(l):
    s = Plot(); s.floor('#c9c4b8'); ST, OR, SH = rgb('#a9a59c'), rgb('#f08a24'), rgb('#6f5548')
    def logs(x, z, w, d, y0, y1, c=rgb('#a06a3e')):
        n = round((y1 - y0) / 0.24); h = (y1 - y0) / n
        for i in range(n): s.box(x, z, w + (0.05 if i % 2 else 0), d + (0.05 if i % 2 else 0), y0 + i * h, y0 + i * h + h, c if i % 2 else shade(c, 0.86))
    s.box(DOOR, -2.4, 3.2, 0.2, G, 2.3, ST)
    for x in (DOOR - 1.5, DOOR + 1.5): s.box(x, -0.7, 0.2, 3.6, G, 1.0, ST); logs(x, -0.7, 0.18, 3.6, 1.0, 2.4)
    s.box(DOOR, 1.1, 3.3, 0.22, 2.2, 2.45, WOODD); s.gable(DOOR, -0.65, 3.7, 4.4, 2.45, 1.3, SH, 'z', tiles=True); s.box(DOOR, 1.12, 3.0, 0.08, 2.4, 3.45, rgb('#a06a3e'), 0.05)
    s.box(1.65, -0.8, 4.1, 3.5, G, 1.1, ST); logs(1.65, -0.8, 4.0, 3.4, 1.1, 3.4)
    for x in (0.2, 1.0, 2.6, 3.4): s.box(x, 0.98, 0.34, 0.08, 0.3 + (x % 0.5), 0.55 + (x % 0.5), shade(ST, 0.85))
    s.gable(1.65, -0.7, 4.8, 4.6, 3.4, 1.7, SH, 'z', tiles=True); s.box(1.65, 0.94, 3.9, 0.08, 3.35, 4.75, rgb('#b57a48'), 0.05)
    for q in (-1, 1): s.k.hull([[(1.65 + q * 2.42, 3.32, z), (1.65 + q * 2.42, 3.52, z), (1.65, 5.24, z), (1.65, 5.04, z)] for z in (1.56, 1.66)], rgb('#c98a4e'))
    s.box(1.65, 1.3, 4.0, 0.8, 2.12, 2.24, WOODD)                                       # the balcony with flowers
    for i in range(14): s.box(-0.25 + i * 0.292, 1.66, 0.09, 0.05, 2.24, 2.66, rgb('#c98a4e'))
    s.box(1.65, 1.66, 4.0, 0.1, 2.66, 2.74, WOODD)
    for i in range(9): s.k.ball(-0.1 + i * 0.44, 2.82, 1.7, 0.15, rgb(('#e2475c', '#ff8fae', '#ffffff')[i % 3]), 0.8)
    for x in (0.55, 2.75): s.window(x, 0.95, 0.6, 2.4, 3.05, WHITE); [s.box(x + q * 0.46, 0.98, 0.22, 0.06, 2.36, 3.1, OR) for q in (-1, 1)]; s.window(x, 0.97, 0.6, 1.25, 1.85, WHITE)
    s.box(1.65, 0.98, 0.8, 0.08, G, 1.75, WOODD); s.box(1.65, 1.03, 0.62, 0.05, G, 1.62, OR)
    s.box(1.65, 1.02, 0.76, 0.06, 3.5, 4.2, WHITE); s.box(1.65, 1.06, 0.54, 0.04, 3.77, 3.93, rgb('#2f6fd0')); s.box(1.65, 1.06, 0.16, 0.04, 3.58, 4.12, rgb('#2f6fd0'))
    for i in range(4): s.post(3.3 + (i % 2) * 0.32, 1.9 + (i // 2) * 0.1, 0.14, G + (i // 2) * 0.27, G + (i // 2) * 0.27 + 0.26, rgb('#c08a55'), None, 7)
    s.box(0.0, 1.95, 0.7, 0.8, G, G + 0.5, OR); s.gable(0.0, 1.95, 0.85, 0.95, G + 0.5, 0.35, SH, 'z', tiles=True); s.box(0.0, 2.37, 0.32, 0.03, G, G + 0.4, BLACK)      # the kennel
    for q in (-1, 1): s.bar((3.95, G, 0.4 + q * 0.12), (3.7, 1.9, 0.4 + q * 0.12), 0.06, 0.08, RED)       # skis
    if l > 1:                                                                         # a mast with a lamp and a wind sock, and the winch
        x, z = -0.35, -2.3; s.post(x, z, 0.07, G, 6.4, GREY, 0.04); s.k.ball(x, 6.45, z, 0.16, rgb('#ff5a3c')); s.k.v[-24:] = [(*q[:7], NIGHT, q[8]) for q in s.k.v[-24:]]
        for i in range(4): s.bar((x + 0.05 + i * 0.35, 6.0 - i * 0.07, z), (x + 0.4 + i * 0.35, 5.93 - i * 0.07, z), 0.34 - i * 0.05, 0.34 - i * 0.05, WHITE if i % 2 else OR)
        s.post(1.65, 2.35, 0.09, G, 1.0, GREY); s.box(1.65, 2.35, 0.75, 0.3, 0.8, 1.2, OR); s.box(1.4, 2.35, 0.08, 0.6, 0.7, 1.3, GREY); s.box(1.9, 2.35, 0.08, 0.6, 0.7, 1.3, GREY)
    if l > 2:                                                                         # a cable from the roof up a lattice mast, with a stretcher on it
        x, z = 3.6, -2.4
        for a in (-1, 1): s.k.hull([[(x + a * 0.4 - .05, G, z - .05), (x + a * 0.4 + .05, G, z - .05), (x + a * 0.4 + .05, G, z + .05), (x + a * 0.4 - .05, G, z + .05)], [(x + a * 0.05 - .05, 7.0, z - .05), (x + a * 0.05 + .05, 7.0, z - .05), (x + a * 0.05 + .05, 7.0, z + .05), (x + a * 0.05 - .05, 7.0, z + .05)]] + [[(x + a * p + u, y, z + v) for p, y, (u, v) in ((0.4, G, e), (0.4, G, f), (0.05, 7.0, f), (0.05, 7.0, e))] for e, f in (((-.05, -.05), (.05, -.05)), ((.05, -.05), (.05, .05)), ((.05, .05), (-.05, .05)), ((-.05, .05), (-.05, -.05)))], OR)
        for y, p in ((4.4, 0.18), (5.4, 0.13), (6.2, 0.09)): s.box(x, z, p * 2 + 0.1, 0.06, y, y + 0.08, OR)
        s.bar((x, 6.9, z), (DOOR, 3.8, 1.0), 0.04, 0.04, BLACK); m = [(a + b) / 2 for a, b in zip((x, 6.9, z), (DOOR, 3.8, 1.0))]; s.box(m[0], m[2], 0.05, 0.05, m[1] - 0.6, m[1], BLACK); s.box(m[0], m[2], 1.4, 0.45, m[1] - 0.8, m[1] - 0.6, OR); s.box(m[0], m[2], 1.1, 0.3, m[1] - 0.6, m[1] - 0.48, WHITE)
    return s

# ---- Rome: the restorers' workshop, ochre walls, a pergola of scaffolding, marble everywhere ----
def column_(s, x, z, h, r=0.2, col=rgb('#f3ecdf'), broken=False, y=G):
    s.box(x, z, r * 2.9, r * 2.9, y, y + 0.14, shade(col, 0.92)); s.post(x, z, r * 1.2, y + 0.14, y + 0.24, col, None, 10); s.post(x, z, r, y + 0.24, y + h - (0 if broken else 0.3), col, r * 0.86, 10)
    if not broken: s.post(x, z, r * 0.9, y + h - 0.3, y + h - 0.12, shade(col, 0.95), r * 1.5, 8); s.box(x, z, r * 3.0, r * 3.0, y + h - 0.12, y + h, col)
def figure(s, x, z, y, k=1.0, col=rgb('#f3ecdf')):
    """A marble statue in a toga"""
    s.box(x, z, 0.5 * k, 0.4 * k, y, y + 0.7 * k, shade(col, 0.95), 0.36 * k, 0.28 * k); s.box(x, z, 0.36 * k, 0.28 * k, y + 0.7 * k, y + 1.15 * k, col, 0.5 * k, 0.28 * k); s.k.ball(x, y + 1.34 * k, z, 0.17 * k, col, 1.15)
    s.k.beam((x + 0.22 * k, y + 1.05 * k, z), (x + 0.5 * k, y + 1.35 * k, z + 0.1 * k), 0.12 * k, 0.12 * k, col); s.k.beam((x - 0.24 * k, y + 1.08 * k, z), (x + 0.1 * k, y + 0.75 * k, z + 0.2 * k), 0.13 * k, 0.13 * k, shade(col, 0.9))
def rome(l):
    s = Plot(); s.floor('#e6d2aa'); W, W2, TE, M = rgb('#eab26a'), rgb('#d9925a'), rgb('#cd6a44'), rgb('#f3ecdf'); H = 2.9 if l == 1 else 4.1
    s.box(DOOR, -2.5, 3.2, 0.2, G, 2.3, W2)                                           # the shed
    for x in (DOOR - 1.5, DOOR + 1.5): s.box(x, -0.8, 0.2, 3.6, G, 2.3, W2); s.box(x, 1.0, 0.36, 0.36, G, 2.3, M)
    s.box(DOOR, 1.0, 3.3, 0.3, 2.1, 2.4, M); s.box(DOOR, -0.8, 3.6, 4.1, 2.4, 2.5, shade(TE, 0.8)); s.box(DOOR, -0.8, 3.6, 4.1, 2.5, 3.2, TE, 3.4, 0.5)
    s.box(1.65, -0.9, 4.2, 3.6, G, H, W); s.box(1.65, -0.9, 4.3, 3.7, G, 0.45, M); s.box(1.65, -0.9, 4.4, 3.8, H - 0.15, H, M)
    s.box(1.65, -0.9, 4.8, 4.2, H, H + 0.1, shade(TE, 0.8)); s.box(1.65, -0.9, 4.8, 4.2, H + 0.1, H + 0.95, TE, 2.0, 0.3)
    for i in range(9): s.box(-0.5 + i * 0.54, 1.1, 0.1, 0.2, H + 0.02, H + 0.2, rgb('#e29a63'))
    s.arch(1.65, 0.9, 1.7, G, 2.2, M, 0.08, (0.34, 0.75)); s.arch(1.65, 0.96, 1.35, G, 2.0, rgb('#5a4034'), 0.05, (0.34, 0.75)); s.box(1.65, 1.02, 0.5, 0.05, 0.9, 1.5, rgb('#ffce7a'), glow=NIGHT)
    for x in (0.15, 3.15): s.window(x, 0.92, 0.6, 0.85, 1.75, M); [s.box(x + q * 0.46, 0.97, 0.24, 0.06, 0.8, 1.8, rgb('#3f7f5a')) for q in (-1, 1)]
    if l > 1:
        for x in (0.15, 1.65, 3.15): s.window(x, 0.92, 0.6, 2.6, 3.5, M); [s.box(x + q * 0.46, 0.97, 0.24, 0.06, 2.55, 3.55, rgb('#3f7f5a')) for q in (-1, 1)]
    if l == 1: column_(s, -0.35, 1.75, 1.2, 0.2, broken=True); s.box(0.45, 1.8, 0.55, 0.5, G, G + 0.4, M); s.box(0.5, 1.8, 0.4, 0.4, G + 0.4, G + 0.7, shade(M, 0.93))
    s.box(3.3, 1.9, 0.8, 0.6, G, G + 0.5, shade(M, 0.9)); figure(s, 3.3, 1.9, G + 0.5, 0.95)
    if l > 1:                                                                         # a column in its scaffolding
        x, z = -0.05, 2.0; P = rgb('#c9a24a'); column_(s, x, z, 2.9, 0.22)
        for a in (-0.55, 0.55):
            for b in (-0.5, 0.5): s.post(x + a, z + b, 0.035, G, 3.2, P)
        for y in (1.0, 2.0, 3.0):
            for b in (-0.5, 0.5): s.bar((x - 0.65, y, z + b), (x + 0.65, y, z + b), 0.05, 0.05, P)
            if y > 1: s.box(x - 0.38, z, 0.3, 1.1, y + 0.02, y + 0.08, WOOD); s.box(x + 0.38, z, 0.3, 1.1, y + 0.02, y + 0.08, WOOD)
    if l > 2:                                                                         # a loggia of columns on the roof of the shed, and a crane with a block
        s.box(DOOR, -0.8, 3.4, 3.9, 2.4, 3.3, M); s.box(DOOR, -0.8, 3.0, 3.4, 3.3, 3.34, rgb('#e6d2aa'))
        for x in (-1.35, -0.45, 0.45, 1.35): column_(s, DOOR + x, 0.85, 1.5, 0.12, y=3.3)
        for x in (-1.35, 1.35): column_(s, DOOR + x, -2.4, 1.5, 0.12, y=3.3)
        s.box(DOOR, 0.85, 3.3, 0.4, 4.8, 5.0, M); s.box(DOOR, 0.85, 3.5, 0.5, 5.0, 5.6, M, 0.1, 0.5); s.box(DOOR + 1.35, -0.8, 0.3, 3.5, 4.8, 5.0, M); s.box(DOOR - 1.35, -0.8, 0.3, 3.5, 4.8, 5.0, M); figure(s, DOOR, -0.8, 3.34, 1.0)
        x, z = 3.5, -2.3; s.box(x, z, 0.16, 0.16, G, 6.2, WOODD); s.bar((x, 6.1, z), (x - 2.4, 6.6, z), 0.12, 0.14, WOODD); s.bar((x, 5.0, z), (x - 1.0, 6.25, z), 0.08, 0.1, WOODD); s.box(x - 2.3, z, 0.03, 0.03, 5.7, 6.55, BLACK); s.box(x - 2.3, z, 0.6, 0.5, 5.3, 5.7, M)
    return s

# ---- vehicles ----
def wheel(s, x, z, r, w=0.2, hub=GREY):
    s.k.hull([[(x + q * w / 2, r + math.cos(t) * r, z + math.sin(t) * r) for t in np.arange(0, 6.2, math.tau / 10)] for q in (-1, 1)] + [[(x + q * w / 2, r + math.cos(t) * r, z + math.sin(t) * r) for q, t in ((-1, a), (1, a), (1, a + math.tau / 10), (-1, a + math.tau / 10))] for a in np.arange(0, 6.2, math.tau / 10)], BLACK)
    for q in (-1, 1): s.box(x + q * (w / 2 + 0.01), z, 0.03, r * 0.8, r * 0.6, r * 1.4, hub)
def beacon(s, x, y, z, col): s.box(x, z, 0.18, 0.18, y, y + 0.05, BLACK); s.box(x, z, 0.14, 0.14, y + 0.05, y + 0.2, col, glow=1.0)
def fire_engine():                       # small and round-shouldered, as they fit through the lanes of Kyoto
    s = Plot(); g = GOLD
    for z in (-0.85, 0.9):
        for x in (-0.55, 0.55): wheel(s, x, z, 0.3)
    s.box(0, 0, 1.2, 2.9, 0.3, 0.75, RED); s.box(0, 0, 1.24, 2.94, 0.52, 0.58, WHITE); s.box(0, 0.75, 1.16, 1.15, 0.75, 1.5, RED, 1.05, 0.95); s.box(0, 0.75, 1.1, 1.0, 1.5, 1.58, WHITE)
    s.box(0, 1.29, 0.95, 0.08, 0.95, 1.4, GLASS, 0.9); [s.box(q * 0.57, 0.8, 0.05, 0.7, 0.98, 1.4, GLASS) for q in (-1, 1)]
    s.box(0, -0.62, 1.1, 1.5, 0.75, 1.15, shade(RED, 0.9)); [s.box(q * 0.57, -0.62, 0.05, 1.3, 0.8, 1.08, GREY) for q in (-1, 1)]
    for q in (-0.2, 0.2): s.bar((q, 1.62, 1.05), (q, 1.42, -1.55), 0.06, 0.06, rgb('#c9a56a'))                       # a bamboo ladder
    for i in range(7): t = i / 6.5; s.box(0, 0.95 - t * 2.5, 0.42, 0.05, 1.6 - t * 0.19, 1.65 - t * 0.19, rgb('#c9a56a'))
    s.post(0.36, -1.0, 0.2, 1.15, 1.3, rgb('#e8e2d0'), None, 8); s.post(-0.36, -1.0, 0.13, 1.15, 1.4, g, 0.05, 8); beacon(s, 0.0, 1.58, 1.0, rgb('#ff3b30'))
    [s.box(q * 0.4, 1.46, 0.2, 0.05, 0.6, 0.76, rgb('#fff3c0'), glow=NIGHT) for q in (-1, 1)]; s.box(0, 1.47, 0.36, 0.05, 0.58, 0.8, g); s.box(0, 1.5, 1.2, 0.08, 0.3, 0.42, GREY)
    return s
def ambulance():                         # an old van in the colour of the sand
    s = Plot(); C, D = rgb('#ecd29a'), rgb('#c9a464')
    for z in (-0.85, 0.85):
        for x in (-0.58, 0.58): wheel(s, x, z, 0.33)
    s.box(0, 0, 1.25, 2.9, 0.34, 0.95, C); s.box(0, -0.25, 1.2, 2.3, 0.95, 1.8, C, 1.08, 2.15); s.box(0, 1.15, 1.15, 0.6, 0.95, 1.08, C); s.box(0, 0, 1.28, 2.93, 0.62, 0.72, rgb('#2f9c94'))
    s.box(0, 0.88, 1.0, 0.08, 1.1, 1.62, GLASS, 0.95); [s.box(q * 0.59, 0.55, 0.05, 0.5, 1.1, 1.6, GLASS) for q in (-1, 1)]
    for q in (-1, 1): s.box(q * 0.6, -0.5, 0.05, 0.75, 0.98, 1.72, WHITE); s.box(q * 0.63, -0.5, 0.03, 0.5, 1.28, 1.42, GREEN); s.box(q * 0.63, -0.5, 0.03, 0.15, 1.1, 1.6, GREEN)
    s.box(0, -0.4, 0.9, 1.5, 1.8, 1.86, D); [s.post(q, -0.75, 0.15, 1.86, 2.2, rgb('#4aa3c9'), None, 8) for q in (-0.28, 0.08)]; s.box(0.0, -0.1, 0.8, 0.4, 1.86, 2.06, WHITE); beacon(s, 0, 1.8, 0.6, rgb('#3fa0ff'))
    [s.post(q * 0.4, 1.4, 0.13, 0.6, 0.86, rgb('#fff3c0'), None, 8) for q in (-1, 1)]; s.box(0, 1.47, 1.25, 0.1, 0.34, 0.46, GREY); s.box(0, -1.5, 0.5, 0.14, 0.6, 1.1, BLACK)
    return s
def sweeper():                           # orange, two round brushes in front and a tank behind
    s = Plot(); O = ORANGE
    for z in (-0.8, 0.75):
        for x in (-0.55, 0.55): wheel(s, x, z, 0.28)
    s.box(0, -0.05, 1.12, 2.5, 0.32, 0.62, rgb('#4a4d55')); s.box(0, -0.62, 1.2, 1.45, 0.62, 1.5, O, 1.1, 1.3); s.box(0, -0.62, 1.22, 1.47, 0.84, 0.96, WHITE, 1.2, 1.45); s.box(0, -0.62, 0.9, 1.1, 1.5, 1.58, shade(O, 0.8))
    s.box(0, 0.68, 1.12, 1.0, 0.5, 0.9, O); s.box(0, 0.66, 1.08, 0.94, 0.9, 1.62, O, 0.94, 0.74); s.box(0, 0.64, 1.0, 0.8, 1.62, 1.7, WHITE)
    s.box(0, 1.1, 0.88, 0.1, 0.96, 1.54, GLASS, 0.8); [s.box(q * 0.52, 0.68, 0.06, 0.6, 0.98, 1.52, GLASS) for q in (-1, 1)]
    for q in (-1, 1): s.post(q * 0.42, 1.18, 0.09, 0.66, 0.82, rgb('#fff3c0'), None, 8); s.bar((q * 0.3, 0.5, 1.1), (q * 0.42, 0.34, 1.5), 0.07, 0.07, GREY); s.post(q * 0.42, 1.52, 0.4, 0.02, 0.16, rgb('#e0b35a'), 0.26, 9); s.post(q * 0.42, 1.52, 0.2, 0.16, 0.26, BLACK, None, 8)
    s.bar((0.5, 1.4, -1.38), (0.5, 0.3, -1.38), 0.14, 0.14, BLACK); s.bar((-0.3, 0.7, -1.4), (-0.3, 2.0, -1.4), 0.05, 0.05, WOOD); s.box(-0.3, -1.4, 0.3, 0.12, 1.95, 2.25, rgb('#e0b35a'), 0.4); beacon(s, 0, 1.7, 0.62, rgb('#ffa02c'))
    return s
def offroader(snow=False):
    s = Plot(); O = rgb('#f08a24')
    if snow:                             # on tracks and skis
        for x in (-0.5, 0.5): s.box(x, -0.45, 0.34, 1.9, 0.0, 0.42, BLACK, 0.34, 1.5); s.k.hull([[(x - .13, y, z) for y, z in ((.02, .7), (.08, .7), (.08, 1.5), (.3, 1.85), (.24, 1.88), (.02, 1.5))], [(x + .13, y, z) for y, z in ((.02, .7), (.08, .7), (.08, 1.5), (.3, 1.85), (.24, 1.88), (.02, 1.5))]], RED); s.box(x, 1.1, 0.08, 0.08, 0.08, 0.5, GREY)
        s.box(0, 0.1, 0.9, 2.5, 0.36, 0.72, O, 0.8, 2.3); s.box(0, 1.0, 0.8, 0.7, 0.72, 1.0, O, 0.6, 0.3); s.box(0, 0.82, 0.62, 0.06, 1.0, 1.4, GLASS, 0.5); s.box(0, -0.25, 0.46, 1.2, 0.72, 0.95, BLACK); s.bar((-0.4, 1.12, 0.62), (0.4, 1.12, 0.62), 0.05, 0.05, BLACK)
        s.box(0, -1.35, 0.8, 0.7, 0.4, 0.8, RED); s.box(0, -1.35, 0.6, 0.12, 0.8, 0.83, WHITE); s.box(0, -1.35, 0.12, 0.55, 0.8, 0.83, WHITE); s.box(0, 1.36, 0.36, 0.05, 0.62, 0.8, rgb('#fff3c0'), glow=NIGHT)
        for z, c in ((0.2, O), (-0.55, RED)): person(s, 0, z, c, rgb('#33507f'), WHITE, 'helmet', sit=0.88)
        return s
    for z in (-0.85, 0.9):
        for x in (-0.6, 0.6): wheel(s, x, z, 0.36, 0.24)
    s.box(0, 0, 1.2, 2.8, 0.42, 0.95, O); s.box(0, -0.35, 1.16, 1.9, 0.95, 1.65, O, 1.0, 1.75); s.box(0, -0.35, 1.1, 1.85, 1.65, 1.72, WHITE); s.box(0, 0, 1.23, 2.83, 0.6, 0.68, rgb('#2f6fd0'))
    s.box(0, 0.58, 0.95, 0.08, 1.05, 1.52, GLASS, 0.88)
    for q in (-1, 1): s.box(q * 0.56, 0.1, 0.05, 0.55, 1.05, 1.5, GLASS); s.box(q * 0.56, -0.75, 0.05, 0.6, 1.05, 1.5, GLASS)
    s.box(0, -0.35, 0.9, 1.6, 1.8, 1.85, BLACK); s.box(-0.15, -0.35, 0.42, 1.7, 1.85, 1.98, rgb('#d9b98a')); [s.bar((0.28 + i * 0.1, 1.9, -1.1), (0.28 + i * 0.1, 1.9, 0.7), 0.06, 0.05, RED) for i in range(2)]
    beacon(s, 0, 1.72, 0.42, rgb('#3fa0ff')); wheel(s, 0, 0, 0.001, 0.001); s.box(0, -1.5, 0.66, 0.2, 0.62, 1.28, BLACK)
    [s.box(q * 0.42, 1.42, 0.2, 0.05, 0.66, 0.84, rgb('#fff3c0'), glow=NIGHT) for q in (-1, 1)]; s.box(0, 1.5, 0.5, 0.2, 0.45, 0.68, GREY); s.box(0, 1.46, 1.25, 0.1, 0.4, 0.5, BLACK)
    return s
def ape():                               # a three-wheeler with a statue on its bed
    s = Plot(); C = rgb('#7fc2b0'); wheel(s, 0, 0.95, 0.26, 0.16); [wheel(s, q * 0.5, -0.7, 0.28, 0.18) for q in (-1, 1)]
    s.box(0, 0.75, 1.0, 1.1, 0.34, 0.85, C, 0.98, 0.95); s.box(0, 0.72, 0.98, 0.9, 0.85, 1.5, C, 0.84, 0.7); s.box(0, 0.72, 0.88, 0.74, 1.5, 1.56, WHITE); s.box(0, 1.14, 0.72, 0.08, 0.95, 1.4, GLASS, 0.64); [s.box(q * 0.47, 0.72, 0.05, 0.5, 0.95, 1.38, GLASS) for q in (-1, 1)]
    s.post(0, 1.3, 0.12, 0.62, 0.8, rgb('#fff3c0'), None, 8); s.box(0, -0.6, 1.15, 1.6, 0.42, 0.55, WOOD)
    for q in (-1, 1): s.box(q * 0.55, -0.6, 0.06, 1.6, 0.55, 0.82, C)
    s.box(0, -1.38, 1.15, 0.06, 0.55, 0.82, C); s.box(0, 0.17, 1.15, 0.06, 0.55, 0.95, C); s.box(0, -0.65, 0.7, 0.6, 0.55, 0.68, rgb('#d9b98a')); figure(s, 0, -0.65, 0.68, 0.85)
    for q in (-1, 1): s.bar((q * 0.52, 0.82, -1.3), (0.0, 1.5, -0.68), 0.03, 0.03, rgb('#d8452f'))
    return s
def bicycles(part=None):                 # two officers side by side, half a length apart; part 0 or 1: only their legs
    s = Plot(); BL = rgb('#26407a')
    for x, z0 in ((-0.42, 0.45), (0.42, -0.45)):
        if part is None:
            for z in (-0.52, 0.52):
                s.k.hull([[(x + q * 0.025, 0.34 + math.cos(t) * r, z0 + z + math.sin(t) * r) for t in np.arange(0, 6.2, math.tau / 12)] for q, r in ((-1, 0.34), (1, 0.34))], BLACK); [s.box(x + q * 0.03, z0 + z, 0.012, 0.42, 0.13, 0.55, rgb('#dfe4ea')) for q in (-1, 1)]
            for a, b in (((0.32, -0.05), (0.85, -0.2)), ((0.85, -0.2), (0.82, 0.36)), ((0.32, -0.05), (0.7, 0.4)), ((0.34, -0.52), (0.32, -0.05)), ((0.34, -0.52), (0.85, -0.2)), ((0.34, 0.52), (0.95, 0.38))): s.bar((x, a[0], z0 + a[1]), (x, b[0], z0 + b[1]), 0.05, 0.06, rgb('#2f6fd0'))
            s.box(x, z0 - 0.24, 0.16, 0.3, 0.86, 0.94, BLACK); s.box(x, z0 + 0.4, 0.46, 0.05, 0.96, 1.0, BLACK); s.box(x, z0 - 0.62, 0.3, 0.34, 0.7, 0.92, WHITE); s.lamp(x, 0.86, z0 + 0.52, 0.07, rgb('#fff3c0'))
            s.box(x, z0 - 0.16, 0.34, 0.24, 0.92, 1.12, BL); s.box(x, z0 - 0.12, 0.42, 0.28, 1.08, 1.52, BL, 0.4, 0.26); s.box(x, z0 - 0.22, 0.56, 0.3, 0.98, 1.5, shade(BL, 0.8), 0.36, 0.2)      # tunic and cape
            for q in (-1, 1): s.bar((x + q * 0.2, 1.42, z0 - 0.02), (x + q * 0.2, 1.04, z0 + 0.38), 0.1, 0.1, BL)
            s.k.ball(x, 1.68, z0 - 0.08, 0.17, SKIN); s.post(x, z0 - 0.08, 0.18, 1.76, 1.94, BL, 0.17, 8); s.post(x, z0 - 0.08, 0.185, 1.78, 1.82, GOLD, None, 8); s.box(x, z0 + 0.12, 0.24, 0.16, 1.75, 1.78, BLACK)
        else:
            for q in (-1, 1): up = q * (1 if part else -1) * 0.15; s.k.hull([[(x + q * 0.1 - .055, 0.95, z0 - .2), (x + q * 0.1 + .055, 0.95, z0 - .2), (x + q * 0.1 + .055, 0.95, z0 - .05), (x + q * 0.1 - .055, 0.95, z0 - .05)], [(x + q * 0.1 - .05, 0.68 + up * .5, z0 + .14), (x + q * 0.1 + .05, 0.68 + up * .5, z0 + .14), (x + q * 0.1 + .05, 0.6 + up * .5, z0 + .26), (x + q * 0.1 - .05, 0.6 + up * .5, z0 + .26)]], BLACK); s.box(x + q * 0.1, z0 + 0.12, 0.09, 0.12, 0.34 + up, 0.7 + up * .5, BLACK); s.box(x + q * 0.1, z0 + 0.16, 0.1, 0.24, 0.27 + up, 0.35 + up, DARK)
    return s

# ---- crews ----
def person(s, x, z, shirt, pants, hatc, hat, sit=None):
    y = 0.0 if sit is None else sit - 0.72
    if sit is None: [s.box(x + q * 0.1, z, 0.15, 0.18, 0.0, 0.74, pants) for q in (-1, 1)]
    else: [s.k.beam((x + q * 0.16, sit, z), (x + q * 0.24, sit - 0.12, z + 0.42), 0.14, 0.15, pants) for q in (-1, 1)]
    s.box(x, z, 0.42, 0.26, y + 0.7, y + 1.26, shirt, 0.44); [s.k.beam((x + q * 0.25, y + 1.2, z), (x + q * 0.28, y + 0.86, z + 0.2), 0.11, 0.12, shirt) for q in (-1, 1)]; [s.k.ball(x + q * 0.28, y + 0.84, z + 0.24, 0.07, SKIN) for q in (-1, 1)]
    s.k.ball(x, y + 1.46, z, 0.19, SKIN, 1.05); h = y + 1.52
    if hat == 'helmet': s.dome(x, z, 0.22, h, hatc); s.box(x, z + 0.02, 0.4, 0.5, h - 0.02, h + 0.03, hatc)
    elif hat == 'kepi': s.post(x, z, 0.19, h, h + 0.2, hatc, 0.18, 8); s.box(x, z + 0.2, 0.26, 0.16, h, h + 0.03, BLACK); s.post(x, z, 0.195, h + 0.02, h + 0.06, GOLD, None, 8)
    elif hat == 'cap': s.post(x, z, 0.19, h, h + 0.12, hatc, 0.15, 8); s.box(x, z + 0.2, 0.24, 0.2, h, h + 0.03, hatc)
    elif hat == 'paper': s.box(x, z, 0.36, 0.34, h - 0.02, h + 0.2, hatc, 0.05, 0.34)
    elif hat == 'band': s.post(x, z, 0.2, h - 0.04, h + 0.03, hatc, None, 8); s.dome(x, z, 0.18, h + 0.02, BLACK)
def crew(city):
    s = Plot(); a, b = -0.55, 0.55
    if city == 'kyoto':                  # happi coats, a hose and a bucket
        IN = rgb('#2b3a6a')
        for x in (a, b): person(s, x, 0, IN, rgb('#f0ece0'), WHITE, 'band'); s.box(x, 0, 0.5, 0.34, 0.55, 0.95, IN, 0.44, 0.28); s.box(x, 0.16, 0.12, 0.04, 0.56, 1.24, RED); s.box(x, -0.16, 0.28, 0.03, 0.85, 1.15, WHITE)
        s.k.beam((a + 0.1, 0.88, 0.25), (a + 0.05, 1.0, 0.75), 0.08, 0.08, GOLD); s.post(b + 0.28, 0.3, 0.13, 0.42, 0.7, WOOD, 0.16, 8)
    elif city == 'shanghai':             # firefighters with yellow helmets and a jack for the lift
        for x in (a, b): person(s, x, 0, rgb('#2f3a52'), rgb('#2f3a52'), GOLD, 'helmet'); s.box(x, 0, 0.48, 0.3, 0.74, 0.8, rgb('#e6f04a')); s.box(x, 0, 0.48, 0.3, 1.05, 1.11, rgb('#e6f04a'))
        s.box(b + 0.3, 0.34, 0.3, 0.2, 0.46, 0.76, RED); s.k.beam((a + 0.1, 0.88, 0.25), (a + 0.05, 1.0, 0.75), 0.07, 0.07, GREY)
    elif city == 'paris':
        for x in (a, b): person(s, x, 0, rgb('#26407a'), rgb('#26407a'), rgb('#26407a'), 'kepi'); s.box(x, -0.06, 0.6, 0.32, 0.72, 1.3, rgb('#1d3160'), 0.4, 0.24); s.box(x, 0.15, 0.05, 0.03, 0.8, 1.2, GOLD)
        s.box(b + 0.3, 0.32, 0.26, 0.1, 0.62, 0.84, rgb('#a8643a')); s.k.beam((a + 0.28, 0.84, 0.24), (a + 0.3, 1.0, 0.6), 0.06, 0.06, WHITE)
    elif city == 'cairo':
        for x in (a, b): person(s, x, 0, WHITE, rgb('#2f9c94'), rgb('#2f9c94'), 'cap'); s.box(x, 0.0, 0.46, 0.3, 0.5, 0.95, WHITE); s.box(x + 0.1, 0.16, 0.14, 0.03, 1.02, 1.08, GREEN); s.box(x + 0.1, 0.16, 0.05, 0.03, 0.98, 1.12, GREEN)
        s.box(a + 0.28, 0.34, 0.34, 0.16, 0.5, 0.78, WHITE); s.box(a + 0.28, 0.43, 0.2, 0.02, 0.61, 0.67, GREEN); s.post(b + 0.28, 0.32, 0.06, 0.8, 1.08, rgb('#4aa3c9'), 0.03, 7)
    elif city == 'berlin':               # orange from head to foot, with brooms
        for x in (a, b):
            person(s, x, 0, ORANGE, ORANGE, ORANGE, 'cap'); s.box(x, 0, 0.45, 0.29, 0.92, 0.98, WHITE); [s.box(x + q * 0.1, 0, 0.17, 0.2, 0.26, 0.32, WHITE) for q in (-1, 1)]
            s.k.beam((x + 0.28, 1.35, 0.14), (x + 0.3, 0.26, 0.52), 0.05, 0.05, WOOD); s.box(x + 0.3, 0.56, 0.36, 0.14, 0.0, 0.28, rgb('#e0b35a'), 0.22, 0.09)
    elif city == 'gastein':              # and their dog
        for x, c in ((a, rgb('#f08a24')), (b, RED)): person(s, x, 0, c, rgb('#33507f'), WHITE, 'helmet'); s.box(x, -0.22, 0.36, 0.2, 0.75, 1.25, rgb('#2f6fd0')); s.k.beam((x - 0.2, 1.22, 0.14), (x + 0.18, 0.78, 0.16), 0.06, 0.05, GOLD)
        W, BR = rgb('#fbf6ea'), rgb('#a8643a'); s.box(0, 0.45, 0.28, 0.66, 0.28, 0.58, W); s.box(0, 0.35, 0.3, 0.32, 0.36, 0.6, BR); [s.box(p, q, 0.09, 0.1, 0, 0.3, W) for p in (-0.09, 0.09) for q in (0.2, 0.7)]; s.box(0, 0.88, 0.24, 0.26, 0.5, 0.78, BR); s.box(0, 1.03, 0.14, 0.18, 0.5, 0.64, W); s.box(0, 1.13, 0.06, 0.04, 0.58, 0.64, BLACK); [s.box(p, 0.84, 0.05, 0.14, 0.52, 0.76, shade(BR, 0.7)) for p in (-0.14, 0.14)]; s.post(0, 0.8, 0.09, 0.34, 0.5, RED); s.k.beam((0, 0.55, 0.14), (0, 0.75, -0.08), 0.07, 0.07, W)
    else:                                # paper hats, brush and hammer
        for x in (a, b): person(s, x, 0, rgb('#6f8fb5'), rgb('#6f8fb5'), WHITE, 'paper'); s.box(x, 0.0, 0.44, 0.28, 1.0, 1.27, rgb('#f2e2c0')); s.box(x, 0.14, 0.3, 0.03, 0.72, 1.1, rgb('#6f8fb5'))
        s.k.beam((a + 0.28, 0.84, 0.24), (a + 0.32, 1.15, 0.5), 0.05, 0.05, WOOD); s.box(a + 0.32, 0.52, 0.14, 0.1, 1.1, 1.24, GREY); s.k.beam((b + 0.28, 0.84, 0.24), (b + 0.28, 1.05, 0.55), 0.04, 0.04, WOOD); s.box(b + 0.28, 0.6, 0.12, 0.06, 1.02, 1.12, rgb('#e8c98a')); s.post(0, 0.3, 0.14, 0.0, 0.26, rgb('#d8452f'), 0.17, 8)
    return s

PLOT = {'rome': 3, 'paris': 1, 'cairo': 2, 'kyoto': 2, 'gastein': 0, 'berlin': 2, 'shanghai': 1}     # those that face the camera, near a sight that opens early
STATION = {'rome': (rome, '#e6d2aa'), 'paris': (paris, '#d8d0be'), 'cairo': (cairo, '#ead2a4'), 'kyoto': (kyoto, '#d9d6cc'), 'gastein': (gastein, '#c9c4b8'), 'berlin': (berlin, '#cdc6b8'), 'shanghai': (shanghai, '#a9adb5')}
CAR = {'rome': ape, 'paris': bicycles, 'cairo': ambulance, 'kyoto': fire_engine, 'gastein': offroader, 'berlin': sweeper, 'shanghai': fire_engine}
if __name__ == '__main__':
    for c in sys.argv[1:] or list(STATION):
        to = f'tools/raw/{c}/'; os.makedirs(to, exist_ok=True); make, col = STATION[c]; made = {'service_0': site(c, col), 'service_car': CAR[c](), 'service_crew': crew(c)}
        for l in (1, 2, 3): made[f'service_{l}'] = make(l)
        if c == 'gastein': made['service_car_snow'] = offroader(True)
        if c == 'paris': made['service_legs0'] = bicycles(0); made['service_legs1'] = bicycles(1)
        for n, s in made.items(): s.k.save(to + n + '.bin')
        name = f'data/{c}.json'; data = json.load(open(name, encoding='utf-8')); data['service'] = {k: data['plots'][PLOT[c]][k] for k in ('x', 'z', 'ry')}
        open(name, 'w', encoding='utf-8', newline='').write(json.dumps(data, ensure_ascii=False, separators=(',', ':')))
        print(c, {n: len(s.k.v) // 3 for n, s in made.items()})
