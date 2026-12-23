"""How high the city lies: Bad Gastein is built into a mountain, everything else is flat.

    python3 tools/relief.py field gastein            works out the height of the ground (the last step but the tiles, see PORTING.md)
    python3 tools/relief.py raise gastein <folder>   lays the meshes that tools/raise_models.gd put there onto it

The game itself, and every other tool, knows only the flat city: ways, streets and queues do not change. The height is added when something
is drawn: here for what stands still, in shaders/lowpoly.gdshaderinc for what moves, and by Game.rise() for what a script puts somewhere.
The ground is a net of triangles, S metres wide, and exactly flat in each of them: so a street, its markings and its pavement still
lie on each other as they did, once they are cut along that net."""
import json, math, sys, os
import numpy as np
from scipy import sparse
from scipy.sparse.linalg import spsolve
from scipy.spatial import cKDTree
from scipy.sparse.csgraph import connected_components

S, HALF = 4, 200                 # metres between two knots of the net, and how far it goes
N = 2 * HALF // S + 1
# Metres above the river at the corners of the streets (gasteinPlan() in tools/web/js/gastein.js), in between it rises evenly
NODES = {'gastein': {'gateN': 6, 'bE1': 5.2, 'bW1': 5.2, 'falls': 6.6, 'n1': 6.6, 'stollen': 10, 'hirt': 7, 'se': 5, 'gN': 4.6, 'gE': 4.6, 'gW': 3.8, 'gS': 3.8, 'bE2': 3, 'bW2': 3,
                     'bE3': 1.2, 'bW3': 1.2, 'mid': 2.2, 'inn': 3.2, 'w1': 4, 'ski': 10, 'termini': 11.2, 'therme': 7.4, 'steg': 6.4}}
SITES = {'gastein': {'termini': 12, 'ski': 10, 'stollen': 10.4, 'hirt': 7.8, 'therme': 8.4, 'steg': 7, 'falls': 6.6, 'parking': 2.4}}

VIA = {'gastein': {('termini', 'therme'): (0.27, 9)}}      # on the way from a to b: how far, and how high it is there

# Houses of its own that stand higher or lower than the ground would be there: x, z, half width, half depth, how high
SPOTS = {'gastein': [(18.8, -9.6, 3, 3, 3.4), (23, -14.6, 2.6, 2.2, 4), (8.5, -19.5, 2, 1.8, 5), (14, -12, 2.4, 1.4, 2.6), (17.6, -14.4, 1.2, 0.8, 2.8), (36.4, -13.8, 5, 3.6, 5.8), (37, -4, 5.6, 2.3, 5.2), (43, -33.8, 5.2, 2.8, 8), (31, -41.6, 2.4, 2.3, 8.8), (38, -42.2, 2.6, 2.3, 9.4), (31.8, -50, 2.7, 2.4, 11.6), (39.4, -50.2, 2.7, 2.4, 12),
                      (12.4, -37.2, 2.6, 2.4, 6.6), (12.3, -45.4, 2.4, 2.3, 8.8), (12.8, -53.4, 2.5, 2.5, 11)]}
STEP = 2.6                       # where nobody walks the slopes are not even but made of terraces, so high, with rock in between
ROCK = [(0.545, 0.565, 0.60), (0.60, 0.615, 0.645), (0.49, 0.51, 0.55), (0.565, 0.575, 0.585)]

def load(city): return json.load(open(f'data/{city}.json', encoding='utf-8'))

def corners(x, z):
    """The three knots around a spot and how much each of them counts."""
    x, z = (np.clip((np.asarray(v, float) + HALF) / S, 0, N - 1.001) for v in (x, z)); i, j = np.floor(x).astype(int), np.floor(z).astype(int); u, v = x - i, z - j; up = u + v > 1
    return (np.stack([np.where(up, (j + 1) * N + i + 1, j * N + i), j * N + i + 1, (j + 1) * N + i], -1),
            np.stack([np.where(up, u + v - 1, 1 - u - v), np.where(up, 1 - v, u), np.where(up, 1 - u, v)], -1))

