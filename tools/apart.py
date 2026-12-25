"""The houses out of the centre stand beside each other, not in each other: python3 tools/apart.py <city> [...]
Where two footprints overlap, each gives way on the side that faces the other, half as much as they overlap. Nothing moves to where no house stood, so that streets and
lawns stay as they are. What would get too narrow for that is left out: the one that is more in the way goes first. Changes "around" in data/<city>.json; the last word after tools/outskirts.py."""
import json, math, sys
import numpy as np
from scipy.spatial import cKDTree

LEAST, GAP = 3.9, -0.04      # a house is at least so wide and deep; walls of a row may be this far in each other, and houses at an angle
EAVES = 0.45                # keep room for the edges of their roofs

def sides(h): c, s = math.cos(h[2]), math.sin(h[2]); return np.array([[c, -s], [s, c]])      # along the width, along the depth
def reach(h, n): u = sides(h); return abs(u[0] @ n) * h[3] / 2 + abs(u[1] @ n) * h[4] / 2
def overlap(a, b):
    """how far a and b are in each other, and the direction from a to b in which that is least"""
    d = np.array([b[0] - a[0], b[1] - a[1]]); best = (9e9, None); gap = GAP if abs(math.sin(2 * (a[2] - b[2]))) < 0.17 else EAVES
    for n in [*sides(a), *sides(b)]:
        p = d @ n; e = reach(a, n) + reach(b, n) - abs(p) + gap
        if e <= 0: return 0.0, None
        if e < best[0]: best = (e, n if p >= 0 else -n)
    return best
def cut(h, n, by):
    """the wall of h that faces n steps back so that h reaches `by` less in that direction"""
    u = sides(h); k = 0 if abs(u[0] @ n) >= abs(u[1] @ n) else 1; f = abs(u[k] @ n); by = by / f; s = 1 if u[k] @ n > 0 else -1; h[3 + k] -= by; h[0] -= u[k][0] * s * by / 2; h[1] -= u[k][1] * s * by / 2
def least(h): return LEAST if min(h[3:5]) >= LEAST - .05 else 2.6      # a pencil in a gap (Hong Kong) is narrower from the start, and gives way first
def pairs(H):
    P = cKDTree(np.array([h[:2] for h in H])); return [(i, j, *q) for i, j in P.query_pairs(13) for q in [overlap(H[i], H[j])] if q[0] > 0.01]

def main(city):
    file = f'data/{city}.json'; D = json.load(open(file, encoding='utf-8')); A = D['around']['houses']; H = [[*q[i:i + 7], name] for name, q in A.items() for i in range(0, len(q), 7)]; n = len(H); gone = 0
    if not H: return
    first = pairs(H)
    for _ in range(40):
        P = pairs(H)
        if not P: break
        need = {}      # first those that would have to give up too much
        for i, j, e, d in P:
            for a in (i, j): need[a] = need.get(a, 0) + e
        out = set()
        for i, j, e, d in sorted(P, key=lambda q: -q[2]):
            if i in out or j in out: continue
            if e > 2.6 or min(min(H[a][3:5]) - least(H[a]) for a in (i, j)) - e / 2 < 0: out.add(max((i, j), key=lambda a: (least(H[a]) < LEAST, need[a], -H[a][3] * H[a][4]))); continue
            cut(H[i], d, e / 2); cut(H[j], -d, e / 2)
        gone += len(out); H = [h for i, h in enumerate(H) if i not in out]
    for name in A: A[name] = [round(v, 3) if k < 6 else v for h in H if h[7] == name for k, v in enumerate(h[:7])]
    json.dump(D, open(file, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':')); print(city, n, 'houses,', len(first), 'pairs in each other ->', len(pairs(H)), ',', gone, 'left out')

for c in sys.argv[1:]: main(c)
