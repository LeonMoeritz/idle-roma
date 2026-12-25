"""The hotel of each city (scripts/game/hotel.gd): one house on an old plot, in the style of that city, one look for every star.
     Rome a palazzo with a loggia, Paris a grand hotel under zinc, Cairo a palace with a dome, Kyoto a ryokan with tiled eaves,
     Berlin an old tenement that begins as a hostel with paint on its walls.
     Bad Gastein has Haus Hirt: it is modelled with the sights (buildHirt in tools/web/js/gastein.js) and needs nothing from here.
   python tools/hotels.py [city ...]     writes
     tools/raw/<city>/hotel_0.bin          the building site, hotel_1..5.bin the hotel with so many stars
     tools/raw/<city>/lamps_hotel_1..5.f32 its light in the street
     data/<city>_hotel.json                where it stands, the way to its door, and "ways": from there to every other place in town
   Then tools/hotels.gd, which makes the models and takes the old houses off the plot. Run both again after the streets have changed.
   In the frame of the plot: x across, z to the street, as in tools/stations.py. A new city: a line in PLOT and in STYLE."""
import json, math, os, sys
import numpy as np
from queues import rgb, shade
from stations import Plot, site, jroof, lantern, lit, person, G, NIGHT, GLASS, WHITE, DARK, GOLD, GREY, WOOD, WOODD, BLACK

PLOT = {'rome': 2, 'paris': 0, 'cairo': 3, 'kyoto': 1, 'berlin': 1, 'shanghai': 2}       # which of the "plots": near the first sights, the front to the camera; not the one in tools/stations.py
NAME = {'rome': ('Hotel Aurora', '#ffd9a0', 'The key is as heavy as the breakfast is late.'), 'paris': ('Hôtel Étoile', '#ffe0b0', 'The lift holds one and a half guests.'),
        'cairo': ('Nile Palace', '#ffcf8a', 'Mint tea arrives before the luggage does.'), 'kyoto': ('Ryokan Tsuki', '#ffd2a0', 'Shoes stay at the door, worries too.'),
        'berlin': ('Hotel Kiez', '#ffd6a0', 'Check-out is at noon. For many that is early.'),
        'shanghai': ('Lotus Sky Hotel', '#7fe6ff', 'The lift has a pillow. It takes that long.')}
W, D, BACK = 7.0, 3.9, -0.75            # the house, and its middle; its front is at FRONT
FRONT = BACK + D / 2                    # 1.2
FACES = [(0, FRONT, 0, 1), (0, BACK - D / 2, 0, -1), (W / 2, BACK, 1, 0), (-W / 2, BACK, -1, 0)]

LETTERS = {'H': ('101', '101', '111', '101', '101'), 'O': ('111', '101', '101', '101', '111'), 'T': ('111', '010', '010', '010', '010'), 'E': ('111', '100', '110', '100', '111'), 'L': ('100', '100', '100', '100', '111')}
def sign(s, x, y, z, u, col, glow=NIGHT):
    """HOTEL, u = the size of one square of a letter; the letters are made of bars, not squares"""
    w = 19 * u
    for i, c in enumerate('HOTEL'):
        x0 = x - w / 2 + i * 4 * u; rows = LETTERS[c]
        for r, row in enumerate(rows):
            a = 0
            while a < 3:
                if row[a] == '0': a += 1; continue
                b = a
                while b < 3 and row[b] == '1': b += 1
                s.box(x0 + (a + b) / 2 * u, z, (b - a) * u, 0.06, y + (4 - r) * u, y + (5 - r) * u, col, glow=glow); a = b

def pane(s, x, z, nx, nz, w, y0, y1, frame, col=GLASS, bars=True):
    """A window on the wall whose outside is (nx, nz)"""
    a = lambda t, e: (t, e) if nz else (e, t); q = lambda o: (x + nx * o, z + nz * o)
    s.box(*q(0.02), *a(w + 0.14, 0.07), y0 - 0.07, y1 + 0.07, frame); s.box(*q(0.05), *a(w, 0.05), y0, y1, col, glow=lit())
    if bars: s.box(*q(0.075), *a(0.035, 0.03), y0, y1, frame); s.box(*q(0.075), *a(w, 0.03), y0 + (y1 - y0) * 0.62, y0 + (y1 - y0) * 0.62 + 0.035, frame)

def rows(s, y0, y1, make, front=5, side=3, skip=()):
    """make(x, z, nx, nz, i) at every window of one floor"""
    for x, z, nx, nz in FACES:
        n = front if nz else side; wide = (W if nz else D) / n
        for i in range(n):
            if nz == 1 and i in skip: continue
            t = (i + 0.5) * wide - (W if nz else D) / 2; make(x + (t if nz else 0), z + (0 if nz else t), nx, nz, i)

def rail(s, x, z, nx, nz, w, y, col, slab, deep=0.34, h=0.38):
    a = lambda t, e: (t, e) if nz else (e, t); q = lambda o: (x + nx * o, z + nz * o)
    s.box(*q(deep / 2), *a(w, deep), y - 0.09, y, slab); s.box(*q(deep - 0.02), *a(w, 0.04), y + h - 0.05, y + h, col)
    for i in range(int(w / 0.16) + 1): t = -w / 2 + 0.02 + i * (w - 0.04) / int(w / 0.16); s.box(q(deep - 0.02)[0] + (t if nz else 0), q(deep - 0.02)[1] + (0 if nz else t), 0.03, 0.03, y, y + h, col)
    for e in (-1, 1): s.box(q(deep / 2)[0] + (e * (w / 2 - 0.02) if nz else 0), q(deep / 2)[1] + (0 if nz else e * (w / 2 - 0.02)), *a(0.04, deep), y + h - 0.05, y + h, col)

def stars(s, x, y, z, n):
    """As many as it has, over the door"""
    for i in range(n):
        c = x + (i - (n - 1) / 2) * 0.24; P = [(c + math.sin(t) * r, y + math.cos(t) * r) for k in range(10) for t, r in ((k * math.pi / 5, 0.055 if k % 2 else 0.12),)]
        for k in range(10): a, b = P[k], P[(k + 1) % 10]; s.k.hull([[(c, y, z + 0.03), (*a, z + 0.03), (*b, z + 0.03)], [(c, y, z), (*a, z), (*b, z)]], GOLD, NIGHT)

def parasol(s, x, z, c, r=0.62, y=G):
    s.box(x, z, 0.5, 0.5, y + 0.5, y + 0.56, WHITE); s.post(x, z, 0.03, y, y + 1.55, WOODD, None, 5)
    for i in range(8):
        a, b = (((x + math.cos(t) * r), y + 1.35, (z + math.sin(t) * r)) for t in (i * math.tau / 8, (i + 1) * math.tau / 8)); s.k.hull([[a, b, (x, y + 1.7, z)], [a, b, (x, y + 1.38, z)]], c if i % 2 else WHITE)
    for q in (-0.42, 0.42): s.box(x + q, z, 0.24, 0.26, y + 0.24, y + 0.3, WOOD); [s.box(x + q + e, z, 0.04, 0.22, y, y + 0.24, WOODD) for e in (-0.08, 0.08)]