def field(city):
    D = load(city); rows, want, much = [], [], []
    def hold(x, z, y, w):
        for a, b in zip(np.atleast_1d(x), np.atleast_1d(z)): rows.append((float(a), float(b))); want.append(y); much.append(w)
    for q in D['traffic']['paths']:
        a, b = q.get('a'), q.get('b')
        if a not in NODES[city]: continue
        P = np.array([p[:2] for p in q['pts']]); way = np.r_[0, np.hypot(*np.diff(P, axis=0).T).cumsum()]; ha = NODES[city][a]; hb = NODES[city].get(b, ha)
        n = max(2, int(way[-1] / 1.5)); t = np.linspace(0, way[-1], n); X, Z = np.interp(t, way, P[:, 0]), np.interp(t, way, P[:, 1]); f = np.gradient(X), np.gradient(Z); l = np.hypot(*f)
        # a street is level from kerb to kerb, and at its ends, where others meet it
        run = np.clip((t - 2.5) / max(1, way[-1] - 5), 0, 1)
        for o in (-4, 0, 4):
            for x, z, y in zip(X - f[1] / l * o, Z + f[0] / l * o, np.interp(run, *zip((0, ha), *([VIA[city][a, b]] if (a, b) in VIA[city] else [(1 - VIA[city][b, a][0], VIA[city][b, a][1])] if (b, a) in VIA[city] else []), (1, hb)))): hold(x, z, y, 12 if o else 20)
    def flat(x, z, ry, a0, a1, b0, b1, y, w=60):
        c, s = math.cos(ry), math.sin(ry); A, B = np.meshgrid(np.arange(a0, a1 + 0.1, 2), np.arange(b0, b1 + 0.1, 2)); hold((x + A * c + B * s).ravel(), (z - A * s + B * c).ravel(), y, w)
    here = {**D['sites'], **{q['id']: q for q in D['transit']}}
    for id, y in SITES[city].items():
        q = here[id]; m = 3; flat(q['x'], q['z'], q['ry'], -q['w'] / 2 - m, q['w'] / 2 + m, -q['d'] / 2 - m, q['d'] / 2 + m, y)
        for i in range(0, len(q.get('slots', []))): hold(*q['slots'][i][:2], y, 30)
    # what a mountain has on it was made for one height: the ski runs, the falls, the railway, the bridge between two peaks, the tunnel
    for x, z, a, b, y in SPOTS[city]: flat(x, z, 0, -a, a, -b, b, y, 40)
    q = here['ski']; [flat(q['x'], q['z'], q['ry'], -29 - b * 0.4, 22 + b * 0.3, -4 - b, -4 - b, SITES[city]['ski']) for b in range(0, 125, 2)]
    q = here['falls']; flat(q['x'], q['z'], q['ry'], -6.5, 6.5, -90, 10, SITES[city]['falls'])
    q = here['steg']; flat(q['x'], q['z'], q['ry'], -44, 18, -60, -2, SITES[city]['steg'])
    q = here['therme']; flat(q['x'], q['z'], q['ry'], -13, 13, -13, 0, SITES[city]['therme'])
    l = here['termini']['line']; flat(l['x'], 0, 0, -6, 6, l['portals'][0] - 8, l['portals'][1] + 8, SITES[city]['termini'])
    # as even as it can be in between
    n = N * N; at = np.arange(n).reshape(N, N); E = [(at[:, :-1].ravel(), at[:, 1:].ravel()), (at[:-1].ravel(), at[1:].ravel())]
    G = sparse.vstack([sparse.csr_matrix((np.r_[np.ones(len(a)), -np.ones(len(a))], (np.r_[np.arange(len(a))] * 2 if False else np.r_[np.arange(len(a)), np.arange(len(a))], np.r_[a, b])), (len(a), n)) for a, b in E])
    L = G.T @ G; rows = np.array(rows); k, w = corners(rows[:, 0], rows[:, 1]); much = np.array(much, float); C = sparse.csr_matrix((w.ravel(), (np.repeat(np.arange(len(rows)), 3), k.ravel())), (len(rows), n)); W = sparse.diags(much)
    A = L * 0.25 + L @ L * 0.6 + C.T @ W @ C + sparse.identity(n) * 1e-7; h = spsolve(A.tocsc(), C.T @ (much * np.array(want))); h = np.clip(h, 0, None)
    g = D['grid']; walk = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:g['W'] * g['H']].reshape(g['H'], g['W']); j, i = np.nonzero(walk[::4, ::4]); still = cKDTree(np.r_[np.c_[g['X0'] + i * 4 * g['S'], g['Z0'] + j * 4 * g['S']], rows[much > 2.5]])
    X, Z = np.meshgrid(np.arange(N) * S - HALF, np.arange(N) * S - HALF); m = D['map']; e = (np.abs((X - m['x']) / m['a']) ** m['p'] + np.abs((Z - m['z']) / m['b']) ** m['p']) ** (1 / m['p']); d = still.query(np.c_[X.ravel(), Z.ravel()])[0]
    free = np.clip((d - 2.2) / 2, 0, 1) * np.clip((1.12 - e.ravel()) / 0.12, 0, 1); f = h / STEP % 1; u = np.clip((f - 0.36) / 0.28, 0, 1); h = h + STEP * (u * u * (3 - 2 * u) - f) * free
    for y in set(SITES[city].values()): h[np.abs(h - y) < 0.06] = y        # level is level
    off = np.abs(C @ h - np.array(want)); print(city, 'height of the ground', round(h.min(), 1), 'to', round(h.max(), 1), 'm; off by more than 0.5 m at', int((off > 0.5).sum()), 'of', len(off), 'spots; steepest street',
        round(max(abs(np.diff(rise(h, *np.array([p[:2] for p in q['pts']]).T)) / np.maximum(1, np.hypot(*np.diff(np.array([p[:2] for p in q['pts']]), axis=0).T))).max() for q in D['traffic']['paths'] if q.get('a') in NODES[city]) * 100), '%')
    (np.round(h * 100).astype('<u2')).tofile(f'data/{city}_rise.bin'); D['rise'] = {'S': S, 'half': HALF, 'n': N}
    q = D['relief']; m = q['S']; X, Z = np.meshgrid(q['at'] + (np.arange(q['n']) + 0.5) * m, q['at'] + (np.arange(q['n']) + 0.5) * m); up = np.ceil(rise(h, X, Z)).astype(int).ravel()
    keep = f'tools/raw/{city}/relief.json'                   # as it was on the flat city, for when this runs again without the steps before it
    if q.get('up'): q.update(json.load(open(keep)))
    else: json.dump({'land': q['land'], 'tops': q['tops']}, open(keep, 'w'))
    q['up'] = 1; q['land'], q['tops'] = ((np.array(q[k]) + up).tolist() for k in ('land', 'tops'))
    open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))

