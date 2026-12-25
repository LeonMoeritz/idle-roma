"""Does every street have one middle line, and does every piece of road belong to a street? Looks at the ground of the models from above.

     python tools/one_line.py <city> [...]     after tools/outskirts.py; ends with 1 if something is wrong

   rows   two rows of dashes side by side, closer than two carriageways need: two streets lie in each other
   loose  a dash or a stripe of a crossing with no road under it, and road that hangs together with no other
   old    what is left of the country roads of tools/export.js where the streets of tools/street_net.py have taken their place"""
import collections, json, os, sys
import numpy as np
import shapely
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from scipy.spatial import cKDTree
from lanes_on_road import inside
from town_ground import STYLE, rgb

BESIDE = 5.0        # metres; two streets with a kerb between them are 6 apart
ROW = 6             # so many dashes side by side with others are no chance

def groups(P, r):
    """Which points hang together, nobody farther than r from the next"""
    q = cKDTree(P).query_pairs(r, output_type='ndarray'); return connected_components(coo_matrix((np.ones(len(q)), (q[:, 0], q[:, 1])), shape=(len(P), len(P))))[1]

def look(city):
    raw = f'tools/raw/{city}/'; own = 'static%s' % json.load(open(raw + 'town.json'))['ground']; V = []; names = sorted(f[:-4] for f in os.listdir(raw) if f.startswith('static') and f.endswith('.bin')); wrong = 0
    for n in [*names, 'around_ground']:
        v = np.fromfile(raw + n + '.bin', '<f4')[1:].reshape(-1, 3, 9)
        if os.path.exists(raw + n + '.what'): v = v[np.fromfile(raw + n + '.what', np.uint8) > 0]      # 0 = not in the game
        if n == own: v = v[inside(city, v[:, :, 0].mean(1), v[:, :, 2].mean(1))]
        V.append(v[(np.ptp(v[:, :, 1], 1) < 2e-3) & (v[:, 0, 1] > 0.1) & (v[:, 0, 1] < 0.16)])
    v = np.concatenate(V); P, c = v[:, :, (0, 2)].astype(float), v[:, 0, 3:6]; y = v[:, 0, 1]
    # paint: two triangles that are a rectangle together
    sides = lambda t: np.stack([t[:, (k + 1) % 3] - t[:, k] for k in range(3)], 1)
    pale = np.flatnonzero((c.min(1) > 0.74) & (y > 0.13)); pale = pale[:-1][np.diff(pale) == 1]; E, F = sides(P[pale]), sides(P[pale + 1]); i = np.arange(len(pale)); l = np.linalg.norm(E, axis=2); o = np.argsort(l, 1); h, h2 = o[:, 2], np.linalg.norm(F, axis=2).argmax(1)
    mid, mid2 = P[pale][i, h] + E[i, h] / 2, P[pale + 1][i, h2] + F[i, h2] / 2; same = np.abs(mid - mid2).max(1) < 2e-3; mid = mid[same]; wide, long = l[i, o[:, 0]][same], l[i, o[:, 1]][same]; u = E[i, o[:, 1]][same] / np.maximum(long, 1e-9)[:, None]
    dash = (abs(long - 1.05) < 0.1) & (abs(wide - 0.13) < 0.03) | (long > 4) & (long < 8) & (wide < 0.26); bar = (abs(long - 1.15) < 0.1) & (abs(wide - 0.36) < 0.04)
    D, U = mid[dash], u[dash]; hit = np.zeros(len(D), bool)
    if len(D):
        q = cKDTree(D).query_pairs(BESIDE + 1, output_type='ndarray'); d = D[q[:, 1]] - D[q[:, 0]]; w = U[q[:, 0]]; along = np.abs((d * w).sum(1)); off = np.abs(d[:, 0] * w[:, 1] - d[:, 1] * w[:, 0]); turn = np.abs(w[:, 0] * U[q[:, 1], 1] - w[:, 1] * U[q[:, 1], 0])
        bad = (along < 1.3) & (off > 0.25) & (off < BESIDE) & (turn < 0.42); hit[q[bad].ravel()] = True
    if hit.any():
        g = groups(D[hit], 5)
        for k in range(g.max() + 1):
            p = D[hit][g == k]
            if len(p) >= ROW: wrong += 1; print(f'    rows: {len(p)} dashes beside others, x {p[:, 0].min():.0f} to {p[:, 0].max():.0f}, z {p[:, 1].min():.0f} to {p[:, 1].max():.0f}')
    # road: the colour of the streets
    tar = np.array(rgb(STYLE[city]['tar'])); f = c / tar; road = (np.ptp(f, axis=1) < 0.035) & (abs(f.mean(1) - 1) < 0.2) & (y < 0.135); T = shapely.polygons(P[road]); T = T[shapely.area(T) > 1e-4]
    G = shapely.unary_union(shapely.buffer(T, 0.02, quad_segs=1)); parts = sorted(shapely.get_parts(G), key=lambda p: -p.area); shapely.prepare(G)
    for p in parts[1:]:
        m = p.centroid
        if p.area > 1.0 and max(abs(m.x), abs(m.y)) < 195: wrong += 1; print(f'    loose: {p.area:.0f} m2 of road on their own at {m.x:.0f}, {m.y:.0f}')
    for what, sel in (('dash', dash), ('stripe', bar)):
        p = mid[sel]; p = p[~shapely.contains_xy(G.buffer(0.1), p[:, 0], p[:, 1])] if len(p) else p
        if len(p):
            g = groups(p, 6)
            for k in range(g.max() + 1): wrong += 1; q = p[g == k]; print(f'    loose: {len(q)} x {what} with no road below at {q[:, 0].mean():.0f}, {q[:, 1].mean():.0f}')
    land = [n for n in names if n != own]; old = collections.Counter()      # the export draws them over 250 metres and more
    for n in land if city != 'gastein' else []:      # there the mountains stand on them
        v = np.fromfile(raw + n + '.bin', '<f4')[1:].reshape(-1, 3, 9)
        if len(v) and abs(v[:, :, 0]).max() > 250 and (abs(v[:, :, 1] - 0.124) < 1e-3).all(1).sum() > 50 and os.path.exists(raw + n + '.what'):
            m = (np.fromfile(raw + n + '.what', np.uint8) == 1) & (v[:, :, 1].min(1) > 0.06) & (v[:, :, 1].max(1) > 0.118) & (v[:, :, 1].max(1) < 0.142); old[n] = int(m.sum())
    if sum(old.values()): wrong += 1; print('    old:', sum(old.values()), 'triangles of the country roads of the export')
    print(city, int(dash.sum()), 'dashes,', int(bar.sum()), 'stripes,', len(parts), 'pieces of road:', wrong or 'nothing', 'wrong'); return wrong

if __name__ == '__main__': sys.exit(any([look(c) for c in sys.argv[1:]]))
