"""Do the ways of the people lead through something that stands there (posts, pillars, railings)? Prints every such place.

    OUT=/tmp/solid.bin godot --headless --path . --script res://tools/solid.gd -- shanghai
    python3 tools/walk_through.py shanghai /tmp/solid.bin        (needs numpy)
"""
import json, os, sys
import numpy as np

from solid_map import Solid

city, solid = sys.argv[1:3]
root = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
S = Solid(solid, 0.13)
data = json.load(open(os.path.join(root, city + '_streets.json')))
ways = [(k, w) for k, v in data['ways'].items() for w in v] + [('errand', w) for w in data['errands']]
hits = {}
for name, w in ways:
    pts = np.array(w, float).reshape(-1, 2)
    for a, b in zip(pts, pts[1:]):
        n = int(np.linalg.norm(b - a) / 0.08) + 1
        p = a + np.linspace(0, 1, n + 1)[:, None] * (b - a)
        for s in p[S.hits(p)]: hits.setdefault((round(s[0] / 1.5), round(s[1] / 1.5)), [set(), s])[0].add(name)
print('%s: people walk through something at %d places' % (city, len(hits)))
for names, s in sorted(hits.values(), key=lambda h: -len(h[0]))[:int(os.environ.get('TOP', 12))]: print('  (%.1f, %.1f) %d ways, such as %s' % (s[0], s[1], len(names), sorted(names)[0]))