def door(s, x, w, y1, frame, leaf, z=FRONT):
    s.box(x, z + 0.03, w + 0.3, 0.1, G, y1 + 0.16, frame)
    for q in (-1, 1): s.box(x + q * w / 4, z + 0.09, w / 2 - 0.06, 0.05, G + 0.06, y1, leaf); s.box(x + q * w / 4, z + 0.115, w / 2 - 0.22, 0.03, G + 0.4, y1 - 0.12, rgb('#ffe2a8'), glow=lit()); s.box(x + q * 0.06, z + 0.14, 0.03, 0.04, G + 0.65, G + 0.95, GOLD)
    s.box(x, z + 0.34, w + 0.5, 0.55, G, G + 0.05, shade(frame, 0.85))

def awning(s, x, w, y, c, z=FRONT, deep=0.75, n=5):
    for i in range(n):
        a, b = x - w / 2 + i * w / n, x - w / 2 + (i + 1) * w / n; col = c if i % 2 == 0 else WHITE
        s.k.hull([[(a, y + 0.32, z), (b, y + 0.32, z), (b, y, z + deep), (a, y, z + deep)], [(a, y + 0.27, z), (b, y + 0.27, z), (b, y - 0.05, z + deep), (a, y - 0.05, z + deep)], [(a, y, z + deep), (b, y, z + deep), (b, y - 0.05, z + deep), (a, y - 0.05, z + deep)], [(a, y + 0.32, z), (a, y, z + deep), (a, y - 0.05, z + deep), (a, y + 0.27, z)], [(b, y + 0.32, z), (b, y, z + deep), (b, y - 0.05, z + deep), (b, y + 0.27, z)]], col)

def flag(s, x, y, z, cols):
    s.bar((x, y, z), (x, y + 0.75, z + 0.75), 0.05, 0.05, DARK)
    for i, c in enumerate(cols): s.box(x, z + 0.28 + i * 0.17, 0.03, 0.17, y - 0.1 + i * 0.1, y + 0.32 + i * 0.17, c)

def hip(s, y, h, col, over=0.35, left=0.42):
    """A low roof with four sides"""
    s.box(0, BACK, W + 2 * over, D + 2 * over, y, y + 0.1, shade(col, 0.8)); s.box(0, BACK, W + 2 * over, D + 2 * over, y + 0.1, y + h, col, W * left, 0.12); s.box(0, BACK, W * left + 0.1, 0.18, y + h - 0.05, y + h + 0.08, shade(col, 0.7))

F0, F = 1.7, 1.25              # how high the ground floor is, and the others
def rome(l):
    s = Plot(); s.floor('#e6d2aa'); n = (1, 2, 2, 3, 3)[l - 1]; W_, ST, R, SH = rgb('#f0b98a') if l < 3 else rgb('#eeb07c'), rgb('#f2e6cc'), rgb('#c8643c'), rgb('#4f7f5a'); top = G + F0 + n * F
    s.box(0, BACK, W, D, G, top, W_); s.box(0, BACK, W + 0.1, D + 0.1, G, G + F0 - 0.1, shade(ST, 0.96)); s.box(0, BACK, W + 0.24, D + 0.24, G + F0 - 0.1, G + F0 + 0.03, ST)
    for x in (-W / 2, W / 2):                                                  # corner stones
        for i in range(int((top - F0 - G) / 0.36)): s.box(x, FRONT, 0.34, 0.12, G + F0 + 0.06 + i * 0.36, G + F0 + 0.33 + i * 0.36, ST)
    def low(x, z, nx, nz, i):
        if nz == 1: s.arch(x, z + 0.05, 0.92, G + 0.35, G + 1.45, shade(ST, 0.86), 0.05, (0.36, 0.87)); s.arch(x, z + 0.09, 0.7, G + 0.42, G + 1.34, rgb('#6f8f9c'), 0.04, (0.36, 0.87))
        else: pane(s, x + nx * 0.05, z + nz * 0.05, nx, nz, 0.6, G + 0.6, G + 1.35, ST)
    rows(s, 0, 0, low, skip=(2,))
    for f in range(n):
        y = G + F0 + f * F
        def up(x, z, nx, nz, i, y=y, f=f):
            pane(s, x, z, nx, nz, 0.52, y + 0.28, y + 1.05, ST)
            for q in (-1, 1): t = q * 0.45; s.box(x + (t if nz else nx * 0.05), z + (t if nx else nz * 0.05), 0.24 if nz else 0.05, 0.05 if nz else 0.24, y + 0.24, y + 1.09, SH)
            if f == 0 and nz: s.box(x, z + nz * 0.08, 0.86, 0.18, y + 1.13, y + 1.2, ST)
            if l > 1 and nz == 1 and i in ((2,) if l == 2 else (1, 2, 3)) and f == (0 if l < 4 else i % 2): rail(s, x, z, nx, nz, 1.15, y + 0.12, DARK, ST)
            elif l > 2 and nz == 1: s.box(x, z + 0.14, 0.62, 0.18, y + 0.08, y + 0.22, rgb('#b5653a')); [s.k.ball(x - 0.2 + k * 0.2, y + 0.28, z + 0.15, 0.11, rgb(('#e2475c', '#5f9a48', '#ff8fae')[(k + i) % 3])) for k in range(3)]
        rows(s, 0, 0, up)
    s.box(0, BACK, W + 0.3, D + 0.3, top, top + 0.12, ST); door(s, 0, 1.0, 1.35, ST, rgb('#7a4a2c')); stars(s, 0, G + F0 + 0.14 if l < 2 else 1.72, FRONT + 0.14, l)
    if l < 4: hip(s, top + 0.12, 0.95, R); sign(s, 0, top - 0.06, FRONT + 0.34, 0.085, rgb('#fff0c8')) if l == 1 else None
    else:                                                                    # the loggia on the roof, open to the view, with a pergola beside it
        y = top + 0.12; s.box(0, BACK, W + 0.1, D + 0.1, y, y + 0.05, rgb('#d9a878'))
        for x, z, nx, nz in FACES: s.box(x, z, W + 0.1 if nz else 0.1, 0.1 if nz else D + 0.1, y + 0.3, y + 0.38, ST); [s.post(x + (t if nz else 0), z + (0 if nz else t), 0.05, y, y + 0.3, ST, 0.06, 6) for t in np.linspace(-(W if nz else D) / 2, (W if nz else D) / 2, 15 if nz else 9)]
        s.box(-1.3, BACK - 0.5, 3.6, 2.2, y, y + 1.4, W_)
        for i in range(4): s.arch(-2.65 + i * 0.9, BACK + 0.62, 0.66, y + 0.08, y + 1.22, rgb('#ffe2a8'), 0.05, (0.36, 0.87)); s.post(-3.1 + i * 0.9, BACK + 0.72, 0.07, y, y + 1.3, ST)
        s.box(-1.3, BACK - 0.45, 4.1, 2.8, y + 1.4, y + 1.5, shade(R, 0.8)); s.box(-1.3, BACK - 0.45, 4.1, 2.8, y + 1.5, y + 2.15, R, 1.6, 0.1)
        for x in (1.1, 3.0): s.post(x, BACK + 1.4, 0.06, y, y + 1.25, WHITE); s.post(x, BACK - 1.0, 0.06, y, y + 1.25, WHITE)
        for i in range(6): s.box(2.05, BACK - 1.0 + i * 0.48, 2.3, 0.07, y + 1.25, y + 1.33, WOOD); s.k.ball(1.3 + (i * 0.7) % 1.6, y + 1.38, BACK - 0.9 + i * 0.45, 0.2, rgb('#5f9a48' if i % 3 else '#d86aa8'), 0.7)
        sign(s, -1.3, y + 2.2, BACK - 0.4, 0.13, rgb('#fff0c8'))
    if 1 < l < 4: s.box(0, FRONT + 0.36, 2.1, 0.08, top + 0.1, top + 0.2, DARK); sign(s, 0, top + 0.2, FRONT + 0.36, 0.1, rgb('#fff0c8'))
    if l > 1: awning(s, 0, 1.7, 1.78, rgb('#c8433a'))
    for x in (-0.95, 0.95): s.pot(x, FRONT + 0.45, '#4f8f55')
    if l > 2: parasol(s, -2.6, 2.15, rgb('#c8433a')); parasol(s, 2.6, 2.15, rgb('#c8433a'))
    if l > 4:                                                                # cypresses, a carpet, flags and gold
        s.box(0, FRONT + 0.95, 0.9, 1.5, G, G + 0.06, rgb('#b8323c')); [flag(s, x, G + F0 + 0.4, FRONT + 0.1, (rgb('#3a8f52'), WHITE, rgb('#d8372f'))) for x in (-0.7, 0.7)]
        for x in (-3.75, 3.75): s.post(x, FRONT + 0.7, 0.16, G, G + 0.3, rgb('#b5653a'), 0.2); s.post(x, FRONT + 0.7, 0.22, G + 0.3, 2.5, rgb('#3f7a4a'), 0.03, 7)
        s.box(0, BACK, W + 0.34, D + 0.34, top + 0.02, top + 0.07, GOLD)
    return s

