"""The Earth of the world menu: real coasts, mountains, climates and depths of the sea as a low-poly model.
   python3 tools/globe.py <folder with bmng.jpg, etopo1.jpg and the naturalearth cities c.shp/c.dbf>      writes models/globe/*.bin for tools/globe.gd (see there)
Where the pictures come from: NASA Blue Marble and NOAA ETOPO1, both free of rights, as in the package basemap-data 1.3.2 (bmng.jpg, etopo1.jpg);
Natural Earth, free of rights too, as in geopandas 0.14.4 (datasets/naturalearth_cities). They are not in this repo: the model is.
Only places and colours are written, every corner once: light, facets, waves and night are the work of shaders/globe.gdshader."""
import math, os, struct, sys
import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

Image.MAX_IMAGE_PIXELS = None
SRC, OUT = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'tools/raw/globe'
R = 10.0; LAND, SEA, CLOUD = 50, 32, 58      # how often the edge of the icosahedron is cut
W, H = 2160, 1080
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)

def picture(name): return np.asarray(Image.open(f'{SRC}/{name}').convert('RGB').resize((W, H), Image.LANCZOS), float)
def soft(a, s): return ndimage.gaussian_filter(a, [s, s] + [0] * (a.ndim - 2), mode=['nearest', 'wrap'] + ['nearest'] * (a.ndim - 2))
def at(a, p):
    """The value of a map above the points p of the unit ball"""
    lat = np.degrees(np.arcsin(np.clip(p[:, 1], -1, 1))); lon = np.degrees(np.arctan2(p[:, 0], p[:, 2])); y = (90 - lat) / 180 * H - 0.5; x = (lon + 180) / 360 * W - 0.5
    f = lambda q: ndimage.map_coordinates(q, [np.clip(y, 0, H - 1), x % W], order=1, mode='grid-wrap')
    return f(a) if a.ndim == 2 else np.stack([f(a[:, :, i]) for i in range(a.shape[2])], 1)

def ball(n):
    """Corners and triangles (seen from outside, counterclockwise) of a ball out of an icosahedron, each corner once"""
    g = (1 + 5 ** 0.5) / 2; v = np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)], float); v /= np.linalg.norm(v[0])
    f = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    P, T = [], []
    for a, b, c in f:
        k = len(P); row = {}
        for i in range(n + 1):
            for j in range(n + 1 - i): row[i, j] = k + len(row); P.append((v[a] * (n - i - j) + v[b] * i + v[c] * j) / n)
        for i in range(n):
            for j in range(n - i):
                T.append((row[i, j], row[i + 1, j], row[i, j + 1]))
                if j < n - i - 1: T.append((row[i + 1, j], row[i + 1, j + 1], row[i, j + 1]))
    P = np.array(P); P /= np.linalg.norm(P, axis=1)[:, None]; return welded(P, np.array(T))
def welded(P, T, *more):
    _, first, to = np.unique(np.round(np.c_[(P, *more)] * 1e5).astype(np.int64), axis=0, return_index=True, return_inverse=True); to = to.ravel()[T]
    to = to[(to[:, 0] != to[:, 1]) & (to[:, 1] != to[:, 2]) & (to[:, 0] != to[:, 2])]; return (P[first], to, *[m[first] for m in more]) if more else (P[first], to)

def cut(P, T, F):
    """The part of the triangles where F > 0, cut along F = 0; and its shore: edges with the land on their left"""
    P = list(P); F = list(F); mid = {}; out = []; shore = []
    def edge(a, b):
        key = (min(a, b), max(a, b))
        if key not in mid: t = min(0.92, max(0.08, F[a] / (F[a] - F[b]))) if a == key[0] else 1 - min(0.92, max(0.08, F[b] / (F[b] - F[a]))); p = P[a] * (1 - t) + P[b] * t; P.append(p / np.linalg.norm(p)); F.append(0.0); mid[key] = len(P) - 1
        return mid[key]
    for t in T:
        s = [F[i] > 0 for i in t]; n = sum(s)
        if n == 3: out.append(tuple(t))
        elif n:
            i = s.index(True) if n == 1 else s.index(False); a, b, c = t[i], t[(i + 1) % 3], t[(i + 2) % 3]; p, q = edge(a, b), edge(a, c)
            if n == 1: out.append((a, p, q)); shore.append((p, q))
            else: out += [(p, b, c), (p, c, q)]; shore.append((q, p))
    return np.array(P), np.array(out), shore, np.array(F)
