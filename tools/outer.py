"""What stands inside a house of the outskirts (tools/clash.py knows only those of the centre), after `OUT=<file> godot ... clash.gd`:
   python3 tools/outer.py <city> <file, without .bin>        exit code 1 if there is something"""
import collections, json, math, sys
import numpy as np
city, src = sys.argv[1:3]; d = json.load(open(f'data/{city}.json'))
D = np.fromfile(src + '.bin', np.float32).reshape(-1, 10); names = open(src + '.txt').read().split(); T = D[:, :9].reshape(-1, 3, 3); who = D[:, 9].astype(int)
M = T.mean(1); high = T[:, :, 1].max(1) > 0.6; M, who = M[high], who[high]; found = collections.defaultdict(set); G = 8.0; grid = collections.defaultdict(list)
for i, (a, b) in enumerate(np.floor(M[:, [0, 2]] / G).astype(int)): grid[a, b].append(i)
houses = [a[i:i + 6] for a in d['around']['houses'].values() for i in range(0, len(a), 7)]
for x, z, ry, w, deep, h in houses:
    k = [i for a in (-1, 0, 1) for b in (-1, 0, 1) for i in grid.get((math.floor(x / G) + a, math.floor(z / G) + b), ())]
    if not k: continue
    p = M[k]; dx, dz = p[:, 0] - x, p[:, 2] - z; c, s = math.cos(ry), math.sin(ry); u, v = dx * c - dz * s, dx * s + dz * c
    for i in np.array(k)[(abs(u) < w / 2 - 0.15) & (abs(v) < deep / 2 - 0.15) & (p[:, 1] < h - 0.1)]: found[names[who[i]]].add((x, z))
print(city, len(houses), 'houses outside;', {n: (len(v), sorted(v)[:4]) for n, v in found.items()} or 'nothing stands in them'); sys.exit(bool(found))
