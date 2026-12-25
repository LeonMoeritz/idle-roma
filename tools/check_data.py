"""Does every city hold what the game asks of it? A sight without a price cannot be extended, and nothing else says so.
   python3 tools/check_data.py"""
import glob, json, sys

cities = {d['id']: d for d in (json.load(open(f, encoding='utf-8')) for f in glob.glob('data/*.json')) if isinstance(d, dict) and 'sites' in d and 'traffic' in d}
PRICES = ('unlock', 'cost', 'growth', 'income', 'time', 'guide')
MAY_LACK = {'the', 'fast'}      # how it is called in a sentence, and what is done quickly there
wrong = []
for city, d in cities.items():
    last = -1
    for id, s in d['sites'].items():
        wrong += [f'{city}: {id} has no {k}' for k in PRICES if not isinstance(s.get(k), (int, float))]
        if s.get('growth', 2) <= 1: wrong.append(f'{city}: {id} does not get dearer')
        if s.get('unlock', 0) <= last: wrong.append(f'{city}: {id} opens for less than the one before')
        last = s.get('unlock', last)
    common = set.intersection(*[set(s) for q, e in cities.items() if q != city for s in e['sites'].values()])
    wrong += [f'{city}: {id} has no {k}' for id, s in d['sites'].items() for k in sorted(common - MAY_LACK - set(PRICES) - set(s))]
    wrong += [f'{city}: no {k}' for k in sorted(set.intersection(*[set(e) for e in cities.values() if e is not d]) - set(d))]
print('\n'.join(wrong) or f'ok      data: {len(cities)} cities have everything the game asks for')
sys.exit(bool(wrong))
