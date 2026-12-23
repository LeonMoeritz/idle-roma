"""Finds places where two surfaces of different colour lie in each other or on the same height: from there come jagged wedges that flicker
when the camera moves. Reads what tools/flicker.gd has written.

     python tools/flicker.py <folder> <city>...        prints the places, biggest first; needs numpy and scipy"""
import sys
import numpy as np
from scipy.ndimage import label

STEP, NEAR = 0.15, 0.0045       # metres between the samples; surfaces closer than that fight for the same pixel

def samples(t):
    """Every point of the grid inside every triangle: cell, height, triangle"""
    x, z = t[:, (0, 3, 6)], t[:, (2, 5, 8)]; i0, i1 = np.ceil(x.min(1) / STEP).astype(int), np.floor(x.max(1) / STEP).astype(int); j0, j1 = np.ceil(z.min(1) / STEP).astype(int), np.floor(z.max(1) / STEP).astype(int); out = []
    for n in np.nonzero((i1 >= i0) & (j1 >= j0))[0]:
        a, b, c = t[n, :3], t[n, 3:6], t[n, 6:9]; X, Z = np.meshgrid(np.arange(i0[n], i1[n] + 1), np.arange(j0[n], j1[n] + 1)); px, pz = X * STEP + 0.0031, Z * STEP + 0.0017
        d = (b[0] - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (b[2] - a[2])
        if abs(d) < 1e-9: continue
        u = ((px - a[0]) * (c[2] - a[2]) - (c[0] - a[0]) * (pz - a[2])) / d; v = ((b[0] - a[0]) * (pz - a[2]) - (px - a[0]) * (b[2] - a[2])) / d; m = (u > 1e-4) & (v > 1e-4) & (u + v < 1 - 1e-4)
        if m.any(): out.append(np.stack([X[m], Z[m], a[1] + u[m] * (b[1] - a[1]) + v[m] * (c[1] - a[1]), np.full(m.sum(), n)], 1))
    return np.concatenate(out)

def places(folder, city, far=175):
    t = np.fromfile(f'{folder}/{city}.flat', np.float32).reshape(-1, 12); m = t[:, [0, 2, 3, 5, 6, 8]]; t = t[abs(m).max(1) < far]
    q = samples(t.astype(float)); key = (q[:, 0] + 4000) * 8000 + q[:, 1] + 4000; o = np.lexsort((-q[:, 2], key)); q, key = q[o], key[o]
    same = key[1:] == key[:-1]; top = np.r_[True, ~same]; gap = np.r_[9.0, q[:-1, 2] - q[1:, 2]]; free = top | (gap > 0.25)       # nothing lies on it
    c = t[q[:, 3].astype(int), 9:12]; bad = same & free[:-1] & (q[:-1, 2] - q[1:, 2] < NEAR) & (abs(c[1:] - c[:-1]).max(1) > 0.025); k = np.nonzero(bad)[0]
    grid = np.zeros((3000, 3000), bool); i, j = (q[k, 0] + 1500).astype(int), (q[k, 1] + 1500).astype(int); grid[i, j] = True; L, n = label(grid, np.ones((3, 3))); out = []
    if not len(k): return []
    lab = L[i, j]; hexa = lambda v: '#' + ''.join('%02x' % round(min(1, x) * 255) for x in v)
    for l in range(1, n + 1):
        w = k[lab == l]
        if len(w) > 3: out.append((len(w) * STEP ** 2, *(q[w, :2].mean(0) * STEP), q[w, 2].mean(), hexa(c[w[len(w) // 2]]), hexa(c[w[len(w) // 2] + 1])))
    return sorted(out, reverse=True)

if __name__ == '__main__':
    for city in sys.argv[2:]:
        P = places(sys.argv[1], city); print(f'{city}: {len(P)} places where surfaces lie in each other, {sum(p[0] for p in P):.1f} square metres')
        for p in P[:25]: print('   %6.2f m2 at %7.1f %7.1f, height %5.2f  %s in %s' % p)
