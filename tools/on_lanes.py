#!/usr/bin/env python3
"""Does anything stand where cars drive? Looks at what stands in a city between knee and head (tools/solid.gd) along every lane.

        OUT=solid.bin godot --headless --path . --script res://tools/solid.gd -- <city>
        python3 tools/on_lanes.py <city> solid.bin

Prints the places and how close to the middle of the lane it stands; a car is 1.0 wide (needs numpy)
"""
import json, os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from solid_map import Solid

city = sys.argv[1]
S = Solid(sys.argv[2], 0.1)
paths = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data', city + '_streets.json')))['traffic']['paths']
HALF = 0.5
found = {}
for path in paths:
    if path.get('up'): continue
    line = np.array(path['pts'], float)
    for p, q in zip(line[:-1], line[1:]):
        way = q[:2] - p[:2]; l = np.linalg.norm(way)
        if l < 1e-6 or len(p) > 2 and max(p[2], q[2]) > 0.8: continue
        side = np.array([-way[1], way[0]]) / l
        for t in np.arange(0, l, 0.1) / l:
            offs = np.arange(-HALF, HALF + 0.01, 0.05); at = p[:2] + way * t + offs[:, None] * side
            hit = S.hits(at, True)
            if hit.any():
                k = np.abs(offs[hit]).min(); w = at[hit][np.abs(offs[hit]).argmin()]; key = tuple(np.round(w / 1.5).astype(int))
                if key not in found or k < found[key][0]: found[key] = (k, w[0], w[1], '%s>%s' % (path.get('a', 'ring'), path.get('b', 'ring')))
print('%s: something stands in a lane at %d places%s' % (city, len(found), ''.join('\n  (%.1f, %.1f) %.2f from its middle, %s' % (x, z, k, n) for k, x, z, n in sorted(found.values())[:int(os.environ.get('TOP', 12))])))
