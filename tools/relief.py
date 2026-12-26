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
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from scipy.sparse.csgraph import connected_components

S, HALF = 2, 200                 # metres between two knots of the net, and how far it goes: with 4 every street, 6 m wide, got kinks
N = 2 * HALF // S + 1
# Every street of the town lies on one level, so many metres above the flat city, and every sight with it: slopes in the streets left too many faults (kerbs, markings, doors, plots that lean).
# The height of the town is beside its streets: the banks of the river, some houses above the falls (SPOTS), and the mountains. profile() and VIA still allow streets that climb
LEVEL = {'gastein': 3}
NODES = {'gastein': dict.fromkeys(('gateN', 'bE1', 'bW1', 'falls', 'n1', 'stollen', 'hirt', 'se', 'gN', 'gE', 'gW', 'gS', 'bE2', 'bW2', 'bE3', 'bW3', 'mid', 'inn', 'w1', 'ski', 'termini', 'therme', 'steg'), LEVEL['gastein'])}
SITES = {'gastein': dict.fromkeys(('termini', 'ski', 'stollen', 'hirt', 'therme', 'steg', 'falls', 'parking'), LEVEL['gastein'])}

VIA = {'gastein': {}}            # {(a, b): (0.4, 9)}: on the way from a to b: how far, and how high it is there

# Houses of its own that stand higher or lower than the ground would be there: x, z, half width, half depth, how high
SPOTS = {'gastein': [(18.8, -9.6, 3, 3, 3), (22.3, -14.2, 2.6, 2.2, 3), (8.5, -19.5, 2, 1.8, 3), (14, -12, 2.4, 1.4, 2.4), (17.6, -14.4, 1.2, 0.8, 2.6), (36.8, -13.8, 4.6, 3.3, 3), (38.2, -4, 5.3, 2.2, 3),
                      (44.6, 29.8, 6, 4, 3), (12.4, -37.2, 2.6, 2.4, 3.8)]}
# The river comes down the valley with the town, so that it never lies deep below its meadows: from z to z it falls by so many metres, and it is level under the bridges.
# Written into the data (extras.river.fall) for scripts/river.gd; the lowest stretch lies as high as in the flat city
FALL = {'gastein': [(-90, -53, 1.2), (-43, -19, 0.6)]}      # below the falls it is level, so that they stay as high as they can be
def fall(city, z):
    t = [(np.clip((np.asarray(z, float) - a) / (b - a), 0, 1), y) for a, b, y in FALL[city]]; return sum(y * (1 - u * u * (3 - 2 * u)) for u, y in t)
FREE = 5.6                       # so far from the middle of a street its own height counts and nothing else: its pavements and one more knot of the net
ROCK = [(0.545, 0.565, 0.60), (0.60, 0.615, 0.645), (0.49, 0.51, 0.55), (0.565, 0.575, 0.585)]

def load(city): return json.load(open(f'data/{city}.json', encoding='utf-8'))

def corners(x, z):
    """The three knots around a spot and how much each of them counts."""
    x, z = (np.clip((np.asarray(v, float) + HALF) / S, 0, N - 1.001) for v in (x, z)); i, j = np.floor(x).astype(int), np.floor(z).astype(int); u, v = x - i, z - j; up = u + v > 1
    return (np.stack([np.where(up, (j + 1) * N + i + 1, j * N + i), j * N + i + 1, (j + 1) * N + i], -1),
            np.stack([np.where(up, u + v - 1, 1 - u - v), np.where(up, 1 - v, u), np.where(up, 1 - u, v)], -1))

def profile(city, D):
    """The streets as spots [x, z, height], one a metre: one soft line for the whole network, without a kink at the corners. It passes a sight as high as the
    sight is, wherever its queue or its plot touches the pavement, or the street would have to lean over there."""
    ends, P, Y, E, fix = {}, [], [], [], []; done = set()
    def at(name, p):
        if name not in ends: ends[name] = len(P); P.append(p)
        return ends[name]
    for q in D['traffic']['paths']:
        a, b = q.get('a'), q.get('b')
        if a not in NODES[city] or q.get('outer') or (b, a) in done: continue
        done.add((a, b)); L = np.array([p[:2] for p in q['pts']]); two = next((np.array([p[:2] for p in o['pts']])[::-1] for o in D['traffic']['paths'] if o.get('a') == b and o.get('b') == a), None)
        def even(L, n): w = np.r_[0, np.hypot(*np.diff(L, axis=0).T).cumsum()]; t = np.linspace(0, w[-1], n); return np.c_[np.interp(t, w, L[:, 0]), np.interp(t, w, L[:, 1])]
        n = max(3, round(np.hypot(*np.diff(L, axis=0).T).sum()) + 1); L = even(L, n); L = (L + even(two, n)) / 2 if two is not None else L      # the middle between its two lanes
        i, j = at(a, L[0]), at(b, L[-1]); k = [i, *range(len(P), len(P) + n - 2), j]; P.extend(L[1:-1]); E.append((a, b, k))
    P = np.array(P); n = len(P); rows, much, want = [], [], []
    def row(c, w, y=0): rows.append(c); much.append(w); want.append(y)
    for name, i in ends.items(): row({i: 1}, 300 if name[:2] in ('bW', 'bE', 'ga') else 1.5, NODES[city][name])
    around = {}
    for a, b, k in E:
        for u, v, w in zip(k, k[1:], k[2:]): row({u: 1, v: -2, w: 1}, 60)
        for u, v in zip(k, k[1:]): row({u: 1, v: -1}, 0.6)
        around.setdefault(a, []).append((k[0], k[1], k[min(4, len(k) - 1)])); around.setdefault(b, []).append((k[-1], k[-2], k[max(-5, -len(k))]))
        for v, y in zip(k[1:-1], np.linspace(NODES[city][a], NODES[city][b], len(k))[1:-1]): row({v: 1}, 300 if a[0] == b[0] == 'b' and a[-1] == b[-1] else 0.01, y)      # bridges are straight
        if (a, b) in VIA[city] or (b, a) in VIA[city]: f, y = VIA[city].get((a, b)) or (1 - VIA[city][b, a][0], VIA[city][b, a][1]); row({k[round(f * (len(k) - 1))]: 1}, 3, y)
    for q in around.values():                                # straight on over a corner, as far as the streets go straight on
        for i, (c, u, u2) in enumerate(q):
            for c, v, v2 in q[:i]:
                A, B = P[u2] - P[c], P[v2] - P[c]; s = -(A @ B) / (np.hypot(*A) * np.hypot(*B) or 1)
                row({u: 1, c: -2, v: 1}, 60 * max(0.05, s))
    here = {**D['sites'], **{q['id']: q for q in D['transit']}}
    for id, y in SITES[city].items():
        q = here[id]; d = np.full(n, 99.0)
        for p in q.get('slots', []): d = np.minimum(d, np.hypot(P[:, 0] - p[0], P[:, 1] - p[1]) - 1.5)
        c, s = math.cos(q['ry']), math.sin(q['ry']); X, Z = P[:, 0] - q['x'], P[:, 1] - q['z']; d = np.minimum(d, np.hypot(np.maximum(0, np.abs(X * c - Z * s) - q['w'] / 2), np.maximum(0, np.abs(X * s + Z * c) - q['d'] / 2)))
        for i in np.flatnonzero(d < 3): row({i: 1}, 6, y)
        if 'ramp' in q:                           # the street is level where cars drive in and out
            for i in np.flatnonzero((np.abs(X * c - Z * s - q['ramp']['ramp']) < q['ramp']['half'] + 1.6) & (np.abs(X * s + Z * c - q['d'] / 2) < 7)): row({i: 1}, 60, y)
    A = sparse.csr_matrix(([v for c in rows for v in c.values()], ([i for i, c in enumerate(rows) for _ in c], [k for c in rows for k in c])), (len(rows), n)); W = sparse.diags(np.array(much, float))
    y = spsolve((A.T @ W @ A).tocsc(), A.T @ W @ np.array(want, float)); return np.c_[P, y], E

