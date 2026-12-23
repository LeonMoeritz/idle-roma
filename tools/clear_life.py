"""Takes away the places of tools/life.py that second desks, fast lane signs and the city service have taken since.

    python tools/clear_life.py rome [city ...]      (needs numpy)

Runs last, after tools/life.py. It changes "life" in data/<city>_streets.json: places to wait for each other, spots for photos and out of
the rain go when somebody would stand in a desk, and lines at the carts and stalls end in front of it (without any place left the cart goes too). Running it twice changes nothing.
"""
import json, os, sys
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data')
ROOM = 0.35     # metres from the middle of a person to the nearest thing

for city in sys.argv[1:]:
    D = json.load(open(f'{ROOT}/{city}.json', encoding='utf-8')); g = D['grid']; W, H, S = g['W'], g['H'], g['S']
    T = json.load(open(f'{ROOT}/{city}_streets.json', encoding='utf-8')); L = T['life']; said = []
    walk = np.fromfile(f'{ROOT}/{city}_walk.bin', np.uint8)[:W * H].reshape(H, W)
    # the desks and signs are holes of their own near the head of a line, well away from the walls and fences around them
    desks = [(q['x'], q['z'], q['r']) for q in D.get('desks', [])]
    free = lambda x, z: all(np.hypot(x - a, z - b) > r + ROOM - 0.1 for a, b, r in desks)
    pairs = lambda v: [(v[i], v[i + 1]) for i in range(0, len(v), 2)]
    for k, v in L['meet'].items():
        left = [p for p in pairs(v) if free(*p)]
        if len(left) * 2 < len(v): said.append(f'{k}: {len(left)} of {len(v) // 2} places to meet'); L['meet'][k] = [c for p in left for c in p]
    n = len(L['seats']); L['seats'] = [s for s in L['seats'] if s[0] < 2 or all(free(*p) for p in [(s[2], s[4])] + pairs(s[6:]))]
    if len(L['seats']) < n: said.append(f"{n - len(L['seats'])} spots")
    for what in ('carts', 'stalls'):
        for i, c in enumerate(L[what]):
            line = pairs(c[3]); k = next((m for m, p in enumerate(line) if not free(*p)), len(line))
            if k < len(line): said.append(f'{what} {i}: {k} of {len(line)} in line'); c[3] = [v for p in line[:k] for v in p]
        n = len(L[what]); L[what] = [c for c in L[what] if c[3]]
        if len(L[what]) < n: said.append(f'{n - len(L[what])} {what} gone')
    json.dump(T, open(f'{ROOT}/{city}_streets.json', 'w', encoding='utf-8'), separators=(',', ':'))
    print(city, '; '.join(said) or 'nothing in the way')
