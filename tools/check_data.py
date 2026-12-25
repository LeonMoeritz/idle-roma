"""Does every city hold what the game asks of it? A sight without a price cannot be extended, and nothing else says so.
   python3 tools/check_data.py"""
import glob, json, os, re, sys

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

# the items of the town halls (scripts/game/items.gd): every city hides some of each kind, and whoever adds one forgets nothing
book = json.load(open('data/items.json', encoding='utf-8'))
halls = json.load(open('data/halls.json', encoding='utf-8'))
effects = set(re.findall(r'"(\w+)": \["\w+", "', open('scripts/game/items.gd', encoding='utf-8').read()))
kinds = {t for ts in book['tags'].values() for t in ts}
ids = [q['id'] for q in book['items']]
wrong += [f'items.json: {i} is there twice' for i in set(ids) if ids.count(i) > 1]
wrong += [f'items.json: {id} has no tags' for d in cities.values() for id in d['sites'] if id not in book['tags']]
for q in book['items'] + book['sets']:
    me = 'items.json: ' + q['id']
    if q in book['items']:
        if not os.path.exists(f"icons/item_{q['id']}.svg"): wrong.append(f'{me} has no picture (tools/item_icons.py)')
        if q['rare'] not in range(5): wrong.append(f'{me}: rare is 0 to 4')
        if len(q.get('text', [])) != 2: wrong.append(f'{me} needs its text in both languages')
        if 'city' in q and q['city'] not in cities: wrong.append(f'{me}: no city {q["city"]}')
        if 'kind' not in q and q.get('site') not in cities.get(q.get('city'), {}).get('sites', {}): wrong.append(f'{me} belongs to no sight of its city')
    else: wrong += [f'{me}: no item {i}' for i in q['items'] if i not in ids]
    if len(q['name']) != 2: wrong.append(f'{me} needs its name in both languages')
    wrong += [f'{me}: no effect {k}' for k in q['gives'] if k not in effects]
    if not q['gives'] or not set(q.get('only', [])) <= set(q['gives']) or q.get('only') and q.get('on') not in kinds: wrong.append(f'{me}: what is it good for, and where?')
for city in cities:
    have = {q['rare'] for q in book['items'] if q.get('city') == city and 'kind' not in q}
    if have != set(range(5)): wrong.append(f'items.json: {city} hides nothing of kind {sorted(set(range(5)) - have)}')
    wrong += [f'halls.json: no {n} in {city}' for n in ('hall', 'lab') if n not in halls.get(city, {})]
wrong += [f'prices.json: {k} needs {n} prices, each higher than the one before' for k, n in (('hall', 4), ('lab', 5), ('service', 2), ('policy', 2)) if len(money[k]) != n or money[k] != sorted(set(money[k]))]
print('\n'.join(wrong) or f'ok      data: {len(cities)} cities have everything the game asks for')
sys.exit(bool(wrong))