def level(road, x, z):
    """How high the street is at a spot on it or beside it, and how far away its middle is"""
    d = np.hypot(np.asarray(x)[:, None] - road[None, :, 0], np.asarray(z)[:, None] - road[None, :, 1]); w = (d * d + 1.5) ** -4.0; return (w * road[:, 2]).sum(1) / w.sum(1), d.min(1)

def field(city):
    D = load(city); rows, want, much = [], [], []; road, E = profile(city, D)
    for q in D['traffic']['paths']:                          # the road out of town goes on as high as its gate
        if q.get('outer') and q.get('a') in NODES[city]: L = np.array([p[:2] for p in q['pts']]); road = np.r_[road, np.c_[L, np.full(len(L), NODES[city][q['a']])]]
    def hold(x, z, y, w):
        for a, b in zip(np.atleast_1d(x), np.atleast_1d(z)): rows.append((float(a), float(b))); want.append(y); much.append(w)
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
    if q := D.get('tunnel'): flat(q['x'], q['z'], math.atan2(q['dx'], q['dz']), -8, 8, -6, 12, NODES[city]['gateN'])      # where the road comes out of the mountain
    # the meadows go down to the river: no deep trench, neither in town nor down the valley (scripts/river.gd: its water)
    r = D['extras']['river']; r['fall'] = [list(q) for q in FALL[city]]; mid = lambda z: r['x'] + r['amp'] * math.sin((z + r['phase']) * r['freq'])
    for z in range(-198, 199, 2):
        for o in range(-6, 7, 3): hold(mid(z) + o, z, float(r['y'] + fall(city, z) + 2.1 + 0.02 * o * o), 3 if z < 46 else 12)
    # beside a street only the street counts
    d = np.array([np.hypot(road[:, 0] - x, road[:, 1] - z).min() for x, z in rows]); k = np.flatnonzero(d > np.where(np.array(much) == 60, 3.6, FREE + 0.6)); rows, want, much = [rows[i] for i in k], [want[i] for i in k], [much[i] for i in k]
    net = np.arange(N) * S - HALF; X, Z = (v.ravel() for v in np.meshgrid(net, net)); y, d = level(road, X, Z); own = d < FREE
    for id in SITES[city]:                                   # but a plot is level right up to its fence
        q = here[id]; c, s = math.cos(q['ry']), math.sin(q['ry']); a, b = X - q['x'], Z - q['z']; own &= (d < 3.4) | (np.abs(a * c - b * s) > q['w'] / 2 + 2.8) | (np.abs(a * s + b * c) > q['d'] / 2 + 2.8)
    for x, z, v in zip(X[own], Z[own], y[own]): hold(x, z, v, 400)
    # as even as it can be in between
    n = N * N; at = np.arange(n).reshape(N, N); E = [(at[:, :-1].ravel(), at[:, 1:].ravel()), (at[:-1].ravel(), at[1:].ravel())]
    G = sparse.vstack([sparse.csr_matrix((np.r_[np.ones(len(a)), -np.ones(len(a))], (np.r_[np.arange(len(a))] * 2 if False else np.r_[np.arange(len(a)), np.arange(len(a))], np.r_[a, b])), (len(a), n)) for a, b in E])
    L = G.T @ G; rows = np.array(rows); k, w = corners(rows[:, 0], rows[:, 1]); much = np.array(much, float); C = sparse.csr_matrix((w.ravel(), (np.repeat(np.arange(len(rows)), 3), k.ravel())), (len(rows), n)); W = sparse.diags(much)
    A = L * 0.25 + L @ L * 0.6 * (4 / S) ** 2 + C.T @ W @ C + sparse.identity(n) * 1e-7; h = spsolve(A.tocsc(), C.T @ (much * np.array(want))); h = np.clip(h, 0, None)
    h[own] = y[own]                                          # exactly: a street that is level is level to its last kerb
    # the fine net is for the streets: away from them each second knot lies between its neighbours, which leaves faces twice as wide
    H = h.reshape(N, N).copy(); F = H.copy(); F[::2, 1::2] = (H[::2, :-1:2] + H[::2, 2::2]) / 2; F[1::2, ::2] = (H[:-1:2, ::2] + H[2::2, ::2]) / 2; F[1::2, 1::2] = (H[:-1:2, 2::2] + H[2::2, :-1:2]) / 2; h = np.where(level(road, X.ravel(), Z.ravel())[1] < FREE + 1.5, h, F.ravel())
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

def wide_slope(h, at):
    """How steep the hillside is around the spots [n, 2], on the average of some metres: 1 = level, 0 = a wall (the upward part of its normal)"""
    H = gaussian_filter(h.reshape(N, N), 1.6); a, b = np.gradient(H, S); up = 1 / np.sqrt(1 + a * a + b * b); return rise(up.ravel(), at[:, 0], at[:, 1])

