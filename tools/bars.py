"""Where the stripes of the zebra crossings lie: only on the carriageway, whose edges are measured in the exported ground.

    python3 tools/bars.py gastein          after tools/crossings.py; needs tools/raw/<city>

Adds "kerb" (the edges of the carriageway, metres from the middle of the crossing) and "bars" (place across the street, from, to)
to the crossings in data/<city>_streets.json, for scripts/roads.gd."""
import glob, json, sys
import numpy as np

STEP, WIDE, HALF = 0.72, 0.36, 0.8           # from stripe to stripe, how wide one is, half as long: half a metre each, in the scale of people and cars (scripts/glide.gd)
TAR = (0.1235, 0.1305)                       # height of the carriageway and of the patches on it, see tools/web/js/world.js

def main(city):
    path = f'data/{city}_streets.json'; D = json.load(open(path, encoding='utf-8')); T = []
    for f in glob.glob(f'tools/raw/{city}/static*.bin'):
        v = np.fromfile(f, '<f4')[1:].reshape(-1, 3, 9)[:, :, :3]; T.append(v[((v[:, :, 1] > TAR[0]) & (v[:, :, 1] < TAR[1])).all(1)][:, :, [0, 2]])
    T = np.concatenate(T); assert len(T), 'no carriageway found'
    def road(p):
        a = T - p; c = [a[:, i, 0] * a[:, (i + 1) % 3, 1] - a[:, i, 1] * a[:, (i + 1) % 3, 0] for i in range(3)]; return bool(((np.min(c, 0) >= -1e-6) | (np.max(c, 0) <= 1e-6)).any())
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
        assert min(ends) > 1, (city, q['arm'], ends)
        lo, hi = -ends[0], ends[1]; many = int((hi - lo - WIDE - 0.1) / STEP) + 1; mid = (lo + hi) / 2
        q['kerb'] = [round(lo, 2), round(hi, 2)]; q['bars'] = [[round(mid + (k - (many - 1) / 2) * STEP, 2), -HALF, HALF] for k in range(many)]; print(city, q['arm'], q['kerb'], many)
    open(path, 'w', encoding='utf-8', newline='').write(json.dumps(D, ensure_ascii=False, separators=(',', ':')))

for city in sys.argv[1:]: main(city)
