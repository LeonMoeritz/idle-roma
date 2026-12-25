"""Two lanes each way where the plan says `lanes: 2` (`grand` in tools/web/js/streets.js).

    python3 tools/two_lanes.py shanghai      (after tools/crossings.py; twice in a row changes nothing)

The exporter knows one path for each direction, in the middle of its half of the road. Here it becomes two: "R" at the kerb, in the
place of the old one, and "L" beside the strip in the middle, at the end of the list. Turns are made anew for all that may be driven
(§ 9 StVO): right from the right lane, left from the left one, straight on from both, each into its own lane; where the road goes on
with one lane, straight on from the left one and the right one is only for turning right. Who comes from a street
with one lane may turn into either. scripts/traffic.gd picks the lanes for a trip from its end to its start, so that everybody is in
the right one in time. Writes data/<city>_streets.json."""
import json, os, sys
import numpy as np
from scipy.spatial import cKDTree

HALF = 0.85       # from the middle of the two lanes to the middle of each
NEAR = 1.4        # paths closer than that are in each other's way, as in tools/crossings.py
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')

def P(q): return np.array(q['pts'], float)
def cum(p): return np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
def right(p):
    t = np.gradient(p, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-9)[:, None]
    return np.c_[-t[:, 1], t[:, 0]]
def beside(p, a, b):
    """The path moved to the right by a at its start and b at its end"""
    s = cum(p) / cum(p)[-1]; s = s * s * (3 - 2 * s)
    q = p + right(p) * (a + (b - a) * s)[:, None]
    for _ in range(4 if a != b or len(q) < 14 else 0): q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4
    return q
def where(p, m):
    c = cum(p); best = (1e9, 0.0)
    for i in range(len(p) - 1):
        u = p[i + 1] - p[i]; t = float(np.clip((m - p[i]) @ u / max(1e-9, u @ u), 0, 1)); best = min(best, (float(np.hypot(*(p[i] + u * t - m))), float(c[i] + t * (c[i + 1] - c[i]))))
    return best[1]
def at(p, d): c = cum(p); return np.array([np.interp(d, c, p[:, 0]), np.interp(d, c, p[:, 1])])
def fine(p): return np.array([at(p, d) for d in np.arange(0, cum(p)[-1], .25)])
def moved(q, p, **more):
    old = P(q); marks = [[z, round(where(p, at(old, d)), 3)] for z, d in q['zebras']]
    return {**q, 'pts': [[round(float(x), 3), round(float(y), 3)] for x, y in p], 'zebras': marks, **more}

def main(city):
    file = f'{ROOT}/{city}_streets.json'; D = json.load(open(file, encoding='utf-8')); T = D['traffic']; paths = T['paths']
    if not any(q.get('two') for q in paths): return print(city, 'has no street with two lanes each way')
    if any(q.get('lane') for q in paths): return print(city, 'has its two lanes already')
    laid = []; of = {}                              # old number -> its lanes
    for i, q in enumerate(paths):
        if 'node' in q: continue
        if not q.get('two'): of[i] = {'': q}; continue
        of[i] = {'R': moved(q, beside(P(q), HALF, HALF), lane='R'), 'L': moved(q, beside(P(q), -HALF, -HALF), lane='L')}
    side = lambda l: {'': 0, 'R': HALF, 'L': -HALF}[l]
    def way(q):
        """-1 left, 0 straight on, 1 right, with the borders of _find_right_of_way() in scripts/traffic.gd"""
        f, t = P(paths[int(q['from'])]), P(paths[int(q['to'])]); a = f[-1] - f[-2]; b = t[1] - t[0]; a /= np.hypot(*a); b /= np.hypot(*b); s = float(b @ np.array([-a[1], a[0]]))
        return -1 if s < -.75 else 1 if s > .6 else 0
    olds = [q for q in paths if 'node' in q]; new = []; fresh = set(); reason = {}
    for q in olds:
        f, t = int(q['from']), int(q['to']); A, B = of[f], of[t]
        if len(A) == 1 and len(B) == 1: new.append((q, A[''], B[''])); continue
        w = way(q); arm = {way(o) for o in olds if o['from'] == q['from']}; both = len(arm) == 1; fresh.add(q['node'])      # both: a roundabout, there is only one way to go
        only = 'R' if 1 in arm else 'L' if -1 in arm else None
        for l in A:
            if not both and (l == 'L' and w > 0 or l == 'R' and w < 0): continue
            for m in B:
                if (w == 0 or both) and l and m and l != m: continue
                if w == 0 and l == only and not m: continue      # straight on there is one lane only: the other one is for those who turn (sign 297)
                new.append((moved(q, beside(P(q), side(l), side(m))), A[l], B[m]))
    lanes = [of[i].get('R') or of[i][''] for i in of] + [of[i]['L'] for i in of if 'L' in of[i]]; T['paths'] = lanes + [q for q, _, _ in new]
    number = {id(q): i for i, q in enumerate(T['paths'])}; before = {id(q): i for i, q in enumerate(paths)}; turned = {}
    for q, a, b in new: q['from'], q['to'] = number[id(a)], number[id(b)]; turned.setdefault(q['node'], []).append(q)
    for n, qs in turned.items():
        if n not in fresh:
            for q in qs: q['clash'] = [number[id(paths[int(i)])] for i in q['clash']]
            continue
        dots = {id(q): fine(P(q)) for q in qs}; same = lambda a, b: a['a'] == b['a'] and a['b'] == b['b']
        for q in qs:
            q['clash'], q['past'] = [], []
            for u in qs:
                if u is q or u['from'] == q['from']: continue
                near = np.flatnonzero(cKDTree(dots[id(q)]).query(dots[id(u)])[0] < NEAR)
                if not len(near): continue
                q['clash'].append(number[id(u)]); l = cum(P(u))[-1]
                q['past'].append(round(float(l - (2 * 1.7 if any(d > l / 2 for _, d in u['zebras']) else 0) if u['to'] == q['to'] else (near[-1] + 1) * .25), 2))
    for q in T['paths']:
        if 'node' not in q: continue
        o = number[id(q)]
        for i in q['clash']: assert o in T['paths'][int(i)]['clash'], (q['node'], o, i)
    ends = {}
    for q in lanes: ends.setdefault((q['b'], q.get('lane', '')), []).append(q)
    bad = {n for q in lanes if T['deg'].get(q['b'], 0) == 2 for n in [q['b']] if len({bool(o.get('two')) for o in lanes if n in (o['a'], o['b'])}) > 1}
    assert not bad, f'a street changes from one to two lanes where no other meets it: {bad}'
    json.dump(D, open(file, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    print(city, 'two lanes each way:', sorted({q['a'] + '>' + q['b'] for q in lanes if q.get('lane')}), len(olds), '->', len(new), 'turns')

if __name__ == '__main__':
    for c in sys.argv[1:]: main(c)
