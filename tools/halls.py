"""The town hall of each city (scripts/game/town_hall.gd) and the house of its specialist (scripts/game/specialist.gd): one look for every
level, each in the style of its city, on the two old plots that neither the city service nor the hotel has.
     Rome      a palazzo with a bell tower      the archaeologists' dig, which becomes a little museum
     Paris     an hotel de ville under zinc     the auction house of an art dealer
     Cairo     striped stone and a clock tower  a caravanserai around its gate
     Kyoto     a hall under tiled eaves         a workshop with a kiln
     Gastein   a mountain house, onion tower    a prospector's hut at the mouth of a mine
     Berlin    the red one of brick             a hall for a flea market
     Shanghai  a customs house of stone         a trading house among containers
   python tools/halls.py [city ...]     writes tools/raw/<city>/hall_1..5.bin, lab_0..5.bin (0 = the building site) and data/halls.json (where they stand)
   Then `build_models.gd -- halls`, and tools/hotels.gd, which takes the old houses off the plots. tools/make_city.sh does all of it.
   In the frame of the plot: x across, z to the street, as in tools/stations.py. A new city: a line in PLOT, HALL and LAB."""
import json, math, os, sys
import numpy as np
from queues import rgb, shade
from stations import Plot, site, jroof, lantern, lit, column_, figure, G, NIGHT, GLASS, WHITE, DARK, GOLD, GREY, WOOD, WOODD, BLACK
from hotels import FACES, W, D, BACK, FRONT, F0, F, pane, rows, rail, door, awning, flag, hip, parasol

PLOT = {'rome': (0, 1), 'paris': (2, 3), 'cairo': (1, 0), 'kyoto': (0, 3), 'gastein': (1, 2), 'berlin': (0, 3), 'shanghai': (0, 3)}      # which of the "plots": the town hall, the specialist
GLOW = rgb('#ffe2a8')

# ---- what several of them have ----
def clock(s, x, z, y, r, rim=GOLD, sides=((0, 1), (1, 0), (-1, 0), (0, -1)), off=0.0):
    """A clock on each side of a tower; off = from its middle to its wall"""
    for nx, nz in sides:
        def disc(q, a, b, col, g=0.0):
            ring = lambda e: [(x + nx * (off + e) + (math.cos(t) * q if nz else 0), y + math.sin(t) * q, z + nz * (off + e) + (math.cos(t) * q if nx else 0)) for t in np.arange(12) * math.tau / 12]
            A, B = ring(a), ring(b); s.k.hull([B, A] + [[A[i], A[(i + 1) % 12], B[(i + 1) % 12], B[i]] for i in range(12)], col, g)
        disc(r * 1.2, 0, 0.05, rim); disc(r, 0.05, 0.08, rgb('#fff6dc'), NIGHT)
        for w, h, dx, dy in ((r * 0.14, r * 0.8, 0, r * 0.36), (r * 0.55, r * 0.14, r * 0.24, 0)):
            a = (w, 0.03) if nz else (0.03, w); s.box(x + nx * (off + 0.1) + (dx if nz else 0), z + nz * (off + 0.1) - (dx if nx else 0), *a, y + dy - h / 2, y + dy + h / 2, DARK)
def steps(s, col, w=2.0):
    for i in range(3): s.box(0, FRONT + 0.2 + i * 0.22, w + i * 0.24, 0.4 + i * 0.02, G, G + 0.24 - i * 0.08, shade(col, 1 - i * 0.04))
def carpet(s): s.box(0, FRONT + 1.25, 0.8, 0.9, G, G + 0.05, rgb('#b8323c'))
def tree(s, x, z, h=1.0, leaf='#5f9a48'): s.post(x, z, 0.07, G, G + 0.6 * h, WOODD, 0.05, 5); s.k.ball(x, G + 1.0 * h, z, 0.42 * h, rgb(leaf), 1.15)
def crate(s, x, z, k=0.5, y=G, c=WOOD): s.box(x, z, k, k, y, y + k * 0.85, c); s.box(x, z, k + 0.04, k * 0.16, y + 0.02, y + k * 0.87, shade(c, 0.75)); s.box(x, z, k * 0.16, k + 0.04, y + 0.02, y + k * 0.87, shade(c, 0.75))
def easel(s, x, z, c, y=G, k=1.0):
    for q in (-0.2, 0.2): s.bar((x + q * k, y, z + 0.1), (x + q * 0.3 * k, y + 1.1 * k, z - 0.06), 0.04, 0.04, WOODD)
    s.box(x, z + 0.06, 0.62 * k, 0.05, y + 0.36 * k, y + 0.98 * k, GOLD); s.box(x, z + 0.09, 0.48 * k, 0.03, y + 0.43 * k, y + 0.91 * k, rgb(c)); s.box(x + 0.08 * k, z + 0.11, 0.2 * k, 0.02, y + 0.5 * k, y + 0.7 * k, shade(rgb(c), 0.6))
def tent(s, x, z, w, d, h, c, c2=WHITE):
    y = G + h * 0.42
    for i in range(6): a, b = x - w / 2 + i * w / 6, x - w / 2 + (i + 1) * w / 6; k = c if i % 2 else c2; s.k.hull([[(a, y, z + d / 2), (b, y, z + d / 2), (b, G + h, z), (a, G + h, z)], [(a, y, z - d / 2), (b, y, z - d / 2), (b, G + h, z), (a, G + h, z)], [(a, y - 0.03, z + d / 2), (b, y - 0.03, z + d / 2), (b, y - 0.03, z - d / 2), (a, y - 0.03, z - d / 2)]], k)
    for a in (-1, 1):
        for b in (-1, 1): s.post(x + a * (w / 2 - 0.05), z + b * (d / 2 - 0.05), 0.04, G, y, WOODD, None, 5)

FL = (1, 2, 2, 3, 3)            # how many floors above the ground floor, by level
def windows(s, l, W_, ST, frame, low, up):
    """The walls of a town hall with all their windows -> where they end"""
    n = FL[l - 1]; top = G + F0 + n * F
    s.box(0, BACK, W, D, G, top, W_); s.box(0, BACK, W + 0.1, D + 0.1, G, G + F0 - 0.08, low); s.box(0, BACK, W + 0.26, D + 0.26, G + F0 - 0.08, G + F0 + 0.05, ST)
    rows(s, 0, 0, lambda x, z, nx, nz, i: pane(s, x + nx * 0.05, z + nz * 0.05, nx, nz, 0.7 if nz else 0.56, G + 0.45, G + 1.36, frame), skip=(2,))
    for f in range(n): rows(s, 0, 0, lambda x, z, nx, nz, i, y=G + F0 + f * F, f=f: up(x, z, nx, nz, i, y, f))
    s.box(0, BACK, W + 0.34, D + 0.34, top, top + 0.14, ST)
    return top + 0.14

# ---- the town halls ----
def hall_rome(l):
    s = Plot(); s.floor('#e6d2aa'); W_, ST, R = rgb('#eebf86'), rgb('#f4ead2'), rgb('#c8643c')
    def up(x, z, nx, nz, i, y, f):
        pane(s, x, z, nx, nz, 0.54, y + 0.24, y + 1.0, ST)
        if nz: s.box(x, z + nz * 0.07, 0.86, 0.16, y + 1.06, y + 1.14, ST)
    y = windows(s, l, W_, ST, ST, rgb('#e2cfa4'), up); hip(s, y, 0.85, R); steps(s, ST, 2.6); door(s, 0, 1.0, 1.4, ST, rgb('#7a4a2c'))
    c = 2 if l < 3 else 4                                                       # columns before the door, a balcony on them
    for i in range(c): column_(s, (i - (c - 1) / 2) * (1.7 if c == 2 else 0.95), FRONT + 0.62, F0 - 0.02, 0.13)
    s.box(0, FRONT + 0.45, 2.2 if c == 2 else 3.4, 0.85, G + F0 - 0.04, G + F0 + 0.12, ST); rail(s, 0, FRONT + 0.52, 0, 1, 2.1 if c == 2 else 3.3, G + F0 + 0.2, ST, ST)
    if l > 1:                                                                   # the bell tower: higher with every level
        h = y + (0, 0, 1.5, 2.3, 3.2, 3.8)[l]; z = BACK + 0.3; s.box(0, z, 1.5, 1.5, y - 0.1, h, W_); s.box(0, z, 1.66, 1.66, h, h + 0.12, ST); clock(s, 0, z, h - 0.62, 0.42, ST, off=0.75)
        for a in (-0.58, 0.58):
            for b in (-0.58, 0.58): s.box(a, z + b, 0.24, 0.24, h + 0.12, h + 1.1, W_)
        s.k.ball(0, h + 0.62, z, 0.3, GOLD, 1.1); s.box(0, z, 1.66, 1.66, h + 1.1, h + 1.22, ST); s.box(0, z, 1.7, 1.7, h + 1.22, h + 1.95, R, 0.08, 0.08); s.post(0, z, 0.03, h + 1.9, h + 2.5, GOLD)
    if l > 2: [figure(s, x, 2.3, G, 0.9) for x in (-2.9, 2.9)]
    if l > 3: [flag(s, x, G + F0 + 0.5, FRONT + 0.95, (rgb('#3a8f52'), WHITE, rgb('#d8372f'))) for x in (-1.3, 1.3)]; [s.post(x, 2.3, 0.2, G, 2.7, rgb('#3f7a4a'), 0.03, 7) for x in (-3.8, 3.8)]
    if l > 4: carpet(s); s.box(0, BACK, W + 0.38, D + 0.38, y - 0.1, y - 0.04, GOLD); [figure(s, x, FRONT - 0.1, y + 0.05, 0.8, GOLD) for x in (-3.2, 3.2)]
    return s
