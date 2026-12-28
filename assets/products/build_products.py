"""Blender 5.3 background build. Generate market_ink.png with print_atlas.py first.
Run blender -b --factory-startup -P assets/products/build_products.py -- all
Use -- proof for a fast studio pass, -- export to skip the studio.
"""
from pathlib import Path
from math import radians, sin, cos, pi
import sys
import bpy
import bmesh
from mathutils import Vector

HERE = Path(__file__).resolve().parent
OUT = HERE.parents[1]/'artifacts/prompt14_14/blender'
OUT.mkdir(exist_ok=True, parents=True)
MODE = sys.argv[sys.argv.index('--')+1] if '--' in sys.argv else 'all'
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene

def setup_ink(image, name):
    global material
    material = bpy.data.materials.new(name)
    if bpy.app.version < (5, 0, 0): material.use_nodes = True
    material.use_backface_culling = True
    tree = material.node_tree
    bsdf = tree.nodes.get('Principled BSDF')
    bsdf.inputs['Roughness'].default_value = .86
    bsdf.inputs['Specular IOR Level'].default_value = .22
    tex = tree.nodes.new('ShaderNodeTexImage')
    tex.location = (-490,300)
    tex.image = bpy.data.images.load(str(HERE/image))
    tex.image.pack()
    tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])

# One object per SKU. All pieces use one opaque UV atlas, including unprinted folds.
def solid(index):
    return ((32+64*index)/2048, 1-493/1024)

def uv(px, py):
    return (px/2048, 1-py/1024)

class Package:
    def __init__(self, key, size):
        self.key, self.size = key, size
        self.verts, self.faces, self.coords = [], [], []

    def row(self, points):
        start = len(self.verts)
        self.verts.extend(points)
        return list(range(start,len(self.verts)))

    def face(self, loop, ink):
        self.faces.append(loop)
        self.coords.extend([solid(ink)]*len(loop) if isinstance(ink,int) else ink)

    def seam(self, a, b, ink):
        for i, v in enumerate(a):
            j=(i+1)%len(a)
            self.face([v,a[j],b[j],b[i]], ink(i) if callable(ink) else ink)

    def wrap(self, a, b, us, bottom, top, cut):
        # Print crosses the creases. The only cut is hidden on a side or the back.
        def panel(i):
            u,v=us[i:i+2]
            if i >= cut:  # Repeat exactly one 512 px print without sampling another SKU.
                u,v=u-512,v-512
            return [uv(u,bottom),uv(v,bottom),uv(v,top),uv(u,top)]
        self.seam(a,b,panel)

    def finish(self):
        data=bpy.data.meshes.new('Package_'+self.key)
        data.from_pydata(self.verts,[],self.faces)
        assert not data.validate(), self.key
        layer=data.uv_layers.new(name='Print')
        assert len(data.loops)==len(self.coords)
        for loop,coord in zip(layer.data,self.coords):
            loop.uv=coord
        data.materials.append(material)
        bm=bmesh.new()
        bm.from_mesh(data)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges), self.key
        assert all(f.calc_area()>1e-10 for f in bm.faces)
        assert bm.calc_volume(signed=True)>0
        bm.free()
        # The source and GLB share the physics centre. Blender -Y becomes Godot +Z.
        for v in data.vertices:
            v.co = Vector((v.co.x*self.size[0], v.co.y*self.size[2], (v.co.z-.5)*self.size[1]))
        data.update()
        obj=bpy.data.objects.new(self.key,data)
        scene.collection.objects.link(obj)
        print('SKU',obj.name,'vertices',len(data.vertices),'triangles',sum(len(p.vertices)-2 for p in data.polygons))
        return obj

def bevel(w,d,c,z):
    return [(-w+c,-d,z),(w-c,-d,z),(w,-d+c,z),(w,d-c,z),
            (w-c,d,z),(-w+c,d,z),(-w,d-c,z),(-w,-d+c,z)]

def can():
    m=Package('can',(.28,.32,.28))
    n=16
    def ring(r,z):
        return m.row([(r*sin(i*2*pi/n-pi),-r*cos(i*2*pi/n-pi),z) for i in range(n)])
    profile=[(.406,.0),(.446,.019),(.478,.085),(.478,.792),(.425,.883),
             (.429,.893),(.429,.932),(.420,.942),(.371,.942),(.362,.894)]
    rings=[ring(*p) for p in profile]
    m.face(rings[0][::-1],3)
    for i,(a,b) in enumerate(zip(rings,rings[1:])):
        if i==2:
            m.wrap(a[4:]+a[:4],b[4:]+b[:4],[256+64*j for j in range(n+1)],459,12,8)
        else:
            m.seam(a,b,[3,1,None,0,3,1,2,2,3][i])
    m.face(rings[-1],1)
    # Folded tab with a true through-hole and chamfered ends.
    def tab(w,d,c,h):
        return m.row([(x*.88+y*.453+.09, y*.88-x*.453+.045, .927+z+.177*y) for x,y,z in bevel(w,d,c,h)])
    rows=[tab(.158,.202,.059,0),tab(.168,.212,.063,.009),tab(.168,.212,.063,.034),
          tab(.156,.20,.055,.045),tab(.096,.124,.042,.045),tab(.087,.115,.039,.037),tab(.087,.115,.039,0)]
    for i,a in enumerate(rows):
        m.seam(a,rows[(i+1)%len(rows)],[3,1,2,2,1,3,3][i])
    return m.finish()

