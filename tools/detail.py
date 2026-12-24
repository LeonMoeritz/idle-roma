#!/usr/bin/env python3
"""What the surfaces are made of: cobbles, slabs, rock, plaster, wood, leaves, sand, asphalt, snow. Writes textures/detail.png, one square tile below the other,
which the shader lays over the plain colours of the models (stuff() in shaders/lowpoly.gdshaderinc): colour times twice the value, so 0.5 changes nothing.
Every tile goes on without a seam on all sides and is on average exactly 0.5: from afar the card only sees its mean (mipmaps), and the city keeps its colours.
Alpha = 1 - 0.9 * joints, in which grass can grow (fringe()): never 0, or the import throws the colours away. Nothing here may look like a shadow or a hard line of its own: soft joints, small differences.
python3 tools/detail.py [picture to look at them, four times each]"""
import sys
import numpy as np
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter
from PIL import Image

N = 512
# the order is the number of the tile; metres along one side: DETAIL in shaders/lowpoly.gdshaderinc has both as well
TILES = [('cobbles', 4.8), ('setts', 4.8), ('slabs', 4.8), ('rock', 11.0), ('plaster', 6.0), ('wood', 2.4), ('leaves', 3.2), ('sand', 5.0), ('asphalt', 5.0), ('snow', 7.0)]
R = np.random.default_rng(7)
Y, X = np.mgrid[0:N, 0:N] / N                      # 0..1 across the tile

def blur(a, m): return gaussian_filter(a, m, mode='wrap')
def noise(small, large, sx=1.0, sy=1.0):
    """Clouds without a seam. small, large: size of the finest and the coarsest blobs, as a part of the tile; sx, sy stretch them"""
    f = np.fft.fft2(R.standard_normal((N, N))); k = np.hypot(np.fft.fftfreq(N, 1 / N)[None] * sx, np.fft.fftfreq(N, 1 / N)[:, None] * sy)
    w = np.where(k > 0, 1 / np.maximum(k, 1) ** 1.2, 0) * np.exp(-(k * small) ** 2) * (1 - np.exp(-(k * large) ** 2)); a = np.fft.ifft2(f * w).real
    return a / a.std()
def lit(h, much):
    """Light from the upper left on a surface of this height (in pixels)"""
    gy, gx = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) / 2, (np.roll(h, -1, 1) - np.roll(h, 1, 1)) / 2; return much * (0.6 * gx + 0.8 * gy)
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def cells(n, warp=0.0, sx=1.0, sy=1.0, p=None):
    """Which of n random spots is nearest, and how far it is to the border with the next one (parts of the tile)"""
    p = R.random((n, 2)) if p is None else p; w = [noise(0.02, 0.2) * warp for _ in 'xy']; q = np.stack([(X + w[0]) % 1 * sx, (Y + w[1]) % 1 * sy], -1)
    all_ = np.concatenate([(p + (i, j)) * (sx, sy) for i in (-1, 0, 1) for j in (-1, 0, 1)]); d, k = cKDTree(all_).query(q.reshape(-1, 2), 2)
    a, b = all_[k[:, 0]], all_[k[:, 1]]; edge = np.abs(np.einsum('ij,ij->i', (a + b) / 2 - q.reshape(-1, 2), (b - a) / np.maximum(1e-9, np.linalg.norm(b - a, axis=1))[:, None]))
    return (k[:, 0] % n).reshape(N, N), edge.reshape(N, N)
def warm(v, w): return np.stack([v * (1 + w), v * (1 + 0.15 * w), v * (1 - w)], -1)      # w > 0: a little more yellow and red

def stones(rows, cols, gap, vary, jitter, dome, joint, round_=0.35, crooked=0.006, hue=0.02):
    """Stones in straight rows, each row shifted; no two of the same width or shade. gap, jitter: parts of the tile. joint: how bright the gap is"""
    wx, wy = noise(0.012, 0.06) * crooked * 0.35, noise(0.012, 0.06) * crooked * 0.35; x, y = (X + wx) % 1, (Y + wy) % 1
    row = np.floor(y * rows).astype(int) % rows; inside = np.full((N, N), 9.0); shade = np.zeros((N, N)); hue_ = np.zeros((N, N)); u_, v_ = np.zeros((N, N)), np.zeros((N, N))
    for r in range(rows):
        m = row == r; c = cols if np.isscalar(cols) else R.choice(cols); at = (np.arange(c) + 0.5 * (r % 2) + R.uniform(-jitter, jitter, c)) / c; at = np.sort(at % 1)
        a = np.concatenate([[at[-1] - 1], at, [at[0] + 1]]); k = np.searchsorted(a, x[m], side='right') - 1; lo, hi = a[k], a[np.minimum(k + 1, len(a) - 1)]; w = hi - lo
        s = R.uniform(-1, 1, c); q = R.uniform(-1, 1, c); shade[m] = s[(k - 1) % c]; hue_[m] = q[(k - 1) % c]
        dx = np.minimum(x[m] - lo, hi - x[m]); f = y[m] * rows - r; dy = np.minimum(f, 1 - f) / rows; soft = round_ / rows                    # rounded corners
        ax, ay = np.maximum(soft - dx, 0), np.maximum(soft - dy, 0); inside[m] = np.minimum(np.minimum(dx, dy), soft - np.hypot(ax, ay)); u_[m], v_[m] = (x[m] - lo) / w, f
    full = smooth(gap * 0.45, gap * 1.25, inside); high = smooth(0, 0.028, inside)
    v = (1 + vary * shade) * (1 + dome * blur(lit(high * 12, 1.0), 1.0) + 0.016 * noise(0.004, 0.03)); g = joint * (1 + 0.05 * noise(0.004, 0.05)); w = hue * hue_ * full + 0.03 * (1 - full)
    return warm(v * full + g * (1 - full), w), 1 - full

