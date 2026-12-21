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
    v = np.concatenate(tris).reshape(-1); np.concatenate([[len(v) // 9], v]).astype(np.float32).tofile(f'tools/raw/{city}/plots.bin')
    if not any(q['name'] == 'plots' for q in data['statics']): data['statics'].append({'name': 'plots', 'cast': True})
    open(name, 'w', encoding='utf-8', newline='').write(json.dumps(data, ensure_ascii=False, separators=(',', ':')))
    print(city, len(all_), 'single houses,', len(fit), 'fit, triangles', len(v) // 27)

if __name__ == '__main__':
    for c in sys.argv[1:] or ['rome', 'paris', 'gastein', 'cairo', 'kyoto']: build(c)
