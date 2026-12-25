"""Finds streets that meet at so sharp an angle that cars in one would touch those in the other: python3 tools/narrow.py [city ...]"""
import json, os, sys
import numpy as np
from scipy.spatial import cKDTree

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'data'); WIDE = 1.2      # metres from the middle of one car to that of another beside it

def dots(p):
    p = np.array(p, float)[:, :2]; c = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; d = np.arange(0, c[-1], .25)
    return np.c_[np.interp(d, c, p[:, 0]), np.interp(d, c, p[:, 1])]
def n_deg(T, a, b): return any(T['deg'].get(n, 0) < 3 for n in {a['a'], a['b']} & {b['a'], b['b']})      # only a bend
def find(city):
    T = json.load(open(f'{ROOT}/{city}_streets.json', encoding='utf-8'))['traffic']; q = [q for q in T['paths'] if 'node' not in q and not q.get('up')]
    d = [dots(o['pts']) for o in q]; out = []
    for i in range(len(q)):
        for j in range(i):
            if {q[i]['a'], q[i]['b']} == {q[j]['a'], q[j]['b']} or not {q[i]['a'], q[i]['b']} & {q[j]['a'], q[j]['b']} or n_deg(T, q[i], q[j]): continue
            far = cKDTree(d[j]).query(d[i])[0]; n = (far < WIDE).sum() * .25
            if n > .5: out.append((q[i]['a'] + '>' + q[i]['b'], q[j]['a'] + '>' + q[j]['b'], float(n), round(float(far.min()), 2), d[i][far.argmin()].round(1).tolist()))
    return out

if __name__ == '__main__':
    for c in sys.argv[1:] or ['rome', 'paris', 'cairo', 'kyoto', 'gastein', 'berlin', 'shanghai']: print(c, *(find(c) or ['nothing']), sep='\n   ')