def cut(T, h, spare, all_, always):
    """Triangles [n, 3, 12 or more] cut along the net, where the ground bends under them by more than "spare" metres, and not far out in the mountains. all_: which of them already at 4 mm, so that
    thin layers (the banks of the river, the roads: 12 mm apart) keep lying on each other. always: these are cut at every line of the net, with their neighbours: the walls of the gorge are bent by more than the net,
    and gaps opened where only one of two had a corner."""
    bary = np.array([(a, b, 6 - a - b) for a in range(7) for b in range(7 - a)]) / 6
    def even(T): P = np.einsum('qk,nkc->nqc', bary, T[:, :, [0, 2]]); m = T[:, :, [0, 2]].mean(1); return (np.abs(rise(h, P[..., 0], P[..., 1]) - rise(h, T[:, :, 0], T[:, :, 2]) @ bary.T).max(1) < np.where(all_(T), 0.004, spare)) & (np.ptp(T[:, :, [0, 2]], axis=1).max(1) < 9) | ((np.abs(m[:, 0]) > 112) | (np.abs(m[:, 1]) > 92)) & (~all_(T) | (np.abs(m) > 190).any(1))
    must = always(T) & (np.abs(T[:, :, [0, 2]].mean(1)) < 190).all(1); ok = even(T) & ~must; left, T, must = T[ok], T[~ok], must[~ok].tolist()
    if not len(T): return left
    # each triangle is cut into one piece for each face of the net under it: first the wide faces, and those whose middles do not lie on a line with their corners into four
    H = h.reshape(N, N); a, b, c = H[::2, 1::2] - (H[::2, :-1:2] + H[::2, 2::2]) / 2, H[1::2, ::2] - (H[:-1:2, ::2] + H[2::2, ::2]) / 2, H[1::2, 1::2] - (H[:-1:2, 2::2] + H[2::2, :-1:2]) / 2
    a, b, c = (np.abs(v) < 0.0021 for v in (a, b, c)); wide = [(a[:-1] & b[:, :-1] & c).tolist(), (a[1:] & b[:, 1:] & c).tolist()]; M = len(wide[0])
    def split(todo, k, step):                                # polygons of corners [u, v, u + v, how much of each corner of the triangle], u and v in knots of the net
        done = []
        while todo:
            P = todo.pop(); d = [p[k] for p in P]; lo, hi = min(d), max(d); line = (math.floor(lo / step + 1e-5) + 1) * step
            if line > hi - 1e-5 * step: done.append(P); continue
            low, high = [], []
            for n, p in enumerate(P):
                q = P[n - 1]; e, f = q[k] - line, p[k] - line
                if (e < -1e-5 and f > 1e-5) or (e > 1e-5 and f < -1e-5): t = e / (e - f); m = [x + (y - x) * t for x, y in zip(q, p)]; low.append(m); high.append(m)
                if f < 1e-5: low.append(p)
                if f > -1e-5: high.append(p)
            if len(low) > 2: done.append(low)
            if len(high) > 2: todo.append(high)
        return done
    pieces, of = [], []; U = (T[:, :, [0, 2]] + HALF) / S; I = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
    for n, t in enumerate(U.tolist()):
        todo = [[[u, v, u + v, *I[i]] for i, (u, v) in enumerate(t)]]
        for k in range(3): todo = split(todo, k, 2)
        for P in todo:
            u, v = sum(p[0] for p in P) / len(P) / 2, sum(p[1] for p in P) / len(P) / 2; i, j = min(max(int(u), 0), M - 1), min(max(int(v), 0), M - 1); parts = [P]
            if must[n] or not wide[u - i + v - j > 1][j][i]:
                for k in range(3): parts = split(parts, k, 1)
            for Q in parts:
                for m in range(1, len(Q) - 1): pieces.append((Q[0][3:], Q[m][3:], Q[m + 1][3:])); of.append(n)
    new = np.einsum('nqc,nck->nqk', np.array(pieces), T[of]); area = np.linalg.norm(np.cross(new[:, 1, :3] - new[:, 0, :3], new[:, 2, :3] - new[:, 0, :3]), axis=1)
    return np.concatenate([left, new[area > 1e-5]])

def stretches(rock, least):
    """Runs of true and false shorter than "least" take the side of their neighbours, the shortest first"""
    rock = rock.copy()
    while True:
        at = np.r_[0, np.flatnonzero(np.diff(rock.astype(int))) + 1, len(rock)]; long_ = np.diff(at); k = int(long_.argmin())
        if len(long_) < 2 or long_[k] >= least: return rock
        rock[at[k]:at[k + 1]] ^= True