def milk():
    m=Package('milk',(.25,.48,.25))
    base=m.row(bevel(.485,.485,.021,0))
    lo=m.row(bevel(.50,.5,.02,.018))
    hi=m.row(bevel(.50,.5,.02,.703))
    m.face(base[::-1],5)
    m.seam(base,lo,4)
    m.wrap(lo,hi,[1024+v for v in (127,375,381,633,639,887,893,1145,1151)],498,12,6)
    fold=m.row(bevel(.488,.038,.012,.888))
    for i in [0,1,3,4,5,7]:
        j=(i+1)%8
        m.face([hi[i],hi[j],fold[j],fold[i]],6 if i in (0,4) else 4)
    for i,s in [(2,1),(6,-1)]:
        # Recessed gusset folded inwards instead of a flat triangular cap.
        mid=m.row([(.34*s,0,.803)])[0]
        contour=[hi[i],hi[i+1],fold[i+1],fold[i]]
        for n,a in enumerate(contour):
            m.face([a,contour[(n+1)%4],mid],[4,5,5,5][n])
    seam=m.row(bevel(.488,.038,.012,.984))
    tip=m.row(bevel(.467,.032,.009,1))
    m.seam(fold,seam,7)
    m.seam(seam,tip,6)
    m.face(tip,6)
    return m.finish()

def cereal():
    m=Package('cereal',(.3,.4,.2))
    layers=[m.row(bevel(w,d,c,h)) for w,d,c,h in
            [(.486,.48,.014,0),(.50,.5,.014,.011),(.5,.5,.014,.987),(.489,.484,.012,1)]]
    a,b,c,d=layers
    m.face(a[::-1],9)
    m.seam(a,b,lambda i:7 if i in [0,1,4,5] else 9)
    coords=[110,404,409,617,622,916,921,1129,1134]
    m.wrap(b,c,coords,1013,522,6)
    m.seam(c,d,lambda i:8 if i in (0,5,6,7) else 9)
    m.face(d,8)
    # Brown tuck end on the yellow lid.
    a=m.row([(x+.288,y,z) for x,y,z in bevel(.191,.462,.014,.994)])
    b=m.row([(x+.288,y,z) for x,y,z in bevel(.187,.456,.014,1.006)])
    m.face(a[::-1],9)
    m.seam(a,b,9)
    m.face(b,9)
    return m.finish()

def chips():
    m=Package('chips',(.35,.30,.16))
    # Broad pillow, pinched seams and a few asymmetric corner folds.
    def row(z,w,d,c,dip,shift):
        points=[(-w,-d*.27,0),(-w+c,-d*.87,-dip*.38),(shift,-d,-dip),
                (w-c,-d*.9,dip*.06),(w,-d*.27,0),(w,.27*d,0),
                (w-c,d*.9,dip*.06),(shift,d,-dip),(c-w,d*.87,-dip*.38),(-w,.27*d,0)]
        return m.row([(x,y,z+dz) for x,y,dz in points])
    # The gloved thumbs seat on the two corners just above the lower seal.
    layers=[row(*p) for p in [(0.01,.498,.045,.025,-.016,-.03),
            (.086,.49,.057,.03,-.018,-.04),(.161,.487,.489,.010,.008,.09),
            (.51,.458,.50,.035,-.022,.02),(.82,.469,.439,.052,.038,-.08),
            (.91,.485,.063,.035,.021,.045),(.996,.49,.047,.025,.034,.062)]]
    m.face(layers[0][::-1],10)
    ys=[1016,968,898,772,644,570,520]
    u=[1024+x for x in (68,102,229,352,414,580,614,741,864,926,1092)]
    for i,(a,b) in enumerate(zip(layers,layers[1:])):
        m.wrap(a,b,u,ys[i],ys[i+1],9)
    m.face(layers[-1],11)
    return m.finish()

