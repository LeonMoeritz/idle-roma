#!/usr/bin/env python3
"""What the surfaces are made of: cobbles, slabs, rock, plaster, wood, sand, asphalt, snow. Writes textures/detail.png, one square tile below the other,
which the shader lays over the plain colours of the models (made_of() and detail() in shaders/lowpoly.gdshaderinc): colour times twice the value, so 0.5 changes nothing.
The world is low poly, and so are these: flat faces with straight edges, each in one shade, a light and a dark side where something stands out. No grain, no clouds, no
curves: that looked like photographs stuck on a model. Nothing may look like a shadow either: soft joints, small differences.
Crowns of trees and bushes have no tile: leaves drawn on them looked ugly (the user), their own faces are enough.
Every tile goes on without a seam on all sides and is on average exactly 0.5: from afar the card only sees its mean (mipmaps), and the city keeps its colours.
Alpha = 1 - 0.9 * joints, in which grass can grow (fringe()): never 0, or the import throws the colours away.
python3 tools/detail.py [picture to look at them]"""
import sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from PIL import Image, ImageDraw

N, FINE = 512, 3                                   # drawn three times as large, then made smaller: clean edges
M = N * FINE
# the order is the number of the tile; metres along one side: WIDE in shaders/lowpoly.gdshaderinc has both as well
TILES = [('cobbles', 4.8), ('setts', 4.8), ('slabs', 4.8), ('rock', 11.0), ('plaster', 6.0), ('wood', 2.4), ('sand', 5.0), ('asphalt', 4.8), ('snow', 7.0)]
R = np.random.default_rng(7)
Y, X = np.mgrid[0:M, 0:M] / M                      # 0..1 across the tile
SUN = np.array([-0.55, -0.83])                     # the light comes from the upper left, as in the city

class Tile:
    """Flat polygons laid over each other. Places in parts of the tile; what sticks out on one side comes in again on the other"""
    def __init__(self, base): self.im = [Image.new('F', (M, M), b) for b in np.broadcast_to(base, 3)]; self.gap = Image.new('F', (M, M), 0.0)
    def poly(self, P, shade, warm=0.0, gap=0.0):
        P = np.asarray(P, float); lo, hi = np.floor(P.min(0)).astype(int), np.floor(P.max(0)).astype(int)
        for i in range(lo[0], hi[0] + 1):
            for j in range(lo[1], hi[1] + 1):
                q = [tuple(v) for v in (P - (i, j)) * M]
                for im, k in zip(self.im, (1 + warm, 1 + 0.15 * warm, 1 - warm)): ImageDraw.Draw(im).polygon(q, fill=float(shade * k))
                ImageDraw.Draw(self.gap).polygon(q, fill=float(gap))
    def done(self): return np.stack([np.asarray(q) for q in self.im], -1), np.asarray(self.gap)

def bevelled(t, P, shade, warm, wide, much, split=0.03):
    """A stone: its outline, a sloping rim that is light on one side and dark on the other, and a flat top broken once"""
    P = np.asarray(P, float); mid = P.mean(0); n = len(P); size = np.linalg.norm(P - mid, axis=1).mean(); top = mid + (P - mid) * (1 - wide / size)
    for i in range(n):
        a, b = P[i], P[(i + 1) % n]; e = b - a; out = np.array([e[1], -e[0]]) / max(1e-9, np.hypot(*e)); out = out if out @ ((a + b) / 2 - mid) > 0 else -out
        t.poly([a, b, top[(i + 1) % n], top[i]], shade * (1 + much * (out @ SUN)), warm)
    k = R.integers(n); h = n // 2; one = [top[(k + i) % n] for i in range(h + 1)]; two = [top[(k + h + i) % n] for i in range(n - h + 1)]; s = R.uniform(-split, split)
    t.poly(one, shade * (1 + s), warm); t.poly(two, shade * (1 - s), warm)