def hall_paris(l):
    s = Plot(); s.floor('#d8d0be'); W_, ST, Z, IR = rgb('#f3e8d0'), rgb('#dccdac'), rgb('#6f83a3'), rgb('#33363f')
    def up(x, z, nx, nz, i, y, f):
        pane(s, x, z, nx, nz, 0.52, y + 0.16, y + 1.02, WHITE)
        if nz: s.box(x - 0.46, z + nz * 0.05, 0.12, 0.12, y + 0.06, y + 1.14, ST); s.box(x + 0.46, z + nz * 0.05, 0.12, 0.12, y + 0.06, y + 1.14, ST)
        if nz == 1 and f == 0: rail(s, x, z, nx, nz, 0.78, y + 0.12, IR, ST, 0.16, 0.34)
    y = windows(s, l, W_, ST, rgb('#33507f'), ST, up); steps(s, ST, 2.0); door(s, 0, 1.1, 1.4, WHITE, rgb('#33507f'))
    s.box(0, BACK, W + 0.1, D + 0.1, y, y + 1.2, Z, W - 0.8, D - 0.9); s.box(0, BACK, W - 0.8, 0.3, y + 1.2, y + 1.32, shade(Z, 0.7))
    s.box(0, FRONT - 0.2, 1.7, 0.6, y, y + 1.0, W_); s.k.hull([[(-0.95, y + 1.0, z), (0.95, y + 1.0, z), (0, y + 1.6, z)] for z in (FRONT - 0.5, FRONT + 0.14)] + [[(-0.95, y + 1.0, FRONT - 0.5), (0, y + 1.6, FRONT - 0.5), (0, y + 1.6, FRONT + 0.14), (-0.95, y + 1.0, FRONT + 0.14)], [(0.95, y + 1.0, FRONT - 0.5), (0, y + 1.6, FRONT - 0.5), (0, y + 1.6, FRONT + 0.14), (0.95, y + 1.0, FRONT + 0.14)]], ST); clock(s, 0, FRONT, y + 0.5, 0.36, ST, ((0, 1),), 0.1)
    if l > 1:                                                                   # the slim tower over the middle
        h = y + (0, 0, 2.0, 2.6, 3.2, 3.8)[l]; s.post(0, BACK, 0.62, y + 0.9, h, W_, 0.55, 8); s.post(0, BACK, 0.72, h, h + 0.12, ST, None, 8); [s.post(math.cos(t) * 0.45, BACK + math.sin(t) * 0.45, 0.07, h + 0.12, h + 0.8, ST) for t in np.arange(6) * math.tau / 6]; s.dome(0, BACK, 0.62, h + 0.8, Z, 1.5, 8); s.post(0, BACK, 0.05, h + 1.7, h + 2.7, GOLD, 0.01, 6)
    if l > 2:                                                                   # pavilions at both ends with steep roofs
        for x in (-W / 2 + 0.55, W / 2 - 0.55): s.box(x, BACK + 0.12, 1.5, D + 0.2, G, y + 0.1, W_); s.box(x, BACK + 0.12, 1.66, D + 0.36, y + 0.1, y + 0.24, ST); s.box(x, BACK + 0.12, 1.6, D + 0.3, y + 0.24, y + 2.0, Z, 0.7, 1.6); s.box(x, BACK + 0.12, 0.74, 1.64, y + 2.0, y + 2.1, GOLD if l > 4 else shade(Z, 0.7)); [pane(s, x, FRONT + 0.22, 0, 1, 0.7, b, b + 0.85, WHITE) for b in [G + 0.45] + [G + F0 + f * F + 0.18 for f in range(FL[l - 1])]]
    if l > 3: [figure(s, x, FRONT + 0.05, y + 0.14, 0.62) for x in (-1.7, 1.7)]; [flag(s, x, G + F0 + 0.62, FRONT + 0.2, (rgb('#2456b0'), WHITE, rgb('#d8372f'))) for x in (-0.7, 0.7)]
    for x in ((-1.4, 1.4) if l < 3 else (-3.7, -1.4, 1.4, 3.7)): s.post(x, 2.3, 0.24, G, G + 0.36, rgb('#33507f'), 0.28, 4); s.k.ball(x, G + 0.66, 2.3, 0.34, rgb('#3f7a4a'))
    if l > 4: carpet(s); s.box(0, BACK, W + 0.38, D + 0.38, y - 0.1, y - 0.04, GOLD)
    return s
def hall_cairo(l):
    s = Plot(); s.floor('#ead2a4'); W_, ST, T, B = rgb('#f3dcae'), rgb('#fff3d8'), rgb('#2f7fa8'), rgb('#7a4e30')
    def up(x, z, nx, nz, i, y, f):
        if nz == 1: s.arch(x, z, 0.72, y + 0.12, y + 1.16, ST, 0.05); s.arch(x, z + 0.05, 0.54, y + 0.18, y + 1.04, rgb('#4f7f92'), 0.03); s.box(x, z + 0.09, 0.3, 0.02, y + 0.3, y + 0.7, GLOW, glow=lit())
        else: pane(s, x, z, nx, nz, 0.46, y + 0.25, y + 1.0, ST)
    y = windows(s, l, W_, ST, T, rgb('#e6bd86'), up); top = y - 0.14
    for q in np.arange(G + F0 + 0.3, top - 0.2, 0.62): s.box(0, BACK, W + 0.03, D + 0.03, q, q + 0.14, rgb('#d99f74'))
    for x, z, nx, nz in FACES:
        for t in np.linspace(-(W if nz else D) / 2 + 0.2, (W if nz else D) / 2 - 0.2, 11 if nz else 6): s.box(x + (t if nz else 0), z + (0 if nz else t), 0.36 if nz else 0.12, 0.12 if nz else 0.36, y, y + 0.42, ST, 0.06 if nz else 0.12, 0.12 if nz else 0.06)
    s.box(0, FRONT + 0.05, 2.0, 0.4, G, G + F0 + 0.7, ST); s.arch(0, FRONT + 0.25, 1.5, G, G + 2.1, T, 0.05); s.arch(0, FRONT + 0.3, 1.1, G, G + 1.75, B, 0.04); [s.box(q * 0.22, FRONT + 0.35, 0.28, 0.03, G + 0.3, G + 1.05, GLOW, glow=lit()) for q in (-1, 1)]
    if l > 1: s.box(-1.4, BACK, 2.3, 2.3, y, y + 0.5, W_); s.dome(-1.4, BACK, 1.05, y + 0.5, T, 1.15, 12); s.post(-1.4, BACK, 0.03, y + 1.6, y + 2.2, GOLD)
    if l > 2:                                                                   # the clock tower
        x, z, h = W / 2 - 0.75, FRONT - 0.65, y + (0, 0, 0, 1.6, 2.2, 3.0)[l]; s.box(x, z, 1.5, 1.5, G, h, W_); [s.box(x, z, 1.54, 1.54, q, q + 0.14, rgb('#d99f74')) for q in np.arange(G + 0.4, h - 1.3, 0.62)]; s.box(x, z, 1.7, 1.7, h, h + 0.14, ST); clock(s, x, z, h - 0.62, 0.44, GOLD, off=0.75)
        [s.post(x + a, z + b, 0.09, h + 0.14, h + 0.95, ST) for a in (-0.55, 0.55) for b in (-0.55, 0.55)]; s.box(x, z, 1.5, 1.5, h + 0.95, h + 1.06, ST); s.dome(x, z, 0.66, h + 1.06, T, 1.3, 10); s.post(x, z, 0.03, h + 1.8, h + 2.4, GOLD)
    def palm(x, z, h):
        s.post(x, z, 0.1, G, h, rgb('#9a7348'), 0.07, 6)
        for i in range(7): t = i * math.tau / 7; a, b, c = (x, h, z), (x + math.cos(t) * 0.45, h + 0.2, z + math.sin(t) * 0.45), (x + math.cos(t) * 0.85, h - 0.18, z + math.sin(t) * 0.85); s.bar(a, b, 0.2, 0.05, rgb('#4f9a4c')); s.bar(b, c, 0.14, 0.04, rgb('#5fae55'))
    palm(-3.7, 2.3, 2.4)
    if l > 3: palm(3.7, 2.3, 2.7); s.post(-2.3, 2.1, 0.5, G, G + 0.25, ST, None, 8); s.post(-2.3, 2.1, 0.38, G + 0.25, G + 0.27, rgb('#5fb4d8'), None, 8); s.post(-2.3, 2.1, 0.08, G, G + 0.6, T)
    if l > 4: carpet(s); s.box(0, BACK, W + 0.4, D + 0.4, top + 0.03, top + 0.09, GOLD); [flag(s, q, G + F0 + 0.8, FRONT + 0.2, (rgb('#c8372f'), WHITE, DARK)) for q in (-0.8, 0.8)]
    return s