LAWN = np.array([(0.498, 0.733, 0.314), (0.486, 0.725, 0.306)]); GRAVEL = np.array([(0.72, 0.71, 0.667), (0.667, 0.655, 0.612), (0.77, 0.757, 0.71), (0.616, 0.608, 0.576)])
class Banks:
    """The two sides of the river: a meadow that rolls over and runs down between rocks to a beach of gravel, as gently as there is room. Where a pavement, a house or a bridge comes close they
    begin at the old edge and are steeper, of rock. Every corner of them lies on one surface, up(), so that whatever grows there can be put on it as well."""
    STEP, ROOM = 1.3, 2.7
    def __init__(self, city, D, h):
        import shapely
        r = self.r = D['extras']['river']; self.city, self.h, self.half = city, h, r['half']; self.ends = (r.get('caves') or [-187.2, 187.2]); self.z = np.linspace(self.ends[0] - 1.5, self.ends[1] + 1.5, round((self.ends[1] - self.ends[0] + 3) / 1.3) + 1); self.mouth = r.get('mouth') or [1e9, 1e9]; z = self.z
        G = {k: shapely.from_wkt(v) for k, v in json.load(open(f'tools/raw/{city}/shapes.json', encoding='utf-8')).items()}; town = G['town'].buffer(-0.4)
        near = shapely.unary_union([shapely.make_valid(G[k]).buffer(0) for k in ('walk', 'tar', 'built', 'decks', 'square', 'court', 'way', 'trail')])      # also the walk along the river, or clip() cuts it away
        out = np.array([p[:2] for q in D['traffic']['paths'] for p in q['pts']]); out = cKDTree(np.concatenate([out[:-1] + (out[1:] - out[:-1]) * t for t in (0, 0.5)])); shapely.prepare(near); shapely.prepare(G['lawn']); self.free, self.shore = {}, {}; self.lawn = lambda x, z: np.where(shapely.contains(G['town'], shapely.points(x, z)), 0.05, -0.08); self.under = lambda x, z: shapely.distance(G['decks'], shapely.points(x, z)) < 1.2
        for k in (-1, 1):
            O = np.arange(0.5, self.ROOM + 0.45, 0.1); X = self.mid(z)[:, None] + k * (self.half + O); Z = np.broadcast_to(z[:, None], X.shape); P = shapely.points(X, Z); inside = shapely.contains(town, P)
            ok = np.where(inside, shapely.contains(G['lawn'], P) & (shapely.distance(near, P) > 0.3), out.query(np.stack([X, Z], -1))[0] > 4.6); free = np.where(ok.all(1), len(O), np.argmin(ok, axis=1)) * 0.1 + 0.05
            edge = shapely.points(self.mid(z) + k * (self.half + 0.2), z); free[(shapely.distance(G['rim'], edge) < 0.3) | (shapely.distance(G['decks'], edge) < 0.8)] = 0
            if k > 0: free[(z > self.mouth[0] - 2.5) & (z < self.mouth[1] + 2.5)] = 0
            low = np.min([np.roll(free, i) for i in range(-3, 4)], axis=0); self.free[k] = np.clip(sum(np.roll(low, i) * w for i, w in zip(range(-3, 4), (1, 2, 3, 4, 3, 2, 1))) / 16 - 0.1, 0, self.ROOM)      # runs in and out softly, never past what is free
            top = rise(h, self.mid(z) + k * (self.half + self.free[k]), z); wild = 0.3 * np.sin(z * 0.23 + 2 * k) + 0.2 * np.sin(z * 0.61 + k) + 0.12 * np.sin(z * 1.37 + 3 * k); self.shore[k] = self.half - 1.25 - wild - 0.45 * np.clip((top - self.water(z)) / (self.free[k] + 1.2) - 1, 0, 1)      # up to where the water stands
    def mid(self, z): return self.r['x'] + self.r['amp'] * np.sin((z + self.r['phase']) * self.r['freq'])
    def water(self, z): return self.r['y'] + fall(self.city, z)
    def side(self, x, z): return np.where(x < self.mid(z), -1, 1)
    def of(self, what, k, z): return np.where(k < 0, np.interp(z, self.z, what[-1]), np.interp(z, self.z, what[1]))
    def past(self, x, z):
        """How many metres a spot lies behind the upper edge of the bank (less than 0: on it or in the river). Straight between two of self.z"""
        m = np.interp(z, self.z, self.mid(self.z)); return np.abs(x - m) - self.half - self.of(self.free, np.where(x < m, -1, 1), z)
    def up(self, x, z, k=None):
        k = self.side(x, z) if k is None else k; o = np.abs(x - self.mid(z)); a, b = self.half + self.of(self.free, k, z), self.of(self.shore, k, z); X = self.mid(z) + k * a; top, w = rise(self.h, X, z), self.water(z); t = np.clip((o - b) / (a - b), 0, 1)
        beach = 0.12 + 0.1 * np.sin(z * 0.31 + 2 * k); u = np.clip((t - beach) / (1 - beach), 0, 1); g = 0.09 * np.minimum(1, t / beach) + 0.91 * (0.55 * u + 0.45 * u * u * (3 - 2 * u)); return np.where(o >= a, rise(self.h, x, z), np.where(o >= b, w + (top - w) * g, w - 0.5 * np.minimum(1.1, (b - o) / 0.9)))
    def build(self, like):
        """The triangles of both banks and the boulders on them. like: a corner of the ground, for what else a corner has"""
        q = np.random.default_rng(12); out = []; T_ = np.array([1.0, 0.86, 0.7, 0.54, 0.38, 0.23, 0.1, 0.0, -1.0])
        for k in (-1, 1):
            for z0, z1 in ([(self.z[0], self.z[-1])] if k < 0 or self.mouth[0] > 1e8 else [(self.z[0], self.mouth[0]), (self.mouth[1], self.z[-1])]):
                z = np.r_[z0, self.z[(self.z > z0 + 0.5) & (self.z < z1 - 0.5)], z1]; n = len(z); a, b = self.half + self.of(self.free, k, z), self.of(self.shore, k, z); P = np.zeros((n, len(T_), 3)); top = rise(self.h, self.mid(z) + k * a, z); w = self.water(z); slope = (top - w) / (a - b); slope = np.convolve(np.r_[slope[:1], slope, slope[-1:]], (0.25, 0.5, 0.25), 'valid'); steep = np.clip(slope - 0.75, 0, 1); calm_ = np.pad(slope, 4, 'edge'); calm_ = np.convolve(calm_, np.bartlett(11)[1:-1] / 5, 'valid'); rock_ = stretches(calm_ + 0.22 * np.sin(z * 0.37 + 2 * k) >= 1.12, 9)      # a stretch of 12 m or more is rock or meadow from its lip down to the beach: rows of green and grey side by side looked like streaks along the river
                end = np.clip(np.minimum(np.abs(z - self.mouth[0]), np.abs(z - self.mouth[1])) / 3, 0, 1) if k > 0 else np.ones(n); lip = 0.4 + 0.2 * np.sin(z * 2.3 + k); foot = lip + 1 + 0.45 * np.sin(z * 0.55 + k * 2) + 0.25 * np.sin(z * 1.7 + k)
                for i, t in enumerate(T_):
                    mid_ = 0 < i < len(T_) - 1; loose = mid_ * np.where(np.arange(n) % (n - 1) == 0, 0, 1) * end; o = b + (a - b) * t if t >= 0 else b - 0.95; zz = z + q.uniform(-0.4, 0.4, n) * loose; o = np.minimum(o + q.uniform(-0.16, 0.16, n) * loose, a); y = self.up(self.mid(zz) + k * o, zz, np.full(n, k))
                    y = np.where(i == 0, top, y) + q.uniform(-1, 1, n) * loose * (0.05 + 0.2 * steep) * (0.4 if i > 5 else 1)
                    v = i / (len(T_) - 1); o_ = self.half - np.interp(v, [0, 0.25, 1], [0, 1, 0]) * lip - np.clip((v - 0.25) / 0.75, 0, 1) * foot; y_ = np.where(v < 0.25, top - 0.34 * v / 0.25, top - 0.34 + (w - 0.3 - top + 0.34) * (v - 0.25) / 0.75)      # at the mouth of the stream: like its own banks (streamBanks() in tools/web/js/world.js)
                    P[:, i] = np.c_[self.mid(zz) + k * (o * end + o_ * (1 - end)), y * end + y_ * (1 - end), zz]
                P[:, 0, 1] += self.lawn(P[:, 0, 0], P[:, 0, 2])
                lap = P[:, 0] + np.array([k * 0.7, 0, 0]); lap[:, 1] = np.minimum(P[:, 0, 1] - 0.15, rise(self.h, lap[:, 0], lap[:, 2]) - 0.3)      # it goes on under the meadow, which ends a few centimetres above it: through that crack the sky shone as a white line along the river
                for j in range(n - 1):
                    for t in ((P[j, 0], P[j + 1, 0], lap[j + 1]), (P[j, 0], lap[j + 1], lap[j])):
                        nn = np.cross(t[1] - t[0], t[2] - t[0]); nn /= max(np.linalg.norm(nn), 1e-9)
                        if nn[1] < 0: nn = -nn; t = (t[0], t[2], t[1])
                        f = np.tile(like, (3, 1)); f[:, :3] = t; f[:, 3:6] = nn; f[:, 6:9] = LAWN[0]; out.append(f)
                for j in range(n - 1):
                    for i in range(len(T_) - 1):
                        a_, b_, c_, d_ = P[j, i], P[j + 1, i], P[j + 1, i + 1], P[j, i + 1]
                        for t in (((a_, b_, c_), (a_, c_, d_)) if (i + j) % 2 else ((a_, b_, d_), (b_, c_, d_))):
                            m = np.mean(t, 0); nn = np.cross(t[1] - t[0], t[2] - t[0]); l = np.linalg.norm(nn)
                            if l < 1e-6: continue
                            nn /= l
                            if nn[1] < 0: nn = -nn; t = (t[0], t[2], t[1])
                            over = m[1] - float(self.water(m[2])); stone = layers(m[None], q.uniform(-0.4, 0.4))[0]; stone = stone * (0.35 if nn[1] > 0.5 else 0.7) + np.array((0.60, 0.595, 0.565)) * (0.65 if nn[1] > 0.5 else 0.3)
                            wave = 0.5 * math.sin(m[2] * 0.55 + 2 * k) + 0.35 * math.sin(m[2] * 1.31 + 3 * T_[i]) + 0.2 * math.sin(m[2] * 2.7 + m[0])
                            if over < 0.3 + 0.16 * math.sin(m[2] * 0.9 + k) + 0.1 * wave: c = GRAVEL[q.integers(4)] * (0.72 if over < 0.06 else 0.95)
                            elif not rock_[j]: c = LAWN[(i + j) % 2]
                            else: c = stone
                            f = np.tile(like, (3, 1)); f[:, :3] = t; f[:, 3:6] = nn; f[:, 6:9] = c; out.append(f)
        # boulders: in small groups along the edge of the water, a few on the slope, none under a bridge
        for k in (-1, 1):
            for z in np.arange(self.ends[0] + 1, self.ends[1] - 1, 3.1):
                if q.random() < 0.4 or self.under(self.mid(z), z) or k > 0 and self.mouth[0] - 1 < z < self.mouth[1] + 1: continue
                for i in range(q.integers(1, 5)):
                    z_ = z + q.uniform(-1.1, 1.1); b = float(self.of(self.shore, k, z_)); a = self.half + float(self.of(self.free, k, z_)); high = q.random() < 0.22; o = b + ((a - b) * q.uniform(0.35, 0.7) if high else q.uniform(-0.45, 0.4)); R = (0.15 + 0.62 * q.random() ** 2.2) * (0.8 if high else 1)
                    x = float(self.mid(z_)) + k * o; out += boulder(x, float(self.up(x, z_, k)) + R * 0.12, z_, R, q, like)
        return np.array(out)

