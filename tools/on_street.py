"""Does anything stand on a street? What of the finished flat city (tools/raw/<city>) stands over the carriageway or the pavement, walls and roofs apart.

    python3 tools/on_street.py gastein       (after tools/make_city.sh; bridges, lamps and signs are small and left out)"""
import sys
import json,shapely,numpy as np,glob,os
from PIL import Image,ImageDraw
from scipy.ndimage import label
city=sys.argv[1];R=f'tools/raw/{city}/';PX=.1;X0,Z0,W,H=-95,-80,1950,1650
G={a:shapely.from_wkt(b) for a,b in json.load(open(R+'shapes.json')).items()}
def mask(g):
    im=Image.new('L',(W,H));d=ImageDraw.Draw(im);p=lambda c:[((a-X0)/PX,(b-Z0)/PX) for a,b in c]
    for q in getattr(g,'geoms',[g]):
        if q.geom_type!='Polygon' or q.is_empty: continue
        a=Image.new('L',(W,H)); e=ImageDraw.Draw(a); e.polygon(p(q.exterior.coords),fill=1); [e.polygon(p(h.coords),fill=0) for h in q.interiors]; im.paste(1,mask=a.point(lambda v:v*255))
    return np.asarray(im)>0
tar=mask(G['tar']); walk=mask(G['walk'].difference(G['tar']))
print('built on tar',round(G['built'].intersection(G['tar']).area,2))
D=json.load(open('data/'+city+'.json'));names=[q['name'] for q in D['statics']]+['parking_5','termini_5','therme_5','hirt_5','stollen_5','ski_5','steg_5']
def at(n):
    return next((q for q in list(D['sites'].values())+D['transit'] if n.startswith(q.get('id','#')+'_')),None) or (D['sites'].get(n[:-2]))
for n in names:
    f=R+n+'.bin'
    if not os.path.exists(f) or n=='pockets': continue
    t=np.fromfile(f,np.float32)[1:].reshape(-1,3,9)[:,:,:3].copy(); q=at(n)
    if q: c,s=np.cos(q['ry']),np.sin(q['ry']); x,z=t[:,:,0].copy(),t[:,:,2].copy(); t[:,:,0]=q['x']+x*c+z*s; t[:,:,2]=q['z']-x*s+z*c
    t=t[abs(t[:,:,0]).max(1)<150]
    for what,lo,hi in (('wall',.35,2.2),('roof',2.4,30)):
        v=t[(t[:,:,1].max(1)>lo)&(t[:,:,1].min(1)<hi)] if what=='wall' else t[t[:,:,1].min(1)>lo]
        im=Image.new('L',(W,H));d=ImageDraw.Draw(im)
        for q_ in v: d.polygon([((a-X0)/PX,(b-Z0)/PX) for a,b in q_[:,[0,2]]],fill=1,outline=1)
        m=np.asarray(im)>0
        for w,k in (('tar',tar),('walk',walk)):
            l,c=label(m&k); sz=np.bincount(l.ravel())
            for i in range(1,c+1):
                if sz[i]*PX*PX>(.35 if w=='tar' else .9): j,i_=np.argwhere(l==i).mean(0); print(n,what,w,round(sz[i]*PX*PX,1),'m2 at',round(i_*PX+X0,1),round(j*PX+Z0,1))
