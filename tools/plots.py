"""Puts houses on the plots where the city services used to have their stations, and takes the stations' lights away.
   Every house is a copy of one that already stands in the centre of the same city.
   python tools/plots.py [city ...]     run once after tools/export.js, before tools/outskirts.py. It writes
     tools/raw/<city>/plots.bin     the houses
     tools/raw/<city>/lamps.f32     the light of the town without the stations
     data/<city>.json               "plots" instead of "services", and "statics" with the new houses"""
import glob, json, math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, D = 8.3, 5.9          # the walking map keeps people off this much of every plot
GLOW = {'fire': '#ff7a5c', 'police': '#6f9dff', 'medic': '#ffd9d2', 'clean': '#7fe39a'}   # the lights of the stations

def linear(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return np.array([v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c])

def houses(city, data):
    """Buildings that stand alone: (triangles in their own frame with the front to +z, width, depth, height)"""
    roads = np.array([p[:2] for q in data['traffic']['paths'] for p in q['pts']]); out = []; K = 10
    for f in glob.glob(f'tools/raw/{city}/static*.bin'):
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9)
        if abs(v[:, :, [0, 2]]).max() > 130: continue                      # the open country
        hi = v[:, :, 1].max(1); lo = v[:, :, 1].min(1); mid = v[:, :, :3].mean(1)
        sel = np.where((hi > 0.3) & (lo > -0.3))[0]
        if not len(sel): continue
        img = Image.new('L', (260 * K, 200 * K)); ink = ImageDraw.Draw(img); at = lambda p: ((p[0] + 130) * K, (p[2] + 100) * K)
        for i in sel: ink.polygon([at(p) for p in v[i]], fill=255, outline=255)
        todo = np.asarray(img).copy() > 0; label = np.zeros(todo.shape, np.int32); n = 0
        for i in sel:
            a, b = (int(q) for q in at(mid[i]))
            if label[b, a]: continue
            n += 1; stack = [(b, a)]; label[b, a] = n
            while stack:
                y, x = stack.pop()
                for y2, x2 in ((y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)):
                    if 0 <= y2 < todo.shape[0] and 0 <= x2 < todo.shape[1] and todo[y2, x2] and not label[y2, x2]: label[y2, x2] = n; stack.append((y2, x2))
        of = np.array([label[int(at(mid[i])[1]), int(at(mid[i])[0])] for i in sel])
        for k in range(1, n + 1):
            t = v[sel[of == k]]
            if len(t) < 60 or (t[:, 0, 7] < 0).sum() < 8: continue      # a house has windows
            top = t[:, :, 1].max(); c = (t[:, :, [0, 2]].reshape(-1, 2).min(0) + t[:, :, [0, 2]].reshape(-1, 2).max(0)) / 2
            if not 2.4 < top < 9 or np.ptp(t[:, :, 0]) > 11 or np.ptp(t[:, :, 2]) > 11: continue
            # which way the walls run: long upright faces count most
            e1, e2 = t[:, 1, :3] - t[:, 0, :3], t[:, 2, :3] - t[:, 0, :3]; nn = np.cross(e1, e2); area = np.linalg.norm(nn, axis=1); up = abs(nn[:, 1]) < 0.02 * area + 1e-9
            if area[up].sum() < 15: continue
            a = np.arctan2(nn[up, 0], nn[up, 2]); s = (area[up] * np.exp(4j * a)).sum(); sure = abs(s) / area[up].sum(); ry = np.angle(s) / 4
            near = roads[np.hypot(*(roads - c).T).argmin()] - c; want = math.atan2(near[0], near[1]); ry += round((want - ry) / (math.pi / 2)) * math.pi / 2
            if sure < 0.7: continue
            co, si = math.cos(ry), math.sin(ry); q = t.copy(); x, z = t[:, :, 0] - c[0], t[:, :, 2] - c[1]
            q[:, :, 0] = x * co - z * si; q[:, :, 2] = x * si + z * co
            for ax in (0, 2): q[:, :, ax] -= (q[:, :, ax].min() + q[:, :, ax].max()) / 2
            out.append((q, float(np.ptp(q[:, :, 0])), float(np.ptp(q[:, :, 2])), float(top)))
    return out