def paris(l):
    s = Plot(); s.floor('#d8d0be'); n = (1, 2, 3, 3, 4)[l - 1]; W_, ST, Z, IR = rgb('#f3e8d0'), rgb('#dccdac'), rgb('#6f83a3'), rgb('#33363f'); top = G + F0 + n * F
    s.box(0, BACK, W, D, G, top, W_); s.box(0, BACK, W + 0.1, D + 0.1, G, G + F0, ST)
    for i in range(3): s.box(0, BACK, W + 0.14, D + 0.14, G + 0.35 + i * 0.42, G + 0.38 + i * 0.42, shade(ST, 0.82))
    s.box(0, BACK, W + 0.26, D + 0.26, G + F0 - 0.05, G + F0 + 0.09, ST)
    rows(s, 0, 0, lambda x, z, nx, nz, i: pane(s, x + nx * 0.05, z + nz * 0.05, nx, nz, 0.8 if nz else 0.62, G + 0.35, G + 1.4, rgb('#2f5a48')), skip=(2,))
    for f in range(n):
        y = G + F0 + f * F; long = f == 0 and l > 1 or f == n - 1 and l > 3
        def up(x, z, nx, nz, i, y=y, long=long):
            pane(s, x, z, nx, nz, 0.5, y + 0.16, y + 1.05, WHITE)
            if nz == 1 and not long: rail(s, x, z, nx, nz, 0.74, y + 0.12, IR, ST, 0.16, 0.34)
            if nz: s.box(x, z + nz * 0.05, 0.8, 0.14, y + 1.1, y + 1.17, ST)
        rows(s, 0, 0, up)
        if long: rail(s, 0, FRONT, 0, 1, W - 0.1, y + 0.12, IR, ST, 0.36, 0.38)
    s.box(0, BACK, W + 0.36, D + 0.36, top, top + 0.16, ST); y = top + 0.16; s.box(0, BACK, W + 0.1, D + 0.1, y, y + 1.15, Z, W - 0.6, D - 0.7); s.box(0, BACK, W - 0.6, D - 0.7, y + 1.15, y + 1.45, shade(Z, 0.86), W - 1.7, 0.5)
    def dormer(x, z, nx, nz, i):
        x, z = x - nx * 0.28, z - nz * 0.28; a = (0.62, 0.6) if nz else (0.6, 0.62); s.box(x, z, *a, y + 0.1, y + 0.82, W_); pane(s, x + nx * 0.3, z + nz * 0.3, nx, nz, 0.36, y + 0.2, y + 0.72, WHITE, bars=False); s.box(x, z, a[0] + 0.14, a[1] + 0.14, y + 0.82, y + 1.0, Z, 0.16 if nz else a[0] + 0.14, a[1] + 0.14 if nz else 0.16)
    rows(s, 0, 0, dormer, 5, 2 if l > 1 else 1)
    for x in (-2.9, 2.9): s.box(x, BACK, 0.34, 0.9, y + 0.7, y + 1.9, ST); [s.post(x, BACK + q, 0.08, y + 1.9, y + 2.15, rgb('#c8643c')) for q in (-0.25, 0.05, 0.32)]
    door(s, 0, 1.0, 1.4, WHITE, rgb('#2f5a48')); stars(s, 0, 1.68, FRONT + 0.16, l)
    if l == 1: awning(s, 0, 1.6, 1.86, rgb('#b8323c'))
    else:                                                                    # the glass roof over the door, on iron
        s.box(0, FRONT + 0.5, 2.0, 0.95, 1.84, 1.9, rgb('#bfe0e8'), glow=NIGHT * 0.5); s.box(0, FRONT + 0.98, 2.06, 0.06, 1.8, 1.96, IR); [s.box(x, FRONT + 0.5, 0.05, 0.98, 1.82, 1.94, IR) for x in (-1.0, -0.5, 0, 0.5, 1.0)]
        for q in (-1.38, 1.38): awning(s, q * 1.55, 1.9, 1.52, rgb('#b8323c'), deep=0.6)
    s.box(0, FRONT + 0.2 + (0.3 if l > 1 else 0), 2.3, 0.05, top - 0.13 if l < 3 else top + 0.1, top + 0.02 if l < 3 else top + 0.2, IR); sign(s, 0, top + (0.02 if l < 3 else 0.2), FRONT + 0.2 + (0.3 if l > 1 else 0), 0.1, rgb('#fff0c8'))
    for x in (-1.0, 1.0): s.post(x, FRONT + 0.5, 0.2, G, G + 0.34, rgb('#33507f'), 0.24, 4); s.k.ball(x, G + 0.62, FRONT + 0.5, 0.32, rgb('#3f7a4a'))
    if l > 2: parasol(s, -2.6, 2.2, rgb('#b8323c')); parasol(s, 2.6, 2.2, rgb('#b8323c'))
    if l > 3:                                                                # round corners with little domes
        for x in (-W / 2, W / 2):
            s.post(x, FRONT, 0.52, G, top + 0.3, W_, None, 10); s.post(x, FRONT, 0.6, top + 0.3, top + 0.44, ST, None, 10); s.dome(x, FRONT, 0.56, top + 0.44, Z, 1.5); s.post(x, FRONT, 0.03, top + 1.0, top + 1.75, GOLD)
            for f in range(n + 1): b = G + (0.4 if f == 0 else F0 + (f - 1) * F + 0.2); s.window(x, FRONT + 0.5, 0.3, b, b + 0.8, WHITE)
    if l > 4: s.box(0, FRONT + 0.95, 0.9, 1.5, G, G + 0.06, rgb('#b8323c')); s.box(0, BACK, W - 1.6, 0.12, y + 1.45, y + 1.6, GOLD); [flag(s, x, G + F0 + 0.62, FRONT + 0.2, (rgb('#2456b0'), WHITE, rgb('#d8372f'))) for x in (-0.8, 0.8)]
    return s

