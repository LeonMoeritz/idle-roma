"""What years leave on the ground of a town: shade along walls and kerbs, the tracks of wheels, worn ways across the
squares, and moss where nobody walks. One picture for the whole town, laid over the patterns of shaders/panes.gdshaderinc.

     python tools/floor.py <city>        last, after tools/life.py (needs numpy, scipy, shapely, Pillow)

   reads   tools/raw/<city>/shapes.json (tools/town_ground.py), data/<city>_streets.json
   writes  data/<city>_floor.bin: x, z, width and depth in metres (floats), then a WebP picture: red = how bright (204 = as it is), green = how mossy"""
import io, json, math, os, struct, sys
import numpy as np
import shapely
from shapely.geometry import LineString
from shapely.ops import unary_union
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, zoom

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PX, PAD = 0.16, 6.0

def noise(R, h, w, size):
    """Soft blotches about `size` pixels wide, from -1 to 1"""
    a = R.uniform(-1, 1, (int(h / size) + 4, int(w / size) + 4)); b = zoom(a, size, order=3)[:h, :w]; return b / np.abs(b).max()

def main(city):
    raw = f'{ROOT}/tools/raw/{city}/'; G = {k: shapely.from_wkt(v) for k, v in json.load(open(raw + 'shapes.json')).items()}; T = json.load(open(f'{ROOT}/data/{city}_streets.json')); D = json.load(open(f'{ROOT}/data/{city}.json'))
    x0, z0, x1, z1 = G['town'].bounds; x0 -= PAD; z0 -= PAD; x1 += PAD; z1 += PAD; w, h = math.ceil((x1 - x0) / PX), math.ceil((z1 - z0) / PX); R = np.random.default_rng(5)
    at = lambda pts: [((x - x0) / PX, (z - z0) / PX) for x, z in pts]
    def mask(g):
        im = Image.new('L', (w, h)); d = ImageDraw.Draw(im)
        for q in getattr(g, 'geoms', [g]):
            if q.geom_type != 'Polygon' or q.is_empty: continue
            one = Image.new('L', (w, h)) if q.interiors else im; e = ImageDraw.Draw(one) if q.interiors else d; e.polygon(at(q.exterior.coords), fill=1)
            for r in q.interiors: e.polygon(at(r.coords), fill=0)
            if q.interiors: im.paste(1, mask=one.point(lambda v: v * 255))
        return np.asarray(im) > 0
    # the roads go on outside, and so do their wheel tracks: else a dark hem lies across the road where the town ends
    out = [LineString([p[:2] for p in q['pts']]) for q in T['traffic']['paths'] if 'far' in str(q.get('a')) + str(q.get('b')) and len(q['pts']) > 1]; G['tar'] = unary_union([G['tar'], *(l.buffer(0.98) for l in out)]).buffer(0.05).buffer(-0.05); G['walk'] = unary_union([G['walk'], *(l.buffer(2.06) for l in out)])
    M = {k: mask(v) for k, v in G.items()}; far = lambda m: distance_transform_edt(~m) * PX; near = lambda m, r: np.exp(-far(m) / r)
    tar = M['tar']; shade = np.ones((h, w))
    blot = 0.55 * noise(R, h, w, 60) + 0.3 * noise(R, h, w, 22) + 0.25 * noise(R, h, w, 8); grain = R.normal(0, 1, (h, w)); shade += 0.05 * blot + 0.012 * gaussian_filter(grain, 0.7) * 2
    # ---- shade: at the foot of houses, below the kerb, round what stands about ----
    shade -= 0.34 * near(M['built'], 0.55) * ~M['built'] + 0.1 * near(M['built'], 2.2); shade -= 0.2 * np.exp(-distance_transform_edt(tar) * PX / 0.22) * tar + 0.1 * near(tar, 0.25) * ~tar * M['walk']; shade -= 0.12 * near(M['lawn'], 0.25) * ~M['lawn']
    feet = Image.new('L', (w, h)); d = ImageDraw.Draw(feet)
    for t in D['trees']:
        if t['name'].startswith('around'): continue
        for i in range(0, len(t['at']), 16): (x, z), = at([(t['at'][i + 12], t['at'][i + 14])]); r = 0.9 / PX; d.ellipse([x - r, z - r, x + r, z + r], fill=255)
    feet = gaussian_filter(np.asarray(feet) / 255.0, 0.5 / PX); shade -= 0.16 * feet
    cars = Image.new('L', (w, h)); d = ImageDraw.Draw(cars)      # below parked cars
    for a in (q['at'][i:i + 16] for q in D.get('parked', []) for i in range(0, len(q['at']), 16)): d.polygon(at([(a[12] + a[8] * 1.35 * u + a[0] * 0.75 * v, a[14] + a[10] * 1.35 * u + a[2] * 0.75 * v) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]), fill=255)
    cars = gaussian_filter(np.asarray(cars) / 255.0, 0.13 / PX); shade -= 0.42 * cars
    # ---- the carriageway: two tracks for the wheels, drops of oil between them; no patches and no hard edges ----
    lines = {o: Image.new('L', (w, h)) for o in ('wheel', 'oil')}
    for q in T['traffic']['paths']:
        P = np.array([p[:2] for p in q['pts']], float)
        if len(P) < 2: continue
        t = np.gradient(P, axis=0); t /= np.maximum(np.hypot(*t.T), 1e-6)[:, None]; n = np.c_[-t[:, 1], t[:, 0]]
        for o, k in ((0.36, 'wheel'), (-0.36, 'wheel'), (0, 'oil')): ImageDraw.Draw(lines[k]).line(at((P + n * o).tolist()), fill=255, width=2)
    wheel, oil = (gaussian_filter(np.asarray(lines[k]) / 255.0, s / PX) for k, s in (('wheel', 0.13), ('oil', 0.2))); shade -= tar * (0.11 * np.minimum(1, wheel * 1.4) + 0.07 * np.minimum(1, oil * 1.6) * (0.6 + 0.4 * blot))
    # ---- where many people walk the stones are worn and light, and nothing grows ----
    ways = np.zeros((h, w)); layer = Image.new('I', (w, h)); W_ = T.get('ways') or {}
    for v in list(W_.values())[:400]:
        for p in v if v and isinstance(v[0], list) else [v]:
            if len(p) < 4: continue
            one = Image.new('L', (w, h)); ImageDraw.Draw(one).line(at(zip(p[::2], p[1::2])), fill=1, width=3); ways += np.asarray(one)
    ways = gaussian_filter(np.minimum(ways, 12) / 12, 0.35 / PX); worn = np.minimum(1, ways * 3); shade += 0.07 * worn * ~tar
    moss = np.clip(0.9 * near(M['built'], 0.5) * ~M['built'] + 0.7 * feet + 0.5 * near(M['lawn'], 0.5) + 0.35 * M['court'], 0, 1) * np.clip(0.35 + 0.9 * noise(R, h, w, 9) + 0.5 * noise(R, h, w, 3.5), 0, 1) * (1 - worn) * ~tar * ~M['river']
    # ---- on the water: the shade of its walls (the dark under the bridges: scripts/river.gd) ----
    land = ~M['river']; water = np.where(M['decks'], shade, 1 - (0.05 if 'brook' in G else 0.32) * near(land, 0.8))      # Bad Gastein has no walls there but banks; shade = np.where(M['river'], water, shade); moss[M['river']] = 0
    edge = np.minimum.reduce(np.meshgrid(np.minimum(np.arange(w), w - 1 - np.arange(w)), np.minimum(np.arange(h), h - 1 - np.arange(h)))) * PX; k = np.clip(edge / 3 - 0.2, 0, 1); shade = 1 + (shade - 1) * k
    im = np.zeros((h, w, 3), np.uint8); im[:, :, 0] = np.clip(shade * 204, 40, 255); im[:, :, 1] = np.clip(moss * k * 255, 0, 255); im[:, :, 2] = im[:, :, 0]; out = io.BytesIO(); Image.fromarray(im).save(out, 'WEBP', quality=82, method=6)
    with open(f'{ROOT}/data/{city}_floor.bin', 'wb') as f: f.write(struct.pack('<4f', x0, z0, w * PX, h * PX)); f.write(out.getvalue())
    print(city, 'floor', w, 'x', h, len(out.getvalue()) // 1024, 'KB')
    return im

if __name__ == '__main__':
    for c in sys.argv[1:]: main(c)