def place(q, plot, x, z):
    co, si = math.cos(plot['ry']), math.sin(plot['ry']); t = q.copy(); a, b = q[:, :, 0] + x, q[:, :, 2] + z
    t[:, :, 0] = plot['x'] + a * co + b * si; t[:, :, 2] = plot['z'] - a * si + b * co
    return t

def box(a, b, c, y0, y1, d, col, glow=0.0):
    """A box from (a, y0, b) to (c, y1, d)"""
    P = [(x, y, z) for x in (a, c) for y in (y0, y1) for z in (b, d)]; k = [int(col[i:i + 2], 16) / 255 for i in (1, 3, 5)]; out = []
    for q in ((0, 1, 3, 2), (4, 6, 7, 5), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)): out += [[(*P[q[i]], *k, 0, glow, 0) for i in w] for w in ((0, 1, 2), (0, 2, 3))]
    return out

def terrace(w, d, col):
    """The tables of a cafe in front of its door, w wide and d deep: a wooden floor, parasols, flower boxes"""
    out = box(-w / 2, 0, w / 2, 0, 0.14, d, '#b98a5a'); white = '#fffaf0'; rgb = lambda h: [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    for k in (-1, 1):
        x, z = k * w * 0.27, d * 0.5
        out += box(x - .42, z - .42, x + .42, 0.78, 0.86, z + .42, white) + box(x - .06, z - .06, x + .06, 0.14, 2.3, z + .06, '#8a6242')
        for a, b in ((-.85, 0), (.85, 0), (0, -.85), (0, .85)): out += box(x + a - .2, z + b - .2, x + a + .2, 0.14, 0.52, z + b + .2, '#a5633a')
        for i in range(8):                              # the parasol, striped
            p = lambda j, r, y: (x + math.cos(j * math.pi / 4 + .39) * r, y, z + math.sin(j * math.pi / 4 + .39) * r); c = rgb(col if i % 2 else white)
            for q in ((p(i, 0, 2.75), p(i + 1, 1.3, 2.2), p(i, 1.3, 2.2)), (p(i, 1.3, 2.2), p(i + 1, 1.3, 2.2), p(i + 1, 1.3, 2.02)), (p(i, 1.3, 2.2), p(i + 1, 1.3, 2.02), p(i, 1.3, 2.02))): out.append([(*v, *c, 0, 0, 0) for v in q])
    for k in (-1, 1):
        x = k * (w / 2 - .45); out += box(x - .4, d - .32, x + .4, 0.14, 0.5, d - .04, '#8a5a38') + box(x - .36, d - .3, x + .36, 0.5, 0.68, d - .06, '#e2475c')
    return np.array(out, np.float32)

AROUND = [(0, 0), (1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)]      # a wall is only a line from above: its middle may fall beside it, and half of it was left standing

def pieces(v):
    """Which triangles of a model belong together, seen from above: lists of their numbers"""
    K = 8; sel = np.where((v[:, :, 1].max(1) > 0.055) & (abs(v[:, :, [0, 2]]).max((1, 2)) < 129))[0]; img = Image.new('L', (260 * K, 260 * K)); ink = ImageDraw.Draw(img); at = lambda p: (int((p[0] + 130) * K), int((p[2] + 130) * K))
    for i in sel: ink.polygon([at(p) for p in v[i]], fill=255, outline=255)
    left = Image.fromarray(np.where(np.asarray(img) > 0, -1, 0).astype(np.int32)); out = {}
    for i in sel:
        x, y = at(v[i, :, :3].mean(0)); a = next((p for p in ((x + i_, y + j_) for i_, j_ in AROUND) if 0 <= p[0] < 260 * K and 0 <= p[1] < 260 * K and left.getpixel(p) != 0), None)
        if a is None: continue
        c = left.getpixel(a)
        if c < 0: c = len(out) + 1; ImageDraw.floodfill(left, a, c)
        out.setdefault(c, []).append(i)
    return [np.array(q) for q in out.values()]

MORE = {'gastein': 40}       # houses on what is still open meadow inside the town

def infill(city, data, all_, tris):
    """Looks for open ground and builds on it, closest to the streets and the railway first. Every fourth house is a cafe."""
    K = 4; size = 200; R = random.Random(12); img = Image.new('L', (size * K, size * K)); ink = ImageDraw.Draw(img); px = lambda x, z: ((x + size / 2) * K, (z + size / 2) * K)
    def block(x, z, ry, w, d): c, s = math.cos(ry), math.sin(ry); ink.polygon([px(x + a * c + b * s, z - a * s + b * c) for a, b in ((-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2))], fill=255)
    roads = [p[:2] for q in data['traffic']['paths'] for p in q['pts']]; soft = []
    dot = lambda x, z, r: ink.ellipse([*px(x - r, z - r), *px(x + r, z + r)], fill=255)
    for f in glob.glob(f'tools/raw/{city}/static*.bin'):
        v = np.fromfile(f, np.float32)[1:].reshape(-1, 3, 9); hi, lo = v[:, :, 1].max(1), v[:, :, 1].min(1); far = abs(v[:, :, 0]).max() > 250
        if not far:                                     # flower beds, benches, bushes: a house may take their place, but they go as a whole
            for q in pieces(v):
                a, b = v[q][:, :, [0, 2]].min((0, 1)), v[q][:, :, [0, 2]].max((0, 1)); c = (a + b) / 2
                if 1.25 < max(b - a) < 7.5 and v[q][:, :, 1].max() < 6 and (v[q][:, 0, 7] < 0).sum() < 4 and np.hypot(*(np.array(roads) - c).T).min() > 5.4 and math.hypot(c[0] + 45, c[1] + 9) > 17:
                    k_ = v[:, 0, 3:6]; under = (hi < 0.17) & (hi > 0.0) & ~((k_[:, 1] > k_[:, 0] * 1.05) & (k_[:, 1] > k_[:, 2] * 1.3)) & (v[:, :, [0, 2]].min(1) > a - .9).all(1) & (v[:, :, [0, 2]].max(1) < b + .9).all(1); q = np.union1d(q, np.where(under)[0]); soft.append((f, q, a, b)); hi[q] = 0
        for q in v[(hi > 0.085) & (lo < 3) & (abs(v[:, :, [0, 2]]).max((1, 2)) < 99) & (~far | (hi < 0.2))]: ink.polygon([px(p[0], p[2]) for p in q], fill=255, outline=255)
    for q in tris:
        for p in q: ink.polygon([px(a[0], a[2]) for a in p], fill=255)
    for q in data['sites'].values():
        block(q['x'], q['z'], q['ry'], q['w'] + 6, q['d'] + 6)
        for p in q.get('slots', []): dot(p[0], p[1], 1.2)
    q = next(q for q in data['sites'].values() if q.get('mount')); s, c = math.sin(q['ry']), math.cos(q['ry']); block(q['x'] - 48 * s - 5 * c, q['z'] - 48 * c + 5 * s, q['ry'], 68, 88)   # as in tools/outskirts.py
    for id, back, w, d in (('steg', 34, 74, 56), ('stollen', 13, 24, 16), ('therme', 20, 30, 26)): q = data['sites'][id]; block(q['x'] - back * math.sin(q['ry']), q['z'] - back * math.cos(q['ry']), q['ry'], w, d)
    for q in data['transit']: block(q['cx'], q['cz'], q['ry'], q['w'] + 5, q['d'] + 6)
    x = data['transit'][0]['line']['x']; block(x, 0, 0, 6.0, 190); falls = next(q for q in data['transit'] if q['id'] == 'falls'); dot(falls['x'], falls['z'], 22); block(27, -68, 0, 46, 56); block(42, -44, 0, 20, 11)      # and the mountain behind them: hillock() in tools/outskirts.py
    r = data['extras']['river']; z0, z1, reach = r['mouth']; z = (z0 + z1) / 2; dot(r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']) + r['half'] + reach / 2, z, (z1 - z0) / 2 + reach / 2)      # the stream and its mouth stay in sight
    for p in roads: dot(*p, 4.3)
    for w in data['ways'].values():
        for q in w:
            for a, b in zip(q[::2], q[1::2]): dot(a, b, 1.0)
    for z in np.arange(-90, 90, 1): r = data['extras']['river']; dot(r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq']), z, 6.2)
    busy = np.array(img) > 0; X, Z = np.meshgrid((np.arange(size * K) + .5) / K - size / 2, (np.arange(size * K) + .5) / K - size / 2); m = data['map']
    busy |= (abs((X - m['x']) / m['a']) ** m['p'] + abs((Z - m['z']) / m['b']) ** m['p']) > np.where((abs(X - x) < 22) & (Z > 0), 1.45, 1.1)
    small = lambda h, k: (h[0] * np.array([k, k, k] + [1] * 6, np.float32), h[1] * k, h[2] * k, h[3] * k); fine = [h for h in all_ if h[1] <= 8.3 and h[2] <= 7.4 and h[3] < 8 and h[1] / h[2] > 0.7]
    roads = np.array(roads); kinds = fine + [small(h, k) for k in (0.82, 0.72) for h in fine if h[3] < 6.2]; made = []; near_ = lambda x, z: np.hypot(roads[:, 0] - x, roads[:, 1] - z)
    spots = [(x, z) for x in np.arange(-74, 73, 0.5) for z in np.arange(-60, 69, 1.0)]; gone = []; far_ = {p: min(near_(*p).min() - 7, abs(p[0] - x) - 14) for p in spots}; spots.sort(key=lambda p: far_[p] + R.random() * 5); used = {}; last = None
    north, south = data['transit'][0]['line']['portals']; inside = []      # behind the mouths of the railway tunnel is the mountain: a house there looks out of the rock with its roof only
    for px_, pz in spots:
        if len(made) >= MORE[city]: break
        cafe = len(made) % 4 == 1; order = sorted(range(len(kinds)), key=lambda i: used.get(i, 0) * 3 + (i == last) * 5 + (i >= len(fine)) * 2 + R.random() * 3)[:14]; e = near_(px_, pz); to = roads[e.argmin()]
        ry = math.atan2(to[0] - px_, to[1] - pz) if e.min() < 17 else (math.pi / 2 if px_ < x else -math.pi / 2)      # towards the street, or the railway
        side = math.pi / 2 if px_ < x else -math.pi / 2
        for i, ry in [(i, ry) for i in order] + [(i, side) for i in order if abs(px_ - x) < 14]:
            h = kinds[i]; w, d = h[1], h[2] + (3.3 if cafe else 0); u, v = np.meshgrid(np.arange(-w / 2 - .3, w / 2 + .31, .25), np.arange(-d / 2 - .3, d / 2 + .31, .25)); c, s = math.cos(ry), math.sin(ry)
            i_, j_ = (((px_ + u * c + v * s) + size / 2) * K).astype(int), (((pz - u * s + v * c) + size / 2) * K).astype(int)
            if busy[j_, i_].any(): continue
            plot = {'x': round(float(px_), 3), 'z': round(float(pz), 3), 'ry': round(ry, 3), 'w': round(w, 2), 'd': round(d, 2), 'more': 2 if cafe else 1}; made.append(plot); used[i] = used.get(i, 0) + 1; last = i
            tris.append(place(h[0], plot, 0, -(d - h[2]) / 2)); reach = math.hypot(w, d) / 2 + .3
            for q in list(soft):                        # what has to go for it
                x_, z_ = np.meshgrid(np.linspace(q[2][0], q[3][0], 5) - px_, np.linspace(q[2][1], q[3][1], 5) - pz)
                if ((abs(x_ * c - z_ * s) < w / 2 + .5) & (abs(x_ * s + z_ * c) < d / 2 + .5)).any(): gone.append(q); soft = [o for o in soft if o is not q]
            if cafe: tris.append(place(terrace(w - 0.6, 3.2, R.choice(('#e2475c', '#2f9e8f', '#f0a52e'))), plot, 0, d / 2 - 3.3))
            if abs(px_ - x) < 22 and not north - 2 < pz < south + 2: inside.append(plot); del tris[-2 if cafe else -1:]      # chosen, but not built: so all the others stay where they are
            q = Image.fromarray(busy); ImageDraw.Draw(q).polygon([px(px_ + a * c + b * s, pz - a * s + b * c) for a, b in ((-w / 2 - 1, -d / 2 - .8), (w / 2 + 1, -d / 2 - .8), (w / 2 + 1, d / 2 + .8), (-w / 2 - 1, d / 2 + .8))], fill=1); busy = np.array(q)
            break
    made = [p for p in made if p not in inside]
    for f in glob.glob(f'tools/raw/{city}/static*.bin'): np.array([i for q in gone if q[0] == f for i in q[1]], np.int32).tofile(f[:-4] + '.gone')
    print(city, len(gone), 'small things make room; more houses', len(made), [(p['x'], p['z'], p['more']) for p in made]); data['plots'] += made
    for q in data['trees']:                             # their trees make room
        a = q['at']; q['at'] = [v for i in range(0, len(a), 16) if q['name'].startswith('around_') or not any(math.hypot(a[i + 12] - p['x'], a[i + 14] - p['z']) < math.hypot(p['w'], p['d']) / 2 + 0.8 for p in made) for v in a[i:i + 16]]

def homes(city):
    """All houses of the town: for every file the numbers of their triangles, and those triangles"""
    for f in sorted(glob.glob(f'tools/raw/{city}/static*.homes') + glob.glob(f'tools/raw/{city}/plots.homes')):
        h = np.fromfile(f, np.float32).reshape(-1, 4)
        if len(h): v = np.fromfile(f[:-6] + '.bin', np.float32)[1:].reshape(-1, 3, 9); yield f[:-6] + '.bin', np.concatenate([np.arange(int(a), int(b)) for a, b in h[:, :2]]), v

def apart(city):
    """Houses that stand on their own, not in rows: where the eaves of two run into each other both become a little smaller, until they are clear; so does one that stands on the pavement of a street. Before the ground is made."""
    from shapely import LineString, MultiPoint, affinity, unary_union
    street = unary_union([LineString([p[:2] for p in e['pts']]).buffer(1.92 + 1.1 + e.get('wide', 0)) for e in json.load(open(f'tools/raw/{city}/town.json'))['edges'] if len(e['pts']) > 1])
    of = {}; H = []
    for f in sorted(glob.glob(f'tools/raw/{city}/static*.homes')):
        of[f[:-6]] = q = np.fromfile(f[:-6] + '.bin', np.float32); v = q[1:].reshape(-1, 3, 9)
        for a, b, x, z in np.fromfile(f, np.float32).reshape(-1, 4): H.append([f[:-6], int(a), int(b), float(x), float(z), MultiPoint(v[int(a):int(b)][:, :, [0, 2]].reshape(-1, 2)).convex_hull, 1.0])
    now = lambda h, room=0.08: affinity.scale(h[5], h[6], h[6], origin=(h[3], h[4])).buffer(room)      # wall to wall in a row is no overlap
    for _ in range(16):
        tight = {i for i in range(len(H)) for j in range(len(H)) if i != j and math.hypot(H[i][3] - H[j][3], H[i][4] - H[j][4]) < 14 and now(H[i], 0.01).intersects(now(H[j], 0.01))} | {i for i in range(len(H)) if H[i][6] > 0.8 and now(H[i]).intersects(street)}
        if not tight: break
        for i in tight: H[i][6] -= 0.015
    for h in H:
        if (much := now(h).intersection(street).area) > 0.3: print(city, 'house on the pavement', round(h[3], 1), round(h[4], 1), round(much, 1), 'square metres')
    for name, a, b, x, z, _, k in H:
        if k < 1: v = of[name][1:].reshape(-1, 3, 9)[a:b]; v[:, :, 0] = x + (v[:, :, 0] - x) * k; v[:, :, 1] *= k; v[:, :, 2] = z + (v[:, :, 2] - z) * k
    for name, q in of.items(): q.tofile(name + '.bin')
    print(city, sum(h[6] < 1 for h in H), 'houses a little smaller, the most', round(min(h[6] for h in H), 2), '; still touching', len(tight))

def raster(tris, K=5, size=260):
    img = Image.new('L', (size * K, size * K)); ink = ImageDraw.Draw(img)
    for t in tris: ink.polygon([((p[0] + size / 2) * K, (p[2] + size / 2) * K) for p in t], fill=255, outline=255)
    return np.asarray(img) > 0

def single(t, house):
    """Out of a heap of things that touch each other: the ones that stand in a house, with all that hangs on them"""
    from scipy.sparse import coo_matrix
    from scipy.sparse.csgraph import connected_components
    n = len(t); ids = np.unique(np.round(t[:, :, :3].reshape(-1, 3) * 100).astype(int), axis=0, return_inverse=True)[1].reshape(-1)
    of = connected_components(coo_matrix((np.ones(n * 3), (np.repeat(np.arange(n), 3), n + ids)), shape=(n + ids.max() + 1,) * 2), directed=False)[1][:n]
    parts = [np.where(of == k)[0] for k in np.unique(of)]; q = [t[k][:, :, :3].reshape(-1, 3) for k in parts]; lo = np.array([v.min(0) for v in q]); hi = np.array([v.max(0) for v in q])
    for i, k in enumerate(parts):
        if (hi - lo)[i, [0, 2]].max() > 5 or hi[i, 1] < 0.3 or (raster(t[k]) & house).sum() <= 4: continue
        mid = (lo[i] + hi[i]) / 2          # its trunk reaches the ground; what is above that trunk belongs to it
        yield np.concatenate([parts[j] for j in range(len(parts)) if (hi - lo)[j, [0, 2]].max() < 5 and (lo[j, [0, 2]] < mid[[0, 2]] + .5).all() and (hi[j, [0, 2]] > mid[[0, 2]] - .5).all()])

def room(city):
    """The trees, beds and market stalls were planted before the houses: whatever a house stands in goes, as a whole"""
    of = {f: (i, v) for f, i, v in homes(city)}
    if not of: return
    T = np.concatenate([v[i] for i, v in of.values()]); house = raster(T[T[:, :, 1].max(1) > 0.3]); n = 0
    for f in sorted(glob.glob(f'tools/raw/{city}/static*.bin')):
        q = np.fromfile(f, np.float32); v = q[1:].reshape(-1, 3, 9); w = v.copy()
        if abs(v[:, :, 0]).max(initial=0) > 250 or not len(v): continue
        if f in of: w[of[f][0], :, 1] = 0
        out = []
        for p in pieces(w):
            t = w[p]; size = np.ptp(t[:, :, [0, 2]].reshape(-1, 2), 0).max()
            tall = t[:, :, 1].max(1) > 0.3
            if not tall.any() or (raster(t[tall]) & house).sum() <= 4: continue
            if size < 9: out.append(p)
            else: out += [p[k] for k in single(t, house)]     # trees that touch each other: only the one in the house
        if out: out = [np.unique(np.concatenate(out))]; v[out[0]] = v[out[0]][:, :1]; q.tofile(f); n += len(out)
    print(city, n, 'trees, beds and stalls make room for houses')

def build(city):
    name = f'data/{city}.json'; data = json.load(open(name, encoding='utf-8')); R = random.Random(5)
    if 'services' in data:      # fresh from the exporter
        L = data['lamps']; path = f'tools/raw/{city}/lamps.f32'; light = np.fromfile(path, np.float32).reshape(L['h'], L['w'], 3)
        X, Z = np.meshgrid(L['x0'] + (np.arange(L['w']) + 0.5) * L['S'], L['z0'] + (np.arange(L['h']) + 0.5) * L['S'])
        for id, q in data['services'].items():
            x, z = q['x'] + q['n'][0] * 3.6, q['z'] + q['n'][1] * 3.6; k = 1 - ((X - x) ** 2 + (Z - z) ** 2) / (3.6 + 3.1 * 1.15) ** 2
            light = light - (np.where(k > 0, k * k, 0) * 0.95 * 1.15)[:, :, None] * linear(GLOW[id])
            before = len(data['halos']); data['halos'] = [h for h in data['halos'] if not (abs(h[0] - x) < 0.02 and abs(h[2] - z) < 0.02 and h[6] == 3.91)]
            assert before - len(data['halos']) == 1, (city, id)
        assert light.min() > -0.01, light.min()
        np.maximum(light, 0).astype(np.float32).tofile(path)
        data['plots'] = [{k: q[k] for k in ('x', 'z', 'ry')} for q in data.pop('services').values()]
    data['plots'] = [p for p in data['plots'] if not p.get('more')]
    all_ = houses(city, data); fit = [h for h in all_ if h[2] <= D + 0.5 and h[1] <= W]; tris = []; used = set()
    for plot in data['plots']:
        best = None                                                         # one house or two side by side: fill the plot as well as possible
        for i, a in enumerate(fit):
            for j, b in [(-1, None)] + list(enumerate(fit)):
                w = a[1] + (b[1] + 0.25 if b else 0)
                if j == i or w > W + 0.2: continue
                score = (a[1] * a[2] + (b[1] * b[2] if b else 0)) - 9 * ((i in used) + (j in used)) + R.random() * 6
                if not best or score > best[0]: best = (score, i, j, w)
        _, i, j, w = best; used |= {i, j}; a = fit[i]
        front = lambda h: min(0.25, (D - h[2]) / 2) + (D - h[2]) / 2 - 0.25 if h[2] < D else 0     # close to the street
        tris.append(place(a[0], plot, -w / 2 + a[1] / 2, front(a)))
        if j >= 0: b = fit[j]; tris.append(place(b[0], plot, w / 2 - b[1] / 2, front(b)))
        print(city, 'plot', round(plot['x']), round(plot['z']), [[round(q, 1) for q in fit[k][1:]] for k in (i, j) if k >= 0])
    if city in MORE: infill(city, data, all_, tris)
    v = np.concatenate(tris).reshape(-1); np.concatenate([[len(v) // 9], v]).astype(np.float32).tofile(f'tools/raw/{city}/plots.bin')
    if not any(q['name'] == 'plots' for q in data['statics']): data['statics'].append({'name': 'plots', 'cast': True})
    open(name, 'w', encoding='utf-8', newline='').write(json.dumps(data, ensure_ascii=False, separators=(',', ':')))
    print(city, len(all_), 'single houses,', len(fit), 'fit, triangles', len(v) // 27)

if __name__ == '__main__':
    if sys.argv[1:2] == ['apart']: [apart(c) for c in sys.argv[2:]]
    elif sys.argv[1:2] == ['room']: [room(c) for c in sys.argv[2:]]      # once all houses stand (exportPlots)
    else:
        for c in sys.argv[1:] or ['rome', 'paris', 'gastein', 'cairo', 'kyoto', 'berlin', 'shanghai']: build(c)
