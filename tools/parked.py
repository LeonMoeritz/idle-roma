"""Cars in the parking bays along the streets (tools/bays.py): four places out of five are taken.

    python tools/parked.py paris      (needs numpy)      after tools/town_ground.py, any time before tools/floor.py

They become `parked` in data/<city>.json: which car, where, what paint; scripts/main.gd draws each kind as one mesh many times over."""
import json, math, os, sys
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
SCALE = 0.72                                # as Glide.SCALE: one scale for all that moves
KINDS = {'rome': ['cinque', 'cinque', 'berlina', 'ape'], 'paris': ['berlina', 'berlina', 'cinque', 'van'], 'cairo': ['berlina', 'berlina', 'van'], 'kyoto': ['cinque', 'cinque', 'van', 'berlina'], 'berlin': ['berlina', 'berlina', 'cinque', 'van'], 'shanghai': ['berlina', 'berlina', 'van', 'cinque']}

def main(city):
    data = f'{ROOT}/data/{city}.json'; D = json.load(open(data, encoding='utf-8')); cars = json.load(open(f'{ROOT}/data/world.json', encoding='utf-8'))['cars']; place = f'{ROOT}/tools/raw/{city}/bays.json'
    slots = json.load(open(place)) if city in KINDS and os.path.exists(place) else []; R = np.random.default_rng(23); made = {}
    for x, z, fx, fz, *own in slots:
        if R.random() > (0.92 if own else 0.8): continue
        kind = own[0] if own else KINDS[city][int(R.integers(len(KINDS[city])))]; a = math.atan2(fx, fz) + float(R.normal(0, 0.025)); c, i = math.cos(a) * SCALE, math.sin(a) * SCALE; s = float(R.uniform(-0.13, 0.13)); w = float(R.uniform(-0.05, 0.05))      # nobody parks quite straight
        q = made.setdefault(kind, {'car': kind, 'at': [], 'paint': []}); q['paint'].append('#ffffff' if kind == 'bus' else cars[kind]['colors'][int(R.integers(len(cars[kind]['colors'])))])
        q['at'] += [round(float(v), 3) for v in (c, 0, -i, 0, 0, SCALE, 0, 0, i, 0, c, 0, x + fx * s - fz * w, 0.124, z + fz * s + fx * w, 1)]
    D['parked'] = list(made.values()); json.dump(D, open(data, 'w', encoding='utf-8'), separators=(',', ':'), ensure_ascii=False)
    print(city, sum(len(q['paint']) for q in made.values()), 'cars parked along the streets,', len(slots), 'places')

for c in sys.argv[1:]: main(c)