def watermelon():
    m=Package('watermelon',(.56,.56,.56))
    n=16
    rows=[]
    for h,r,offset in [(0,.116,0),(.057,.245,.10),(.159,.37,-.10),(.32,.469,.28),
                       (.513,.50,-.25),(.684,.462,.23),(.834,.358,-.2),(.927,.223,.1),(.955,.09,0)]:
        rows.append(m.row([(r*sin((i+offset)*2*pi/n),-r*cos((i+offset)*2*pi/n),h) for i in range(n)]))
    m.face(rows[0][::-1],13)
    for a,b in zip(rows,rows[1:]):
        m.seam(a,b,lambda i:12+i%2)
    m.face(rows[-1],12)
    end=[]
    for x,h,r,angle in [(0,.941,.037,0),(.019,1.027,.041,.68),(.113,1.059,.035,1.25),(.121,1.061,.029,1.25)]:
        end.append(m.row([(x+r*cos(i*pi/3)*cos(angle),r*sin(i*pi/3),h-r*cos(i*pi/3)*sin(angle)) for i in range(6)]))
    m.face(end[0][::-1],14)
    for a,b in zip(end,end[1:]): m.seam(a,b,14)
    m.face(end[-1],15)
    return m.finish()

def export(items, stem, spacing=.6):
    for i,obj in enumerate(items):
        obj.location.x=(i-(len(items)-1)/2)*spacing
        obj.select_set(True)
    bpy.context.view_layer.objects.active=items[0]
    if MODE != 'proof':
        bpy.ops.wm.save_as_mainfile(filepath=str(HERE/(stem+'.blend')))
        bpy.ops.export_scene.gltf(filepath=str(HERE/(stem+'.glb')),export_format='GLB',
            use_selection=True,export_materials='EXPORT',export_yup=True,export_animations=False,
            export_cameras=False,export_lights=False)

def studio(out):
    scene.world=bpy.data.worlds.new("Sky fill")
    scene.world.color=(.54,.58,.69)
    scene.render.engine='CYCLES'
    scene.cycles.samples=3 if MODE=='proof' else 8
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=3
    scene.view_settings.view_transform='Khronos PBR Neutral'
    bpy.ops.mesh.primitive_plane_add(size=300)
    plane=bpy.context.object
    floor=bpy.data.materials.new("Studio")
    if bpy.app.version < (5, 0, 0): floor.use_nodes = True
    floor.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=(.43,.525,.78,1)
    plane.data.materials.append(floor)
    def light(loc,power,size):
        bpy.ops.object.light_add(type='AREA',location=loc)
        ob=bpy.context.object
        ob.data.energy=power
        ob.data.shape='DISK'
        ob.data.size=size
        ob.rotation_euler=(Vector((0,0,.5))-ob.location).to_track_quat('-Z','Y').to_euler()
    light((-3.5,-4,6),400,4.5)
    light((2,-4,2),134,4)
    light((0,2.4,5),285,3)
    bpy.ops.object.camera_add()
    cam=bpy.context.object
    cam.data.type='ORTHO'
    scene.camera=cam
    def shoot(name,w,h,scale,elev,target):
        scene.render.resolution_x=w
        scene.render.resolution_y=h
        scene.render.resolution_percentage=100
        cam.data.ortho_scale=scale
        cam.location=(0,-10,target+10*sin(radians(elev))/cos(radians(elev)))
        cam.rotation_euler=(radians(90-elev),0,0)
        scene.render.filepath=str(out/(name+'.png'))
        bpy.ops.render.render(write_still=True)
    return shoot

def render_original(items):
    shoot=studio(OUT)
    # Uniform preview scaling per object for comparison with the illustration.
    for ob,x,h,deg in zip(items,[-1.726,-.976,-.221,.718,1.73],[.81,.93,.971,.843,.85],[0,-17,-11,-5,-6]):
        ob.scale=Vector((1,1,1))*h/ob.dimensions.z
        ob.rotation_euler.z=radians(deg)
        ob.location=(x,0,-min(v.co.z for v in ob.data.vertices)*ob.scale.z)
    shoot('proof' if MODE=='proof' else 'lineup',1600 if MODE=='proof' else 2040,
          604 if MODE=='proof' else 770,4.36,10,.48)
    if MODE=='proof': return
    for ob in items: ob.hide_render=True
    for ob in items:
        ob.hide_render=False
        ob.location.x=0
        for name,deg in [('front',0),('quarter',45),('side',90),('rear',180)]:
            ob.rotation_euler.z=-radians(deg)
            shoot(ob.name+'_'+name,672,672,1.32,11,.48)
        ob.hide_render=True

if __name__=='__main__':
    setup_ink('market_ink.png','Market ink')
    items=[can(),milk(),cereal(),chips(),watermelon()]
    export(items,'products')
    if MODE!='export': render_original(items)
