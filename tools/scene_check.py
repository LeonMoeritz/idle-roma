"""scene_check.py <dump> [names...]: things that stand inside houses, float or sink. The dump comes from: godot --path . -- shot=x.png check=<dump> look=5 run=0
   Names given after it (e.g. lights.res) are split into the spots where they stand inside houses."""
import sys, json, struct, numpy as np, collections
path = sys.argv[1]
names = json.load(open(path + '.json'))
raw = open(path, 'rb').read(); o = 0; things = []
for n in names:
    c = struct.unpack_from('<I', raw, o)[0]; o += 4
    t = np.frombuffer(raw, '<f4', c * 9, o).reshape(c, 3, 3); o += c * 36
    things.append((n, t))
G = 0.5; X0 = -400; N = 1600
def samples(t, step=0.35):
    """points spread over each triangle, about one per step^2"""
    a, b, c = t[:, 0], t[:, 1], t[:, 2]
    area = 0.5 * np.linalg.norm(np.cross(b - a, c - a), axis=1)
    k = np.clip(np.ceil(np.sqrt(area) / step).astype(int), 1, 40)
    out = [ (a + b + c) / 3 ]
    for kk in np.unique(k):
        sel = k == kk
        if kk < 2: continue
        A, B, C = a[sel], b[sel], c[sel]
        for i in range(kk + 1):
            for j in range(kk + 1 - i):
                u, v = i / kk, j / kk; w = 1 - u - v
                out.append(A * u + B * v + C * w)
    out.append(a); out.append(b); out.append(c)
    return np.concatenate(out)
def cells(p):
    i = ((p[:, 0] - X0) / G).astype(int); j = ((p[:, 2] - X0) / G).astype(int)
    ok = (i >= 0) & (j >= 0) & (i < N) & (j < N)
    return j * N + i, ok
top = np.full(N * N, -99.0); low = np.full(N * N, 99.0)
town = [t for n, t in things if n.startswith('town ')]
for t in town:
    p = samples(t); k, ok = cells(p)
    np.maximum.at(top, k[ok], p[ok, 1]); np.minimum.at(low, k[ok], p[ok, 1])
AIR = ('cloud', 'bird', 'balloon', 'plane', 'jet', 'chair', 'gondola')
rows = []
for n, t in things:
    if n.startswith('town ') or len(t) == 0: continue
    p = samples(t); k, ok = cells(p); p = p[ok]; k = k[ok]
    if len(p) == 0: continue
    lo, hi = p[:, 1].min(), p[:, 1].max(); mid = p.mean(0)
    built = top[k] > low[k] + 1.2          # a house or wall of the town stands on this cell
    inside = built & (p[:, 1] > low[k] + 0.4) & (p[:, 1] < top[k] - 0.4)
    frac = inside.mean()
    fp = np.unique(k)
    g = low[fp]; g = g[g < 50]
    ground = np.median(g) if len(g) else None
    flags = []
    if frac > 0.08 and inside.sum() > 20: flags.append('IN-TOWN %.0f%%' % (frac * 100))
    if ground is not None and not any(a in n for a in AIR):
        if lo - ground > 0.3 and hi - lo < 40: flags.append('FLOAT %.2fm' % (lo - ground))
        if hi < ground - 0.05: flags.append('SUNK')
    if flags:
        q = p[inside][0] if inside.any() else mid
        rows.append((n, mid, flags, q))
kind = collections.Counter(r[0].split(' #')[0] for r in rows)
print('things', len(things), 'flagged', len(rows), dict(kind))
for n, mid, flags, q in rows: print('%-40s at %7.1f %7.1f  %s  (e.g. %.1f %.1f %.1f)' % (n, mid[0], mid[2], ' '.join(flags), q[0], q[1], q[2]))

# where exactly, for merged meshes: groups of points inside houses
for n, t in things:
    if not any(s in n for s in sys.argv[2:]): continue
    p = samples(t); k, ok = cells(p); p = p[ok]; k = k[ok]
    built = top[k] > low[k] + 1.2
    inside = built & (p[:, 1] > low[k] + 0.4) & (p[:, 1] < top[k] - 0.4)
    q = p[inside]
    spots = collections.Counter(zip((q[:, 0] // 3 * 3).astype(int), (q[:, 2] // 3 * 3).astype(int)))
    print(n, 'spots', len(spots))
    for (x, z), c in spots.most_common(40): print('   %5d %5d  %d pts  town top %.1f' % (x, z, c, top[int((z + 1.5 - X0) / G) * N + int((x + 1.5 - X0) / G)]))