def hall_kyoto(l):
    s = Plot(); s.floor('#d9d6cc'); PL, WD, PA, TI = rgb('#fbf6ea'), rgb('#6b4a38'), rgb('#fbeec8'), rgb('#4d566a'); n = (1, 1, 2, 2, 3)[l - 1]; y, w, d = G + 0.4, 6.8, 3.6; RD = rgb('#c8433a')
    s.box(0, BACK, 7.4, 4.2, G, G + 0.4, rgb('#b9b5aa'))
    for f in range(n):
        h = 1.75 if f == 0 else 1.15; s.box(0, BACK, w, d, y, y + h, PL)
        for z, q in ((BACK + d / 2, 1), (BACK - d / 2, -1)):
            for i in range(8): s.box(-w / 2 + i * w / 7, z, 0.15, 0.15, y, y + h, RD if l > 3 else WD)
            for i in range(7):
                if f == 0 and i == 3 and q == 1: continue
                s.box(-w / 2 + (i + 0.5) * w / 7, z + q * 0.04, w / 7 - 0.22, 0.05, y + 0.4, y + h - 0.4, PA, glow=lit()); s.box(-w / 2 + (i + 0.5) * w / 7, z + q * 0.07, 0.04, 0.03, y + 0.4, y + h - 0.4, WD)
            s.box(0, z, w, 0.14, y + h - 0.34, y + h - 0.22, WD); s.box(0, z, w, 0.14, y, y + 0.34, WD)
        for x, q in ((w / 2, 1), (-w / 2, -1)): [s.box(x, BACK - d / 2 + i * d / 3, 0.15, 0.15, y, y + h, RD if l > 3 else WD) for i in range(4)]; [s.box(x + q * 0.04, BACK - d / 2 + (i + 0.5) * d / 3, 0.05, 0.72, y + 0.4, y + h - 0.4, PA, glow=lit()) for i in range(3)]
        y += h
        if f < n - 1: s.box(0, BACK, w + 1.1, d + 1.1, y, y + 0.1, shade(TI, 0.8)); s.box(0, BACK, w + 1.1, d + 1.1, y + 0.1, y + 0.5, TI, w - 0.9, d - 0.6); y += 0.42; w -= 1.3; d -= 0.6
    jroof(s, 0, BACK, w + 0.5, d + 0.5, y, 1.35)
    if l > 1:                                                                   # a lookout with the drum that beats the hours
        t = y + 1.3; s.box(0, BACK, 1.5, 1.3, t - 0.5, t + 0.1, PL); [s.box(a, BACK + b, 0.12, 0.12, t, t + 1.0, RD) for a in (-0.65, 0.65) for b in (-0.55, 0.55)]; s.k.ball(0, t + 0.5, BACK, 0.34, rgb('#a8623a'), 0.9); jroof(s, 0, BACK, 1.8, 1.6, t + 1.0, 0.7)
    s.box(0, FRONT + 0.02, 0.95, 0.12, G + 0.4, 1.85, GLOW, glow=lit()); [s.box(q * 0.24, FRONT + 0.08, 0.42, 0.05, G + 0.4, 1.8, WD) for q in (-1, 1)]
    s.k.hull([[(-1.7, 2.1, z), (1.7, 2.1, z), (0.9, 2.55, z), (0, 3.0, z), (-0.9, 2.55, z)] for z in (FRONT + 0.2, FRONT + 1.15)] + [[(a, b, FRONT + 0.2), (c, e, FRONT + 0.2), (c, e, FRONT + 1.15), (a, b, FRONT + 1.15)] for a, b, c, e in ((-1.7, 2.1, -0.9, 2.55), (-0.9, 2.55, 0, 3.0), (0, 3.0, 0.9, 2.55), (0.9, 2.55, 1.7, 2.1), (1.7, 2.1, -1.7, 2.1))], TI)      # the curved porch
    [s.box(q * 1.3, FRONT + 1.0, 0.16, 0.16, G, 2.1, RD if l > 3 else WD) for q in (-1, 1)]; s.box(0, FRONT + 1.17, 0.7, 0.04, 2.25, 2.65, GOLD); steps(s, rgb('#b9b5aa'), 1.6)
    [lantern(s, q, 1.2, FRONT + 1.15) for q in (-1.3, 1.3)]
    if l > 2: [(s.post(x, 2.35, 0.09, G, 0.6, GREY), s.box(x, 2.35, 0.34, 0.34, 0.6, 0.92, GLOW, glow=NIGHT), s.box(x, 2.35, 0.54, 0.54, 0.92, 1.18, GREY, 0.08, 0.08)) for x in (-2.4, 2.4)]
    for x in (-3.5, 3.5): s.post(x, 2.2, 0.07, G, 1.0, WOODD, 0.05, 5); s.k.ball(x, 1.35, 2.2, 0.5, rgb('#f2a9c4' if l > 1 else '#4f8f55'), 0.8)
    if l > 4: [s.box(x, BACK, 0.14, 0.32, y + 1.35, y + 1.95, GOLD, 0.05, 0.1) for x in (-(w + 0.5) * 0.41, (w + 0.5) * 0.41)]; s.box(0, FRONT + 1.4, 0.8, 0.5, G, G + 0.05, rgb('#b8323c'))
    return s
def hall_gastein(l):
    s = Plot(); s.floor('#c9c4b8'); W_, ST, B, SH = rgb('#fbf3e2'), rgb('#b9b2a4'), rgb('#9a6238'), rgb('#6f5548'); GR = rgb('#3f7a4a')
    def up(x, z, nx, nz, i, y, f):
        pane(s, x, z, nx, nz, 0.5, y + 0.26, y + 1.0, WHITE)
        for q in (-1, 1): s.box(x + (q * 0.42 if nz else nx * 0.05), z + (q * 0.42 if nx else nz * 0.05), 0.22 if nz else 0.05, 0.05 if nz else 0.22, y + 0.22, y + 1.04, GR)
        if nz == 1: s.box(x, z + 0.14, 0.62, 0.18, y + 0.08, y + 0.22, B); [s.k.ball(x - 0.2 + k * 0.2, y + 0.28, z + 0.15, 0.11, rgb(('#e2475c', '#ffffff', '#ff8fae')[(k + i) % 3])) for k in range(3)]
    y = windows(s, l, W_, B, WHITE, ST, up) - 0.1
    s.gable(0, BACK, W + 1.0, D + 1.1, y, 2.0, SH, 'z', tiles=True)                          # the gable looks at the street
    s.k.hull([[(-W / 2, y, z), (W / 2, y, z), (0, y + 1.85, z)] for z in (FRONT - 0.1, FRONT + 0.03)], B); [s.box(x, FRONT + 0.05, 0.07, 0.04, y, y + 1.75 * (1 - abs(x) / 3.4), shade(B, 0.8)) for x in np.arange(-2.8, 2.9, 0.7)]; clock(s, 0, FRONT, y + 0.7, 0.36, WHITE, ((0, 1),), 0.06)
    s.box(0, FRONT + 0.36, W - 0.4, 0.75, G + F0 + (F if l > 1 else 0) - 0.02, G + F0 + (F if l > 1 else 0) + 0.08, B)
    yb = G + F0 + (F if l > 1 else 0) + 0.08; s.box(0, FRONT + 0.7, W - 0.4, 0.08, yb + 0.4, yb + 0.48, B); [s.box(x, FRONT + 0.7, 0.1, 0.05, yb, yb + 0.4, shade(B, 1.15)) for x in np.linspace(-W / 2 + 0.3, W / 2 - 0.3, 22)]
    door(s, 0, 1.0, 1.35, B, GR); steps(s, ST, 1.5)
    if l > 2:                                                                   # a tower with an onion on it
        x, z, h = -W / 2 + 0.5, BACK - 0.9, y + (0, 0, 0, 1.9, 2.5, 3.2)[l]; s.box(x, z, 1.5, 1.5, G, h, W_); s.box(x, z, 1.66, 1.66, h, h + 0.12, B); clock(s, x, z, h - 0.6, 0.4, B, off=0.75); C = rgb('#5fa08a') if l < 5 else GOLD
        for a, b, p, q in ((0.8, 0.62, 0.12, 0.35), (0.62, 0.95, 0.35, 0.75), (0.95, 0.85, 0.75, 1.1), (0.85, 0.3, 1.1, 1.55), (0.3, 0.06, 1.55, 2.2)): s.post(x, z, a, h + p, h + q, C, b, 8)
        s.k.ball(x, h + 2.3, z, 0.13, GOLD); s.post(x, z, 0.025, h + 2.3, h + 2.9, GOLD)
    for x in (-3.6, 3.6)[:1 if l < 2 else 2]: s.post(x, 2.2, 0.08, G, 0.5, WOODD); [s.post(x, 2.2, r, a, b, rgb('#3a6b4a'), 0.05, 7) for r, a, b in ((0.55, 0.4, 1.2), (0.42, 0.9, 1.7), (0.28, 1.4, 2.2))]
    if l > 1: s.post(2.3, 2.3, 0.42, G, G + 0.4, ST, None, 8); s.post(2.3, 2.3, 0.32, G + 0.4, G + 0.42, rgb('#7fc8d8'), None, 8); s.post(2.3, 2.3, 0.07, G, G + 1.1, ST); s.k.ball(2.3, G + 1.15, 2.3, 0.13, GOLD)
    if l > 3: [flag(s, x, yb + 0.5, FRONT + 0.7, (rgb('#d8372f'), WHITE, rgb('#d8372f'))) for x in (-1.6, 1.6)]
    if l > 4: carpet(s); s.k.hull([[(q * (W / 2 + 0.5), y - 0.02, FRONT + 0.62), (q * (W / 2 + 0.5), y + 0.12, FRONT + 0.62), (0, y + 2.12, FRONT + 0.62), (0, y + 1.98, FRONT + 0.62)] for q in (1,)] + [[(W / 2 + 0.5, y - 0.02, FRONT + 0.55), (W / 2 + 0.5, y + 0.12, FRONT + 0.55), (0, y + 2.12, FRONT + 0.55), (0, y + 1.98, FRONT + 0.55)]], GOLD); s.k.hull([[(-W / 2 - 0.5, y - 0.02, z), (-W / 2 - 0.5, y + 0.12, z), (0, y + 2.12, z), (0, y + 1.98, z)] for z in (FRONT + 0.55, FRONT + 0.62)], GOLD)
    return s
