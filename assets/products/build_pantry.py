"""Blender 5.3. Run print_pantry.py first, then blender -b -P build_pantry.py -- all."""
from pathlib import Path
from math import sin, cos, pi, radians
import sys
import bpy
from mathutils import Vector
HERE = Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
sys.dont_write_bytecode = True
import build_products as kit

OUT=HERE.parents[1]/'artifacts/prompt14_15/blender'
OUT.mkdir(parents=True,exist_ok=True)
kit.setup_ink('pantry_ink.png','Pantry ink')

class Pack(kit.Package):
    """Use one half-turn of print twice. The join is halfway across each side."""
    def __init__(self, key, size, tile):
        super().__init__(key,size)
        self.origin=(tile%3*672,tile//3*464)

    def face(self, loop, ink):
        if isinstance(ink,int):
            ink=[kit.uv(32+64*ink,976)]*len(loop)
        super().face(loop,ink)

    def print_uv(self,x,y):
        return kit.uv(self.origin[0]+x,self.origin[1]+y)

    def band(self,rings,us,ys):
        assert len(rings)==len(ys) and len(rings[0])==2*(len(us)-1)
        for k,(lo,hi) in enumerate(zip(rings,rings[1:])):
            def panel(i):
                i%=len(us)-1
                return [self.print_uv(us[u],ys[v]) for u,v in [(i,k),(i+1,k),(i+1,k+1),(i,k+1)]]
            self.seam(lo,hi,panel)

    def box(self,w,d,c,z):
        corners=kit.bevel(w,d,c,z)
        return self.row([(-w,0,z),corners[7],*corners[:3],(w,0,z),*corners[3:7]])

    def ring(self,r,z,n=12,x=0,y=0):
        return self.row([(x-r*cos(i*2*pi/n),y-r*sin(i*2*pi/n),z) for i in range(n)])

    def lid(self,profile,colors,x,y,n=12):
        rings=[self.ring(r,z,n,x,y) for r,z in profile]
        self.face(rings[0][::-1],colors[0])
        for a,b,color in zip(rings,rings[1:],colors):
            self.seam(a,b,color)
        self.face(rings[-1],colors[-1])

def glass():
    m=Pack('glass_drink',(.2,.45,.2),0)
    rows=[m.ring(r,z) for r,z in [
        (.426,0),(.5,.118),(.5,.564),(.485,.618),(.337,.693),
        (.206,.761),(.197,.89),(.21,.94)]]
    m.face(rows[0][::-1],5)
    for i,c in enumerate([0,None,0,1,0,0,1]):
        if c is not None: m.seam(rows[i],rows[i+1],c)
    m.band(rows[1:3],[16,123,229,336,443,549,656],[452,12])
    m.face(rows[-1],0)
    # Fluted crown cap. Folded edges, no transparency or second glass shell.
    crimp=m.row([((.275 if i%2 else .24)*cos(pi*i/6),
                  (.275 if i%2 else .24)*sin(pi*i/6),.922+.009*(i%2)) for i in range(12)])
    brim=m.row([(.24*cos(pi*i/6),.24*sin(pi*i/6),.982) for i in range(12)])
    cap=m.row([(.213*cos(pi*i/6),.213*sin(pi*i/6),1) for i in range(12)])
    m.face(crimp[::-1],3)
    m.seam(crimp,brim,3)
    m.seam(brim,cap,4)
    m.face(cap,3)
    return m.finish()

def juice():
    m=Pack('juice',(.24,.38,.24),1)
    rows=[m.box(*args) for args in [(.462,.47,.035,0),(.5,.5,.04,.024),
          (.5,.5,.04,.807),(.471,.462,.033,.858),(.413,.438,.021,.865)]]
    m.face(rows[0][::-1],10)
    m.seam(rows[0],rows[1],6)
    m.band(rows[1:3],[16,161,177,495,511,656],[452,12])
    m.seam(rows[2],rows[3],6)
    m.seam(rows[3],rows[4],7)
    m.face(rows[4],7)
    # Flat-top brick with two folded tabs and an offset screw closure.
    for side in [-1,1]:
        a=m.row([(side*x,y,z) for x,y,z in [(.34,-.395,.86),(.45,-.39,.85),(.46,.39,.85),(.34,.397,.86)]])
        b=m.row([(side*x,y,z) for x,y,z in [(.34,-.395,.878),(.45,-.39,.863),(.46,.39,.863),(.34,.397,.878)]])
        if side<0: a.reverse(); b.reverse()
        m.face(a[::-1],6)
        m.seam(a,b,6)
        m.face(b,10)
    m.lid([(.201,.857),(.201,.886),(.167,.897),(.18,.904),(.18,.981),(.157,1)],
          [11,11,8,8,9,8],.121,-.106,8)
    return m.finish()

def bread():
    m=Pack('bread',(.5,.22,.24),2)
    # Flat bottom and three large, curved bread shoulders under a cinched wrapper.
    rings=[]
    for j,(w,d,c,z) in enumerate([(.447,.425,.074,0),(.477,.5,.014,.042),(.474,.5,.037,.697),
                                     (.438,.438,.062,.84),(.406,.238,.052,.977)]):
        lower=[(-w,0,z),(-w,-d+c,z),(-w+c,-d,z)]
        for n in range(1,6):
            x=(n/3-1)*(w-c)
            loss=(.055 if n%2==0 else -.022) if j==4 else (.018 if j==3 and n%2==0 else 0)
            lower.append((x,-d,z-loss))
        lower.extend([(w-c,-d,z),(w,-d+c,z)])
        rings.append(m.row(lower+[(-x,-y,h) for x,y,h in lower]))
    m.face(rings[0][::-1],12)
    m.seam(rings[0],rings[1],13)
    m.band(rings[1:3],[16,96,116,189,262,336,410,483,556,576,656],[451,10])
    m.seam(rings[2],rings[3],13)
    m.seam(rings[3],rings[4],lambda i: 14 if i%10 in (1,2,4,6,8) else 13)
    cap=rings[-1]
    m.face([cap[0],cap[1],cap[2],cap[18],cap[19]],13)
    for i in range(2,8):
        m.face([cap[i],cap[i+1],cap[19-i],cap[20-i]],14)
    m.face(cap[8:13],13)
    # Flattened end seals along the long axis.
    for side in [-1,1]:
        a=m.row([(x+side*.463,y,h) for x,y,h in kit.bevel(.034,.346,.015,.405)])
        b=m.row([(x+side*.463,y,h) for x,y,h in kit.bevel(.034,.346,.015,.528)])
        m.face(a[::-1],17)
        m.seam(a,b,16)
        m.face(b,17)
    return m.finish()

def noodles():
    m=Pack('instant_noodles',(.30,.18,.25),3)
    # Pillow wrap with heat-crimped fins at the short ends, printed lid and side wall.
    rows=[m.box(*args) for args in [(.41,.417,.062,0),(.491,.497,.02,.132),(.491,.5,.015,.711),
                                   (.437,.476,.045,.845),(.392,.391,.035,.996)]]
    m.face(rows[0][::-1],18)
    m.seam(rows[0],rows[1],18)
    m.band(rows[1:4],[16,146,171,501,526,656],[449,314,274])
    m.seam(rows[3],rows[4],19)
    m.face(rows[-1],[m.print_uv(336+650*m.verts[i][0],126+282*m.verts[i][1]) for i in rows[-1]])
    for sign in [-1,1]:
        rings=[]
        for w,z in [(.437,.42),(.5,.477),(.5,.559),(.437,.628)]:
            rings.append(m.row([(sign*w,sign*(i/10-.5)*.938,z) for i in [0,10]]))
        # A welded band, with coloured serrations across the top face.
        m.face([v[0] for v in rings],18)
        m.face([v[-1] for v in rings][::-1],18)
        for j in range(4):
            a,b=rings[j],rings[(j+1)%4]
            ink=[m.print_uv(u,v) for u,v in [(8,8),(8,232),(48,232),(48,8)]] if j==2 else 18
            m.face([a[0],a[1],b[1],b[0]],ink)
    return m.finish()

def oil():
    m=Pack('cooking_oil',(.28,.40,.25),4)
    rows=[m.box(*args) for args in [(.453,.46,.067,0),(.497,.5,.072,.032),(.5,.5,.072,.10),
                                   (.5,.5,.072,.626),(.49,.48,.074,.668),(.437,.412,.076,.706)]]
    m.face(rows[0][::-1],22)
    m.seam(rows[0],rows[1],22)
    m.seam(rows[1],rows[2],23)
    m.band(rows[2:4],[16,142,176,496,530,656],[452,12])
    m.seam(rows[3],rows[4],23)
    m.seam(rows[4],rows[5],24)
    m.face(rows[-1],23)
    # Neck moulding, flip-top and raised grip. Leave daylight under the handle.
    m.lid([(.32,.659),(.278,.766),(.15,.856),(.15,.884),(.186,.892),
           (.188,.984),(.153,1)],
          [23,23,22,24,25,25,25],-.166,0,8)
    grip=[]
    for x,z,tx,tz in [(.406,.66,.074,0),(.4,.838,.076,-.026),(.3,.91,.034,-.05),
                      (.124,.91,0,-.05),(-.078,.795,-.039,-.051)]:
        grip.append(m.row([(x+u*tx,y,z+u*tz) for u,y,_ in kit.bevel(1,.13,.056,0)]))
    m.face(grip[0][::-1],22)
    for a,b in zip(grip,grip[1:]): m.seam(a,b,23)
    m.face(grip[-1],23)
    return m.finish()

def rice():
    m=Pack('rice_bag',(.55,.3,.4),5)
    # Heavy, bottom-filled sack. Pull the upper corners into a stitched gusset.
    def row(w,d,c,z,pinch,dip):
        side=[(-w+pinch,0,z+.012),(-w,-d+c,z),(-w+c,-d,z),(0,-d,z-dip),
              (w-c,-d,z),(w,-d+c,z)]
        return m.row(side+[(-x,-y,h) for x,y,h in side])
    rows=[row(*args) for args in [(.491,.49,.015,0,.004,0),(.5,.5,.013,.096,.015,.017),
            (.5,.5,.033,.466,.029,.02),(.478,.42,.051,.787,.029,.039),
            (.48,.071,.023,.886,.014,.036),(.489,.05,.019,.982,.004,.026)]]
    m.face(rows[0][::-1],27)
    m.seam(rows[0],rows[1],27)
    m.band(rows[1:4],[16,120,145,336,527,552,656],[447,192,12])
    m.seam(rows[3],rows[4],lambda i:30 if i%6 in (0,5) else 28)
    m.seam(rows[4],rows[5],29)
    m.face(rows[5],28)
    return m.finish()

def studio(items):
    # Read the actual approved objects for the group shot without exporting copies.
    with bpy.data.libraries.load(str(HERE/'products.blend'),link=False) as (_,lib):
        lib.objects=['can','milk','cereal','chips','watermelon']
    approved=lib.objects
    for item in approved: kit.scene.collection.objects.link(item)
    everything=items+approved
    render=kit.studio(OUT)
    def lineup(name,group,angle,width=1920,scale=1):
        for obj in everything: obj.hide_render=True
        offset=0
        places=[]
        for ob in group:
            ob.hide_render=False
            ob.scale=Vector((scale,scale,scale))
            ob.rotation_euler.z=radians(-angle)
            box=[ob.rotation_euler.to_matrix()@Vector(p)*scale for p in ob.bound_box]
            left,right=min(p.x for p in box),max(p.x for p in box)
            places.append((ob,offset-left,-min(p.z for p in box)))
            offset+=right-left+.061
        span=offset-.061
        for ob,x,z in places: ob.location=(x-span*.5,0,z)
        size=span+.208
        height,center=(.825,.297) if name=='all_products' else (.705,.215)
        render(name,width,2*int(width*height/size/2),size,12,center)
    proof=kit.MODE=='proof'
    lineup('proof' if proof else 'pantry',items,13,1480 if proof else 2400)
    if proof: return
    lineup('all_products',approved[:2]+items[:2]+[approved[2],items[2],approved[3],*items[3:],approved[4]],11,3800)
    for key,group in [('drinks',approved[:2]+items[:2]),('food',items[2:]+approved[2:4])]:
        for angle in (0,45):
            lineup(key+'_'+str(angle),group,angle,1890)
    lineup('side',items,90)
    lineup('back',items,180)

items=[glass(),juice(),bread(),noodles(),oil(),rice()]
kit.export(items,'pantry')
if kit.MODE!='export': studio(items)
