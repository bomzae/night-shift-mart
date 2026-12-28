"""Blender background check after running contacts.gd. Distances in physical millimetres."""
import bpy, csv, json
from pathlib import Path
from mathutils import Vector, geometry
from mathutils.bvhtree import BVHTree

root=Path.cwd()
bpy.ops.wm.open_mainfile(filepath=str(root/'assets/products/appliances.blend'))
state=json.loads((root/'.godot/appliance_contacts.json').read_text())

def surface(points,triangles):
    edges=set()
    for a,b,c in triangles:
        edges.update((min(a,b),max(a,b)) for a,b in [(a,b),(b,c),(c,a)])
    segments=[(points[i],points[j]) for i,j in edges]
    return BVHTree.FromPolygons(points,triangles,all_triangles=True),segments

def separation(a,b):
    at,edges=a
    bt,sides=b
    if at.overlap(bt):
        return 0.0
    best=min(min(bt.find_nearest(p)[3] for edge in edges for p in edge),
             min(at.find_nearest(p)[3] for edge in sides for p in edge))
    # Closest features of disjoint triangles can also be two edge interiors.
    for u,v in edges:
        for x,y in sides:
            hit=geometry.intersect_line_line(u,v,x,y)
            if hit:
                p,q=hit
                if (p-u).dot(p-v)<=0 and (q-x).dot(q-y)<=0:
                    best=min(best,(p-q).length)
    return round(best*1000,3)

rows=[]
for key,(meshes,*_) in state.items():
    product=bpy.context.scene.objects[key].data
    verts=[v.co for v in product.vertices]
    product.calc_loop_triangles()
    faces=[tuple(t.vertices) for t in product.loop_triangles]
    regions={'full':surface(verts,faces)}
    if key in ['microwave','vacuum_cleaner']:
        # The builder appends disconnected, closed components in order.
        # Select the top bridge or the door pull, excluding the control knob.
        seed=max(range(len(verts)), key=lambda i: verts[i].z if key=='vacuum_cleaner' else -verts[i].y-abs(verts[i].x-.126))
        selected={seed}
        while True:
            old=len(selected)
            for f in faces:
                if any(i in selected for i in f): selected.update(f)
            if len(selected)==old: break
        assert 0<len(selected)<len(verts)
        regions['handle']=surface(verts,[f for f in faces if f[0] in selected])
    for projection,color,points,indices in meshes:
        if projection or color!='ff8129': continue
        glove=surface([Vector(p) for p in points],[indices[i:i+3] for i in range(0,len(indices),3)])
        side='+X' if sum(p[0] for p in points)>0 else '-X'
        for name,region in regions.items():
            rows.append([key,side,name,separation(glove,region)])
            print('GAP',*rows[-1])
with (Path(__file__).parent/'surface_gaps.csv').open('w',newline='') as f:
    csv.writer(f).writerows([['id','item_local_side','part','min_surface_mm'],*rows])