def hall_berlin(l):
    s = Plot(); s.floor('#bab2a4'); W_, ST, DK = rgb('#b4503a'), rgb('#d9a07c'), rgb('#8a3a2c')
    def up(x, z, nx, nz, i, y, f):
        if nz == 1: s.arch(x, z, 0.86, y + 0.12, y + 1.16, ST, 0.05, (0.36, 0.87)); s.arch(x, z + 0.05, 0.64, y + 0.18, y + 1.06, rgb('#4f6572'), 0.03, (0.36, 0.87)); [s.box(x + q * 0.16, z + 0.09, 0.2, 0.02, y + 0.26, y + 0.72, GLOW, glow=lit()) for q in (-1, 1)]
        else: pane(s, x, z, nx, nz, 0.5, y + 0.2, y + 1.0, ST)
        s.box(x, z, 1.0 if nz else 0.12, 0.12 if nz else 0.9, y + 1.17, y + 1.22, DK)
    y = windows(s, l, W_, ST, ST, DK, up); steps(s, rgb('#cfc6b2'), 2.0); s.box(0, BACK, W + 0.1, D + 0.1, y, y + 0.06, rgb('#7d8288'))
    for x, z, nx, nz in FACES: s.box(x, z, W + 0.2 if nz else 0.14, 0.14 if nz else D + 0.2, y, y + 0.4, W_); s.box(x, z, W + 0.26 if nz else 0.2, 0.2 if nz else D + 0.26, y + 0.4, y + 0.47, ST)
    for x in (-W / 2, W / 2): s.box(x, FRONT, 0.5, 0.5, G, y + 0.8, W_); s.box(x, FRONT, 0.6, 0.6, y + 0.8, y + 0.9, ST); s.box(x, FRONT, 0.56, 0.56, y + 0.9, y + 1.3, DK, 0.06, 0.06)
    s.box(0, FRONT + 0.1, 1.7, 0.5, G, G + F0 + 0.1, W_); s.arch(0, FRONT + 0.35, 1.3, G, G + 1.6, ST, 0.05, (0.36, 0.87)); s.arch(0, FRONT + 0.4, 1.0, G, G + 1.42, rgb('#4f3a2c'), 0.04, (0.36, 0.87)); [s.box(q * 0.2, FRONT + 0.45, 0.26, 0.03, G + 0.3, G + 1.0, GLOW, glow=lit()) for q in (-1, 1)]
    z = BACK + 0.2; h = y + (0, 1.0, 2.2, 3.0, 3.8, 4.6)[l]; s.box(0, z, 1.9, 1.9, y, h, W_)      # the square tower
    for a in (-0.95, 0.95):
        for b in (-0.95, 0.95): s.box(a, z + b, 0.34, 0.34, y, h + 0.5, DK); s.box(a, z + b, 0.38, 0.38, h + 0.5, h + 0.8, ST, 0.05, 0.05)
    s.box(0, z, 2.1, 2.1, h, h + 0.12, ST); clock(s, 0, z, h - 0.55, 0.4, WHITE, off=0.95)
    if l > 1: s.box(0, z, 1.3, 1.3, h + 0.12, h + 0.9, W_); s.box(0, z, 1.44, 1.44, h + 0.9, h + 1.0, ST); s.post(0, z, 0.04, h + 1.0, h + 2.6, GREY); [s.box(0.42, z, 0.7, 0.03, h + 1.9 + i * 0.16, h + 2.06 + i * 0.16, c) for i, c in enumerate((rgb('#d8372f'), WHITE, rgb('#d8372f')))]
    if l > 2: [tree(s, x, 2.25, 1.1, '#6fa04a') for x in (-3.5, 3.5)]; s.box(0, FRONT + 0.05, W + 0.1, 0.12, G + F0 + 0.06, G + F0 + 0.3, ST)
    if l > 3: s.box(-2.2, 2.2, 0.8, 0.5, G, G + 0.5, GREY); s.box(-2.2, 2.2, 0.3, 0.6, G + 0.5, G + 0.95, rgb('#8a5a3a')); s.k.ball(-2.2, G + 1.1, 2.35, 0.2, rgb('#8a5a3a')); [s.k.ball(-2.2 + q * 0.13, G + 1.28, 2.32, 0.07, rgb('#8a5a3a')) for q in (-1, 1)]; [flag(s, x, G + F0 + 0.5, FRONT + 0.2, (DARK, rgb('#c8372f'), rgb('#e0a92e'))) for x in (-1.4, 1.4)]
    if l > 4: carpet(s); s.box(0, BACK, W + 0.4, D + 0.4, y - 0.1, y - 0.04, GOLD); s.box(0, z, 1.36, 1.36, h + 0.5, h + 0.56, GOLD)
    return s
def hall_shanghai(l):
    s = Plot(); s.floor('#a9adb5'); W_, ST, GR = rgb('#d8cdb8'), rgb('#efe7d6'), rgb('#4f8f86'); CY = rgb('#ffcf6a'); SH = -2.5
    def up(x, z, nx, nz, i, y, f): pane(s, x, z, nx, nz, 0.6, y + 0.18, y + 1.04, ST); s.box(x + (0.5 if nz else nx * 0.05), z + (0.5 if nx else nz * 0.05), 0.16, 0.16, y, y + F, ST)
    y = windows(s, l, W_, ST, ST, shade(W_, 0.86), up); steps(s, ST, 3.2); door(s, 0, 1.1, 1.36, ST, rgb('#5a3a2c'))
    [column_(s, x, FRONT + 0.6, F0, 0.14, ST) for x in (-1.5, -0.8, 0.8, 1.5)]; s.box(0, FRONT + 0.4, 3.7, 0.85, G + F0 - 0.02, G + F0 + 0.24, ST)
    s.box(0, BACK, W - 0.6, D - 0.5, y, y + 0.7, W_); s.box(0, BACK, W - 0.4, D - 0.3, y + 0.7, y + 0.82, ST)
    h = y + 0.82; w = 2.6                                                       # the tower goes up in steps
    for i in range((1, 1, 2, 2, 3)[l - 1]): s.box(0, BACK, w, w, h, h + 1.25, W_); [s.box(q * (w / 2 - 0.12), BACK + r * (w / 2 - 0.12), 0.34, 0.34, h, h + 1.4, ST) for q in (-1, 1) for r in (-1, 1)]; s.box(0, BACK, w + 0.14, w + 0.14, h + 1.25, h + 1.37, ST); h += 1.37; w -= 0.42
    s.box(0, BACK, w, w, h, h + 1.3, W_); clock(s, 0, BACK, h + 0.66, 0.5, GOLD, off=w / 2); s.box(0, BACK, w + 0.16, w + 0.16, h + 1.3, h + 1.42, ST); s.box(0, BACK, w * 0.86, w * 0.86, h + 1.42, h + (2.0 if l < 4 else 2.7), GR if l < 5 else GOLD, 0.1, 0.1); s.post(0, BACK, 0.03, h + 1.9, h + (2.6 if l < 4 else 3.5), GOLD)
    if l > 1: [s.box(0, FRONT + 0.03 if q else BACK, W + 0.3 if q else W - 0.36, 0.05 if q else D - 0.26, a, a + 0.06, CY, glow=SH) for q, a in ((1, G + F0 - 0.02), (0, y + 0.74))]
    for x in (-2.8, 2.8): s.box(x, 2.25, 1.2, 0.55, G, 0.42, rgb('#8d929c')); [s.k.ball(x + i * 0.36, 0.6, 2.25, 0.27, rgb('#e884c0' if i == 0 else '#5fae55'), 0.85) for i in (-1, 0, 1)]
    if l > 2:                                                                   # two stone lions
        for x in (-2.15, 2.15): s.box(x, FRONT + 1.0, 0.5, 0.6, G, G + 0.4, ST); s.box(x, FRONT + 0.95, 0.3, 0.42, G + 0.4, G + 0.8, GREY); s.k.ball(x, G + 0.98, FRONT + 1.12, 0.24, GREY)
    if l > 3: [lantern(s, x, 1.15, FRONT + 0.85, 0.9) for x in (-1.15, 1.15)]; [flag(s, x, G + F0 + 0.6, FRONT + 0.3, (rgb('#d8372f'),) * 3) for x in (-2.6, 2.6)]
    if l > 4: carpet(s); s.box(0, BACK, W + 0.4, D + 0.4, y - 0.1, y - 0.04, GOLD)
    return s