BALL = None
def boulder(x, y, z, R, q, like):
    global BALL
    if BALL is None: g = (1 + 5 ** 0.5) / 2; V = np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]) / (1 + g * g) ** 0.5; BALL = V, [t for t in np.ndindex(12, 12, 12) if t[0] < t[1] < t[2] and all(np.linalg.norm(V[a] - V[b]) < 1.1 for a, b in ((t[0], t[1]), (t[1], t[2]), (t[0], t[2])))]
    V, F = BALL; a = q.uniform(0, 6.28); c, s = math.cos(a), math.sin(a); V = V * q.uniform(0.82, 1.12, (12, 1)) * R * np.array([1.25, 0.8, 0.95]); V = np.c_[V[:, 0] * c + V[:, 2] * s, V[:, 1], -V[:, 0] * s + V[:, 2] * c]; tone = np.array([(0.56, 0.58, 0.60), (0.62, 0.635, 0.655), (0.66, 0.65, 0.61), (0.60, 0.595, 0.565)])[q.integers(4)]; out = []
    for t in F:
        t = list(t); m = V[t].mean(0)
        if m[1] < -0.45 * R: continue
        n = np.cross(V[t[1]] - V[t[0]], V[t[2]] - V[t[0]])
        if n @ m < 0: n = -n; t = [t[0], t[2], t[1]]
        f = np.tile(like, (3, 1)); f[:, :3] = V[t] + (x, y, z); f[:, 3:6] = n / np.linalg.norm(n); f[:, 6:9] = tone * (1.04 if m[1] > 0 else 0.85); out.append(f)
    return out

def clip(T, bank):
    """The flat ground without what lies on the banks: cut along their upper edge, which is straight between two of bank.z"""
    x, z = T[:, :, 0], T[:, :, 2]; d = bank.past(x, z); q = (d.min(1) < 2.5) & ((z > bank.z[0]) & (z < bank.z[-1])).any(1); keep = [T[~q]]; out = []
    for t in T[q]:
        parts = [t]; lo, hi = t[:, 2].min(), t[:, 2].max()
        def cut_(P, d):                                      # what is on the side where d > 0, and the rest
            A, B = [], []
            for i in range(len(P)):
                p, e, r, f = P[i - 1], d[i - 1], P[i], d[i]
                if (e > 1e-6 and f < -1e-6) or (e < -1e-6 and f > 1e-6): m = p + (r - p) * (e / (e - f)); A.append(m); B.append(m)
                if f >= -1e-6: A.append(r)
                if f <= 1e-6: B.append(r)
            return A, B
        rest = list(t); pieces = []
        for line in bank.z[(bank.z > lo + 1e-6) & (bank.z < hi - 1e-6)]:
            hi_, lo_ = cut_(rest, [p[2] - line for p in rest])
            if len(lo_) > 2: pieces.append(lo_)
            rest = hi_
        pieces.append(rest)
        for P in pieces:
            if len(P) < 3: continue
            Q = np.array(P); m = np.interp(Q[:, 2], bank.z, bank.mid(bank.z))
            for k in (-1, 1):                                # each bank for itself; the river between them is no ground
                f = (Q[:, 0] - m) * k - bank.half - np.interp(Q[:, 2], bank.z, bank.free[k]); A, _ = cut_(list(Q), list(f))
                out += [np.stack([A[0], A[i], A[i + 1]]) for i in range(1, len(A) - 1)]
    if out: out = np.array(out); area = np.linalg.norm(np.cross(out[:, 1, :3] - out[:, 0, :3], out[:, 2, :3] - out[:, 0, :3]), axis=1); keep.append(out[area > 1e-5])
    return np.concatenate(keep)

TONE = np.array([(0.42, 0.44, 0.46), (0.53, 0.54, 0.55), (0.62, 0.62, 0.61), (0.69, 0.68, 0.65)])
def layers(m, more=0.0):
    """The colour of rock at the spots m [n, 3]: in layers that rise and fall a little, one tone running into the next"""
    u = np.clip(1.5 + 0.95 * np.sin(m[:, 1] * 0.95 + 1.8 * np.sin(m[:, 2] * 0.13) + 1.5 * np.sin(m[:, 0] * 0.11)) + 0.4 * np.sin(m[:, 0] * 0.37 + m[:, 2] * 0.29) + more, 0, 2.999); i = u.astype(int); return TONE[i] * (1 - u % 1)[:, None] + TONE[i + 1] * (u % 1)[:, None]

def blocks(P, N):
    """How a wall of rock is broken: pieces some metres wide stand out or back as a whole, and lean back to a ledge every few metres. P: its corners [n, 3], N: the way out of the wall there"""
    W = P * (0.36, 0.24, 0.36); c = np.floor(W); near = np.stack([c + (a, b, d) for a in (-1, 0, 1) for b in (-1, 0, 1) for d in (-1, 0, 1)], 1); dice = lambda k: np.modf(np.abs(np.sin(near @ np.array((127.1, 311.7, 74.7)) + k) * 43758.5453))[0]
    far = sum((near[:, :, k] + dice(k * 17.0) - W[:, None, k]) ** 2 for k in range(3)); piece = np.take_along_axis(dice(91.0), far.argmin(1)[:, None], 1)[:, 0]
    step = np.modf(P[:, 1] / 3.1 + 0.35 * np.sin(P[:, 0] * 0.23) + 0.35 * np.sin(P[:, 2] * 0.19) + 50)[0]; return N * ((piece - 0.5) * 1.9 + (0.5 - step) * 0.9)[:, None]

