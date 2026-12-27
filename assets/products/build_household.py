"""Run print_household.py first. Blender 5.3 -b -P build_household.py -- all|export|proof."""
from pathlib import Path
from math import cos, sin, pi, radians
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
sys.dont_write_bytecode = True
import build_products as kit

OUT = HERE.parents[1]/'artifacts/prompt14_16/blender'
OUT.mkdir(parents=True,exist_ok=True)
kit.setup_ink('household_ink.png','Household enamel')

class Product(kit.Package):
    def face(self,loop,ink):
        if isinstance(ink,int):
            ink=[kit.uv(32+64*ink,980)]*len(loop)
        super().face(loop,ink)

    def stack(self,rows,colors):
        # Bottom, wall strips, top. Cross sections also work along a swept handle.
        assert len(colors)==len(rows)+1
        self.face(rows[0][::-1],colors[0])
        for lo,hi,ink in zip(rows,rows[1:],colors[1:]):
            self.seam(lo,hi,ink)
        self.face(rows[-1],colors[-1])

    def ring(self,x,z,rx,ry,n=8,phase=0):
        return self.row([(x+rx*cos(phase+i*2*pi/n),ry*sin(phase+i*2*pi/n),z) for i in range(n)])

    def tank(self,x,w,d,clip,z):
        p=[(x+u,v,h) for u,v,h in kit.bevel(w,d,clip,z)]
        return self.row([(x-w,0,z),p[7],*p[:3],(x+w,0,z),*p[3:7]])

def print_strip(tile,columns,y0,y1):
    x,y=tile
    def panel(i):
        j=i%(len(columns)-1)
        return [kit.uv(x+columns[k],y+h) for k,h in [(j,y0),(j+1,y0),(j+1,y1),(j,y1)]]
    return panel

def hex_section(a,b):
    return [(-a*.77,-b),(a*.77,-b),(a,0),(a*.77,b),(-a*.77,b),(-a,0)]

def detergent():
    m=Product('detergent',(.36,.50,.30))
    body=[m.tank(*args) for args in [
        (0,.453,.454,.091,0),(0,.50,.470,.059,.066),
        (0,.50,.50,.060,.51),(-.16,.267,.345,.086,.678),
        (-.175,.205,.226,.11,.779)]]
    # The shoulder falls away to leave a real opening below the handle.
    cols=[16,155,192,832,869,1008]
    m.stack(body,[0,0,print_strip((0,0),cols,504,5),1,1,1])
    grip=[]
    for x,z,dx,dz in [(.39,.425,.079,0),(.446,.596,.054,-.006),
                         (.437,.816,.051,-.015),(.283,.881,.013,-.046),(-.102,.778,-.012,-.044)]:
        grip.append(m.row([(x+u*dx,y,z+u*dz) for u,y in hex_section(1,.169)]))
    m.stack(grip,[0,0,1,1,1,1])
    # Deep measuring cup with a lip, narrower foot and contrasting neck ring.
    cup=[m.ring(-.175,z,r,r*1.17) for r,z in
         [(.189,.724),(.167,.816),(.205,.969),(.176,1)]]
    m.stack(cup,[1,3,4,3,4])
    return m.finish()

def shampoo():
    m=Product('shampoo',(.20,.35,.20))
    body=[m.tank(*args) for args in [
        (0,.434,.43,.112,0),(0,.50,.50,.069,.059),
        (0,.436,.431,.147,.621),
        (0,.204,.21,.103,.713)]]
    cols=[16,229,281,743,795,1008]
    m.stack(body,[6,6,print_strip((1024,0),cols,498,16),8,7])
    # Exposed piston and a low paddle that dips at its spout.
    neck=[m.ring(0,z,r,r) for r,z in [(.226,.699),(.226,.793),(.106,.808),(.106,.936)]]
    m.stack(neck,[6,9,10,11,9])
    top=[m.row([(x,u,z+v) for u,v in hex_section(w,h)]) for x,w,h,z in
         [(-.183,.162,.037,.955),(.286,.152,.042,.958),(.494,.084,.029,.892)]]
    m.stack(top,[9,10,10,9])
    return m.finish()