# ---- the houses of the specialists ----
def lab_rome(l):
    s = Plot(); s.floor('#dfc38c'); M, E, T = rgb('#f3ecdf'), rgb('#a9743f'), rgb('#d9b98a'); TE = rgb('#cd6a44')
    s.box(-2.1, 0.9, 3.4, 3.0, G, G + 0.03, rgb('#7a4f2c')); [s.box(-2.1 + a, 0.9 + b, c, d, G, G + 0.26, E, c * 0.8, d * 0.5) for a, b, c, d in ((0, 1.6, 3.6, 0.3), (0, -1.6, 3.6, 0.3), (-1.75, 0, 0.3, 3.2), (1.75, 0, 0.3, 3.2))]      # the trench, and in it a mosaic
    n = 2 + l
    for i in range(6):
        for j in range(5):
            if (i * 5 + j * 3) % 8 < n: s.box(-3.3 + i * 0.48, -0.1 + j * 0.48, 0.42, 0.42, G + 0.03, G + 0.07, rgb(('#e8d8b8', '#c8643c', '#33507f', '#efe6d6', '#d9a24a')[(i + 2 * j) % 5]))
    column_(s, -3.4, -1.7, 1.0, 0.2, broken=True); s.bar((-1.2, 0.5, 1.9), (-0.7, 1.1, 2.0), 0.05, 0.05, WOOD); s.box(-1.25, 1.9, 0.3, 0.05, 0.25, 0.55, GREY)
    if l < 3: tent(s, 2.0, -0.6, 3.6, 3.4, 2.4 if l == 1 else 2.8, rgb('#d9c08a')); s.box(1.6, -0.4, 1.6, 0.8, G + 0.6, G + 0.68, WOOD); [s.box(1.6 + q * 0.7, -0.4, 0.08, 0.7, G, G + 0.6, WOODD) for q in (-1, 1)]; s.post(1.3, -0.4, 0.12, G + 0.68, G + 1.0, TE, 0.16, 8); s.k.ball(1.9, G + 0.82, -0.4, 0.14, M)
    else:                                                                       # a little museum, like a temple
        x, z = 1.9, -0.9; h = 2.9; s.box(x, z, 4.3, 3.9, G, G + 0.3, M); s.box(x, z - 0.3, 3.5, 2.8, G + 0.3, h, rgb('#eebf86')); [column_(s, x + q, z + 1.65, h - 0.3, 0.17, y=G + 0.3) for q in (-1.7, -0.57, 0.57, 1.7)]; s.box(x, z, 4.2, 3.8, h, h + 0.3, M); s.gable(x, z, 4.4, 4.0, h + 0.38, 1.05, TE, 'z'); s.k.hull([[(x - 2.0, h + 0.34, q), (x + 2.0, h + 0.34, q), (x, h + 1.3, q)] for q in (z + 1.95, z + 2.04)], M)
        s.box(x, z + 1.12, 0.9, 0.06, G + 0.3, 2.2, rgb('#7a4a2c')); s.box(x, z + 1.17, 0.6, 0.03, 0.8, 1.9, GLOW, glow=lit()); [s.box(x, 1.6 + i * 0.25, 2.2, 0.3, G, G + 0.2 - i * 0.08, M) for i in range(2)]
        s.box(x, z + 2.08, 0.5, 0.04, h + 0.5, h + 0.95, GOLD, 0.2, 0.04)
    if l > 1: [crate(s, *q) for q in ((3.6, 2.2), (3.0, 2.35, 0.42), (3.55, 2.2, 0.36, G + 0.43))]; column_(s, -0.6, -2.2, 2.3, 0.2)
    if l > 1: s.post(-3.5, 2.4, 0.03, G, 1.7, WOODD); s.box(-3.2, 2.4, 0.6, 0.03, 1.3, 1.7, TE)
    if l > 3: P = rgb('#c9a24a'); [s.post(-3.9 + a * 1.4, -2.4 + b * 1.0, 0.04, G, 3.4, P) for a in (0, 1) for b in (0, 1)]; [s.box(-3.2, -1.9, 1.6, 1.2, h_, h_ + 0.07, WOOD) for h_ in (1.7, 3.0)]; figure(s, -3.2, -1.9, 1.77, 0.75); figure(s, 0.2, 2.2, G, 0.9)
    if l > 4: x, y = 1.9, 4.3; s.k.ball(x, y + 0.45, 1.0, 0.26, GOLD, 1.4); s.k.ball(x, y + 0.95, 1.1, 0.14, GOLD); [s.k.hull([[(x, y + 0.6, 1.0), (x + q * 1.0, y + 1.1, 0.9), (x + q * 0.9, y + 0.5, 0.9), (x, y + 0.25, 1.0)], [(x, y + 0.6, 0.9), (x + q * 1.0, y + 1.1, 0.84), (x + q * 0.9, y + 0.5, 0.84), (x, y + 0.25, 0.9)]], GOLD) for q in (-1, 1)]; figure(s, 3.7, -2.6, G, 1.0, GOLD)
    return s
def lab_paris(l):
    s = Plot(); s.floor('#d8d0be'); W_, ST, Z, GN = rgb('#f3e8d0'), rgb('#dccdac'), rgb('#6f83a3'), rgb('#2f5a48'); n = (1, 1, 2, 2, 3)[l - 1]; w = 5.2 if l < 3 else 7.0; d = 3.7; f = -0.9 + d / 2; top = G + 1.9 + n * 1.25
    s.box(0, -0.9, w, d, G, top, W_); s.box(0, -0.9, w + 0.12, d + 0.12, G, G + 1.8, GN); s.box(0, -0.9, w + 0.24, d + 0.24, G + 1.8, G + 1.94, GOLD if l > 3 else ST)
    for q in (-1, 1):                                                           # shop windows with pictures in them
        x = q * w * 0.29; s.box(x, f + 0.08, w * 0.34, 0.05, G + 0.4, G + 1.6, GLOW, glow=lit())
        for k in (-1, 1): s.box(x + k * w * 0.08, f + 0.12, 0.5, 0.04, G + 0.6, G + 1.3, GOLD); s.box(x + k * w * 0.08, f + 0.15, 0.36, 0.03, G + 0.68, G + 1.22, rgb({(-1, -1): '#7fb0d8', (-1, 1): '#e0705a', (1, -1): '#6fae6a', (1, 1): '#8a5fa8'}[q, k]))
    s.box(0, f + 0.09, 0.8, 0.06, G, G + 1.6, shade(GN, 0.7)); s.box(0, f + 0.13, 0.5, 0.03, G + 0.5, G + 1.45, GLOW, glow=lit()); [awning(s, q * w * 0.29, w * 0.36, 1.86, GN, f, 0.7) for q in (-1, 1)]
    for k in range(n):
        for i in range(5): pane(s, -w / 2 + (i + 0.5) * w / 5, f, 0, 1, 0.5, G + 2.1 + k * 1.25, G + 2.95 + k * 1.25, WHITE)
        for q in (-1, 1): [pane(s, q * w / 2, -0.9 + e, q, 0, 0.5, G + 2.1 + k * 1.25, G + 2.95 + k * 1.25, WHITE) for e in (-0.9, 0.9)]
    s.box(0, -0.9, w + 0.3, d + 0.3, top, top + 0.14, ST); y = top + 0.14
    if l < 4: s.box(0, -0.9, w + 0.1, d + 0.1, y, y + 1.0, Z, w - 0.8, d - 1.0); [s.box(x, -0.9, 0.3, 0.7, y + 0.6, y + 1.6, ST) for x in (-w / 2 + 0.7, w / 2 - 0.7)]
    else:                                                                       # a studio of glass on the roof
        s.box(0, -0.9, w - 0.6, d - 0.6, y, y + 1.1, rgb('#bfe0e8'), glow=NIGHT * 0.5); s.box(0, -0.9, w - 0.6, d - 0.6, y + 1.1, y + 1.9, rgb('#cfeaf0'), w - 1.8, 0.2, NIGHT * 0.5); [s.box(x, -0.9, 0.08, d - 0.5, y, y + 1.12, GN) for x in np.linspace(-(w - 0.6) / 2, (w - 0.6) / 2, 7)]; s.box(0, -0.9, w - 1.7, 0.28, y + 1.88, y + 1.98, GN)
    x, z = w / 2 - 0.3, f + 0.5; s.bar((x, 2.75, f), (x, 2.75, f + 0.75), 0.05, 0.05, DARK); s.bar((x - 0.3, 2.62, z), (x + 0.3, 2.62, z), 0.22, 0.24, rgb('#8a4a2c')); s.box(x, z, 0.07, 0.07, 2.0, 2.55, rgb('#c98a4e'))      # the hammer over the door
    pics = ('#e0705a', '#5a9cd8', '#e8b83a', '#8a5fa8', '#6fae6a'); [easel(s, (-3.3, 3.3, -2.2, 2.2, -3.6)[i], (2.1, 2.1, 2.35, 2.35, 1.2)[i], pics[i]) for i in range(l) if i < 4]
    if l > 1: [(s.post(x, 2.0, 0.2, G, G + 0.34, rgb('#33507f'), 0.24, 4), s.k.ball(x, G + 0.62, 2.0, 0.3, rgb('#3f7a4a'))) for x in (-0.85, 0.85)]
    if l > 2: figure(s, 0, 2.4, G, 0.7) if l < 5 else None
    if l > 4: s.box(0, f + 0.25, 1.9, 0.1, top - 1.35, top + 0.1, GOLD); s.box(0, f + 0.31, 1.55, 0.06, top - 1.17, top - 0.08, rgb('#4f7fb0')); s.k.ball(0.35, top - 0.42, f + 0.33, 0.16, GOLD); s.box(-0.1, f + 0.35, 1.5, 0.03, top - 1.17, top - 0.8, rgb('#5f9a58')); s.box(0, 2.0, 0.8, 1.4, G, G + 0.05, rgb('#b8323c'))
    return s
