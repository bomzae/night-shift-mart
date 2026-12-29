"""Independent per-tick QA metric. Read a --trace dump from prompt14_18_1_grip.gd.
Example: python sweep.py path/to/hand_samples.bin after
No use of the in-game contact solver. One baked space, actual external mitt vertices.
"""
from pathlib import Path
import csv, json, sys
import numpy as np

def dot(x, y):
    return np.einsum('...i,...i->...', x, y)

def distances(p, tri):
    # Segment Voronoi regions plus the orthogonal projection inside a triangle.
    a,b,c = tri.transpose(1,0,2)
    n = np.cross(b-a,c-a)
    inside = True
    d = np.inf
    for v, w in ((a,b),(b,c),(c,a)):
        ab, ap = w-v,p-v
        inside = inside & (dot(np.cross(ab,ap), n) >= 0)
        e = ap - ab * np.clip(dot(ab,ap)/dot(ab,ab),0,1)[:,None]
        d = np.minimum(d,dot(e,e))
    return np.where(inside,dot(n,p-a)**2/dot(n,n),d)

def sweep(pts,tri):
    lo,hi = tri.min(1),tri.max(1)
    # A known on-surface vertex supplies a conservative upper bound per hand.
    v = np.unique(tri.reshape(-1,3),axis=0)[::3]
    out = []
    for grp in np.array_split(pts,30):
        best = np.full(len(grp),np.inf)
        for j in range(3):
            d = grp[:,:,j,None]-v[:,j]
            if not j: u = d*d
            else: u += d*d
        lim = np.sqrt(u.min((1,2)))[:,None,None]+1e-5
        valid = True
        for j in range(3):
            p = grp[:,:,j,None]
            valid = valid & (p+lim >= lo[:,j]) & (p-lim <= hi[:,j])
        r,k,t = np.nonzero(valid)
        np.minimum.at(best,r,distances(grp[r,k],tri[t]))
        out.extend(np.sqrt(best)*1000)
    return np.array(out).reshape(180,2)

if __name__ == "__main__":
    path = Path(__file__).parent
    with open(sys.argv[1],'rb') as f, (path/(sys.argv[2]+'_transition.csv')).open('w', newline='') as out:
        writer = csv.writer(out)
        writer.writerow(['product','phase','max_left_mm','max_right_mm','peak_tick','last_tick_over_25','final_30_ticks_max_mm','left_at_3s_mm','right_at_3s_mm'])
        def read(count):
            return np.fromfile(f,'<f4',count=count*3).reshape(-1,3).astype(float)
        while line := f.readline():
            key,variant,n,l,r = json.loads(line)
            assert l == r
            tri = read(n).reshape(-1,3,3)
            for phase in (['reverse'] if variant else ['front','yaw135','down','up','crouch']):
                d = sweep(read(180*(l+r)).reshape(360,l,3),tri)
                assert np.isfinite(d).all()
                writer.writerow([key,phase,*np.round(d.max(0),3),1+int(np.argmax(d))//2,
                    np.where(d.max(1)>.025*1000,np.arange(1,181),0).max(),round(d[-30:].max(),3),*np.round(d[-1],3)])
            out.flush()
            print(key, variant,flush=True)
