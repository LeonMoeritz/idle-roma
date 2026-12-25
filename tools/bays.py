"""Parking bays along the streets: where there is room between the kerb and what stands behind it, the kerb steps back for one to three
cars and the pavement goes round behind them. plan() is called by tools/town_ground.py before it lays the ground, so road, kerb and
pavement grow out of one outline; raw/<city>/bays.json keeps the places. tools/crossings.py and tools/alley.py leave them free,
tools/parked.py puts the cars there."""
import json, math, os
import numpy as np
import shapely
from shapely import unary_union
from shapely.geometry import LineString, Point, Polygon

DEEP, LONG, SLANT = 1.36, 2.5, 0.8; USUAL, BUS = LONG, 4.1          # how deep a bay is, how long a place for one car, how the kerb comes back at its ends
LINE = 0.11                                 # how wide a painted line is
BACK = 1.2                                  # so much stays for people behind it
CORNER, MOST = 10.4, 84                     # metres to the middle of a junction: its crossings lie about 7 m from it, and nobody may park in the 5 m beside them (StVO § 12); places in a town

def runs(line, d0, d1, a, b, side, step=0.4):
    """The strip beside a street from d0 to d1 metres along it, a to b metres away from its middle"""
    def off(d, o): p, q = (np.array(line.interpolate(min(line.length, max(0, d + e))).coords[0]) for e in (-0.3, 0.3)); u = (q - p) / max(1e-9, np.hypot(*(q - p))); return np.array(line.interpolate(d).coords[0]) + np.array([-u[1], u[0]]) * side * o
    ds = np.linspace(d0, d1, max(2, math.ceil((d1 - d0) / step) + 1)); return Polygon([off(d, a) for d in ds] + [off(d, b) for d in ds[::-1]])

def plan(raw, T, city, tar, land, river, tri):
    """Returns the bays as one shape, what is painted in them, their floor and the row of stones between it and the carriageway; tri(path) reads the triangles of a model"""
    LANE, LONG = 1.92, USUAL; own = f"static{T['ground']}.bin"; stand = [np.zeros((0, 3, 2))]
    for f in sorted(os.listdir(raw)):
        if not (f.startswith('static') and f.endswith('.bin') and f != own): continue
        t = tri(raw + f); y = t[:, :, 1]; stand.append(t[(y.min(1) < 2.2) & (y.max(1) > 0.2)][:, :, (0, 2)])
    stand = np.concatenate(stand); q = stand[(np.abs(stand[:, 0] - stand[:, 1]).max(1) + np.abs(stand[:, 0] - stand[:, 2]).max(1)) > 0.01]; lines = shapely.linestrings(q[:, (0, 1, 2)]); net = shapely.STRtree(lines)
    keep = [(*q[:2], 2.6) for q in T.get('lamps') or []] + [(*q[:2], 4.5) for q in T.get('stops') or []] + [(*q[:2], 2.6) for q in T.get('feet') or []] + [(*q[:2], 4) for q in T.get('carts') or []] + [(*d[:2], 2.6) for d in city['doors']]
    keep += [(*s[k], 7.5) for s in city['bus']['stops'] for k in ('stand', 'door')] + [(*c[:2], 3.4) for v in city['starts'].values() for c in v]
    for s in city['sites'].values(): keep += [(*s[k][:2], 6) for k in ('tail', 'post', 'head') if k in s] + [(*q[:2], 4) for q in s.get('slots', [])] + [(*s['stages'][-1]['exit'][:2], 5)]
    keep += [(h[0], h[2], 3) for h in city['cafes']['halos']]; K = np.array([k for k in keep if len(k) == 3], float)
    no = [Polygon(q['out']).buffer(1.2) for q in T['plots']] + [Polygon(h).buffer(1.5) for h in T['hole'] or []] + [river.buffer(1.6), Point(city['service']['x'], city['service']['z']).buffer(7) if city.get('service') else Polygon()]
    for t in city['transit']: no.append(Point(t['cx'], t['cz']).buffer(math.hypot(t['w'], t['d']) / 2 + 4))
    no = unary_union([q.buffer(0) for q in no if not q.is_empty]); shapely.prepare(no); inner = land.buffer(-0.4); shapely.prepare(inner); deg = {}
    for e in T['edges']:
        for k in (e['a'], e['b']): deg[k] = deg.get(k, 0) + 1
    nodes = np.array([n for k, n in T['nodes'].items() if deg.get(k, 0) > 2] + [[1e6, 1e6]]); R = np.random.default_rng(17); found = []; own_ = {}; laid = []
    for i, e in enumerate(T['edges']):
        if e['ring'] or e['bridge'] or len(e['pts']) < 2 or e.get('alley'): continue
        if 'bays' in e: laid += [(i, *q) for q in e['bays']]; continue      # a main street has a plan of its own (tools/web/js/streets.js)
        line = LineString([q[:2] for q in e['pts']]); others = tar.difference(line.buffer(LANE + 0.35, cap_style='flat')).buffer(-0.05); shapely.prepare(others)
        if line.length < 45 and 'gate' in e['a'] + e['b']: continue      # the only place to cross for all who come in through that gate
        for side in (1, -1):
            d = 2.0; most = 0
            while d < line.length - 4:
                n = most or int(R.choice([2, 3, 3, 4])); most = 0; fits = False
                while n and not fits:
                    a, b = d, d + n * LONG + 2 * SLANT
                    if b < line.length - 1.5:
                        body = runs(line, a, b, LANE + 0.05, LANE + DEEP + BACK, side); mid = np.array([line.interpolate(v).coords[0] for v in np.linspace(a, b, 5)]); c = np.array(body.centroid.coords[0])
                        fits = body.is_valid and inner.contains(body) and not no.intersects(body) and not others.intersects(body) and (np.hypot(nodes[:, None, 0] - mid[None, :, 0], nodes[:, None, 1] - mid[None, :, 1]).min() > CORNER) and not (shapely.distance(shapely.points(K[:, :2]), body) < K[:, 2] - 1.4).any() and not len(net.query(body, 'intersects'))
                    if not fits: n -= 1
                if not fits: d += 0.5; continue
                found.append((i, side, d, n)); d += n * LONG + 2 * SLANT + float(R.uniform(2.2, 9))
    R.shuffle(found); total = 0
    for q in found:
        if total + q[3] <= MOST: laid.append(q); total += q[3]
    slots = []; bays = draw(T, laid, slots); json.dump(slots, open(raw + 'bays.json', 'w')); print(len(slots), 'places to park in', len(laid), 'bays'); return bays