def lab_cairo(l):
    s = Plot(); s.floor('#e2c48c'); W_, ST, T, B = rgb('#ecca94'), rgb('#fff3d8'), rgb('#c8503a'), rgb('#7a4e30'); h = 2.1 if l < 4 else 3.4
    s.box(0, -2.2, 7.6, 1.2, G, h, W_); [s.box(q * 3.4, -0.5, 0.9, 3.0, G, h, W_) for q in (-1, 1)]; s.box(0, -2.2, 7.8, 1.4, h, h + 0.14, ST); [s.box(q * 3.4, -0.5, 1.1, 3.1, h, h + 0.14, ST) for q in (-1, 1)]      # three sides of a yard
    for r in range(1 if l < 4 else 2):
        for i in range(6): x = -2.5 + i; s.arch(x, -1.6, 0.8, G + 0.05 + r * 1.55, G + 1.55 + r * 1.5, ST, 0.05); s.arch(x, -1.55, 0.62, G + 0.05 + r * 1.55, G + 1.4 + r * 1.5, rgb('#6b4a34'), 0.03); s.box(x, -1.51, 0.3, 0.02, G + 0.4 + r * 1.5, G + 0.9 + r * 1.5, GLOW, glow=lit())
    def camel(x, z, c='#d9a868', load='#c8433a'):
        c = rgb(c); [s.box(x + a, z + b, 0.1, 0.1, G, G + 0.62, shade(c, 0.85)) for a in (-0.34, 0.34) for b in (-0.12, 0.12)]; s.box(x, z, 0.95, 0.38, G + 0.58, G + 0.98, c); s.k.ball(x, G + 1.05, z, 0.26, c, 1.1); s.bar((x + 0.44, G + 0.8, z), (x + 0.78, G + 1.42, z), 0.14, 0.18, c); s.box(x + 0.9, z, 0.36, 0.17, G + 1.34, G + 1.54, c); s.box(x, z, 0.5, 0.44, G + 0.76, G + 1.02, rgb(load)); [s.box(x, z + q * 0.3, 0.42, 0.18, G + 0.55, G + 0.9, B) for q in (-1, 1)]
    camel(-0.6, 0.6)
    if l > 1: camel(0.9, 1.7, '#c99456', '#2f7fa8'); tent(s, -2.0, 1.9, 1.9, 1.4, 1.9, T)
    if l > 2: tent(s, 2.7, 1.9, 1.7, 1.4, 1.9, rgb('#2f7fa8')); [s.box(x, 2.5, 0.9, 0.5, G, G + 0.04, rgb(c)) for x, c in ((-0.5, '#b8323c'), (0.6, '#33507f'))]
    for i, c in enumerate(('#d8372f', '#e8a02a', '#8a5a2c', '#6fae4a')[:min(4, l + 1)]): x = -2.45 + i * 0.5; s.post(x, 0.2, 0.2, G, G + 0.34, rgb('#d8c49a'), 0.24, 8); s.post(x, 0.2, 0.22, G + 0.34, G + 0.52, rgb(c), 0.03, 8)      # sacks of spice
    if l > 1: x = -3.4; s.box(x, 0.6, 1.0, 1.0, G, h + 0.9, W_); s.box(x, 0.6, 1.14, 1.14, h + 0.9, h + 1.02, ST); s.dome(x, 0.6, 0.48, h + 1.02, ST if l < 5 else GOLD, 1.2, 8)
    if l > 2: x = 3.4; s.box(x, 0.6, 1.0, 1.0, G, h + 0.9, W_); s.box(x, 0.6, 1.14, 1.14, h + 0.9, h + 1.02, ST); s.dome(x, 0.6, 0.48, h + 1.02, ST if l < 5 else GOLD, 1.2, 8)
    if l > 3: s.box(0, -2.0, 2.0, 1.7, h, h + 0.9, W_); s.dome(0, -2.0, 0.85, h + 0.9, rgb('#2f9c94') if l < 5 else GOLD, 1.2, 12); s.post(0, -2.0, 0.03, h + 1.8, h + 2.4, GOLD); s.arch(0, -1.15, 1.0, h + 0.1, h + 0.85, rgb('#2f9c94'), 0.04)
    if l > 4: s.box(0.3, 0.0, 0.5, 1.0, G + 1.3, G + 1.34, rgb('#b8323c')); s.box(0.3, 0.0, 0.36, 0.86, G + 1.34, G + 1.36, GOLD); [s.lamp(x, 1.75, -1.35, 0.13, rgb('#ffcf6a')) for x in (-2, 0, 2)]      # a carpet that needs no floor
    return s
def lab_kyoto(l):
    s = Plot(); s.floor('#d9d6cc'); PL, WD, PA, RD = rgb('#f4ecd8'), rgb('#6b4a38'), rgb('#fbeec8'), rgb('#c8433a')
    def house(x, z, w, d, h, y=G, cloth='#33507f'):
        s.box(x, z, w, d, y, y + h, PL); f = z + d / 2; k = max(3, round(w))
        for i in range(k + 1): s.box(x - w / 2 + i * w / k, f, 0.13, 0.12, y, y + h, WD); s.box(x - w / 2 + i * w / k, z - d / 2, 0.13, 0.12, y, y + h, WD)
        for i in range(k): s.box(x - w / 2 + (i + 0.5) * w / k, f + 0.03, w / k - 0.2, 0.05, y + 0.35, y + h - 0.35, PA, glow=lit())
        for q in (-1, 1): s.box(x + q * w / 2, z, 0.12, d, y + h * 0.5, y + h * 0.5 + 0.12, WD)
        for i in range(4): s.box(x - 0.54 + i * 0.36, f + 0.2, 0.33, 0.04, y + h - 0.6, y + h - 0.15, rgb(cloth))
        jroof(s, x, z, w + 0.35, d + 0.35, y + h, 1.0)
    house(-1.4, -0.9, 4.0, 3.4, 1.9)
    x, z = 2.5, -1.2                                                            # the kiln, and its chimney
    s.k.ball(x, G + 0.1, z, 1.15, rgb('#b5714a'), 1.0); s.k.ball(x, G + 0.15, z, 1.0, rgb('#a8623a'), 1.25); s.box(x, z + 0.9, 0.7, 0.4, G, G + 0.8, rgb('#8a4a2c')); s.box(x, z + 1.12, 0.42, 0.04, G + 0.08, G + 0.55, rgb('#ffa02c'), glow=-1.2); s.box(x + 0.7, z - 0.8, 0.5, 0.5, G, 2.4 + l * 0.25, rgb('#8a5646')); s.box(x + 0.7, z - 0.8, 0.62, 0.62, 2.4 + l * 0.25, 2.5 + l * 0.25, DARK)
    s.box(1.0, 1.9, 2.0, 0.6, G + 0.4, G + 0.48, WOOD); [s.box(1.0 + q * 0.9, 1.9, 0.1, 0.5, G, G + 0.4, WOODD) for q in (-1, 1)]; [s.post(0.3 + i * 0.36, 1.9, 0.09, G + 0.48, G + 0.62 + (i % 3) * 0.08, rgb(('#5fa0a8', '#f3ecdf', '#33507f', '#c8643c', '#7fae8a')[i % 5]), 0.14, 8) for i in range(min(5, l + 1))]      # bowls that dry
    lantern(s, -3.2, 1.15, 1.05)
    if l > 1: lantern(s, 0.4, 1.15, 1.05); [s.post(-3.8 + i * 0.22, -2.6 + (i % 2) * 0.2, 0.06, G, 3.4 + (i % 3) * 0.4, rgb('#7fae4a'), 0.05, 6) for i in range(5)]; [s.k.ball(-3.8 + i * 0.22, 3.4 + (i % 3) * 0.4, -2.5, 0.36, rgb('#8fc25a'), 0.7) for i in range(5)]
    if l > 2: s.box(-1.4, -0.9, 3.2, 2.7, 2.2, 3.1, PL); house(-1.4, -0.9, 3.0, 2.6, 1.2, 2.75, '#7d2f86')
    if l > 3:                                                                   # carp in the wind, and masks on a stand
        s.post(3.7, 1.9, 0.05, G, 4.6, WD); [s.bar((3.65, 4.3 - i * 0.5, 1.9), (2.5, 4.2 - i * 0.5, 2.0), 0.24, 0.3, rgb(c)) for i, c in enumerate(('#33383f', '#d8372f', '#3d8bea'))]; [s.k.ball(3.6, 4.3 - i * 0.5, 2.08, 0.06, WHITE) for i in range(3)]
        s.box(-2.6, 2.1, 1.7, 0.08, G + 0.2, G + 1.3, WD); [(s.k.ball(-3.1 + i * 0.5, G + 0.8, 2.18, 0.2, c, 1.2)) for i, c in enumerate((WHITE, RD, GOLD))]
    if l > 4: s.box(0, 2.55, 2.4, 0.18, 2.6, 2.75, RD); s.box(0, 2.55, 2.0, 0.14, 2.2, 2.32, RD); [s.post(q * 0.85, 2.55, 0.09, G, 2.6, RD, 0.08, 8) for q in (-1, 1)]; [s.box(-1.4 + q * 1.35, -0.9, 0.14, 0.3, 4.95, 5.6, GOLD, 0.05, 0.1) for q in (-1, 1)]
    return s