def rough(T, still, much=0.5, wide=2.3, how=None):
    """Turns even walls [n, 3, ...] into rock: cut until no edge is longer than "wide", then every corner a little out of place, the same way for all faces that meet there.
    The outline stays where it is, and so does what still(corners [n, 3]) says"""
    key = lambda P: np.round(P * 100).astype(np.int64)
    for _ in range(4):
        E = [(0, 1), (1, 2), (2, 0)]; L = np.stack([np.linalg.norm(T[:, a, :3] - T[:, b, :3], axis=1) for a, b in E], 1); long_ = L > wide
        if not long_.any(): break
        k = np.where(L.max(1) > wide, L.argmax(1), -1); out = [T[k < 0]]      # the longest edge of each in half: whoever shares it is cut there as well, now or in the next round
        for e, (a, b) in enumerate(E): Q = T[k == e]; c = 3 - a - b; m = (Q[:, a] + Q[:, b]) / 2; out += [np.stack([Q[:, a], m, Q[:, c]], 1), np.stack([m, Q[:, b], Q[:, c]], 1)]
        T = np.concatenate(out)
    P = T[:, :, :3].reshape(-1, 3); K, v = np.unique(key(P), axis=0, return_inverse=True); v = v.reshape(-1, 3); n = len(K)
    e = np.sort(np.concatenate([v[:, [0, 1]], v[:, [1, 2]], v[:, [2, 0]]]), 1); u, c = np.unique(e, axis=0, return_counts=True); fix = np.zeros(n, bool); fix[u[c == 1].ravel()] = True      # the outline
    q = np.random.default_rng(7).uniform(-1, 1, (n, 3)) * (much, much * 0.7, much)
    if how:
        w = np.cross(T[:, 1, :3] - T[:, 0, :3], T[:, 2, :3] - T[:, 0, :3]); w *= np.where((w * T[:, 0, 3:6]).sum(1) < 0, -1, 1)[:, None]; m = np.zeros((n, 3)); np.add.at(m, v.ravel(), np.repeat(w, 3, 0)); m[:, 1] *= 0.3; q = q * 0.3 + how(K / 100.0, m / np.maximum(np.linalg.norm(m, axis=1, keepdims=True), 1e-9))
    q[fix | still(K / 100.0)] = 0; T = T.copy(); T[:, :, :3] += q[v]; return T

def solid_lines(t):
    """Points on the lines that _middle_line() in scripts/roads.gd draws: the same sums"""
    ways = {q['a'] + '>' + q['b']: q for q in t['paths'] if q.get('a') and q.get('b') and not q.get('ring') and not q.get('outer')}; deg = t['deg']; out = []
    for w in ways.values():
        o = ways.get(w['b'] + '>' + w['a'])
        if deg.get(w['b'], 0) < 3 or not o: continue
        P, Q = np.array([p[:2] for p in w['pts']], float), np.array([p[:2] for p in o['pts']], float); cum = np.r_[0, np.cumsum(np.hypot(*np.diff(P, axis=0).T))]
        if cum[-1] < 7: continue
        for k in range(9):
            d = cum[-1] - 0.1 - k * 0.6
            if any(abs(z[1] - d) < 1.4 for z in w.get('zebras', [])): break
            p = np.array([np.interp(d, cum, P[:, 0]), np.interp(d, cum, P[:, 1])]); a, b = Q[:-1], Q[1:]; e = b - a; u = np.clip(((p - a) * e).sum(1) / np.maximum((e * e).sum(1), 1e-9), 0, 1); q = a + e * u[:, None]; out.append((p + q[np.hypot(*(q - p).T).argmin()]) / 2)
    return np.array(out).reshape(-1, 2)