def cairo(l):
    s = Plot(); s.floor('#ead2a4'); n = (1, 1, 2, 2, 3)[l - 1]; W_, ST, T, B = rgb('#f3dcae'), rgb('#fff3d8'), rgb('#2f9c94'), rgb('#7a4e30'); top = G + F0 + n * F
    s.box(0, BACK, W, D, G, top, W_)
    for y in np.arange(G + 0.5, top - 0.2, 0.62): s.box(0, BACK, W + 0.03, D + 0.03, y, y + 0.14, rgb('#e6bd86'))             # striped stone
    s.box(0, BACK, W + 0.2, D + 0.2, G + F0 - 0.06, G + F0 + 0.06, ST)
    def low(x, z, nx, nz, i):
        if nz == 1: s.arch(x, z, 0.98, G, G + 1.52, ST, 0.07); s.arch(x, z + 0.07, 0.76, G + 0.1, G + 1.38, rgb('#5a4632'), 0.03); s.arch(x, z + 0.1, 0.6, G + 0.5, G + 1.25, rgb('#ffd890'), 0.02)
        else: pane(s, x, z, nx, nz, 0.5, G + 0.5, G + 1.3, T)
    rows(s, 0, 0, low, skip=(2,))
    for f in range(n):
        y = G + F0 + f * F
        def up(x, z, nx, nz, i, y=y, f=f):
            if nz == 1 and (i + f) % 2 == 0 and l > 1:                     # a bay of turned wood
                s.box(x, z + 0.2, 0.82, 0.42, y + 0.2, y + 1.06, B); s.box(x, z + 0.2, 0.94, 0.54, y + 1.06, y + 1.16, shade(B, 0.8), 0.7, 0.3); s.box(x, z + 0.2, 0.7, 0.34, y + 0.06, y + 0.2, shade(B, 0.8), 0.9, 0.5)
                for k in range(3): s.box(x - 0.25 + k * 0.25, z + 0.42, 0.17, 0.03, y + 0.36, y + 0.95, rgb('#ffd890'), glow=lit())
            elif nz == 1: s.arch(x, z, 0.62, y + 0.14, y + 1.12, ST, 0.05); s.arch(x, z + 0.05, 0.46, y + 0.2, y + 1.02, rgb('#4f7f92'), 0.03)
            else: pane(s, x, z, nx, nz, 0.46, y + 0.25, y + 1.0, ST)
        rows(s, 0, 0, up)
    s.box(0, BACK, W + 0.24, D + 0.24, top, top + 0.12, ST); y = top + 0.12; s.box(0, BACK, W, D, y, y + 0.03, rgb('#d9b582'))
    for x, z, nx, nz in FACES:                                               # battlements
        for t in np.linspace(-(W if nz else D) / 2 + 0.2, (W if nz else D) / 2 - 0.2, 13 if nz else 7): s.box(x + (t if nz else 0), z + (0 if nz else t), 0.3 if nz else 0.12, 0.12 if nz else 0.3, y, y + 0.36, W_, 0.08 if nz else 0.12, 0.12 if nz else 0.08)
    s.box(0, FRONT + 0.04, 1.7, 0.3, G, G + F0 + 0.35, ST); s.arch(0, FRONT + 0.19, 1.3, G, G + 1.75, T, 0.05); s.arch(0, FRONT + 0.24, 1.0, G, G + 1.55, rgb('#6b4028'), 0.04); [s.box(q * 0.2, FRONT + 0.29, 0.26, 0.03, G + 0.3, G + 1.0, rgb('#ffd890'), glow=lit()) for q in (-1, 1)]; stars(s, 0, G + F0 + 0.16, FRONT + 0.2, l)
    if l > 1: s.box(0, BACK - 0.2, 2.5, 2.5, y, y + 0.6, W_); s.box(0, BACK - 0.2, 2.6, 2.6, y + 0.6, y + 0.72, ST); s.dome(0, BACK - 0.2, 1.12, y + 0.72, T if l > 2 else W_, 1.15, 12); s.post(0, BACK - 0.2, 0.03, y + 1.9, y + 2.5, GOLD); sign(s, 0, y + 0.02, BACK + 1.12, 0.11, rgb('#fff0c8'))
    else: s.box(0, FRONT + 0.06, 1.9, 0.05, y + 0.28, y + 0.36, B); sign(s, 0, y + 0.36, FRONT + 0.06, 0.09, rgb('#fff0c8'))
    if l > 2: [(awning(s, x, 1.5, 1.6, T, deep=0.6), parasol(s, x, 2.2, T)) for x in (-2.45, 2.45)]
    if l > 3:                                                                # corner towers with domes of their own
        for x in (-W / 2 + 0.35, W / 2 - 0.35): s.box(x, FRONT - 0.2, 0.96, 0.96, G, y + 0.9, W_); s.box(x, FRONT - 0.2, 1.08, 1.08, y + 0.9, y + 1.02, ST); s.dome(x, FRONT - 0.2, 0.46, y + 1.02, T, 1.25, 8); s.post(x, FRONT - 0.2, 0.025, y + 1.5, y + 2.0, GOLD); [s.arch(x, FRONT + 0.28, 0.42, b, b + 0.8, rgb('#ffd890'), 0.04) for b in np.arange(G + 0.55, y + 0.1, F)]
    def palm(x, z, h):
        s.post(x, z, 0.1, G, h, rgb('#9a7348'), 0.07, 6)
        for i in range(7): t = i * math.tau / 7; a, b, c = (x, h, z), (x + math.cos(t) * 0.45, h + 0.2, z + math.sin(t) * 0.45), (x + math.cos(t) * 0.85, h - 0.18, z + math.sin(t) * 0.85); s.bar(a, b, 0.2, 0.05, rgb('#4f9a4c')); s.bar(b, c, 0.14, 0.04, rgb('#5fae55'))
    if l > 1: palm(-3.8, 2.2, 2.3); palm(3.8, 2.2, 2.5)
    for x in (-1.2, 1.2): s.pot(x, FRONT + 0.45, '#5f9a48', '#2f9c94')
    if l > 4: s.box(0, FRONT + 1.0, 0.95, 1.4, G, G + 0.06, rgb('#b8323c')); s.box(0, BACK, W + 0.28, D + 0.28, top + 0.03, top + 0.08, GOLD); [s.lamp(x, 1.5, FRONT + 0.4, 0.14, rgb('#ffcf6a')) for x in (-0.95, 0.95)]
    return s

