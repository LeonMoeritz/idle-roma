"""Builds the big city around the playable centre: simple low-poly houses, streets, parks, the river and the roads out
   of town. They stand right behind a ring avenue and dissolve into the haze (see lowpoly.gdshaderinc).
   python tools/outskirts.py [city ...]     reads data/<city>.json and writes
     tools/raw/<city>/around_*.bin   ground and houses, for tools/build_models.gd
     tools/raw/<city>/hills.f32      how high the ground is, a point every 4 metres (everything is lifted by the shader)
     tools/raw/<city>/static*.what   what build_models.gd does with each triangle: 0 drop, 1 keep, 2 open country (paved near the border)
     tools/raw/<city>/edge.f32       distance to the border, where build_models.gd cuts the ground of the centre
     textures/<city>_edge.png        the same for the shader: grey 128 = on the border, one step = 1.5 metres
     data/<city>.json                "around" (where the houses stand), and trees and lamps out there"""
import glob, json, math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HALF, OUT = 400.0, 1024      # all of this covers 800 x 800 metres
SEEN = 150                   # nothing is left to see this far behind the border
PAD = {'rome': 7, 'paris': 11, 'cairo': 11, 'kyoto': 11}   # from the edge of town to the border
STYLE = {   # colours of the ground as in the centre; roofs are tints; high = height of the walls
    'rome': dict(ground='#ecd3a4', kerb='#f6e8ca', tar='#948c97', lane='#b3a596', grass='#93c553', roofs=['#d9562f', '#c94e2c', '#e06a3c', '#cf5a34', '#dd7a4c'], walls=['#ecd9b4', '#e2b98a', '#d99a78'], park=0.09, high=(3.4, 6.0), trees=[0, 0, 2]),
    'paris': dict(ground='#e6dac3', kerb='#f3ead8', tar='#8b909e', lane='#aeaba6', grass='#8fc256', roofs=['#6d7b95', '#5f6d88', '#7c89a0', '#66738c'], walls=['#efe5cf', '#e6d8bb', '#f3ecdc'], park=0.10, high=(4.2, 5.8), trees=[0, 0, 1]),
    'cairo': dict(ground='#f0d7a6', kerb='#f8e6c2', tar='#a1928c', lane='#c4ad8a', grass='#b7bf66', roofs=['#e8cf9d', '#dcbc83', '#f0dcb0', '#cfe0d8', '#e3c28d'], walls=['#e3c493', '#d3ab74', '#efdcb4'], park=0.05, high=(2.8, 5.2), trees=[0, 0, 0]),
    'kyoto': dict(ground='#e6e3d8', kerb='#d4d0c2', tar='#878994', lane='#aeada6', grass='#86bb55', roofs=['#4d5a6d', '#445063', '#58667a', '#657286'], walls=['#e6dcc6', '#a98767', '#8a6a50'], park=0.17, high=(2.4, 3.4), trees=[0, 0, 1]),
}
SHORE, WATER = '#d8cba6', '#38c0f0'
PLACES = {'rome': [(-140, 82, -56, 130), (105, -28, 129, 3)]}   # the airport and the station reach over the border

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
    m = Mesh(); R = random.Random(wall * 7 + 3); c = rgb(S['walls'][wall]); W = (1, 1, 1); dark = rgb('#5b4336' if city != 'paris' else '#4c5468')
    def box(x, z, y0, y1, x2=None, z2=None, col=c, tag=0.0):
        x2 = x if x2 is None else x2; z2 = z if z2 is None else z2
        A = [(-x, y0, -z), (x, y0, -z), (x, y0, z), (-x, y0, z)]; B = [(-x2, y1, -z2), (x2, y1, -z2), (x2, y1, z2), (-x2, y1, z2)]
        for i in range(4): j = (i + 1) % 4; m.quad(A[i], A[j], B[j], B[i], col, 0.0, tag)
        return B
    box(0.5, 0.5, -0.55, 1)      # deep enough for a slope
    if city == 'cairo':
        m.quad((-.46, .93, -.46), (.46, .93, -.46), (.46, .93, .46), (-.46, .93, .46), W, 0.0, 1.0)
        for x0, z0, x1, z1 in ((-.5, -.5, .5, -.46), (-.5, .46, .5, .5), (-.5, -.46, -.46, .46), (.46, -.46, .5, .46)): m.quad((x0, 1, z0), (x1, 1, z0), (x1, 1, z1), (x0, 1, z1), c)
        if wall == 1:     # a little room on the roof
            for a, b, d, e in (((-.3, -.3), (.1, -.3), (.1, .05), (-.3, .05)),):
                P = [a, b, d, e]
                for i in range(4): q, r = P[i], P[(i + 1) % 4]; m.quad((q[0], .93, q[1]), (r[0], .93, r[1]), (r[0], 1.35, r[1]), (q[0], 1.35, q[1]), c)
                m.quad(*[(x, 1.35, z) for x, z in P], W, 0.0, 1.0)
    elif city == 'paris':
        m.quad(*box(0.53, 0.53, 1, 1.38, 0.4, 0.36, W, 1.0), (0.86, 0.88, 0.92), 0.0, 1.0)
    else:
        o, h = (0.56, 1.42) if city == 'rome' else (0.62, 1.75); ridge = o if wall == 1 or city == 'kyoto' else 0.2; e = 0.97
        a, b, d, f = (-o, e, -o), (o, e, -o), (o, e, o), (-o, e, o); p, q = (-ridge, h, 0), (ridge, h, 0)
        m.quad(a, b, q, p, W, 0.0, 1.0); m.quad(f, d, q, p, W, 0.0, 1.0)
        if ridge == o:
            for s in (-0.5, 0.5): m.tri((s, 1, -0.5), (s, 1, 0.5), (s, 1 + (h - 1) * 0.86, 0), c)
        else: m.tri(b, d, q, W, 0.0, 1.0); m.tri(a, f, p, W, 0.0, 1.0)
        m.quad(a, b, d, f, (0.45, 0.42, 0.42))
    if windows:
        for side in range(4):
            n = 3 if side % 2 == 0 else 2
            for i in range(n):
                for y in ((0.18, 0.4), (0.6, 0.82)) if S['high'][1] > 4 else ((0.3, 0.7),):
                    u = (i + 0.5) / n - 0.5; k = 0.07 if n == 3 else 0.09; g = -(0.04 + 0.9 * R.random()); o = 0.507
                    P = [(u - k, y[0]), (u + k, y[0]), (u + k, y[1]), (u - k, y[1])]
                    m.quad(*[(a, b, o) if side == 0 else (o, b, a) if side == 1 else (a, b, -o) if side == 2 else (-o, b, a) for a, b in P], dark, g)
    return m.outward(np.array([0, 0.6, 0]))

