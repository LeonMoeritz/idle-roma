"""Where stone meets grass there is no line. The stones along it become a face of their own kind (22, FRINGE): it knows how far each corner is from
the grass, and shaders/lowpoly.gdshaderinc lets the grass grow in between the stones there, blade by blade, until nothing but grass is left.

     python tools/verge.py <city>            after tools/outskirts.py: the town and what lies round it are done together
     python tools/verge.py restore <city>    before that step runs once more on its own

Also what is left of a house that does not stand in the game after all: its band of stone on the ground goes with it."""
import glob, json, math, os, shutil, sys
import numpy as np
import shapely
from shapely.ops import unary_union
from town_ground import STYLE, areas, rgb

REACH, SEEN, FRINGE = 0.7, 14, 22 * 1048576      # metres from the grass up to which the stones are not as clean as elsewhere; how far outside of town one still sees that
GREENS = ['#7fbb50', '#86c257', '#7fb548', '#7cb152', '#86b548', '#cdb676']      # as in fringe() of the shader

def flat(g): return unary_union(g) if len(g) else shapely.Polygon()

def main(city):
    raw = f'tools/raw/{city}/'; C = {k: np.array(rgb(v)) for k, v in STYLE[city].items() if isinstance(v, str)}; own = 'static%s' % json.load(open(raw + 'town.json'))['ground']; dry = city == 'cairo'
    names = [own, 'around_ground']; kept = raw + 'verge.old/'; restore(city); os.makedirs(kept); shutil.copy(raw + 'shapes.json', kept)
    for n in names:
        for e in ('.bin', '.what'):
            if os.path.exists(raw + n + e): shutil.copy(raw + n + e, kept)
    V = [np.fromfile(raw + n + '.bin', '<f4')[1:].reshape(-1, 3, 9).copy() for n in names]; W = [np.fromfile(raw + n + '.what', np.uint8) if os.path.exists(raw + n + '.what') else np.ones(len(v), np.uint8) for n, v in zip(names, V)]
    of = np.repeat(np.arange(2), [len(v) for v in V]); v = np.concatenate(V); what = np.concatenate(W); y = v[:, :, 1]; c = v[:, 0, 3:6]; kind = v[:, 0, 8].astype(np.int64) // 1048576
    P = v[:, :, :3].astype(float); k = np.cross(P[:, 1] - P[:, 0], P[:, 2] - P[:, 0]); up = np.abs(k[:, 1]) / np.maximum(np.linalg.norm(k, axis=1), 1e-9); like = lambda a, e=0.012: np.abs(c - C[a]).max(1) < e
    level = (np.ptp(y, axis=1) < 0.004) & (what > 0) & (up > 0.9); town = shapely.from_wkt(json.load(open(raw + 'shapes.json'))['town']); poly = shapely.polygons(P[:, :, (0, 2)])
    grass = (c[:, 1] > c[:, 0] * 1.12) & (c[:, 1] > c[:, 2] * 1.3); sand = np.abs(c / np.maximum(c.max(1), 1e-9)[:, None] - C['lawn'] / C['lawn'].max()).max(1) < 0.03
    if dry: grass |= sand & (np.abs(c.max(1) - C['lawn'].max()) < 0.16) & (kind == 21) & (np.abs(y.mean(1) - 0.055) < 0.003)
    grass &= (what > 0) & (up > 0.6) & (y.min(1) < 0.5)
    trim = (of == 0) & level & (kind == 0) & (np.abs(y.mean(1) - 0.066) < 0.003) & like('trim'); v[trim, :, 3:6] = C['lawn'].astype('f4')      # no edging: the grass goes right up to the stones
    gone = (of == 0) & like('under') & (y.max(1) < 0) & ~shapely.covers(town.buffer(0.02), poly) if STYLE[city].get('cobbled') else np.zeros(len(v), bool); v[gone, :, 3:6] = C['lawn'].astype('f4')      # the ground under the town looks out where the meadow begins
    high = level & ~grass & ~trim & (y.mean(1) > 0.085) & (y.mean(1) < 0.2); cover = flat(poly[high]); shapely.prepare(cover)
    green = flat([q for q in areas(flat(poly[grass | trim]).difference(cover).buffer(-0.02).buffer(0.02)) if q.area > 0.6]); shapely.prepare(green)
    slope = (of == 1) & ~level & (up > 0.5) & (what > 0) & (np.abs(c - C['pave']).max(1) < 0.02) & (y.max(1) < 0.12) & (y.min(1) > -0.2); near = np.zeros(len(v), bool); near[slope] = shapely.dwithin(poly[slope], green, 0.05); v[near, :, 3:6] = C['lawn'].astype('f4')      # the outer side of a pavement beside a meadow
    green = unary_union([green, flat(poly[near])]).simplify(0.04); shapely.prepare(green); wide = town.buffer(SEEN, quad_segs=2)
    D = json.load(open(f'data/{city}.json', encoding='utf-8')); q = D.get('tunnel')      # along a road into a tunnel all the way: where the soft edge ended the pavement looked suddenly wider
    if q: wide = unary_union([wide, *(shapely.LineString([p[:2] for p in o['pts'] if p[1] > q['z'] - 9]).buffer(9) for o in D['traffic']['paths'] if o.get('outer'))])
    stone = level & ~grass & ~trim & (y.mean(1) > -0.13) & (y.mean(1) < 0.11) & ((kind == 21) | like('pave')) & ~like('tar', 0.05) & ~like('foot', 0.02); at = np.flatnonzero(stone); band = green.intersection(wide).buffer(REACH, quad_segs=2).simplify(0.08); shapely.prepare(band)
    at = at[shapely.intersects(band, poly[at])]; new, src = [], []; hue = [int(np.abs(np.array([rgb(g) for g in GREENS]) - (C['lawn'] if o == 0 or not STYLE[city].get('cobbled') else rgb('#86c257'))).sum(1).argmin()) for o in (0, 1)]
    inner = shapely.intersection(poly[at], band.difference(green.buffer(-0.4))); hid = shapely.intersection(poly[at], green.buffer(-0.4).intersection(band)); rest = shapely.difference(poly[at], band)
    for i, a, b, r in zip(at, inner, hid, rest):
        for g, soft in ((a, True), (b if y[i, 0] > 0.04 else None, False), (r, False)):
            for q in areas(g) if g is not None else []:      # nobody sees what lies deep under a lawn
                for t in shapely.constrained_delaunay_triangles(q).geoms:
                    if t.area < 2e-4: continue
                    o = np.array(t.exterior.coords)[:3]
                    if (o[1, 0] - o[0, 0]) * (o[2, 1] - o[0, 1]) - (o[1, 1] - o[0, 1]) * (o[2, 0] - o[0, 0]) > 0: o = o[::-1]
                    f = np.repeat(v[i][:1], 3, 0); f[:, 0], f[:, 2] = o[:, 0], o[:, 1]
                    if soft: d = np.minimum(np.round(shapely.distance(green, shapely.points(o)) / 0.02), 511); f[:, 8] = FRINGE + d * 2048 + hue[of[i]] * 4 + 2      # as Ground.tag() does it, but even: a float has no odd numbers up there
                    new.append(f); src.append(i)
    # the band of stone round a house that is not there
    solid, S = shown(raw), json.load(open(raw + 'shapes.json')); known = shapely.make_valid(shapely.from_wkt(S['built'])); left = known.difference(unary_union(shapely.buffer(solid.geometries, 0.05)).buffer(0.3)).buffer(-0.5).buffer(0.5); out = shown(raw, 0)
    none = [q.buffer(0.35, join_style='mitre').intersection(known) for q in areas(left) if q.area > 3 and len(out.query(q, 'intersects'))]; drop = np.zeros(len(v), bool)      # also one that was joined to others
    if none: foot = np.flatnonzero((of == 0) & level & like('foot', 0.006) & (np.abs(y.mean(1) - 0.116) < 0.004)); drop[foot[shapely.intersects(shapely.buffer(flat(none), 0.4, join_style='mitre'), shapely.centroid(poly[foot]))]] = True; S['built'] = shapely.to_wkt(known.difference(flat(none)).buffer(-0.05).buffer(0.05), rounding_precision=3); json.dump(S, open(raw + 'shapes.json', 'w'))
    drop[at] = True; new = np.array(new, 'f4').reshape(-1, 3, 9); src = np.array(src, int)
    for j, n in enumerate(names):
        a, b = (of == j) & ~drop, of[src] == j if len(src) else np.zeros(0, bool); t = np.concatenate([v[a], new[b]]); np.concatenate([[len(t) * 3], t.ravel()]).astype('<f4').tofile(raw + n + '.bin')
        if os.path.exists(raw + n + '.what'): np.concatenate([what[a], what[src[b]]]).astype(np.uint8).tofile(raw + n + '.what')
    print(city, 'grass', round(green.area), 'm2, soft edge', round(sum(shapely.area(inner))), 'm2,', len(at), '->', len(new), 'triangles, edging', int(trim.sum()), 'slopes', int(near.sum()), 'no house on', [(round(q.centroid.x), round(q.centroid.y), round(q.area)) for q in none])

def shown(raw, there=1):
    """What stands in the game (0: what was left out of it), seen from above"""
    parts = [np.zeros((0, 3, 2))]
    for f in glob.glob(raw + 'static*.bin'):
        v = np.fromfile(f, '<f4')[1:].reshape(-1, 3, 9)[:, :, :3]; keep = np.fromfile(f[:-4] + '.what', np.uint8) > 0 if os.path.exists(f[:-4] + '.what') else np.ones(len(v), bool); parts.append(v[(keep == bool(there)) & (v[:, :, 1].max(1) > 1)][:, :, (0, 2)])
    return shapely.STRtree(shapely.polygons(np.concatenate(parts).astype(float)))

def restore(city):
    kept = f'tools/raw/{city}/verge.old/'
    if os.path.isdir(kept):
        for f in os.listdir(kept): shutil.move(kept + f, f'tools/raw/{city}/{f}')
        os.rmdir(kept)

if __name__ == '__main__': restore(sys.argv[2]) if sys.argv[1] == 'restore' else main(sys.argv[1])