def kyoto(l):
    s = Plot(); s.floor('#d9d6cc'); n = (1, 1, 2, 2, 3)[l - 1]; PL, WD, PA, TI = rgb('#fbf6ea'), rgb('#6b4a38') if l < 3 else rgb('#5a3a2c'), rgb('#fbeec8'), rgb('#4d566a'); y, w, d = G, 7.0, 3.7; H = (1.75, 1.35, 1.3, 1.25)
    def skirt(y, w, d, over):                                                # the eaves between two floors
        s.box(0, BACK, w + 2 * over, d + 2 * over, y, y + 0.08, shade(TI, 0.8)); s.box(0, BACK, w + 2 * over, d + 2 * over, y + 0.08, y + 0.42, TI, w - 0.5, d - 0.5)
    for f in range(n + 1):
        h = H[f]; s.box(0, BACK, w, d, y, y + h, PL); front = BACK + d / 2; k = 7 if f == 0 else 6
        for z, q in ((front, 1), (BACK - d / 2, -1)):
            for i in range(k + 1): s.box(-w / 2 + i * w / k, z, 0.13, 0.13, y, y + h, WD)
            s.box(0, z, w, 0.12, y + h - 0.32, y + h - 0.22, WD); s.box(0, z, w, 0.12, y + 0.02, y + (0.36 if f else 0.42), WD)
            for i in range(k):
                x = -w / 2 + (i + 0.5) * w / k
                if q == 1 and f == 0 and i == k // 2: continue
                s.box(x, z + q * 0.04, w / k - 0.18, 0.05, y + (0.4 if f else 0.46), y + h - 0.36, PA, glow=lit()); s.box(x, z + q * 0.07, 0.035, 0.03, y + 0.42, y + h - 0.36, WD); s.box(x, z + q * 0.07, w / k - 0.18, 0.03, y + h * 0.58, y + h * 0.58 + 0.03, WD)
        for x, q in ((w / 2, 1), (-w / 2, -1)):
            for i in range(4): s.box(x, BACK - d / 2 + i * d / 3, 0.13, 0.13, y, y + h, WD)
            s.box(x, BACK, 0.12, d, y + h - 0.32, y + h - 0.22, WD); s.box(x, BACK, 0.12, d, y + 0.02, y + 0.36, WD)
            for i in range(3): s.box(x + q * 0.04, BACK - d / 2 + (i + 0.5) * d / 3, 0.05, 0.7, y + 0.46, y + h - 0.4, PA, glow=lit())
        if f and l > 1:                                                      # a gallery with a red rail
            z = front + 0.26; c = rgb('#c8433a') if l > 3 else WD; s.box(0, front + 0.14, w, 0.3, y - 0.02, y + 0.05, WOOD); s.box(0, z, w, 0.05, y + 0.36, y + 0.41, c); [s.box(-w / 2 + i * w / 12, z, 0.05, 0.05, y + 0.05, y + 0.38, c) for i in range(13)]
        y += h
        if f < n: skirt(y, w, d, 0.42); y += 0.34; w -= 0.75; d -= 0.4
    jroof(s, 0, BACK, w + 0.35, d + 0.35, y, 1.15)
    if l > 2: [s.box(x, BACK, 0.12, 0.3, y + 1.15, y + 1.6, GOLD, 0.05, 0.1) for x in (-w * 0.41, w * 0.41)]
    s.box(0, FRONT, 0.9, 0.1, G, 1.45, rgb('#ffe2a8'), glow=lit()); [s.box(q * 0.23, FRONT + 0.03, 0.4, 0.05, G, 1.4, WD) for q in (-1, 1)]; [s.box(q * 0.23, FRONT + 0.06, 0.28, 0.03, G + 0.25, 1.3, PA, glow=lit()) for q in (-1, 1)]
    s.box(0, FRONT + 0.55, 1.9, 1.0, 1.72, 1.8, WD); s.box(0, FRONT + 0.5, 2.2, 1.35, 1.8, 2.25, TI, 1.9, 0.08); [s.box(q * 0.85, FRONT + 0.95, 0.12, 0.12, G, 1.72, WD) for q in (-1, 1)]         # the porch
    for i in range(4): s.box(-0.54 + i * 0.36, FRONT + 0.98, 0.33, 0.04, 1.32, 1.7, rgb('#33507f') if l < 4 else rgb('#7d2f86'))
    stars(s, 0, 1.52, FRONT + 1.02, l); s.box(-1.75, FRONT + 0.75, 0.1, 0.1, G, 2.1, WD); s.box(-1.75, FRONT + 0.75, 1.2, 0.09, 1.55, 2.1, WD); sign(s, -1.75, 1.67, FRONT + 0.82, 0.056, rgb('#fff0c8'))
    for i in range(3): s.box(0, 2.3 + i * 0.25, 0.8, 0.2, G, G + 0.03, GREY)
    lantern(s, -0.85, 1.1, FRONT + 1.1); lantern(s, 0.85, 1.1, FRONT + 1.1)
    def pine(x, z, k): s.post(x, z, 0.08 * k, G, 0.9 * k, WOODD, 0.05, 5); [s.k.ball(x + a * k, b * k, z + c * k, r * k, rgb(q), 0.45) for a, b, c, r, q in ((-0.2, 0.85, 0.05, 0.42, '#3f7a4a'), (0.24, 1.2, 0, 0.36, '#4f8f55'), (0, 1.5, 0, 0.26, '#3f7a4a'))]
    pine(3.3, 2.2, 1.0)
    if l > 1: s.k.ball(2.5, G + 0.12, 2.3, 0.3, GREY, 0.7); s.k.ball(2.15, G + 0.08, 2.5, 0.2, shade(GREY, 0.85), 0.7); pine(-3.6, 2.3, 0.8)
    if l > 2:                                                                # a warm bath under the sky, in stone
        s.post(-2.7, 2.35, 0.55, G, G + 0.2, shade(GREY, 0.8), 0.5, 9); s.post(-2.7, 2.35, 0.4, G + 0.2, G + 0.22, rgb('#7fc8d8'), None, 9); s.post(2.0, 1.75, 0.09, G, 0.55, GREY); s.box(2.0, 1.75, 0.3, 0.3, 0.55, 0.85, rgb('#ffe2a8'), glow=NIGHT); s.box(2.0, 1.75, 0.5, 0.5, 0.85, 1.1, GREY, 0.08, 0.08)
    if l > 3: [lantern(s, x, 1.3, FRONT + 0.4, 0.8) for x in (-2.9, -2.4, 2.0, 2.6, 3.2)]
    if l > 4: s.box(0, 2.4, 0.95, 0.9, G + 0.03, G + 0.06, rgb('#b8323c')); s.box(0, BACK + (d + 0.35) / 2 + 0.2, 0.9, 0.06, y + 0.12, y + 0.5, GOLD, 0.1)
    return s