def facets(n, sx=1.0, sy=1.0):
    """The tile broken into n flat faces: which one a spot belongs to, and how far it is to the next (parts of the tile)"""
    p = R.random((n, 2)); all_ = np.concatenate([(p + (i, j)) * (sx, sy) for i in (-1, 0, 1) for j in (-1, 0, 1)]); q = np.stack([X * sx, Y * sy], -1).reshape(-1, 2); d, k = cKDTree(all_).query(q, 2)
    a, b = all_[k[:, 0]], all_[k[:, 1]]; e = b - a; e /= np.maximum(1e-9, np.linalg.norm(e, axis=1))[:, None]; edge = np.einsum('ij,ij->i', (a + b) / 2 - q, e); turn = e @ SUN
    return (k[:, 0] % n).reshape(M, M), edge.reshape(M, M), turn.reshape(M, M)
def shades(n, much, warm=0.0): s = R.uniform(-1, 1, (n, 1)); w = R.uniform(-1, 1, (n, 1)); return 1 + much * s + warm * w * np.array([1, 0.15, -1])
def stone(x, y, r, n, flat=0.8):
    a = np.sort(R.uniform(0, 1, n) * 0.6 + np.arange(n)) / n * 2 * np.pi; k = R.uniform(0.8, 1.15, n); return np.c_[x + np.cos(a) * r * k, y + np.sin(a) * r * k * flat]

def paving(rows, cols, gap, vary, jitter, rim, much, joint, corner, hue=0.02):
    """Stones in straight rows, each row shifted; no two of the same width or shade, their corners cut off"""
    t = Tile(joint * np.array([1.03, 1.0, 0.97])); t.gap = Image.new('F', (M, M), 1.0); high = 1 / rows
    for r in range(rows):
        c = int(R.choice(cols)); at = np.sort((np.arange(c) + 0.5 * (r % 2) + R.uniform(-jitter, jitter, c)) / c); at = np.append(at, at[0] + 1)
        for i in range(c):
            w = gap / 2 * R.uniform(0.7, 1.4, 4); x0, x1, y0, y1 = at[i] + w[0], at[i + 1] - w[1], r * high + w[2], (r + 1) * high - w[3]; u = R.uniform(0.35, 1.0, 8) * corner * high; j = R.uniform(-1, 1, 8) * 0.03 * high
            P = [(x0 + u[0], y0 + j[0]), (x1 - u[1], y0 + j[1]), (x1 + j[2], y0 + u[2]), (x1 + j[3], y1 - u[3]), (x1 - u[4], y1 + j[4]), (x0 + u[5], y1 + j[5]), (x0 + j[6], y1 - u[6]), (x0 + j[7], y0 + u[7])]
            bevelled(t, P, 1 + vary * R.uniform(-1, 1), hue * R.uniform(-1, 1), rim, much)
    return t.done()
def cobbles(): return paving(14, (10, 11), 0.011, 0.13, 0.10, 0.0085, 0.15, 0.68, 0.30)
def setts(): return paving(11, (8, 9), 0.008, 0.055, 0.10, 0.0065, 0.08, 0.84, 0.16)
def slabs(): return paving(7, (5, 6), 0.005, 0.04, 0.16, 0.005, 0.055, 0.88, 0.05, 0.012)
def rock():
    # plates that broke off in layers, each with a few smaller faces; their edges are light above and dark below
    k, e, turn = facets(34, 1.0, 1.9); k2, e2, turn2 = facets(170, 1.0, 1.5); v = shades(34, 0.12, 0.02)[k] * shades(170, 0.085, 0.012)[k2]
    v *= (1 + 0.26 * turn * (e < 0.0065))[..., None]; v *= (1 + 0.10 * turn2 * (e2 < 0.003))[..., None]
    moss = np.isin(k2, R.choice(170, 12, False))[..., None]; return v * np.where(moss, (0.96, 1.03, 0.88), 1), (e < 0.003) * 1.0
