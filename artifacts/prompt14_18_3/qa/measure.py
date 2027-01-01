"""Analyze a 60 Hz paired Main recording. Use the same independent distances and
closed-solid winding check as audit14182, computed for every hand on every tick.
python measure.py motion.bin output_prefix [--settled] [--verify]
"""
from pathlib import Path
import csv
import json
import sys
import numpy as np

sys.dont_write_bytecode = True
# Archived QA-1418 math. Use the same distance calculation for any clip length.
sys.path.insert(0, str(Path(__file__).resolve().parents[2] / 'prompt14_18_1/qa'))
from sweep import distances, dot


def penetration(verts, faces):
    candidates = np.all((verts >= faces.min((0,1))) & (verts <= faces.max((0,1))), axis=1)
    verts = verts[candidates]
    if not len(verts):
        return 0.
    vectors = faces[None,...] - verts[:,None,None,:]
    a,b,c = (vectors / np.maximum(1.e-14, np.linalg.norm(vectors, axis=-1, keepdims=True))).transpose(2,0,1,3)
    winding = np.arctan2(dot(a,np.cross(b,c)),1+dot(a,b)+dot(b,c)+dot(c,a)).sum(axis=1)
    verts = verts[np.abs(winding) > np.pi]
    if not len(verts):
        return 0.
    d = distances(np.repeat(verts,len(faces),axis=0),np.tile(faces,(len(verts),1,1)))
    return 1000*np.sqrt(d.reshape(len(verts),-1).min(1).max())


def gaps(points, faces):
    lo,hi = faces.min(1),faces.max(1)
    vertices = np.unique(faces.reshape(-1,3),axis=0)[::3]
    best = np.full(len(points),np.inf)
    for i in range(0,len(points),20):
        p = points[i:i+20]
        bound = sum((p[:,:,j,None]-vertices[:,j])**2 for j in range(3))
        limit = np.sqrt(bound.min((1,2)))[:,None,None] + 1.e-5
        valid = True
        for j in range(3):
            v = p[:,:,j,None]
            valid = valid & (v+limit >= lo[:,j]) & (v-limit <= hi[:,j])
        h,k,t = np.nonzero(valid)
        np.minimum.at(best,h+i,distances(p[h,k],faces[t]))
    return (np.sqrt(best)*1000).reshape(-1,2)


def peak(values):
    d = values.max(1)
    assert np.isfinite(d).all()
    run = longest = 0
    for over in d > 25:
        run = run + 1 if over else 0
        longest = max(run,longest)
    return round(d.max(),3),int(d.argmax()),round(longest/60,4),int((d>25).sum())


def process(source, prefix, settled):
    with open(source,'rb') as f, open(prefix+'_results.csv','w',newline='') as res, open(prefix+'_ticks.csv','w',newline='') as ticks:
        def read(n):
            return np.fromfile(f,'<f4',count=n*3).reshape(-1,3).astype(float)
        write = csv.writer(res)
        trace = csv.writer(ticks)
        write.writerow(['product','phase','max_gap_mm','gap_peak_tick','gap_longest_over25_s','gap_ticks_over25','max_inside_mm','inside_peak_tick','inside_longest_over25_s','inside_ticks_over25'])
        trace.writerow(['product','phase','tick','left_gap_mm','right_gap_mm','left_inside_mm','right_inside_mm'])
        while line := f.readline():
            key,stage,n,m,l,r = json.loads(line)
            if settled:
                stage,n = str(stage)+'_'+n,1
            assert l == r
            faces = read(m).reshape(-1,3,3)
            hands = read(n*(l+r)).reshape(n*2,l,3)
            gap = gaps(hands,faces)
            depth = np.array([penetration(h,faces) for h in hands]).reshape(-1,2)
            for t in range(n):
                trace.writerow([key,stage,t,*np.round(gap[t],3),*np.round(depth[t],3)])
            write.writerow([key,stage,*peak(gap),*peak(depth)])
            if max(gap.max(),depth.max())>5:
                print(key,stage,*peak(gap),*peak(depth),flush=True)

def verify(prefix, settled):
    with open(prefix + '_results.csv', newline='') as results:
        rows = list(csv.DictReader(results))
    names = {(r['product'],r['phase']) for r in rows}
    if settled:
        assert len(rows) == len(names) == 18 * 3 * 7
    else:
        stages = ['normal_turn','fast90','fast135','alternate','move_turn',
                  'jump','crouch_jump','stop_land','pitch','normal135']
        assert len(names) == len(rows) == 40
        assert names == {(k,s) for k in ['frying_pan','tv','bread','rice_bag'] for s in stages}
    with open(prefix + '_ticks.csv', newline='') as ticks:
        seen = {(r['product'],r['phase'],int(r['tick'])) for r in csv.DictReader(ticks)}
    assert seen == {(k,s,t) for k,s in names for t in range(1 if settled else 90)}
    problems = [r for r in rows if int(r['gap_ticks_over25']) or int(r['inside_ticks_over25'])]
    if problems:
        raise SystemExit('FAIL: ' + str(problems))
    print('PASS: %d poses, both gloves within 25 mm for separation and inside depth' % len(seen))


if __name__ == '__main__':
    process(sys.argv[1],sys.argv[2],'--settled' in sys.argv)
    if '--verify' in sys.argv:
        verify(sys.argv[2], '--settled' in sys.argv)
