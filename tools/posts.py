"""No light, no sign and nobody on foot stands on the carriageway. The lights without a crossing in front of them stand where tools/export.js puts them, two metres and a
half beside the end of the lane; where the corner is rounded that is still the road.

    python tools/posts.py <city>      after tools/crossings.py, and at any time later on its own (needs shapely, and tools/raw/<city>/shapes.json)

Such a light moves back along its lane, no further than it has to, until it stands on the pavement beside it, and the line to stop at with it
("line": metres before the end of the lane, for scripts/traffic.gd). 
Where a corner is rounded a strip of road was still pavement on the walking map ("cells" in data/<city>_streets.json): people stepped on it and
scripts/roads.gd put signs there. Those cells are closed, except the few that a planned way leads over. Only data/<city>_streets.json is written."""
import json, sys
import numpy as np
import shapely
from shapely.geometry import LineString, Point

OFF, WALL, APART = 0.45, 0.4, 0.8      # metres from the kerb, from a wall, from a tree or another light

def runs(cells): return [int(x) for q in np.split(cells, np.flatnonzero(np.diff(cells) > 1) + 1) if len(q) for x in (q[0], len(q))]

def close(city, T, D, tar):
    """Takes the carriageway out of the walking map"""
    g = D['grid']; W, H, S, X0, Z0 = (g[k] for k in ('W', 'H', 'S', 'X0', 'Z0')); ok = np.fromfile(f'data/{city}_walk.bin', np.uint8)[:W * H].copy()
    full = lambda flat: np.concatenate([np.arange(a, a + n) for a, n in np.array(flat, int).reshape(-1, 2)] or [np.zeros(0, int)]).astype(int)
    paved = full(T['paved']); ok[full(T['cells'])] = 0; ok[paved] = 1
    for q in T['stripes']: ok[full(q)] = 3
    at = np.flatnonzero((ok == 1) | (ok == 2)); x, z = X0 + (at % W + .5) * S, Z0 + (at // W + .5) * S; m = shapely.contains_xy(tar, x, z); at, x, z = at[m], x[m], z[m]
    ways = T.get('ways') or D['ways']; ways = [w for v in ways.values() for w in v] + T.get('errands', D['errands'])
    lines = shapely.multilinestrings([shapely.linestrings(np.array(w, float).reshape(-1, 2)) for w in ways if len(w) >= 4]); keep = shapely.distance(lines, shapely.points(x, z)) < 0.5; at = at[~keep]
    T['cells'] = T['cells'] + runs(at); T['paved'] = runs(np.setdiff1d(paved, at)); return f'{len(at) * S * S:.0f} m2 of road are no pavement any more, {keep.sum() * S * S:.0f} m2 stay for a way that leads over them'

def main(city):
    path = f'data/{city}_streets.json'; T = json.load(open(path, encoding='utf-8')); D = json.load(open(f'data/{city}.json', encoding='utf-8')); G = json.load(open(f'tools/raw/{city}/shapes.json'))
    tar, built, river = (shapely.from_wkt(G[k]) if G.get(k) else shapely.Polygon() for k in ('tar', 'built', 'river')); [shapely.prepare(g) for g in (tar, built, river)]
    lanes = {(q['a'], q['b']): LineString(q['pts']) for q in T['traffic']['paths'] if 'a' in q}
    arms = [(j['node'], a) for j in T['signals'] for a in j['arms'] if a.get('post')]; taken = [a['post'][:2] for _, a in arms] + [a['twin'] for _, a in arms if a.get('twin')] + [[t['at'][i + 12], t['at'][i + 14]] for t in D['trees'] for i in range(0, len(t['at']), 16)]
    said = []
    for node, a in arms:
        p = Point(a['post'][:2]); lane = lanes.get((a['from'], node))
        if a['zebra'] >= 0 or lane is None or not tar.intersects(p.buffer(OFF - 0.2)): continue
        others = shapely.MultiPoint([q for q in taken if q != a['post'][:2]]); best = None
        for back in np.arange(0, min(9, lane.length - 1), 0.25):
            e = np.array(lane.interpolate(lane.length - back).coords[0]); b = np.array(lane.interpolate(lane.length - back - 0.8).coords[0]); f = (e - b) / np.hypot(*(e - b)); right = np.array([-f[1], f[0]])
            for side in np.arange(1.2, 4.6, 0.1):
                v = e + right * side; q = Point(v)
                if tar.distance(q) < OFF: continue
                if built.distance(q) > WALL and river.distance(q) > 0.6 and others.distance(q) > APART: best = back, v, f
                break      # the first bit of pavement beside the lane or none
            if best: break
        if not best: said.append(f'{a["from"]}>{node}: no place'); continue
        back, v, f = best; said.append(f'{a["from"]}>{node}: {np.hypot(*(v - a["post"][:2])):.1f} m, {back:.1f} m before the end of the lane'); taken.append([float(x) for x in v])
        a['post'] = [round(float(v[0]), 3), round(float(v[1]), 3), round(float(np.arctan2(-f[0], -f[1])), 3)]
        if back > 0.7: a['line'] = round(float(back), 2)
    shut = close(city, T, D, tar)
    json.dump(T, open(path, 'w', encoding='utf-8'), separators=(',', ':')); print(city, 'lights moved off the road:', said or 'none', '\n   ', shut)

main(sys.argv[1])