def rise(h, x, z): k, w = corners(x, z); return (h[k] * w).sum(-1)

def cut(T, h, spare, all_=None):
    """Triangles [n, 3, 12 or more] cut along the net, where the ground bends under them by more than "spare" metres, and not far out in the mountains. all_: which of them always, so that
    thin layers (the banks of the river, the roads) keep lying on each other."""
    bary = np.array([(a, b, 6 - a - b) for a in range(7) for b in range(7 - a)]) / 6
    def even(T): P = np.einsum('qk,nkc->nqc', bary, T[:, :, [0, 2]]); m = T[:, :, [0, 2]].mean(1); return (np.abs(rise(h, P[..., 0], P[..., 1]) - rise(h, T[:, :, 0], T[:, :, 2]) @ bary.T).max(1) < (spare if all_ is None else np.where(all_(T), 1e-4, spare))) & (np.ptp(T[:, :, [0, 2]], axis=1).max(1) < 9) | ((np.abs(m[:, 0]) > 112) | (np.abs(m[:, 1]) > 92)) & (~all_(T) | (np.abs(m) > 190).any(1) if all_ else True)
    left = []
    for f in (lambda p: p[..., 0], lambda p: p[..., 2], lambda p: p[..., 0] + p[..., 2]):
        done = []
        while len(T):
            ok = even(T); left.append(T[ok]); T = T[~ok]
            if not len(T): break
            d = f(T) / S; lo, hi = d.min(1), d.max(1); line = np.floor((lo + hi) / 2 + 0.5); near = np.where((line > lo + 1e-4) & (line < hi - 1e-4), line, np.where(np.ceil(lo + 1e-4) < hi - 1e-4, np.ceil(lo + 1e-4), np.nan)); ok = np.isnan(near)
            done.append(T[ok]); T, d, near = T[~ok], d[~ok], near[~ok]
            if not len(T): break
            e = d - near[:, None]; e[np.abs(e) < 1e-4] = 0; side = np.sign(e)
            # turn each so that corner 0 is the one alone on its side
            alone = np.array([np.where((side[:, i] != 0) & (side[:, (i + 1) % 3] != side[:, i]) & (side[:, (i + 2) % 3] != side[:, i]), 1, 0) for i in range(3)]).argmax(0); o = (alone[:, None] + np.arange(3)) % 3; r = np.arange(len(T))[:, None]; T, e = T[r, o], e[r, o]
            mix = lambda i: T[:, 0] + (T[:, i] - T[:, 0]) * (e[:, 0] / np.where(e[:, 0] == e[:, i], 1, e[:, 0] - e[:, i]))[:, None]
            a, b = mix(1), mix(2); new = np.concatenate([np.stack([T[:, 0], a, b], 1), np.stack([a, T[:, 1], T[:, 2]], 1), np.stack([a, T[:, 2], b], 1)])
            area = np.linalg.norm(np.cross(new[:, 1, :3] - new[:, 0, :3], new[:, 2, :3] - new[:, 0, :3]), axis=1); T = new[area > 1e-7]
        T = np.concatenate(done) if done else T
    return np.concatenate([*left, T])