def lab_gastein(l):
    s = Plot(); s.floor('#b9b2a0'); RK, SH, B = rgb('#8f8a84'), rgb('#6f5548'), rgb('#a06a3e'); CR = [rgb(c) for c in ('#b48ae8', '#8fe0ee', '#f59ac8')]
    def logs(x, z, w, d, y0, y1):
        n = round((y1 - y0) / 0.26); h = (y1 - y0) / n
        for i in range(n): s.box(x, z, w + (0.06 if i % 2 else 0), d + (0.06 if i % 2 else 0), y0 + i * h, y0 + i * h + h, B if i % 2 else shade(B, 0.86))
    def crystal(x, z, h, c, y=G, lean=0.0): r = h * 0.2; ring = lambda q, e: [(x + lean * e + math.cos(t) * q, y + h * e, z + math.sin(t) * q) for t in np.arange(6) * math.tau / 6]; A, C = ring(r * 0.8, 0), ring(r, 0.7); tip = (x + lean, y + h, z); s.k.hull([[A[i], A[(i + 1) % 6], C[(i + 1) % 6], C[i]] for i in range(6)] + [[C[i], C[(i + 1) % 6], tip] for i in range(6)] + [A], c, -0.25)
    for x, z, r, k in ((-2.6, -1.8, 1.5, 1.5), (-1.3, -2.1, 1.2, 1.7), (-3.4, -0.9, 1.0, 1.2), (-1.0, -1.2, 0.8, 1.3)): s.k.ball(x, G, z, r, RK if r > 1 else shade(RK, 0.9), k)      # the rock, with the way in
    x, z = -2.2, -0.2; s.box(x, z, 1.5, 1.1, G, 1.75, shade(RK, 0.8)); s.box(x, z + 0.57, 1.1, 0.04, G, 1.5, BLACK); [s.box(x + q * 0.62, z + 0.62, 0.2, 0.24, G, 1.6, WOODD) for q in (-1, 1)]; s.box(x, z + 0.62, 1.7, 0.28, 1.55, 1.78, WOODD); s.lamp(x, 1.4, z + 0.85, 0.1, rgb('#ffcf6a'))
    [s.box(x + q * 0.28, 1.6, 0.07, 2.4, G, G + 0.06, GREY) for q in (-1, 1)]; [s.box(x, 0.6 + i * 0.4, 0.85, 0.12, G, G + 0.04, WOODD) for i in range(6)]
    s.box(x, 1.7, 0.62, 0.8, G + 0.2, G + 0.72, rgb('#5a5f68'), 0.8, 1.0); [s.box(x + a, 1.7 + b, 0.08, 0.24, G + 0.04, G + 0.28, DARK) for a in (-0.32, 0.32) for b in (-0.26, 0.26)]; [s.k.ball(x + a, G + 0.78, 1.7 + b, 0.2, GOLD if (i + l) % 2 or l > 3 else CR[i % 3]) for i, (a, b) in enumerate(((-0.18, -0.2), (0.15, 0.1), (-0.1, 0.3), (0.2, -0.3)))]
    h = 2.0 if l < 3 else 3.2; logs(2.0, -0.8, 3.6, 3.2, G + 0.4, h); s.box(2.0, -0.8, 3.7, 3.3, G, G + 0.4, RK); s.gable(2.0, -0.8, 4.4, 4.2, h, 1.35, SH, 'z', tiles=True); s.k.hull([[(0.2, h - 0.05, q), (3.8, h - 0.05, q), (2.0, h + 1.2, q)] for q in (0.74, 0.82)], shade(B, 1.12))
    s.box(2.0, 0.84, 0.8, 0.08, G, 1.7, WOODD); [s.window(2.0 + q * 1.15, 0.82, 0.6, 0.8, 1.45, WHITE) for q in (-1, 1)]
    if l > 2: [s.window(2.0 + q, 0.82, 0.55, 2.2, 2.85, WHITE) for q in (-1, 0, 1)]; s.box(2.0, 1.15, 3.6, 0.6, 1.88, 1.98, WOODD); s.box(2.0, 1.42, 3.6, 0.07, 2.3, 2.38, WOODD); [s.box(0.3 + i * 0.28, 1.42, 0.07, 0.05, 1.98, 2.3, B) for i in range(13)]
    crystal(0.3, 2.2, 0.8, CR[0]); crystal(0.55, 2.35, 0.5, CR[1], lean=0.1)
    if l > 1: crystal(-3.7, 1.2, 1.1, CR[1], lean=-0.15); crystal(-3.45, 1.5, 0.7, CR[2]); [s.post(3.5 - i * 0.3, 1.9, 0.13, G, G + 0.8, rgb('#c08a55'), None, 7) for i in range(3)]; s.bar((1.1, G, 1.3), (1.25, 1.3, 0.95), 0.05, 0.05, WOOD); s.bar((0.95, 1.2, 1.0), (1.6, 1.3, 1.0), 0.08, 0.08, GREY)
    if l > 3:                                                                   # the winding tower with its wheel
        x, z, t = -2.4, -1.6, 5.2; [s.bar((x + a * 0.9, G, z + b * 0.7), (x + a * 0.3, t, z + b * 0.25), 0.14, 0.14, WOODD) for a in (-1, 1) for b in (-1, 1)]; s.box(x, z, 0.9, 0.8, t, t + 0.12, WOOD); [s.bar((x + math.cos(e) * 0.6, t + 0.75 + math.sin(e) * 0.6, z), (x + math.cos(e + 0.52) * 0.6, t + 0.75 + math.sin(e + 0.52) * 0.6 + 0.001, z), 0.1, 0.1, DARK) for e in np.arange(12) * 0.5236]; [s.box(x, z, 0.06, 0.06, t + 0.15, t + 1.35, DARK), s.box(x, z, 1.2, 0.06, t + 0.72, t + 0.78, DARK)]; s.gable(x, z, 1.7, 1.4, t + 1.45, 0.6, SH)
    if l > 4: [crystal(-0.35 + a, 0.2 + b, k, c, lean=e) for a, b, k, c, e in ((0, 0, 3.2, CR[0], 0.1), (-0.35, 0.3, 2.0, CR[1], -0.3), (0.35, 0.35, 1.7, CR[2], 0.3))]; s.k.ball(2.0, h + 1.5, 0.9, 0.24, GOLD)
    return s
def lab_berlin(l):
    s = Plot(); s.floor('#bab2a4'); BR, ST, IR = rgb('#a8553f'), rgb('#d9c8a8'), rgb('#3f464f'); PA = [rgb(c) for c in ('#ff5f8f', '#ffc629', '#4fb8e8', '#6fc25a', '#f4831f', '#9a6ae0')]; h = 2.7 if l < 4 else 3.7
    s.box(0, -1.2, 6.6, 3.0, G, h, BR); s.box(0, -1.2, 6.7, 3.1, G, G + 0.35, shade(BR, 0.7)); f = 0.3
    for i in range(3): x = -2.15 + i * 2.15; s.arch(x, f, 1.6, G, h - 0.35, ST, 0.05, (0.36, 0.87)); s.arch(x, f + 0.05, 1.35, G, h - 0.5, rgb('#6f8f9c'), 0.03, (0.36, 0.87)); [s.box(x + q * 0.34, f + 0.09, 0.05, 0.02, G, h - 0.7, IR) for q in (-1, 0, 1)]; [s.box(x + q * 0.34 + 0.17, f + 0.085, 0.24, 0.02, G + 0.9, G + 1.35, GLOW, glow=lit()) for q in (-1, 0)]
    s.box(0, -1.2, 6.8, 3.2, h, h + 0.14, ST); n = 9                               # the roof is a barrel of iron and glass
    P = [(math.cos(t) * 1.55, math.sin(t) * 1.05) for t in np.linspace(0, math.pi, n)]
    for i in range(n - 1): (a, b), (c, d) = P[i], P[i + 1]; g = 2 < i < 5; s.k.hull([[(-3.3, h + 0.14 + b, -1.2 + a), (3.3, h + 0.14 + b, -1.2 + a), (3.3, h + 0.14 + d, -1.2 + c), (-3.3, h + 0.14 + d, -1.2 + c)], [(-3.3, h + 0.1, -1.2 + a), (3.3, h + 0.1, -1.2 + a), (3.3, h + 0.1, -1.2 + c), (-3.3, h + 0.1, -1.2 + c)]], rgb('#bfe0e8') if g else rgb('#7d8a90'), NIGHT * 0.4 if g else 0.0)
    def stall(x, z, c, k=1):
        s.box(x, z, 1.3, 0.6, G + 0.5, G + 0.58, WOOD); [s.box(x + q * 0.55, z, 0.08, 0.5, G, G + 0.5, WOODD) for q in (-1, 1)]; [s.post(x + q * 0.6, z - 0.25, 0.03, G, G + 1.7, DARK) for q in (-1, 1)]; awning(s, x, 1.4, G + 1.45, c, z - 0.3, 0.85); things = ('#33383f', '#e8b83a', '#d8372f', '#f3ecdf', '#4fb8e8'); [s.box(x - 0.45 + i * 0.22, z + 0.05, 0.15, 0.2, G + 0.58, G + 0.7 + ((i + k) % 3) * 0.1, rgb(things[(i + k) % 5])) for i in range(5)]
    stall(-2.8, 1.7, PA[0]); stall(-0.9, 2.0, PA[2], 2)
    if l > 1: stall(1.0, 1.7, PA[1], 3); [s.box(3.5 + a, 1.0, 0.5, 0.45, G + b, G + b + 0.42, IR) for a, b in ((0, 0), (0.1, 0.43), (-0.05, 0.86))]; [s.box(3.5 + a, 1.24, 0.36, 0.03, G + b + 0.08, G + b + 0.34, rgb('#9fe0ff'), glow=NIGHT) for a, b in ((0, 0), (0.1, 0.43), (-0.05, 0.86))]      # old television sets
    if l > 2: stall(2.7, 2.1, PA[3], 4); s.box(-3.85, -0.6, 0.22, 2.0, G, 2.2, rgb('#b9b6ae')); [s.box(-3.98, -1.3 + i * 0.48, 0.03, 0.42, 0.5 + (i % 2) * 0.3, 1.4 + (i % 3) * 0.25, PA[i]) for i in range(4)]; [s.box(-3.72, -1.3 + i * 0.48, 0.03, 0.42, 0.4 + (i % 2) * 0.3, 1.5 + (i % 3) * 0.2, PA[(i + 3) % 6]) for i in range(4)]
    if l > 3: [s.bar((-3.8 + i * 1.27, 2.75 - 0.0 * i, 2.7), (-2.53 + i * 1.27, 2.75, 2.7), 0.03, 0.03, DARK) for i in range(6)]; [s.lamp(-3.6 + i * 0.6, 2.68, 2.7, 0.08, PA[i % 6]) for i in range(13)]; [s.post(q, 2.7, 0.04, G, 2.8, DARK) for q in (-3.85, 3.85)]
    if l > 4: x, y, r = 0, h + 2.3, 0.85; s.post(x, -1.2, 0.05, h + 1.1, y, DARK); ring = lambda a: [(x + math.cos(t) * math.cos(a) * r, y + math.sin(a) * r, -1.2 + math.sin(t) * math.cos(a) * r) for t in np.arange(10) * math.tau / 10]; R_ = [ring(a) for a in np.linspace(-1.45, 1.45, 8)]; [s.k.hull([[R_[j][i], R_[j][(i + 1) % 10], R_[j + 1][(i + 1) % 10], R_[j + 1][i]], [(x, y, -1.2)] * 3], (WHITE, rgb('#cfd8e8'), rgb('#a8b8d8'), rgb('#ffd8f0'))[(i * 3 + j) % 4], NIGHT if (i + j) % 3 == 0 else 0.0) for j in range(7) for i in range(10)]; s.box(0, f + 0.12, 3.0, 0.08, h - 0.32, h + 0.02, PA[0], glow=-2.5)
    return s
