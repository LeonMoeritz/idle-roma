"""Takes away the trees whose trunk or crown would grow through a house of the outskirts: the houses came later than some of the trees.
   python3 tools/clear_trees.py <city> ...        after tools/outskirts.py; needs tools/raw/<city>. Rewrites "trees" in data/<city>.json"""
import collections, json, math, os, sys
import numpy as np
for city in sys.argv[1:]:
    path = f'data/{city}.json'; D = json.load(open(path, encoding='utf-8')); G = 8.0; grid = collections.defaultdict(list); gone = {}
    for a in D.get('around', {}).get('houses', {}).values():
        for i in range(0, len(a), 7): grid[math.floor(a[i] / G), math.floor(a[i + 1] / G)].append(a[i:i + 6])
    for t in D['trees']:
        f = f'tools/raw/{city}/{t["name"]}.bin'
        if t['name'].startswith('around') or not os.path.exists(f): continue
        v = np.fromfile(f, '<f4')[1:].reshape(-1, 9)[:, :3]; v = np.unique(np.round(v[v[:, 1] > 0.2], 1), axis=0); keep = []; n = 0
        for i in range(0, len(t['at']), 16):
            a = t['at'][i:i + 16]; x, z = a[12], a[14]; cell = (math.floor(x / G), math.floor(z / G)); near = [h for p in (-1, 0, 1) for q in (-1, 0, 1) for h in grid.get((cell[0] + p, cell[1] + q), ())]
            if near:
                p = v @ np.array([a[0:3], a[4:7], a[8:11]]) + np.array([x, 0, z])
                def cuts(h): dx, dz, c, s = p[:, 0] - h[0], p[:, 2] - h[1], math.cos(h[2]), math.sin(h[2]); return bool(((abs(dx * c - dz * s) < h[3] / 2 - 0.05) & (abs(dx * s + dz * c) < h[4] / 2 - 0.05) & (p[:, 1] < h[5] + 0.3)).any())
                if any(cuts(h) for h in near): n += 1; continue
            keep += a
        t['at'] = keep; gone[t['name']] = (n, len(keep) // 16)
    open(path, 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':'))); print(city, 'trees taken out of houses, left:', gone)