def draw(T, laid, slots):
    """laid: number of the street, side, metres along it, how many cars, and 'bus' where buses stand"""
    out = []; paint = []; floor = []; rim = []
    for i, side, d, n, *kind in laid:
        line = LineString([q[:2] for q in T['edges'][int(i)]['pts']]); i, side, d, n = int(i), int(side), float(d), int(n); LONG = BUS if kind == ['bus'] else USUAL; LANE = 1.92 + T['edges'][i].get('wide', 0); a, b = d + SLANT, d + SLANT + n * LONG
        wide = runs(line, a, b, LANE - 0.3, LANE + DEEP, side); P = [np.array(q) for q in wide.exterior.coords[:-1]]; m = len(P) // 2; ends = runs(line, d, b + SLANT, LANE - 0.3, LANE, side); E = [np.array(q) for q in ends.exterior.coords[:-1]]; h = len(E) // 2
        out.append(Polygon([*E[:h], E[h], *P[m:], E[-1]]).buffer(0)); out[-1] = out[-1] if out[-1].geom_type == 'Polygon' else unary_union([wide, ends])
# nothing is painted but the two corners at the carriageway and a line between two cars; what tells the bay from the street is its paving, from kerb to kerb
        w = LINE / 2; o, L, B = LANE + 0.26, 0.5, 0.42      # o: beside the row of stones along the carriageway
        paint.append(unary_union([runs(line, *sorted((v, v + s * L)), o, o + LINE, side) for v, s in ((a, 1), (b, -1))] + [runs(line, *sorted((v, v + s * LINE)), o, o + B, side) for v, s in ((a, 1), (b, -1))]
            + [runs(line, a + k * LONG - w, a + k * LONG + w, o, LANE + DEEP + 0.3, side) for k in range(1, n)]))
        floor.append(out[-1].buffer(0.45, join_style='mitre').difference(line.buffer(LANE, cap_style='flat')))
        rim.append(runs(line, d - 0.6, b + SLANT + 0.6, LANE - 0.02, LANE + 0.18, side).intersection(floor[-1].buffer(0.02)))
        for k in range(n):
            o = a + (k + 0.5) * LONG; p, q = (np.array(line.interpolate(o + v).coords[0]) for v in (-0.6, 0.6)); u = (q - p) / np.hypot(*(q - p)) * side; at = np.array(line.interpolate(o).coords[0]) + np.array([-u[1], u[0]]) * (LANE + DEEP / 2 + 0.05)
            slots.append([*(round(float(v), 3) for v in (*at, *u)), *kind])
    return unary_union(out) if out else Polygon(), paint, unary_union(floor) if floor else Polygon(), unary_union(rim) if rim else Polygon()