def berlin(l):
    s = Plot(); s.floor('#a8a192'); n = (2, 2, 3, 3, 4)[l - 1]; W_, ST, R, FR = rgb(('#a59b89', '#b9a680', '#b9a680', '#c4ae80', '#cbb486')[l - 1]), rgb('#cfc6b2'), rgb('#7d5044'), rgb('#4a4d52'); top = G + F0 + n * F
    s.box(0, BACK, W, D, G, top, W_); s.box(0, BACK, W + 0.1, D + 0.1, G, G + F0 - 0.08, rgb('#8d8474')); s.box(0, BACK, W + 0.24, D + 0.24, G + F0 - 0.08, G + F0 + 0.04, ST)
    rows(s, 0, 0, lambda x, z, nx, nz, i: pane(s, x + nx * 0.05, z + nz * 0.05, nx, nz, 0.84 if nz else 0.6, G + 0.45, G + 1.38, FR), skip=(2,))
    for f in range(n):
        y = G + F0 + f * F
        def up(x, z, nx, nz, i, y=y, f=f):
            pane(s, x, z, nx, nz, 0.5, y + 0.2, y + 1.0, ST)
            if nz: s.box(x, z + nz * 0.07, 0.82, 0.16, y + 1.06, y + 1.13, ST)
            if nz == 1 and i in (0, 4) and l > 1: rail(s, x, z, nx, nz, 1.05, y + 0.1, FR, ST)
        rows(s, 0, 0, up)
    if l < 4:                                                                # plaster has come off here and there: brick, in steps
        for x, y, w in ((-1.45, G + F0 + 0.42, 0.36), (1.42, G + F0 + F + 0.5, 0.3), (2.12, G + F0 + 0.75, 0.24)):
            for k, e in enumerate((0.7, 1.0, 0.8, 0.5)): s.box(x + (k % 2) * 0.05, FRONT + 0.012, w * e, 0.02, y + k * 0.1, y + k * 0.1 + 0.09, rgb(('#94604e', '#85503f')[k % 2]))
    if l < 5:                                                                # paint by night, less of it with every star
        for x, c in ((-2.75, '#d8453c'), (2.7, '#2f7ac0'), (1.35, '#e0a51e'))[:max(1, 4 - l)]:
            for k in range(4): h = 0.26 + 0.07 * (k % 2); s.box(x - 0.42 + k * 0.28, FRONT + 0.115, 0.27, 0.03, G + 0.06, G + 0.12 + h, DARK); s.box(x - 0.42 + k * 0.28, FRONT + 0.135, 0.17, 0.03, G + 0.1, G + 0.07 + h, rgb(c))
    s.box(0, BACK, W + 0.34, D + 0.34, top, top + 0.14, ST); y = top + 0.14; s.box(0, BACK, W + 0.1, D + 0.1, y, y + 1.0, R, W - 0.8, D - 0.9); s.box(0, BACK, W - 0.8, D - 0.9, y + 1.0, y + 1.08, rgb('#66676c'))
    def dormer(x, z, nx, nz, i):
        x, z = x - nx * 0.28, z - nz * 0.28; a = (0.62, 0.6) if nz else (0.6, 0.62); s.box(x, z, *a, y + 0.1, y + 0.78, W_); pane(s, x + nx * 0.3, z + nz * 0.3, nx, nz, 0.36, y + 0.2, y + 0.68, ST, bars=False); s.box(x, z, a[0] + 0.14, a[1] + 0.14, y + 0.78, y + 0.86, rgb('#66676c'))
    if l > 1: rows(s, 0, 0, dormer, 5, 1)
    for x in (-2.5, 2.3): s.box(x, BACK - 0.4, 0.4, 0.8, y + 0.8, y + 1.75, rgb('#8a5646')); s.box(x, BACK - 0.4, 0.5, 0.9, y + 1.75, y + 1.83, rgb('#6f6a63'))
    door(s, 0, 1.0, 1.36, ST, rgb('#4f5f52')); stars(s, 0, 1.7 if l > 1 else G + F0 + 0.16, FRONT + 0.16, l)
    if l > 1: awning(s, 0, 1.7, 1.86, rgb('#a83a34'))
    s.box(0, FRONT + 0.34, 2.1, 0.06, top - 0.1, top - 0.02, DARK); sign(s, 0, top - 0.02, FRONT + 0.34, 0.1, rgb('#ff8f7a'))
    for i, (x, c) in enumerate(((-1.75, '#3f6272'), (-1.45, '#a83a34'), (1.6, '#4a6650'))[:3 if l < 4 else 2]):      # bikes against the wall
        for q in (-0.24, 0.24): s.k.hull([[(x + q + math.cos(t) * 0.17, G + 0.18 + math.sin(t) * 0.17, FRONT + 0.5 + i * 0.1 + e) for t in np.arange(8) * math.tau / 8] for e in (0.0, 0.03)], DARK)
        s.bar((x - 0.24, G + 0.2, FRONT + 0.51 + i * 0.1), (x + 0.16, G + 0.46, FRONT + 0.51 + i * 0.1), 0.035, 0.035, rgb(c)); s.bar((x + 0.24, G + 0.2, FRONT + 0.51 + i * 0.1), (x + 0.14, G + 0.55, FRONT + 0.51 + i * 0.1), 0.035, 0.035, rgb(c))
    if l > 2: parasol(s, -2.7, 2.2, rgb('#b08a3a')); parasol(s, 2.7, 2.2, rgb('#b08a3a'))
    if l > 3:                                                                # a bar on the roof, with bulbs on a wire
        q = y + 1.08; [s.post(x, BACK + z, 0.035, q, q + 1.1, FR) for x in (-1.6, 1.5) for z in (-0.9, 0.9)]; s.box(0, BACK - 0.7, 1.7, 0.4, q, q + 0.45, WOOD)
        for z in (-0.9, 0.9): [s.k.ball(x, q + 1.05 - 0.18 * (1 - (x / 1.55) ** 2), BACK + z, 0.05, rgb('#ffe0a0')) for x in np.linspace(-1.4, 1.3, 8)]
        for z in (-0.9, 0.9): s.box(-0.05, BACK + z, 3.0, 0.02, q + 0.5, q + 0.54, FR)
    if l > 4: s.box(0, FRONT + 0.95, 0.9, 1.5, G, G + 0.06, rgb('#a83a34')); s.box(0, BACK, W + 0.38, D + 0.38, top + 0.03, top + 0.08, GOLD); [flag(s, x, G + F0 + 0.5, FRONT + 0.1, (DARK, rgb('#c8372f'), rgb('#e0a92e'))) for x in (-0.8, 0.8)]
    return s

