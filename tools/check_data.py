"""Does every city hold what the game asks of it? A sight without a price cannot be extended, and nothing else says so.
   python3 tools/check_data.py"""
import glob, json, sys

cities = {d['id']: d for d in (json.load(open(f, encoding='utf-8')) for f in glob.glob('data/*.json')) if isinstance(d, dict) and 'sites' in d and 'traffic' in d}
PRICES = ('ticket', 'unlock', 'cost', 'time', 'guide')
money = json.load(open('data/prices.json', encoding='utf-8'))      # takes the place of the prices in the files of the cities
MAY_LACK = {'the', 'fast'}      # how it is called in a sentence, and what is done quickly there
OLD = {'unlock', 'cost', 'growth', 'income', 'guide'}       # prices of the first web version, which the game no longer reads
wrong = [f'prices.json: {k} needs 5 prices, each higher than the one before' for k, v in {**money['transit'], 'bus': money['bus'], 'hotel': money['hotel'], 'night': money['night'], 'lines': money['lines']}.items() if len(v) != 5 or v != sorted(set(v))]
for city, d in cities.items():
    last = -1
    wrong += [f"{city}: project {p['id']} has no price in prices.json" for p in d['city']['projects'] if p['id'] not in money['projects']]
    for id in d['sites']:
        s = {**{k: v for k, v in d['sites'][id].items() if k not in OLD}, **money['sites'].get(city, {}).get(id, {})}
        wrong += [f'{city}: {id} has no {k}' for k in PRICES if not isinstance(s.get(k), (int, float))]
        if s.get('unlock', 0) <= last: wrong.append(f'{city}: {id} opens for less than the one before')
        last = s.get('unlock', last)
    common = set.intersection(*[set(s) for q, e in cities.items() if q != city for s in e['sites'].values()])
    wrong += [f'{city}: {id} has no {k}' for id, s in d['sites'].items() for k in sorted(common - MAY_LACK - set(PRICES) - OLD - set(s))]
    wrong += [f'{city}: no {k}' for k in sorted(set.intersection(*[set(e) for e in cities.values() if e is not d]) - set(d))]
print('\n'.join(wrong) or f'ok      data: {len(cities)} cities have everything the game asks for')
sys.exit(bool(wrong))
