"""Builds the big city around the playable centre: simple low-poly houses, streets, parks, the river and the roads out
   of town. They stand right behind a ring avenue and dissolve into the haze (see lowpoly.gdshaderinc).
   python tools/outskirts.py [city ...]     reads data/<city>.json and writes
     tools/raw/<city>/around_*.bin   ground and houses, for tools/build_models.gd
     tools/raw/<city>/static*.what   what build_models.gd does with each triangle: 0 drop, 1 keep, 2 open country (paved near the border)
     tools/raw/<city>/edge.f32       distance to the border, where build_models.gd cuts the ground of the centre
     textures/<city>_edge.png        the same for the shader: grey 128 = on the border, one step = 1.5 metres
     data/<city>.json                "around" (where the houses stand), and trees and lamps out there
   python tools/outskirts.py again rome     the same without a fresh export: the centre stays as it is in models/ (tools/raw_again.gd), and so
     do the houses inside the border; more may join them where nobody walks. Only around_*, barrier_* and data/<city>.json are written"""
import hashlib, heapq, glob, json, math, os, random, shutil, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import alps as cliffs
import peak_tram, ridge_walk, ropeway, shapely, street_net, town_ground
from shapely.geometry import LineString, Point, Polygon, box as rect
from shapely.ops import unary_union
from scipy import ndimage
from scipy.interpolate import RegularGridInterpolator
from scipy.spatial import cKDTree
from street_net import soft
from heights import Hills

ROAD = (3.0, 2.1, 1.92)       # half widths of a street in town: pavement, kerb, carriageway (tools/web/js/streets.js)
HALF, OUT = 400.0, 1024      # all of this covers 800 x 800 metres
SEEN = 150                   # nothing is left to see this far behind the border
PAD = {'rome': 7, 'paris': 11, 'cairo': 11, 'kyoto': 11, 'gastein': 11, 'berlin': 11, 'hongkong': 11}   # from the edge of town to the border
STYLE = {   # colours of the ground as in the centre; roofs are tints; high = height of the walls
    'rome': dict(setts=['#8d858a', '#9b9397'], slabs=['#ead6b0', '#fdf3dd'], ground='#ecd3a4', kerb='#f6e8ca', tar='#958d92', edge='#c9ae86', near=['#d97a52', '#cd6845', '#e29a63', '#c96248'], lane='#b3a596', grass='#93c553', roofs=['#dc8253', '#cd6a44', '#e7a96a', '#c9654c', '#e39a72'], water='#3fb0b4', walls=['#ecd9b4', '#e2b98a', '#d99a78'], park=0.09, high=(3.4, 6.0), trees=[0, 0, 2]),
    'paris': dict(ground='#c8bda9', kerb='#c8bda9', tar='#7c7e80', edge='#e3dccc', near=['#93a5be', '#8799b5', '#a0aec4'], lane='#aeaba6', grass='#8fc256', roofs=['#8294ac', '#6f809b', '#93a1b4', '#8a90a8', '#a3adb8'], water='#4f9fb6', walls=['#e8decd', '#ded2bf', '#efe7da'], park=0.10, high=(4.2, 5.8), trees=[0, 0, 1]),
    'cairo': dict(setts=['#97887f', '#ab9c95'], slabs=['#ecd2a0', '#fdf2d8'], ground='#f0d7a6', kerb='#f8e6c2', tar='#a1928c', edge='#c79f68', lane='#c4ad8a', grass='#dcc18c', dry=True, roofs=['#f6e6c2', '#ead2a4', '#e2bf98', '#f1dcb6', '#d8bd98'], water='#3a90bc', walls=['#e3c493', '#b9795a', '#efdcb4'], park=0.03, high=(3.0, 6.2), trees=[0, 0, 0]),
    'kyoto': dict(setts=['#7d7f8b', '#94969f'], slabs=['#d2cec0', '#f3f1ea'], ground='#e6e3d8', kerb='#e0dccf', tar='#878994', edge='#a5a294', near=['#5d6b85', '#69788f', '#667470'], lane='#aeada6', grass='#86bb55', roofs=['#62718a', '#74829a', '#6a7c7c', '#83786e', '#566379'], water='#5ab5a5', walls=['#f3ecdc', '#8d6a4c', '#e9dfc8'], park=0.17, high=(2.9, 3.9), trees=[0, 0, 1]),
    'hongkong': dict(setts=['#7b7e88', '#8f929c'], slabs=['#b5b9c0', '#d6d9de'], ground='#a9adb5', kerb='#ced2d8', tar='#74777f', edge='#8d929b', near=['#8f949c', '#7f8690', '#9aa1ab'], lane='#9b9fa8', grass='#76b653', roofs=['#8f949c', '#7f8690', '#a2a7af', '#868d99'], water='#3f93ab', walls=['#b9c2cc', '#c9c4ba', '#5d86a8'], park=0.2, high=(5.0, 14.0), trees=[0, 0, 1]),
    'gastein': dict(ground='#86c257', kerb='#d6cfbd', edge='#a39c8e', tar='#918b82', lane='#c9c4b0', grass='#7ab84e', roofs=['#8a6a54', '#a07658', '#74675e', '#97604a', '#b0875f'], walls=['#f3ead6', '#a8754a', '#8a5a38'], park=0, high=(3.4, 5.2), trees=[0], shore='#a9adb0', water='#3aada2'),
    'berlin': dict(setts=['#6d6e73', '#7f8185'], slabs=['#a8a192', '#c0b9ab'], ground='#b8b0a2', kerb='#bdb6a7', tar='#75777b', edge='#8f8879', near=['#94584a', '#83503f', '#a0664f', '#744640'], lane='#8f8b83', grass='#889e52', roofs=['#8e5344', '#7d4d40', '#9a6350', '#66676c', '#706761'], water='#4a7a73', walls=['#c0b089', '#a48c7a', '#aeada5'], park=0.13, high=(4.4, 6.0), trees=[0, 0, 1]),
}
ALPINE = {'gastein': 0.2}        # mountains instead of more city; how fast they fade compared with the city
SHORE, WATER = '#d8cba6', '#38c0f0'
def places_of(data):
    """The station and the airport reach over the border: middle, half width, half depth and turn of the ground they need"""
    out = []
    for t in data.get('transit', []):
        box = (0, -1.5, 15.5, 12) if t['kind'] == 'train' and not t.get('line') and not t.get('rail') else (-14, 16, 42, 24) if t['kind'] == 'plane' else None
        if box: c, s = math.cos(t['ry']), math.sin(t['ry']); out.append((t['x'] + box[0] * c + box[1] * s, t['z'] - box[0] * s + box[1] * c, box[2], box[3], c, s))
    return out
def in_place(q, x, z):   # how far outside of it, in its own frame
    a, b = x - q[0], z - q[1]; return abs(a * q[4] - b * q[5]) - q[2], abs(a * q[5] + b * q[4]) - q[3]

def under_planes(data, x, z):
    """Where planes come in and climb so low (scripts/flight.gd) that no house may stand there"""
    for t in data.get('transit', []):
        if t['kind'] == 'plane':
            c, s = math.cos(t['ry']), math.sin(t['ry']); a, b = x - t['x'], z - t['z']; u, v = a * c - b * s, a * s + b * c
            if 10 < u < 112 and abs(v - 27) < 10: return True
    return False

def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (1, 3, 5))

class Mesh:
    """Triangles in the raw format of tools/export.js: x y z, r g b, sway, glow, tag"""
    def __init__(self): self.v = []
    def tri(self, a, b, c, col, glow=0.0, tag=0.0):
        for p in (a, b, c): self.v.append((*p, *col, 0.0, glow, tag))
    def quad(self, a, b, c, d, col, glow=0.0, tag=0.0): self.tri(a, b, c, col, glow, tag); self.tri(a, c, d, col, glow, tag)
    def outward(self, middle):
        """Turns every triangle so that it faces away from the middle (a face the wrong way round gets striped shadows)"""
        for i in range(0, len(self.v), 3):
            a, b, c = (np.array(q[:3]) for q in self.v[i:i + 3])
            if np.dot(np.cross(b - a, c - a), (a + b + c) / 3 - middle) < 0: self.v[i + 1], self.v[i + 2] = self.v[i + 2], self.v[i + 1]
        return self
    def save(self, path):
        a = np.array(self.v, np.float32).ravel(); np.concatenate([[len(self.v)], a]).astype(np.float32).tofile(path)