def cobbles(): return stones(14, (10, 11), 0.0062, 0.15, 0.10, 0.11, 0.66)
def setts(): return stones(11, (8, 9), 0.0050, 0.07, 0.10, 0.06, 0.80, round_=0.22)
def slabs(): return stones(7, (5, 6), 0.0030, 0.05, 0.16, 0.035, 0.86, round_=0.08, crooked=0.003, hue=0.015)
def rock():
    # flat broken faces like those of the models, only smaller: big plates in layers, each split into smaller ones, cracks and light edges between them, a little lichen
    k, e = cells(40, 0.0025, 1.0, 1.9); s = R.uniform(-1, 1, 40); d = R.uniform(-1, 1, (40, 2)); k2, e2 = cells(230, 0.002, 1.0, 1.6); s2 = R.uniform(-1, 1, 230); d2 = R.uniform(-1, 1, (230, 2))
    wave = np.sin(2 * np.pi * (4 * Y + X + 0.05 * noise(0.1, 0.5))); v = 1 + 0.10 * s[k] + 0.075 * s2[k2] + 0.03 * wave + 0.02 * noise(0.003, 0.02) + 0.02 * noise(0.02, 0.12)
    crack = 1 - smooth(0.0005, 0.0042, e); fine = (1 - smooth(0.0, 0.003, e2)) * (0.35 + 0.65 * smooth(-0.4, 0.8, noise(0.05, 0.3))); rim = np.roll(np.maximum(crack, 0.7 * fine), (2, 1), (0, 1))
    v = v * (1 - 0.30 * crack) * (1 - 0.17 * fine) * (1 + 0.13 * rim * (1 - np.maximum(crack, fine)))
    c = warm(v, 0.022 * s[k] + 0.012 * s2[k2]); l = 0.6 * smooth(1.35, 1.75, noise(0.006, 0.05) * 0.5 + noise(0.05, 0.3))[..., None]
    return c * (1 - l) + l * c * np.array([1.0, 1.07, 0.80]), crack
def plaster():
    # clouds of old paint, strokes of the trowel, streaks below the rain, a few fine cracks
    v = 1 + 0.028 * noise(0.03, 0.25) + 0.022 * noise(0.006, 0.05, 1.0, 2.4) + 0.016 * noise(0.002, 0.01) + 0.018 * noise(0.012, 0.3, 0.12, 1.0)
    k, e = cells(26, 0.03); crack = (1 - smooth(0, 0.0028, e)) * smooth(0.7, 1.5, noise(0.05, 0.25)); worn = smooth(1.25, 1.6, noise(0.012, 0.09) * 0.5 + noise(0.05, 0.3))
    v = v * (1 - 0.13 * crack) * (1 - 0.075 * worn) * (1 + 0.05 * np.roll(worn, 3, 0) * (1 - worn)); return warm(v, 0.012 * noise(0.04, 0.3) + 0.02 * worn), crack * 0
def wood():
    wave = X + 0.012 * noise(0.08, 0.6, 0.3, 1.0); v = 1 + 0.10 * noise(0.006, 0.05, 0.06, 0.9) + 0.06 * noise(0.002, 0.012, 0.05, 0.9); line = np.sin(2 * np.pi * (21 * wave + 0.6 * noise(0.05, 0.5, 1, 0.3)))
    v *= 1 + 0.08 * line
    for _ in range(9):
        a = R.random(2); dx, dy = (X - a[0] + .5) % 1 - .5, (Y - a[1] + .5) % 1 - .5; r = np.hypot(dx * 1.7, dy) / R.uniform(0.012, 0.022); v *= 1 - 0.22 * np.exp(-r ** 2) + 0.06 * np.exp(-(r - 2) ** 2)
    return warm(v, 0.02 * noise(0.03, 0.2, 1, 0.2)), v * 0