def raise_(city, folder):
    D = load(city); h = np.fromfile(f'data/{city}_rise.bin', '<u2') / 100; r = D['extras']['river']; off = lambda p: np.abs(p[..., 0] - r['x'] - r['amp'] * np.sin((p[..., 2] + r['phase']) * r['freq']))
    names = [q['name'] for q in D['statics']] + ['around_ground'] + [n for n in ('cafes', 'gelato', 'lights', 'bus_stops') if os.path.exists(f'{folder}/{n}.bin')]
    M = [np.fromfile(f'{folder}/{n}.bin', '<f4').reshape(-1, 3, 14).astype(float) for n in names]; T = np.concatenate(M); whose = np.repeat(np.arange(len(M)), [len(m) for m in M])      # place 3, normal 3, colour 4, uv 2, uv2 2
    # the stripes of the old crossings, and the dashes where new ones are: Roads.strip() takes them off in the flat cities
    st = json.load(open(f'data/{city}_streets.json', encoding='utf-8')); st = {**D, **st}; old_, new_ = np.array(st.get('bare', [])).reshape(-1, 2), np.array([(q['x'], q['z']) for q in st.get('crossings', [])]).reshape(-1, 2)
    y, m = T[:, :, 1], T[:, :, [0, 2]].mean(1); f = np.flatnonzero((y.min(1) > 0.1373) & (y.max(1) < 0.19) & (np.ptp(y, axis=1) < 0.001)); near = lambda P, r=2: (np.hypot(m[f][:, None, 0] - P[None, :, 0], m[f][:, None, 1] - P[None, :, 1]) < r).any(1) if len(P) else np.zeros(len(f), bool)
    # and those under the line without gaps in front of a junction, which the game draws itself: two lines at a slight angle lay on top of each other
    solid_ = solid_lines(st['traffic']); hit = near(solid_, 0.75) & (T[f][:, 0, 8] < 0.9)
    if hit.any(): hit |= (cKDTree(m[f][hit]).query(m[f])[0] < 0.5) & (T[f][:, 0, 8] < 0.9)      # the other half of a stroke goes with it
    gone = f[hit | near(new_) | near(old_, 2.8) & (T[f][:, 0, 8] > 0.9)]; T, whose = np.delete(T, gone, 0), np.delete(whose, gone)
    # the river as the models have it is not drawn (scripts/river.gd has a better one), and here it would lie in the banks
    gone = (T[:, :, 1] < -0.7).all(1) & (T[:, :, 10] < 0).all(1) & (T[:, :, 11] < 0.2).all(1) & (off(T) < r['half'] + 0.15).all(1); T, whose = T[~gone], whose[~gone]
    bank_ = Banks(city, D, h)
    # what belongs together
    key = np.round(T[:, :, :3] * 50).astype(np.int64).reshape(-1, 3); _, v = np.unique(key, axis=0, return_inverse=True); v = v.reshape(-1, 3)
    _, part = connected_components(sparse.csr_matrix((np.ones(2 * len(v)), (np.r_[v[:, 0], v[:, 1]], np.r_[v[:, 1], v[:, 2]])), (v.max() + 1,) * 2), directed=False); part = part[v[:, 0]]; _, part = np.unique(part, return_inverse=True); n = part.max() + 1
    lo, hi = np.full((n, 3), 1e9), np.full((n, 3), -1e9); np.minimum.at(lo, part, T[:, :, :3].min(1)); np.maximum.at(hi, part, T[:, :, :3].max(1)); size = hi - lo; long_ = np.maximum(size[:, 0], size[:, 2])
    lies = (lo[:, 1] < 0.3) & ((size[:, 1] < 0.36) | (long_ > 24) | (size[:, 1] < 1.45) & (long_ > 7))
    wet = np.zeros(n, bool); wet[part[(T[:, :, 10] < 0).all(1)]] = True; lies |= wet & (long_ > 4)      # water lies in its bed, however long and high the stream is
    # the ravine of the falls, its water and its boulders lie on their mountain as one: each lifted for itself, the water was under its bed or in the air above it
    KN = r.get('knoll', (1e6, 0, 0)); C_ = np.array(KN[3:] or (1e6, 0)).reshape(-1, 2); ravine_ = lambda P: np.hypot(P[:, None, 0] - C_[None, :, 0], P[:, None, 1] - C_[None, :, 1]).min(1)      # metres from the stream above the falls: its fine net stays as it is
    own_ = np.zeros(n, bool); own_[part[whose == names.index('around_ground')]] = True; mid_ = (lo + hi) / 2; lies |= own_ & (np.hypot(mid_[:, 0] - KN[0], mid_[:, 2] - KN[1]) < KN[2])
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
    past = bank_.past(c[:, 0], c[:, 2]); ground = bank_.up(c[:, 0], c[:, 2]); wet_ = up == 0; up = np.where(wet_, fall(city, c[:, 2]) + np.maximum(0, ground - bank_.water(c[:, 2]) - 0.1) * (past < 0), np.where((past < 0) & (np.ptp(np.stack([B0, B1]), axis=0)[:, [0, 2]].max(1) < 4.5) & (off(c) > r['half'] - 0.2), ground - 0.06, up))      # what grows on its banks, and the boulders that lie on the gravel now
    low_ = np.full(m, 1e9); np.minimum.at(low_, of[stand], lo[stand, 1])
    # flowers and small beds on the banks stay whole and go down with them; the ground there makes room
    middle = (lo + hi) / 2; small = lies & (long_ < 1.8) & (lo[:, 1] > -0.05) & (bank_.past(middle[:, 0], middle[:, 2]) < 0) & (off(middle) > r['half'] - 0.1); sunk = np.where(small, bank_.up(middle[:, 0], middle[:, 2]) - 0.06, 0); tiny = small[part]
    print(city, 'on the banks: small things', int(small.sum()), 'room of the banks', {k: round(float(v.mean()), 2) for k, v in bank_.free.items()}); bed = T[tiny].copy(); bed[:, :, 1] += sunk[part[tiny]][:, None]; bed_ = whose[tiny]; T, whose, part = T[~tiny], whose[~tiny], part[~tiny]
    q = lies[part]; A, a_ = T[q], whose[q]; C, c_, k_ = T[~q], whose[~q], of[part[~q]]
    tag = np.concatenate([A, np.broadcast_to(a_[:, None, None], (len(A), 3, 1)), np.broadcast_to(part[q][:, None, None], (len(A), 3, 1))], 2); land_ = ((A[:, :, 1] > -0.62).all(1) | (a_ == names.index('around_ground'))) & (off(A) < r['half'] + 20).any(1)      # the ground around dives into the river bed: all of it is cut off at the bank, or it stands out of it as dark slabs
    deck = (off(A) < r['half'] - 0.1).all(1) & ~((A[:, 0, 7] > A[:, 0, 6] * 1.2) & (A[:, 0, 7] > A[:, 0, 8] * 1.5));      # lawn is no deck: thin splinters of it hung over the water
    bays = (np.abs(tag[:, :, 2].mean(1) - (r['mouth'][0] + r['mouth'][1]) / 2) < (r['mouth'][1] - r['mouth'][0]) / 2 + 3) & (A[:, :, 0].mean(1) > 0)
    cross_ = bank_.under(A[:, :, 0].mean(1), A[:, :, 2].mean(1)); q = land_ & ~deck & ~cross_ & ~bays; a_ = np.concatenate([a_[~q], (part_ := clip(tag[q], bank_))[:, 0, 14].round().astype(int)]); tag = np.concatenate([tag[~q], part_]); A = np.concatenate([cut(tag[a_ == i], h, 0.05 if n == 'around_ground' else 0.006, lambda T: (off(T) < r['wide'] + 2).any(1) | ((T[:, :, 1] > np.where(T[:, :, 2] < -84, -0.62, 0.05)) & (T[:, :, 1] < 0.3) & (np.abs(T[:, :, 0]) < np.where(T[:, :, 2] < -84, 45, 200))).all(1), lambda T: (off(T) < r['wide'] + 2).any(1)) for i, n in enumerate(names) if (a_ == i).any()]); a_ = np.round(A[:, 0, 14]).astype(int); old = np.cross(A[:, 1, :3] - A[:, 0, :3], A[:, 2, :3] - A[:, 0, :3])
    y = A[:, :, 1].copy(); full = rise(h, A[:, :, 0], A[:, :, 2]); deep = np.clip((y + 0.62) / 0.3, 0, 1); bank = off(A) < r['wide'] + 9          # what lies in the river stays there: its banks become the walls of a gorge
    bridge = (off(A) < r['half'] - 0.1).all(1) & (y > -0.32).all(1); sink = np.where(bank & ~bridge[:, None], deep, 1); A[:, :, 1] = y + full * sink + fall(city, A[:, :, 2]) * (1 - sink)
    new = np.cross(A[:, 1, :3] - A[:, 0, :3], A[:, 2, :3] - A[:, 0, :3]); l = np.linalg.norm(new, axis=1, keepdims=True); new = new / np.maximum(l, 1e-9); s = np.sign((new * A[:, 0, 3:6]).sum(1)); s[s == 0] = 1; A[:, :, 3:6] = (new * s[:, None])[:, None]
    # the small hill behind the falls stays smooth: broken into blocks it looked like crumpled paper
    # grass does not grow on a wall: where a slope became steep the rock shows. Where the hillside as a whole is steep, that is: single steep faces were grey splinters in the meadow
    flat_ = np.abs(old[:, 1]) / np.maximum(1e-9, np.linalg.norm(old, axis=1)); c = A[:, 0, 6:9]; at_ = A[:, :, [0, 2]].mean(1); lean = np.maximum(wide_slope(h, at_), np.abs(new[:, 1])); q = np.flatnonzero((flat_ > 0.97) & (lean < 0.8) & (c[:, 1] > c[:, 0] * 1.05) & (c[:, 1] > c[:, 2] * 1.2) & (np.abs(at_[:, 0]) < 100) & (ravine_(at_) > 8.5)); s_ = np.clip((0.8 - lean[q]) / 0.16, 0, 1)[:, None]; w_ = 0.5 + 0.5 * np.sin(A[q, :, 1].mean(1) * 1.3 + np.sin(at_[q, 0] * 0.21) + np.sin(at_[q, 1] * 0.17))[:, None]; A[q, :, 6:9] = (c[q] * (1 - s_) + (np.array(ROCK[0]) * (1 - w_) + np.array(ROCK[1]) * w_) * s_)[:, None]
    # what is steep becomes rough: the hillsides, and the walls of the stream above the river
    trod = f'tools/raw/{city}/paths.json'; trod = cKDTree(np.array([p for q in json.load(open(trod)) for p in q])); seam = [np.fromfile(f'tools/raw/{city}/{n}.bin', '<f4')[1:].reshape(-1, 9)[:, [0, 2]] for n in ('slope_open',) if os.path.exists(f'tools/raw/{city}/{n}.bin')]; seam = cKDTree(np.concatenate(seam) if seam else np.full((1, 2), 1e6)); L_ = next((q['line'] for q in D['transit'] if q.get('line')), {'x': 1e6, 'portals': [0, 0]})
    B_ = D.get('tunnel', {'x': 1e6, 'z': 0, 'dx': 1, 'dz': 0}); bore = lambda P: ((P[:, 0] - B_['x']) * B_['dx'] + (P[:, 2] - B_['z']) * B_['dz'], np.abs((P[:, 2] - B_['z']) * B_['dx'] - (P[:, 0] - B_['x']) * B_['dz']))
    still = lambda P: (lambda q: (np.abs(q[0]) < 4) & (q[1] < 9.5))(bore(P)) | (trod.query(P[:, [0, 2]])[0] < 2.2) | (seam.query(P[:, [0, 2]])[0] < 0.15) | (np.abs(P[:, 0] - L_['x']) < 9.5) & (P[:, 2] > L_['portals'][0] - 4) & (P[:, 2] < L_['portals'][1] + 4)
    n_ = A[:, 0, 3:6]; mid = A[:, :, :3].mean(1); ground_ = names.index('around_ground'); green_ = A[:, 0, 7] > A[:, 0, 6] * 1.05; grey_ = np.ptp(A[:, 0, 6:9], axis=1) < 0.09
    hill = (a_ == ground_) & ~(A[:, :, 10] < 0).all(1) & (np.abs(n_[:, 1]) < 0.7) & (green_ | grey_) & (np.abs(mid[:, 0]) < 190) & (np.abs(mid[:, 2]) < 190) & (trod.query(mid[:, [0, 2]])[0] > 2.2) & (mid[:, 1] > 1) & (y.max(1) > 1.6) & grey_ & (np.abs(n_[:, 1]) < 0.6) & (ravine_(mid[:, [0, 2]]) > 8.5); done = [A[~hill]]; keep_ = [a_[~hill]]
    walls_ = (a_ != ground_) & (y.min(1) < -1.1) & (y.max(1) > -0.36) & (np.ptp(A[:, :, 1], axis=1) > 2) & (np.abs(n_[:, 1]) < 0.7); old_fall = (a_ != ground_) & (A[:, :, 10] < 0).all(1) & ((np.ptp(y, axis=1) > 0.012) | (np.ptp(A[:, :, 1], axis=1) > 0.3)) & (np.abs(mid[:, 2] - r.get('mouth', [1e9])[0]) < 5)
    if 'mouth' in r: old_fall |= (a_ != ground_) & (A[:, :, 10] < 0).all(1) & (y.max(1) < -0.2) & (y.max(1) > -0.6) & (np.abs(mid[:, 0] - 17) < 12) & (mid[:, 2] > -42) & (mid[:, 2] < r['mouth'][0] + 3)      # and all of it above them: it lay still. Both are ribbons      # where the stream of the town drops the lower falls run (buildFalls() in tools/web/js/gastein.js)
    done[0], keep_[0] = A[~hill & ~walls_ & ~old_fall], a_[~hill & ~walls_ & ~old_fall]
    for mask, much in ((hill, 0.55), (walls_, 0.34)):
        for i in np.unique(a_[mask]):
            T_ = rough(A[mask & (a_ == i)], still, much, 2.1, blocks) if much > 0.5 else rough(A[mask & (a_ == i)], lambda P: np.zeros(len(P), bool), much); nn = np.cross(T_[:, 1, :3] - T_[:, 0, :3], T_[:, 2, :3] - T_[:, 0, :3]); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9); g_ = np.sign((nn * T_[:, 0, 3:6]).sum(1)); g_[g_ == 0] = 1; nn *= g_[:, None]; T_[:, :, 3:6] = nn[:, None]
            c = T_[:, 0, 6:9]; m_ = T_[:, :, :3].mean(1); bare = np.where(c[:, 1] > c[:, 0] * 1.05, np.clip((0.68 - np.abs(nn[:, 1])) / 0.16, 0, 1), 1)[:, None]; stone = layers(m_, np.random.default_rng(3).uniform(-0.45, 0.45, len(m_)))
            if much > 0.5 and len(T_) > 20:      # rock or meadow is decided together with the faces around: a single steep one was a grey splinter in the grass
                size_ = np.linalg.norm(np.cross(T_[:, 1, :3] - T_[:, 0, :3], T_[:, 2, :3] - T_[:, 0, :3]), axis=1); by = cKDTree(m_).query(m_, 16)[1]; w = size_[by]; bare = np.clip(((bare[:, 0][by] * w).sum(1) / w.sum(1) - 0.35) / 0.3, 0, 1)[:, None]
                lush = c[:, 1] > c[:, 0] * 1.05
                if lush.any(): c = np.where(lush[:, None], c, c[lush][cKDTree(m_[lush]).query(m_)[1]])      # the green of its nearest neighbour
            T_[:, :, 6:9] = (c * (1 - bare) + stone * bare)[:, None]; done.append(T_); keep_.append(np.full(len(T_), i))
    # stones that have come down lie at the foot of the rock beside the stream
    like = A[a_ == ground_][0, 0, :14]; q = np.random.default_rng(21); wall = A[walls_]; heap = []
    for t in wall:
        if q.random() < 0.55 or np.ptp(t[:, 1]) < 2: continue
        foot_ = t[np.argmin(t[:, 1])]; w_ = r['y'] + float(fall(city, foot_[2])); n = t[0, 3:6] * (1, 0, 1); n = n / (np.linalg.norm(n) or 1); R = 0.18 + 0.5 * q.random() ** 1.8; heap += boulder(foot_[0] + n[0] * q.uniform(-0.25, 0.4), w_ + R * 0.1, foot_[2] + n[2] * q.uniform(-0.25, 0.4), R, q, like)
    A, a_ = np.concatenate(done), np.concatenate(keep_)
    print(city, 'rough rock: triangles before', int(hill.sum() + walls_.sum()), 'after', sum(len(q) for q in done[1:]))
    foot = (C[:, :, 1] < 0.12) & (low_[k_] < 0.12)[:, None] & ((B1 - B0)[k_, 1] > 2.2)[:, None]; C[:, :, 1] += np.where(foot, np.minimum(rise(h, C[:, :, 0], C[:, :, 2]) - 0.15, up[k_][:, None]), up[k_][:, None])
    ground_ = names.index('around_ground'); more = np.concatenate([bank_.build(like), np.array(heap).reshape(-1, 3, 14)])
    for i, name in enumerate(names):
        out = np.concatenate([A[a_ == i][:, :, :14], C[c_ == i], bed[bed_ == i]] + ([more] if i == ground_ else [])).reshape(-1, 14); out, at = np.unique(np.round(out, 4).astype('<f4'), axis=0, return_inverse=True)
        out.astype('<f4').tofile(f'{folder}/{name}.up'); at.reshape(-1).astype('<i4').tofile(f'{folder}/{name}.ix'); print(name, len(M[i]), '->', len(at.reshape(-1)) // 3)
    if 'pair' in D['extras']:                                # the two who meet on a roof
        a, _, b = D['extras']['pair'][:3]; k = [i for i in range(m) if B0[i, 0] < a < B1[i, 0] and B0[i, 2] < b < B1[i, 2] and B1[i, 1] > 4]; D['extras']['pair_up'] = round(float(max((up[i] for i in k), default=0)), 2); open(f'data/{city}.json', 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))
    print(city, 'raised: parts on the ground', int(lies.sum()), 'things that stand', m, 'on slopes up to', round(float((under.max(1) - under.min(1)).max()), 1), 'm')

if __name__ == '__main__': (field if sys.argv[1] == 'field' else raise_)(*sys.argv[2:])
