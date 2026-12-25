"""The ways to the rooftop bar of Rome (scripts/game/rooftop_bar.gd): from the door of its house to every other place in town.
   python tools/rooftop.py     writes data/rome_bar.json. After tools/hotels.py, and again whenever the streets have changed."""
import json
from hotels import ways

DOOR = [2.42, 37.12]         # of the tall corner house, in its front: BAR in scripts/decor_rome.gd
FRONT = [2.42, 38.0]         # on the pavement before it

data = json.load(open('data/rome.json', encoding='utf-8')); inn = json.load(open('data/rome_hotel.json', encoding='utf-8'))
all_, _ = ways('rome', data, FRONT, ('b:rooftop',), {'t:hotel': inn['tail'], 'x:hotel': inn['tail']})
json.dump({'door': DOOR, 'at': FRONT, 'ways': all_}, open('data/rome_bar.json', 'w', encoding='utf-8', newline=''), separators=(',', ':'))
print('ways to the rooftop bar', len(all_), 'longest', max(len(w[0]) // 2 for w in all_.values()), 'corners')