def shanghai(l):                          # a slim tower that grows with its stars, a sky garden halfway, a crown of light
    s = Plot(); s.floor('#a9adb5'); ST, SD, GL, W = rgb('#dfe4e9'), rgb('#3a4152'), rgb('#4f7fa6'), rgb('#f4f7f9'); CY, PK, AM = rgb('#19e3ff'), rgb('#ff2f8e'), rgb('#ffb01f'); SH = -2.5; n = (3, 5, 7, 9, 11)[l - 1]; w, d = W_HK, 3.5; y = 1.95
    s.box(0, BACK, W_, D, G, 1.75, ST); s.box(0, BACK, W_ + 0.3, D + 0.3, 1.75, 1.95, W); s.box(0, FRONT + 0.16, W_ + 0.3, 0.05, 1.78, 1.88, CY, glow=SH)
    for i in range(6): x = -2.9 + i * 1.16; s.box(x, FRONT + 0.02, 0.98, 0.05, 0.25, 1.55, GLASS, glow=lit())
    s.box(0, FRONT + 0.06, 1.3, 0.08, G, 1.6, SD); s.box(0, FRONT + 0.11, 1.1, 0.04, G + 0.02, 1.5, rgb('#ffe2a8'), glow=lit()); s.box(0, FRONT + 0.75, 2.4, 1.3, 1.62, 1.75, W); [s.box(q * 1.05, FRONT + 1.25, 0.08, 0.08, G, 1.62, SD) for q in (-1, 1)]; s.box(0, FRONT + 1.41, 2.4, 0.04, 1.63, 1.73, PK, glow=SH)
    garden = n // 2
    for f in range(n):
        if f == garden and l > 1:                                             # the sky garden: open on all sides, green
            for q in (-1, 1):
                for r in (-1, 1): s.box(q * (w / 2 - 0.15), BACK + r * (d / 2 - 0.15), 0.18, 0.18, y, y + 0.9, SD)
            s.box(0, BACK, w * 0.4, d * 0.5, y, y + 0.9, ST); [s.k.ball(-w / 2 + 0.4 + i * (w - 0.8) / 5, y + 0.25, BACK + d / 2 - 0.35, 0.27, rgb('#e884c0' if i % 3 == 1 else '#5fae55'), 0.85) for i in range(6)]; [s.k.ball(w / 2 - 0.35, y + 0.25, BACK - d / 2 + 0.5 + i * 0.8, 0.25, rgb('#79c25f'), 0.85) for i in range(3)]; s.box(0, BACK, w + 0.1, d + 0.1, y + 0.9, y + 1.02, W); y += 1.02; continue
        s.box(0, BACK, w, d, y, y + 0.92, GL)
        for i in range(5): x = -w / 2 + (i + 0.5) * w / 5; s.box(x, BACK + d / 2 + 0.01, w / 5 - 0.1, 0.04, y + 0.12, y + 0.78, GLASS, glow=lit())
        for i in range(4): z = BACK - d / 2 + (i + 0.5) * d / 4; s.box(w / 2 + 0.01, z, 0.04, d / 4 - 0.1, y + 0.12, y + 0.78, GLASS, glow=lit())
        s.box(0, BACK, w + 0.12, d + 0.12, y + 0.86, y + 0.96, W); y += 0.96
    for q, r in ((-1, 1), (1, 1), (1, -1)): s.box(q * (w / 2 + 0.05), BACK + r * (d / 2 + 0.05), 0.09, 0.09, 1.95, y, (CY, PK, AM, CY, PK)[l - 1], glow=SH)
    if l > 2: s.box(0, BACK, w * 0.78, d * 0.78, y, y + 0.7, ST); s.box(0, BACK, w * 0.8, d * 0.8, y + 0.2, y + 0.5, AM, glow=SH); y += 0.7
    s.box(0, BACK + 0.2, 2.6, 0.12, y + 0.1, y + 0.9, SD); sign(s, 0, y + 0.3, BACK + 0.3, 0.075, rgb('#ffe9b0')); [s.box(q, BACK + 0.1, 0.08, 0.2, y, y + 0.2, SD) for q in (-1, 1)]
    if l > 3: s.post(1.2, BACK - 0.6, 0.06, y, y + 2.4, GREY, 0.02, 6); s.box(1.2, BACK - 0.6, 0.14, 0.14, y + 2.4, y + 2.54, rgb('#ff4a3a'), glow=SH)
    stars(s, 0, 1.36, FRONT + 1.44, l)
    for q in (-2.9, 2.9): s.box(q, 2.2, 1.1, 0.5, G, 0.42, rgb('#8d929c')); [s.k.ball(q + i * 0.35, 0.6, 2.2, 0.26, rgb('#e884c0' if i == 0 else '#5fae55'), 0.85) for i in (-1, 0, 1)]
    if l > 4: s.box(0, 2.3, 0.95, 1.2, G + 0.03, G + 0.06, rgb('#b8323c'))
    return s

W_, W_HK = W, 4.4
STYLE = {'rome': (rome, '#e6d2aa'), 'paris': (paris, '#d8d0be'), 'cairo': (cairo, '#ead2a4'), 'kyoto': (kyoto, '#d9d6cc'), 'berlin': (berlin, '#bab2a4'), 'shanghai': (shanghai, '#a9adb5')}

# ---- its light in the street, added to that of the town (scripts/night.gd) ----
def lamps(city, data, plot, l):
    L = data['lamps']; S, k = L['S'], int(11 / L['S']); c, s = math.cos(plot['ry']), math.sin(plot['ry']); place = lambda x, z: (plot['x'] + c * x + s * z, plot['z'] - s * x + c * z)
    cx, cz = place(0, 3); px, pz = int((cx - L['x0']) / S) - k, int((cz - L['z0']) / S) - k; n = 2 * k + 1; q = [int(px), int(pz), n, n]; assert px >= 0 and pz >= 0 and px + n <= L['w'] and pz + n <= L['h'], 'the light of the hotel leaves the map'
    i, j = np.meshgrid(np.arange(n), np.arange(n)); X, Z = (i + px + .5) * S + L['x0'], (j + pz + .5) * S + L['z0']; sum_ = np.zeros((n, n)); most = np.clip(1 - np.hypot(X - cx, Z - cz) / 11, 0, 1)
    for x, z, p in [(0, 2.6, 1.0)] + ([(-2.6, 2.4, .6), (2.6, 2.4, .6)] if l > 1 else []): a, b = place(x, z); sum_ += p * np.exp(-((X - a) ** 2 + (Z - b) ** 2) / 7.0)
    warm = np.array([1.0, .62, .28]) * (.22 + .07 * l); (sum_[:, :, None] * most[:, :, None] * warm).astype(np.float32).tofile(f'tools/raw/{city}/lamps_hotel_{l}.f32'); return q