def finer(P, T, which):
    """Cuts these triangles in four, and their neighbours so that no gap opens"""
    P = list(P); mid = {}; out = []
    def m(a, b):
        k = (min(a, b), max(a, b))
        if k not in mid: p = P[a] + P[b]; mid[k] = len(P); P.append(p / np.linalg.norm(p))
        return mid[k]
    for t in T[which]: [m(t[i], t[(i + 1) % 3]) for i in range(3)]
    for t in T:
        a, b, c = t; e = [mid.get((min(x, y), max(x, y))) for x, y in ((a, b), (b, c), (c, a))]; n = sum(q is not None for q in e)
        if n == 0: out.append((a, b, c))
        elif n == 3: out += [(a, e[0], e[2]), (e[0], b, e[1]), (e[2], e[1], c), (e[0], e[1], e[2])]
        else:
            r = next(i for i in range(3) if e[i] is not None and (n == 1 or e[(i + 1) % 3] is not None)); v = [t[r], t[(r + 1) % 3], t[(r + 2) % 3]]; x, y = e[r], e[(r + 1) % 3]
            out += [(v[0], x, v[2]), (x, v[1], v[2])] if n == 1 else [(x, v[1], y), (v[0], x, y), (v[0], y, v[2])]
    return np.array(P), np.array(out)

def save(name, P, T, C):
    """number of corners, of triangles; corners x y z and r g b a as bytes; triangles as 32-bit numbers"""
    P = P.astype(np.float32); C = np.clip(np.round(C), 0, 255).astype(np.uint8)
    with open(f'{OUT}/{name}.bin', 'wb') as f: f.write(struct.pack('<II', len(P), len(T))); f.write(P.tobytes()); f.write(C.tobytes()); f.write(T.astype(np.int32).tobytes())
    print(name, len(P), 'corners', len(T), 'triangles')

os.makedirs(OUT, exist_ok=True); photo, relief = picture('bmng.jpg'), picture('etopo1.jpg'); lat = 90 - (np.arange(H) + 0.5) / H * 180; LAT = lat[:, None]
# ---- land or sea: the sea is blue on the map of heights, the big lakes are dark on the photo
r, g, b = relief[:, :, 0], relief[:, :, 1], relief[:, :, 2]; pr, pg, pb = photo[:, :, 0], photo[:, :, 1], photo[:, :, 2]
lake = ndimage.binary_opening((pb >= pg) & (photo.sum(2) < 90), iterations=2) & (LAT < 70) & (LAT > -60); land = ((b - r) < 28) & ~lake; land |= LAT < -84
field = soft(land.astype(float), 1.5) + 0.35 * (soft(land.astype(float), 0.6) - 0.5) - 0.5 * 1.0 + 0.04      # a little more land than there is: islands and straits stay readable
# ---- heights, read off the colours of the map: metres
STEPS = [(0, '#6fc46a'), (60, '#a5e08a'), (250, '#d9ecb0'), (500, '#f3dcbd'), (900, '#e9c590'), (1500, '#d0a044'), (2200, '#b87d12'), (3000, '#8f5a12'), (3800, '#7a4c30'), (4600, '#8d7a86'), (5400, '#b7aeb6')]
key = np.array([rgb(c) for _, c in STEPS]); chroma = lambda q: q / (q.sum(-1, keepdims=True) + 1) * 520 + 0.22 * q; near = cKDTree(chroma(key)); smooth = soft(relief, 1.2); d, i = near.query(chroma(smooth).reshape(-1, 3), k=2)
hs = np.array([h for h, _ in STEPS], float); w = 1 / (d + 1); high = ((hs[i] * w).sum(1) / w.sum(1)).reshape(H, W); white = (smooth.min(2) > 195) & (smooth.max(2) - smooth.min(2) < 24)
high = np.where(white & ((LAT > 58) | (LAT < -60)), 2300 * np.clip(soft(white.astype(float), 14) * 2 - 1, 0.1, 1), high); high = soft(np.where(land, high, 0), 2.6) / np.maximum(soft(land.astype(float), 2.6), 0.15); high = np.where(LAT > 50, np.minimum(high, 2600), high); far = np.clip((np.abs(LAT) - 58) / 8, 0, 1); high = high * (1 - far) + 0.7 * soft(high, 7) * far
rough = soft(np.abs(relief.sum(2) - soft(relief.sum(2), 3)), 3); high *= 0.55 + 0.45 * np.clip(rough / 45, 0, 1.6)      # plains stay flat, chains rise
# ---- colours: what the photo shows, in the colours of the game
KIND = [('#e9d9b0', '#f4d58d'), ('#c9a878', '#eec47a'), ('#b5764a', '#e08d52'), ('#a08a62', '#d9bd72'), ('#7d7a4c', '#b9c566'), ('#5c6a35', '#8fc74f'), ('#3f5426', '#62b04a'), ('#22391a', '#3b9450'), ('#14300f', '#2c8449'), ('#6b6e52', '#9fbc72'), ('#ffffff', '#f7fbff'), ('#c8ccd0', '#e6eef4')]
near = cKDTree(np.array([rgb(a) for a, _ in KIND])); dry = soft(np.where(land[:, :, None], photo, 0), 1.2) / np.maximum(soft(land.astype(float), 1.2), 0.1)[:, :, None]; d, i = near.query(dry.reshape(-1, 3), k=3); w = 1 / (d + 3) ** 2
tone = (np.array([rgb(b) for _, b in KIND])[i] * w[:, :, None]).sum(1).reshape(H, W, 3) / w.sum(1).reshape(H, W, 1); tone += (soft(tone, 0.8) - soft(tone, 6)) * 0.35
rock = np.clip((high - 1500) / 2600, 0, 1)[:, :, None] * 0.6; tone = tone * (1 - rock) + rgb('#a98a6d') * rock; snow = np.clip((high - (4100 - 48 * np.abs(LAT))) / 700, 0, 1)[:, :, None]; tone = tone * (1 - snow) + rgb('#ffffff') * snow
pole = np.clip((np.abs(LAT) - 66) / 7, 0, 1)[:, :, None] * (LAT < 0)[:, :, None]; tone = tone * (1 - pole) + rgb('#f5faff') * pole

