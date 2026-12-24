"""No light stands on the carriageway. The lights without a crossing in front of them stand where tools/export.js puts them, two metres and a
half beside the end of the lane; where the corner is rounded that is still the road.

    python tools/posts.py <city>      after tools/crossings.py, and at any time later on its own (needs shapely, and tools/raw/<city>/shapes.json)

Such a light moves back along its lane, no further than it has to, until it stands on the pavement beside it, and the line to stop at with it
("line": metres before the end of the lane, for scripts/traffic.gd). Only data/<city>_streets.json is written."""
import json, sys
import numpy as np
import shapely
from shapely.geometry import LineString, Point

OFF, WALL, APART = 0.45, 0.4, 0.8      # metres from the kerb, from a wall, from a tree or another light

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
    json.dump(T, open(path, 'w', encoding='utf-8'), separators=(',', ':')); print(city, 'lights moved off the road:', said or 'none')

main(sys.argv[1])