def scatter(v, n, size, long_, much, turn=None, vein=0.0, shade=0.0):
    """Lays n small ovals over each other, each a little lighter or darker"""
    hue = np.zeros((N, N))
    for _ in range(n):
        a, b = R.random(2) * N; r = size * N * R.uniform(0.7, 1.3); t = R.uniform(0, np.pi * 2) if turn is None else turn + R.normal(0, 0.5); m = int(r * long_ + 3); i, j = np.mgrid[-m:m + 1, -m:m + 1]; ii, jj = (i + int(a)) % N, (j + int(b)) % N
        i, j = i - a % 1, j - b % 1; u, w = (i * np.cos(t) + j * np.sin(t)) / (r * long_), (j * np.cos(t) - i * np.sin(t)) / r; d = np.hypot(u, w / np.maximum(0.25, 1 - 0.35 * np.abs(u))); f = smooth(1.0, 1 - 1.6 / r, d); s = R.uniform(-1, 1)
        if shade: q = np.roll(f, (2, 2), (0, 1)); v[ii, jj] *= 1 - shade * q * (1 - f)
        v[ii, jj] = v[ii, jj] * (1 - f) + f * (1 + much * s + 0.5 * much * u) * (1 - vein * np.exp(-(w * r) ** 2)); hue[ii, jj] = hue[ii, jj] * (1 - f) + f * R.uniform(-1, 1)
    return v, hue
def leaves():
    v, h = scatter(np.full((N, N), 0.82), 1500, 0.022, 1.7, 0.17, None, 0.10, 0.22); return warm(v, 0.05 * h), v * 0
def sand():
    v = 1 + 0.03 * noise(0.03, 0.3) + 0.028 * noise(0.002, 0.008) + 0.03 * np.sin(2 * np.pi * (17 * Y + 3 * X + 0.55 * noise(0.06, 0.4))) * smooth(-0.5, 1.2, noise(0.08, 0.4))
    v, h = scatter(v, 150, 0.0065, 1.25, 0.12, None, 0, 0.3); return warm(v, 0.03 * h + 0.012 * noise(0.04, 0.3)), v * 0
def asphalt():
    v = 1 + 0.045 * noise(0.0016, 0.006) + 0.03 * noise(0.004, 0.02) + 0.022 * noise(0.05, 0.3); k, e = cells(12, 0.035); crack = (1 - smooth(0, 0.0032, e)) * smooth(0.5, 1.3, noise(0.05, 0.3))
    v, h = scatter(v, 420, 0.0036, 1.2, 0.13); return warm(v * (1 - 0.13 * crack), 0.012 * h), crack * 0
def snow():
    v = 1 + 0.035 * lit(noise(0.05, 0.3) * 9, 1.0) + 0.016 * noise(0.006, 0.04) + 0.02 * np.sin(2 * np.pi * (6 * Y + 2 * X + 0.8 * noise(0.1, 0.5))); v += 0.10 * (R.random((N, N)) > 0.9985); return warm(blur(v, 0.6), -0.012 * noise(0.05, 0.3)), v * 0

out = []
for name, _ in TILES:
    c, gap = globals()[name](); lo = np.stack([blur(c[..., i], 60) for i in range(3)], -1); c = c / lo      # no corner of the tile is darker than the others, or one would see it repeat
    c = c / c.mean((0, 1)); out.append(np.dstack([np.clip(c * 0.5, 0, 1), 1 - 0.9 * np.clip(gap, 0, 1)])); print('%-8s spread %.3f, darkest %.2f, brightest %.2f' % (name, (c / 1).std(), c.min(), c.max()))
Image.fromarray((np.concatenate(out) * 255 + 0.5).astype(np.uint8)).save('textures/detail.png')
if len(sys.argv) > 1:
    base = dict(cobbles='#918b82', setts='#d6cfbd', slabs='#c8bda9', rock='#9b9c99', plaster='#e6d3a8', wood='#8a5a38', leaves='#5f9f45', sand='#e2bf84', asphalt='#7b7d84', snow='#eef5fc')
    pic = Image.new('RGB', (5 * 400 + 40, 2 * 400 + 10))
    for i, (name, size) in enumerate(TILES):
        c = np.array([int(base[name][j:j + 2], 16) / 255 for j in (1, 3, 5)]); q = np.clip(np.tile(out[i][..., :3], (2, 2, 1)) * 2 * c, 0, 1); q = Image.fromarray((q * 255).astype(np.uint8)); w = min(1023, int(5.5 / size * N)); pic.paste(q.crop((0, 0, w, w)).resize((400, 400), Image.LANCZOS), (i % 5 * 410, i // 5 * 410))
    pic.save(sys.argv[1])