# ---- the land: finer along the coasts, cut exactly along them, its edge a step down into the water
P, T = ball(LAND); F = at(field, P); some = F[T] > 0; coast = some.any(1) & ~some.all(1); keep = some.any(1); old = len(P); P, T = finer(P, T[keep], coast[keep]); F = at(field, P); P, T, shore, F = cut(P, T, F)
used = np.unique(T); to = np.full(len(P), -1); to[used] = np.arange(len(used)); shore = [(to[a], to[b]) for a, b in shore]; P, F, T = P[used], F[used], to[T]; h = np.where(F == 0, 0, at(high, P)); C = at(tone, P); sand = np.clip(1 - F / 0.22, 0, 1)[:, None] * 0.42 * (np.abs(P[:, 1]) < 0.86)[:, None]; C = C * (1 - sand) + rgb('#f0dca4') * sand
up = 1.0045 + 0.0095 * np.power(np.maximum(h, 0) / 1000, 1.05); Q = P * up[:, None] * R; n = len(Q); foot = P * 0.9965 * R; edge = C * 0.72 + rgb('#c79a62') * 0.12
V = np.r_[Q, Q, foot]; K = np.r_[np.c_[C, np.full(n, 255)], np.c_[edge, np.full(n, 255)], np.c_[edge * 0.8, np.full(n, 255)]]; S = np.array([t for a, b in shore for t in ((a + n, a + 2 * n, b + n), (b + n, a + 2 * n, b + 2 * n))]); T = np.r_[T, S]
used = np.unique(T); to = np.full(len(V), -1); to[used] = np.arange(len(used)); save('land', V[used], to[T], K[used])
# ---- the sea: only where it can be seen, light over the shelves, dark in the deep
P, T = ball(SEA); wet = 1 - soft(land.astype(float), 1); T = T[(at(ndimage.maximum_filter(1 - land.astype(float), 25, mode=('nearest', 'wrap')), P)[T] > 0.02).any(1)]; used = np.unique(T); to = np.full(len(P), -1); to[used] = np.arange(len(used)); P, T = P[used], to[T]
flat = np.where(~land, np.clip((r + 0.6 * g - 70) / 210, 0, 1), np.nan); flat = np.where(np.isnan(flat), 1, flat); flat = soft(flat, 5); ice = np.clip((np.abs(LAT) - 74) / 9, 0, 1) * np.ones((1, W))
f = at(flat, P)[:, None]; ramp = [(0, rgb('#1c5fae')), (0.25, rgb('#2176c2')), (0.5, rgb('#2b93d3')), (0.8, rgb('#48b9dd')), (1.0, rgb('#74d6dc'))]; C = np.stack([np.interp(f[:, 0], [a for a, _ in ramp], [c[k] for _, c in ramp]) for k in range(3)], 1); e = at(ice, P)[:, None]; C = C * (1 - e) + rgb('#d6ecf7') * e
save('sea', P * R, T, np.c_[C, 255 * np.clip(e[:, 0] * 0.9, 0, 0.9)])      # alpha = ice instead of water
# ---- clouds: bands and swirls, thicker in the middle
rs = np.random.default_rng(11)
def noise(p, f, seed):
    q = np.random.default_rng(seed); g = q.random((24, 24, 24)); x = (p * f) % 24; i = np.floor(x).astype(int); t = x - i; t = t * t * (3 - 2 * t); s = 0
    for a in (0, 1):
        for b_ in (0, 1):
            for c in (0, 1): s = s + g[(i[:, 0] + a) % 24, (i[:, 1] + b_) % 24, (i[:, 2] + c) % 24] * np.where(a, t[:, 0], 1 - t[:, 0]) * np.where(b_, t[:, 1], 1 - t[:, 1]) * np.where(c, t[:, 2], 1 - t[:, 2])
    return s
