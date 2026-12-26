"""Takes the beams of light away that have no lamp any more: tools/beams.gd says which."""
import json, os, re, sys

path = os.path.join(os.path.dirname(__file__), '..', 'data', sys.argv[1] + '.json')
found = re.search(r'bare beams: (\[.*?\])', sys.stdin.read())
assert found, 'tools/beams.gd said nothing'
bare = set(map(int, json.loads(found[1])))
text = open(path).read()
data = json.loads(text)
was = data['extras'].get('towers', [])
left = [t for i, t in enumerate(was) if i not in bare]
if len(left) < len(was):
    data['extras']['towers'] = left
    open(path, 'w').write(json.dumps(data, ensure_ascii=False, separators=(',', ':')) + ('\n' if text.endswith('\n') else ''))
print('beams of light: %d, %d without a lamp taken away' % (len(left), len(was) - len(left)))