def border(city, m, n=OUT // 4):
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
    for x0, z0, x1, z1 in PLACES.get(city, []):
        r = 9; qx = np.abs(x - (x0 + x1) / 2) - (x1 - x0) / 2 - 5 + r; qz = np.abs(z - (z0 + z1) / 2) - (z1 - z0) / 2 - 5 + r
        e = np.hypot(np.maximum(qx, 0), np.maximum(qz, 0)) + np.minimum(np.maximum(qx, qz), 0) - r
        k = 16; h = np.maximum(k - np.abs(d - e), 0) / k; d = np.minimum(d, e) - h * h * k / 4   # flows into the round border
    return d

HILLS = {   # how high and wide: in the centre, and around it
    'rome': (30, 26, 20, 66), 'paris': (25, 26, 16, 66), 'cairo': (21, 26, 15, 70), 'kyoto': (28, 26, 28, 62),
}
BAND = {'rome': 34, 'paris': 31, 'cairo': 31, 'kyoto': 31}    # this far inside the border the open country is built over

def hills(city, D, dist):
    """The height of the ground on a grid of 4 metres. Flat: the river, sights, stations; everything else rolls."""
    N = 201; c = np.arange(N) * 4 - 400.0; X, Z = np.meshgrid(c, c); R = random.Random(city + '7'); m = D['map']; hi, wide, far, broad = HILLS[city]
    # the river runs in a valley: the ground climbs on both sides, to hills in the centre and higher ones around it
    r = D['extras']['river']; away = abs(X - (r['x'] + r['amp'] * np.sin((Z + r['phase']) * r['freq']))); e = np.array([[dist(x, z) for x in c] for z in c])
    raw = hi * 0.62 * (1 - np.exp(-((np.maximum(away - 9, 0) / wide) ** 1.3)))
    for ring, n, a, w in ((0.62, 7, hi * 0.6, wide), (1.75, 9, far, broad), (2.7, 13, far, broad)):
        for i in range(n):
            t = (i + 0.3 + R.random() * 0.4) / n * 2 * math.pi; x, z = m['x'] + math.cos(t) * m['a'] * ring, m['z'] + math.sin(t) * m['b'] * ring
            raw += a * (0.5 + 0.7 * R.random()) * np.exp(-((X - x) ** 2 + (Z - z) ** 2) / (2 * (w * 0.5) ** 2))
    raw *= np.clip((385 - np.maximum(abs(X), abs(Z))) / 70, 0, 1)
    r = D['extras']['river']; bed = abs(X - (r['x'] + r['amp'] * np.sin((Z + r['phase']) * r['freq']))) < (10.5 if city != 'cairo' else 13)
    flat = []
    def box(x, z, ry, w, d, more=None):
        u, v = X - x, Z - z; q = (abs(u * math.cos(ry) - v * math.sin(ry)) < w / 2 + 4) & (abs(u * math.sin(ry) + v * math.cos(ry)) < d / 2 + 4)
        flat.append(q if more is None else q | more)
    for id, s in D['sites'].items():
        p = f'tools/raw/{city}/{id}_carpet.bin'; more = np.zeros((N, N), bool)
        if os.path.exists(p):
            for x, z in np.fromfile(p, np.float32)[1:].reshape(-1, 9)[:, [0, 2]]: more |= (abs(X - x) < 4) & (abs(Z - z) < 4)
        box(s['x'], s['z'], s['ry'], s['w'], s['d'], more)
    for t in D['transit']: box(t['x'], t['z'], t['ry'], t['w'], t['d'], (abs(Z - t['z']) < 13) & (X > t['x'] - 6) if t['kind'] == 'train' else None)
    for s in D['services'].values(): box(s['x'], s['z'], s['ry'], 7, 6)
    for x0, z0, x1, z1 in PLACES.get(city, [])[:1]: flat.append((X > x0 - 5) & (X < x1 + 5) & (Z > z0 - 5) & (Z < z1 + 5))
    # areas that touch each other become one
    i = 0
    while i < len(flat):
        j = next((j for j in range(i + 1, len(flat)) if (flat[i] & flat[j]).any()), None)
        if j is None: i += 1
        else: flat[i] = flat[i] | flat.pop(j); i = 0
    print(city, 'flat areas', len(flat), [int(q.sum() * 16) for q in flat], 'at the river', sum((q & bed).any() for q in flat))
    h = raw.copy(); k = 2.0
    for _ in range(500):
        g = np.pad(h, 1, mode='edge'); h = (raw + k * (g[:-2, 1:-1] + g[2:, 1:-1] + g[1:-1, :-2] + g[1:-1, 2:])) / (1 + 4 * k)
        h[bed] = 0
        for q in flat: h[q] = 0 if (q & bed).any() else h[q].mean()
    # never steeper than a street can be: in the centre 38 metres in 100, further out up to 44
    rise = 4 * (0.38 + 0.06 * np.clip((e - 5) / 40, 0, 1))
    def gentle(h):
        for _ in range(400):
            old = h; g = np.pad(h, 1, mode='edge')
            for a, b, l in ((0, 1, 1), (2, 1, 1), (1, 0, 1), (1, 2, 1), (0, 0, 1.3), (2, 2, 1.3), (0, 2, 1.3), (2, 0, 1.3)): h = np.minimum(h, g[a:a + N, b:b + N] + rise * l)
            h = np.where(bed, 0, h)
            for q in flat: h[q] = h[q].min()
            if abs(h - old).max() < 1e-4: break
        return h
    h = gentle(np.maximum(h, 0))
    for _ in range(3):      # round off the ridges
        g = np.pad(h, 1, mode='edge'); keep = bed.copy()
        for q in flat: keep |= q
        h = np.where(keep, h, (4 * h + g[:-2, 1:-1] + g[2:, 1:-1] + g[1:-1, :-2] + g[1:-1, 2:]) / 8)
    h = gentle(h).round(3); h[h < 0.04] = 0
    # around the centre large flat faces are enough
    big = h.copy(); q = np.arange(N) % 4 / 4; i0 = np.minimum(np.arange(N) // 4 * 4, N - 5); u, v = np.meshgrid(np.where(np.arange(N) == N - 1, 1.0, q), np.where(np.arange(N) == N - 1, 1.0, q)); I, J = np.meshgrid(i0, i0)
    o, a, b, f = h[J, I], h[J, I + 4], h[J + 4, I], h[J + 4, I + 4]
    big = np.where(u + v <= 1, o + (a - o) * u + (b - o) * v, f + (b - f) * (1 - u) + (a - f) * (1 - v)); h = np.where((e > 16) & (away > 34), big, h)
    h.astype(np.float32).tofile(f'tools/raw/{city}/hills.f32')
    sl = np.hypot(np.diff(h, axis=1)[:-1], np.diff(h, axis=0)[:, :-1]) / 4; e = e[:-1, :-1]; t = h[:-1, :-1]
    print(city, 'hills: centre up to', t[e < 0].max(), 'steepest', sl[e < 0].max().round(2), '| around up to', t[(e > 0) & (e < 100)].max(), 'steepest', sl[(e > 0) & (e < 100)].max().round(2), '| sights', {id: float(h[int(round((q['z'] + 400) / 4)), int(round((q['x'] + 400) / 4))].round(1)) for id, q in D['sites'].items()})

def build(city):
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); S = STYLE[city]; R = random.Random(7); m = D['map']; raw = f'tools/raw/{city}/'
    d = border(city, m); g = Mesh()
    d[::2, ::2].astype(np.float32).tofile(raw + 'edge.f32')
    Image.fromarray(np.clip(np.rint(128 + d[2::4, 2::4] / 1.5), 0, 255).astype(np.uint8)).save(f'textures/{city}_edge.png')
    def dist(x, z):
        u = min(max((x + HALF) / 2 / HALF * OUT - 0.5, 0), OUT - 1.001); v = min(max((z + HALF) / 2 / HALF * OUT - 0.5, 0), OUT - 1.001); i, j = int(u), int(v); u -= i; v -= j
        return float((d[j, i] * (1 - u) + d[j, i + 1] * u) * (1 - v) + (d[j + 1, i] * (1 - u) + d[j + 1, i + 1] * u) * v)
    def slope(x, z):
        a, b = dist(x + 1.5, z) - dist(x - 1.5, z), dist(x, z + 1.5) - dist(x, z - 1.5); l = math.hypot(a, b) or 1; return a / l, b / l
    keep = np.zeros((OUT, OUT), bool); laned = np.zeros((OUT, OUT), bool)
    hills(city, D, dist)
    # ---- the centre as it is: what stands there, and the farms and fields at its edge that make room for houses
    r = D['extras']['river']; bed = lambda x, z: r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']) - x
    exits = [[tuple(p[:2]) for p in q['pts']][-30:] for q in D['traffic']['paths'] if str(q.get('b')).startswith('far')]
    open_ = Image.new('L', (OUT, OUT)); green = ImageDraw.Draw(open_)
    busy = Image.new('L', (OUT, OUT)); ink = ImageDraw.Draw(busy); px = lambda x, z: ((x + HALF) / 2 / HALF * OUT, (z + HALF) / 2 / HALF * OUT)
    places = PLACES.get(city, []); inside = lambda x, z, more=0: any(x0 - more < x < x1 + more and z0 - more < z < z1 + more for x0, z0, x1, z1 in places)
    for f in glob.glob(raw + 'static*.bin'):
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9); what = np.ones(len(v), np.uint8); lo, hi = v[:, :, 1].min(1), v[:, :, 1].max(1); mid = v[:, :, :3].mean(1); land = abs(v[:, :, 0]).max() > 250 and not inside(*mid[abs(mid[:, 0]).argmax()][[0, 2]], 200) if city == 'rome' else abs(v[:, :, 0]).max() > 250
        near = np.array([dist(x, z) for x, z in mid[:, [0, 2]]])
        if land:
            c = v[:, 0, 3:6]; road = (lo > 0.06) & (hi < 0.2)
            country = ~road & (hi > -0.05) & ((c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4) | (city == 'cairo') & (c[:, 2] < c[:, 0] * 0.66) | (near > -14))
            what[country] = 2; solid = road
            for t in v[country]:
                if max(dist(p[0], p[2]) for p in t) > -60: green.polygon([px(p[0], p[2]) for p in t], fill=255)
            for t in v[(lo > 0.03) & (lo < 0.2) & ~road & ~country]: ink.polygon([px(p[0], p[2]) for p in t], fill=255)
        else:
            # what touches seen from above stays or goes together: farms, huts and their fences, but no gates over a street
            solid = hi > 0.3; loose = Image.new('L', (3200, 2400)); lk = ImageDraw.Draw(loose); at4 = lambda x, z: ((x + 200) * 8, (z + 150) * 8)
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
            solid &= what == 1
            c = v[:, 0, 3:6]; lawn = (what == 1) & (hi < 0.06) & (lo > -0.05) & (near > -75) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.4)
            what[lawn] = 2
            for t in v[lawn]: green.polygon([px(p[0], p[2]) for p in t], fill=255)
        what.tofile(f[:-4] + '.what')
        for t in v[solid]:
            if max(dist(p[0], p[2]) for p in t) > -60: ink.polygon([px(p[0], p[2]) for p in t], fill=255)
    for x0, z0, x1, z1 in places: ink.rectangle([*px(x0, z0), *px(x1, z1)], fill=255)
    for t in D['transit']: ink.ellipse([*px(t['x'] - t['w'] / 2, t['z'] - t['w'] / 2), *px(t['x'] + t['w'] / 2, t['z'] + t['w'] / 2)], fill=255)
    # never on a sight, its way in, a station or a street
    def block(x, z, ry, w, d): c_, s_ = math.cos(ry), math.sin(ry); ink.polygon([px(x + a * c_ + b * s_, z - a * s_ + b * c_) for a, b in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))], fill=255)
    for id, q in D['sites'].items():
        block(q['x'], q['z'], q['ry'], q['w'] + 7, q['d'] + 7); p = raw + id + '_carpet.bin'
        if os.path.exists(p):
            for a, b in np.fromfile(p, np.float32)[1:].reshape(-1, 9)[:, [0, 2]]: ink.ellipse([*px(a - 2, b - 2), *px(a + 2, b + 2)], fill=255)
    for q in D['services'].values(): block(q['x'], q['z'], q['ry'], 14, 13)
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
    def strip(pts, o0, o1, y, col, start=None, ring=False):
        """A band beside a line, from o0 to o1 metres to its right; only where it lies outside (start = how far)"""
        n = len(pts); side = []
        for i in range(n):
            a = pts[(i - 1) % n] if ring else pts[max(0, i - 1)]; b = pts[(i + 1) % n] if ring else pts[min(n - 1, i + 1)]
            l = math.dist(a, b) or 1; side.append((-(b[1] - a[1]) / l, (b[0] - a[0]) / l))
        for i in range(n if ring else n - 1):
            j = (i + 1) % n; mid = dist((pts[i][0] + pts[j][0]) / 2, (pts[i][1] + pts[j][1]) / 2)
            if start is not None and not start < mid < SEEN: continue
            P = lambda k, o: (pts[k][0] + side[k][0] * o, y, pts[k][1] + side[k][1] * o)
            g.quad(P(i, o0), P(j, o0), P(j, o1), P(i, o1), col)
    # ---- the ground, cut along the border
    # heights, so far apart that nothing flickers from afar: ground -0.12, lanes -0.09 to -0.03, river 0, avenue and roads above
    C = 10; ground = rgb(S['ground'])
    cells = [(x, z, C) for x in range(-300, 300, C) for z in range(-300, 300, C)]
    while cells:
            x, z, C = cells.pop()
            if C > 2 and abs(dist(x + C / 2, z + C / 2)) < C * 1.2: cells += [(x + a, z + b, C / 2) for a in (0, C / 2) for b in (0, C / 2)]; continue   # small pieces along the border
            q = [(x, z), (x + C, z), (x + C, z + C), (x, z + C)]; e = [dist(*p) for p in q]
            if min(e) > SEEN or max(e) < 0: continue
            poly = []
            for i in range(4):
                a, b, s, t = q[i], q[(i + 1) % 4], e[i], e[(i + 1) % 4]
                if s >= 0: poly.append(a)
                if (s >= 0) != (t >= 0): k = s / (s - t); poly.append((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k))
            for i in range(1, len(poly) - 1): g.tri(*[(p[0], -0.12, p[1]) for p in (poly[0], poly[i], poly[i + 1])], ground)
    # ---- the ring avenue: a line that keeps its distance from the border
    def ring(level):
        x, z = m['x'], m['z']
        while dist(x, z) < level: z -= 0.5
        pts = [(x, z)]
        for i in range(900):
            a, b = slope(x, z); x -= b * 2.5; z += a * 2.5
            for _ in range(2): a, b = slope(x, z); e = level - dist(x, z); x += a * e; z += b * e
            if i > 20 and math.dist((x, z), pts[0]) < 2.6: return pts
            pts.append((x, z))
        raise Exception('the ring does not close')
    avenue = ring(3.6)
    strip(avenue, -4.0, 4.0, 0.06, rgb(S['kerb']), ring=True); strip(avenue, -2.7, 2.7, 0.11, rgb(S['tar']), ring=True)
    # ---- the river, the roads out of town and the railway carry on from the centre
    r = D['extras']['river']; river = [(r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']), z) for z in range(-300, 301, 3)]
    roads = []; seen = set()
    for q in D['traffic']['paths']:
        if not str(q.get('b')).startswith('far') or q['b'] in seen: continue
        seen.add(q['b']); pts = [tuple(p[:2]) for p in q['pts']]; far = next(o for o in D['traffic']['paths'] if o.get('a') == q['b'] and o.get('b') == q['a'])
        back = [tuple(p[:2]) for p in far['pts']][::-1]; n = min(len(pts), len(back)); pts = [((a[0] + b[0]) / 2, (a[1] + b[1]) / 2) for a, b in zip(pts[:n], back[:n])]   # the middle of the two lanes
        a = math.atan2(pts[-1][1] - pts[-6][1], pts[-1][0] - pts[-6][0]); x, z = pts[-1]; w = R.random() * 6
        for i in range(26): a += 0.045 * math.sin(i * 0.33 + w); x += 6 * math.cos(a); z += 6 * math.sin(a); pts.append((x, z))
        roads.append(pts)
    rail = [(t['x'], t['z']) for t in D['transit'] if t['kind'] == 'train']
    strip(river, -8.5, 8.5, 0.0, rgb(SHORE), 0.5); strip(river, -5.6, 5.6, 0.03, rgb(WATER), 0.5); along(river, 11.5, keep)
    for a, b in zip(avenue, avenue[1:]):      # where the avenue crosses the river it is a bridge with a low wall on both sides
        x, z = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
        if abs(x - (r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']))) < 11 and dist(x, z) < 8:
            nx, nz = slope(x, z)
            for o in (-3.9, 3.9): P = lambda p, y, k: (p[0] + nx * (o + k), y, p[1] + nz * (o + k)); g.quad(P(a, 0, 0), P(b, 0, 0), P(b, 0.7, 0), P(a, 0.7, 0), rgb(S['kerb'])); g.quad(P(a, 0, .3), P(b, 0, .3), P(b, 0.7, .3), P(a, 0.7, .3), rgb(S['kerb'])); g.quad(P(a, .7, 0), P(b, .7, 0), P(b, .7, .3), P(a, .7, .3), rgb('#fff6e0'))
    for x, z in rail:
        line = [(x + i, z) for i in range(0, 200, 5)]; strip(line, -8, 8, 0.02, rgb('#a89a86'), 0.0); along(line, 13, keep)
        for t in (-5, 0, 5):
            for o in (-0.7, 0.7): strip(line, t + o - 0.09, t + o + 0.09, 0.09, rgb('#6d6468'), 0.0)
    for pts in roads:
        strip(pts, -2.9, 2.9, 0.07, rgb(S['kerb']), -0.5); strip(pts, -2, 2, 0.124, rgb(S['tar']), -0.5); along(pts, 6.6, keep)
        for i in range(0, len(pts) - 1, 3): strip(pts[i:i + 2], -0.07, 0.07, 0.14, rgb('#fff3d6'), 7.5)
    bend = lambda x, z: (x + 13 * math.sin(z * 0.021 + 1) + 7 * math.sin(z * 0.053 + x * 0.02), z + 14 * math.sin(x * 0.019 + 2) + 6 * math.sin(x * 0.047 - z * 0.017))
    # cut again and again, never in the middle, until the pieces are the size of a block: no two quarters look alike
    blocks, cuts = [], []
    def cut(x0, z0, x1, z1, deep):
        w, h = x1 - x0, z1 - z0
        if max(w, h) < 42 and (w * h < 1050 or R.random() < 0.12): return blocks.append((x0, z0, x1, z1))
        k = 0.34 + R.random() * 0.32; wide = 6.2 if deep < 4 else 4.2 if deep < 7 else 2.8
        if w * (0.8 + R.random() * 0.4) > h: c = x0 + w * k; cuts.append(((c, z0), (c, z1), wide)); cut(x0, z0, c, z1, deep + 1); cut(c, z0, x1, z1, deep + 1)
        else: c = z0 + h * k; cuts.append(((x0, c), (x1, c), wide)); cut(x0, z0, x1, c, deep + 1); cut(x0, c, x1, z1, deep + 1)
    cut(-460, -460, 460, 460, 0)
    cuts = [q for q in cuts if q[2] > 4 or min(dist(*bend(*q[0])), dist(*bend(*q[1])), dist(*bend((q[0][0] + q[1][0]) / 2, (q[0][1] + q[1][1]) / 2))) < 45]     # far off the smallest lanes cannot be told apart
    lanes = [([bend(a[0] + (b[0] - a[0]) * i / 40, a[1] + (b[1] - a[1]) * i / 40) for i in range(41)], w) for a, b, w in cuts]
    for q, w in lanes: strip(q, -w / 2, w / 2, -0.09 if w < 4 else -0.06 if w < 5 else -0.03, rgb(S['lane']) if w < 5 else rgb(S['tar']), 18); along([p for p in q if dist(*p) > 19], w / 2 + 3, laned)
    for i in range(0, len(avenue) - 1, 2):
        if not taken(*avenue[i], keep): strip(avenue[i:i + 2], -0.08, 0.08, 0.13, rgb('#fff3d6'))
    # ---- houses: a front along the avenue, then the blocks
    homes = {}; trees = [[] for _ in D['trees']]; count = 0
    def home(x, z, ry, w, h, depth):
        if w < depth: w, depth, ry = depth, w, ry + math.pi / 2     # the ridge runs along the longer side
        e = dist(x, z); name = f"around_{'house' if e < 55 else 'far'}{R.randrange(3)}"
        homes.setdefault(name, []).extend([round(v, 2) for v in (x, z, ry, w, depth, h)] + [R.randrange(len(S['roofs']))])
    def tree(x, z, s=1.0):
        a = R.random() * 6.28; k = s * (0.75 + R.random() * 0.5); co, si = math.cos(a) * k, math.sin(a) * k
        trees[R.choice(S['trees'])].extend([round(v, 3) for v in (co, 0, -si, 0, 0, k, 0, 0, si, 0, co, 0, x, -0.1, z, 1)])
    # the old edge of town: rows of houses up to the avenue, with a lane between them
    built = []
    def fits(x, z, nx, nz, w, d):
        for a in np.arange(-w / 2, w / 2 + 0.1, 0.8):
            for b in np.arange(-d / 2, d / 2 + 0.1, 0.8):
                if taken(x - nz * a + nx * b, z + nx * a + nz * b, busy): return False
        return True
    lane = ring(-15.6)
    for i, (a, b) in enumerate(zip(lane, lane[1:] + lane[:1])):
        if fits((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, *slope(*a), 2.4, 3.4): strip([a, b], -1.7, 1.7, 0.05, rgb(S['lane']))
    for level in (-4.6, -11.0, -20.4, -26.8, -33.2, -39.6):
        if level < -BAND[city] - 2: break
        line = ring(level); gone = 9
        for a, b in zip(line, line[1:]):
            gone += math.dist(a, b)
            if gone < 6.6: continue
            nx, nz = slope(*b); w = 6.3 + R.random() * 0.4; deep = 5.6 + R.random() * 0.6
            if not fits(*b, nx, nz, w, deep): gone = 5; continue
            gone = 0
            if R.random() < 0.06: continue
            built.append(b)
            home(*b, math.atan2(nx, nz), w, (S['high'][0] + R.random() * (S['high'][1] - S['high'][0])) * 0.85, deep)
            ink2 = [(b[0] - nz * s * w / 2 + nx * t * deep / 2, b[1] + nx * s * w / 2 + nz * t * deep / 2) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
            q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(*p) for p in ink2], fill=1); busy = np.array(q)
    groves = np.array([(t['at'][i + 12], t['at'][i + 14]) for t in D['trees'] for i in range(0, len(t['at']), 16) if dist(t['at'][i + 12], t['at'][i + 14]) < -2.2])
    for z in range(-150, 151, 2):       # what is still open: single houses, but none in a park
        for x in range(-150, 151, 2):
            if not -BAND[city] - 2 < dist(x, z) < -4 or taken(x, z, busy) or (np.hypot(groves[:, 0] - x, groves[:, 1] - z) < 8).sum() > 2: continue
            nx, nz = slope(x, z); w = next((w for w in (6.4, 5.2) if fits(x, z, nx, nz, w, w * 0.9)), 0)
            if not w: continue
            built.append((x, z)); home(x, z, math.atan2(nx, nz), w, (S['high'][0] + R.random() * (S['high'][1] - S['high'][0])) * 0.8, w * 0.88)
            q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(x - nz * s * w / 2 + nx * t * w * 0.45, z + nx * s * w / 2 + nz * t * w * 0.45) for s, t in ((-1, -1), (1, -1), (1, 1), (-1, 1))], fill=1); busy = np.array(q)
    near_built = lambda x, z: any(abs(x - p[0]) < 4.6 and abs(z - p[1]) < 4.6 for p in built)
    front = ring(11.8); gone = 0; row = []
    for a, b in zip(front, front[1:]):
        gone += math.dist(a, b)
        if gone < 6.7: continue
        gone = 0; x, z = b; nx, nz = slope(x, z)
        if taken(x, z, keep) or taken(x, z, laned):
            if not taken(x, z, keep) and R.random() < 0.5: tree(x - nx * 3.4, z - nz * 3.4, 0.8)
            continue
        home(x, z, math.atan2(nx, nz), 6.5 + R.random() * 0.4, S['high'][0] + R.random() * (S['high'][1] - S['high'][0]), 6 + R.random() * 0.8); row.append((x, z))
    for x, z in row: mark(x, z, 5.5, keep)
    for x0, z0, x1, z1 in blocks:
        U, V = x1 - x0, z1 - z0; nu = max(2, round((U - 5) / 6.9)); eu, ev = 2.7 / U, 2.7 / V
        at = lambda u, v: bend(x0 + u * U, z0 + v * V)
        e = dist(*at(0.5, 0.5))
        if not -10 < e < SEEN - 8: continue
        if R.random() < S['park'] and e > 32:
            P = [at(u, v) for u, v in [(.13, .13), (.5, .1), (.87, .13), (.9, .5), (.87, .87), (.5, .9), (.13, .87), (.1, .5)]]
            if not any(taken(*p, keep) for p in P):
                for i in range(1, 7): g.tri(*[(p[0], -0.06, p[1]) for p in (P[0], P[i], P[i + 1])], rgb(S['grass']))
                for _ in range(9 if e < 90 else 4): tree(*at(0.2 + R.random() * 0.6, 0.2 + R.random() * 0.6))
                continue
        deep = min(0.36, 7 / V); nv = max(1, round((V - 5 - 2 * deep * V) / 6.9)); du, dv = (1 - 2 * eu) / nu, (1 - 2 * ev - 2 * deep) / nv; side = min(0.36, 7 / U)
        slots = [(eu + (q + 0.5) * du, v, du, deep) for q in range(nu) for v in (ev + deep / 2, 1 - ev - deep / 2)]
        if dv * V > 3.5: slots += [(u, ev + deep + (q + 0.5) * dv, side, dv) for q in range(nv) for u in (eu + side / 2, 1 - eu - side / 2)]
        if e < 80 and R.random() < 0.6:
            x, z = at(0.4 + R.random() * 0.2, 0.45 + R.random() * 0.1)
            if not taken(x, z, keep) and dist(x, z) > 24: tree(x, z, 0.8)
        for u, v, du, dv in slots:
            x, z = at(u, v); e = dist(x, z)
            if R.random() < 0.04 or taken(x, z, keep) or not 18.5 < e < SEEN - 8: continue
            a, b, c, f = at(u - du / 2, v), at(u + du / 2, v), at(u, v - dv / 2), at(u, v + dv / 2)
            home(x, z, -math.atan2(b[1] - a[1], b[0] - a[0]), math.dist(a, b) * 0.97, S['high'][0] + R.random() * (S['high'][1] - S['high'][0]), math.dist(c, f) * (0.85 + R.random() * 0.12))
    g.outward(np.array([0, -1e6, 0])).save(raw + 'around_ground.bin')
    for v in range(3): house(city, S, v, True).save(raw + f'around_house{v}.bin'); house(city, S, v, False).save(raw + f'around_far{v}.bin')
    D['around'] = {'roofs': S['roofs'], 'houses': homes}
    # ---- trees and lamps: those of the centre, and new ones out here
    for t, more in zip(D['trees'], trees): a = t['at']; t['at'] = [v for i in range(0, len(a), 16) if dist(a[i + 12], a[i + 14]) < -2.2 and not near_built(a[i + 12], a[i + 14]) for v in a[i:i + 16]] + more
    D['halos'] = [h for h in D['halos'] if dist(h[0], h[2]) < 0]
    for pts, o in [(avenue, 3.6)] + [(q, 2.6) for q in roads]:
        gone = 0
        for a, b in zip(pts, pts[1:]):
            gone += math.dist(a, b); e = dist(*b)
            if gone < 15 or e < 2 or e > 100: continue
            gone = 0; l = math.dist(a, b); k = 1 - e / 110; D['halos'].append([round(v, 3) for v in (b[0] - (b[1] - a[1]) / l * o, 2.8, b[1] + (b[0] - a[0]) / l * o, k, 0.462 * k, 0.112 * k, 3.0)])
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'houses', {k: len(v) // 7 for k, v in homes.items()}, 'trees', [len(t['at']) // 16 for t in D['trees']], 'halos', len(D['halos']), 'ground', len(g.v) // 3)

for c in sys.argv[1:] or STYLE: build(c)