def cover(p):
    a = np.arcsin(np.clip(p[:, 1], -1, 1)); swirl = 0.6 * np.sin(3 * a) + 0.35 * np.stack([noise(p, 2.3, 5)], 1)[:, 0]; q = np.stack([p[:, 0] * np.cos(swirl) + p[:, 2] * np.sin(swirl), p[:, 1] * 1.45, p[:, 2] * np.cos(swirl) - p[:, 0] * np.sin(swirl)], 1) + 5; n_ = 0.27 * noise(q, 2.4, 1) + 0.5 * noise(q, 8.5, 2) + 0.23 * noise(q, 17, 3)
    d_ = np.degrees(a); band = 0.05 * np.exp(-((d_ - 6) / 9) ** 2) + 0.05 * np.exp(-((np.abs(d_) - 52) / 13) ** 2) - 0.05 * np.exp(-((np.abs(d_) - 25) / 10) ** 2); return n_ + band - 0.672
P, T = ball(CLOUD); P, T, shore, F = cut(P, T[(cover(P)[T] > 0).any(1)], cover(P)); used = np.unique(T); to = np.full(len(P), -1); to[used] = np.arange(len(used)); shore = [(to[a], to[b]) for a, b in shore]; P, F, T = P[used], F[used], to[T]; n = len(P)
thick = np.sqrt(np.clip(F / 0.07, 0, 1)); V = np.r_[P * R * (1.034 + 0.02 * thick)[:, None], P * R * 1.03]; C = np.r_[np.full((n, 4), 255.0), np.tile([196.0, 212, 236, 255], (n, 1))]; T = np.r_[T, np.array([t for a, b in shore for t in ((a, a + n, b), (b, a + n, b + n))])]; used = np.unique(T); to = np.full(len(V), -1); to[used] = np.arange(len(used)); save('clouds', V[used], to[T], C[used])
u, v = np.meshgrid((np.arange(256) + 0.5) / 256 * 2 * math.pi - math.pi, math.pi / 2 - (np.arange(128) + 0.5) / 128 * math.pi); Image.fromarray(np.clip(np.clip(cover(np.stack([np.cos(v) * np.sin(u), np.sin(v), np.cos(v) * np.cos(u)], -1).reshape(-1, 3)).reshape(128, 256) / 0.05, -0.2, 1) * 220 + 35, 0, 255).astype(np.uint8)).save(f'{OUT}/shadow.png')
# ---- the lights of the towns by night: each a small diamond, more of them around the big ones
raw = open(f'{SRC}/c.shp', 'rb').read()[100:]; towns = [struct.unpack('<dd', raw[k + 12:k + 28]) for k in range(0, len(raw), 28)]; print(len(towns), 'towns'); spots = []
rich = lambda lo, la: 1.0 if (-12 < lo < 45 and 36 < la < 60) or (-125 < lo < -65 and 25 < la < 50) or (68 < lo < 146 and 8 < la < 45) else 0.45
for lo, la in towns:
    for k in range(1 + int(9 * rich(lo, la))): s = 0 if k == 0 else rs.gamma(1.6, 1.5); t = rs.uniform(0, 6.283); spots.append((lo + s * math.cos(t) / max(0.3, math.cos(math.radians(la))), la + s * math.sin(t), 1.0 if k == 0 else rs.uniform(0.35, 0.8)))
for _ in range(9000):                          # villages where the land is green and low
    lo, la = rs.uniform(-180, 180), math.degrees(math.asin(rs.uniform(-0.65, 0.92))); p = ((90 - la) / 180 * H).__int__(), int((lo + 180) / 360 * W) % W
    if land[p] and high[p] < 900 and tone[p][1] > tone[p][0] * 1.02 and tone[p][1] < 225 and rs.random() < 0.34 * rich(lo, la) ** 2 and la < 62: spots.append((lo, la, rs.uniform(0.25, 0.5)))
V, T, C = [], [], []
for lo, la, s in spots:
    a, o = math.radians(la), math.radians(lo); p = np.array([math.cos(a) * math.sin(o), math.sin(a), math.cos(a) * math.cos(o)])
    if at(field, p[None])[0] < 0: continue
    e = np.cross([0, 1, 0], p); e /= np.linalg.norm(e); m = np.cross(p, e); q = p * R * (1.0085 + 0.0095 * at(high, p[None])[0] / 1000); z = 0.05 * s; k = len(V); V += [q + e * z, q + m * z, q - e * z, q - m * z]; T += [(k, k + 1, k + 2), (k, k + 2, k + 3)]; C += [[*(rgb('#ffd98a') if s < 1 else rgb('#fff0c4')), 255 * s]] * 4
save('lights', np.array(V), np.array(T), np.array(C))
