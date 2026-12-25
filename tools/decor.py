"""Free places for the statue and the street clocks that gems buy (scripts/decor.gd): nothing stands there, nobody walks there and no car comes close.

    godot --headless --path . -- shot=none check=/tmp/paris.tri city=paris look=5 transit=6 service=3 desks=1 lines=5 run=1
    python3 tools/decor.py paris /tmp/paris.tri          (after a city was built anew, but not Rome, see scripts/decor_rome.gd; needs numpy, scipy and pillow)

It writes that city's part of data/decor.json: "statue": [x, z], "clocks": [[x, z], ...]"""
import json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt as edt, map_coordinates

city, dump = sys.argv[1:3]
D = json.load(open(f'data/{city}.json')); g = D['grid']; S, X0, Z0, W, H = (g[k] for k in ('S', 'X0', 'Z0', 'W', 'H'))
walk = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:W * H].reshape(H, W) > 0
names = json.load(open(dump + '.json')); tris = []
with open(dump, 'rb') as f:
    for n in names:
        k = np.frombuffer(f.read(4), np.uint32)[0]; t = np.frombuffer(f.read(int(k) * 36), np.float32).reshape(-1, 3, 3)
        tris.append(t)
T = np.concatenate(tris)
at = lambda p: ((p[0] - X0) / S, (p[1] - Z0) / S)
def ink(sel):
    im = Image.new('L', (W, H)); d = ImageDraw.Draw(im)
    for t in T[sel]: d.polygon([at((p[0], p[2])) for p in t], fill=1, outline=1)
    return np.asarray(im) > 0
if 'rise' in D:      # the town on the mountain: heights count from the ground below
    r = D['rise']; h = np.fromfile(f'data/{city}_rise.bin', np.uint16).reshape(r['n'], r['n']) / 100
    T = T.copy(); T[:, :, 1] -= map_coordinates(h, [(T[:, :, 2] + r['half']) / r['S'], (T[:, :, 0] + r['half']) / r['S']], order=1, mode='nearest')
lo, hi = T[:, :, 1].min(1), T[:, :, 1].max(1)
n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0]); level = abs(n[:, 1]) > 0.97 * np.linalg.norm(n, axis=1)
things = ink((hi > 0.3) & (lo < 5)).copy(); high = ink((hi > 2.2) & (lo < 30)).copy(); ground = ink(level & (lo > -0.02) & (hi < 0.26) if 'rise' not in D else (lo > -0.4) & (hi < 0.4))
road = Image.new('L', (W, H)); d = ImageDraw.Draw(road)
for q in D['traffic']['paths']: d.line([at(p) for p in q['pts']], fill=1, width=2)
for q in D['trees']:
    for i in range(0, len(q['at']), 16):
        if q['name'].startswith('around_low'): continue
        x, z = at((q['at'][i + 12], q['at'][i + 14])); a = 1.2 / S
        if 0 < x < W and 0 < z < H: high[int(max(0, z - a)):int(z + a) + 1, int(max(0, x - a)):int(x + a) + 1] = things[int(max(0, z - a)):int(z + a) + 1, int(max(0, x - a)):int(x + a) + 1] = True
away = lambda m: edt(~m) * S
gx, gz = np.meshgrid(X0 + (np.arange(W) + .5) * S, Z0 + (np.arange(H) + .5) * S)
for q in D['sites'].values():      # not in the grounds of a sight: guests walk about there, and it looks different with every star
    c, s = np.cos(q['ry']), np.sin(q['ry']); a, b = gx - q['x'], gz - q['z']
    things |= (abs(a * c - b * s) < q['w'] / 2 + 0.6) & (abs(a * s + b * c) < q['d'] / 2 + 0.6)
room, street, feet, solid = away(things), away(np.asarray(road) > 0), away(walk), away(~ground)
near = lambda x, z: min(np.hypot(q['x'] - x, q['z'] - z) for q in D['sites'].values())
m = D['map']
def places(r, step, lo_street, hi_street, worth, many, apart):
    good = (room > r + 0.3) & (feet > step) & (solid > r) & (street > lo_street) & (street < hi_street)
    out = []
    for j, i in np.argwhere(good):
        x, z = X0 + (i + .5) * S, Z0 + (j + .5) * S
        if abs(x - m['x']) > m['a'] * .8 or abs(z - m['z']) > m['b'] * .8: continue
        hidden = any(high[min(H - 1, int(j + k * 3)), min(W - 1, int(i + k * 3))] for k in range(1, 9))      # behind something, seen from the south-east, where the camera stands at first
        out.append((worth(x, z, j, i) + 40 * hidden, x, z))
    out.sort(); took = []
    for _, x, z in out:
        if len(took) < many and all(np.hypot(x - a, z - b) > apart for a, b in took): took.append((round(float(x), 2), round(float(z), 2)))
    print(city, int(good.sum()), 'cells,', took); return took
statue = places(0.9, 0.7, 3.5, 14, lambda x, z, j, i: near(x, z) + 0.35 * np.hypot(x - m['x'], z - m['z']) - 2 * min(3, room[j, i]), 1, 1)
if statue: room = np.minimum(room, np.hypot(gx - statue[0][0], gz - statue[0][1]) - 5)
clocks = places(0.6, 0.35, 2.9, 5.5, lambda x, z, j, i: near(x, z) + 0.5 * np.hypot(x - m['x'], z - m['z']), 5, 24)
F = 'data/decor.json'; J = json.load(open(F)) if os.path.exists(F) else {}
J[city] = {'statue': statue[0] if statue else [], 'clocks': clocks}
open(F, 'w').write('{\n' + ',\n'.join(f' {json.dumps(k)}: {json.dumps(v)}' for k, v in J.items()) + '\n}\n')
