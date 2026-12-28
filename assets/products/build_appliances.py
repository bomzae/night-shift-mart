"""Desktop Python print_appliances.py, then Blender -b -P build_appliances.py -- all|proof|export."""
from math import cos, sin, pi, radians
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
sys.dont_write_bytecode = True
import build_products as kit

OUT = HERE.parents[1]/'artifacts/prompt14_17/blender'
OUT.mkdir(exist_ok=True,parents=True)
kit.setup_ink('appliances_ink.png','Appliance enamel')

def rect(x,z,w,h,cut=0):
    if not cut:
        return [(x-w/2,z-h/2),(x+w/2,z-h/2),(x+w/2,z+h/2),(x-w/2,z+h/2)]
    return [(x+u,z+v) for u,v,_ in kit.bevel(w/2,h/2,cut,0)]

def disc(x,z,r,n=10):
    return [(x+r*cos(2*pi*i/n),z+r*sin(2*pi*i/n)) for i in range(n)]

def panel(index):
    # Cap projected onto its own padded atlas tile. Back caps are viewed from +Y.
    def uv(outline):
        x,z=zip(*outline)
        w,h=max(x)-min(x),max(z)-min(z)
        return [kit.uv(1024*(index%2)+16+992*((u-min(x))/w if index<2 else (max(x)-u)/w),
                       512*(index//2)+16+(480 if index<2 else 384)*(max(z)-v)/h) for u,v in outline]
    return uv

class Appliance(kit.Package):
    # Model in metres, from the shelf upwards. Normalize just once for Package.finish.
    def row(self,points):
        w,h,d=self.size
        return super().row([(x/w,y/d,z/h) for x,y,z in points])

    def face(self,loop,ink):
        if isinstance(ink,int):
            ink=[kit.uv(32+64*ink,976)]*len(loop)
        super().face(loop,ink)

    def form(self,axis,rings,colors):
        # Right-handed planes for the front, horizontal decks and both axles.
        assert len(colors)==len(rings)+1
        assert len(set(len(section) for _,section in rings))==1
        rows=[]
        for depth,section in rings:
            if axis=='face': pts=[(u,-depth,v) for u,v in section]
            elif axis=='top': pts=[(u,v,depth) for u,v in section]
            else: pts=[(axis*depth,axis*u,v) for u,v in section]
            rows.append(self.row(pts))
        for i in (0,-1):
            color=colors[i]
            if callable(color): color=color(rings[i][1])
            if i==0:
                self.face(rows[0][::-1],color if isinstance(color,int) else color[::-1])
            else: self.face(rows[-1],color)
        for lo,hi,color in zip(rows,rows[1:],colors[1:-1]):
            self.seam(lo,hi,color)

    def keycap(self,d,x,z,w,h,cut,rise,side,top):
        self.form('face',[(d,rect(x,z,w,h,cut)),(d+rise,rect(x,z,w*.92,h*.92,cut*.8))],[side,side,top])

def tv():
    m=Appliance('tv',(1.05,.75,.25))
    # One continuous housing, deep lower chin and a recessed cold screen.
    m.form('face',[
        (-.104,rect(0,.411,.85,.54,.05)),
        (-.042,rect(0,.407,1.014,.636,.068)),
        (-.023,rect(0,.407,1.05,.686,.072)),
        (.089,rect(0,.407,1.05,.686,.072)),
        (.124,rect(0,.407,1.003,.646,.053)),
        (.124,rect(0,.438,.927,.517,.048)),
        (.110,rect(0,.438,.904,.495,.046)),
        (.121,rect(0,.438,.878,.467,.052))],
        [panel(2),0,1,0,1,0,3,2,panel(0)])
    # Splayed runners. Stand depth, not the TV screen, meets the front of the box.
    for s in (-1,1):
        m.form('top',[(0,rect(.348*s,0,.128,.25)),(.026,rect(.346*s,0,.119,.243)),
                      (.094,rect(.31*s,-.011,.088,.128))],[3,3,1,0])
    m.keycap(.117,.401,.132,.083,.033,.009,.008,5,5)
    return m.finish()

def microwave():
    m=Appliance('microwave',(.68,.50,.45))
    m.form('face',[
        (-.225,rect(0,.259,.622,.438,.037)),
        (-.202,rect(0,.259,.68,.482,.046)),
        (.145,rect(0,.259,.68,.482,.046)),
        (.179,rect(0,.259,.643,.444,.034))],[panel(3),10,8,9,8])
    # Dark door seal, enamel surround and inset perforated window.
    m.form('face',[
        (.172,rect(-.071,.259,.489,.413,.03)),
        (.186,rect(-.071,.259,.489,.413,.03)),
        (.203,rect(-.071,.259,.468,.395,.025)),
        (.203,rect(-.099,.259,.372,.331,.048)),
        (.216,rect(-.099,.259,.352,.31,.042))],[11,11,9,8,11,panel(1)])
    # Pull mounted on two short feet. No separate interaction or rigid body.
    for z in [.129,.389]:
        m.keycap(.199,.126,z,.041,.045,0,.019,13,13)
    m.keycap(.214,.126,.259,.052,.315,.012,.011,13,12)
    m.keycap(.172,.252,.399,.115,.057,.009,.018,10,15)
    m.form('face',[(.174,disc(.252,.279,.065)),(.190,disc(.252,.279,.065)),
                   (.215,disc(.252,.279,.061)),(.223,disc(.252,.279,.053))],[10,14,13,12,12])
    m.keycap(.221,.252,.314,.012,.029,0,.004,14,14)
    m.keycap(.176,.252,.134,.101,.054,.011,.019,13,12)
    for s in (-1,1):
        m.form('top',[(0,rect(s*.25,.01,.076,.33)),(.031,rect(s*.25,.01,.09,.34))],[11,11,11])
    return m.finish()

def vacuum():
    m=Appliance('vacuum_cleaner',(.60,.75,.50))
    # Compact vacuum with its pickup head docked. The broad bin sides meet the grip envelope.
    m.form('top',[
        (.084,rect(0,.043,.35,.31,.088)),
        (.191,rect(0,.038,.415,.398,.084)),
        (.352,rect(0,0,.554,.498,.064)),
        (.391,rect(0,0,.574,.488,.051)),
        (.501,rect(0,0,.574,.488,.051)),
        (.565,rect(0,.006,.527,.433,.086)),
        (.618,rect(0,.015,.39,.296,.071))],[19,19,16,21,20,16,17,17])
    # Open grip in the lid, with a low crown and bevelled corners.
    grip=[]
    for x,z,u,v in [(-.142,.596,.029,0),(-.142,.692,.029,-.012),(-.109,.723,.012,-.027),
                    (.109,.723,-.012,-.027),(.142,.692,-.029,-.012),(.142,.596,-.029,0)]:
        grip.append(m.row([(x+i*u,.02+j,z+i*v) for i,j in [(-1,-.035),(1,-.035),(1,.035),(-1,.035)]]))
    m.face(grip[0][::-1],22)
    for a,b in zip(grip,grip[1:]): m.seam(a,b,23)
    m.face(grip[-1],22)
    for s in (-1,1):
        m.form(s,[(.167,disc(.073,.154,.154/cos(pi/10),10)),(.275,disc(.073,.154,.154/cos(pi/10),10)),
                  (.3,disc(.073,.154,.135,10)),(.3,disc(.073,.154,.070,10))],[22,22,23,20,17])
    # Central port and broad floor shoe. The short angled neck is fixed, not a live hose.
    m.form('face',[(.113,disc(0,.245,.103,8)),(.219,disc(0,.245,.098,8)),(.237,disc(0,.245,.083,8))],[19,22,24,23])
    m.form('top',[(.048,rect(0,-.178,.185,.086,.018)),(.221,rect(0,-.169,.133,.086,.018))],[22,22,23])
    m.form('top',[(0,rect(0,-.187,.545,.122,.02)),(.037,rect(0,-.185,.556,.122,.021)),
                  (.081,rect(0,-.181,.51,.11,.019)),(.104,rect(0,-.18,.214,.102,.016))],[22,22,17,16,17])
    m.keycap(.236,0,.449,.082,.127,.016,.014,19,16)
    m.keycap(.241,0,.021,.4,.019,0,.009,29,29)
    return m.finish()

def studio(items):
    objects={ob.name:ob for ob in items}
    if kit.MODE!='proof':
        for stem in ('products','pantry','household'):
            with bpy.data.libraries.load(str(HERE/(stem+'.blend')),link=False) as (src,dest):
                dest.objects=list(src.objects)
            for ob in dest.objects:
                kit.scene.collection.objects.link(ob)
                objects[ob.name]=ob
    render=kit.studio(OUT)
    def shoot(name,group,angle,elev,width,vertical,center):
        for ob in objects.values(): ob.hide_render=True
        pos=0
        for ob in group:
            ob.hide_render=False
            ob.rotation_euler.z=radians(-angle)
            corners=[ob.rotation_euler.to_matrix()@Vector(p) for p in ob.bound_box]
            x=[v.x for v in corners]
            ob.location=(pos-min(x),0,-min(v.z for v in corners))
            pos+=max(x)-min(x)+.085
        pos-=.085
        for ob in group: ob.location.x-=pos*.5
        span=pos+.19
        render(name,width,2*int(width*vertical/span/2),span,elev,center)
    if kit.MODE=='proof':
        shoot('proof',items,16,13,1580,1.025,.348)
        shoot('proof_rear',items,139,18,1400,1.12,.348)
        return
    shoot('appliances',items,16,13,2510,1.025,.348)
    for name,angle in [('front',0),('three_quarter',45),('side',90),('back',180)]:
        shoot(name,items,angle,13,2190,1.063,.351)
    order='can milk glass_drink juice cereal bread chips instant_noodles cooking_oil rice_bag watermelon detergent shampoo toilet_paper frying_pan tv microwave vacuum_cleaner'
    shoot('all_products',[objects[k] for k in order.split()],11,13,6800,1.045,.35)

items=[tv(),microwave(),vacuum()]
kit.export(items,'appliances',spacing=1.02)
if kit.MODE!='export': studio(items)
