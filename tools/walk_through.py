"""Do the ways of the people lead through something that stands there (posts, pillars, railings)? Prints every such place.

    OUT=/tmp/solid.bin godot --headless --path . --script res://tools/solid.gd -- shanghai
    python3 tools/walk_through.py shanghai /tmp/solid.bin        (needs numpy)
"""
import json, os, sys
import numpy as np

CELL, BODY = 0.1, 0.13      # metres: of the raster, and half as wide as a person is at least
city, solid = sys.argv[1:3]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
tri = np.fromfile(solid, '<f4').reshape(-1, 3, 2)
low = tri.min((0, 1)) - 1
size = np.ceil((tri.max((0, 1)) + 1 - low) / CELL).astype(int) + 1
full = np.zeros(size, bool)
for t in tri:      # its edges and its face, as dots closer together than a cell
    a, b, c = t
    n = int(max(np.linalg.norm(b - a), np.linalg.norm(c - a), np.linalg.norm(c - b)) / (CELL * 0.8)) + 1
    if n > 400: continue
    u, v = np.meshgrid(np.linspace(0, 1, n + 1), np.linspace(0, 1, n + 1))
    keep = u + v <= 1.0001
    p = a + u[keep][:, None] * (b - a) + v[keep][:, None] * (c - a)
    q = ((p - low) / CELL).astype(int)
    full[q[:, 0], q[:, 1]] = True
r = int(np.ceil(BODY / CELL))
wide = full.copy()
for i in range(-r, r + 1):
    for j in range(-r, r + 1):
        if (i * i + j * j) * CELL * CELL <= BODY * BODY + 1e-9: wide |= np.roll(full, (i, j), (0, 1))

data = json.load(open(os.path.join(root, city + '_streets.json')))
ways = [(k, w) for k, v in data['ways'].items() for w in v] + [('errand', w) for w in data['errands']]
hits = {}
for name, w in ways:
    pts = np.array(w, float).reshape(-1, 2)
    for a, b in zip(pts, pts[1:]):
        n = int(np.linalg.norm(b - a) / 0.08) + 1
        p = a + np.linspace(0, 1, n + 1)[:, None] * (b - a)
        q = ((p - low) / CELL).astype(int)
        ok = ((q >= 0) & (q < size)).all(1)
        for s in p[ok][wide[q[ok, 0], q[ok, 1]]]: hits.setdefault((round(s[0] / 1.5), round(s[1] / 1.5)), [set(), s])[0].add(name)
print('%s: people walk through something at %d places' % (city, len(hits)))
for names, s in sorted(hits.values(), key=lambda h: -len(h[0]))[:int(os.environ.get('TOP', 12))]: print('  (%.1f, %.1f) %d ways, such as %s' % (s[0], s[1], len(names), sorted(names)[0]))