def lab_shanghai(l):
    s = Plot(); s.floor('#a9adb5'); BR, ST, IR = rgb('#7a6a62'), rgb('#e6ddcc'), rgb('#3a4152'); C = [rgb(c) for c in ('#d8503a', '#2f7fb8', '#e8a83a', '#4f9a6a', '#8a5fa8')]; n = (1, 2, 2, 3, 3)[l - 1]; h = G + n * 1.45 + 0.2; w = 3.8; x0 = -1.9
    s.box(x0, -0.9, w, 3.6, G, h, BR); s.box(x0, -0.9, w + 0.2, 3.8, h, h + 0.14, ST)
    for f in range(n):
        s.box(x0, -0.9, w + 0.1, 3.7, G + 1.4 + f * 1.45, G + 1.5 + f * 1.45, ST)
        for i in range(4): 
            if f or i not in (1, 2): pane(s, x0 - w / 2 + (i + 0.5) * w / 4, 0.9, 0, 1, 0.55, G + 0.35 + f * 1.45, G + 1.15 + f * 1.45, ST)
        for i in range(3): pane(s, x0 + w / 2, -2.1 + i * 1.2, 1, 0, 0.55, G + 0.35 + f * 1.45, G + 1.15 + f * 1.45, ST)
    s.box(x0, 0.94, 1.5, 0.08, G, G + 1.25, C[0]); [s.box(x0, 0.99, 1.4, 0.03, G + 0.1 + i * 0.22, G + 0.13 + i * 0.22, shade(C[0], 0.7)) for i in range(5)]
    s.box(x0, 0.99, 2.2, 0.08, h - 0.05, h + 0.6, IR); [s.box(x0 - 0.75 + i * 0.5, 1.05, 0.32, 0.03, h + 0.08, h + 0.45, GLOW if l < 4 else rgb('#19e3ff'), glow=-2.5) for i in range(4)]
    def box(x, z, y, c, turned=False):
        a = (0.95, 2.1) if turned else (2.1, 0.95); s.box(x, z, *a, y, y + 0.9, c); s.box(x, z, a[0] + 0.04, a[1] + 0.04, y + 0.84, y + 0.92, shade(c, 0.75)); s.box(x, z, a[0] + 0.04, a[1] + 0.04, y, y + 0.07, shade(c, 0.75))
        for i in range(6): t = -0.85 + i * 0.34; s.box(x + (0 if turned else t), z + (t if turned else 0), *((a[0] + 0.05, 0.08) if turned else (0.08, a[1] + 0.05)), y + 0.1, y + 0.82, shade(c, 0.88))
    stack = [(1.9, -2.1, 0), (1.9, -1.0, 0), (1.6, -2.1, 1), (3.0, 1.3, 0), (2.0, -1.1, 1), (1.8, -2.0, 2), (0.5, 2.3, 0)]; [box(x, z, G + y * 0.92, C[i % 5], i == 3) for i, (x, z, y) in enumerate(stack[:l + 2])]
    crate(s, -3.5, 1.7, 0.6); crate(s, -3.4, 1.75, 0.42, G + 0.52); crate(s, -0.2, 1.7, 0.5)
    if l > 1:                                                                   # the crane on its legs
        x, t = 3.7, 4.6 + l * 0.3; [s.box(x, z, 0.16, 0.16, G, t, C[2]) for z in (-2.5, 0.2)]; s.box(x, -1.15, 0.2, 2.9, t, t + 0.2, C[2]); s.bar((x + 0.2, t + 0.35, -1.15), (0.4, t + 0.36, -1.15), 0.2, 0.22, C[2]); s.box(x, -1.15, 0.12, 0.12, t, t + 1.0, C[2]); s.bar((x, t + 1.0, -1.15), (1.0, t + 0.45, -1.15), 0.05, 0.05, IR); s.box(1.5, -1.15, 0.03, 0.03, t - 0.9, t + 0.3, IR); s.box(1.5, -1.15, 0.5, 0.5, t - 1.4, t - 0.9, C[l % 5]); s.box(x, -0.7, 0.5, 0.5, t - 0.6, t, ST)
    if l > 2: [s.box(x0 + 0.0, 0.95, 0.08, 0.05, G + 1.55, h - 0.2, C[2], glow=-2.5)]; lantern(s, x0 - 1.2, 1.35, 1.3, 0.9); lantern(s, x0 + 1.2, 1.35, 1.3, 0.9)
    if l > 3: s.post(x0 + 0.9, -1.8, 0.62, h + 0.7, h + 1.7, rgb('#9a6a42'), None, 10); s.post(x0 + 0.9, -1.8, 0.7, h + 1.7, h + 2.1, IR, 0.05, 10); [s.bar((x0 + 0.9 + a, h, -1.8 + b), (x0 + 0.9 + a * 0.8, h + 0.75, -1.8 + b * 0.8), 0.07, 0.07, IR) for a in (-0.45, 0.45) for b in (-0.4, 0.4)]
    if l > 4:                                                                   # a junk with red sails on the roof
        y = h + 0.3; x = x0 - 0.7; s.box(x, -0.5, 1.2, 0.5, y, y + 0.4, WOOD, 1.8, 0.7); s.box(x - 0.7, -0.5, 0.4, 0.7, y + 0.4, y + 0.7, WOODD); [(s.box(x + q, -0.5, 0.06, 0.06, y + 0.4, y + 1.9 - abs(q) * 0.5, WOODD), s.k.hull([[(x + q - 0.32, y + 0.6, -0.46 + e), (x + q + 0.3, y + 0.6, -0.46 + e), (x + q + 0.36, y + 1.7 - abs(q) * 0.5, -0.46 + e), (x + q - 0.2, y + 1.85 - abs(q) * 0.5, -0.46 + e)] for e in (0, 0.04)], C[0])) for q in (-0.45, 0.35)]; s.box(x0, -0.9, w + 0.24, 3.84, h + 0.02, h + 0.08, GOLD)
    return s

HALL = {'rome': hall_rome, 'paris': hall_paris, 'cairo': hall_cairo, 'kyoto': hall_kyoto, 'gastein': hall_gastein, 'berlin': hall_berlin, 'shanghai': hall_shanghai}
LAB = {'rome': (lab_rome, '#dfc38c'), 'paris': (lab_paris, '#d8d0be'), 'cairo': (lab_cairo, '#e2c48c'), 'kyoto': (lab_kyoto, '#d9d6cc'), 'gastein': (lab_gastein, '#b9b2a0'), 'berlin': (lab_berlin, '#bab2a4'), 'shanghai': (lab_shanghai, '#a9adb5')}

if __name__ == '__main__':
    F_ = 'data/halls.json'; J = json.load(open(F_)) if os.path.exists(F_) else {}
    for c in sys.argv[1:] or list(HALL):
        to = f'tools/raw/{c}/'; os.makedirs(to, exist_ok=True); make, col = LAB[c]; data = json.load(open(f'data/{c}.json', encoding='utf-8')); spots = [{k: data['plots'][i][k] for k in ('x', 'z', 'ry')} for i in PLOT[c]]
        inn = json.load(open(f'data/{c}_hotel.json', encoding='utf-8')) if os.path.exists(f'data/{c}_hotel.json') else {}
        for q in spots: assert all(q['x'] != o.get('x') for o in (data['service'], inn)), (c, 'something stands there already')
        size = {}
        for l in range(6):
            for n, s in (('hall', HALL[c](l) if l else None), ('lab', make(l) if l else site(c, col))):
                if s: s.k.save(f'{to}{n}_{l}.bin'); size[n, l] = len(s.k.v) // 3; v = np.array(s.k.v)[:, :3]; assert abs(v[:, 0]).max() < 4.75 and abs(v[:, 2]).max() < 3.6, (c, n, l, 'reaches over the edge of its plot', abs(v[:, 0]).max(), abs(v[:, 2]).max())
        J[c] = {'hall': spots[0], 'lab': spots[1]}
        print(c, 'triangles', {f'{n}_{l}': k for (n, l), k in size.items()})
    open(F_, 'w', newline='').write('{\n' + ',\n'.join(f' {json.dumps(k)}: {json.dumps(v)}' for k, v in J.items()) + '\n}\n')
