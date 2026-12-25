"""What stands in the way of a road on pillars (tools/web/js/decks.js)? Nothing may stick through its carriageway.

     python tools/deck_clear.py <city> [...]     after tools/pockets.py; ends with 1 if something is wrong"""
import glob, json, os, sys
import numpy as np
import shapely
from scipy.spatial import cKDTree

HALF = 2.05         # half the carriageway between the parapets, narrower at the foot of the ramp
ROOM = 2.6          # so high a bus is

def look(city):
    raw = f'tools/raw/{city}/'; decks = json.load(open(raw + 'town.json')).get('decks') or []; wrong = 0
    if not decks: return 0
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); lots = {q['name']: np.array(q['at']).reshape(-1, 16) for q in D['trees']}
    for e in decks:
        P = np.array([[p[0], p[1], p[-1]] for p in e['pts']]); s = np.r_[0, np.cumsum(np.hypot(*np.diff(P[:, :2], axis=0).T))]; d = np.arange(0, s[-1], 0.25); L = np.stack([np.interp(d, s, P[:, k]) for k in range(3)], 1); L = L[L[:, 2] > 0.12]; near = cKDTree(L[:, :2])
        for f in sorted(glob.glob(raw + '*.bin')):
            name = os.path.basename(f)[:-4]; v = np.fromfile(f, '<f4')[1:]
            if len(v) % 27 or name.startswith('around_house') or name.startswith('around_far'): continue
            V = v.reshape(-1, 3, 9)
            if os.path.exists(f[:-4] + '.what'): V = V[np.fromfile(f[:-4] + '.what', np.uint8) > 0]
            V = V[:, :, :3].astype(float)
            if name in lots: V = np.concatenate([np.einsum('ij,tkj->tki', a.reshape(4, 4).T[:3, :3], V) + a[12:15] for a in lots[name] if near.query(a[[12, 14]])[0] < 8] or [np.zeros((0, 3, 3))])
            elif name in ('boats', 'birds', 'balloons') or not name.startswith(('static', 'around_ground', 'pockets')): continue
            if not len(V): continue
            W = np.array([(1, 0, 0), (0, 1, 0), (0, 0, 1), (.5, .5, 0), (0, .5, .5), (.5, 0, .5), (.33, .33, .34)]); Q = np.einsum('qk,tkj->tqj', W, V); r, i = near.query(Q[:, :, (0, 2)]); up = Q[:, :, 1] - L[i, 2]
            bad = ((r < np.where(L[i, 2] < 1.5, 1.9, HALF)) & (up > 0.16) & (up < ROOM)).any(1)
            if bad.any(): wrong += 1; m = V[bad].mean(1); print(f"    {city} {e['a']}-{e['b']}: {bad.sum()} triangles of {name} stand on the road at", sorted({(int(round(x / 3) * 3), int(round(z / 3) * 3)) for x, _, z in m})[:8])
    print(city, len(decks), 'roads on pillars,', wrong, 'things in their way'); return wrong

if __name__ == '__main__': sys.exit(any([look(c) for c in sys.argv[1:]]))
