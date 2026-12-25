"""Every light has a source: moves the glows of data/<city>.json that hang in the air to the lamp beside them, or takes them out (what to do says tools/lights.gd).
python3 tools/lights.py <city> <file of lights.gd>"""
import json, sys

city, file = sys.argv[1:]; path = f'data/{city}.json'; D = json.load(open(path, encoding='utf-8')); plan = json.load(open(file)); moved = gone = 0
for what, to in plan.items():
    id, _, s = what.rpartition(' ')
    if what == 'town': own = D
    elif what in ('cafes', 'park'): own = D[what]
    elif what in D.get('layers', {}): own = D['layers'][what]
    elif id in D['sites']: own = D['sites'][id]['stages'][int(s)]
    else: own = next(t for t in D['transit'] if t['id'] == id)['looks'][int(s) + 1]
    out = []
    for i, h in enumerate(own['halos']):
        q = to.get(str(i))
        if q: h[:3] = q; moved += 1
        elif q is not None and what != 'cafes': gone += 1; continue      # those of the cafes belong to their tables, one by one (tools/life.py)
        out.append(h)
    own['halos'] = out
json.dump(D, open(path, 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':')); print(city, 'lights:', moved, 'moved to their lamp,', gone, 'had none')
