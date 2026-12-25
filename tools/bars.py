"""Where the stripes of the zebra crossings lie: only on the carriageway, whose edges are those of the plan (tools/town_ground.py).

    python3 tools/bars.py gastein          after tools/crossings.py; needs tools/raw/<city>

Adds "kerb" (the edges of the carriageway, metres from the middle of the crossing) and "bars" (place across the street, from, to)
to the crossings in data/<city>_streets.json, for scripts/roads.gd."""
import json, sys
import numpy as np
import shapely

STEP, WIDE, HALF = 0.72, 0.36, 0.8           # from stripe to stripe, how wide one is, half as long: half a metre each, in the scale of people and cars (scripts/glide.gd)

def main(city):
    path = f'data/{city}_streets.json'; D = json.load(open(path, encoding='utf-8'))
    tar = shapely.from_wkt(json.load(open(f'tools/raw/{city}/shapes.json'))['tar']); shapely.prepare(tar)      # not by its height: on a hill a pavement is as high as a road elsewhere
    road = lambda p: tar.covers(shapely.Point(p))
    for q in D['crossings']:
        c, n = np.array([q['x'], q['z']]), np.array([q['dx'], q['dz']]); f = np.array([n[1], -n[0]]); ends = []
        for s in (-1, 1):                    # the narrowest place counts
            far = []
            for along in (-0.95, 0, 0.95):
                on = [d for d in np.arange(0, q['half'] + 1, 0.02) if road(c + f * along + n * s * d)]; d = 0
                for o in on:
                    if o - d > 0.12: break   # a hairline between two pieces of the street does not end it
                    d = float(o)
                far.append(d)
            ends.append(min(far))
        assert min(ends) > 0.8 and max(ends) < q['half'] + 0.9, (city, q['arm'], ends, 'no kerb found')
        lo, hi = -ends[0], ends[1]; many = int((hi - lo - WIDE - 0.1) / STEP) + 1; mid = (lo + hi) / 2
        q['kerb'] = [round(lo, 2), round(hi, 2)]; q['bars'] = [[round(mid + (k - (many - 1) / 2) * STEP, 2), -HALF, HALF] for k in range(many)]; print(city, q['arm'], q['kerb'], many)
    open(path, 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))

for city in sys.argv[1:]: main(city)
