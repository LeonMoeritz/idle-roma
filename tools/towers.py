"""Which tower stands where around the middle of Shanghai: python3 tools/towers.py shanghai, after tools/apart.py.
Writes into "around" of data/shanghai.json for every near house its height and, in place of the colour of its roof, the number of its model (outer0-19, see
tools/web/js/estates.js). Districts of old blocks, offices and estates; high towards the hills and the harbour, low where planes come in and in front of the camera; no twins side by side."""
import json, math, random, sys
import numpy as np

HIGH = [5.6, 6.4, 7.2, 8.6, 15.4, 17.6, 19.8, 21.1, 22.1, 23.4, 27.2, 28.8, 31.2, 32.8, 34.4, 36.8, 8.8, 19.2, 24.8, 30.4]      # as in estates.js
FLATS = {0, 1, 2, 3, 8, 10, 12, 15}                                                                   # where people live; the others are offices and hotels
R = random.Random(12); W = np.random.default_rng(12).random((2, 16, 16))
def noise(k, x, z, size):
    x, z = x / size + 8, z / size + 8; i, j = int(x), int(z); u, v = x - i, z - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v); g = lambda a, b: W[k, b % 16, a % 16]
    return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v
def planes(D, x, z):
    for t in D.get('transit', []):
        if t['kind'] == 'plane':
            c, s = math.cos(t['ry']), math.sin(t['ry']); a, b = x - t['x'], z - t['z']; u, v = a * c - b * s, a * s + b * c
            if -30 < u < 190 and abs(v - 27) < 24: return True
    return False

for city in sys.argv[1:]:
    file = f'data/{city}.json'; D = json.load(open(file, encoding='utf-8')); r = D['extras']['river']; done = []; count = [0] * 20
    for name, q in D['around']['houses'].items():
        if 'far' in name: continue
        for i in range(0, len(q), 7):
            x, z, w, d = q[i], q[i + 1], q[i + 3], q[i + 4]; bank = abs(x - r['x'] - r['amp'] * math.sin((z + r['phase']) * r['freq'])); back = -(x + z) / 1.4142
            want = 10 + 14 * (noise(0, x, z, 42) - 0.42) + 6 * min(1, max(-1, back / 90)) + 4 * max(0, 1 - bank / 45) + R.uniform(-4, 6); live = noise(1, x, z, 55) + 0.12 * (back > 60) > 0.5
            if want > 9: want = 9 + (want - 9) * 1.75
            if back < -40: want = min(want, 13)
            if min(w, d) < 5: want = min(want, 16)
            if planes(D, x, z): want = min(want, 7)
            near = [m for a, b, m in done if abs(a - x) < 17 and abs(b - z) < 17]; m = min(range(16), key=lambda m: abs(HIGH[m] - want) + 3 * ((m in FLATS) != live) + 5 * near.count(m) + (4 if m == 3 else 0) + R.random())
            if planes(D, x, z) and m > 3: m = min((0, 1, 2), key=near.count)
            if min(w, d) < 3.85: m = min(range(16, 20), key=lambda m: abs(HIGH[m] - min(want + 3, 34)) + 5 * near.count(m) + R.random()) if not planes(D, x, z) else 16      # a pencil in a gap
            q[i + 5] = round(HIGH[m] * R.uniform(0.93, 1.1), 2); q[i + 6] = m; done.append((x, z, m)); count[m] += 1
    json.dump(D, open(file, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':')); print(city, 'towers around the middle', count)