def toilet_paper():
    m=Product('toilet_paper',(.65,.45,.40))
    # Two compressed eight-sided rolls with warm cardboard bores, open at both ends.
    for x in [-.246,.246]:
        rows=[m.ring(x,z,w,d,8,pi/8) for z,w,d in [
            (0,.261,.488),(.95,.266,.515),(1,.224,.459),
            (1,.081,.133),(0,.076,.118)]]
        for i,col in enumerate([12,13,12,15,13]):
            m.seam(rows[i],rows[(i+1)%len(rows)],col)
    # A single opaque paper sleeve, leaving the top and foot of each roll visible.
    # At its ends, the front plane rounds back around the exposed paper.
    wrapper=[m.tank(0,w,d,.135,z) for w,d,z in [
        (.50,.50,.145),(.50,.50,.742),(.483,.484,.742),(.483,.484,.145)]]
    for i,col in enumerate([print_strip((0,510),[16,261,400,1136,1275,1520],407,12),17,17,17]):
        m.seam(wrapper[i],wrapper[(i+1)%4],col)
    return m.finish()

def frying_pan():
    m=Product('frying_pan',(.85,.12,.48))
    # True bowl wall, light rolled rim, dark interior and a recessed cooking surface.
    bowl=[m.ring(-.201,z,w,d/cos(pi/14),14) for z,w,d in [
        (0,.209,.358),(.167,.267,.50),(.72,.296,.50),
        (.89,.296,.50),(.89,.269,.458),(.227,.218,.36)]]
    m.stack(bowl,[18,19,18,20,21,26,22])
    # Sweep the insulating grip towards the near hand of the box-based carry pose.
    # X is the long axis, Y the front/back axis. Heights are relative to the flat foot.
    def loop(x,y,z,w,h):
        return m.row([(x+.055*u,y+u,z+v) for u,v in [(-w,-h*.81),(w*.74,-h),(w,0),(w*.74,h),(-w*.74,h),(-w,h*.63)]])
    handle=[loop(*args) for args in [
        (.049,-.145,.48,.091,.174),(.146,-.302,.507,.089,.25),
        (.185,-.359,.462,.14,.346),(.454,-.379,.53,.121,.395),
        (.494,-.38,.588,.090,.299)]]
    m.stack(handle,[19,20,25,23,24,25])
    return m.finish()

def studio(items):
    all_goods={obj.name:obj for obj in items}
    for file in ('products','pantry'):
        with bpy.data.libraries.load(str(HERE/(file+'.blend')),link=False) as (source,lib):
            lib.objects=list(source.objects)
        for obj in lib.objects:
            kit.scene.collection.objects.link(obj)
            all_goods[obj.name]=obj
    render=kit.studio(OUT)
    def shoot(name,group,angle,elev,width,vertical,center):
        for obj in all_goods.values(): obj.hide_render=True
        offset=0
        for ob in group:
            ob.hide_render=False
            ob.rotation_euler.z=radians(-angle)
            box=[ob.rotation_euler.to_matrix()@Vector(p) for p in ob.bound_box]
            left,right=min(p.x for p in box),max(p.x for p in box)
            ob.location=(offset-left,0,-min(p.z for p in box))
            offset+=right-left+.063
        span=offset-.063
        for ob in group: ob.location.x-=span*.5
        size=span+.19
        render(name,width,2*int(width*vertical/size/2),size,elev,center)

    if kit.MODE=='proof':
        shoot('proof',items,12,21,1540,.768,.206)
        return
    shoot('household',items,12,21,2440,.768,.206)
    for name,angle in [('front',0),('three_quarter',45),('side',90),('back',180)]:
        shoot(name,items,angle,15,2180,.762,.216)
    shoot('bottles',[all_goods['cooking_oil'],*items[:2]],5,9,1440,.661,.251)
    shoot('skillet',[items[3]],13,42,1280,.665,.049)
    order='can milk glass_drink juice cereal bread chips instant_noodles cooking_oil rice_bag watermelon detergent shampoo toilet_paper frying_pan'
    shoot('all_products',[all_goods[k] for k in order.split()],10,15,5100,.868,.267)

items=[detergent(),shampoo(),toilet_paper(),frying_pan()]
kit.export(items,'household')
if kit.MODE!='export': studio(items)