# ---- the ways from there to every other place, over the same map as tools/routes.gd ----
def ways(city, data, spot, me=('t:hotel', 'x:hotel'), more={}):
    """me: the names of the spot, more: further places to go to (tools/rooftop.py)"""
    T = json.load(open(f'data/{city}_streets.json')); g = data['grid']; W_, H, S, X0, Z0 = int(g['W']), int(g['H']), g['S'], g['X0'], g['Z0']
    ok = np.frombuffer(open(f'data/{city}_walk.bin', 'rb').read(), np.uint8)[:W_ * H].copy()
    def mark(runs, kind):
        for i in range(0, len(runs), 2): ok[int(runs[i]):int(runs[i]) + int(runs[i + 1])] = kind
    mark(T['cells'], 0); mark(T['paved'], 1); [mark(q, 3) for q in T['stripes']]; ok = ok.reshape(H, W_)
    def near(x, z):
        i, j = int((x - X0) // S), int((z - Z0) // S); b, a = np.mgrid[max(0, j - 24):min(H, j + 25), max(0, i - 24):min(W_, i + 25)]; k = ok[b, a]; far = np.hypot(X0 + (a + .5) * S - x, Z0 + (b + .5) * S - z) + np.where(k == 1, .2, 0) + np.where((k == 1) | (k == 2), 0, 1e9)
        q = np.unravel_index(far.argmin(), far.shape); return int(b[q]), int(a[q])
    if spot is None: return ok, lambda x, z: ok[int((z - Z0) // S), int((x - X0) // S)]
    cost = np.where(ok == 3, 2.4, np.where(ok == 1, 1.5, np.where(ok == 2, 1.0, 0))); a = near(*spot)
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import dijkstra
    ids = np.arange(H * W_).reshape(H, W_); P, Q, C = [], [], []
    for dj, di in ((0, 1), (1, 0), (1, 1), (1, -1)):
        cut = lambda m, j, i: m[max(0, j):H + min(0, j), max(0, i):W_ + min(0, i)]
        one, two, p, q = cut(cost, -dj, -di), cut(cost, dj, di), cut(ids, -dj, -di), cut(ids, dj, di); fine = (one > 0) & (two > 0)
        if dj and di: fine &= (cost.reshape(-1)[p + di] > 0) & (cost.reshape(-1)[p + W_] > 0)
        P.append(p[fine]); Q.append(q[fine]); C.append(((one + two) / 2 * math.hypot(dj, di))[fine])
    net = coo_matrix((np.concatenate(C), (np.concatenate(P), np.concatenate(Q))), (H * W_,) * 2).tocsr(); far, back = dijkstra(net, directed=False, indices=a[0] * W_ + a[1], return_predecessors=True)
    def corners(cells):
        out = [cells[0]]; i = 0
        while i < len(cells) - 1:
            j = i + 1; least = 2
            for q in range(i + 1, min(len(cells), i + 60)):
                a, b = cells[i], cells[q]; least = min(least, ok[a], ok[b]); k = max(1, math.ceil(math.hypot(a[0] - b[0], a[1] - b[1]) * S / .1))
                if all(ok[int(a[0] + .5 + (b[0] - a[0]) * u / k), int(a[1] + .5 + (b[1] - a[1]) * u / k)] >= least for u in range(k + 1)): j = q
                elif q - j > 8: break
            out.append(cells[j]); i = j
        return [(round(X0 + (c[1] + .5) * S, 2), round(Z0 + (c[0] + .5) * S, 2)) for c in out]
    parks = json.load(open(f'data/{city}_parks.json')) if os.path.exists(f'data/{city}_parks.json') else {}
    goals = {f't:{i}': s['tail'] for i, s in data['sites'].items()} | {f'x:{i}': s['stages'][1]['exit'] for i, s in data['sites'].items()} | {f'g:{i}': s[0] for i, s in data['starts'].items()} | {f'p:{i}': q['at'] for i, q in enumerate(parks.get('gates', []))} | more
    out = {}; none = []
    for name, p in goals.items():
        b = near(*p); k = b[0] * W_ + b[1]
        if not np.isfinite(far[k]): none.append(name); continue
        cells = []
        while k >= 0: cells.append((int(k // W_), int(k % W_))); k = back[k]
        q = corners(cells[::-1]); q[0] = tuple(round(v, 2) for v in spot); q[-1] = (round(p[0], 2), round(p[1], 2)); w = [[v for e in q for v in e]]
        for n in me: out[f'{n}>{name}'] = w
    assert not none, (city, 'no way to', none); return out, near

if __name__ == '__main__':
    for c in sys.argv[1:] or list(STYLE):
        if c not in STYLE: continue
        to = f'tools/raw/{c}/'; os.makedirs(to, exist_ok=True); make, col = STYLE[c]; data = json.load(open(f'data/{c}.json', encoding='utf-8')); plot = {k: data['plots'][PLOT[c]][k] for k in ('x', 'z', 'ry')}
        assert plot != {k: data['service'][k] for k in plot}, 'the city service stands there'
        size = {}; cs, sn = math.cos(plot['ry']), math.sin(plot['ry']); place = lambda x, z: [round(plot['x'] + cs * x + sn * z, 3), round(plot['z'] - sn * x + cs * z, 3)]
        stages = [{'h': 1.8, 'jets': [], 'flames': [], 'spin': []}]
        for l in range(6):
            s = make(l) if l else site(c, col); s.k.save(f'{to}hotel_{l}.bin'); size[l] = len(s.k.v) // 3
            if l: stages.append({'h': round(float(max(v[1] for v in s.k.v)), 2), 'jets': [], 'flames': [], 'spin': [], 'halos': [], 'patch': lamps(c, data, plot, l)})
        kind = ways(c, data, None)[1]; z = next(z for z in np.arange(3.0, 6, .05) if all(kind(*place(0, z + e)) in (1, 2) for e in (0, .15, .3))); spot = place(0, z + .15); all_, near = ways(c, data, spot)      # where the pavement begins
        for q in stages[1:]: q['exit'] = spot
        name, glow, fact = NAME[c]
        out = {'id': 'hotel', 'name': name, 'the': name, 'fact': fact, 'glow': glow, **plot, 'w': 8.3, 'd': 5.9, 'full': True, 'tail': spot, 'way': [v for x, z in ((0, z + .15), (0, 2.6), (0, 1.5)) for p in [place(x, z)] for v in (p[0], G + .02, p[1])], 'stages': stages, 'ways': all_}
        json.dump(out, open(f'data/{c}_hotel.json', 'w', encoding='utf-8', newline=''), ensure_ascii=False, separators=(',', ':'))
        print(c, 'triangles', size, 'heights', [q['h'] for q in stages], 'ways', len(all_))