def raise_(city, folder):
    D = load(city); h = np.fromfile(f'data/{city}_rise.bin', '<u2') / 100; r = D['extras']['river']; off = lambda p: np.abs(p[..., 0] - r['x'] - r['amp'] * np.sin((p[..., 2] + r['phase']) * r['freq']))
    names = [q['name'] for q in D['statics']] + ['around_ground'] + [n for n in ('cafes', 'gelato', 'lights', 'bus_stops') if os.path.exists(f'{folder}/{n}.bin')]
    M = [np.fromfile(f'{folder}/{n}.bin', '<f4').reshape(-1, 3, 14).astype(float) for n in names]; T = np.concatenate(M); whose = np.repeat(np.arange(len(M)), [len(m) for m in M])      # place 3, normal 3, colour 4, uv 2, uv2 2
    # the stripes of the old crossings, and the dashes where new ones are: Roads.strip() takes them off in the flat cities
    st = json.load(open(f'data/{city}_streets.json', encoding='utf-8')); st = {**D, **st}; old_, new_ = np.array(st.get('bare', [])).reshape(-1, 2), np.array([(q['x'], q['z']) for q in st.get('crossings', [])]).reshape(-1, 2)
    y, m = T[:, :, 1], T[:, :, [0, 2]].mean(1); f = np.flatnonzero((y.min(1) > 0.1373) & (y.max(1) < 0.19) & (np.ptp(y, axis=1) < 0.001)); near = lambda P, r=2: (np.hypot(m[f][:, None, 0] - P[None, :, 0], m[f][:, None, 1] - P[None, :, 1]) < r).any(1) if len(P) else np.zeros(len(f), bool)
    gone = f[near(new_) | near(old_, 2.8) & (T[f][:, 0, 8] > 0.9)]; T, whose = np.delete(T, gone, 0), np.delete(whose, gone)
    # what belongs together
    key = np.round(T[:, :, :3] * 50).astype(np.int64).reshape(-1, 3); _, v = np.unique(key, axis=0, return_inverse=True); v = v.reshape(-1, 3)
    _, part = connected_components(sparse.csr_matrix((np.ones(2 * len(v)), (np.r_[v[:, 0], v[:, 1]], np.r_[v[:, 1], v[:, 2]])), (v.max() + 1,) * 2), directed=False); part = part[v[:, 0]]; _, part = np.unique(part, return_inverse=True); n = part.max() + 1
    lo, hi = np.full((n, 3), 1e9), np.full((n, 3), -1e9); np.minimum.at(lo, part, T[:, :, :3].min(1)); np.maximum.at(hi, part, T[:, :, :3].max(1)); size = hi - lo; long_ = np.maximum(size[:, 0], size[:, 2])
    lies = (lo[:, 1] < 0.3) & ((size[:, 1] < 0.36) | (long_ > 24) | (size[:, 1] < 1.45) & (long_ > 7))
    # the rest stands: small things go with the big one they are part of
    stand = np.flatnonzero(~lies); stand = stand[np.argsort(-(size[stand, 0] * size[stand, 2] * (0.5 + np.minimum(size[stand, 1], 6))))]; lift = np.zeros(n); boss = []; of = np.full(n, -1)
    B0, B1 = np.zeros((len(stand), 3)), np.zeros((len(stand), 3))
    for i in stand:
        a, b = lo[i], hi[i]; m = len(boss)
        if m:
            w = np.minimum(b[[0, 2]] + 0.35, B1[:m][:, [0, 2]]) - np.maximum(a[[0, 2]] - 0.35, B0[:m][:, [0, 2]]); own = max(1e-3, (size[i, 0] + 0.7) * (size[i, 2] + 0.7)); share = np.clip(w, 0, None).prod(1) / own; share[(B1[:m, 1] < a[1] - 1.5)] = 0; k = int(share.argmax())
            if share[k] > 0.4: of[i] = k; continue
        of[i] = m; B0[m], B1[m] = a, b; boss.append(i)
    m = len(boss); B0, B1 = B0[:m], B1[:m]; g = np.linspace(0, 1, 5); X = B0[:, 0, None, None] + (B1 - B0)[:, 0, None, None] * g[None, :, None]; Z = B0[:, 2, None, None] + (B1 - B0)[:, 2, None, None] * g[None, None, :]; under = rise(h, *np.broadcast_arrays(X, Z)).reshape(m, -1); up = under.mean(1) * 0.5 + under.max(1) * 0.5
    c = (B0 + B1) / 2; up[(np.ptp(np.stack([B0, B1]), axis=0).max(1) < 3) & (c[:, 1] < np.where(off(c) < r['half'], 0.1, -0.3))] = 0      # the boulders in the river
    low_ = np.full(m, 1e9); np.minimum.at(low_, of[stand], lo[stand, 1])
    q = lies[part]; A, a_ = T[q], whose[q]; C, c_, k_ = T[~q], whose[~q], of[part[~q]]
    tag = np.concatenate([A, np.broadcast_to(a_[:, None, None], (len(A), 3, 1)), np.broadcast_to(part[q][:, None, None], (len(A), 3, 1))], 2); A = np.concatenate([cut(tag[a_ == i], h, 0.05 if n == 'around_ground' else 0.006, lambda T: (off(T) < r['wide'] + 2).any(1) | ((T[:, :, 1] > np.where(T[:, :, 2] < -84, -0.62, 0.05)) & (T[:, :, 1] < 0.3) & (np.abs(T[:, :, 0]) < np.where(T[:, :, 2] < -84, 45, 200))).all(1)) for i, n in enumerate(names) if (a_ == i).any()]); a_ = np.round(A[:, 0, 14]).astype(int); old = np.cross(A[:, 1, :3] - A[:, 0, :3], A[:, 2, :3] - A[:, 0, :3])
    y = A[:, :, 1]; full = rise(h, A[:, :, 0], A[:, :, 2]); deep = np.clip((y + 0.62) / 0.3, 0, 1); bank = off(A) < r['wide'] + 9          # what lies in the river stays there: its banks become the walls of a gorge
    bridge = (off(A) < r['half'] - 0.1).all(1) & (y > -0.32).all(1); A[:, :, 1] = y + full * np.where(bank & ~bridge[:, None], deep, 1)
    new = np.cross(A[:, 1, :3] - A[:, 0, :3], A[:, 2, :3] - A[:, 0, :3]); l = np.linalg.norm(new, axis=1, keepdims=True); new = new / np.maximum(l, 1e-9); s = np.sign((new * A[:, 0, 3:6]).sum(1)); s[s == 0] = 1; A[:, :, 3:6] = (new * s[:, None])[:, None]
    # grass does not grow on a wall: where a slope became steep the rock shows
    flat_ = np.abs(old[:, 1]) / np.maximum(1e-9, np.linalg.norm(old, axis=1)); c = A[:, 0, 6:9]; at_ = A[:, :, [0, 2]].mean(1); q = np.flatnonzero((flat_ > 0.97) & (np.abs(new[:, 1]) < 0.86) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.2) & (np.abs(at_[:, 0]) < 100)); A[q, :, 6:9] = np.array(ROCK)[(np.floor(at_[q, 0] * 7) + np.floor(at_[q, 1] * 5)).astype(int) % 4][:, None]
    foot = (C[:, :, 1] < 0.12) & (low_[k_] < 0.12)[:, None] & ((B1 - B0)[k_, 1] > 2.2)[:, None]; C[:, :, 1] += np.where(foot, np.minimum(rise(h, C[:, :, 0], C[:, :, 2]) - 0.15, up[k_][:, None]), up[k_][:, None])
    for i, name in enumerate(names):
        out = np.concatenate([A[a_ == i][:, :, :14], C[c_ == i]]).reshape(-1, 14); out, at = np.unique(np.round(out, 4).astype('<f4'), axis=0, return_inverse=True)
        out.astype('<f4').tofile(f'{folder}/{name}.up'); at.reshape(-1).astype('<i4').tofile(f'{folder}/{name}.ix'); print(name, len(M[i]), '->', len(at.reshape(-1)) // 3)
    if 'pair' in D['extras']:                                # the two who meet on a roof
        a, _, b = D['extras']['pair'][:3]; k = [i for i in range(m) if B0[i, 0] < a < B1[i, 0] and B0[i, 2] < b < B1[i, 2] and B1[i, 1] > 4]; D['extras']['pair_up'] = round(float(max((up[i] for i in k), default=0)), 2); open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'raised: parts on the ground', int(lies.sum()), 'things that stand', m, 'on slopes up to', round(float((under.max(1) - under.min(1)).max()), 1), 'm')

if __name__ == '__main__': (field if sys.argv[1] == 'field' else raise_)(*sys.argv[2:])