def house(city, S, wall, windows):
    """A house of 1 x 1 x 1 metres, stretched to size later. Tag 1 = takes the colour of its roof."""
    m = Mesh(); own = Mesh(); R = random.Random(wall * 7 + 3); c = rgb(S['walls'][wall]); W = (1, 1, 1); dark = rgb('#5b4336' if city != 'paris' else '#4c5468')
    def box(x, z, y0, y1, x2=None, z2=None, col=c, tag=0.0):
        x2 = x if x2 is None else x2; z2 = z if z2 is None else z2
        A = [(-x, y0, -z), (x, y0, -z), (x, y0, z), (-x, y0, z)]; B = [(-x2, y1, -z2), (x2, y1, -z2), (x2, y1, z2), (-x2, y1, z2)]
        for i in range(4): j = (i + 1) % 4; m.quad(A[i], A[j], B[j], B[i], col, 0.0, tag)
        return B
    def bit(x, z, w, d, y0, y1, col, tag=0.0):
        A = [(x - w, z - d), (x + w, z - d), (x + w, z + d), (x - w, z + d)]; q = Mesh()
        for i in range(4): a, b = A[i], A[(i + 1) % 4]; q.quad((a[0], y0, a[1]), (b[0], y0, b[1]), (b[0], y1, b[1]), (a[0], y1, a[1]), col, 0.0, tag)
        q.quad(*[(a, y1, b) for a, b in A], col, 0.0, tag); own.v += q.outward(np.array([x, (y0 + y1) / 2 - (y1 - y0) * .01, z])).v
    def look(P, col, to, tag=0.0):               # a flat shape that is seen from the side of `to`
        a, b, c_ = (np.array(q) for q in P[:3]); P = P if np.dot(np.cross(b - a, c_ - a), to) > 0 else P[::-1]
        for i in range(1, len(P) - 1): own.tri(P[0], P[i], P[i + 1], col, 0.0, tag)
    if city == 'hongkong':                  # a tower: rows of windows right round, some of them lit, a flat roof with a line of light
        G_ = wall == 2; K_ = 9; box(0.5, 0.5, 0, 1); pane = rgb(('#54667c', '#5a6470', '#2f6f9c')[wall]); neon = rgb(('#19e3ff', '#ffb01f', '#ff2f8e')[wall])
        m.quad((-.5, 1, -.5), (.5, 1, -.5), (.5, 1, .5), (-.5, 1, .5), W, 0.0, 1.0)
        for side in range(4):
            face = lambda a0, a1, y0, y1, o, col, g=0.0: m.quad(*[((a, y, o), (o, y, -a), (-a, y, -o), (-o, y, a))[side] for a, y in ((a0, y0), (a1, y0), (a1, y1), (a0, y1))], col, g)
            cols = 1 if not windows else 3
            for i in range(K_):
                y = .08 + i * .1
                for j in range(cols): a = -.46 + j * .92 / cols; face(a + .02, a + .92 / cols - .02, y, y + (.075 if G_ else .058), .506, pane, -(.05 + .9 * R.random()))
            if windows: face(-.5, .5, 0, .055, .509, rgb('#ffdca0'), -.3); face(-.5, .5, .985, 1.0, .512, neon, -2.4)
        if windows: bit(-.15, -.12, .16, .14, 1, 1.05, rgb('#c6ced8')); bit(.24, .2, .09, .1, 1, 1.035, rgb('#d5d8dc')); bit(-.15, -.12, .008, .008, 1.05, 1.22, rgb('#c6ced8'))
        m.outward(np.array([0, .6, 0])); m.v += own.v; return m
    box(0.5, 0.5, 0, 1)
    if city == 'cairo':
        m.quad((-.46, .93, -.46), (.46, .93, -.46), (.46, .93, .46), (-.46, .93, .46), W, 0.0, 1.0)
        for x0, z0, x1, z1 in ((-.5, -.5, .5, -.46), (-.5, .46, .5, .5), (-.5, -.46, -.46, .46), (.46, -.46, .5, .46)): m.quad((x0, 1, z0), (x1, 1, z0), (x1, 1, z1), (x0, 1, z1), c)
        if wall == 1:     # a little room on the roof
            for a, b, d, e in (((-.3, -.3), (.1, -.3), (.1, .05), (-.3, .05)),):
                P = [a, b, d, e]
                bit(-.1, -.125, .2, .175, .93, 1.35, c); look([(x, 1.351, z) for x, z in P], W, (0, 1, 0), 1.0)
        def dish(x, z):                     # a satellite dish on every other roof, all of them look the same way
            u, n_, up = np.array([.8, 0, .6]), np.array([-.5, .6, .62]), np.array([.36, .8, -.48]); o = np.array([x, 1.13, z]); bit(x, z, .006, .006, .93, 1.12, rgb('#8a857c'))
            P = [tuple(o + (u * math.cos(q) * .06 + up * math.sin(q) * .085)) for q in (i * math.pi / 4 for i in range(8))]; look(P, rgb('#f1eee6'), n_); look([tuple(np.array(q) - n_ * .004) for q in P], rgb('#aaa59b'), -n_)
        if windows:
            if wall == 0:                   # the next floor has been begun: pillars with their iron, a pile of brick, a tank
                for x in (-.42, 0, .42):
                    for z in (-.42, .42): bit(x, z, .025, .028, .93, 1.24, rgb('#c4b9a6')); bit(x, z, .006, .007, 1.24, 1.36, rgb('#8a5a40')) if x else None
                bit(-.2, .1, .1, .07, .93, 1.05, rgb('#b9694a')); bit(.25, -.15, .07, .08, .97, 1.16, rgb('#d9dfe0')); dish(.3, .25)
            elif wall == 1: dish(.32, .1); dish(.3, .34); bit(-.12, -.12, .07, .08, 1.35, 1.52, rgb('#5a86a8'))      # a tank on the stairs
            else:                           # a tower for the pigeons, of wood and far too high, and the washing
                for x in (-.32, -.14):
                    for z in (-.32, -.12): bit(x, z, .008, .01, .93, 1.55, rgb('#7a5236'))
                bit(-.23, -.22, .12, .13, 1.3, 1.36, rgb('#8f6240')); bit(-.23, -.22, .12, .13, 1.55, 1.82, rgb('#a4744a')); bit(-.23, -.22, .14, .15, 1.82, 1.86, rgb('#cf4a33')); look([(-.108, 1.6, -.3), (-.108, 1.6, -.14), (-.108, 1.75, -.14), (-.108, 1.75, -.3)], rgb('#4a3222'), (1, 0, 0))
                for x in (.05, .42): bit(x, .28, .006, .007, .93, 1.2, rgb('#7a5236'))
                for i, col in enumerate(('#f4ead6', '#3d8fae', '#d9563f', '#f0c04a')): x = .09 + i * .085; q = lambda e: [(x, 1.04, e), (x + .065, 1.04, e), (x + .065, 1.19, e), (x, 1.19, e)]; look(q(.281), rgb(col), (0, 0, 1)); look(q(.279), rgb(col), (0, 0, -1))
                dish(.3, -.3)
            if wall == 1:                   # bare brick between the pillars and floors of concrete
                for y in (.47, .955): 
                    for i in range(4): p, q = [(-.504, -.504), (.504, -.504), (.504, .504), (-.504, .504)][i], [(.504, -.504), (.504, .504), (-.504, .504), (-.504, -.504)][i]; m.quad((p[0], y, p[1]), (q[0], y, q[1]), (q[0], y + .045, q[1]), (p[0], y + .045, p[1]), rgb('#cdbfa6'))
                for x in (-.47, .47):
                    for z in (-.505, .505): m.quad((x - .034, 0, z), (x + .034, 0, z), (x + .034, 1, z), (x - .034, 1, z), rgb('#cdbfa6'))
                    for z in (-.47, .47): q = .505 if x > 0 else -.505; m.quad((q, 0, z - .034), (q, 0, z + .034), (q, 1, z + .034), (q, 1, z - .034), rgb('#cdbfa6'))
    elif city == 'berlin' and wall == 2:        # a slab of the fifties and later: a flat roof with a rim, the lift on it, a stripe of colour up the stairs
        m.quad((-.47, .97, -.47), (.47, .97, -.47), (.47, .97, .47), (-.47, .97, .47), rgb('#b9b6ae'))
        for x0, z0, x1, z1 in ((-.51, -.51, .51, -.47), (-.51, .47, .51, .51), (-.51, -.47, -.47, .47), (.47, -.47, .51, .47)): m.quad((x0, 1.02, z0), (x1, 1.02, z0), (x1, 1.02, z1), (x0, 1.02, z1), W, 0.0, 1.0)
        box(0.51, 0.51, 0.93, 1.02, col=W, tag=1.0)
        if windows: bit(-.2, 0, .13, .16, .97, 1.17, rgb('#d5d3ca')); bit(.26, -.2, .008, .008, .97, 1.4, rgb('#8d9096')); [m.quad((x - .05, .1, z), (x + .05, .1, z), (x + .05, .93, z), (x - .05, .93, z), rgb('#b07a3a')) for x, z in ((-.5 + .06, .506), (.5 - .06, -.506))]
    elif city == 'paris':
        box(0.53, 0.53, 1, 1.3, 0.45, 0.41, (0.94, 0.95, 0.97), 1.0)      # steep below, almost level on top, as in town
        m.quad(*box(0.45, 0.41, 1.3, 1.39, 0.3, 0.06, W, 1.0), W, 0.0, 1.0)
        if windows:
            box(0.535, 0.535, 0.965, 1.0, col=rgb('#fdf6e4'))
            for s_ in (-1, 1):                                                 # the seams of the zinc
                for x in (-.4, -.14, .14, .4): m.quad(*[(x * k + d, y, s_ * z) for d, k, y, z in ((-.007, 1, 1.004, .531), (.007, 1, 1.004, .531), (.007, .9, 1.3, .415), (-.007, .9, 1.3, .415))], (0.8, 0.82, 0.86), 0.0, 1.0)
    else:
        o, h = (0.56, 1.42) if city == 'rome' else (0.58, 1.6) if city == 'kyoto' else (0.62, 1.75); ridge = o if wall == 1 or city in ('kyoto', 'gastein') else 0.2; e = 0.97
        a, b, d, f = (-o, e, -o), (o, e, -o), (o, e, o), (-o, e, o); p, q = (-ridge, h, 0), (ridge, h, 0)
        if windows and city in ('kyoto', 'rome'):      # rows of round tiles down the slopes: strips of the roof itself, for one that lay on top would throw a shadow on it
            rows = [-o + .06 + (2 * o - .12) * i / 8 for i in range(9)]; cuts = sorted({-o, o, -ridge, ridge, *(x + k for x in rows for k in (-.014, .014))})
            for l, r in zip(cuts, cuts[1:]):
                T_ = lambda x, s: (x, e + (h - e) * min(1.0, (o - abs(x)) / (o - ridge) if ridge < o else 1.0), s * o * (1 - min(1.0, (o - abs(x)) / (o - ridge) if ridge < o else 1.0))); mid = (l + r) / 2; t = 0.87 if any(abs(mid - x) < .0141 for x in rows) else 1.0
                for s in (-1, 1): m.quad((l, e, s * o), (r, e, s * o), T_(r, s), T_(l, s), (t, t, t), 0.0, 1.0)
        else: m.quad(a, b, q, p, W, 0.0, 1.0); m.quad(f, d, q, p, W, 0.0, 1.0)
        if ridge == o:
            for s in (-0.5, 0.5):               # the gable closes the roof right out at its edge, a board under each slope
                t = s * 2 * (o - .015); m.tri((t, e, -o + .02), (t, e, o - .02), (t, h - .02, 0), c)
                if windows: [m.quad((t + s * .01, e, k * (o - .01)), (t + s * .01, e, k * (o - .11)), (t + s * .01, h - .13, 0), (t + s * .01, h - .01, 0), rgb('#fdf3df' if city == 'rome' else '#5b3d2c')) for k in (-1, 1)]
        else: m.tri(b, d, q, W, 0.0, 1.0); m.tri(a, f, p, W, 0.0, 1.0)
        m.quad(a, b, d, f, (0.45, 0.42, 0.42))
    if windows:                                 # the near ones: a plinth, a door, chimneys and dormers, like the houses in town
        frame = rgb({'rome': '#fdf3df', 'berlin': '#cfc6b4', 'paris': '#fdf8ea', 'cairo': '#fdf1d8'}.get(city, '#7a5540')); foot = rgb({'rome': '#b07a5a', 'berlin': '#8b8171', 'paris': '#cbb892', 'cairo': '#cf9a5a'}.get(city, '#a9a89c'))
        for i in range(4): p, q = [(-.503, -.503), (.503, -.503), (.503, .503), (-.503, .503)][i], [(.503, -.503), (.503, .503), (-.503, .503), (-.503, -.503)][i]; m.quad((p[0], 0, p[1]), (q[0], 0, q[1]), (q[0], .1, q[1]), (p[0], .1, p[1]), foot)
        for a, b, y, col in ((.085, .511, .36, frame), (.06, .515, .32, rgb('#5b3d2c'))): m.quad((-a, 0, b), (a, 0, b), (a, y, b), (-a, y, b), col)
        if city == 'kyoto':                     # a townhouse: dark timber in front of the plaster, a lattice, curtains over the door, a lantern, a second small roof
            wood = rgb('#4f382b')
            for side in range(4):
                put = lambda a, y, o: ((a, y, o), (o, y, -a), (-a, y, -o), (-o, y, a))[side]; face = lambda a0, a1, y0, y1, o, col, tag=0.0: m.quad(put(a0, y0, o), put(a1, y0, o), put(a1, y1, o), put(a0, y1, o), col, 0.0, tag)
                for a in (-.485, -.165, .165, .485): face(a - .016, a + .016, 0, .97, .509, wood)
                face(-.5, .5, .49, .53, .511, wood); face(-.5, .5, .0, .16 if side else .1, .508, rgb('#6b4c38'))
            for a in (-.3, .32):                # lattices on both sides of the door
                m.quad((a - .15, .1, .508), (a + .15, .1, .508), (a + .15, .42, .508), (a - .15, .42, .508), rgb('#d9b98a'), -0.35)
                for i in range(6): b = a - .14 + i * .056; m.quad((b - .008, .1, .513), (b + .008, .1, .513), (b + .008, .42, .513), (b - .008, .42, .513), wood)
                m.quad((a - .1, .64, .508), (a + .1, .64, .508), (a + .1, .84, .508), (a - .1, .84, .508), rgb('#5b4336'), -0.4)      # upstairs a window with bars of clay
                for i in range(4): b = a - .066 + i * .044; m.quad((b - .009, .64, .513), (b + .009, .64, .513), (b + .009, .84, .513), (b - .009, .84, .513), rgb('#f3ecdc'))
            col = rgb(('#2f4f8a', '#b8372c', '#5a3d7a')[wall])
            for i in range(3): a = -.075 + i * .054; m.quad((a, .24, .522), (a + .048, .24, .522), (a + .048, .4, .522), (a, .4, .522), col)
            for z in (1, -1): m.quad((-.55, .5, .5 * z), (.55, .5, .5 * z), (.55, .43, .66 * z), (-.55, .43, .66 * z), rgb('#5d6a80')); m.quad((-.55, .495, .5 * z), (.55, .495, .5 * z), (.55, .425, .66 * z), (-.55, .425, .66 * z), rgb('#4a3a30'))
            q = Mesh()
            for i in range(6): a, b = i * math.pi / 3, (i + 1) * math.pi / 3; q.quad(*[(.13 + .022 * math.cos(t), y, .59 + .028 * math.sin(t)) for t, y in ((a, .27), (b, .27), (b, .38), (a, .38))], rgb('#ee5a44'), -0.8)
            own.v += q.outward(np.array([.13, .32, .59])).v; bit(0, 0, .59, .03, 1.58, 1.65, rgb('#3f4a5e'))
        elif wall != 1 and city != 'gastein':   # an awning over the shop
            col = rgb({'rome': ('#c8362f', '#3d7f8a'), 'berlin': ('#a83a34', '#4a6650'), 'paris': ('#d4303a', '#2c55b8'), 'cairo': ('#cf4a33', '#2fa8b8')}.get(city, ('#5d6a80', '#8a5a3c'))[wall // 2]); m.quad((-.44, .5, .505), (-.14, .5, .505), (-.14, .42, .62), (-.44, .42, .62), col); m.quad((.14, .5, .505), (.44, .5, .505), (.44, .42, .62), (.14, .42, .62), col)
        if city == 'paris':
            for z in (-.47, .47):
                for x in (-.27, .0, .27): bit(x, z * 0.93, .055, .045, 1.02, 1.25, frame); q = z * 0.93 + (.047 if z > 0 else -.047); m.quad((x - .035, 1.06, q), (x + .035, 1.06, q), (x + .035, 1.2, q), (x - .035, 1.2, q), dark, -0.5)
            bit(.47, 0, .028, .3, 1, 1.52, c)
            for z in (-.2, -.07, .07, .2): bit(.47, z, .016, .03, 1.52, 1.62, rgb('#c4623f'))
            for z, x in ((.506, .5), (-.506, .5)): m.quad((-x, .335, z), (x, .335, z), (x, .36, z), (-x, .36, z), frame)      # a ledge over the shops
        elif city == 'rome': bit(-.2 if wall else .22, .16, .035, .035, 1.15, 1.48, frame)
        if city == 'rome':                      # shutters of green wood, a ledge between the floors, washing across the back, flowers under a window
            green = rgb(('#4f7a56', '#7a5238', '#57808a')[wall])
            for u in (-1 / 3, 0, 1 / 3):
                for y0, y1 in ((.6, .82),) if u == 0 else ((.18, .4), (.6, .82)):
                    for e in (-1, 1): x = u + e * .118; look([(x - .026, y0 - .01, .512), (x + .026, y0 - .01, .512), (x + .026, y1 + .01, .512), (x - .026, y1 + .01, .512)], green, (0, 0, 1)); look([(x - .026, y0 - .01, -.512), (x + .026, y0 - .01, -.512), (x + .026, y1 + .01, -.512), (x - .026, y1 + .01, -.512)], green, (0, 0, -1))
            for i in range(4): p, q = [(-.506, -.506), (.506, -.506), (.506, .506), (-.506, .506)][i], [(.506, -.506), (.506, .506), (-.506, .506), (-.506, -.506)][i]; m.quad((p[0], .5, p[1]), (q[0], .5, q[1]), (q[0], .53, q[1]), (p[0], .53, p[1]), frame)
            bit(0, .53, .09, .025, .555, .59, rgb('#b8623c')); [bit(x, .535, .022, .022, .59, .63, rgb(col)) for x, col in ((-.06, '#e8475c'), (0, '#fbf0f0'), (.06, '#e8475c'))]
        elif city == 'gastein':                 # a balcony of carved wood right across, red geraniums on it, stone below and timber above
            wood = rgb(('#7a4c30', '#8f5c38', '#6b4229')[wall])
            for i in range(4): p, q = [(-.504, -.504), (.504, -.504), (.504, .504), (-.504, .504)][i], [(.504, -.504), (.504, .504), (-.504, .504), (-.504, -.504)][i]; m.quad((p[0], .54, p[1]), (q[0], .54, q[1]), (q[0], .97, q[1]), (p[0], .97, p[1]), wood) if wall == 0 else None
            bit(0, .575, .53, .075, .49, .52, wood); bit(0, .64, .53, .012, .52, .555, wood); bit(0, .64, .53, .016, .655, .68, wood)
            for i in range(12): bit(-.5 + i / 11, .64, .014, .009, .555, .655, wood)
            for i in range(7): bit(-.42 + i * .14, .66, .05, .03, .675, .715, rgb('#d8323f' if i % 3 else '#f6f0ee'))
            for x in (-.5, .5): bit(x, .625, .017, .02, .68, .96, wood)
        if city == 'berlin':                    # soot under the eaves, bare brick, and paint as high as an arm reaches
            for z in (1, -1):
                for i, x in enumerate((-.4, -.17, .15, .41)): look([(x - .05, .96, .503 * z), (x + .05, .96, .503 * z), (x + .012, .5 + .07 * i, .503 * z), (x - .02, .52 + .07 * i, .503 * z)], tuple(v * .8 for v in c), (0, 0, z))
                look([(.18, .44, .5035 * z), (.32, .41, .5035 * z), (.36, .5, .5035 * z), (.27, .57, .5035 * z), (.17, .53, .5035 * z)], rgb('#94553f'), (0, 0, z))
                for x, w, col in ((-.33, .1, ('#c2453c', '#3f7fae', '#c99a34')[wall]), (.3, .08, '#2b2b34')): look([(x - w, .03, .509 * z), (x + w, .035, .509 * z), (x + w * .9, .12, .509 * z), (x - w * .8, .13, .509 * z)], rgb('#26262e'), (0, 0, z)); look([(x - w * .85, .042, .513 * z), (x + w * .8, .046, .513 * z), (x + w * .72, .108, .513 * z), (x - w * .68, .116, .513 * z)], rgb(col), (0, 0, z))
        for side in range(4):
            if city == 'kyoto' and side == 0: continue
            n = 3 if side % 2 == 0 else 2
            for i in range(n):
                for y in ((0.13, 0.3), (0.42, 0.61), (0.7, 0.88)) if city == 'paris' else ((0.18, 0.4), (0.6, 0.82)) if S['high'][1] > 4 else ((0.6, 0.84),) if city == 'kyoto' else ((0.3, 0.7),):
                    u = (i + 0.5) / n - 0.5; k = 0.07 if n == 3 else 0.09; g = -(0.04 + 0.9 * R.random()); o = 0.507
                    P = [(u - k, y[0]), (u + k, y[0]), (u + k, y[1]), (u - k, y[1])]
                    if side < (2 if city == 'paris' else 3):                       # a pale frame round it
                        fr = [(u - k * 1.32, y[0] - 0.02), (u + k * 1.32, y[0] - 0.02), (u + k * 1.32, y[1] + 0.02), (u - k * 1.32, y[1] + 0.02)]; q = 0.504
                        m.quad(*[(a, b, q) if side == 0 else (q, b, a) if side == 1 else (a, b, -q) for a, b in fr], frame)
                    m.quad(*[(a, b, o) if side == 0 else (o, b, a) if side == 1 else (a, b, -o) if side == 2 else (-o, b, a) for a, b in P], dark, g)
    m.outward(np.array([0, 0.6, 0])); m.v += own.v; return m

def border(city, m, places, n=OUT // 4):
    """Distance to the border of the centre in metres, > 0 outside, for the middle of every pixel."""
    a = (np.arange(n) + 0.5) / n * 2 * HALF - HALF
    x, z = np.meshgrid(a, a)
    A, B, p = m['a'] + PAD[city], m['b'] + PAD[city], m.get('p', 2.8)
    t = np.linspace(0, 2 * math.pi, 361)[:-1]
    px = m['x'] + A * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / p); pz = m['z'] + B * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / p)
    d = np.full(x.shape, 1e9, np.float32)
    for i in range(len(t)):
        ax, az = px[i], pz[i]; bx, bz = px[(i + 1) % len(t)] - ax, pz[(i + 1) % len(t)] - az
        u = np.clip(((x - ax) * bx + (z - az) * bz) / (bx * bx + bz * bz + 1e-9), 0, 1)
        d = np.minimum(d, (x - ax - u * bx) ** 2 + (z - az - u * bz) ** 2)
    d = np.sqrt(d) * np.where((np.abs(x - m['x']) / A) ** p + (np.abs(z - m['z']) / B) ** p < 1, -1, 1)
    big = lambda q: np.asarray(Image.fromarray(q.astype(np.float32)).resize((OUT, OUT), Image.BICUBIC))   # it changes evenly, so a coarse grid will do
    d = big(d); a = (np.arange(OUT) + 0.5) / OUT * 2 * HALF - HALF; x, z = np.meshgrid(a, a)
    for q in places:
        r = 9; qx, qz = in_place(q, x, z); qx, qz = qx - 5 + r, qz - 5 + r
        e = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r
        k = 16; h = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - h * h * k / 4   # flows into the round border
    shapes = f'tools/raw/{city}/shapes.json'
    if city not in ALPINE and os.path.exists(shapes):      # a street of the town that leaves its round (tools/town_ground.py): the border keeps its distance from it
        t = np.linspace(0, math.tau, 181)[:-1]; round_ = Polygon(np.c_[m['x'] + m['a'] * np.sign(np.cos(t)) * np.abs(np.cos(t)) ** (2 / p), m['z'] + m['b'] * np.sign(np.sin(t)) * np.abs(np.sin(t)) ** (2 / p)])
        more = shapely.from_wkt(json.load(open(shapes))['town']).difference(round_.buffer(0.1))
        if more.area > 5:
            c = (np.arange(n) + 0.5) / n * 2 * HALF - HALF; X, Z = np.meshgrid(c, c); P = shapely.points(X, Z); e = shapely.distance(more, P) - PAD[city]; e = big(e)
            k = 8; h = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - h * h * k / 4
    return d

MOUNT = (21, 80, 4)              # the ski slope of tools/web/js/gastein.js: half its width, its length, where it starts behind the middle of the plot
def tuft():
    """Three bunches of long grass that sway in the wind"""
    m = Mesh(); R = random.Random(5); green = [rgb(c) for c in ('#5c9c3c', '#6fb048', '#a3d86e', '#539038')]
    for x, z, k in ((0, 0, 1.0), (0.62, 0.3, 0.7), (-0.35, 0.6, 0.8)):
        for i in range(5):
            a = i * 1.257 + R.random(); u, v = math.cos(a), math.sin(a); h = k * R.uniform(0.42, 0.68); lean = k * R.uniform(0.14, 0.34); w = 0.085 * k
            A, B, T = (x - v * w + u * .04, -0.03, z + u * w + v * .04), (x + v * w + u * .04, -0.03, z - u * w + v * .04), (x + u * lean, h, z + v * lean); c = green[i % 4]
            for q in ((A, B, T), (B, A, T)): m.v.extend((*p, *c, 0.09 if p is T else 0.0, 0.0, 0.0) for p in q)
    return m

def blossoms(petals):
    """A little patch of flowers between leaves"""
    m = Mesh(); R = random.Random(9); leaf = [rgb(c) for c in ('#5c9c3c', '#74b54c')]
    for i in range(8):
        a, r = i * 2.4, 0.22 + 0.27 * math.sqrt(i); x, z, h = math.cos(a) * r, math.sin(a) * r, R.uniform(0.24, 0.4); c = rgb(petals[i % len(petals)]); s = R.uniform(0.09, 0.13)
        P = [(x + math.cos(k * 1.571 + a) * s, h, z + math.sin(k * 1.571 + a) * s) for k in range(4)]
        for k in range(4): m.v.extend((*p, *c, 0.05, 0.0, 0.0) for p in (P[(k + 1) % 4], P[k], (x, h + 0.09, z)))
        u, v = math.cos(a + 1) * 0.1, math.sin(a + 1) * 0.1
        for q in (((x - u, 0, z - v), (x + u, 0, z + v), (x, h, z)), ((x + u, 0, z + v), (x - u, 0, z - v), (x, h, z))): m.tri(*q, leaf[i % 2])
    return m

def cow():
    m = Mesh(); hide, white, dark, pink = rgb('#9a5f3a'), rgb('#f6efe2'), rgb('#4a3428'), rgb('#e9b7a4')
    def b(x0, y0, z0, x1, y1, z1, c): m.v.extend(box((x0, y0, z0), (x1, y1, z1), c))
    b(-.3, .5, -.75, .3, 1.08, .55, hide); b(-.31, .5, -.2, .31, .9, .2, white); b(-.2, .7, .5, .2, 1.05, .85, hide); b(-.17, .38, .8, .17, .82, 1.12, hide); b(-.13, .34, 1.08, .13, .56, 1.2, pink); b(-.32, .74, .84, .32, .82, .92, hide); b(-.19, .82, .86, -.14, .97, .91, white); b(.14, .82, .86, .19, .97, .91, white)
    for x in (-.2, .2):
        for z in (-.6, .42): b(x - .08, 0, z - .08, x + .08, .52, z + .08, white if z > 0 else hide)
    b(-.12, .4, -.55, .12, .52, -.3, pink); b(-.03, .35, -.8, .03, 1.0, -.74, dark)
    return m

def glider(col):
    """A paraglider: a curved wing of cells, lines, and the pilot in the harness"""
    m = Mesh(); c = rgb(col); n = 9; P = lambda i, z: (3.1 * math.sin((i / n - .5) * 2.1), 4.1 + 1.25 * math.cos((i / n - .5) * 2.1) - 1.0 - (.12 if z else 0), (.75 if z else -.75) * (1 - .5 * abs(i / n - .5) ** 2 * 4 * .8))
    for i in range(n):
        q = c if i % 3 else rgb('#fffaf0'); a, b, d, e = P(i, 0), P(i + 1, 0), P(i + 1, 1), P(i, 1); lift = lambda p: (p[0], p[1] + .16, p[2] * .7)
        m.quad(a, e, d, b, q); m.quad(lift(a), lift(b), lift(d), lift(e), q); m.quad(e, lift(e), lift(d), d, q); m.quad(b, lift(b), lift(a), a, q)
    for i in (0, 3, 6, 9): p = P(i, 1); s = 1 if i > 4 else -1; m.quad((.2 * s, 1.1, 0), (.2 * s + .03, 1.1, 0), (p[0] + .03, p[1], p[2] * .3), (p[0], p[1], p[2] * .3), rgb('#5a6270'))
    for a, b, q in (((-.2, .45, -.25), (.2, 1.05, .15), rgb('#2b3350')), ((-.17, .4, .1), (.17, .6, .75), rgb('#3a4460')), ((-.16, 1.05, -.18), (.16, 1.38, .14), c)): m.v.extend(box(a, b, q))
    return m

CAVES = ((-106, -1), (106, 1))    # where the river of Bad Gastein comes out of the mountain and where it goes into it again: z, and which way into the mountain
def rise(t): return 0.5 * (t - 9 * (1 - math.exp(-t / 9))) if t > 0 else -0.3
FAR_END = -215                    # up to here cars drive on the road out of the valley
FALL_TOP, FALL_FOOT = 8.86, 7.1  # the lip of the rock in town (gastein.js): height of the water, metres behind the middle of the plot
class Brook:
    """The stream above the waterfall: it springs from a cave right above the rock in town, under a wall of the mountain (summit() in alps()), and drops once on its way to the lip."""
    def __init__(self, f):
        c, s = math.cos(f['ry']), math.sin(f['ry']); self.f = f; self.c, self.s = c, s
        P = [(f['x'] - FALL_FOOT * s, f['z'] - FALL_FOOT * c), (f['x'] - 11 * s, f['z'] - 11 * c), (24.0, -51.5), (26.3, -55.2)]
        for _ in range(3): P = [P[0]] + [(a[0] * k + b[0] * (1 - k), a[1] * k + b[1] * (1 - k)) for a, b in zip(P, P[1:]) for k in (0.75, 0.25)] + [P[-1]]
        L = [0]
        for a, b in zip(P, P[1:]): L.append(L[-1] + math.dist(a, b))
        self.long = L[-1]; self.t = np.arange(0, self.long, 0.8); self.x = np.interp(self.t, L, [p[0] for p in P]); self.z = np.interp(self.t, L, [p[1] for p in P])
        self.y = FALL_TOP + 0.05 * self.t + 1.7 * np.clip((self.t - 5.6) / 2.4, 0, 1)      # a pool behind the lip, one small fall, and the pool in front of the cave
        self.y = np.maximum.accumulate(self.y)
    def near(self, x, z):
        """distance to its middle, metres up from the lip, height of the water there"""
        d = np.hypot(self.x - x, self.z - z); i = int(d.argmin()); return float(d[i]), float(self.t[i]), float(self.y[i])
    def frame(self, x, z): a, b = x - self.f['x'], z - self.f['z']; return a * self.c - b * self.s, a * self.s + b * self.c       # as in gastein.js
    def width(self, t): return (1.3 + 0.3 * math.sin(t * 0.37) * min(1, t / 6))

def boulder(g, at, r, col, q):
    a0 = q.random() * 6; P = [(at[0] + r * q.uniform(0.8, 1.2) * math.cos(a0 + i * 1.2566), at[1] - 0.15, at[2] + r * q.uniform(0.8, 1.2) * math.sin(a0 + i * 1.2566)) for i in range(5)]
    T = [(at[0] + r * 0.55 * math.cos(a0 + i * 2.0944 + 0.4), at[1] + r * q.uniform(0.45, 0.7), at[2] + r * 0.55 * math.sin(a0 + i * 2.0944 + 0.4)) for i in range(3)]; near = lambda i: min(range(3), key=lambda k: math.dist(P[i], T[k]))
    g.tri(T[0], T[2], T[1], col)
    for i in range(5):
        j = (i + 1) % 5; a, b = near(i), near(j); g.tri(P[i], T[a], P[j], col)
        if a != b: g.tri(P[j], T[a], T[b], col)

def slope_frame(q, foot=None):
    """From the town to the frame of the ski slope: metres to its right, metres up the hill"""
    c, s = math.cos(q['ry']), math.sin(q['ry'])
    foot = MOUNT[2] if foot is None else foot
    return lambda x, z: ((x - q['x']) * c - (z - q['z']) * s, -foot - (x - q['x']) * s - (z - q['z']) * c)

def box(a, b, col, turn=0.0, at=(0, 0, 0)):
    x0, y0, z0 = a; x1, y1, z1 = b; m = Mesh(); P = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    for f in ((0, 1, 3, 2), (4, 5, 7, 6), (0, 1, 5, 4), (2, 3, 7, 6), (0, 2, 6, 4), (1, 3, 7, 5)): m.quad(*[P[i] for i in f], col)
    m.outward(np.array([(x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2])); c, s = math.cos(turn), math.sin(turn)
    m.v = [(p[0] * c + p[2] * s + at[0], p[1] + at[1], p[2] * c - p[0] * s + at[2], *p[3:]) for p in m.v]; return m.v

def street_lamp(city):
    """The lamp of the town (lamp() in tools/web/js/kit.js, that of Kyoto in kyoto.js), without the faces nobody sees"""
    v = []
    def drum(y0, y1, r0, r1, n, col, glow=0.0, lid=False, turn=0.0):
        m = Mesh(); P = [(math.cos(turn + i / n * math.tau), math.sin(turn + i / n * math.tau)) for i in range(n)]
        for (a, b), (c, d) in zip(P, P[1:] + P[:1]):
            m.quad((a * r0, y0, b * r0), (c * r0, y0, d * r0), (c * r1, y1, d * r1), (a * r1, y1, b * r1), col, glow)
            if lid: m.tri((0, y1, 0), (a * r1, y1, b * r1), (c * r1, y1, d * r1), col, glow)
        m.outward(np.array([0, (y0 + y1) / 2, 0])); v.extend(q for i in range(0, len(m.v), 3) for q in m.v[i:i + 3] if len({tuple(np.round(p[:3], 4)) for p in m.v[i:i + 3]}) == 3)
    if city == 'kyoto':
        wood, lit = rgb('#5f3d2c'), rgb('#ffe3a0'); R = math.sqrt(0.5)
        drum(0, 2.1, 0.07, 0.05, 5, wood); drum(1.5, 2.05, 0.36 * R, 0.36 * R, 4, lit, 0.7, False, math.pi / 4); drum(2.05, 2.13, 0.5 * R, 0.5 * R, 4, wood, 0, True, math.pi / 4); drum(2.12, 2.34, 0.4, 0.05, 4, rgb('#e0452f'), 0, True, math.pi / 4)
    else:
        iron = rgb('#3f4252'); drum(0, 0.45, 0.2, 0.08, 6, iron, 0, True); drum(0.3, 2.7, 0.07, 0.05, 5, iron); drum(2.7, 3.08, 0.13, 0.2, 6, rgb('#ffe9a3'), 0.8); drum(3.06, 3.26, 0.26, 0.03, 6, iron, 0, True)
    return v

def railway(D, raw, centre):
    """The line through the valley: one track, its crossings with barriers, a wire on masts and a tunnel at each end.
       centre(z, x) = where the middle of the street at crossing z passes x."""
    L = D['transit'][0]['line']; X, (n, s) = L['x'], L['portals']; v = []; g = Mesh(); add = lambda *q, **k: v.extend(box(*q, **k)); st, sd, sl = rgb('#a5a099'), rgb('#8d8983'), rgb('#c2bdb2')
    cross = L['cross']; near = lambda z, r: any(abs(z - c) < r for c in cross)
    flat = lambda x0, x1, z0, z1, y, col: g.quad((x0, y, z0), (x0, y, z1), (x1, y, z1), (x1, y, z0), col)
    ends = [n - 24] + [c + k for c in cross for k in (-5.6, 5.6)] + [s + 24]
    for a, b in zip(ends[::2], ends[1::2]):
        flat(X - 1.7, X + 1.7, a, b, 0.14, rgb('#a39c92'))
        for k in (-1, 1): g.tri((X + k * 1.7, 0.14, a), (X + k * 1.7, 0.14, b), (X + k * 2.4, -0.02, b), rgb('#968f86')); g.tri((X + k * 1.7, 0.14, a), (X + k * 2.4, -0.02, b), (X + k * 2.4, -0.02, a), rgb('#968f86'))
        z = a + 0.5
        while z < b - 0.3:
            for t in L['tracks']: flat(X + t - 1.25, X + t + 1.25, z, z + 0.42, 0.2, rgb('#6f594a'))
            z += 1.25
    for t in L['tracks']:
        for o in (-0.7, 0.7): add((X + t + o - 0.07, 0.1, n - 24), (X + t + o + 0.07, 0.31, s + 24), rgb('#757a86'))
    L['gates'] = []
    for c in cross:                              # wooden decking between the rails, and a barrier on both sides
        w = math.hypot(1, (centre(c, X + 2) - centre(c, X - 2)) / 4)
        for a, b in ((-2.0, -0.8), (-0.6, 0.6), (0.8, 2.0)):
            for i in range(3):
                x0, x1 = X + a + (b - a) * i / 3, X + a + (b - a) * (i + 1) / 3; z0, z1 = centre(c, x0), centre(c, x1)
                for q0, q1, col in ((-3.8, -2.2, '#cfcabb'), (-2.2, 2.2, '#918b82'), (2.2, 3.8, '#cfcabb')): g.quad((x0, 0.26, z0 + q0 * w), (x0, 0.26, z0 + q1 * w), (x1, 0.26, z1 + q1 * w), (x1, 0.26, z1 + q0 * w), rgb(col))
        for k in (-1, 1): L['gates'].append([X + k * 3.3, round(centre(c, X + k * 3.3) + k * 4.1, 2), 0 if k < 0 else 1])
    z = n + 7
    while z < s - 5:
        if not near(z, 7.5) and abs(z - L['stop']) > 13:
            add((X - 2.9, 0, z - 0.1), (X - 2.68, 5.6, z + 0.1), rgb('#7c8a86')); add((X - 2.8, 5.2, z - 0.06), (X + 0.5, 5.34, z + 0.06), rgb('#7c8a86'))
            for t in L['tracks']: add((X + t - 0.05, 4.75, z - 0.05), (X + t + 0.05, 5.2, z + 0.05), sl)
        z += 19
    for p, k in ((n, -1), (s, 1)): v.extend(mouth(X, p, k))      # k = the way into the mountain
    barriers(raw); a = np.array(v + g_up(g).v, np.float32).reshape(-1, 3, 9); return a

def mouth(X, p, k, W=4.4, H=6.5, R=2.5, up=2.4, high=2.3, seed=1):
    """The mouth of a tunnel at (X, p), k = the way into the mountain (1: along +z). W, H: half its front and how high that is, R: half the opening, up: where the arch begins, high: how far it goes up from there"""
    v = []; add = lambda *q, **k: v.extend(box(*q, **k)); st, sd, sl = rgb('#a5a099'), rgb('#8d8983'), rgb('#c2bdb2')
    N = 12; arch = [(-R * math.cos(i / N * math.pi), up + high * math.sin(i / N * math.pi)) for i in range(N + 1)]; m = Mesh()
    P = lambda x, y, d=0.0: (X + x, y, p + k * d)
    for (a, y0), (b, y1) in zip(arch, arch[1:]): m.quad(P(a, y0), P(b, y1), P(b, H), P(a, H), st)
    for e in (-1, 1): m.quad(P(e * R, 0), P(e * W, 0), P(e * W, H), P(e * R, H), st)
    m.outward(np.array([X, 3, p + k * 1e5]))
    ring = Mesh(); q = [(-R, 0)] + arch + [(R, 0)]; big = [(a * 1.17, y if i in (0, len(q) - 1) else up + (y - up) * 1.22) for i, (a, y) in enumerate(q)]
    for i in range(len(q) - 1): c = sl if i % 2 else sd; ring.quad(P(*q[i], -.3), P(*q[i + 1], -.3), P(*big[i + 1], -.3), P(*big[i], -.3), c); 
    ring.outward(np.array([X, 3, p + k * 1e5])); side = Mesh()
    for i in range(len(q) - 1): side.quad(P(*big[i], -.3), P(*big[i + 1], -.3), P(*big[i + 1]), P(*big[i]), sd)
    side.outward(np.array([X, 2, p]))
    tube = Mesh()
    for i in range(len(q) - 1):
        for a, b, c in ((-.3, 2, '#5d5953'), (2, 5, '#37343a'), (5, 8, '#1d1b22')): tube.quad(P(*q[i], a), P(*q[i + 1], a), P(*q[i + 1], b), P(*q[i], b), rgb(c))
    for i in range(1, len(q) - 1): tube.tri(P(*q[0], 8), P(*q[i], 8), P(*q[i + 1], 8), rgb('#1d1b22'))
    tube.outward(np.array([X, 2, p + k * 4])); tube.v = [w for i in range(0, len(tube.v), 3) for w in (tube.v[i], tube.v[i + 2], tube.v[i + 1])]
    for q_ in (m, ring, side, tube): v.extend(q_.v)
    for near_, deep, H_ in ((0.02, 3, H), (3, 10, up + high + 1.2)): zz = sorted((p + k * near_, p + k * deep)); add((X - W, -1, zz[0]), (X - R - 0.3, H_, zz[1]), sd); add((X + R + 0.3, -1, zz[0]), (X + W, H_, zz[1]), sd); add((X - W, up + high + 0.25, zz[0]), (X + W, H_, zz[1]), sd)
    zz = sorted((p - k * 0.45, p + k * 3.2)); add((X - W - 0.4, H, zz[0]), (X + W + 0.4, H + 0.55, zz[1]), sl); add((X - 1.4, up + high + 1, min(p - k * 0.25, p)), (X + 1.4, up + high + 2, max(p - k * 0.25, p)), sl)
    m = Mesh(); q = np.random.default_rng(seed); cliffs.collar(m, lambda a, y, d: (X + a, y, p + k * d), [(-W - 0.5, 0.0), (-W - 0.4, H * 0.55), (-W + 0.6, H + 0.2), (W - 0.6, H + 0.2), (W + 0.4, H * 0.55), (W + 0.5, 0.0)], q, 0.2, 1.6, 0.0, 1); v.extend(m.v)      # the rock it was driven into
    return v

BORE = dict(W=5.0, H=6.6, R=3.3, up=1.9, high=2.9)      # the tunnel through which the road comes into the valley of Bad Gastein: room for a street with both pavements
BORE_AT = -90                    # there (z) it begins
class Bore:
    """Where the road goes into the mountain. line: the way of the cars inside, which nobody sees"""
    def __init__(self, pts):
        i = next(i for i, p in enumerate(pts) if p[1] < BORE_AT); a, b = pts[i - 1], pts[i]; t = (a[1] - BORE_AT) / (a[1] - b[1]); l = math.dist(a, b)
        self.x, self.z = a[0] + (b[0] - a[0]) * t, BORE_AT; self.dx, self.dz = (b[0] - a[0]) / l, (b[1] - a[1]) / l; self.line = np.array([(self.x, self.z), *pts[i:]])
        self.line = np.concatenate([self.line[:-1] + (self.line[1:] - self.line[:-1]) * t for t in (0, 0.25, 0.5, 0.75)]); self.open = [*pts[:i], (self.x, self.z), (self.x + self.dx * 9, self.z + self.dz * 9)]
    def of(self, x, z):
        """metres into the mountain, metres beside the road (more than 0: away from the river)"""
        a, b = x - self.x, z - self.z; return a * self.dx + b * self.dz, -a * self.dz + b * self.dx
    def over(self, x, z): return float(np.hypot(self.line[:, 0] - x, self.line[:, 1] - z).min())
    def front(self):
        """What is built of stone there, with a lantern on each side"""
        v = mouth(0, 0, 1, **BORE)
        for e in (-1, 1): v += box((e * 4.75 - 0.16, 3.0, -0.75), (e * 4.75 + 0.16, 3.5, -0.43), rgb('#ffe9b0')) + box((e * 4.75 - 0.24, 3.5, -0.83), (e * 4.75 + 0.24, 3.62, -0.3), rgb('#2b3350')) + box((e * 4.75 - 0.05, 3.55, -0.5), (e * 4.75 + 0.05, 3.7, 0.1), rgb('#2b3350'))
        return [(self.x + q[0] * self.dz + q[2] * self.dx, q[1], self.z - q[0] * self.dx + q[2] * self.dz, *q[3:]) for q in v]
    def lights(self): return [[round(q, 3) for q in (self.x - e * 4.75 * self.dz - 0.6 * self.dx, 3.25, self.z + e * 4.75 * self.dx - 0.6 * self.dz, 0.85, 0.39, 0.095, 3.0)] for e in (-1, 1)]

def barriers(raw):
    """The arm and the post of a level crossing"""
    arm = Mesh()                                  # points along +z from its hinge
    for i in range(8): arm.v += box((-0.07, -0.07, i * 1.0), (0.07, 0.09, i + 1.0), rgb('#e5393f' if i % 2 else '#ffffff'))
    arm.v += box((-0.16, -0.18, -1.0), (0.16, 0.18, -0.2), rgb('#4a4f5c')); arm.save(raw + 'barrier_arm.bin')
    post = Mesh(); post.v = box((-0.22, 0, -0.22), (0.22, 1.3, 0.22), rgb('#dfe5ec')) + box((-0.3, 0, -0.3), (0.3, 0.25, 0.3), rgb('#8d8983')) + box((-0.08, 1.3, -0.08), (0.08, 2.5, 0.08), rgb('#dfe5ec')) + box((-0.12, 2.1, -0.5), (0.12, 2.5, 0.5), rgb('#3a3540'))
    for z in (-0.28, 0.28): post.v += [(*w[:6], 0.0, -1.6, 0.0) for w in box((-0.16, 2.2, z - 0.12), (0.16, 2.42, z + 0.12), rgb('#ff4a3c'))]
    def board(tilt, x0, x1, w, l, col, y=3.14):    # a flat board in the plane of the lights, leaning by tilt
        c, s_ = math.cos(tilt), math.sin(tilt)
        return [(p[0], y + p[1] * c - p[2] * s_, p[1] * s_ + p[2] * c, *p[3:]) for p in box((x0, -w / 2, -l / 2), (x1, w / 2, l / 2), col)]
    post.v += box((-0.05, 2.5, -0.05), (0.05, 3.12, 0.05), rgb('#dfe5ec'))   # the St Andrew's cross above the lights: red boards, white faces
    for i, t in enumerate((0.75, -0.75)):
        d = 0.012 * i
        post.v += board(t, -0.03 - d, 0.03 + d, 0.17, 1.15, rgb('#e5393f'))
        for e in (-1, 1): post.v += board(t, e * (0.031 + d), e * (0.036 + d), 0.1, 1.06, rgb('#ffffff'))
    post.save(raw + 'barrier_post.bin')

def away(t):
    """The frame of a terminus: from a point (metres behind it, metres to the side) to the town. Its tracks run off behind it, whichever way it looks."""
    s, c = math.sin(t['ry']), math.cos(t['ry']); return lambda a, b=0.0: (t['x'] - a * s + b * c, t['z'] - a * c - b * s)

def level_crossing(town_mesh, avenue, t, dist):
    """Where the tracks of a terminus go over the ring avenue: rails and sleepers in the open, planks between the rails on the street,
       a line to stop at and a barrier on both sides. Returns what stands up, and the gates. Built in the frame of the station (away() above), tracks at z = -5, 0 and 5."""
    A, sn, cs, x, z, g, there = away(t), math.sin(t['ry']), math.cos(t['ry']), 0.0, 0.0, Mesh(), dist
    avenue = [(-(p[0] - t['x']) * sn - (p[1] - t['z']) * cs, (p[0] - t['x']) * cs - (p[1] - t['z']) * sn) for p in avenue]; dist = lambda a, b: there(*A(a, b))
    turned = lambda v: [(*(q := A(p[0], p[2]))[:1], p[1], q[1], *p[3:]) for p in v]
    line = lambda o: LineString([(x, z + o), (x + 60, z + o)]); steel, plank, up = rgb('#6d6a78'), [rgb('#8a7568'), rgb('#7f6b60')], []
    ring_ = LineString([*avenue, avenue[0]]); walk = ring_.buffer(street_net.AVENUE[1]); gates = []; where = []
    for t in (-5, 0, 5):
        part = line(t).intersection(walk); a, b = part.bounds[0], part.bounds[2]; where.append((a, b)); n = round((b - a) / 0.62)
        for i in range(n):                       # planks across the track, a finger apart
            u, v = a + (b - a) * i / n, a + (b - a) * (i + 0.93) / n; g.quad((u, 0.15, z + t - 1.05), (v, 0.15, z + t - 1.05), (v, 0.15, z + t + 1.05), (u, 0.15, z + t + 1.05), plank[i % 2])
        for o in (-0.62, 0.62):
            up += box((a - 1.5, 0.02, z + t + o - 0.06), (b + 0.6, 0.185, z + t + o + 0.06), steel)
            for e in (-0.14, 0.14): g.quad((a, 0.156, z + t + o + e - 0.05), (b, 0.156, z + t + o + e - 0.05), (b, 0.156, z + t + o + e + 0.05), (a, 0.156, z + t + o + e + 0.05), rgb('#4e4a52'))      # the grooves for the wheels
        e = b + 0.6                              # behind it: sleepers, and rails into the haze
        while e < x + 110: g.quad((e, 0.05, z + t - 1), (e + 0.42, 0.05, z + t - 1), (e + 0.42, 0.05, z + t + 1), (e, 0.05, z + t + 1), rgb('#86604a')); e += 1.3
        for o in (-0.62, 0.62): up += box((b + 0.6, -0.1, z + t + o - 0.06), (x + 190, 0.16, z + t + o + 0.06), steel)
    for k in (-1, 1):                            # an arm from the outer kerb over the whole avenue, and a line on the road in front of it
        s = ring_.intersection(LineString([(x, z + k * 7.6), (x + 60, z + k * 7.6)])); s = ring_.project(s); p = ring_.interpolate(s); (ux, uz) = street_net.heading(ring_, s); nx, nz = -uz, ux
        if dist(p.x + nx, p.y + nz) < dist(p.x, p.y): nx, nz = -nx, -nz
        h = street_net.AVENUE[1] - 0.35; gates.append([round(v, 3) for v in (*A(p.x + nx * h, p.y + nz * h), math.atan2(nx * sn - nz * cs, nx * cs + nz * sn))])
        q = k if uz > 0 else -k; w = street_net.AVENUE[0] - 0.15; P = lambda a, b: (p.x + ux * a * q + nx * b, 0.142, p.y + uz * a * q + nz * b); g.quad(P(0.75, -w), P(1.1, -w), P(1.1, w), P(0.75, w), rgb('#fffaf0'))
    town_mesh.v += turned(g.v); return turned(up), {'gates': gates, 'from': round(min(a for a, b in where) - x, 2), 'to': round(max(b for a, b in where) - x, 2)}

def g_up(g): return g.outward(np.array([0, -1e6, 0]))

def clear_of_garage(D, hole, T):
    """A car park above the ground is open: no hillside inside it, nor on its drive and paving. The hill ends within its walls, so no gap shows beside them."""
    q = next((t for t in D.get('transit', []) if t.get('ramp', {}).get('house')), None)
    if not q or not hole: return T.reshape(-1, 9).tolist()
    c, s = math.cos(q['ry']), math.sin(q['ry']); a, b = q['w'] / 2 - 0.32, q['d'] / 2 - 0.27
    own = Polygon([(q['x'] + i * c + j * s, q['z'] - i * s + j * c) for i, j in ((-a, -b), (a, -b), (a, b + 0.27), (-a, b + 0.27))])
    room = unary_union([own, *(Polygon(h).buffer(0.01) for h in hole[1:])]); x0, z0, x1, z1 = room.bounds; P = T[:, :, [0, 2]]
    near = (P[:, :, 0].min(1) < x1) & (P[:, :, 0].max(1) > x0) & (P[:, :, 1].min(1) < z1) & (P[:, :, 1].max(1) > z0); out = []
    for t in T[near]:
        A = Polygon(t[:, [0, 2]]).buffer(0) if abs((t[1, 0] - t[0, 0]) * (t[2, 2] - t[0, 2]) - (t[2, 0] - t[0, 0]) * (t[1, 2] - t[0, 2])) > 1e-5 else None
        if A is None or not A.intersects(room): out.append(t); continue
        m = np.linalg.inv(np.c_[t[:, [0, 2]], np.ones(3)]); up = np.cross(t[1, :3] - t[0, :3], t[2, :3] - t[0, :3])[1]
        for r in getattr(rest := A.difference(room), 'geoms', [rest]):
            if r.geom_type != 'Polygon' or r.area < 1e-4: continue
            for f in shapely.constrained_delaunay_triangles(r).geoms:
                e = np.array(f.exterior.coords)[:3]; n = np.c_[e, np.ones(3)] @ m @ t; n[:, [0, 2]] = e
                out.append(n if np.cross(n[1, :3] - n[0, :3], n[2, :3] - n[0, :3])[1] * up > 0 else n[::-1])
    print('the car park clears', int(near.sum()), 'faces of the hill'); return np.concatenate([T[~near], np.array(out, np.float32).reshape(-1, 3, 9)]).reshape(-1, 9).tolist()

def alps(city, D, S, R, g, dist, river, roads, busy, homes, near, rim, brook, solid, calm, stand, tunnel):
    """Instead of more city: forested slopes and snowy peaks around the valley. They rise more gently than the camera looks
       down, so they never stand in front of the town. homes = houses that stand already, near(x, y, z, ry) builds a detailed one.
       Returns the places of the firs, plain and with snow."""
    grid = 6; n = int(2 * 387 / grid); line = D['transit'][0]['line']; X, (north, south) = line['x'], line['portals']; ski = slope_frame(next(q for q in D['sites'].values() if q.get('mount'))); rr = random.Random(12); T = [[rr.random() for _ in range(64)] for _ in range(64)]
    def noise(x, z):
        i, j = math.floor(x), math.floor(z); u, v = x - i, z - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); q = lambda a, b: T[a & 63][b & 63]
        return (q(i, j) * (1 - u) + q(i + 1, j) * u) * (1 - v) + (q(i, j + 1) * (1 - u) + q(i + 1, j + 1) * u) * v
    step = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a))))
    ways = np.array([p for q in roads for p in q if tunnel.of(*p)[0] < 0.6]); bed = np.array(river); solid = np.array(solid); solid = np.concatenate([solid, [(x, z, 5.6) for x, z in homes]]); smax = cliffs.smax
    # the river comes out of one cave and goes into another one: (x, z, way into the mountain); so does the stream of the waterfall, at its upper end
    lairs = []
    for cz, k in CAVES: cx, a, b = (float(np.interp(w, bed[:, 1], bed[:, 0])) for w in (cz, cz - 2, cz + 2)); l = math.hypot(b - a, 4); lairs.append((cx, cz, k * (b - a) / l, k * 4 / l))
    a, b = (brook.x[-6], brook.z[-6]), (brook.x[-1], brook.z[-1]); l = math.dist(a, b); spring = (float(b[0]), float(b[1]), float(b[0] - a[0]) / l, float(b[1] - a[1]) / l); water_ = float(brook.y[-1])
    PEAK = (42.0, -78.0, 0.62, -0.785, 53.0)      # the mountain behind the spring: its top, which way its ridge runs back, how high
    LOW, SEA = 2.5, -2.7                        # the caves of the river: how high they are over its water, and where that lies before tools/relief.py lifts the rock around it
    def into(c, x, z): a, b = x - c[0], z - c[1]; return a * c[2] + b * c[3], a * c[3] - b * c[2]      # metres into the mountain, metres beside the water
    def buried_(x, z): return any(into(c, x, z)[0] > 0.8 for c in lairs)
    shore = lambda x, z: 13 - 5.6 * float(step(-20, -5, max(into(c, x, z)[0] for c in lairs)))      # the valley closes in front of a cave
    def closed(x, z):                           # 0 = the valley stays open: along the river up to its caves, along the road up to its tunnel
        d = np.hypot(bed[:, 0] - x, bed[:, 1] - z).min(); n_ = step(70, 104, abs(z)); road = np.hypot(ways[:, 0] - x, ways[:, 1] - z).min(); return float(step(17 - 9 * n_, 42 - 17 * n_, d) * step(8, 26, road))
    def portal(x, z):                           # the hillside over the mouths of the tunnel: metres into the mountain, metres beside the track
        return max(north - z, z - south), abs(x - X)
    # the hillside behind the healing tunnel, and the two peaks that carry the suspension bridge (numbers as in gastein.js: SPAN)
    bore, steg = slope_frame(D['sites']['stollen'], 5), slope_frame(D['sites']['steg'], 6); SPAN = D['sites']['steg']['span']
    spa = slope_frame(D['sites']['therme'], 8.6); on_spa = lambda a, t, r=0: -15 - r < a < 9 + r and -2 - r < t < 34
    def gorge(a, t):                            # one mountainside with a gorge in it; the bridge goes from shoulder to shoulder
        lump = noise(a / 11 + 3, t / 11 + 40) - 0.5; rough = noise(a / 5 + 13, t / 5 + 4) - 0.5; back = max(0, t - 17); floor = max(-0.4, 0.13 * t + 0.5 * max(0, t - 22) + 0.8 * lump * step(5, 12, t))
        side = max(floor, 18 * step(-1, 24, t + 4 * lump * step(24, 32, abs(a))) + 0.55 * back + (4.5 * lump + 1.3 * rough) * step(4, 14, t))      # it rises softly from the town, and as a wide V from the bottom of the gorge
        side = floor + (side - floor) * step(4, 21 - 0.2 * max(0, t - 24) + 4 * lump * step(12, 22, t), abs(a + 1.8 * math.sin(t / 9) * step(20, 32, t)))
        r = min(math.hypot(a - e * (SPAN['a'] + 2), -6 - t - SPAN['z']) for e in (-1, 1)); side += (SPAN['y'] - side) * (1 - step(4.2, 9.5, r))
        return side
    def cabled(a, t):                           # metres from the ropes of its cable car, seen from above
        ax, at_, bx, bt = -3.6, -4.4, -SPAN['a'] - 2.6, -SPAN['z'] - 10.4; k = min(1, max(0, ((a - ax) * (bx - ax) + (t - at_) * (bt - at_)) / ((bx - ax) ** 2 + (bt - at_) ** 2))); return math.hypot(a - ax - k * (bx - ax), t - at_ - k * (bt - at_))
    # in the south west the hill begins right behind the last gardens, and the houses there climb it
    LX, LZ = -120, 4; gx, gz = np.meshgrid(np.arange(LX, 6), np.arange(LZ, 121)); away_ = np.full(gx.shape, 1e9)
    for q in calm: away_ = np.minimum(away_, np.hypot(gx - q[0], gz - q[1]) - q[2])
    away_ = np.minimum(away_, np.abs(gx - X) - 9.5); away_ = np.minimum(away_, np.abs(gx - np.interp(gz, bed[:, 1], bed[:, 0])) - 13.5)
    def lift(x, z):
        if not (LX < x < 4 and LZ < z < 119): return 0.0
        i, j = int(x - LX), int(z - LZ); u, v = x - LX - i, z - LZ - j; w = away_[j:j + 2, i:i + 2]; f = (w[0, 0] * (1 - u) + w[0, 1] * u) * (1 - v) + (w[1, 0] * (1 - u) + w[1, 1] * u) * v
        if f <= 0: return 0.0
        f = min(f, 40) * step(LX, LX + 30, x) * (1 - step(90, 119, z)) * step(6, 20, z)
        return float(0.2 * f + 0.34 * max(0, f - 6) + 5 * (noise(x / 15 + 5, z / 15 + 17) - 0.5) * step(4, 14, f)) * (1 - step(-6, 4, x))
    def natural(x, z):
        y = plain(x, z); a, t = steg(x, z)
        if abs(a) < 50 and t > 0.2: w = (1 - step(30, 50, abs(a))) * (1 - step(42, 66, t)) * step(0.2, 3, t) * step(0, 7, -30.5 - ski(x, z)[0]) * max(step(7.5, 16, abs(x - X)), step(south + 1, south + 9, z)); y += (gorge(a, t) - y) * w
        a, t = bore(x, z)
        if abs(a) < 18 and -4 < t < 40: y = max(y, (8.1 + 0.36 * max(0, t - 5) + 2 * (noise(x / 7, z / 7) - 0.5)) * (1 - step(5.5, 17, abs(a))) * step(1.6, 5.2, t) * (1 - step(16, 40, t)) - 0.45)
        a, t = spa(x, z)                        # the foot of the mountain comes down to the back wall of the rock spa, whatever stands there
        if -24.5 < a < 12 and -1 < t < 48: y = max(y, (6.6 + 0.36 * max(0, t - 2) + 3 * (noise(x / 8 + 4, z / 8) - 0.5) * step(1, 7, t)) * (1 - step(4, 9, a + 1.6 * (noise(x / 5, z / 5) - 0.5))) * (1 - step(8.5, 24, -a)) * step(-0.8 + 0.3 * max(0, -a - 9), 1.2 + 1.1 * max(0, -a - 9) + 4 * noise(x / 4 + 7, z / 4) * step(9, 13, -a), t) * (1 - step(20, 46, t)) - 0.45)
        for c in lairs:                         # the mountain that closes the valley over the river: a face of rock with the cave in it, and shoulders to both sides
            q, off = into(c, x, z); side = abs(off)
            if -18 < q < 60 and side < 52:
                lump = noise(x / 12 + 81, z / 12 + 17) - 0.5; top = 6.4 + 0.86 * max(0, q) + 7 * lump * step(2, 12, max(q, side - 8)); face = top * (1 - step(12, 46, side + 14 * lump)) * step(-16 + 0.25 * side, 0.8, q) - 0.45
                y = smax(y, face, 5) if q > 0.8 else min(max(y, face), max(-1.9 if side < 7 else -0.45, (1.0 + 1.6 * step(-6, 0, q)) * (side - 6.9)))
        q, off = portal(x, z)                   # whatever mountain it is: the mouths of the tunnel stay open, and the cutting that leads to them
        if off < 16 and -14 < q < 14: y = min(y, max(-0.45, 2.2 * (off - 6.4)) if q < 1 else 7.6 + 1.5 * (q - 1) + 1.8 * max(0, off - 5.5))
        q, off = tunnel.of(x, z); side = abs(off)      # the spur of the mountain through which the road comes into the valley: steep above the river, on the other side it runs into the slope
        if q < 1:
            if q > -14 and side < 17: y = min(y, max(-0.45, 2.2 * (side - 7.1)))
        elif (w := tunnel.over(x, z)) < 40 and brook.near(x, z)[0] > 9:
            lump = noise(x / 9 + 31, z / 9 + 6) - 0.5; wide = 19 + 7 * (noise(x / 14 + 8, z / 14 + 52) - 0.5); water = np.hypot(bed[:, 0] - x, bed[:, 1] - z).min()
            if off > 0: w *= 0.6
            spur = (8.8 + 1.3 * min(q, 26) + 5 * lump * step(4, 12, q)) * (1 - step(7, wide, w)) - 0.45; y = max(y, min(spur, max(-0.45, (3.2 + 1.5 * lump) * (water - 6.9))))
            if q < 14 and side < 17: y = min(y, 7.4 + 1.7 * (q - 1) + 1.8 * max(0, side - 6))
        return y
    def summit(x, z):
        """The mountain right behind the spring: a wall over the cave, up to a peak with snow on it, and a ridge that runs back into the massif. -9 = not here"""
        q, off = into(spring, x, z); q2 = (x - PEAK[0]) * PEAK[2] + (z - PEAK[1]) * PEAK[3]; o2 = (x - PEAK[0]) * PEAK[3] - (z - PEAK[1]) * PEAK[2]      # from the cave, and from the peak: along the ridge and beside it
        if q < 0.8 or q > 95 or abs(o2) > 60: return -9.0
        big, lump = noise(x / 15 + 41, z / 15 + 5) - 0.5, noise(x / 6 + 11, z / 6 + 35) - 0.5
        rib = 1 - abs(2 * noise(x / 19 + 7, z / 19 + 63) - 1)      # buttresses with gullies between them
        r = math.hypot(o2 * (0.98 if o2 < 0 else 0.86), q2 * (0.9 if q2 < 0 else 0.55)) * (1 + 0.55 * big * step(3, 14, abs(o2) + abs(q2)))
        cone = PEAK[4] - 1.18 * r - 0.012 * max(0, r - 14) ** 2 + 5.5 * (rib - 0.5) * step(4, 16, r) + 2.6 * lump
        wall = water_ + 5.0 + 1.9 * q + 3 * lump * step(1, 6, q) + 0.35 * max(0, abs(off) - 4)      # over the mouth it goes straight up
        y = min(cone, wall); w_, o_ = tunnel.of(x, z)
        if w_ < 14 and abs(o_) < 17: y = min(y, 7.4 + 1.7 * max(0, w_ - 1) + 1.8 * max(0, abs(o_) - 6) if w_ > 0 else 99)
        room = (np.hypot(solid[:, 0] - x, solid[:, 1] - z) - solid[:, 2]).min(); road = np.hypot(WAY[:, 0] - x, WAY[:, 1] - z).min()
        return min(y, 1.5 * room - 0.45, 1.3 * (road - 9.5) + 2.2 * max(0, road - 14) - 0.45 + 2 * lump)
    def plain(x, z):
        e = dist(x, z)
        if np.abs(bed[:, 0] - x)[np.abs(bed[:, 1] - z).argmin()] < shore(x, z) and not buried_(x, z): return -1.9      # under the river
        flat = -0.45                            # below the flat ground of build(), which reaches at least 8 m out
        off = abs(x - X); a, t = ski(x, z); hill = flat; up_ = lift(x, z)
        if t > 0:                               # the mountain below the ski slope; the railway disappears into its flank
            hill = min(rise(min(t, 80)) - 2 + 0.75 * max(0, t - 84), 62) - 0.9 * max(0, t - 118)
            hill *= 1 - step(27, 46, -a) if a < 0 else 1 - step(9, 14.5 + 24 * step(6, 42, t), a)
        q, _ = portal(x, z)
        if off < 6.7 and q < 1.0: return flat
        if -16 < q < 44 and off < 30:
            room = (np.hypot(solid[:, 0] - x, solid[:, 1] - z) - solid[:, 2]).min() if off > 7 else 99
            # on the side of the town it ends early: the ski slope is there
            bend = 9 * (noise(x / 13 + 70, z / 13 + 8) - 0.5) * step(3, 12, q)      # behind its mouth it is a hill like any other, no dam along the track
            mound = (7.4 + 0.5 * min(5, max(0, q - 1)) + 0.12 * max(0, q - 6) + 0.8 * bend + 2.2 * (noise(x / 6 + 5, z / 6 + 31) - 0.5) * step(2, 6, q)) * (1 - step(7.2 if x < X else 5.8, 30 if x < X else 15.5, off + bend)) * step(-16, 1.0, q) * (1 - step(24, 44, q)) + 3 * (noise(x / 8, z / 8 + 9) - 0.5) * step(8, 14, off) * (1 if x < X else 1 - step(13.5, 19, off))
            hill = max(hill, min(mound, max(0, 0.62 * room + 0.35 * bend * step(1, 9, room)), 99 if q > 0 else 0.8 * (off - 6.5)))
        elif off < 8.5 and north < z < south: return flat
        fd, ft, fy = brook.near(x, z); lx, lz = brook.frame(x, z); gully = None
        if fd < 60:                             # the flank of the mountain that carries the stream, down to the houses and streets at its foot
            room = (np.hypot(solid[:, 0] - x, solid[:, 1] - z) - solid[:, 2]).min(); foot = math.hypot(x - brook.x[0], z - brook.z[0])
            if abs(lx) < 4.4 and lz > -FALL_FOOT - 0.4: return -1.2          # the rock and the falls of the town stand here
            lump = 1.4 * (noise(x / 9 + 2, z / 9 + 8) - 0.5) + 2.6 * (noise(x / 19 + 40, z / 19) - 0.5)
            side = fy + 1.9 + 0.12 * min(10, max(0, fd - 4)) - 0.16 * max(0, fd - 16) - 0.009 * max(0, fd - 16) ** 2 + lump * step(4, 12, fd)
            level = step(-6.5, -0.5, lz) * (1 - step(30, 40, abs(lx))); side += (flat - side) * level      # the gardens and the terrace below the falls stay level
            hill = max(hill, min(side, max(-0.45, room) * (0.8 + 0.6 * math.exp(-foot / 15))))
            bed_ = float(np.interp(ft - 3.2, brook.t, brook.y)) - 0.75; w_ = max(1.1, brook.width(ft)); gully = lambda h: h if into(spring, x, z)[0] > 0.8 else bed_ + (max(h, min(hill, fy + 1.5)) - bed_) * step(w_ + 0.5, w_ + 2.6, fd) if ft > 0.5 or lz < -FALL_FOOT else h      # as low as the water a little further down, else the coarse net of the ground would stick out of it
        if -30 < a < 21 and 0 < t < 80: return hill
        done = (lambda h: gully(h) if gully and fd < 9 else h)
        if e < 2: return done(max(flat + up_, hill))
        # meadows first, then the forest, steeper and steeper, ridges and gullies: see Massif in tools/alps.py
        wild_ = flat + 0.38 + min(massif.at(x, z), 0.95 * (e - 1)) + up_ * (1 - step(12, 40, e))
        return done(smax(hill, wild_, 5))
    massif = cliffs.Massif(dist, closed)
    pads = []                                   # places of the huts: level ground that runs out softly into the slope
    WAY = np.array([(a[0] + (b[0] - a[0]) * i / 6, a[1] + (b[1] - a[1]) * i / 6) for q in roads for a, b in zip(q, q[1:]) for i in range(6)]); WAY = WAY[tunnel.of(WAY[:, 0], WAY[:, 1])[0] < 0.6]
    def height(x, z):
        y = natural(x, z)
        if z > 50 and (q := np.hypot(bed[:, 0] - x, bed[:, 1] - z).min()) < 40: y = min(y, -0.45 + 0.16 * max(0, q - 13) + 0.012 * max(0, q - 13) ** 2 + 60 * step(76, 100, z))      # down the valley the meadow beside the river rises softly, no step in it
        if z < -40 and (q := float(np.interp(z, bed[:, 1], bed[:, 0])) - x) > 0 and q < 44: y = min(y, -0.45 + 0.4 * max(0, q - 12) + 0.03 * max(0, q - 12) ** 2 + 60 * step(-8, -2, max(into(c, x, z)[0] for c in lairs)))      # and up the valley on the side without a road
        if tunnel.of(x, z)[0] < 1 and (q := np.hypot(WAY[:, 0] - x, WAY[:, 1] - z).min()) < 26 and dist(x, z) > 1: y = min(y, -0.35 + 0.55 * max(0, q - 10.5) + 0.04 * max(0, q - 10.5) ** 2)      # the last pieces of the slope end beside the road
        if (top := summit(x, z)) > 0: y = smax(y, top, 4)
        for r, p in sorted(((r, p) for p in pads if (r := math.hypot(p[0] - x, p[1] - z)) < 12.5), reverse=True): k = 1 - step(6.0 if z < 50 else 4.6, 12.5, r); y = (y if z < 50 else max(y, -0.45)) * (1 - k) + p[2] * k
        return y
    lush = [rgb(c) for c in ('#7dba52', '#74b24d', '#69a848')]; dark = [rgb(c) for c in ('#5f9f50', '#579449', '#69a857')]; rock = [rgb(c) for c in ('#9b9c99', '#86888a', '#b3b1a9')]; snow = [rgb(c) for c in ('#f7fbff', '#e6eff8', '#eef5fc')]
    meadow = rgb('#86c257'); spot = {}
    def at(i, j):
        if (i, j) not in spot:
            q = random.Random(i * 977 + j); x, z = -387 + i * grid, -387 + j * grid; e = dist(x, z)
            if e > 16: x += (q.random() - 0.5) * 3.4; z += (q.random() - 0.5) * 3.4      # no straight rows of corners
            spot[(i, j)] = (x, height(x, z), z)
        return spot[(i, j)]
    SNOW = lambda x, z: 33 + 8 * noise(x / 21, z / 21) + 13 * step(-50, -90, x) * step(-10, 25, z)       # height of the snow line: well above every hut
    wood_floor = [rgb(c) for c in ('#4f8f48', '#478442', '#578f4b')]; alpine = [rgb(c) for c in ('#9dbb62', '#8fae5c')]
    mixed_ = lambda a, b, k: tuple(u * (1 - k) + w * k for u, w in zip(a, b)); heath, sere = [rgb(c) for c in ('#8ab257', '#7fa64f', '#93b35b')], rgb('#8f9c68')
    def paint(a, b, c, lean=None):              # lean = how level the slope around it is: rock or meadow is a matter of the whole slope, not of one face
        u, v = np.subtract(b, a), np.subtract(c, a); nn = np.cross(u, v); up = abs(nn[1]) / (np.linalg.norm(nn) or 1); x, y, z = ((a[k] + b[k] + c[k]) / 3 for k in range(3)); line = SNOW(x, z); lean = up if lean is None else 0.72 * lean + 0.28 * up
        if y > line and lean > 0.5 + 0.16 * step(line + 9, line, y): return R.choice(snow)
        wall = cliffs.stone(x, y, z, R.uniform(-0.3, 0.3) + 0.5 * (up - 0.5))
        if brook.near(x, z)[0] < 3.2 + 1.8 * noise(x / 2, z / 2) and into(spring, x, z)[0] < 1: return wall
        bare = 1 - step(0.56, 0.70, lean + 0.13 * (noise(x / 8 + 12, z / 8) - 0.5)); bare = max(bare, step(line - 5, line, y) * 0.8) * step(0.3, 1.8, y)
        for q, off, wide in ((*tunnel.of(x, z), 13), (*portal(x, z), 12), *((*into(c, x, z), 20) for c in lairs)):      # bare rock over and beside every mouth
            if -4 < q < 14 and abs(off) < wide + 4: bare = max(bare, (1 - step(2.5, 8, q + 7 * (noise(x / 5 + 9, z / 5) - 0.5))) * (1 - step(wide - 5, wide + 2, abs(off))) * step(0.6, 2, y))
        q, off = into(spring, x, z)
        if -2 < q < 9 and abs(off) < 14: bare = max(bare, 1 - step(3, 8, math.hypot(q, off * 0.6) + 5 * (noise(x / 4, z / 4 + 9) - 0.5)))
        if bare > 0.8: return wall
        tone = noise(x / 13 + 60, z / 13 + 5) * 0.8 + R.random() * 0.2; pick = lambda q: q[min(len(q) - 1, int(tone * len(q)))]
        wood = noise(x / 26 + 3, z / 26 + 50) > 0.45 and dist(x, z) > 10; col = pick(wood_floor if wood else lush if y < 9 + 5 * noise(x / 17, z / 17 + 30) else dark); col = mixed_(col, pick(heath), float(step(13, 26, y + 7 * (noise(x / 15, z / 15 + 66) - 0.5)) * (0.5 if wood else 1)))
        col = mixed_(meadow, col, float(step(0.1, 3.2, y)))
        if bare < 0.12: return col
        return mixed_(col, sere, float(bare / 0.45)) if bare < 0.45 else mixed_(sere, wall, float((bare - 0.45) / 0.35))      # thin dry grass between the meadow and the rock
    # small pieces near the town, where the huts stand, and along the stream; far away big ones
    FINE = 3; fine = {}; tiny = {}; shake = noise
    def small(i, j):
        if (i, j) not in fine: x, z = -387 + (i + 0.5) * grid, -387 + (j + 0.5) * grid; q, off = portal(x, z); fine[(i, j)] = -4 < dist(x, z) < 56 or any(-20 < q[0] < 40 and abs(q[1]) < 40 for q in (into(c, x, z) for c in lairs)) or lift(x, z) > 0 or (lambda q: -21 < q[0] < 14 and -4 < q[1] < 48)(spa(x, z)) or (lambda q: abs(q[0]) < 46 and -6 < q[1] < 62)(steg(x, z)) or brook.near(x, z)[0] < 26 or math.hypot(x - PEAK[0], z - PEAK[1]) < 42 or -18 < q < 44 and off < 32 or (lambda q: -14 < q[0] < 44 and abs(q[1]) < 28)(tunnel.of(x, z))
        return fine[(i, j)]
    def dot(i, j, a, b):                        # corner a, b of the 3 x 3 pieces of a cell
        key = (i * FINE + a, j * FINE + b)
        if key not in tiny:
            u, v = a / FINE, b / FINE; A, B, C, E = at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1); p = [(A[k] * (1 - u) + B[k] * u) * (1 - v) + (E[k] * (1 - u) + C[k] * u) * v for k in range(3)]
            beside = [o for o, on in (((i - 1, j), a == 0), ((i + 1, j), a == FINE), ((i, j - 1), b == 0), ((i, j + 1), b == FINE)) if on]
            if all(small(*o) for o in beside): p = [p[0] + (0 if -1 < dist(p[0], p[2]) < 6 else 0.9 * (shake(p[0] * 9.1, p[2] * 7.7) - 0.5)), 0, p[2] + (0 if -1 < dist(p[0], p[2]) < 6 else 0.9 * (shake(p[2] * 8.3, p[0] * 9.7) - 0.5))]; p[1] = height(p[0], p[2])       # next to a big piece it stays on its edge: no gaps
            tiny[key] = tuple(p)
        return tiny[key]
    def pieces(i, j):
        if not small(i, j): quads = [((i + j) % 2, [at(i, j), at(i + 1, j), at(i + 1, j + 1), at(i, j + 1)])]
        else: quads = [((a + b + i + j) % 2, [dot(i, j, a, b), dot(i, j, a + 1, b), dot(i, j, a + 1, b + 1), dot(i, j, a, b + 1)]) for a in range(FINE) for b in range(FINE)]
        return [t for k, q in quads for t in (((q[0], q[1], q[2]), (q[0], q[2], q[3])) if k else ((q[0], q[1], q[3]), (q[1], q[2], q[3])))]
    cells = {}
    def ground(x, z):                           # height of the ground as it is drawn
        i, j = int((x + 387) / grid), int((z + 387) / grid)
        for a, b in sorted(((a, b) for a in range(i - 1, i + 2) for b in range(j - 1, j + 2)), key=lambda q: q != (i, j)):
            if not (0 <= a < n and 0 <= b < n): continue
            if (a, b) not in cells: cells[(a, b)] = pieces(a, b)
            for A, B, C in cells[(a, b)]:
                k = (B[0] - A[0]) * (C[2] - A[2]) - (C[0] - A[0]) * (B[2] - A[2])
                if abs(k) < 1e-6: continue
                u = ((x - A[0]) * (C[2] - A[2]) - (C[0] - A[0]) * (z - A[2])) / k; v = ((B[0] - A[0]) * (z - A[2]) - (x - A[0]) * (B[2] - A[2])) / k
                if u >= -0.001 and v >= -0.001 and u + v <= 1.001: return A[1] + u * (B[1] - A[1]) + v * (C[1] - A[1])
        return -0.07
    free = lambda x, z, r: np.hypot(ways[:, 0] - x, ways[:, 1] - z).min() > 5 + r and np.hypot(bed[:, 0] - x, bed[:, 1] - z).min() > 10 + r and not (abs(x - X) < 7 + r and z > north - 9 and z < south + 9) and not (lambda q: -31 - r < q[0] < 22 + r and -12 < q[1] < 84)(ski(x, z)) and not (lambda q: abs(q[0]) < 12 + r and -20 - r < q[1] < 9)(bore(x, z)) and not (r > 2 and on_spa(*spa(x, z), 2)) and not (lambda q: abs(q[0]) < 28 and -9 < q[1] < 3 + r or 10.5 - r < abs(q[0]) < 26 + r and 9 - r < q[1] < 25 + r or r > 2 and abs(q[0]) < 40 + r and -9 < q[1] < 50 + r or cabled(*q) < 3 + r)(steg(x, z)) and brook.near(x, z)[0] > 3.6 + r and not (lambda q: abs(q[0]) < 8 + r and -9 < q[1] < 14)(brook.frame(x, z)) and not (lambda q: -4 < q[0] < 17 and q[1] < 8 + r)(portal(x, z))
    doors = []; count = {'huts': 0}
    for x, z, ry in stand:                      # the houses of the town at its edge
        h = sum(natural(x + a, z + b) for a in (-3.5, 0, 3.5) for b in (-3.5, 0, 3.5)) / 9
        if lift(x, z) > 0.25 and h > 0.3: pads.append((x, z, h - 0.1)); near(x, h - 0.22, z, ry)
        else: near(x, 0, z, ry)
    # wooden huts on the meadows, all below the snow, looking down into the valley
    for _ in range(16000):
        x, z = R.uniform(-150, 150), R.uniform(-140, 140); e = dist(x, z)
        if not (5 < e < 36 or e < 5 and lift(x, z) > 2.2) or R.random() < e / 48 or not free(x, z, 4) or any(math.dist((x, z), p) < 13.5 for p in homes): continue
        a, b = dist(x + 2, z) - dist(x - 2, z), dist(x, z + 2) - dist(x, z - 2); ry = math.atan2(-a, -b) + R.uniform(-.3, .3)
        co, si = math.cos(ry), math.sin(ry); h = [natural(x + p * 3.7 * co + q * 3.4 * si, z - p * 3.7 * si + q * 3.4 * co) for p in (-1, 0, 1) for q in (-1, 0, 1)]
        if x < -78 and z < -30: continue         # behind the ski slope: no path gets there
        if z < -78 and -30 < x < 32 or (lambda q: -46 < q[0] < 74 and q[1] > -3)(steg(x, z)) or h[4] > SNOW(x, z) - 11 or max(h) - min(h) > 4.4 or brook.near(x, z)[0] < 15 or any(q[0] < 24 and abs(q[1]) < 16 and q[0] > -8 for q in (portal(x, z),)): continue
        y = max(0.0, sum(h) / 9 - 0.15); pads.append((x, z, y)); homes.append((x, z)); doors.append((x + 4.3 * si, z + 4.3 * co, x, z, 3.7))
        near(x, y - 0.12, z, ry); count['huts'] += 1
        if count['huts'] >= 46: break
    # ---- the mountain where the ski slope lies: one shape for all levels. wild = nobody has opened it, first = patchy snow, opened = the runs under snow
    wild, first, opened, rs = Mesh(), Mesh(), Mesh(), random.Random(31); mount = next(q for q in D['sites'].values() if q.get('mount')); mc, ms = math.cos(mount['ry']), math.sin(mount['ry'])
    def runs(z):                                # middle and half width of the main run and the forest run, as in gastein.js
        c = 1 + math.sin(z * 0.085) * 2.4; w = 5 + math.sin(z * 0.11 + 1) * 0.8 + 1.2 * step(-16, -5, z); v = 3 + 0.4 * math.sin(z * 0.2); k = step(16, 30, -z) * (1 - step(56, 72, -z))
        return c, w, (c - w - v) * (1 - k) + (-18 + math.sin(z * 0.13) * 1.1) * k, v
    def run_height(t): return rise(t) + 0.1 + 0.3 * step(4, 12, t) + sum(tall * step(t0, t0 + 11, t) * (1 - step(t0 + 11, t0 + 27, t)) for t0, tall in ((18, 3.2), (41, 4), (64, 3.6)))
    def off_run(a, t): c, w, d, v = runs(-4 - t); return max(min(abs(a - c) - w, abs(a - d) - v), t - 73)
    def off_all(a, t):                          # the runs, the lane of the lift, the inn between the runs and the top
        z = -4 - t; return min(off_run(a, t), max(abs(a - 9.4 - 3.2 * min(1, max(0, -z / 72))) - 1.7, t - 72), math.hypot(a + 9.4, z + 41) - 4.6, max(abs(a - 1) - 13.5, abs(z + 73) - 2.2))
    def relief(x, z):                           # steps of rock and hollows on the even hillside
        a, t = ski(x, z)
        if not (-31 < a < 18 and 8 < t < 114): return 0.0
        h = 2.4 + 4.4 * (noise(x / 13 + 50, z / 13) - 0.5) + 2.0 * (noise(x / 5 + 7, z / 5 + 20) - 0.5)
        for t0, tall, q in ((20, 6.5, 3), (43, 8.0, 11), (66, 8.5, 23)): u = t - t0 - 13 * (noise(x / 15 + q, z / 15) - 0.5); h += tall * step(0, 2.8, u) * (1 - step(5, 20, u)) * step(0.34, 0.52, noise(x / 21 + q, z / 21 + 2 * q))
        return h * step(-31, -21, a) * (1 - step(8, 18, a)) * step(8, 19, t) * (1 - step(94, 114, t))
    def groomed(x, z): a, t = ski(x, z); return (1 - step(1.0, 5.5, off_all(a, t))) * step(6, 10, t) * (1 - step(75, 85, t)) if -32 < a < 24 and 5 < t < 86 else 0.0
    def formed(x, y, z): k = groomed(x, z); return (y + relief(x, z)) * (1 - k) + (run_height(ski(x, z)[1]) * k if k else 0)
    def snowy(x, y, z):                         # 1 = beside the runs, 0 = green
        a, t = ski(x, z); return (1 - step(1, 15, off_all(a, t))) * (0.08 + 0.92 * step(7, 26, y))      # down by the houses the firs stay green
    def carve(t):                               # a piece of the hillside: finer where the runs are, cut along their edges
        P = [(x, formed(x, y, z), z) for x, y, z in t]; K = [groomed(x, z) for x, _, z in t]; parts = [P]
        if sum(k > 0 for k in K) > 1:
            M = []
            for i in range(3): j = (i + 1) % 3; x, y, z = ((t[i][q] + t[j][q]) / 2 for q in range(3)); M.append((x, formed(x, y, z), z) if K[i] > 0 and K[j] > 0 else tuple((P[i][q] + P[j][q]) / 2 for q in range(3)))
            parts = [[P[0], M[0], M[2]], [M[0], P[1], M[1]], [M[2], M[1], P[2]], [M[0], M[1], M[2]]]
        def split(parts, f):
            out_ = []
            for Q in parts:
                F = [f(*ski(p[0], p[2])) for p in Q]
                if min(F) >= 0 or max(F) <= 0: out_.append(Q); continue
                for sign in (1, -1):
                    N = []
                    for i in range(len(Q)):
                        j = (i + 1) % len(Q); u, w = F[i] * sign, F[j] * sign
                        if u >= 0: N.append(Q[i])
                        if u * w < 0: r_ = F[i] / (F[i] - F[j]); N.append(tuple(Q[i][q] + (Q[j][q] - Q[i][q]) * r_ for q in range(3)))
                    if len(N) > 2: out_.append(N)
            return out_
        near_ = min(off_run(*ski(p[0], p[2])) for p in P)
        if near_ < 3:
            for f in (lambda a, t: abs(a - runs(-4 - t)[0]) - runs(-4 - t)[1], lambda a, t: abs(a - runs(-4 - t)[2]) - runs(-4 - t)[3], lambda a, t: a - runs(-4 - t)[0] - runs(-4 - t)[1] / 3, lambda a, t: a - runs(-4 - t)[0] + runs(-4 - t)[1] / 3): parts = split(parts, f)
        return P, parts
    def hillside(t):
        P, parts = carve(t); base = paint(*P); mixed = lambda c, q, m: tuple(u * (1 - m) + w * m for u, w in zip(c, q)); white_, pale = rgb('#fbfdff'), rgb('#e9f1f9')
        for Q in parts:
            x, y, z = (sum(p[q] for p in Q) / len(Q) for q in range(3)); a, up_ = ski(x, z); off = off_run(a, up_); lucky = rs.random()
            if off < 0 and up_ > 6: c, w, _, _ = runs(-4 - up_); lane = int((a - c) / (w * 2 / 3) + 40.5) % 2; whole = mixed(pale, white_, lane * 0.55 + lucky * 0.3); some = mixed(rgb('#8fbf62'), rgb('#eef4fa'), min(1, 0.12 + y * 0.02 + lucky * 0.4))
            else:
                nn = np.cross(np.subtract(Q[1], Q[0]), np.subtract(Q[2], Q[0])); steep = abs(nn[1]) / (np.linalg.norm(nn) or 1) < 0.62
                k = step(0.2, 0.62, snowy(x, y, z) * (0.6 + 0.8 * noise(x / 5 + 4, z / 5)) + 0.16 * (lucky - 0.5)) * (0.4 if steep else 1); col = rs.choice(snow); whole = mixed(base, col, k); some = mixed(base, col, k * 0.3)
            for i in range(1, len(Q) - 1): wild.tri(Q[0], Q[i], Q[i + 1], base); first.tri(Q[0], Q[i], Q[i + 1], some); opened.tri(Q[0], Q[i], Q[i + 1], whole)
    first_ground = len(g.v); faces = []
    # where something goes into the mountain the ground is open: metres into it and beside the middle, half the width, the height (straight for what is built, round for a cave), the foot, how far down, from where to where
    holes = [(portal, 4.2, 6.3, 0.3, True, -0.3, -2.5, 6), (tunnel.of, 4.8, 6.4, 0.3, True, -0.3, -2.5, 6), *((lambda x, z, c=c: into(c, x, z), 4.6, LOW + 0.5, SEA, False, -9, -7, 9) for c in lairs), (lambda x, z: into(spring, x, z), 2.3, 2.9, water_ - 0.4, False, water_ - 0.3, -1.6, 6)]
    brook.holes = holes[2:-1]
    for i in range(n):
        for j in range(n):
            for t in pieces(i, j):
                if max(p[1] for p in t) < -0.4: continue         # there lies the flat ground
                parts = [t]
                for where, wide, high, foot, built_, under_, q0, q1 in holes:
                    q = [where(p[0], p[2]) for p in t]
                    if max(p[0] for p in q) > q0 and min(p[0] for p in q) < q1 and min(abs(p[1]) for p in q) < wide + 5: parts = [r_ for p in parts for r_ in cliffs.bite(p, where, wide, q0, q1, lambda x, y, z: (lambda o: q0 < o[0] < q1 and abs(o[1]) < wide and under_ < y < foot + (high if built_ else high * (1 - (o[1] / wide) ** 2) ** 0.4))(where(x, z)), lambda t_: max(p[1] for p in t_) > under_ and min(p[1] for p in t_) < foot + high)]
                faces += parts
    slopes = []; F_ = np.array(faces); n_ = np.cross(F_[:, 1] - F_[:, 0], F_[:, 2] - F_[:, 0]); size_ = np.linalg.norm(n_, axis=1); lean_ = np.abs(n_[:, 1]) / np.maximum(size_, 1e-9); mid_ = F_.mean(1)[:, [0, 2]]; by_ = cKDTree(mid_).query(mid_, 14)[1]; lean_ = (lean_[by_] * size_[by_]).sum(1) / size_[by_].sum(1)
    for t, lean in zip(faces, lean_.tolist()):
                col = paint(*t, lean); mx, my, mz = ((t[0][k] + t[1][k] + t[2][k]) / 3 for k in range(3)); a, up_hill = ski(mx, mz)
                if not (-50 < a < 44 and 2 < up_hill < 128): g.tri(*t, col); continue
                if max(p[0] for p in t) > -28 and min(off_all(*ski(p[0], p[2])) for p in t) > 14: g.tri(*t, col); continue      # the green flank beside the town: the mountain is lifted in one piece (scripts/main.gd), but the ground goes down there
                state = R.getstate(); hillside(t); R.setstate(state); slopes.append(t)
    last_ground = len(g.v)
    # the mountain of the ski slope is lifted in one piece, the ground beside it bends: its edge goes on downwards as rock, or one looks through between them
    rim_ = {}
    for t in slopes:
        for i in range(3): a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]; k = tuple(sorted((tuple(round(v, 2) for v in a), tuple(round(v, 2) for v in b)))); rim_[k] = None if k in rim_ else (a, b, c)
    for a, b, c in filter(None, rim_.values()):
        eye = (a[0] + 30 * (c[0] - a[0]), a[1], a[2] + 30 * (c[2] - a[2]))      # the same for the ground, towards the mountain
        for q in ((a, b, (b[0], b[1] - 16, b[2])), (a, (b[0], b[1] - 16, b[2]), (a[0], a[1] - 16, a[2]))):
            if max(p[1] for p in (a, b)) > 1.5: cliffs.facing(g, q, eye, cliffs.stone(*(sum(p[k] for p in q) / 3 for k in range(3))))
        a, b = ((p[0], formed(*p), p[2]) for p in (a, b)); low_ = [(p[0], p[1] - 16, p[2]) for p in (a, b)]; mid_ = [(a[k] + b[k]) / 2 for k in range(3)]; eye = (mid_[0] + 30 * (mid_[0] - c[0]), mid_[1], mid_[2] + 30 * (mid_[2] - c[2]))
        for t in ((a, b, low_[1]), (a, low_[1], low_[0])):
            for m in (wild, first, opened): cliffs.facing(m, t, eye, cliffs.stone(*(sum(p[k] for p in t) / 3 for k in range(3))))
    # ---- the stream itself, white where it drops; its banks (the ground) cut into it unevenly
    rip = random.Random(5)
    def stone(x, y, z, r, col):
        P = [(x + r * a * R.uniform(0.75, 1.15), y + r * 0.8 * b * R.uniform(0.8, 1.1), z + r * c * R.uniform(0.75, 1.15)) for a, b, c in ((1, 0, 0), (.3, 0, .95), (-.8, 0, .6), (-.8, 0, -.6), (.3, 0, -.95), (.55, .7, .25), (-.2, .8, .5), (-.35, .75, -.45), (.35, .85, -.4))]
        for a, b, c in ((0, 1, 5), (1, 6, 5), (1, 2, 6), (2, 7, 6), (2, 3, 7), (3, 4, 7), (4, 8, 7), (4, 0, 8), (0, 5, 8), (5, 6, 7), (5, 7, 8)): g.tri(P[a], P[b], P[c], col)
    m_ = len(brook.t); rows = []
    for i in range(m_):
        a, b = max(0, i - 1), min(m_ - 1, i + 1); ux, uz = brook.x[b] - brook.x[a], brook.z[b] - brook.z[a]; l = math.hypot(ux, uz); rows.append((brook.x[i], brook.y[i], brook.z[i], -uz / l, ux / l, brook.width(brook.t[i]) + (0.45 if brook.t[i] > 4 else 0)))
    def flows():
        slope_ = [abs(rows[min(m_ - 1, i + 1)][1] - rows[min(m_ - 2, i)][1]) / 0.8 for i in range(m_)]; drops = [q > 0.3 for q in slope_]
        for i in range(m_ - 1):
            a = rows[i]
            for _ in range(0 if slope_[i] > 0.4 else 6): R.random()       # the rest of the mountain stays as it was
            if i > 5 and R.random() < 0.62:
                e = R.choice((-1, 1)); r = R.uniform(0.35, 0.95); o = e * (a[5] + R.uniform(-0.1, 1.3)); x, z = a[0] + a[3] * o, a[2] + a[4] * o; stone(x, ground(x, z) - 0.1, z, r, R.choice(rock))
        # its water has the colours of the river. It lies a little lower than Brook says and reaches as far as the ground lets it, so the edges are as uneven as the banks are
        deep, light = (np.array(rgb(c)) for c in D['extras']['river']['water']); low = [q[1] - 0.42 * step(0.5, 5, brook.t[i]) for i, q in enumerate(rows)]; reach = []
        i = 0
        while i < m_ - 1:                       # each drop is steeper in its middle than the ground below it
            e = i
            while e < m_ - 1 and drops[e]: e += 1
            for k in range(i + 1, e): low[k] = low[i] + (low[e] - low[i]) * step(0.1, 0.9, (k - i) / (e - i))
            i = e + 1
        for i, q in enumerate(rows):
            both = []
            for k in (-1, 1):
                o = 0.6
                while o < 1.75 and ground(q[0] + k * q[3] * o, q[2] + k * q[4] * o) < low[i] + 0.04: o += 0.1
                both.append(1.3 if brook.t[i] < 1.5 else o + 0.25)
            reach.append(both)
        reach = np.array(reach); reach[2:-1] = (reach[1:-2] + 2 * reach[2:-1] + reach[3:]) / 4; reach += np.array([[0.16 * math.sin(t * 1.1 + 2 * k) + 0.14 * math.sin(t * 2.3 + 5 * k) + rip.uniform(-0.1, 0.1) for k in (0, 1)] for t in brook.t]) * np.clip((brook.t - 2) / 3, 0, 1)[:, None]; C_ = 6; net = []
        for i, q in enumerate(rows):
            calm_ = 0 if any(drops[max(0, i - 2):i + 3]) or i < 3 else 1; line = []
            for j in range(C_ + 1):
                inner = 0 < j < C_; o = -reach[i][0] + (reach[i][0] + reach[i][1]) * j / C_ + inner * rip.uniform(-0.17, 0.17); d = inner * rip.uniform(-0.26, 0.26) * (i > 0)
                line.append((q[0] + q[3] * o - q[4] * d, low[i] + (rip.uniform(-0.05, 0.05) * calm_ if inner else 0), q[2] + q[4] * o + q[3] * d))
                if not inner and i > 3: p = line[-1]; line[-1] = (p[0], min(p[1] - 0.34, max(p[1] - 1.2, ground(p[0], p[2]) - 0.1)), p[2])      # tucked under the bank
            net.append(line)
        x, y, z = rows[0][0], rows[0][1], rows[0][2]; dx, dz = brook.x[0] - brook.x[1], brook.z[0] - brook.z[1]; l = math.hypot(dx, dz); net.insert(0, [(p[0] + dx / l * 0.55, p[1] - 0.1, p[2] + dz / l * 0.55) for p in net[0]])      # on over the lip, under the falls
        net.append([(p[0] + spring[2] * 4.5, low[-1], p[2] + spring[3] * 4.5) for p in net[-1]])      # and out of the dark of its cave
        for i in range(len(net) - 1):
            for j in range(C_):
                a, b, c, d = net[i][j], net[i + 1][j], net[i + 1][j + 1], net[i][j + 1]
                for t in (((a, b, c), (a, c, d)) if (i + j) % 2 else ((a, b, d), (b, c, d))):
                    k = 0.3 + 0.4 * rip.random() + (0.25 if j in (0, C_ - 1) else 0); col = deep + (light - deep) * k; col = col * 0.93 if rip.random() < 0.2 else col + (np.array((0.8, 0.95, 0.95)) - col) * (0.22 if rip.random() < 0.12 else 0)
                    g.v += [(*p, *map(float, col), -0.02, 0.0, 0.0) for p in t]
        for i in range(6, m_ - 4):                  # stones along its edges, now and then one in the middle that the water runs around
            for _ in range(rip.choice((0, 1, 1, 2))):
                k = rip.randrange(2); o = (k * 2 - 1) * (reach[i][k] - rip.uniform(-0.25, 0.4)) if rip.random() < 0.93 else rip.uniform(-0.5, 0.5); q = rows[i]
                if not drops[i]: boulder(g, (q[0] + q[3] * o, low[i] - 0.05, q[2] + q[4] * o), 0.2 + 0.62 * rip.random() ** 1.7, rgb(rip.choice(('#8f97a6', '#838b9b', '#7c8a86', '#9aa0a8'))), rip)
        # where it drops: small falls like the big one in town (shaders/cascade.gdshader), and foam below. Models of their own that belong to the falls: see where alps() is called
        brook.white = []; i = 4
        while i < m_ - 3:
            if not drops[i]: i += 1; continue
            e = i
            while e < m_ - 3 and drops[e]: e += 1
            for a, b, foam_ in ((i - 1, e + 1, False), (e - 1, e + 2, True)):
                fine = np.linspace(a, b, (b - a) * 3 + 1); at_ = lambda V, s_: float(np.interp(s_, range(m_), V)); m = Mesh(); L_ = []
                wide = [min(1.9, at_(reach[:, k], (a + b) / 2) - 0.1) for k in (0, 1)]; far_ = 0.0; before = None
                for s_ in fine:
                    x, y, z, nx, nz = (at_([q[k] for q in rows], s_) for k in range(5)); y = at_(low, s_) + (0.2 if foam_ else 0.27) * (1 if foam_ else min(1, (s_ - a) / 0.6)); far_ += math.dist(before, (x, y, z)) if before else 0; before = (x, y, z)
                    L_.append([((x + nx * o, y + (0 if foam_ else 0.05 * math.sin(u * 7 + a)), z + nz * o), (s_ - a) / (b - a) if foam_ else far_, u) for u in np.linspace(-1, 1, 9) for o in [(wide[0] if u < 0 else wide[1]) * u]])
                look = (sum(wide) * 20 / 255, (a * 37 % 256) / 255, 1.0 if foam_ else 0.5)
                for A_, B_ in zip(L_, L_[1:]):
                    for j in range(8):
                        for t in ((A_[j], B_[j], B_[j + 1]), (A_[j], B_[j + 1], A_[j + 1])): m.v += [((lambda f: f[0])(brook.frame(p[0], p[2])), p[1], (lambda f: f[1])(brook.frame(p[0], p[2])), *look, far__, float(u), 0.0) for p, far__, u in t]
                brook.white.append(m)
            i = e + 1
    flows()
    town = np.array([p[:2] for q in D['traffic']['paths'] if not q.get('outer') for p in q['pts']]); lanes = np.concatenate([town, ways[[dist(*p) < 60 for p in ways]]])
    doors += [q for q in rim if np.hypot(town[:, 0] - q[0], town[:, 1] - q[1]).min() > 6.5]
    # ---- trodden paths: from every hut down to a street. Who comes from further up walks on what is trodden already, so a few trails go up the hillside and the ways to the huts leave them at a flat angle
    cell = 2.0; ox, oz = -170, -160; nx_, nz_ = 170, 160; high = np.zeros((nx_, nz_)); wall = np.zeros((nx_, nz_), bool)
    H = np.array(homes)
    own_wall = lambda x, z: any(math.hypot(q['x'] - x, q['z'] - z) < max(q['w'], q['d']) * 0.56 for q in [*D['sites'].values(), *D['transit']])
    # everything that stands in the town: houses, troughs, tables, woodpiles, fences and trees, on a grid of half metres
    taken_ = np.zeros((nx_ * 4, nz_ * 4), bool)
    for name in glob.glob(f'tools/raw/{city}/static*.bin'):
        v = np.fromfile(name, np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]
        if abs(v[:, :, 0]).max() > 250: continue      # the hills of the web version
        v = v[np.fromfile(name[:-4] + '.what', np.uint8) == 1]; v = v[(v[:, :, 1].max(1) > 0.4) & (v[:, :, 1].min(1) < 3) & (abs(v[:, :, 0]).max(1) < 165) & (abs(v[:, :, 2]).max(1) < 155)]
        for a in range(7):
            for b in range(7 - a): q = v[:, 0] * (a / 6) + v[:, 1] * (b / 6) + v[:, 2] * ((6 - a - b) / 6); taken_[((q[:, 0] - ox) * 2).astype(int), ((q[:, 2] - oz) * 2).astype(int)] = True
    for q in D['trees']:
        for i in range(0, len(q['at']), 16):
            x, z = q['at'][i + 12], q['at'][i + 14]
            if dist(x, z) < -2.2: taken_[int((x - ox) * 2), int((z - oz) * 2)] = True
    room_ = taken_.copy()                       # with room for the path itself
    for a in range(-3, 4):
        for b in range(-3, 4):
            if a * a + b * b < 5: room_ |= np.roll(taken_, (a, b), (0, 1))
    blocked = lambda x, z: bool(room_[int((x - ox) * 2), int((z - oz) * 2)])
    far = np.zeros((nx_, nz_), bool); goal = np.zeros((nx_, nz_), bool); hard = np.zeros((nx_, nz_), bool); node = {}      # node = the clear spot in a cell
    for i in range(nx_):
        for j in range(nz_):
            x, z = ox + i * cell, oz + j * cell; e = dist(x, z)
            if e > 48 or e < -52: far[i, j] = True; continue
            high[i, j] = max(ground(x, z), 0); a, t = ski(x, z); fa, ft = brook.frame(x, z); q = portal(x, z)
            goal[i, j] = np.hypot(lanes[:, 0] - x, lanes[:, 1] - z).min() < 4.6 and not (z < -52 and x < 36)      # nobody climbs down to the mouth of the road tunnel
            clear = [(a, b) for a, b in ((0, 0), (.5, 0), (-.5, 0), (0, .5), (0, -.5), (.5, .5), (-.5, .5), (.5, -.5), (-.5, -.5), (.9, 0), (-.9, 0), (0, .9), (0, -.9)) if not blocked(x + a, z + b) and not (abs(x + a - X) < 4 and z > north - 14 and not goal[i, j])]; hard[i, j] = not clear; node[(i, j)] = (x + clear[0][0], z + clear[0][1]) if clear else (x, z)
            wall[i, j] = np.hypot(bed[:, 0] - x, bed[:, 1] - z).min() < 9 or abs(node[(i, j)][0] - X) < 4 and north - 14 < z < south + 14 or -31.5 < a < 22.5 and t > -14 and t < 84 or (lambda q: abs(q[0]) < 11 and -20 < q[1] < 8)(bore(x, z)) or on_spa(*spa(x, z), 1) or (lambda q: abs(q[0]) < 33 and -15 < q[1] < 4 or -42 < q[0] < 74 and 0 < q[1] < 90)(steg(x, z)) or abs(fa) < 9 and -9 < ft < 15 or brook.near(x, z)[0] < 5 or q[1] < 9 and -4 < q[0] < 5 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 4.4 or e < 1 and own_wall(x, z)
    ways_ = 0; net = []; joined = []; walked = []; used = {}      # joined: (which trail it leaves, at which of its points). walked: how many huts lie behind each point. used: cell -> (trail, point)
    at_cell = lambda p: (round((p[0] - ox) / cell), round((p[1] - oz) / cell)); ill = lambda p: blocked(*p) or wall[at_cell(p)] and not goal[at_cell(p)]
    close = {(i, j): 0.6 * max(0.0, 1 - (float(np.hypot(H[:, 0] - ox - i * cell, H[:, 1] - oz - j * cell).min()) - 4.4) / 4) + 0.7 * noise(i / 5 + 7, j / 5 + 19) for i in range(nx_) for j in range(nz_) if not far[i, j]}      # nobody walks along under the windows of others, nor straight over a meadow
    soft_turn = lambda P, n: [P[0]] + [tuple((a[o] + 2 * b[o] + c[o]) / 4 for o in (0, 1)) for a, b, c in zip(P, P[1:], P[2:])] + [P[-1]] if n else P
    def even_out(P, gap):
        L = [0]
        for a, b in zip(P, P[1:]): L.append(L[-1] + math.dist(a, b))
        m_ = max(3, round(L[-1] / gap)); return [tuple(float(np.interp(k / m_ * L[-1], L, [p[o] for p in P])) for o in (0, 1)) for k in range(m_ + 1)]
    for x0, z0, hx, hz, _ in sorted(doors, key=lambda q: dist(q[0], q[1])):
        s0 = at_cell((x0, z0)); best = {s0: 0.0}; prev = {}; todo = [(0.0, s0)]; end = None
        while todo:
            d0, q = heapq.heappop(todo)
            if d0 > best[q]: continue
            if goal[q]: end = q; break
            for a in (-2, -1, 0, 1, 2):
                for b in (-2, -1, 0, 1, 2):
                    if math.gcd(a, b) != 1: continue
                    o = (q[0] + a, q[1] + b)
                    if not (0 <= o[0] < nx_ and 0 <= o[1] < nz_) or far[o] or (hard[o] or wall[o] and not goal[o]) and math.dist(o, s0) > 2.6: continue
                    if math.dist(o, s0) > 2.6 and any(blocked(*(node[q][h] * (1 - w) + node[o][h] * w for h in (0, 1))) for w in (0.25, 0.5, 0.75)): continue
                    l = math.hypot(a, b) * cell; up = abs(high[o] - high[q]) / l; c1 = d0 + l * (0.3 if q in used and o in used else 1 + close.get(o, 0) + 20 * up * up + 55 * max(0, up - 0.25))
                    if c1 < best.get(o, 1e9): best[o] = c1; prev[o] = q; heapq.heappush(todo, (c1, o))
        if end is None: print("no path to the hut at", round(hx), round(hz)); continue
        line_ = [end]
        while line_[-1] != s0: line_.append(prev[line_[-1]])
        k = next((i for i in range(len(line_) - 1, -1, -1) if line_[i] in used), None); joins = None      # where it comes to a trail for the first time
        if k is not None:
            i, at_ = used[line_[k]]; O = net[i]; at_ = min(range(len(O)), key=lambda n: math.dist(O[n], node[line_[k]])); joins = (i, at_); P = [node[q] for q in line_[k + 1:]] + [(x0, z0)]
            while len(P) > 1 and min(math.dist(P[0], p) for p in O) < 2.6: del P[0]
            u = np.subtract(O[min(len(O) - 1, at_ + 4)], O[max(0, at_ - 4)]); v = np.subtract(P[0], O[at_]); back = float(u @ v) < -0.25 * float(np.hypot(*u) * np.hypot(*v))
            lead = O[at_:at_ + 7][::-1] if back else O[max(0, at_ - 6):at_ + 1]; P = lead[::2] + ([lead[-1]] if len(lead) % 2 == 0 else []) + P      # a few steps on the trail itself, then away from it at a flat angle
        else:
            P = [node[q] for q in line_] + [(x0, z0)]
            near_ = sorted((math.dist(q, P[0]), *q) for q in lanes[np.hypot(lanes[:, 0] - P[0][0], lanes[:, 1] - P[0][1]) < 9].tolist())
            q = next((q[1:] for q in near_ if not any(blocked(*(q[h + 1] + (P[0][h] - q[h + 1]) * w for h in (0, 1))) for w in np.arange(min(1, 3.6 / max(q[0], 0.1)), 1.01, 0.1))), near_[0][1:]); l = math.dist(q, P[0]); P = [tuple(q[k] + (P[0][k] - q[k]) * min(1, 2.2 / max(l, 0.1)) for k in (0, 1))] + P      # under the edge of the pavement
        dx_, dz_ = hx - x0, hz - z0; l = math.hypot(dx_, dz_) or 1; far_ = next((k * 0.2 for k in range(18) if taken_[int((x0 + dx_ / l * k * 0.2 - ox) * 2), int((z0 + dz_ / l * k * 0.2 - oz) * 2)]), 1.9)
        if far_ > 0.6: P.append((x0 + dx_ / l * (far_ - 0.3), z0 + dz_ / l * (far_ - 0.3)))      # right up to the door
        while len(P) > 2 and math.dist(P[-1], P[-2]) < 2.0: del P[-2]
        for _ in range(2): P = [P[0]] + [(a[0] * k + b[0] * (1 - k), a[1] * k + b[1] * (1 - k)) for a, b in zip(P, P[1:]) for k in (0.75, 0.25)] + [P[-1]]
        P = even_out(P, 0.8); is_ill = [ill(p) for p in P]
        # the search goes from square to square: that is smoothed away, as far as nothing stands there; a spot that would end up in something stays where it is
        for _ in range(34):
            Q = soft_turn(P, 1); new = [ill(p) for p in Q]; keep_ = [n_ and not o for n_, o in zip(new, is_ill)]
            P = [p if k else q for p, q, k in zip(P, Q, keep_)]; is_ill = [o if k else n_ for o, n_, k in zip(is_ill, new, keep_)]
        # feet do not draw curves with a compass: it swings a little from side to side, but neither at the door nor where it begins
        me = len(net); Q = []
        for k, p in enumerate(P):
            a, b = P[max(0, k - 1)], P[min(len(P) - 1, k + 1)]; l = math.dist(a, b) or 1; o = 1.5 * (noise(k * 0.8 / 5.5 + 13 * me, 3.3) - 0.5) * min(1, max(0, k - 7) / 6) * min(1, (len(P) - 1 - k) / 6); q = (p[0] - (b[1] - a[1]) / l * o, p[1] + (b[0] - a[0]) / l * o); Q.append(p if ill(q) else q)
        P = Q
        for _ in range(3): P = soft_turn(P, 1)
        P = even_out(P, 0.8); net.append(P); joined.append(joins); walked.append(np.ones(len(P))); ways_ += 1
        while joins: i, k = joins; walked[i][:k + 1] += 1; joins = joined[i]
        for k, p in enumerate(P):
            i, j = at_cell(p)
            if math.dist(p, (ox + i * cell, oz + j * cell)) < 1.5: used.setdefault((i, j), (me, k))
    json.dump([[(round(x, 2), round(z, 2)) for x, z in P] for P in net], open(f'tools/raw/{city}/paths.json', 'w'))      # for tools/relief.py: the ground under them is even
    if os.environ.get('MAPS'): np.savez(os.environ['MAPS'], hard=hard, wall=wall, goal=goal, far=far, doors=np.array([q[:2] for q in doors]), net=np.array([(x, z, i, k == 0, k == len(P) - 1, joined[i] is not None, ground(x, z)) for i, P in enumerate(net) for k, (x, z) in enumerate(P)], float), taken=taken_, lanes=lanes)
    print(city, 'path points on something', sum(blocked(*p) and taken_[int((p[0] - ox) * 2), int((p[1] - oz) * 2)] for P in net for p in P[3:-3]), 'of', sum(map(len, net)))
    # the lawn of the town rises a little towards its border: the paths lie on top of it
    v = np.concatenate([np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9)[np.fromfile(f[:-4] + '.what', np.uint8) == 2][:, :, :3] for f in glob.glob(f'tools/raw/{city}/static*.bin')]); v = v[(abs(v[:, :, 0]).max(1) < 170) & (abs(v[:, :, 2]).max(1) < 160)]; v = v[[dist(*c) < 6 for c in v[:, :, [0, 2]].mean(1)]]
    A_, U_, V_ = v[:, 0], v[:, 1] - v[:, 0], v[:, 2] - v[:, 0]; K_ = U_[:, 0] * V_[:, 2] - V_[:, 0] * U_[:, 2]; ok_ = abs(K_) > 1e-6; A_, U_, V_, K_ = A_[ok_], U_[ok_], V_[ok_], K_[ok_]
    def lawn(x, z):
        if dist(x, z) > 1.5: return -0.07
        p, q = x - A_[:, 0], z - A_[:, 2]; a, b = (p * V_[:, 2] - V_[:, 0] * q) / K_, (U_[:, 0] * q - p * U_[:, 2]) / K_; on = (a >= 0) & (b >= 0) & (a + b <= 1); return float((A_[:, 1] + a * U_[:, 1] + b * V_[:, 1])[on].max()) if on.any() else -0.07
    turf = lambda x, z: max(lawn(x, z), 0.055 if dist(x, z) < -0.3 else -0.07)      # also where it runs under the pavement
    # the hill makes room for its paths: where one goes the slope is cut and filled to an even tread, that runs out softly to both sides
    knots = []
    for P in net:
        y = np.array([max(ground(x, z), turf(x, z)) for x, z in P]); w_ = np.exp(-(np.arange(-10, 11) / 5.0) ** 2); y = np.convolve(np.pad(y, 10, mode='edge'), w_ / w_.sum(), 'valid'); m_ = np.exp(-np.arange(len(P)) * 0.8 / 3.0)
        if knots:                               # as high as the trail it leaves, as long as it goes along with it
            d_, i_ = cKDTree(np.array(knots)[:, :2]).query(P); on_ = 0
            while on_ < len(P) and d_[on_] < 0.9: y[on_] = knots[i_[on_]][2]; on_ += 1
            if 0 < on_ < len(P): y[on_:] += (y[on_ - 1] - y[on_]) * np.exp(-np.arange(len(P) - on_) * 0.8 / 3.0)
        knots += [(x, z, float(h)) for (x, z), h in zip(P, y)]
    if knots:
        K = np.array(knots); tree_ = cKDTree(K[:, :2])
        def bench(x, y, z):
            if y < -0.3 or dist(x, z) < 1.0 or brook.near(x, z)[0] < 4: return y
            d_, i_ = tree_.query((x, z), 4)
            if d_[0] > 4.6: return y
            w = 1 / (d_ + 0.05) ** 2; return y + (float((K[i_, 2] * w).sum() / w.sum()) - 0.04 - y) * (1 - step(1.7, 4.6, float(d_[0]))) * step(-0.3, 0.3, y) * step(1, 3.5, dist(x, z))
        for i in range(first_ground, last_ground): p = g.v[i]; g.v[i] = (p[0], bench(*p[:3]), *p[2:])
        for m in (wild, first, opened):
            for i, p in enumerate(m.v): m.v[i] = (p[0], bench(*p[:3]), *p[2:])
        raw_pieces = pieces; pieces = lambda i, j: [tuple((p[0], bench(*p), p[2]) for p in t) for t in raw_pieces(i, j)]; cells.clear()
    # They are no strips on top of the grass: the ground itself is cut along their edges and gets the colour of trodden earth. Where the grass begins is told corner by corner (kind 22 of the
    # shader, as in tools/verge.py): it creeps in from both sides, blade by blade
    steps_ = []; blobs = []
    for me, P in enumerate(net):
        n_ = len(P); half = np.array([0.84 + 0.13 * min(3.0, math.log2(w)) + 0.34 * (noise(k * 0.8 / 3.1 + 5 * me, 8.7) - 0.5) for k, w in enumerate(walked[me])]); half[-4:] += (0.15, 0.4, 0.6, 0.6)      # worn wide in front of the door
        if joined[me] is not None: half[:14] = np.minimum(half[:14], 0.84 + 0.13 * min(3.0, math.log2(walked[me][0])))
        disc = [Point(p).buffer(float(h), quad_segs=3) for p, h in zip(P, half)]; blobs += [a.union(b).convex_hull for a, b in zip(disc, disc[1:])]
        y = [k_[2] for k_ in knots[sum(map(len, net[:me])):][:n_]]; far_ = 0.0
        for k in range(4, n_ - 3):              # where it is steep, steps: a log across, held by the earth behind it
            up = (y[k + 1] - y[k - 1]) / 1.6; far_ += abs(up) * 0.8
            if abs(up) > 0.3 and far_ > 0.42 and dist(*P[k]) > 1: far_ = 0.0; steps_.append((P[k - 1], P[k + 1], float(half[k]) - 0.32))
    TROD = unary_union(blobs).buffer(-0.02).simplify(0.04) if blobs else Polygon(); core = TROD.buffer(-0.34, quad_segs=2); shapely.prepare(TROD); earth = [np.array(rgb(c)) for c in ('#b59c74', '#a98f68', '#c0a982', '#b3a184')]; soil = np.random.default_rng(9)
    HUES = np.array([rgb(c) for c in ('#7fbb50', '#86c257', '#7fb548', '#7cb152', '#86b548')])
    def tread(v):
        """Triangles [n, 3, 9] of the ground, cut along the paths: which of them go, and what comes instead"""
        flat_ = shapely.polygons(v[:, :, (0, 2)]); at_ = np.flatnonzero(shapely.intersects(TROD, flat_) & (shapely.area(flat_) > 1e-6)); new, src = [], []
        for i in at_:
            t = v[i]; e1, e2 = t[1] - t[0], t[2] - t[0]; det = e1[0] * e2[2] - e2[0] * e1[2]; up_ = e1[2] * e2[0] - e1[0] * e2[2] > 0
            hue = int(np.abs(HUES - t[0, 3:6]).sum(1).argmin()); inner = flat_[i].intersection(TROD)
            for part, in_ in ((flat_[i].difference(TROD), False), (inner.difference(core), True), (inner.intersection(core), True)):
                for q in getattr(part, 'geoms', [part]):
                    if q.geom_type != 'Polygon' or q.area < 1e-5: continue
                    for r in shapely.constrained_delaunay_triangles(q).geoms:
                        o = np.array(r.exterior.coords)[:3]
                        if r.area < 1e-5: continue
                        if ((o[1, 1] - o[0, 1]) * (o[2, 0] - o[0, 0]) - (o[1, 0] - o[0, 0]) * (o[2, 1] - o[0, 1]) > 0) != up_: o = o[::-1]
                        a, b = ((o[:, 0] - t[0, 0]) * e2[2] - e2[0] * (o[:, 1] - t[0, 2])) / det, (e1[0] * (o[:, 1] - t[0, 2]) - (o[:, 0] - t[0, 0]) * e1[2]) / det
                        f = t[0] + a[:, None] * e1 + b[:, None] * e2; f[:, 0], f[:, 2] = o[:, 0], o[:, 1]
                        if in_:
                            m = o.mean(0); w = min(2.999, max(0, 3 * noise(m[0] / 3.7 + 9, m[1] / 3.7 + 2) + soil.uniform(-0.25, 0.25))); k = int(w); f[:, 3:6] = earth[k] * (1 - w + k) + earth[k + 1] * (w - k)
                            f[:, 6:8] = 0; f[:, 8] = 22 * 1048576 + np.minimum(np.round(shapely.distance(shapely.boundary(TROD), shapely.points(o)) / 0.02), 511) * 2048 + hue * 4 + 2
                        new.append(f); src.append(i)
        return at_, np.array(new).reshape(-1, 3, 9), np.array(src, int)
    if blobs:
        v = np.array(g.v, float).reshape(-1, 3, 9); c = v[:, 0, 3:6]; nn = np.cross(v[:, 1, :3] - v[:, 0, :3], v[:, 2, :3] - v[:, 0, :3]); k = np.arange(len(v)) * 3; hill_ = (k >= first_ground) & (k < last_ground); pick_ = np.flatnonzero((hill_ | (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.2)) & (abs(v[:, :, 6:8]).max((1, 2)) == 0) & np.isin(v[:, 0, 8] // 1048576, (0, 21)) & (abs(nn[:, 1]) > 0.3 * np.linalg.norm(nn, axis=1)))
        out_, new, _ = tread(v[pick_]); stay = np.ones(len(v), bool); stay[pick_[out_]] = False; g.v = [tuple(p) for t in np.concatenate([v[stay], new]).tolist() for p in t]; print(city, 'the ground under the paths:', len(out_), '->', len(new), 'triangles')
        # the lawn of the town in the same way. What it was like before is kept, so that this step can run again
        read_ = lambda f: open(f, 'rb').read()
        for own_ in sorted(f[:-4] for f in glob.glob(f'tools/raw/{city}/static*.bin')):
            mark_ = own_.replace('static', 'lawn_')
            if os.path.exists(mark_ + '.md5') and open(mark_ + '.md5').read() == hashlib.md5(read_(own_ + '.bin')).hexdigest(): shutil.copy(mark_ + '.old', own_ + '.bin'); shutil.copy(mark_ + '.what', own_ + '.what')
            v = np.fromfile(own_ + '.bin', '<f4')[1:].reshape(-1, 3, 9).astype(float); w = np.fromfile(own_ + '.what', np.uint8); c = v[:, 0, 3:6]; y = v[:, :, 1]; nn = np.cross(v[:, 1, :3] - v[:, 0, :3], v[:, 2, :3] - v[:, 0, :3])
            pick_ = np.flatnonzero((w > 0) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.2) & (y.max(1) < 0.3) & (y.min(1) > -0.3) & (abs(nn[:, 1]) > 0.8 * np.linalg.norm(nn, axis=1)) & (abs(v[:, :, 6:8]).max((1, 2)) == 0) & np.isin(v[:, 0, 8] // 1048576, (0, 21)))
            if not len(pick_): continue
            out_, new, src = tread(v[pick_])
            if not len(out_): continue
            shutil.copy(own_ + '.bin', mark_ + '.old'); shutil.copy(own_ + '.what', mark_ + '.what'); stay = np.ones(len(v), bool); stay[pick_[out_]] = False; t = np.concatenate([v[stay], new])
            np.concatenate([[len(t) * 3], t.ravel()]).astype('<f4').tofile(own_ + '.bin'); np.concatenate([w[stay], w[pick_[src]]]).astype(np.uint8).tofile(own_ + '.what'); open(mark_ + '.md5', 'w').write(hashlib.md5(read_(own_ + '.bin')).hexdigest())
    surface = lambda x, z: max(ground(x, z), turf(x, z)); pr = np.random.default_rng(29)
    for a, b, h in steps_:
        l = math.dist(a, b); ux, uz = -(b[1] - a[1]) / l, (b[0] - a[0]) / l; x, z = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2; k = pr.uniform(-0.12, 0.12); y0, y1 = (surface(x + ux * o, z + uz * o) for o in (-h, h)); g.v.extend(box((-h, -0.16, -0.085), (h, 0.075, 0.085), rgb(('#7d5a3c', '#6f4f35', '#89674a')[int(pr.integers(3))]), math.atan2(-uz, ux) + k, (x, min(y0, y1) * 0.5 + max(y0, y1) * 0.5, z)))
    for me, P in enumerate(net):                # stones that lie beside it, pushed aside by many feet
        for k in range(8, len(P) - 5):
            if pr.random() > 0.085 or dist(*P[k]) < 1.5: continue
            a, b = P[k - 1], P[k + 1]; l = math.dist(a, b) or 1; o = float(pr.choice((-1, 1))) * pr.uniform(0.75, 1.25); x, z = P[k][0] - (b[1] - a[1]) / l * o, P[k][1] + (b[0] - a[0]) / l * o; r = 0.13 + 0.26 * pr.random() ** 2
            if TROD.distance(Point(x, z)) > r * 0.3: cliffs.lump(g, (x, ground(x, z) + r * 0.15, z), (r * 1.2, r * 0.8, r), pr, 0.1, 9)
    trod = np.array([p for P in net for p in P]) if net else np.zeros((1, 2))
    green, white = [], []; H = np.array(homes)
    for _ in range(26000):
        x, z = R.uniform(-330, 330), R.uniform(-320, 320); e = dist(x, z)
        if not -28 < e < 150 or R.random() < max(0, e - 55) / 90 or e < 9 and busy(x, z) and not (brook.near(x, z)[0] < 30 and ground(x, z) > 1.2) and lift(x, z) < 1 and not on_spa(*spa(x, z)): continue
        wood = noise(x / 26 + 3, z / 26 + 50)
        if on_spa(*spa(x, z)): wood += 0.4
        if brook.near(x, z)[0] < 11: wood += 0.25          # firs line the stream
        if tunnel.of(x, z)[0] > 5 and tunnel.over(x, z) < 26: wood += 0.4      # and stand on the mountain over the road
        if wood < 0.2 + max(0, 16 - e) * 0.011 * (brook.near(x, z)[0] > 30) or not free(x, z, 1.5) or np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() < 2.3 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 6.2: continue
        around = [ground(x + p, z + q) for p, q in ((0, 0), (.7, 0), (-.7, 0), (0, .7), (0, -.7))]; y = min(around)
        if max(around) - y > 2.4: continue             # not on a bare wall of rock
        if y > SNOW(x, z) + 1 or y > SNOW(x, z) - 6 and R.random() < 0.55: continue
        k = 0.62 + 0.85 * R.random() ** 0.8 * (1 - 0.4 * float(step(SNOW(x, z) - 14, SNOW(x, z), y))); a = R.random() * 6.28; co, si = math.cos(a) * k, math.sin(a) * k
        (white if y > SNOW(x, z) - 1.5 * R.random() else green).extend(round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, max(-0.1, y - 0.5), z, 1))
    # cows graze on the meadows near the huts and at the edge of town
    herd = []; G_ = np.array([(green + white)[i + 12: i + 15: 2] for i in range(0, len(green + white), 16)])
    for _ in range(30000):
        x, z = R.uniform(-110, 115), R.uniform(-100, 100)
        if len(herd) >= 26 * 16: break
        if not 1 < dist(x, z) < 30 or x + z > 30 and R.random() < 0.8 or busy(x, z) or not free(x, z, 1.5) or np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() < 2.6 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 6: continue
        for _ in range(R.choice((2, 3, 4))):
            a, b = x + R.uniform(-4, 4), z + R.uniform(-4, 4); y = [ground(a + p, b + q) for p, q in ((0, 0), (.8, 0), (-.8, 0), (0, .8), (0, -.8))]
            if max(y) - min(y) > 0.7 or y[0] > SNOW(a, b) - 13 or busy(a, b) or not free(a, b, 0.5) or np.hypot(H[:, 0] - a, H[:, 1] - b).min() < 5 or np.hypot(G_[:, 0] - a, G_[:, 1] - b).min() < 1.7 or np.hypot(trod[:, 0] - a, trod[:, 1] - b).min() < 1.8 or any(math.hypot(herd[i + 12] - a, herd[i + 14] - b) < 2 for i in range(0, len(herd), 16)): continue
            k = R.uniform(0.95, 1.15); w = R.random() * 6.28; co, si = math.cos(w) * k, math.sin(w) * k; herd.extend(round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, a, min(y) - 0.04, b, 1))
    # ribs of bare rock that break through the slopes, each with a few steep blocks side by side
    rq = np.random.default_rng(17)
    def crag(x, z, size): cliffs.outcrop(g, x, z, size * 0.85, ground, rq)
    ribs = 0; stand = [(0.0, 0.0)]; T_ = np.array([(green + white)[i + 12: i + 15: 2] for i in range(0, len(green + white), 16)])
    for _ in range(30000):
        x, z = R.uniform(-150, 150), R.uniform(-140, 140); e = dist(x, z); size = R.uniform(1.1, 2.3)
        if not (5 < e < 60 or lift(x, z) > 3) or ribs >= 95 or not free(x, z, 4.5) or ground(x, z) < 1.2 or np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() < 6 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 10.5 or brook.near(x, z)[0] < 8 or min(math.dist((x, z), q) for q in stand) < 9 or ground(x, z) > SNOW(x, z) - 6 or np.hypot(T_[:, 0] - x, T_[:, 1] - z).min() < 1.6 or np.hypot(solid[:, 0] - x, solid[:, 1] - z).min() < 13: continue
        crag(x, z, size); stand.append((x, z)); ribs += 1
    # what grows between and above the trees: mountain pine and alpine roses up to the bare rock, dead trees and fallen ones in the wood
    under = {'dwarf': [], 'rose': [], 'snag': [], 'log': []}; T3 = cKDTree(T_); taken3 = {}
    for _ in range(30000):
        x, z = R.uniform(-150, 150), R.uniform(-140, 140); e = dist(x, z)
        if not (6 < e < 75 or lift(x, z) > 3) or not free(x, z, 1) or any(math.hypot(a - x, b - z) < 1.7 for i in range(-1, 2) for j in range(-1, 2) for a, b in taken3.get((int(x // 3) + i, int(z // 3) + j), ())): continue
        y = ground(x, z); line = SNOW(x, z); q = R.random(); wood = noise(x / 26 + 3, z / 26 + 50); near3 = T3.query((x, z))[0]; patch = noise(x / 8 + 33, z / 8 + 71)
        what = 'dwarf' if line - 19 < y < line - 1 and patch > 0.52 and near3 > 1.6 else 'rose' if 9 < y < line - 5 and patch < 0.33 and near3 > 1.2 else 'snag' if wood > 0.45 and y > 5 and q < 0.05 and near3 > 1.5 else 'log' if wood > 0.4 and y > 2 and q > 0.94 and near3 > 1.9 else None
        if not what or len(under[what]) >= {'dwarf': 330, 'rose': 260, 'snag': 34, 'log': 40}[what] * 16 or y < 0.8 or np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() < 2.2 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 6 or brook.near(x, z)[0] < 4: continue
        around = [ground(x + p, z + q_) for p, q_ in ((.6, 0), (-.6, 0), (0, .6), (0, -.6))]
        if max(around) - min(around) > (0.5 if what == 'log' else 1.7): continue
        k = R.uniform(0.75, 1.35); a = R.random() * 6.28; co, si = math.cos(a) * k, math.sin(a) * k; under[what].extend(round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, max(min(around), y - 0.3) - 0.05, z, 1)); taken3.setdefault((int(x // 3), int(z // 3)), []).append((x, z))
    # boulders, bushes and flowers on the meadows
    petals = [rgb(c) for c in ('#ffffff', '#ffd84d', '#f7a8c9', '#b9a4f0')]; bush = [rgb(c) for c in ('#5f9f50', '#6fae49', '#4f8f48')]; away = lambda x, z, r: free(x, z, 1) and np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() > 1.4 + r and np.hypot(H[:, 0] - x, H[:, 1] - z).min() > 5.6 + r
    for _ in range(2600):
        x, z = R.uniform(-150, 150), R.uniform(-140, 140); e = dist(x, z)
        if not (-2 < e < 44 or lift(x, z) > 1) or not away(x, z, 0.6): continue
        y = ground(x, z); kind = noise(x / 11 + 70, z / 11 + 14)
        if y > SNOW(x, z) - 8: continue
        if kind > 0.6:
            for _ in range(5): a, b = x + R.uniform(-1.6, 1.6), z + R.uniform(-1.6, 1.6); h = ground(a, b); c = R.choice(petals); g.quad((a - 0.13, h + 0.16, b), (a, h + 0.2, b + 0.13), (a + 0.13, h + 0.16, b), (a, h + 0.2, b - 0.13), c)
        elif kind < 0.24 and R.random() < 0.5: k = R.uniform(0.3, 1.0); cliffs.lump(g, (x, y + 0.15 * k, z), (k, 0.75 * k, 0.85 * k), rq, 0.3, 10)
        elif 0.3 < kind < 0.37 and R.random() < 0.7: stone(x, y - 0.1, z, R.uniform(0.5, 1.0), R.choice(bush))      # in thickets, not one here and one there
    # ---- no plain green: grass, flowers, bushes and stones wherever the lawn is empty, on the grid of half metres
    N_, M_ = taken_.shape; shape = lambda t: [((p[0] - ox) * 2, (p[2] - oz) * 2) for p in t]; lawn_ = Image.new('L', (N_, M_), 1); pen = ImageDraw.Draw(lawn_); full = Image.new('L', (N_, M_), 0); ink = ImageDraw.Draw(full); flat_ = []
    for name in glob.glob(f'tools/raw/{city}/static*.bin'):
        v = np.fromfile(name, np.float32)[1:].reshape(-1, 3, 9); w = np.fromfile(name[:-4] + '.what', np.uint8); v = v[(w > 0) & (v[:, :, 1].max(1) < 0.4) & (v[:, :, 1].min(1) > -0.05) & (abs(v[:, :, 0]).min(1) < 170) & (abs(v[:, :, 2]).min(1) < 160)]; flat_ += list(v)
    for t in sorted(flat_, key=lambda t: t[:, 1].mean()): c = t[0, 3:6]; pen.polygon(shape(t), fill=int(c[1] > c[0] * 1.08 and c[1] > c[2] * 1.3))
    for name in ('bus_stops', 'gelato', 'cafes', 'lights', 'termini_5', 'parking_5'):
        if os.path.exists(f'tools/raw/{city}/{name}.bin'):
            for t in np.fromfile(f'tools/raw/{city}/{name}.bin', np.float32)[1:].reshape(-1, 3, 9): ink.polygon(shape(t), fill=1, outline=1)
    for q, m in [(q, 5) for q in D['sites'].values()] + [(q, 3) for q in D['transit'] if q['id'] != 'falls'] + [({**q, 'w': 11, 'd': 11}, 1) for q in D['plots']]:
        c_, s_ = math.cos(q['ry']), math.sin(q['ry']); a, b = q['w'] / 2 + m, q['d'] / 2 + m; ink.polygon(shape([(q['x'] + i * a * c_ + j * b * s_, 0, q['z'] - i * a * s_ + j * b * c_) for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), fill=1)
    for k in range(6):                          # the falls, their pool and the stream to the river
        for t in np.fromfile(f'tools/raw/{city}/falls_{k}.bin', np.float32)[1:].reshape(-1, 3, 9): ink.polygon(shape(t), fill=1, outline=1)
    for q in D['traffic']['paths']: ink.line(shape([(p[0], 0, p[1]) for p in q['pts']]), fill=1, width=11)      # the streets, up to where they are laid again
    no = taken_ | (np.array(full).T > 0) | (np.array(lawn_).T == 0); gr = D['grid']; ok_ = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:gr['W'] * gr['H']].reshape(gr['H'], gr['W'])
    for j, i in np.argwhere(ok_ > 0): no[int((gr['X0'] + i * gr['S'] - ox) * 2), int((gr['Z0'] + j * gr['S'] - oz) * 2)] = True
    for x, z in trod.tolist():
        if abs(x) < 165 and abs(z) < 155: no[int((x - ox) * 2) - 1:int((x - ox) * 2) + 3, int((z - oz) * 2) - 1:int((z - oz) * 2) + 3] = True
    apart_ = np.zeros(no.shape, np.uint8); grow = no.copy()
    for k in range(1, 15):                      # half metres to the nearest thing
        apart_[~grow] = k; up_ = grow.copy()
        for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) + (((1, 1), (-1, -1), (1, -1), (-1, 1)) if k % 2 else ()): up_ |= np.roll(grow, (a, b), (0, 1))
        grow = up_
    round_ = next(t for t in D['trees'] if t['name'] == 'tree1')['at']; grove = []      # firs and a few round trees on the lawns of the valley, in loose groups
    for _ in range(30000):
        x, z = R.uniform(-100, 110), R.uniform(-95, 118); e = dist(x, z)
        if e > 6 or len(grove) >= 270: continue
        far_ = int(apart_[int((x - ox) * 2), int((z - oz) * 2)]); near_ = min((math.hypot(a - x, b - z) for a, b in grove), default=9)
        if far_ < 4 or near_ < 2.5 or (lambda q: -31 < q[0] < 22 and -14 < q[1] < 84)(ski(x, z)) or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 6 or abs(x - X) < 5 or np.hypot(bed[:, 0] - x, bed[:, 1] - z).min() < 7.4 or R.random() > (0.85 if noise(x / 11 + 8, z / 11 + 3) > 0.53 else 0.0): continue
        around = [ground(x + p, z + q) for p, q in ((0, 0), (.8, 0), (-.8, 0), (0, .8), (0, -.8))]; y = max(min(around), lawn(x, z) if e < 1 else -9)
        if max(around) - min(around) > 1.2 or e < -2 and lawn(x, z) < -0.05: continue
        k = R.uniform(0.62, 0.98); a = R.random() * 6.28; leafy = noise(x / 24 + 31, z / 24 + 6) > 0.6; co, si = math.cos(a) * k, math.sin(a) * k; grove.append((x, z)); (round_ if leafy else green).extend(round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, y - (0.02 if leafy else 0.5 * k), z, 1))
    print(city, 'trees in the valley', len(grove))
    low = ([], [], []); used = {}; G2 = np.array([(green + white)[i + 12: i + 15: 2] for i in range(0, len(green + white), 16)]); bushes = 0
    for _ in range(60000):
        x, z = R.uniform(-135, 140), R.uniform(-125, 130); e = dist(x, z)
        if e > 30: continue
        far_ = int(apart_[int((x - ox) * 2), int((z - oz) * 2)])
        if far_ < 2 or abs(x - X) < 3.6 or np.hypot(H[:, 0] - x, H[:, 1] - z).min() < 4.9 or np.hypot(bed[:, 0] - x, bed[:, 1] - z).min() < 7.6 or e > -1 and not (free(x, z, -0.8) or portal(x, z)[0] > 4.5 and portal(x, z)[1] < 12 and free(x + 14, z, -0.8)): continue
        kind = noise(x / 9 + 21, z / 9 + 33); wild_ = noise(x / 14 + 3, z / 14 + 44); need = 1.5 if kind > 0.55 else 2.2
        if any(math.hypot(a - x, b - z) < need for i in range(-1, 2) for j in range(-1, 2) for a, b in used.get((int(x // 3) + i, int(z // 3) + j), ())): continue
        if R.random() > 0.3 + 0.1 * far_ or np.hypot(G2[:, 0] - x, G2[:, 1] - z).min() < 1.3: continue
        around = [ground(x + p, z + q) for p, q in ((0, 0), (.6, 0), (-.6, 0), (0, .6), (0, -.6))]; y = around[0]
        if max(around) - min(around) > 0.85 or y > SNOW(x, z) - 10 or brook.near(x, z)[0] < 5: continue
        if e < -2 and lawn(x, z) < -0.05: continue          # no lawn here: water, or a hole
        y = max(y, lawn(x, z)); used.setdefault((int(x // 3), int(z // 3)), []).append((x, z)); q = R.random()
        if far_ > 4 and q < 0.3 and noise(x / 10 + 90, z / 10 + 15) > 0.7 and y - min(around) < 0.4: stone(x, y - 0.12, z, R.uniform(0.45, 0.8), R.choice(bush)); stone(x + 0.7, y - 0.12, z + 0.35, R.uniform(0.3, 0.45), R.choice(bush)); bushes += 1; continue
        if far_ > 5 and q < 0.02: stone(x, y - 0.1, z, R.uniform(0.22, 0.5), R.choice(rock)); continue
        to = low[1 + (noise(x / 18 + 9, z / 18) > 0.5)] if wild_ > 0.55 and q < 0.75 or q > 0.93 else low[0]; k = R.uniform(0.8, 1.3); a = R.random() * 6.28; co, si = math.cos(a) * k, math.sin(a) * k
        to.extend(round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, y, z, 1))
    print(city, 'on the lawn: grass, flowers', [len(q) // 16 for q in low], 'bushes', bushes)
    # ---- the wood on that hillside, crags and grass; and firs right up to the edge of the runs
    place = lambda a, t: (mount['x'] + a * mc + (-MOUNT[2] - t) * ms, mount['z'] - a * ms + (-MOUNT[2] - t) * mc); lay = lambda x, z: formed(x, ground(x, z), z)
    turned = lambda x, y, z, k: [round(v, 3) for a in (rs.random() * 6.28,) for v in (math.cos(a) * k, 0, -math.sin(a) * k, 0, 0, k, 0, 0, math.sin(a) * k, 0, math.cos(a) * k, 0, x, y, z, 1)]
    kept, wild_firs, open_firs, wild_low, seen_ = [], [], [], [], [(green[i + 12], green[i + 14]) for i in range(0, len(green), 16)]
    for i in range(0, len(green), 16):
        f = green[i:i + 16]
        if snowy(f[12], f[13], f[14]) > 0.15 + 0.6 * rs.random(): wild_firs += f; open_firs += f      # these get snow on their branches
        else: kept += f
    for _ in range(1400):                       # both versions: the edge of the wood
        a = rs.choice((rs.uniform(19.5, 34), rs.uniform(-42, -30))); t = rs.uniform(8, 100); x, z = place(a, t); y = ground(x, z)
        if y < 1.5 or a > 23.5 and not free(x, z, 1.5) or np.hypot(ways[:, 0] - x, ways[:, 1] - z).min() < 7 or np.hypot(bed[:, 0] - x, bed[:, 1] - z).min() < 12 or abs(x - X) < 9 and north - 12 < z < south + 12 or (lambda q: abs(q[0]) < 40 and -9 < q[1] < 40 or cabled(*q) < 5)(steg(x, z)) or min(math.dist((x, z), q) for q in seen_) < 2.4 or y > SNOW(x, z) + 1: continue
        around = [ground(x + p, z + q) for p, q in ((.7, 0), (-.7, 0), (0, .7), (0, -.7))]
        if max(around) - min(around) > 2.4: continue
        f = turned(x, max(-0.1, min(around) - 0.4), z, rs.uniform(0.8, 1.5)); seen_.append((x, z)); wild_firs += f; (open_firs.extend if snowy(x, y, z) > 0.3 else kept.extend)(f)
        if snowy(x, y, z) <= 0.3: del wild_firs[-16:]
    green = kept; rocks = []
    for _ in range(300):
        a, t = rs.uniform(-25, 9), rs.uniform(16, 92); x, z = place(a, t)
        if len(rocks) >= 9 or any(math.dist((x, z), q) < 12 for q in rocks) or lay(x, z) > SNOW(x, z) - 4: continue
        if off_all(a, t) < 3: continue
        k = len(g.v); state = R.getstate(); crag(x, z, rs.uniform(1.0, 1.9)); R.setstate(state); lift_ = lay(x, z) - ground(x, z)
        for m in (wild, first, opened): m.v += [(v[0], v[1] + lift_, *v[2:]) for v in g.v[k:]]
        del g.v[k:]; rocks.append((x, z))
    n_firs = felled = 0
    for _ in range(7000):
        a, t = rs.uniform(-31, 21), rs.uniform(9, 108); x, z = place(a, t); y = lay(x, z); wood = noise(x / 17 + 3, z / 17 + 50)
        if n_firs >= 330 or y < 1.4 or wood < 0.3 and rs.random() < 0.93 or t < 16 and rs.random() < 0.6 or abs(x - X) < 9 and north - 12 < z < south + 12 or min(math.dist((x, z), q) for q in seen_) < 2.3 or any(math.dist((x, z), q) < 3.6 for q in rocks): continue
        around = [lay(x + p, z + q) for p, q in ((.7, 0), (-.7, 0), (0, .7), (0, -.7))]
        if max(around) - min(around) > 2.5 or y > SNOW(x, z) + 2: continue
        seen_.append((x, z)); n_firs += 1; f = turned(x, min(around) - 0.5, z, rs.uniform(0.8, 1.55))
        if off_all(a, t) < 1.2: wild_firs += f; felled += 1             # these make room for the runs, all others stay where they are
        elif snowy(x, y, z) > 0.3 + 0.35 * rs.random(): wild_firs += f; open_firs += f
        else: green += f
    for _ in range(900):
        x, z = place(rs.uniform(-29, 17), rs.uniform(6, 60)); y = lay(x, z)
        if len(wild_low) >= 110 * 16 or y < 0.3 or min(math.dist((x, z), q) for q in seen_) < 1.7 or max(abs(lay(x + p, z + q) - y) for p, q in ((.6, 0), (-.6, 0), (0, .6), (0, -.6))) > 0.6: continue
        (wild_low if snowy(x, y, z) > 0.2 or off_all(*ski(x, z)) < 1 else low[0]).extend(turned(x, y, z, rs.uniform(0.8, 1.3)))
    print(city, 'the ski slope: firs while it is closed', len(wild_firs) // 16, 'felled for the runs', felled, 'with snow when open', len(open_firs) // 16, 'crags', len(rocks), 'triangles', len(wild.v) // 3)
    buried = lambda x, z: ground(x, z) > 0.3
    # ---- wild animals: ibex and chamois up between the rocks, deer where the wood opens, marmots on the highest meadows. Each has a few spots it walks between, scripts/wildlife.gd does the rest
    TR = np.array([v for a in (green, white, round_, wild_firs, open_firs, under['dwarf'], under['snag'], under['log']) for i in range(0, len(a), 16) for v in ((a[i + 12], a[i + 14]),)]); TR = cKDTree(TR); herds = {'ibex': (4, 5), 'chamois': (4, 4), 'deer': (5, 5), 'marmot': (4, 4)}; pasture = []; meet = []; an = random.Random(23); rock_at = cKDTree(np.array(stand))
    clear = lambda x, z, r: abs(x) < 150 and abs(z) < 140 and free(x, z, r) and TR.query((x, z))[0] > r and np.hypot(trod[:, 0] - x, trod[:, 1] - z).min() > 2.5 and np.hypot(H[:, 0] - x, H[:, 1] - z).min() > 8 and rock_at.query((x, z))[0] > 4 and not busy(x, z) and abs(x - X) > 9
    def even(a, b, most):                       # can it walk straight from a to b?
        l = math.dist(a, b); P = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for t in np.linspace(0, 1, max(3, int(l / 0.7) + 1))]; Y = [ground(*p) for p in P]; return all(TR.query(p)[0] > 1.0 for p in P) and abs(Y[-1] - Y[0]) < most * l and max(abs(y - Y[0] - (Y[-1] - Y[0]) * i / (len(Y) - 1)) for i, y in enumerate(Y)) < 0.22
    for kind, (many, size) in herds.items():
        low_, high_, steep_, far_ = {'ibex': (11, 31, 0.75, 52), 'chamois': (7, 24, 0.7, 48), 'deer': (0.6, 13, 0.4, 36), 'marmot': (6, 24, 0.45, 40)}[kind]; found = 0
        for _ in range(30000):
            if found >= many: break
            x, z = an.uniform(-130, 130), an.uniform(-118, 118); e = dist(x, z)
            if not 5 < e < far_ or not clear(x, z, 2) or not low_ < ground(x, z) < high_ or any(math.dist((x, z), q) < 24 for q in meet): continue
            if kind == 'deer' and not 3 < TR.query((x, z))[0] < 12: continue
            herd_ = []
            for _ in range(160):
                if len(herd_) >= size: break
                w, d = an.random() * 6.283, an.uniform(0.5, 7 if kind != 'marmot' else 4); a = (x + math.cos(w) * d, z + math.sin(w) * d)
                if not clear(*a, 1.3) or any(math.dist(a, q[0]) < 2.2 for q in herd_): continue
                own = [a]
                for _ in range(60):
                    if len(own) >= 5: break
                    w, d = an.random() * 6.283, an.uniform(1.2, 4.5); b = (own[-1][0] + math.cos(w) * d, own[-1][1] + math.sin(w) * d)
                    if clear(*b, 1.3) and even(own[-1], b, steep_) and all(math.dist(b, p) > 1.7 for q in herd_ for p in q): own.append(b)
                if len(own) >= 2: herd_.append(own)
            if len(herd_) < 3: continue
            found += 1; meet.append((x, z)); pasture += [{'kind': kind, 'at': [[round(p[0], 2), round(float(ground(*p)), 2), round(p[1], 2)] for p in own]} for own in herd_]
    print(city, 'wild animals', {k: sum(q['kind'] == k for q in pasture) for k in herds})
    # ---- what kind of tree stands where: spruce nearly everywhere, larches in light groups and more of them higher up, stone pines at the tree line, birches and maples down by the meadows and the water
    kinds = {}
    def species(name_, a, when=None):
        for i in range(0, len(a), 16):
            f = list(a[i:i + 16]); x, z = f[12], f[14]; y = ground(x, z); top_ = SNOW(x, z); q = (math.sin(x * 12.9898 + z * 78.233) * 43758.5453) % 1; g_ = noise(x / 13 + 11, z / 13 + 58); e = dist(x, z); wet_ = min(brook.near(x, z)[0], float(np.hypot(bed[:, 0] - x, bed[:, 1] - z).min()))
            if name_: kind = name_
            elif y > top_ - 15 and q < 0.55 * float(step(top_ - 17, top_ - 7, y)): kind = 'pine'
            elif y > 5 and g_ > 0.6 and q < 0.8 or y > 14 and q > 0.86: kind = 'larch'
            elif y < 9 and (g_ < 0.33 and q < 0.75 or wet_ < 16 and q < 0.4): kind = 'birch' if noise(x / 9 + 77, z / 9) > 0.5 else 'maple'
            else: kind = 'spruce3' if e > 58 else ('spruce0', 'spruce1', 'spruce0', 'spruce1', 'spruce2')[int(q * 5)]
            s_ = {'spruce0': 0.92, 'spruce3': 0.95, 'larch': 0.95, 'maple': 0.85, 'pine': 0.9}.get(kind, 1.0); f[:12] = [round(v * s_, 3) for v in f[:12]]
            if kind in ('birch', 'maple'): f[13] = round(f[13] + 0.35, 3)
            kinds.setdefault((kind, when), []).extend(f)
    species(None, green); species(None, wild_firs, 'wild'); species('snow', white); species('snow', open_firs, 'open')
    for k, a in under.items(): kinds[(k, None)] = a
    print(city, 'trees', {k[0] + (' ' + k[1] if k[1] else ''): len(a) // 16 for k, a in kinds.items()}); brook.kinds, brook.pasture = kinds, pasture
    # ---- the mouths of the caves, and the rock around them
    brook.rock = Mesh(); cq = np.random.default_rng(41)
    for c in lairs:                             # low and wide, the water fills it from wall to wall: nobody has dug it, the river has washed it out
        where = cliffs.frame(*c); cliffs.cave(brook.rock, where, 4.3, LOW, -9.0, cq, 13.0, -3.3, -5, base=SEA, flat=0.55, block=2.3)
        for s_, d_, r_ in ((-5.2, -1.6, 1.5), (5.4, -1.0, 1.7), (-6.6, -3.6, 1.0), (6.3, -3.4, 0.9), (-3.0, 0.4, 1.0)): x, _, z = where(s_, 0, d_); cliffs.lump(brook.rock, (x, SEA + 0.55 * r_, z), (r_ * 1.15, r_, r_), cq, 0.4)      # what has broken off its roof lies beside the water
    up_there = cliffs.frame(*spring); cliffs.cave(brook.rock, lambda a, y, d: (lambda p: (p[0], p[1] + water_ - 0.45, p[2]))(up_there(a, y, d)), 2.3, 2.7, -1.6, cq, 9.0, -1.0, 0.2, flat=0.6, block=2.1)
    print(city, 'mountains:', count, 'ribs of rock', ribs, 'paths', ways_, 'of', len(doors), 'firs', len(green) // 16, 'with snow', len(white) // 16, 'highest', round(max(p[1] for p in spot.values())))
    print('cows', len(herd) // 16); return (green, white, herd, low, (wild, first, opened, wild_firs, open_firs, wild_low)), buried

def town_tag():
    return town_ground.Ground.tag

def jungle(D, S, dist, ways, tree, free_at, reserve):
    """The green mountains behind Hong Kong: ridges under a thick roof of leaves, a road with lamps winding up to a few villas. They leave the harbour, the roads out of town and the
    way of the planes open. Gives back their triangles and how high they are at a spot, so that no house of the plain stands there"""
    g = Mesh(); small = Mesh()
    G, R_ = 3.4, 232; a = np.arange(-R_, R_ + 1, G); n = len(a); X, Z = np.meshgrid(a, a); N = cliffs.Noise(9); W = cKDTree(np.array(ways)); r = D['extras']['river']; q = random.Random(4)
    e = np.array([dist(x, z) for x, z in zip(X.ravel(), Z.ravel())]).reshape(n, n); step = cliffs.step
    bank = np.abs(X - r['x'] - r['amp'] * np.sin((Z + r['phase']) * r['freq'])); plane = np.array([bool(under_planes(D, x, z)) for x, z in zip(X.ravel(), Z.ravel())]).reshape(n, n); sky = ndimage.distance_transform_edt(~plane) * G if plane.any() else np.full((n, n), 99.0)
    side = step(0.02, 0.5, -(X + Z) / (1.4142 * np.maximum(np.hypot(X, Z), 1))); road = W.query(np.c_[X.ravel(), Z.ravel()])[0].reshape(n, n)
    ridge = np.clip(1 - np.abs(2 * N.many(X / 74 + 3, Z / 74 + 8, 2) - 1) * 1.7, 0, 1); spur = np.clip(1 - np.abs(2 * N.many(X / 31 + 21, Z / 31 + 5, 2) - 1) * 1.6, 0, 1)
    h = 54 * side * step(20, 52, bank) * step(6, 34, road) * step(4, 40, sky) * step(18, 84, e) * (0.34 + 0.56 * ridge + 0.24 * spur); free = h > 0.5
    leaf = np.array([[q.uniform(-1.25, 1.25) for _ in range(n)] for _ in range(n)]); y = np.where(free, h + leaf * np.minimum(1, h / 6), -0.6)      # the roof of leaves goes up and down
    tone = np.array([rgb(c) for c in ('#276b45', '#2f7a48', '#39884a', '#4a984c', '#5aa650')])
    stone_ = np.array([rgb(c) for c in ('#857f74', '#938c80', '#777269', '#9d9587')]); bloom = [rgb(c) for c in ('#c9709a', '#c8603f', '#b58f3f', '#9ab84a', '#a9c25a')]
    def green(x, z, more=0.0):
        k = min(3.999, max(0.0, 4.4 * N(x / 23 + 50, z / 23 + 9) - 0.2 + more)); i = int(k); return tone[i] * (1 - k + i) + tone[i + 1] * (k - i)
    for j in range(n - 1):
        for i in range(n - 1):
            if not (free[j, i] or free[j, i + 1] or free[j + 1, i] or free[j + 1, i + 1]) or e[j, i] > SEEN + 40: continue
            p = [(float(a[i + u]), float(y[j + v, i + u]), float(a[j + v])) for u, v in ((0, 0), (1, 0), (1, 1), (0, 1))]
            bare = N(p[0][0] / 17 + 70, p[0][2] / 17 + 31) > 0.7 and max(c[1] for c in p) - min(c[1] for c in p) > 3.4      # granite looks out where it is steep
            for t in (((0, 1, 2), (0, 2, 3)) if (i + j) % 2 else ((0, 1, 3), (1, 2, 3))):
                g.tri(*[p[m] for m in t], tuple(stone_[q.randrange(4)] if bare else green(p[0][0], p[0][2], q.uniform(-0.35, 0.35)) * (0.86 + 0.1 * max(-1, min(1, sum(p[m][1] - float(h[j, i]) for m in t) / 3)))))
    g.outward(np.array([0, -1e6, 0])); f = RegularGridInterpolator((a, a), np.where(free, h, 0.0), bounds_error=False, fill_value=0.0); at = lambda x, z: float(f((z, x)))
    hall = D['sites']['buddha']; ride = ropeway.build(Mesh, rgb, at, lambda x, z: dist(x, z) > 9 and W.query((x, z))[0] > 8 and at(x, z) < 1 and free_at(x, z), free_at, (hall['x'], hall['z']), (-186, -140, -135, -60)); stand = []
    if ride: small.v += ride[0].v; D['extras']['ropeway'] = ride[1]; stand = ride[2]; D['rope_room'] = stand
    hall = D['sites']['peak']; tram = peak_tram.build(Mesh, rgb, at, lambda x, z: dist(x, z) > 9 and all(W.query((x + u, z + v))[0] > 8 and at(x + u, z + v) < 2.5 and free_at(x + u, z + v) for u, v in ((0, 0), (5, 0), (-5, 0), (0, 5), (0, -5))), free_at, (hall['x'], hall['z']), stand)
    if tram: small.v += tram[0].v; D['extras']['peak_tram'] = tram[1]; D['tram_lamps'] = tram[3]; peak_tram.car(Mesh, rgb).save(f'tools/raw/hongkong/peak_car.bin'); stand = stand + tram[2]; D['rope_room'] = list(stand)
    for spot in stand: reserve(*spot)
    def path(P, wide, col, side=None):                   # a way along the slope, a little raised, with sides that go down into the leaves
        L_ = []
        for i, (x, z) in enumerate(P):
            u, v = P[min(i + 1, len(P) - 1)]; s, t = P[max(i - 1, 0)]; l = math.hypot(u - s, v - t) or 1; d = -(v - t) / l * wide / 2, (u - s) / l * wide / 2; y_ = max(at(x + d[0] * k, z + d[1] * k) for k in (-1.6, 0, 1.6)) + 0.45; L_.append(((x + d[0], y_, z + d[1]), (x - d[0], y_, z - d[1])))
        for (p, o), (p1, o1) in zip(L_, L_[1:]):
            m = Mesh(); m.quad(p, p1, o1, o, tuple(np.array(col) * q.uniform(0.96, 1.04))); down = lambda c: (c[0], c[1] - 1.7, c[2])
            for s, t in ((p, p1), (o, o1)): m.quad(s, t, down(t), down(s), tuple(np.array(col) * 0.72 if side is None else np.array(side) * q.uniform(0.9, 1.1)))
            small.v += m.outward(np.mean([p, p1, o, o1], axis=0) - [0, 1.2, 0]).v
        return L_
    best = np.unravel_index(np.argmax(np.where((e < 95) & np.all([np.hypot(X - s_[0], Z - s_[1]) > s_[2] + 22 for s_ in stand] or [free], axis=0), h, 0)), h.shape); x, z = float(a[best[1]]), float(a[best[0]]); turn = 0.0; lamps = 0; drive = []
    for _ in range(150):
        u, v = (at(x + 1, z) - at(x - 1, z)) / 2, (at(x, z + 1) - at(x, z - 1)) / 2; l = math.hypot(u, v) or 1; turn = 0.93 * math.sin(_ / 17); d = -u / l * 0.42 - v / l * turn, -v / l * 0.42 + u / l * turn
        x, z = x + d[0] * 1.6, z + d[1] * 1.6; w = at(x, z)
        if w < 2 or any(math.hypot(x - q_[0], z - q_[1]) < q_[2] + 1 for q_ in stand): break
        drive.append((x, z))
        if _ % 3 == 0:
            c = rgb('#ffd9a0'); t = [(x - 0.22, w + 1.5, z + 0.22), (x + 0.22, w + 1.5, z - 0.22), (x, w + 2.0, z)]; m = Mesh(); m.tri(*t, c, -2.6); m.tri(t[1], t[0], (x, w + 1.15, z), c, -2.6); m.outward(np.array([x, w, z - 9])); small.v += m.v; lamps += 1
        if _ % 19 == 7:                       # a villa: white, a flat roof, one wall of glass towards the town
            p = lambda s, o, t: (x + s * 2.2, w + o, z + t * 1.7); wall, roof, glass = rgb('#eef0f2'), rgb('#c3c9d2'), rgb('#ffe2ae')
            hut = Mesh(); D.setdefault('rope_room', []).append((x, z, 6))
            def box(s0, s1, y0, y1, t0, t1, col, glow=0.0):
                c = [(s0, t0), (s1, t0), (s1, t1), (s0, t1)]; hut_ = Mesh()
                for (s, t_), (s2, t2) in zip(c, c[1:] + c[:1]): hut_.quad(p(s, y0, t_), p(s, y1, t_), p(s2, y1, t2), p(s2, y0, t2), col, glow)
                hut_.quad(*[p(s, y1, t_) for s, t_ in c], roof if col is wall else col, glow); hut.v.extend(hut_.outward(np.mean([p(s0, y0, t0), p(s1, y1, t1)], axis=0)).v)
            stone = rgb('#9a958a'); box(-1.25, 1.7, -4.5, 0.1, -1.25, 1.9, stone); box(-1.2, 1.65, 0.1, 0.22, -1.2, 1.85, rgb('#d9d2c2')); box(0.2, 1.45, 0.22, 0.3, 1.15, 1.7, rgb('#3fc9e8'), -0.3)      # a terrace on a wall, with a pool
            box(-1, 1, 0.2, 2.3, -1, 1, wall); box(-0.86, 1.03, 0.6, 2.0, -0.86, 1.03, glass, -0.4); box(-1.08, 1.14, 2.3, 2.5, -1.08, 1.14, wall); box(-0.9, 0.35, 2.5, 4.3, -0.9, 0.7, wall); box(-0.75, 0.38, 2.9, 3.9, -0.75, 0.73, glass, -0.4); box(-0.98, 0.5, 4.3, 4.48, -0.98, 0.85, wall)
            small.v += hut.v
    if len(drive) > 2: path(drive, 1.9, rgb('#8d8f96'))
    walk = ridge_walk.find(at, lambda x, z: 8 < dist(x, z) < 72 and all(math.hypot(x - s_[0], z - s_[1]) > s_[2] + 5 for s_ in D.get('rope_room', []) + list(stand)) and all(math.hypot(x - p_[0], z - p_[1]) > 7 for p_ in drive), dist)
    if len(walk) > 20:                        # Dragon's Back
        L_ = path(walk, 1.0, rgb('#c2a679'), rgb('#4c7a4a')); up = [(l[1] + r_[1]) / 2 for (l, r_) in L_]; more, view = ridge_walk.furnish(Mesh, rgb, at, walk, up); small.v += more.v; drive += walk; D['rope_room'] = D.get('rope_room', []) + [(view[0], view[2], 4.6)]
        D['extras']['gliders'] = [[round(view[0] + u, 1), round(view[1] + v, 1), round(view[2] + w, 1), r_] for u, v, w, r_ in ((9, 7, 9, 11), (3, 11, 14, 15), (15, 9, 2, 8))]
        for i, c in enumerate((('#ff4a3a', '#f4f1ea', '#ffb01f'), ('#19a3c0', '#f4f1ea', '#e8476a'), ('#ffb01f', '#8a5bff', '#f4f1ea'))): ridge_walk.glider(Mesh, rgb, c).save(f'tools/raw/hongkong/glider{i}.bin')
    print('hongkong ridge walk', len(walk), 'steps', walk[::8], [round(dist(*p_)) for p_ in walk[::8]], [round(at(*p_)) for p_ in walk[::8]])
    crowns = []                               # the roof of the forest: crown beside crown where it is near enough to be seen
    for _ in range(30000):
        x, z = q.uniform(-170, 120), q.uniform(-170, 120); w = at(x, z)
        if w < 2 or dist(x, z) > 100 or len(crowns) > 2000 or any(abs(x - a_) < 2.7 and abs(z - b_) < 2.7 for a_, b_ in crowns) or any(math.hypot(x - q_[0], z - q_[1]) < q_[2] + 1.5 for q_ in stand) or any(math.hypot(x - q_[0], z - q_[1]) < 3.0 for q_ in drive) or any(math.hypot(x - q_[0], z - q_[1]) < q_[2] for q_ in D['rope_room'][len(stand):]): continue
        crowns.append((x, z)); r_ = q.uniform(1.7, 2.7); t = q.uniform(0, 6.28); c = green(x, z, q.uniform(0.1, 1.3)); low = []; mid = []; top = []
        for i in range(5):
            u, v = math.cos(t + i * 1.2566), math.sin(t + i * 1.2566); k = r_ * q.uniform(0.85, 1.1); low.append((x + u * k * 0.8, at(x + u * k * 0.8, z + v * k * 0.8) - 0.35, z + v * k * 0.8)); mid.append((x + u * k, w + r_ * q.uniform(0.3, 0.42), z + v * k)); top.append((x + u * k * 0.6, w + r_ * q.uniform(0.78, 0.92), z + v * k * 0.6))
        m = Mesh(); cap = (x, w + r_ * 1.06, z)
        b_ = N(x / 13 + 15, z / 13 + 44)      # flame trees, bauhinias and young leaves, a few together
        if b_ > 0.66 and q.random() < 0.6: c = 0.25 * c + 0.75 * np.array(bloom[int(b_ * 100) % 5])
        for i in range(5): j = (i + 1) % 5; s = q.uniform(0.94, 1.04); m.quad(low[i], low[j], mid[j], mid[i], tuple(c * s * 0.8)); m.quad(mid[i], mid[j], top[j], top[i], tuple(c * s * 0.97)); m.tri(top[i], top[j], cap, tuple(c * s * 1.1))
        m.v = [(*v_[:6], 0.0015, *v_[7:]) for v_ in m.v]      # leaves, not wood; the seasons know them (leafy in shaders/lowpoly.gdshaderinc)
        small.v += m.outward(np.array([x, w - 0.5, z])).v
    # the road up: always a little higher, along the slope; its lamps are out by day
    for _ in range(420):                      # single trees at the foot, where the forest begins
        x, z = q.uniform(-R_, R_), q.uniform(-R_, R_)
        if 0.3 < at(x, z) < 1.6 and dist(x, z) < 110: tree(x, z, 1.2)
    print('hongkong mountains up to', round(float(h.max())), 'm,', int(free.sum() * G * G), 'm2,', lamps, 'lamps on the road up,', (len(g.v) + len(small.v)) // 3, 'triangles'); g.v += small.v; return g, at

BAND = {'rome': 34, 'paris': 31, 'cairo': 31, 'kyoto': 31, 'gastein': 31, 'berlin': 31, 'hongkong': 31}    # this far inside the border the open country is built over

QUAYS = {'rome': (-74, 70), 'paris': (-70, 70), 'cairo': (-66, 66), 'kyoto': (-68, 68), 'berlin': (-68, 68), 'hongkong': (-72, 72)}

class Quays:
    """The walled river of a city between the last bridge of the town and the haze. Everything here follows the banks themselves, and ends
    exactly where the avenue begins: nothing stops at a round number of metres and leaves a gap."""
    LEVEL, REACH = 3.6, 4.0      # the avenue: how far its middle lies behind the border, and half its width
    WALK, ROAD_AT = 3.4, 6.4     # from the wall: how far the walk with the trees goes, and the middle of the road behind it
    def __init__(self, r, dist, slope, last, town=None):
        """town(point) = is it in a town with quay walls of its own (tools/waterside.py)? They go on out here."""
        self.r, self.dist, self.slope, self.m, self.town = r, dist, slope, Mesh(), town
        self.ends = []           # per end of town: (which way, {bank: (z at the bridge, z at the avenue, z behind it)})
        for way, bridge in zip((-1, 1), last):      # where the last bridges of the town are, or its quays end
            s = self.lean(bridge); h = math.hypot(1, s); b = (self.mid(bridge), bridge); at = {}
            for k in (-1, 1):
                z0 = self.until(bridge - way * 6, way, lambda z: ((self.bank(k, z)[0] - b[0]) * s + z - b[1]) / h * way > 3.55)
                if town: z0 = self.until(z0, way, lambda z: not town(self.bank(k, z))) - way * 1.2
                z1 = self.until(z0, way, lambda z: dist(*self.bank(k, z, 0.2)) > self.LEVEL - self.REACH + 0.05)
                at[k] = z0, z1, self.until(z1, way, lambda z: dist(*self.bank(k, z, 0.2)) > self.LEVEL + self.REACH - 0.05)
            self.ends.append((way, at))
        z = np.arange(-300, 300, 0.5); self.lines = np.array([self.bank(k, q) for k in (-1, 1) for q in z])
    def meet(self, avenue):
        """The avenue does not go round everywhere (see parted): where it really crosses each bank"""
        for way, at in self.ends:
            for k, (z0, z1, z2) in at.items():
                far = lambda z: avenue.distance(Point(self.bank(k, z, 0.2)))
                if far(z1) < self.REACH + 0.6 and far(z2) < self.REACH + 0.6: continue      # as it was
                z1 = self.until(z0, way, lambda z: far(z) < self.REACH - 0.05); at[k] = z0, z1, self.until(z1, way, lambda z: far(z) > self.REACH + 0.05)
    def until(self, z, way, done):
        while not done(z): z += way * 0.05
        return z
    def mid(self, z): return self.r['x'] + self.r['amp'] * math.sin((z + self.r['phase']) * self.r['freq'])
    def lean(self, z): return self.r['amp'] * self.r['freq'] * math.cos((z + self.r['phase']) * self.r['freq'])
    def bank(self, k, z, t=0.0):
        """t metres behind the wall, on the bank k (1 = east)"""
        s = self.lean(z); h = math.hypot(1, s); return self.mid(z) + k * (self.r['half'] + t / h), z - k * s * t / h
    def behind(self, x, z):
        """How far from the nearest wall, < 0 in the water"""
        d = float(np.hypot(self.lines[:, 0] - x, self.lines[:, 1] - z).min()); return -d if abs(x - self.mid(z)) < self.r['half'] else d
    def line(self, k, z0, z1, t=0.0, step=1.5):
        n = max(1, math.ceil(abs(z1 - z0) / step)); return [self.bank(k, z0 + (z1 - z0) * i / n, t) for i in range(n + 1)]
    def face(self, P, col, to):
        """A face that looks towards `to`"""
        a, b, c = (np.array(q) for q in P[:3])
        if np.dot(np.cross(b - a, c - a), to) < 0: P = P[::-1]
        self.m.quad(*P, col)
    def beam(self, A, B, wide, y0, y1, col, top=None):
        """A bar from A to B with four sides and a top"""
        l = math.dist(A, B) or 1; u = ((B[0] - A[0]) / l, (B[1] - A[1]) / l); n = (-u[1] * wide / 2, u[0] * wide / 2)
        P = [(A[0] - n[0], A[1] - n[1]), (B[0] - n[0], B[1] - n[1]), (B[0] + n[0], B[1] + n[1]), (A[0] + n[0], A[1] + n[1])]
        for (a, b), to in zip(((0, 1), (1, 2), (2, 3), (3, 0)), ((-n[0], 0, -n[1]), (u[0], 0, u[1]), (n[0], 0, n[1]), (-u[0], 0, -u[1]))):
            self.face([(P[a][0], y0, P[a][1]), (P[b][0], y0, P[b][1]), (P[b][0], y1, P[b][1]), (P[a][0], y1, P[a][1])], col, to)
        self.face([(x, y1, z) for x, z in P], top or col, (0, 1, 0))
    def post(self, p, u, wide, y0, y1, col, top=None): self.beam((p[0] - u[0] * wide / 2, p[1] - u[1] * wide / 2), (p[0] + u[0] * wide / 2, p[1] + u[1] * wide / 2), wide, y0, y1, col, top)
    def walls(self, stone, light, ground):
        for way, at in self.ends:
            for k, (z0, z1, z2) in at.items():
                far = self.r['ends'][way > 0]
                for a, b, high in () if self.town else ((z0, z1, True), (z1, z2, False), (z2, far, True)):
                    top = 0.5 if high else 0.0; L = [self.line(k, a, b, t) for t in (-0.12, 0.38)]
                    for i in range(len(L[0]) - 1):
                        P = lambda j, e, y: (L[j][i + e][0], y, L[j][i + e][1]); to = np.array([L[1][i][0] - L[0][i][0], 0, L[1][i][1] - L[0][i][1]])
                        self.face([P(0, 0, -2.4), P(0, 1, -2.4), P(0, 1, top), P(0, 0, top)], stone, -to)
                        self.face([P(0, 0, top), P(0, 1, top), P(1, 1, top), P(1, 0, top)], light if high else stone, (0, 1, 0))
                        if high: self.face([P(1, 0, -0.2), P(1, 1, -0.2), P(1, 1, top), P(1, 0, top)], stone, to)
                # the ground of the town has gaps along the bank: a little lower there is some more
                for t0, t1 in ((0.3, 12), (12, 24)):
                    A, B = self.line(k, z0 - way * 2, z2 + way * 6, t0, 3), self.line(k, z0 - way * 2, z2 + way * 6, t1, 3)
                    for i in range(len(A) - 1): self.face([(A[i][0], -0.16, A[i][1]), (A[i + 1][0], -0.16, A[i + 1][1]), (B[i + 1][0], -0.16, B[i + 1][1]), (B[i][0], -0.16, B[i][1])], ground, (0, 1, 0))
    def like_town(self, avenue, colours):
        """The walls of the town go on, lower where the avenue crosses"""
        from waterside import Waterside
        for way, at in self.ends:
            L = [p for p in avenue if p[1] * way > 0 and abs(p[0] - self.mid(p[1])) < self.r['half'] + 5]; a, b = max(((a, b) for a in L for b in L), key=lambda q: math.dist(*q))
            w = Waterside(self.m, {'river': self.r, 'edges': [{'bridge': True, 'pts': [a, b]}]}, colours, lambda x, z, way=way: not self.town((x, z + way * 0.6)) and self.dist(x, z) < SEEN); w.g = type('G', (), {'v': self.m.v, 'tag': staticmethod(town_tag())}); w.deck, w.piece = self.REACH + 0.2, 8; road = LineString([p for p in avenue if p[1] * way > 0]); w.by_bridge = lambda x, z, road=road: road.distance(Point(x, z))      # the avenue bends
            z0 = min(q[0] for q in at.values()) - 4 if way > 0 else self.r['ends'][0]; z1 = max(q[0] for q in at.values()) + 4 if way < 0 else self.r['ends'][1]; w.quays(z0, z1)
    def bridges(self, avenue, stone, light, dark):
        """The avenue crosses the river like the streets in town: a balustrade between two posts, and piers in the water"""
        for way, _ in self.ends:
            for o in (-3.85, 3.85):
                L = [(x + o * nx, z + o * nz) for x, z in avenue for nx, nz in [self.slope(x, z)] if z * way > 0]
                fine = [(a[0] + (b[0] - a[0]) * i / 25, a[1] + (b[1] - a[1]) * i / 25) for a, b in zip(L, L[1:]) if math.dist(a, b) < 5 for i in range(25)]
                L = [p for p in fine if abs(p[0] - self.mid(p[1])) < 25 and abs(p[1]) < 130 and (abs(p[0] - self.mid(p[1])) < self.r['half'] or self.behind(*p) < 0.55)]
                far = [0]
                for a, b in zip(L, L[1:]): far.append(far[-1] + math.dist(a, b))
                at = lambda s: (float(np.interp(s, far, [p[0] for p in L])), float(np.interp(s, far, [p[1] for p in L])))
                n = round(far[-1] / 0.62); step = far[-1] / n; P = [at(i * step) for i in range(n + 1)]
                nx, nz = self.slope(*P[n // 2]); to = (nx * o, 0, nz * o)
                for i, (a, b) in enumerate(zip(P, P[1:])):
                    l = math.dist(a, b); u = ((b[0] - a[0]) / l, (b[1] - a[1]) / l)
                    self.beam(a, b, 0.36, -0.42, 0.16, stone); self.beam(a, b, 0.32, 0.66, 0.8, light)
                    if i: self.post(a, u, 0.15, 0.16, 0.66, light)
                for p, q in ((P[0], P[1]), (P[-1], P[-2])): l = math.dist(p, q); self.post(p, ((q[0] - p[0]) / l, (q[1] - p[1]) / l), 0.72, -0.2, 1.0, stone, light)
                for f in (1 / 3, 2 / 3): p = at(far[-1] * f); s = self.lean(p[1]); h = math.hypot(1, s); self.post(p, (s / h, 1 / h), 0.9, -2.3, -0.42, dark)

def one_road(quays, city, traffic, roads, gates):
    """A road out of town that runs along the river IS the quay road of its bank. Before, the quay road was laid beside it: two carriageways in one,
       each with its own middle line. From its gate it goes over into the line of the quay, and the cars with it. Returns {bank: number of the road}."""
    own = {}
    for way, at in quays.ends:
        for k in at:
            foot = lambda p: min(np.arange(p[1] - 14, p[1] + 14, 0.25), key=lambda z: math.dist(quays.bank(k, z), p))      # the place on the wall next to it
            for n, pts in sorted(enumerate(roads), key=lambda q: quays.behind(*q[1][0])):
                x, z = pts[0]
                if z * way < 0 or (x - quays.mid(z)) * k < 0 or quays.behind(x, z) > 16 or (way, k) in own: continue
                p = LineString(pts).interpolate(45)
                if quays.behind(p.x, p.y) - quays.ROAD_AT > 12: continue      # this one leaves the river behind it: a junction like any other
                own[way, k] = n; line = LineString([*gates[n], *pts]); s0 = line.project(Point(gates[n][-1])); S_ = np.arange(s0, s0 + 46, 1.5); P = [line.interpolate(s).coords[0] for s in S_]; F = [foot(p) for p in P]
                t = [((p[0] - quays.bank(k, q)[0]) ** 2 + (p[1] - q) ** 2) ** 0.5 for p, q in zip(P, F)]; order = np.argsort(F); F_, t_ = np.array(F)[order], np.array(t)[order]
                def at_(q):                         # so far behind the wall
                    w = min(1, max(0, (abs(q - F[0]) - 3) / 34)); w = w * w * (3 - 2 * w); return float(np.interp(q, F_, t_)) * (1 - w) + quays.ROAD_AT * w
                Z = np.arange(F[0], way * 235, way * 1.2); C = LineString([gates[n][-1], *[quays.bank(k, q, at_(q)) for q in Z if abs(q - F[0]) > 0.5]]); C = LineString([C.interpolate(s).coords[0] for s in np.arange(0, C.length, 1.2)]); roads[n][:] = list(C.coords)[1:]
                name = next(q['a'] for q in traffic if str(q.get('b')).startswith('far') and math.dist(q['pts'][0][:2], gates[n][-1]) < 2.5)
                for q in traffic:                   # the two lanes, as long as before
                    if {q.get('a'), q.get('b')} != {name, 'far' + name}: continue
                    out = q['a'] == name; old = q['pts'] if out else q['pts'][::-1]; L = sum(math.dist(a[:2], b[:2]) for a, b in zip(old, old[1:])); new = []; first = C.project(Point(old[0][:2]))
                    for s in np.linspace(first, first + L, len(old)):
                        c, u = C.interpolate(s), street_net.heading(C, s); o = 0.95 if out else -0.95; new.append([round(c.x - u[1] * o, 3), round(c.y + u[0] * o, 3)])
                    new[0] = old[0][:2]; q['pts'] = new if out else new[::-1]; q['street'] = round(sum(math.dist(a, b) for a, b in zip(new, new[1:])), 3)
                print(city, 'the road from', name, 'is the quay road of its bank')
    return own

def parted(avenue, others):
    """The ring avenue without the pieces where it would run beside (or in) one of the `others`: there it ends, square to that road, and goes on where it
       leaves it again. Returns the pieces, and [(place, number of the other road)] where they end."""
    n = len(avenue); beside = [None] * n
    for i, road in others.items():
        near = [road.distance(Point(p)) < 9 for p in avenue]
        if not any(near): continue
        k = next(j for j in range(n) if not near[j]); order = [(k + j) % n for j in range(n)]; run = []
        for j in order + [None]:
            if j is not None and near[j]: run.append(j); continue
            if run:
                sines = [abs(u[0] * v[1] - u[1] * v[0]) for q in run for u in [(lambda a, b: ((b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b)))(avenue[q - 1], avenue[(q + 1) % n])] for v in [street_net.heading(road, road.project(Point(avenue[q])), 2)]]
                if len(run) * 2.5 > 24 and min(sines) < 0.5:
                    for q in run: beside[q] = i
            run = []
    if not any(b is not None for b in beside): return [avenue + [avenue[0]]], []
    k = next(j for j in range(n) if beside[j] is None and beside[j - 1] is not None); order = [(k + j) % n for j in range(n)]; pieces = []; run = []; ends = []
    for j in order:
        if beside[j] is None: run.append(j)
        elif run: pieces.append(run); run = []
    if run: pieces.append(run)
    done = []
    for run in pieces:
        P = [avenue[j] for j in run]
        for turned in (False, True):                # at both ends: back to where it heads for the other road, straight into it
            if turned: P = P[::-1]
            j = run[0] - 1 if turned else (run[-1] + 1) % n; road = others[beside[j]]
            for m in range(len(P) - 1, 2, -1):
                a, b = P[m - 2], P[m]; l = math.dist(a, b); u = ((b[0] - a[0]) / l, (b[1] - a[1]) / l); hit = LineString([b, (b[0] + u[0] * 45, b[1] + u[1] * 45)]).intersection(road)
                if hit.is_empty: continue
                hit = min(getattr(hit, 'geoms', [hit]), key=Point(b).distance); v = street_net.heading(road, road.project(hit))
                if hit.distance(Point(b)) > 6 and abs(u[0] * v[1] - u[1] * v[0]) > 0.8: break
            else: raise Exception('the avenue finds no way into the other road')
            l = hit.distance(Point(P[m])); P = P[:m + 1] + [(P[m][0] + u[0] * i * l / max(1, round(l / 2.5)), P[m][1] + u[1] * i * l / max(1, round(l / 2.5))) for i in range(1, max(1, round(l / 2.5)))] + [(hit.x, hit.y)]; ends.append(((hit.x, hit.y), beside[j]))
        done.append(P[::-1])
    return done, ends

def infill(city, D, S, net, river, half, tracks, homes, home, dist, busy, trees):
    """What is still empty around the centre: houses in every gap along the streets, a few more in the yards behind them, and gardens on
       what is left. Works on a picture of the ground, 20 cm to a dot; nothing is put where people walk, sit or wait. Returns the lawns."""
    from scipy import ndimage
    N, R = 4096, random.Random(23); k = N / 2 / HALF; at = lambda x, z: ((x + HALF) * k, (z + HALF) * k); img = Image.new('L', (N, N)); ink = ImageDraw.Draw(img)
    def fill(area, val=1):
        for p in sorted(street_net.areas_of(area), key=lambda p: -Polygon(p.exterior).area):
            ink.polygon([at(*c) for c in p.exterior.coords], fill=val)
            for h in p.interiors: ink.polygon([at(*c) for c in h.coords], fill=0)
    def corners(x, z, ry, w, d, more=0.0): c, s = math.cos(ry), math.sin(ry); w, d = w / 2 + more, d / 2 + more; return [at(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w, -d), (w, -d), (w, d), (-w, d))]
    a = (np.arange(OUT) + 0.5) / OUT * 2 * HALF - HALF; far = np.array([[dist(x, z) for x in a[::4]] for z in a[::4]], np.float32); far = np.asarray(Image.fromarray(far).resize((N, N), Image.BILINEAR))
    fill(net.walk); streets = np.array(img) > 0
    G = D['grid']; way = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:G['W'] * G['H']].reshape(G['H'], G['W']) > 0
    i, j = np.meshgrid(np.arange(N), np.arange(N)); u, v = ((i + 0.5) / k - HALF - G['X0']) / G['S'], ((j + 0.5) / k - HALF - G['Z0']) / G['S']; ok = (u >= 0) & (v >= 0) & (u < G['W']) & (v < G['H'])
    walked = np.zeros((N, N), bool); walked[ok] = way[v[ok].astype(int), u[ok].astype(int)]; streets |= walked & (far < 0)
    for q in [river.buffer(half + 1.5), *(q.buffer(1.5) for q in tracks)]: fill(q)
    for q in homes.values():
        for o in range(0, len(q), 7): ink.polygon(corners(*q[o:o + 5], 0.1), fill=1)
    life = json.load(open(f'data/{city}_streets.json', encoding='utf-8')).get('life', {}) if os.path.exists(f'data/{city}_streets.json') else {}
    for x, z in [(q[2], q[4]) for q in life.get('seats', [])] + [(q[0], q[1]) for n in ('benches', 'carts', 'stages', 'stalls', 'flocks') for q in life.get(n, []) if isinstance(q[0], (int, float)) and isinstance(q[1], (int, float))]: ink.ellipse([*at(x - 1.6, z - 1.6), *at(x + 1.6, z + 1.6)], fill=1)
    full = np.array(img) > 0; full |= np.kron(busy, np.ones((N // OUT, N // OUT), bool)) & (far < 0); full |= ndimage.binary_dilation(walked, iterations=2); full |= far < -BAND[city] - 8
    away, (nj, ni) = ndimage.distance_transform_edt(~streets, return_indices=True); away = away / k
    step = 4; J, I = np.mgrid[0:N:step, 0:N:step]; J, I = J.ravel(), I.ravel(); sel = ~full[J, I] & (far[J, I] < 100) & (away[J, I] < 17); J, I = J[sel], I[sel]; built = 0
    #        width, depth, how far its front may lie from the pavement, room around it, how many of the places are used
    for w, d, back, room, share in ((6.9, 6.2, 0.9, 0.1, 1), (5.9, 5.6, 1.3, 0.1, 1), (4.9, 4.8, 1.8, 0.1, 1), (6.4, 5.8, 9.5, 1.1, 0.75), (5.0, 4.8, 11, 1.0, 0.75), (4.2, 4.2, 2.4, 0.3, 0.8)):
        D_ = away[J, I]; near = (D_ > d / 2 + 0.25) & (D_ < d / 2 + back); q = np.where(near)[0]; q = q[np.lexsort((np.array([R.random() for _ in q]), np.round(D_[q])))]
        ga, gb = np.meshgrid(np.linspace(-w / 2 - room, w / 2 + room, 21), np.linspace(-d / 2 - room, d / 2 + room, 19)); ga, gb = ga.ravel(), gb.ravel()
        for n in q:
            y, x = J[n], I[n]
            if full[y, x]: continue
            fx, fz = ni[y, x] - x, nj[y, x] - y; ry = math.atan2(fx, fz); c, s = math.cos(ry), math.sin(ry); X, Z = (x + 0.5) / k - HALF, (y + 0.5) / k - HALF
            a_, b_ = ((X + ga * c + gb * s + HALF) * k).astype(int), ((Z - ga * s + gb * c + HALF) * k).astype(int)
            if a_.min() < 0 or b_.min() < 0 or a_.max() >= N or b_.max() >= N or full[b_, a_].any() or under_planes(D, X, Z) or R.random() > share: continue
            home(X, Z, ry, w, (S['high'][0] + R.random() * (S['high'][1] - S['high'][0])) * (0.85 if far[y, x] < 0 else 1.0) * (0.85 if w < 5 else 1), d); built += 1
            ink_ = Image.new('L', (N // 32, N // 32)); ox, oy = max(0, x - N // 64), max(0, y - N // 64); ImageDraw.Draw(ink_).polygon([(p[0] - ox, p[1] - oy) for p in corners(X, Z, ry, w, d, 0.1)], fill=1); spot = np.array(ink_) > 0
            part = full[oy:oy + N // 32, ox:ox + N // 32]; part |= spot[:part.shape[0], :part.shape[1]]
    # gardens: the widest gaps first
    lawns = Mesh(); room = ndimage.distance_transform_edt(~full) / k; J, I = np.mgrid[0:N:3, 0:N:3]; J, I = J.ravel(), I.ravel(); sel = (room[J, I] > 1.35) & (far[J, I] < 95) & (abs(far[J, I]) > 0.8); J, I = J[sel], I[sel]; made = np.zeros((0, 3))
    kinds = {'cypress': 0, 'pine': 1, 'round': 2, 'bush': 3} if city == 'rome' else None
    for n in np.argsort(-room[J, I]):
        y, x = J[n], I[n]; X, Z = (x + 0.5) / k - HALF, (y + 0.5) / k - HALF; low = under_planes(D, X, Z); r = min(float(room[y, x]) - 0.25, 9 if low else 4.4)
        if len(made): r = min(r, float((np.hypot(made[:, 0] - X, made[:, 1] - Z) - made[:, 2]).min()) - 0.7)
        if r < 1.1: continue
        made = np.vstack([made, (X, Z, r)]); high = 0.078 if far[y, x] < 0 else -0.04; P = [(X + math.cos(i * 0.698) * r * q, Z + math.sin(i * 0.698) * r * q) for i in range(9) for q in [R.uniform(0.84, 1.0)]]
        for i in range(1, 8): lawns.tri(*[(p[0], high, p[1]) for p in (P[0], P[i], P[i + 1])], rgb(S['grass']))
        m = 1 if r < 1.9 else 3 if r < 3 else 5 if r < 5 else 9; turn = R.random() * 6
        if S.get('dry'): m = R.choice((0, 0, 1)) if r < 3 else R.choice((0, 1, 2, 3))
        for i in range(m):
            a_ = turn + i * 6.283 / m; o = 0 if m == 1 else r * 0.58; s = R.uniform(0.6, 0.85)
            if m == 9: a_ = turn + (i % 3) * 2.1 + R.uniform(-0.45, 0.45); o = r * R.uniform(0.2, 0.8)      # a big one: loose clumps, no ring
            t = R.choice(S['trees']) if not kinds else kinds['bush'] if low else kinds['pine'] if r > 2.6 and i == 0 else R.choice([kinds['bush'], kinds['round'], kinds['cypress']]) if m > 1 else R.choice([kinds['round'], kinds['cypress'], kinds['bush']])
            b_ = R.random() * 6.28; co, si = math.cos(b_) * s, math.sin(b_) * s; trees[t].extend([round(e, 3) for e in (co, 0, -si, 0, 0, s, 0, 0, si, 0, co, 0, X + math.cos(a_) * o, -0.1, Z + math.sin(a_) * o, 1)])
    print(city, 'filled in:', built, 'houses,', len(made), 'gardens'); return lawns

def build(city):
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); S = STYLE[city]; R = random.Random(7); m = D['map']; raw = f'tools/raw/{city}/'; wild = city in ALPINE; reach = 330 if wild else SEEN; D['trees'] = [t for t in D['trees'] if not t['name'].startswith('around_')]
    if AGAIN:                                   # what this file has planted before goes first
        for t in D['trees']: t['at'] = [v for i in range(0, len(t['at']), 16) if t['at'][i + 13] != -0.1 for v in t['at'][i:i + 16]]
    places = places_of(D); d = border(city, m, places); g = Mesh()
    d[::2, ::2].astype(np.float32).tofile(raw + 'edge.f32')
    if not AGAIN: Image.fromarray(np.clip(np.rint(128 + d[2::4, 2::4] / 1.5 * ALPINE.get(city, 1)), 0, 255).astype(np.uint8)).save(f'textures/{city}_edge.png')
    def dist(x, z):
        u = min(max((x + HALF) / 2 / HALF * OUT - 0.5, 0), OUT - 1.001); v = min(max((z + HALF) / 2 / HALF * OUT - 0.5, 0), OUT - 1.001); i, j = int(u), int(v); u -= i; v -= j
        return float((d[j, i] * (1 - u) + d[j, i + 1] * u) * (1 - v) + (d[j + 1, i] * (1 - u) + d[j + 1, i + 1] * u) * v)
    def slope(x, z):
        a, b = dist(x + 1.5, z) - dist(x - 1.5, z), dist(x, z + 1.5) - dist(x, z - 1.5); l = math.hypot(a, b) or 1; return a / l, b / l
    shapes = raw + 'shapes.json'; made = os.path.exists(shapes)      # a town whose ground is made by tools/town_ground.py: it goes on out here
    if made and not wild:                       # in its colours, or its border shows as a line across every street
        C_ = town_ground.STYLE[city]; S = {**S, 'kerb': C_['pave'], 'edge': C_['kerb'], 'tar': C_['tar'], 'ground': C_['base'], 'grass': S['grass'] if S.get('dry') else C_['lawn']}; shore_ = shapely.from_wkt(json.load(open(shapes))['town']).buffer(1.2); shapely.prepare(shore_)
    quays = Quays(D['extras']['river'], dist, slope, QUAYS[city], (lambda p: shore_.contains(Point(p))) if made else None) if city in QUAYS else None
    keep = np.zeros((OUT, OUT), bool); laned = np.zeros((OUT, OUT), bool)
    # ---- the centre as it is: what stands there, and the farms and fields at its edge that make room for houses
    r = D['extras']['river']; bed = lambda x, z: r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']) - x
    exits = [[tuple(p[:2]) for p in q['pts']][-30:] for q in D['traffic']['paths'] if str(q.get('b')).startswith('far')]
    open_ = Image.new('L', (OUT, OUT)); green = ImageDraw.Draw(open_)
    busy = Image.new('L', (OUT, OUT)); ink = ImageDraw.Draw(busy); px = lambda x, z: ((x + HALF) / 2 / HALF * OUT, (z + HALF) / 2 / HALF * OUT)
    inside = lambda x, z, more=0: any(max(in_place(q, x, z)) < more for q in places)
    town_json = json.load(open(raw + 'town.json')) if made else {}
    for f in glob.glob(raw + 'again/*.bin') if AGAIN else []:       # whatever is higher than the paving is in the way
        if f.endswith('around_ground.bin'): continue
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9)
        for t in v[(v[:, :, 1].max(1) > 0.045) & (v[:, :, 1].max(1) < 40) & (abs(v[:, :, 0]).max(1) < 250)]: ink.polygon([px(p[0], p[2]) for p in t], fill=255)
    if AGAIN: green.rectangle([0, 0, OUT, OUT], fill=255)
    high = [[tuple(p) for p in t['rail']['tracks'][0]] for t in D['transit'] if t.get('rail')]      # a line that goes through the town on a viaduct (tools/web/js/viaduct.js): no house, no tree and no lane under it
    for f in [] if AGAIN else glob.glob(raw + 'static*.bin'):
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9); what = np.ones(len(v), np.uint8); lo, hi = v[:, :, 1].min(1), v[:, :, 1].max(1); mid = v[:, :, :3].mean(1)
        if os.path.exists(f[:-4] + '.gone'): i = np.fromfile(f[:-4] + '.gone', np.int32); what[i] = 0; v[i] = v[i][:, :1]; v[i, :, 1] = -9; hi[i] = lo[i] = -9; mid[i] = 0      # made room for houses (tools/plots.py)
        land = abs(v[:, :, 0]).max() > 250 and not inside(*mid[abs(mid[:, 0]).argmax()][[0, 2]], 200) if city == 'rome' else abs(v[:, :, 0]).max() > 250
        near = np.array([dist(x, z) for x, z in mid[:, [0, 2]]])
        if land:
            c = v[:, 0, 3:6]; road = (lo > 0.06) & (hi < 0.2) & (wild | ~((c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4)))
            # the roads between the last junction and the border are laid again further down, with the pavements of the town
            w = np.array([p[:2] for q in D['traffic']['paths'] if str(q.get('b')).startswith('far') for p in q['pts']]); what[road & (np.array([np.hypot(w[:, 0] - a, w[:, 1] - b).min() for a, b in mid[:, [0, 2]]]) < 5)] = 0
            country = ~road & (hi > (-0.05 if wild else -0.9)) & ((c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4) | (city == 'cairo') & (c[:, 2] < c[:, 0] * 0.66) | (near > -14))
            what[country] = 2; solid = road
            for t in v[country]:
                if max(dist(p[0], p[2]) for p in t) > -60: green.polygon([px(p[0], p[2]) for p in t], fill=255)
            for t in v[(lo > 0.03) & (lo < 0.2) & ~road & ~country]: ink.polygon([px(p[0], p[2]) for p in t], fill=255)
        else:
            # what touches seen from above stays or goes together: farms, huts and their fences, but no gates over a street
            was = what.copy(); solid = hi > 0.3; loose = Image.new('L', (3200, 2400)); lk = ImageDraw.Draw(loose); at4 = lambda x, z: ((x + 200) * 8, (z + 150) * 8)
            sel = np.where((near > -34) & (near < 40) & (abs(mid[:, 0]) < 199) & (abs(mid[:, 2]) < 149))[0]
            for i in sel: lk.polygon([at4(p[0], p[2]) for p in v[i]], fill=255, outline=255)
            left = loose.filter(ImageFilter.MaxFilter(3)); seen = {}
            for i in sel:
                a = tuple(int(q) for q in at4(mid[i, 0], mid[i, 2])); c = left.getpixel(a)
                if c == 255: c = len(seen) % 250 + 1; seen[len(seen)] = c; ImageDraw.floodfill(left, a, c)
                seen.setdefault(('g', c), []).append(i)
            for q, w in seen.items():
                if not isinstance(q, tuple): continue
                x, z = mid[w][:, [0, 2]].mean(0)
                if near[w].min() > -20 and near[w].mean() > -17 and abs(bed(x, z)) > 12 and not inside(x, z, 6) and not any(abs(mid[w][:, 0] - a) .min() < 5 and abs(mid[w][:, 2] - b).min() < 5 for r_ in exits for a, b in r_): what[w] = 0
            for own in filter(os.path.exists, (f[:-4] + '.homes', f[:-4] + '.stands')):       # but the houses of the town stay: without them only their outline lay on the ground
                for a, b in np.fromfile(own, np.float32).reshape(-1, 4)[:, :2].astype(int): what[a:b] = was[a:b]
            solid &= what == 1
            c = v[:, 0, 3:6]; lawn = (what == 1) & (hi < 0.06) & (lo > -0.05) & (near > -75) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4)
            what[lawn] = 2
            for t in v[lawn]: green.polygon([px(p[0], p[2]) for p in t], fill=255)
            if city == 'rome': what[(what == 1) & (lo == 0) & (hi == 0) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4) & np.array([max(dist(p[0], p[2]) for p in t) > -44 for t in v])] = 2      # long pieces from the middle of town to its edge: a green splinter was left between the houses
        if land and wild: what[(near > -14) & ~((lo > 0.015) & (hi < 0.2)) & ((v[:, :, 1].min(1) < -0.03) | (abs(np.array([bed(a, b) for a, b in mid[:, [0, 2]]])) < 9))] = 0      # its rough river bed: the channel goes on below
        if land and not wild: what[(near > -PAD[city] - 0.5) & ~((lo > 0.015) & (hi < 0.2)) & (abs(np.array([[bed(p[0], p[2]) for p in t] for t in v])).min(1) < r['half'] + 2.5)] = 0      # the rough banks behind the town: the quays go on below
        if quays and not quays.town:    # the last pieces of the town's quays: they are laid anew, in one line up to the avenue
            off = abs(np.array([[bed(p[0], p[2]) for p in t] for t in v])); on = lambda z: any(z * way > min(q[0] * way for q in at.values()) - 0.3 for way, at in quays.ends)
            what[(off.min(1) > r['half'] - 0.4) & (off.max(1) < r['half'] + 0.95) & (hi < 0.7) & np.array([on(z) for z in mid[:, 2]])] = 0
        if land and wild:               # and all the way to the junction, or the edges of two roads show; the plants still see the old piece as street
            w = np.array([p[:2] for q in D['traffic']['paths'] if str(q.get('b')).startswith('far') for p in q['pts']]); shown = what.copy()
            shown[road & (np.array([np.hypot(w[:, 0] - a, w[:, 1] - b).min() for a, b in mid[:, [0, 2]]]) < 5)] = 0; shown.tofile(f[:-4] + '.what')
        else:
            if made and land:
                what[what == 2] = 0      # the country roads of the export go: the net below lays them anew from the gate on, and what was left of them lay in and over the new ones
                if (abs(lo - 0.124) < 1e-3).sum() > 50: what[(lo > 0.06) & (hi > 0.118) & (hi < 0.142)] = 0      # their kerbs slope; not in the piece of land with the railway: its rails are as high
                solid &= what == 1
            if high and (abs(lo - 5.9) + abs(hi - 5.9) < 1e-3).sum() > 200: up = (near > -40) & (shapely.distance(shapely.multilinestrings([LineString(q) for q in high]), shapely.points(mid[:, 0], mid[:, 2])) < 4.4) & (hi > lo.min()) & (lo > -9); what[up] = 3; solid |= up      # the viaduct goes on out of town: 3 = build_models.gd does not cut it at the border
            what.tofile(f[:-4] + '.what')
        for t in v[solid]:
            if max(dist(p[0], p[2]) for p in t) > -60: ink.polygon([px(p[0], p[2]) for p in t], fill=255)
    for a, b, w, h, c_, s_ in places: ink.polygon([px(a + u * w * c_ + v * h * s_, b - u * w * s_ + v * h * c_) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=255)
    for t in [] if AGAIN else D['transit']: ink.ellipse([*px(t['x'] - t['w'] / 2, t['z'] - t['w'] / 2), *px(t['x'] + t['w'] / 2, t['z'] + t['w'] / 2)], fill=255)
    # never on a sight, its way in, a plot of tools/plots.py or a street
    def block(x, z, ry, w, d): c_, s_ = math.cos(ry), math.sin(ry); ink.polygon([px(x + a * c_ + b * s_, z - a * s_ + b * c_) for a, b in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))], fill=255)
    for id, q in D['sites'].items():
        block(q['x'], q['z'], q['ry'], q['w'] + 7, q['d'] + 7); p = raw + id + '_carpet.bin'
        if os.path.exists(p):
            for a, b in np.fromfile(p, np.float32)[1:].reshape(-1, 9)[:, [0, 2]]: ink.ellipse([*px(a - 2, b - 2), *px(a + 2, b + 2)], fill=255)
    if wild:                                                        # the ski slope and the railway
        q = next(q for q in D['sites'].values() if q.get('mount')); l = D['transit'][0]['line']; a, b = q['x'] - 48 * math.sin(q['ry']), q['z'] - 48 * math.cos(q['ry'])
        block(a - 5 * math.cos(q['ry']), b + 5 * math.sin(q['ry']), q['ry'], 68, 88); block(l['x'], sum(l['portals']) / 2, 0, 10, l['portals'][1] - l['portals'][0] + 20)
        brook = Brook(next(q for q in D['transit'] if q['id'] == 'falls')); f = brook.f
        for x, z, t in zip(brook.x[::4], brook.z[::4], brook.t[::4]): w = 14 + min(12, t * 0.6); ink.ellipse([*px(x - w, z - w), *px(x + w, z + w)], fill=255)      # the flank with the stream
    if wild:
        q = D['sites']['steg']; block(q['x'] - 34 * math.sin(q['ry']), q['z'] - 34 * math.cos(q['ry']), q['ry'], 74, 56); q = D['sites']['stollen']; block(q['x'], q['z'] - 13, q['ry'], 24, 16); q = D['sites']['therme']; block(q['x'] - 20 * math.sin(q['ry']), q['z'] - 20 * math.cos(q['ry']), q['ry'], 30, 26)
    for q in D['plots']: block(q['x'], q['z'], q['ry'], 14, 13)
    for q in D['traffic']['paths']:
        for a, b in [p[:2] for p in q['pts']]: ink.ellipse([*px(a - 4.6, b - 4.6), *px(a + 4.6, b + 4.6)], fill=255)
    for i in range(-300, 300, 2): x = i + bed(i, i); ink.ellipse([*px(x - 9.5, i - 9.5), *px(x + 9.5, i + 9.5)], fill=255)
    busy = np.asarray(busy.filter(ImageFilter.MaxFilter(3))) > 0; busy |= np.asarray(open_.filter(ImageFilter.MaxFilter(3))) == 0
    def mark(x, z, r, to):
        i, j, q = int((x + HALF) / 2 / HALF * OUT), int((z + HALF) / 2 / HALF * OUT), int(r / 2 / HALF * OUT) + 1
        if 0 <= i < OUT and 0 <= j < OUT: to[max(0, j - q):j + q + 1, max(0, i - q):i + q + 1] = True
    def taken(x, z, at):
        i, j = int((x + HALF) / 2 / HALF * OUT), int((z + HALF) / 2 / HALF * OUT); return not (0 <= i < OUT and 0 <= j < OUT) or at[j, i]
    def along(pts, r, to):
        for (ax, az), (bx, bz) in zip(pts, pts[1:]):
            n = int(math.dist((ax, az), (bx, bz)) / 2) + 1
            for i in range(n): mark(ax + (bx - ax) * i / n, az + (bz - az) * i / n, r, to)
    def strip(pts, o0, o1, y, col, start=None, ring=False, y1=None):
        """A band beside a line, from o0 to o1 metres to its right; only where it lies outside (start = how far)"""
        n = len(pts); side = []
        for i in range(n):
            a = pts[(i - 1) % n] if ring else pts[max(0, i - 1)]; b = pts[(i + 1) % n] if ring else pts[min(n - 1, i + 1)]
            l = math.dist(a, b) or 1; side.append((-(b[1] - a[1]) / l, (b[0] - a[0]) / l))
        for i in range(n if ring else n - 1):
            j = (i + 1) % n; mid = dist((pts[i][0] + pts[j][0]) / 2, (pts[i][1] + pts[j][1]) / 2)
            if start is not None and not start < mid < reach: continue
            P = lambda k, o, h: (pts[k][0] + side[k][0] * o, h, pts[k][1] + side[k][1] * o); h = y if y1 is None else y1
            g.quad(P(i, o0, y), P(j, o0, y), P(j, o1, h), P(i, o1, h), col)
    # ---- the ground, cut along the border
    # heights, so far apart that nothing flickers from afar: ground -0.12, lanes -0.09 to -0.03, river 0, avenue and roads above
    C = 10; ground = rgb(S['ground']); near_, far_ = [], [] #     # a town whose ground is made by tools/town_ground.py: its stones and its asphalt go on out here
    cells = [(x, z, C) for x in range(-300, 300, C) for z in range(-300, 300, C)]
    while cells:
            x, z, C = cells.pop()
            if C > 2.5 and wild and abs(bed(x + C / 2, z + C / 2)) < 7 + C or C > 2 and abs(dist(x + C / 2, z + C / 2)) < C * 1.2: cells += [(x + a, z + b, C / 2) for a in (0, C / 2) for b in (0, C / 2)]; continue   # small pieces along the border
            q = [(x, z), (x + C, z), (x + C, z + C), (x, z + C)]; e = [dist(*p) + 14 * wild for p in q]
            if min(e) > (reach if wild else SEEN) or max(e) < 0 and not made or wild and (min(e) > 22 and min(abs(bed(*p)) for p in q) > 27 or min(abs(bed(*p)) for p in q) < 4.7): continue
            poly = []
            for i in range(4):
                a, b, s, t = q[i], q[(i + 1) % 4], e[i], e[(i + 1) % 4]
                if s >= 0: poly.append(a)
                if (s >= 0) != (t >= 0): k = s / (s - t); poly.append((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k))
            if made:
                if len(poly) > 2: far_.append(Polygon(poly))
                if min(e) < 0: near_.append(Polygon(q))
                continue
            for i in range(1, len(poly) - 1): g.tri(*[(p[0], -0.12, p[1]) for p in (poly[0], poly[i], poly[i + 1])], ground)
    if made:                                    # the same facets as in town, and the farther out the larger
        F = town_ground.Ground(None); town_ = shapely.from_wkt(json.load(open(shapes))['town']); all_ = unary_union(far_).buffer(0.01).buffer(-0.01); mid_ = town_.buffer(45)
        belt = unary_union(near_).difference(all_).difference(town_); F.facets(belt, 0.0, ground, 2.4, 0.07); F.facets(all_.intersection(mid_), -0.12, ground, 3.6, 0.07); F.facets(all_.difference(mid_), -0.12, ground, 7.0, 0.08)
        for P_, y, c in F.later: g.tri(*[(p[0], y, p[1]) for p in P_], c, 0.0, street_net.STONE)
        print('ground around the town:', len(F.later), 'facets')
    # ---- the ring avenue: a line that keeps its distance from the border
    def ring(level, both=False):          # both: where the line runs off into the ground of the airport it is followed the other way round as well
        x, z = m['x'], m['z']
        while dist(x, z) < level: z -= 0.5
        first = (x, z); ways_ = []
        for way in (1, -1):
            pts = [first]; x, z = first
            for i in range(300 if both else 900):
                a, b = slope(x, z); x -= b * 2.5 * way; z += a * 2.5 * way
                for _ in range(2): a, b = slope(x, z); e = level - dist(x, z); x += a * e; z += b * e
                if i > 20 and math.dist((x, z), first) < 2.6: return pts
                pts.append((x, z))
            ways_.append(pts)
        if not both: raise Exception('the ring does not close')
        return ways_[1][:0:-1] + ways_[0]
    avenue = [] if wild else ring(3.6)
    if avenue:                                  # the first point is only roughly in place, and the last ones may crowd it
        for _ in range(4): (x, z), n = avenue[0], slope(*avenue[0]); e = 3.6 - dist(x, z); avenue[0] = (x + n[0] * e, z + n[1] * e)
        L = LineString([*avenue, avenue[0]]); n = round(L.length / 2.5); avenue = [L.interpolate(i / n, normalized=True).coords[0] for i in range(n)]
        avenue = [tuple((avenue[i - 1][k] + 2 * p[k] + avenue[(i + 1) % n][k]) / 4 for k in (0, 1)) for i, p in enumerate(avenue)]
    out_ = 1 if wild or (lambda a, b: (lambda n: -(b[1] - a[1]) * n[0] + (b[0] - a[0]) * n[1])(slope(*a)))(avenue[0], avenue[1]) > 0 else -1      # which side of the avenue looks out of town
    flat = lambda x, z, r, y, c: [g.tri((x, y, z), *[(x + math.cos(q) * r, y, z + math.sin(q) * r) for q in (i * 1.0472, (i + 1) * 1.0472)], rgb(c)) for i in range(6)]
    # ---- the river, the roads out of town and the railway carry on from the centre
    r = D['extras']['river']; river = [(r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']), z) for z in (range(CAVES[0][0] - 8, CAVES[1][0] + 9, 3) if wild else range(-300, 301, 3))]
    roads = []; gates = []; seen = set(); later = []      # gates: the last steps of the street in town, so that the road goes on from it without a seam
    for q in D['traffic']['paths']:
        if not str(q.get('b')).startswith('far') or q['b'] in seen: continue
        seen.add(q['b']); far = next(o for o in D['traffic']['paths'] if o.get('a') == q['b'] and o.get('b') == q['a'])
        if wild:                                # soon after the gate it swings away from the river: beside the water there is no room for the mountain with the tunnel
            for o in (q, far):
                for p in o['pts']: t = min(1, max(0, (-62 - p[1]) / 34)); p[0] = round(p[0] + 9 * t * t * (3 - 2 * t), 3)
        pts = [tuple(p[:2]) for p in q['pts']]
        back = [tuple(p[:2]) for p in far['pts']][::-1]; n = min(len(pts), len(back)); pts = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(pts[:n], back[:n])]   # the middle of the two lanes
        a = math.atan2(pts[-1][1] - pts[-6][1], pts[-1][0] - pts[-6][0]); x, z = pts[-1]; w = R.random() * 6
        if wild:                                # up the valley beside the river
            for i in range(46): z -= 6; x += (25 + bed(x, z)) * 0.3; pts.append((x, z))
            for p, k in ((q, 1), (far, -1)):    # the cars follow it round the next bend, out of sight
                L = [0]
                for a_, b_ in zip(pts, pts[1:]): L.append(L[-1] + math.dist(a_, b_))
                M = lambda t: (np.interp(t, L, [e[0] for e in pts]), np.interp(t, L, [e[1] for e in pts])); more = []; t = L[n - 1] + 3
                while M(t)[1] > FAR_END: (x0, z0), (x1, z1), (x2, z2) = M(t - 2), M(t), M(t + 2); l = math.hypot(x2 - x0, z2 - z0); more.append([round(float(x1 - (z2 - z0) / l * 0.95 * k), 3), round(float(z1 + (x2 - x0) / l * 0.95 * k), 3)]); t += 3
                if k > 0: longer = (p, p['pts'] + more)
                else: later = [longer, (p, more[::-1] + p['pts'])]
            tunnel = Bore(pts); pts[:] = tunnel.open; D['tunnel'] = {'x': round(tunnel.x, 2), 'z': tunnel.z, 'dx': round(tunnel.dx, 4), 'dz': round(tunnel.dz, 4)}      # tools/relief.py keeps the ground level there
        for i in range(0 if wild else 26): a += 0.045 * math.sin(i * 0.33 + w); x += 6 * math.cos(a); z += 6 * math.sin(a); pts.append((x, z))
        roads.append(pts); last = [[p[:2] for p in o['pts']][::k] for o, k in ((next(o for o in D['traffic']['paths'] if o.get('b') == q['a'] and o.get('a') != q['b']), 1), (next(o for o in D['traffic']['paths'] if o.get('a') == q['a'] and o.get('b') != q['b']), -1))]; e = [((a_[0] + b_[0]) / 2, (a_[1] + b_[1]) / 2) for a_, b_ in zip(last[0][-3:], last[1][-3:])]; gates.append([p for p in e if 0.3 < math.dist(p, roads[-1][0]) < 1.4])
        if made:                                # straight on from the gate itself, or a piece is missing where two streets meet there
            n = town_json['nodes'][q['a']]; p = next(p for p in pts if math.dist(n, p) > 1.0); l = math.dist(n, p); gates[-1] = [(n[0] + (n[0] - p[0]) / l * 2.5, n[1] + (n[1] - p[1]) / l * 2.5), tuple(n)]; pts[:] = [q for q in pts if math.dist(n, q) > 0.3]
    rail = [t for t in D['transit'] if t['kind'] == 'train' and not t.get('rail')]
    if wild: rail = []
    if wild:                                                        # the walled channel of the town, at the same level
        # water, gravel and boulders as in the middle of town, all the way up and down the valley
        half_ = 3.7; first_ = len(g.v); q_ = random.Random(77); at_river = lambda z, o, y: (r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']) + o, y, z)
        for i, c in enumerate(('#2f9c93', '#3aada2', '#4fbfb2', '#4fbfb2', '#3aada2', '#2f9c93')): strip(river, (i / 3 - 1) * half_, ((i + 1) / 3 - 1) * half_, -0.86, rgb(c), -17)
        def wisp(z0, o, l, h, c):               # thin foam along the current
            P = lambda i, e: at_river(z0 + (i / 5 - 0.5) * l, o + math.sin(i * 0.8 + z0) * 0.12 + e * h * math.sin(math.pi * min(0.97, i / 5 + 0.03)), -0.76)
            for i in range(5): g.quad(P(i, -1), P(i + 1, -1), P(i + 1, 1), P(i, 1), rgb(c))
        outside_ = lambda z, a=2: a < dist(at_river(z, 0, 0)[0], z) < 200
        for i in range(260):                    # as many as in town, otherwise the river changes at the border
            z = q_.uniform(-300, 300)
            if outside_(z): wisp(z, q_.uniform(-2.4, 2.4), q_.uniform(1.3, 3), q_.uniform(0.04, 0.09), q_.choice(('#8fdcd2', '#a6e6dd', '#7fd2c8')))
        for i in range(first_, len(g.v)): p = g.v[i]; g.v[i] = (*p[:6], -0.05, 0.18, *p[8:])      # it ripples, and shines like the water in town
        for k in (-1, 1):
            strip(river, k * 5.3, k * 9.5, -0.05, rgb(S['ground']), -17)
            lip = lambda z: k * r['half']      # the walls below are made by tools/relief.py: walls()
            for i in range(-399, 398):
                if not -17 < dist(at_river(i, 0, 0)[0], i) < reach: continue
                a, b = i, i + 1; g.quad(at_river(a, k * 6, -0.09), at_river(b, k * 6, -0.09), at_river(b, lip(b), -0.12), at_river(a, lip(a), -0.12), rgb(q_.choice(('#7fb755', '#7db553'))))
                if q_.random() < 0.5 and outside_(i, 3): boulder(g, at_river(i, k * q_.uniform(2.7, 4.0), -0.85 + q_.random() * 0.2), 0.2 + 0.75 * q_.random() ** 2, rgb(q_.choice(('#8f959d', '#7f8690', '#a1a7af', '#a8a69c'))), q_)
            for i in range(100):                # some lie in the water
                z = q_.uniform(-200, 200)
                if outside_(z, 3): o, s_ = k * q_.uniform(0.6, 2.3), q_.uniform(0.35, 0.75); boulder(g, at_river(z, o, -0.95), s_, rgb(q_.choice(('#8f959d', '#7f8690', '#a1a7af'))), q_); wisp(z - s_ * 0.9, o, s_ * 1.6, s_ * 0.6, '#e6f7f4')
    else:
        w_ = r['half']      # in Rome tools/river_bed.gd digs the channel instead of this flat river, and Quays builds its walls
        if city not in QUAYS: strip(river, -w_ - 3.2, w_ + 3.2, 0.0, rgb(S.get('shore', SHORE)), 0.5); strip(river, -w_, w_, 0.03, rgb(S.get('water', WATER)), 0.5)
        run = lambda z, o, y: (r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']) + o, y, z)
        for i in range(0 if quays else -300, 0 if quays else 300, 2):           # the quays of the town go on as far as the avenue
            e = dist(run(i + 1, 0, 0)[0], i + 1)
            if -PAD[city] - 8 < e < 2:          # the ground of the town has gaps along the bank: a little lower there is some more
                for k in (-1, 1): g.quad(run(i, k * (w_ + 0.55), -0.06), run(i + 2, k * (w_ + 0.55), -0.06), run(i + 2, k * (w_ + 16), -0.06), run(i, k * (w_ + 16), -0.06), ground)
            if not -PAD[city] - 1.5 < e < 2: continue
            for k in (-1, 1):
                band = lambda o0, y0, o1, y1, c: g.quad(run(i, k * o0, y0), run(i + 2, k * o0, y0), run(i + 2, k * o1, y1), run(i, k * o1, y1), rgb(c))
                up = 0.42 if dist(run(i + 1, k * w_, 0)[0], i + 1) < -1.6 else 0.02; band(w_ + 0.55, -0.02, w_ + 10, -0.02, S['ground']); band(w_ - 0.2, -2.2, w_, up, S['kerb']); band(w_, up, w_ + 0.45, up, '#fff6e0' if up > 0.1 else S['kerb']); band(w_ + 0.45, up, w_ + 0.55, -0.02, S['kerb'])
    along(river, 11.5 + max(0, r['half'] - 5), keep); crossing = keep.copy()
    own = one_road(quays, city, D['traffic']['paths'], roads, gates) if quays and made else {}
    lines_ = [soft([*before, *pts]) for pts, before in zip(roads, gates)]      # as they are drawn; own: which of them is the road along the river
    laid, ends_ = parted(avenue, {n: LineString(lines_[n]) for n in own.values()}) if own else ([avenue + avenue[:1]], [])
    for p, n in ends_: i = min(range(1, len(lines_[n])), key=lambda i: LineString(lines_[n][i - 1:i + 1]).distance(Point(p))); lines_[n].insert(i, p)      # both know the place where they meet
    drawn = unary_union([LineString(q) for q in laid]); on_quay = unary_union([LineString(lines_[n]) for n in own.values()])
    if ends_: quays.meet(drawn)
    walks = []; streets = []                   # Rome: the roads along the river, from the avenue into the haze
    if quays:
        quays.walls(rgb(S['kerb']), rgb('#fff6e0'), rgb(S['ground'])); q = town_ground.STYLE[city]['river'] if made else dict(stone=S['kerb'], cap='#fff6e0', moss='#c9ae86')
        if made: quays.like_town([p for q in laid for p in q], q)
        quays.bridges([p for q in laid for p in q], rgb(q['stone']), rgb(q['cap']), rgb(q['stone'] if made else q['moss']))
        for way, at in quays.ends:
            for k, (z0, z1, z2) in at.items():
                far = way * 235
                for z_, to, wide in ((z0, z1, 1.9), (z2, far, quays.WALK + 0.1)): walks.append(Polygon(quays.line(k, z_, to, 0.3) + quays.line(k, z_, to, wide)[::-1]))
                a = quays.until(z2 - way * 9, way, lambda z: dist(*quays.bank(k, z, quays.ROAD_AT)) > 5.2) if (way, k) not in own else z2; streets.append((way, k, quays.line(k, a, far, quays.ROAD_AT)))
        for _, _, pts in streets: along(pts, 6.2, keep)
    for a, b in [] if quays else zip(avenue, avenue[1:]):      # where the avenue crosses the river it is a bridge with a low wall on both sides
        x, z = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        if abs(x - (r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']))) < 11 and dist(x, z) < 8:
            nx, nz = slope(x, z)
            for o in (-3.9, 3.9): P = lambda p, y, k: (p[0] + nx * (o + k), y, p[1] + nz * (o + k)); g.quad(P(a, 0, 0), P(b, 0, 0), P(b, 0.7, 0), P(a, 0.7, 0), rgb(S['kerb'])); g.quad(P(a, 0, .3), P(b, 0, .3), P(b, 0.7, .3), P(a, 0.7, .3), rgb(S['kerb'])); g.quad(P(a, .7, 0), P(b, .7, 0), P(b, .7, .3), P(a, .7, .3), rgb('#fff6e0'))
    for t in rail:
        line = [away(t)(i) for i in range(0, 200, 5)]; strip(line, -8, 8, 0.02, rgb('#b3a294'), 0.0); along(line, 13, keep)
    for line in high: along(line, 5.2, keep); along(line, 4.2, laned)
    if wild:
        for pts in roads:
            for k in (-1, 1): strip(pts, k * 2.98, k * 4.6, 0.08, rgb(S['ground']), 1, y1=-0.05); strip(pts, k * 4.6, k * 8.2, -0.05, rgb(S['ground']), 1, y1=-0.6)
    for pts in roads:
        if wild: [strip([(2 * pts[0][0] - pts[1][0], 2 * pts[0][1] - pts[1][1])] + pts, -w, w, y, rgb(S[c]), -60) for w, y, c in ((ROAD[0], 0.09, 'kerb'), (ROAD[1], 0.1, 'edge'), (ROAD[2], 0.118, 'tar'))]      # the pavements of the town go on
        along(pts, 6.6, keep); along(pts, 4.5, crossing)
    bend = lambda x, z: (x + 13 * math.sin(z * 0.021 + 1) + 7 * math.sin(z * 0.053 + x * 0.02), z + 14 * math.sin(x * 0.019 + 2) + 6 * math.sin(x * 0.047 - z * 0.017))
    # cut again and again, never in the middle, until the pieces are the size of a block: no two quarters look alike
    blocks, cuts = [], []
    def cut(x0, z0, x1, z1, deep):
        w, h = x1 - x0, z1 - z0
        if max(w, h) < 42 and (w * h < 1050 or R.random() < 0.12): return blocks.append((x0, z0, x1, z1))
        k = 0.34 + R.random() * 0.32; wide = 6.2 if deep < 4 else 4.2 if deep < 7 else 2.8
        if w * (0.8 + R.random() * 0.4) > h: c = x0 + w * k; cuts.append(((c, z0), (c, z1), wide)); cut(x0, z0, c, z1, deep + 1); cut(c, z0, x1, z1, deep + 1)
        else: c = z0 + h * k; cuts.append(((x0, c), (x1, c), wide)); cut(x0, z0, x1, c, deep + 1); cut(x0, c, x1, z1, deep + 1)
    if not wild: cut(-460, -460, 460, 460, 0)
    cuts = [q for q in cuts if q[2] > 4 or min(dist(*bend(*q[0])), dist(*bend(*q[1])), dist(*bend((q[0][0] + q[1][0]) / 2, (q[0][1] + q[1][1]) / 2))) < 45]     # far off the smallest lanes cannot be told apart
    lanes = [([bend(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)], w) for a, b, w in cuts for n in [max(8, round(math.dist(a, b) / 4))]]
    net = None
    if not wild:                                # all of them together, see tools/street_net.py
        main_ = np.array([p for n, q in enumerate(roads) if n not in own.values() for p in q]); L = LineString(river); w_ = r['half']; tracks = [Polygon([away(t)(a, b) for a, b in ((0, -9), (200, -9), (200, 9), (0, 9))]) for t in rail] + [LineString(q).buffer(4.2) for q in high]
        net = street_net.Net(avenue, dist, SEEN - 4, laid)
        for pts in lines_: net.road(pts)
        for way, k, pts in streets:
            if (way, k) not in own: net.road([net.avenue.interpolate(net.avenue.project(Point(pts[0]))).coords[0], *pts])
        for q in walks: net.path(q)
        net.lanes([(q, w > 4) for q, w in lanes], unary_union([L.buffer(w_ + (quays.ROAD_AT - 0.6 if quays else 6.5)), *(q.buffer(2.5) for q in tracks)]))
        net.build(L.buffer(w_ + (0.3 if quays else 3.2)), Polygon())      # the avenue has the same narrow pavement on both sides: a wide walk all round the town looked like a second road
        posts_, green_, near_tar = (net.tar.buffer(k) for k in (0.3, 1.0, 0.5)); [shapely.prepare(q) for q in (posts_, green_, near_tar)]
        for q, k in net.roads[net.big:]: along(list(q.coords), k[1] + 2.4, laned); along([p for p in q.coords if dist(*p) < 12], 3.2, crossing)
        T = {**{k: rgb(S[k]) for k in ('kerb', 'edge', 'tar')}, 'white': rgb('#fffaf0'), 'cream': rgb('#fff3d6'), 'setts': [rgb(c) for c in S.get('setts', [])], 'slabs': [rgb(c) for c in S.get('slabs', [])]}; sides = Mesh(); net.draw(g, T, sides, [shapely.from_wkt(json.load(open(shapes))[k]) for k in ('tar', 'walk', 'town')] if made else None)
    # ---- houses: a front along the avenue, then the blocks
    homes = {}; trees = [[] for _ in D['trees']]; count = 0
    if wild:                                                        # houses of the town itself stand along its edge
        import plots
        kinds = [h for h in plots.houses(city, D) if h[1] <= 7.4 and h[2] <= 7 and 0.7 < h[1] / h[2] < 1.6 and h[3] < 6.1]; edge = []
        def chalet(x, y, z, ry): t = plots.place(R.choice(kinds)[0], {'x': x, 'z': z, 'ry': ry}, 0, 0); t[:, :, 1] += y; edge.append(t)
    def home(x, z, ry, w, h, depth):
        if wild and -20 < x < -4 and z > 52: return                 # cut off between the railway and the river: no path gets there
        if wild:                                                    # looking into the valley
            rim.append((x - 3.9 * math.sin(ry), z - 3.9 * math.cos(ry), x, z, 4)); return stand.append((x, z, ry + math.pi))
        if not wild and dist(x, z) > 0 and under_planes(D, x, z): return
        if city == 'hongkong': q = min(1, max(0, .5 - (x + z) / 190)); h = S['high'][0] * (.8 + .5 * q) + (h - S['high'][0]) * q      # tall behind the town, low in front of it, where they would hide it
        if w < depth: w, depth, ry = depth, w, ry + math.pi / 2     # the ridge runs along the longer side
        e = dist(x, z); name = f"around_{'house' if e < 55 else 'far'}{R.randrange(3)}"
        homes.setdefault(name, []).extend([round(v, 2) for v in (x, z, ry, w, depth, h)] + [len(S['roofs']) + R.randrange(len(S['near'])) if S.get('near') and R.random() < 1.15 - max(e, 0) / 60 else R.randrange(len(S['roofs']))])      # close to the town in its colours
    def tree(x, z, s=1.0):
        a = R.random() * 6.28; k = s * (0.75 + R.random() * 0.5); co, si = math.cos(a) * k, math.sin(a) * k
        trees[R.choice(S['trees'])].extend([round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, -0.1, z, 1)])
    # the old edge of town: rows of houses up to the avenue
    built = []; rim = []; stand = []
    def fits(x, z, nx, nz, w, d):
        for a in np.arange(-w / 2, w / 2 + 0.1, 0.8):
            for b in np.arange(-d / 2, d / 2 + 0.1, 0.8):
                if taken(x - nz * a + nx * b, z + nx * a + nz * b, busy): return False
        return True
    if AGAIN:                                   # those of last time stay: people sit and wait beside them
        for name, q in D['around']['houses'].items():
            for i in range(0, len(q), 7):
                if dist(q[i], q[i + 1]) < 0: homes.setdefault(name, []).extend(q[i:i + 7]); built.append((q[i], q[i + 1]))
    for level in () if AGAIN else (-4.6, -11.0, -20.4, -26.8, -33.2, -39.6):
        if level < -BAND[city] - 2: break
        line = ring(level, True); gone = 9; dense = city == 'hongkong'
        if dense: line = [(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t) for a, b in zip(line, line[1:]) for t in np.arange(0, 1, 0.12 / max(0.12, math.dist(a, b)))]      # wall to wall: to the hand's breadth
        for a, b in zip(line, line[1:]):
            gone += math.dist(a, b)
            if gone < (9.5 if wild else 6.5 if dense else 6.6): continue
            nx, nz = slope(*b); w = 6.54 if dense else 6.3 + R.random() * 0.4; deep = 5.6 + R.random() * 0.6
            if wild: w, deep = 7.8, 7.4
            if not fits(*b, nx, nz, w - 0.4 * dense, deep): gone = 6.4 if dense else 5; continue
            gone = 0
            if not dense and R.random() < 0.06: continue
            built.append(b)
            home(*b, math.atan2(nx, nz), w, (S['high'][0] + R.random() * (S['high'][1] - S['high'][0])) * 0.85, deep)
            ink2 = [(b[0] - nz * s * w / 2 + nx * t * deep / 2, b[1] + nx * s * w / 2 + nz * t * deep / 2) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(*p) for p in ink2], fill=1); busy = np.array(q)
    groves = np.array([(t['at'][i + 12], t['at'][i + 14]) for t in D['trees'] for i in range(0, len(t['at']), 16) if dist(t['at'][i + 12], t['at'][i + 14]) < -2.2])
    for z in () if AGAIN else range(-150, 151, 2):       # what is still open: single houses, but none in a park
        for x in range(-150, 151, 2):
            if not -BAND[city] - 2 < dist(x, z) < -4 or taken(x, z, busy) or (np.hypot(groves[:, 0] - x, groves[:, 1] - z) < 8).sum() > 2: continue
            nx, nz = slope(x, z); w = next((w for w in ((7.8,) if wild else (6.4, 5.2)) if fits(x, z, nx, nz, w, w * 0.9)), 0)
            if not w: continue
            built.append((x, z)); home(x, z, math.atan2(nx, nz), w, (S['high'][0] + R.random() * (S['high'][1] - S['high'][0])) * 0.8, w * 0.88)
            q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(x - nz * s * w / 2 + nx * t * w * 0.45, z + nx * s * w / 2 + nz * t * w * 0.45) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=1); busy = np.array(q)
    def pencils(busy):                      # Hong Kong: narrow towers in what gaps are left, wall to wall as far as one sees
        n = 0
        for w, deep in ((3.6, 5.2), (3.1, 4.6)):
            for z in np.arange(-150, 151, 0.8):
                for x in np.arange(-150, 151, 0.8):
                    if taken(x, z, busy) or not -BAND[city] - 2 < dist(x, z) < -3.4 or (np.hypot(groves[:, 0] - x, groves[:, 1] - z) < 8).sum() > 2: continue
                    nx, nz = slope(x, z); way = next((t for t in ((nx, nz), (-nz, nx)) if all(not taken(x - t[1] * a + t[0] * b, z + t[0] * a + t[1] * b, busy) for a in np.linspace(-w / 2, w / 2, 6) for b in np.linspace(-deep / 2, deep / 2, 8))), None)
                    if not way: continue
                    nx, nz = way; n += 1; built.append((x, z)); home(x, z, math.atan2(nx, nz), w, 10, deep)
                    q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(x - nz * s * w / 2 + nx * t * deep / 2, z + nx * s * w / 2 + nz * t * deep / 2) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=1); busy = np.array(q)
        print('hongkong', n, 'pencils in the gaps'); return busy
    if city == 'hongkong' and not AGAIN: busy = pencils(busy)
    near_built = lambda x, z: any(abs(x - p[0]) < 4.6 and abs(z - p[1]) < 4.6 for p in built)
    row = []; R2 = random.Random(11); bank_trees = []
    for way, k, pts in streets:                 # houses that look over the road at the river, and trees along the wall
        by_avenue = (lambda p, far: drawn.distance(Point(p)) > far) if ends_ else (lambda p, far: False)      # where it does not go round
        gone = 9; line = quays.line(k, pts[0][1], pts[-1][1], quays.ROAD_AT + 6.9, 0.5); turn = 0
        for a, b in zip(line, line[1:]):
            gone += math.dist(a, b)
            if gone < 6.8 or not (11.5 < dist(*b) or by_avenue(b, 9)) or dist(*b) > SEEN - 8 or quays.behind(*b) < 12.6 or on_quay.distance(Point(b)) < 6.4 or dist(*b) < 0 or np.hypot(main_[:, 0] - b[0], main_[:, 1] - b[1]).min() < 7.5 or taken(*b, laned) or any(math.dist(b, p) < 6.6 for p in row): continue
            gone = 0; l = math.dist(a, b); s = quays.lean(b[1]); h = math.hypot(1, s)
            home(*b, math.atan2(-k / h, k * s / h), 6.5 + R2.random() * 0.4, S['high'][0] + R2.random() * (S['high'][1] - S['high'][0]), 6 + R2.random() * 0.5); row.append(b)
        gone = 3; line = quays.line(k, quays.ends[way > 0][1][k][2], pts[-1][1], 1.95, 0.5)
        for a, b in zip(line, line[1:]):
            gone += math.dist(a, b)
            if gone < 5 or not (10.5 < dist(*b) or by_avenue(b, 7)) or dist(*b) > 85: continue
            gone = 0; turn += 1; bank_trees.append((b, turn % 2 == 0))
    front = [] if wild else ring(12.1); gone = 0
    for a, b in zip(front, front[1:]):
        gone += math.dist(a, b)
        if gone < 6.7: continue
        gone = 0; x, z = b; nx, nz = slope(x, z)
        if taken(x, z, keep) or taken(x, z, laned):
            if not taken(x, z, keep) and R.random() < 0.5: tree(x - nx * 2.4, z - nz * 2.4, 0.8)
            continue
        home(x, z, math.atan2(nx, nz), 6.5 + R.random() * 0.4, S['high'][0] + R.random() * (S['high'][1] - S['high'][0]), 6 + R.random() * 0.8); row.append((x, z))
    for x, z in row: mark(x, z, 5.5, keep)
    woods, peaks = jungle(D, S, dist, [p for q in roads for p in q] + [p for q in laid for p in q], tree, lambda x, z: not taken(x, z, keep) and not taken(x, z, laned), lambda x, z, r: mark(x, z, r, keep)) if city == 'hongkong' else (None, lambda x, z: 0.0)
    for x0, z0, x1, z1 in blocks:
        U, V = x1 - x0, z1 - z0; nu = max(2, round((U - 5) / 6.9)); eu, ev = 2.7 / U, 2.7 / V
        at = lambda u, v: bend(x0 + u * U, z0 + v * V)
        e = dist(*at(0.5, 0.5))
        if not -10 < e < SEEN - 8 or peaks(*at(0.5, 0.5)) > 3: continue
        if R.random() < S['park'] and e > 32:
            P = [at(u, v) for u, v in [(.13, .13), (.5, .1), (.87, .13), (.9, .5), (.87, .87), (.5, .9), (.13, .87), (.1, .5)]]
            if not any(taken(*p, keep) for p in P):
                for i in range(1, 7): g.tri(*[(p[0], -0.06, p[1]) for p in (P[0], P[i], P[i + 1])], rgb(S['grass']))
                for _ in range((9 if e < 90 else 4) // (2 if S.get('dry') else 1)): tree(*at(0.2 + R.random() * 0.6, 0.2 + R.random() * 0.6))
                continue
        deep = min(0.36, 7 / V); nv = max(1, round((V - 5 - 2 * deep * V) / 6.9)); du, dv = (1 - 2 * eu) / nu, (1 - 2 * ev - 2 * deep) / nv; side = min(0.36, 7 / U)
        slots = [(eu + (q + 0.5) * du, v, du, deep) for q in range(nu) for v in (ev + deep / 2, 1 - ev - deep / 2)]
        if dv * V > 3.5: slots += [(u, ev + deep + (q + 0.5) * dv, side, dv) for q in range(nv) for u in (eu + side / 2, 1 - eu - side / 2)]
        if e < 80 and R.random() < (0.4 if S.get('dry') else 0.85):
            x, z = at(0.4 + R.random() * 0.2, 0.45 + R.random() * 0.1)
            if not taken(x, z, keep) and dist(x, z) > 24: tree(x, z, 0.8)
        for u, v, du, dv in slots:
            x, z = at(u, v); e = dist(x, z)
            if R.random() < 0.04 or taken(x, z, keep) or not 19 < e < SEEN - 8 or peaks(x, z) > 0.4: continue
            a, b, c, f = at(u - du / 2, v), at(u + du / 2, v), at(u, v - dv / 2), at(u, v + dv / 2)
            home(x, z, -math.atan2(b[1] - a[1], b[0] - a[0]), math.dist(a, b) * 0.97, S['high'][0] + R.random() * (S['high'][1] - S['high'][0]), math.dist(c, f) * (0.85 + R.random() * 0.12))
    if not wild:
        posts = []; spots = np.array([(q[i], q[i + 1]) for q in homes.values() for i in range(0, len(q), 7)])
        def planted(x, z, s):
            p = Point(x, z)
            if not green_.contains(p) and not any(q.contains(p) for q in tracks): tree(x, z, s); flat(x, z, 0.85, 0.115 if net.walk.distance(p) < 0.85 else 0.078 if dist(x, z) < 0 else -0.04, S['grass'])
        gone = 0
        for a, b in ((a, b) for q in laid for a, b in zip(q, q[1:])):    # the trees of the avenue
            gone += math.dist(a, b); nx, nz = slope(*b); p = (b[0] + nx * 4.75, b[1] + nz * 4.75)
            if gone < 9 or taken(*p, crossing) or np.hypot(spots[:, 0] - p[0], spots[:, 1] - p[1]).min() < 4.6: continue
            gone = 0; planted(*p, 0.62)
        for pts in (q for n, q in enumerate(roads) if n not in own.values()):      # and along the roads out of town
            gone, side = 0, 1
            for a, b in zip(pts, pts[1:]):
                l = math.dist(a, b); gone += l; e = dist(*b)
                if gone < 7 or not 13 < e < 75: continue
                p = (b[0] - (b[1] - a[1]) / l * 4.1 * side, b[1] + (b[0] - a[0]) / l * 4.1 * side); side = -side
                if np.hypot(spots[:, 0] - p[0], spots[:, 1] - p[1]).min() > 5 and not taken(*p, laned) and abs(bed(*p)) > 9: gone = 0; planted(*p, 0.6)
        for p, lamp in bank_trees:
            if lamp: posts.append(p)
            else: planted(*p, 0.85)
    g.outward(np.array([0, -1e6, 0]))
    if net: g.v += sides.v
    if woods: g.v += woods.v
    if quays: g.v += quays.m.v                  # its walls know already where they look
    if wild:
        solid = {(round(p[0]), round(p[1])): (p[0], p[1], 4.4) for q in D['traffic']['paths'] for p in q['pts']}; solid.update({(round(x), round(z)): (x, z, 4.4) for q in roads for x, z in q if tunnel.of(x, z)[0] < 1}); solid.update({(round(x), round(z)): (x, z, 6.5) for x, z in river})
        for name in glob.glob(raw + 'static*.bin'):          # the houses at the foot of the mountain
            v = np.fromfile(name, np.float32)[1:].reshape(-1, 3, 9); w = v[(v[:, :, 1].max(1) > 4.2) & (abs(v[:, :, 0]).max(1) < 150)][:, :, [0, 2]].reshape(-1, 2)
            solid.update({(round(a), round(b)): (a, b, 1.6) for a, b in w.tolist() if dist(a, b) < 0 and math.hypot(*brook.frame(a, b)) > 9})
        calm = {(round(p[0]), round(p[1])): (p[0], p[1], 7.5) for q in D['traffic']['paths'] for p in q['pts'] if p[0] < 10 and p[1] > 0 and dist(*p[:2]) < 0}      # what stays level in the south west: streets, gardens, plots
        for name in glob.glob(raw + 'static*.bin'):
            v = np.fromfile(name, np.float32)[1:].reshape(-1, 3, 9)
            if abs(v[:, :, 0]).max() > 250: continue
            w = v[(v[:, :, 1].max(1) > 0.03) & (v[:, :, 1].min(1) > -0.03)][:, :, [0, 2]].mean(1)
            for a, b in w[(w[:, 0] < 10) & (w[:, 1] > 0)].tolist(): calm.setdefault((round(a), round(b)), (a, b, 3.2))
        for q in [*D['sites'].values(), *D['plots']]: calm.update({(q['x'], q['z'], i): (q['x'] + i * math.cos(q['ry']), q['z'] - i * math.sin(q['ry']), q.get('d', 9) / 2 + 4) for i in np.arange(-q.get('w', 9) / 2 + 2, q.get('w', 9) / 2, 2)})
        calm = list(calm.values())
        for id in ('stollen', 'steg'):                       # the mountain starts behind these two plots
            q = D['sites'][id]; c_, s_ = math.cos(q['ry']), math.sin(q['ry']); solid.update({(id, i, j): (q['x'] + i * c_ + j * s_, q['z'] - i * s_ + j * c_, 1.6) for i in np.arange(-q['w'] / 2, q['w'] / 2 + 0.1, 2) for j in np.arange(-q['d'] / 2 + (2 if id == 'stollen' else 0), q['d'] / 2 + 0.1, 2)})
        for id, q in D['sites'].items():                     # no corner of a hillside comes up through a plot
            if id in ('stollen', 'steg') or q.get('mount'): continue
            c_, s_ = math.cos(q['ry']), math.sin(q['ry']); solid.update({(id, i, j): (q['x'] + i * c_ + j * s_, q['z'] - i * s_ + j * c_, 3.6) for i in np.arange(-q['w'] / 2, q['w'] / 2 + 0.1, 2) for j in np.arange(-q['d'] / 2, q['d'] / 2 + 0.1, 2)})
        solid.update({(i, -j): (*(brook.f['x'] + i * brook.c + j * brook.s, brook.f['z'] - i * brook.s + j * brook.c), 0.4) for i in range(-7, 8) for j in range(1, 14)})
        firs, buried = alps(city, D, S, R, g, dist, river, roads, lambda x, z: taken(x, z, busy), built, chalet, rim, brook, list(solid.values()), calm, stand, tunnel)
        white = Mesh(); white.v = [p for m in brook.white for p in m.v]
        for k, look in enumerate(brook.f['flow']):           # the small falls of the stream belong to the big one: they flow in the same way
            look['move'] = [q for q in look['move'] if not q.get('brook')]; white.save(raw + f"falls_{k}_move{len(look['move'])}.bin"); look['move'].append({'mode': 'water', 'n': 1, 'sec': 1, 'off': 0, 'pts': [[0, 0, 0], [0, 0, 0]], 'brook': True})
        for name in glob.glob(raw + 'around_tree_*') + glob.glob(raw + 'around_fir*'): os.remove(name)
        for k, t in {**cliffs.forest(), 'snow': cliffs.spruce(4, 6.4, 1.5, 3, 4, True)}.items(): t.save(raw + f'around_tree_{k}.bin')
        D['trees'] += [{'name': f'around_tree_{k}', 'at': a, **({'when': w} if w else {})} for (k, w), a in brook.kinds.items() if a]; D['wild'] = brook.pasture
        cow().save(raw + 'around_cow.bin'); D['trees'].append({'name': 'around_cow', 'at': firs[2]})
        wild_, first_, opened_, a, b, c = firs[4]; wild_.save(raw + 'slope_wild.bin'); first_.save(raw + 'slope_first.bin'); opened_.save(raw + 'slope_open.bin'); D['slope'] = next(k for k, q in D['sites'].items() if q.get('mount'))      # one of the two is shown, see refresh() in scripts/main.gd
        D['trees'] += [{'name': 'around_low0', 'at': c, 'when': 'wild'}]
        for i, m in enumerate((tuft(), blossoms(('#ffffff', '#ffd84d', '#ffffff')), blossoms(('#f58fb8', '#a88ff0', '#ffd84d')))): m.save(raw + f'around_low{i}.bin'); D['trees'].append({'name': f'around_low{i}', 'at': firs[3][i]})
        for q in D['trees']:                                 # nothing grows in the stream
            if q['name'].startswith('around_'): q['at'] = [p for i in range(0, len(q['at']), 16) if brook.near(q['at'][i + 12], q['at'][i + 14])[0] > (3.0 if 'tree' in q['name'] else 2.5) for p in q['at'][i:i + 16]]
        for i, c in enumerate(('#e5393f', '#ffb52e', '#2f7de0')): glider(c).save(raw + f'glider{i}.bin')
        def centre(cz, x):                       # the middle of the street that crosses the line there
            P = [p[:2] for q in D['traffic']['paths'] if 'a' in q and any(abs(p[0] - D['transit'][0]['line']['x']) < 2 and abs(p[1] - cz) < 5 for p in q['pts']) for p in q['pts'] if abs(p[1] - cz) < 14 and abs(p[0] - D['transit'][0]['line']['x']) < 8]
            P = np.array(P); f = np.polyfit(P[:, 0] - x, P[:, 1], 2) if len(P) > 6 else [P[:, 1].mean()]; return float(f[-1])
        edge.append(railway(D, raw, centre)); edge.append(np.array(tunnel.front(), np.float32).reshape(-1, 3, 9)); edge.append(np.array(brook.rock.v, np.float32).reshape(-1, 3, 9)); D['extras']['river']['caves'] = [CAVES[0][0], CAVES[1][0]]; D['extras']['river']['ends'] = [CAVES[0][0] - 12, CAVES[1][0] + 12]; D['valley'] = True
        v = np.concatenate(edge).reshape(-1); np.concatenate([[len(v) // 9], v]).astype(np.float32).tofile(raw + 'edge.bin')
        if not any(q['name'] == 'edge' for q in D['statics']): D['statics'].append({'name': 'edge', 'cast': True})
        print(city, 'houses of its own along the edge', len(edge), 'triangles', len(v) // 27)
    if net:
        room = [Point(x, z).buffer(r - 1) for x, z, r in D.pop('rope_room', [])]      # the cable car, its stations and the ropes near the ground
        no_house = shapely.union_all([near_tar, *room]) if room else near_tar
        for name, q in homes.items():           # houses keep off the carriageways: a step back, or they are left out
            left = []
            for i in range(0, len(q), 7):
                x, z, ry, w, depth = q[i:i + 5]; c_, s_ = math.cos(ry), math.sin(ry)
                for _ in range(3):
                    hit = Polygon([(x + a * w * c_ + b * depth * s_, z - a * w * s_ + b * depth * c_) for a, b in ((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))]).intersection(no_house)
                    if hit.is_empty: left += [round(x, 2), round(z, 2), *q[i + 2:i + 7]]; break
                    e = hit.centroid; l = math.dist((x, z), (e.x, e.y)) or 1; x += (x - e.x) / l * 0.8; z += (z - e.y) / l * 0.8
            homes[name] = left
        lawns = infill(city, D, S, net, L, w_, [*tracks, *room], homes, home, dist, busy, trees); g.v += lawns.outward(np.array([0, -1e6, 0])).v
        for name, q in homes.items(): homes[name] = [v for i in range(0, len(q), 7) if peaks(q[i], q[i + 1]) < 0.4 * q[i + 5] for v in q[i:i + 7]]      # none that the mountain has swallowed
        for t in rail: up, gate = level_crossing(g_ := Mesh(), avenue, t, dist); g.v += g_up(g_).v + up; rails = gate; barriers(raw)
        for t in trees: t[:] = [v for i in range(0, len(t), 16) if not green_.contains(Point(t[i + 12], t[i + 14])) for v in t[i:i + 16]]
    for v in range(3): house(city, S, v, True).save(raw + f'around_house{v}.bin'); house(city, S, v, False).save(raw + f'around_far{v}.bin')
    D['around'] = {'roofs': S['roofs'] + S.get('near', []), 'houses': homes, **({'rails': rails} if net and rail else {})}
    ski = slope_frame(next(q for q in D['sites'].values() if q.get('mount'))) if wild else None
    # ---- trees and lamps: those of the centre, and new ones out here
    for t, more in zip(D['trees'], trees): a = t['at']; t['at'] = [v for i in range(0, len(a), 16) if dist(a[i + 12], a[i + 14]) < -2.2 and not (wild and abs(a[i + 12] - D['transit'][0]['line']['x']) < 5) and not (wild and (lambda q: -30 < q[0] < 21 and -6 < q[1] < 84)(ski(a[i + 12], a[i + 14]))) and not near_built(a[i + 12], a[i + 14]) and not (wild and buried(a[i + 12], a[i + 14])) for v in a[i:i + 16]] + more
    D['halos'] = [h for h in D['halos'] if dist(h[0], h[2]) < 0]
    lamp = street_lamp(city)
    def post(x, z): g.v.extend((q[0] + x, q[1], q[2] + z, *q[3:]) for q in lamp)
    for x, z in D.pop('tram_lamps', []): D['halos'].append([round(x, 3), 2.8, round(z, 3), 1, 0.462, 0.112, 3.0]); post(x, z)
    for x, z in posts if quays else []: k = 1 - dist(x, z) / 110; D['halos'].append([round(v, 3) for v in (x, 2.8, z, k, 0.462 * k, 0.112 * k, 3.0)]); post(x, z)
    for pts, o in [(q, -3.2 * out_) for q in (laid if net else [avenue])] + [([p for p in q if n not in own.values() or dist(*p) < 10.5], 2.6) for n, q in enumerate(roads)]:
        gone = 0
        for a, b in zip(pts, pts[1:]):
            gone += math.dist(a, b); e = dist(*b)
            if gone < 15 or e < 2 or e > 100 or wild and tunnel.of(*b)[0] > -5: continue
            l = math.dist(a, b)
            if net and posts_.contains(Point(b[0] - (b[1] - a[1]) / l * o, b[1] + (b[0] - a[0]) / l * o)): continue      # not where streets meet
            gone = 0; k = 1 - e / 110; D['halos'].append([round(v, 3) for v in (b[0] - (b[1] - a[1]) / l * o, 2.8, b[1] + (b[0] - a[0]) / l * o, k, 0.462 * k, 0.112 * k, 3.0)])
            x, _, z = D['halos'][-1][:3]; post(x, z)      # no light without the post that carries it
    if wild: D['halos'] += tunnel.lights()
    hills = Hills(city) if os.path.exists(raw + 'town.json') else None
    if hills: g.v = hills.split(np.array(g.v, np.float32))
    g.v = clear_of_garage(D, town_json.get('hole'), np.array(g.v, np.float32).reshape(-1, 3, 9))
    if wild:                                    # nor does any grass lie in the caves of the river
        for where, wide, high, foot, *_, q0, q1 in brook.holes:
            q0, q1 = q0 + 6, 15; q = np.array(g.v, np.float32).reshape(-1, 3, 9); c = where.__defaults__[0]; near_ = np.hypot(q[:, :, 0] - c[0], q[:, :, 2] - c[1]).min(1) < 30; g.v = q[~near_].reshape(-1, 9).tolist()
            for t in q[near_].tolist(): g.v += [p for r_ in cliffs.bite(tuple(map(tuple, t)), where, wide + 0.6, q0, q1, lambda x, y, z: q0 < where(x, z)[0] < q1 and abs(where(x, z)[1]) < wide + 0.6 and y < foot + high, lambda t_: min(p[1] for p in t_) < foot + high) for p in r_]
    g.save(raw + 'around_ground.bin')
    if wild:                                    # how high the land and the roofs are, in squares of 6 metres: the camera stays above them (_place_camera in scripts/main.gd)
        S_, N_ = 6, 67; land_, tops_ = np.zeros((N_, N_)), np.zeros((N_, N_))
        def highest(v, to):
            for a in range(6):
                for b in range(6 - a):
                    p = v[:, 0] * (a / 5) + v[:, 1] * (b / 5) + v[:, 2] * ((5 - a - b) / 5); i, j = np.floor((p[:, 0] + 201) / S_).astype(int), np.floor((p[:, 2] + 201) / S_).astype(int); k = (i >= 0) & (j >= 0) & (i < N_) & (j < N_); np.maximum.at(to, (j[k], i[k]), p[k, 1])
        read = lambda name: np.fromfile(raw + name + '.bin', np.float32)[1:].reshape(-1, 3, 9)[:, :, :3]
        highest(read('around_ground'), land_); highest(read('slope_open'), land_)
        for q in D['statics']:
            v = read(q['name']); highest(v[abs(v[:, :, 0]).max(1) < 250], tops_)
        land_ = np.max([np.roll(land_, (a, b), (0, 1)) for a in (-1, 0, 1) for b in (-1, 0, 1)], 0)
        D['relief'] = {'at': -201, 'S': S_, 'n': N_, 'land': np.ceil(land_).astype(int).ravel().tolist(), 'tops': np.ceil(np.maximum(tops_, land_)).astype(int).ravel().tolist()}
    seen = set(); D['halos'] = [h for h in D['halos'] if not (tuple(h) in seen or seen.add(tuple(h)))]   # a glow twice is twice as bright
    for p, more in later: p['pts'] = more; p['street'] = round(sum(math.dist(a[:2], b[:2]) for a, b in zip(more, more[1:])), 3)
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'houses', {k: len(v) // 7 for k, v in homes.items()}, 'trees', [len(t['at']) // 16 for t in D['trees']], 'halos', len(D['halos']), 'ground', len(g.v) // 3)

AGAIN = sys.argv[1:2] == ['again']
for c in sys.argv[1 + AGAIN:] or STYLE: build(c)
