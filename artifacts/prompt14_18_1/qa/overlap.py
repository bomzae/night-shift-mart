"""Check embedded glove vertices independently using solid angles of closed product triangles."""
from pathlib import Path
import numpy as np
import json,sys,csv
from sweep import distances, dot

def penetration(verts,faces):
    inside = np.all((verts>=faces.min((0,1))) & (verts<=faces.max((0,1))),axis=1)
    verts = verts[inside]
    if not len(verts): return 0.
    a,b,c = (faces[None,...]-verts[:,None,None,:]).transpose(2,0,1,3)
    a,b,c = [u / np.linalg.norm(u,axis=-1,keepdims=True) for u in (a,b,c)]
    winding = np.arctan2(dot(a,np.cross(b,c)),1+dot(a,b)+dot(b,c)+dot(c,a)).sum(axis=1)
    verts = verts[np.abs(winding)>np.pi]
    if not len(verts): return 0.
    d=distances(np.repeat(verts,len(faces),axis=0),np.tile(faces,(len(verts),1,1)))
    return round(1000*np.sqrt(d.reshape(len(verts),-1).min(1).max()),3)

with open(sys.argv[1],'rb') as f,Path(__file__).with_name(sys.argv[2]+'_overlap.csv').open('w',newline='') as out:
    write = csv.writer(out)
    write.writerow(['product','phase','max_left_inside_mm','max_right_inside_mm'])
    def read(count):
        return np.fromfile(f,'<f4',count=count*3).reshape(-1,3).astype(float)
    while line:=f.readline():
        key,variant,n,l,r = json.loads(line)
        tri=read(n).reshape(-1,3,3)
        for phase in (['reverse'] if variant else ['front','yaw135','down','up','crouch']):
            pts = read(180*(l+r)).reshape(180,2,l,3)
            d=[penetration(hand,tri) for hand in pts[-1]]
            write.writerow([key,phase,*d])
            if max(d)>5: print(key,phase,d)
