"""Does a plane of the airport fly through houses, towers or trees? Compares its round (scripts/flight.gd) with everything that stands in and around a town.

     godot --headless --path . --script res://tools/fly.gd -- path=/tmp/fly.json; python tools/fly_clear.py /tmp/fly.json <city> [...]     ends with 1 if something is in the way"""
import glob, json, math, os, sys
import numpy as np
from scipy.spatial import cKDTree

SPAN, ROOM = 5.2, 1.2      # half its width, and so much air below it
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

def look(city, path):
    D = json.load(open(f'{ROOT}/data/{city}.json', encoding='utf-8')); air = next((t for t in D.get('transit', []) if t['id'] == 'airport'), None)
    if not air: return 0
    c, s = math.cos(air['ry']), math.sin(air['ry']); P = np.array(path, float); W = np.c_[air['x'] + P[:, 0] * c + P[:, 2] * s, P[:, 1], air['z'] - P[:, 0] * s + P[:, 2] * c]; up = P[:, 1] > 0.6; tree = cKDTree(W[:, (0, 2)]); worst = []
    lots = {q['name']: np.array(q['at']).reshape(-1, 16) for q in D['trees'] if len(q['at'])}
    for f in glob.glob(f'{ROOT}/tools/raw/{city}/*.bin'):
        name = os.path.basename(f)[:-4]; v = np.fromfile(f, '<f4')[1:]
        if len(v) % 27 or not (name.startswith(('static', 'around', 'pockets', 'afar', 'skyline')) or name in lots): continue
        Q = v.reshape(-1, 9)[:, :3].astype(float)
        if name in lots: Q = np.concatenate([Q @ a.reshape(4, 4).T[:3, :3].T + a[12:15] for a in lots[name]])
        Q = Q[Q[:, 1] > 2]
        if not len(Q): continue
        near = tree.query_ball_point(Q[:, (0, 2)], SPAN)
        for q, ix in zip(Q, near):
            ix = [i for i in ix if up[i]]
            if ix:
                low = min(W[i, 1] for i in ix) - ROOM - q[1]
                if low < 0: worst.append((low, name, *q, W[min(ix, key=lambda i: W[i, 1]), 1]))
    seen = {}
    for low, name, x, y, z, h in sorted(worst):
        key = (round(x / 12), round(z / 12))
        if key not in seen: seen[key] = f'    {city}: {name} at ({x:.0f}, {z:.0f}) is {y:.0f} high, the plane flies at {h:.0f}'
    print('\n'.join(list(seen.values())[:14])); print(city, len(seen), 'places a plane would fly through'); return len(seen)

if __name__ == '__main__': path = json.load(open(sys.argv[1])); sys.exit(any([look(c, path) for c in sys.argv[2:]]))