def plaster():
    # hardly more than a breath: large faces, and here and there a piece that came off
    k, _, _ = facets(70, 1.0, 1.0); t = Tile(0.0)
    for _ in range(7): x, y = R.random(2); bevelled(t, stone(x, y, R.uniform(0.02, 0.05), R.integers(5, 8), R.uniform(0.5, 1)), 0.95, 0.02, 0.0035, -0.04, 0.01)
    c, _ = t.done(); v = shades(70, 0.035, 0.010)[k]; return np.where(c > 0, c, v), np.zeros((M, M))
def wood():
    k, e, turn = facets(150, 1.0, 0.11); v = shades(150, 0.13, 0.02)[k] * (1 + 0.12 * turn * (e < 0.004))[..., None]; t = Tile(0.0)
    for _ in range(5): x, y = R.random(2); bevelled(t, stone(x, y, 0.028, 6, 1.6), 0.80, 0.02, 0.012, -0.12)
    c, _ = t.done(); return np.where(c > 0, c, v), np.zeros((M, M))
def strewn(n, tones, count, r, much):
    """Ground of flat faces with small stones on it"""
    k, _, _ = facets(n); t = Tile(0.0)
    for _ in range(count): x, y = R.random(2); q = R.uniform(*r); bevelled(t, stone(x, y, q, R.integers(5, 7)), 1 + much * R.uniform(-1, 1), 0.02 * R.uniform(-1, 1), q * 0.45, 0.16)
    c, _ = t.done(); return np.where(c > 0, c, tones[k]), np.zeros((M, M))
def sand(): return strewn(95, shades(95, 0.045, 0.012), 70, (0.005, 0.013), 0.08)
def asphalt(): return strewn(120, shades(120, 0.04, 0.006), 46, (0.004, 0.009), 0.09)
def snow(): k, _, _ = facets(80, 1.0, 1.4); return shades(80, 0.03, 0.010)[k], np.zeros((M, M))

out = []
for name, _ in TILES:
    c, gap = globals()[name](); c = c.reshape(N, FINE, N, FINE, 3).mean((1, 3)); gap = gap.reshape(N, FINE, N, FINE).mean((1, 3))
    c = c / np.stack([gaussian_filter(c[..., i], 60, mode='wrap') for i in range(3)], -1); c = c / c.mean((0, 1))      # no corner of the tile is darker than the others, or one would see it repeat
    out.append(np.dstack([np.clip(c * 0.5, 0, 1), 1 - 0.9 * np.clip(gap, 0, 1)])); print('%-8s spread %.3f, darkest %.2f, brightest %.2f' % (name, c.std(), c.min(), c.max()))
was = np.asarray(Image.open('textures/detail.png').convert('RGBA'))[len(TILES) * N:]      # the words of the signs, tools/signs.py
Image.fromarray(np.concatenate([(np.concatenate(out) * 255 + 0.5).astype(np.uint8), was])).save('textures/detail.png')
if len(sys.argv) > 1:
    base = dict(cobbles='#918b82', setts='#d6cfbd', slabs='#c8bda9', rock='#9b9c99', plaster='#e6d3a8', wood='#8a5a38', sand='#e2bf84', asphalt='#7b7d84', snow='#eef5fc'); pic = Image.new('RGB', (5 * 400 + 40, 2 * 400 + 10))
    for i, (name, size) in enumerate(TILES):
        c = np.array([int(base[name][j:j + 2], 16) / 255 for j in (1, 3, 5)]); q = np.clip(np.tile(out[i][..., :3], (2, 2, 1)) * 2 * c, 0, 1); q = Image.fromarray((q * 255).astype(np.uint8)); w = min(1023, int(5.5 / size * N)); pic.paste(q.crop((0, 0, w, w)).resize((400, 400), Image.LANCZOS), (i % 5 * 410, i // 5 * 410))
    pic.save(sys.argv[1])
