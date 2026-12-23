"""KING RAT, Blender 5.3. Run blender -b -t 8 -P build_king_rat.py [-- draft].
Coordinates are reference drawing units, converted to metres at the mesh boundary.
The figure faces Blender -Y. No generated proxy, external assets or physics objects.
"""
from pathlib import Path
import sys
from math import sin,cos,pi,tau,radians
import bpy, bmesh
from mathutils import Vector
HERE=Path(__file__).resolve().parent
OUT=HERE.parents[2]/"artifacts/prompt14_13"
sys.path.insert(0,str(HERE))
sys.dont_write_bytecode=True
import king_rat_motion as motion
K=motion.K
draft="draft" in sys.argv
dest=OUT/"blender"
dest.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version=0
scene=bpy.context.scene
rig={}
colors={}
def unit(p):
    return Vector(p)*K

def pivot(name,parent=None,pos=(0,0,0)):
    p=bpy.data.objects.new(name,None)
    scene.collection.objects.link(p)
    p.parent=parent
    p.empty_display_size=.05
    p.location=unit(pos)
    rig[name]=p
    return p

def paint(key,rgb):
    m=bpy.data.materials.new(key)
    col=tuple((int(rgb[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
    m.diffuse_color=col
    m.use_nodes=True
    bsdf=m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value=col
    bsdf.inputs["Roughness"].default_value=.83
    bsdf.inputs["Specular IOR Level"].default_value=.18
    m.use_backface_culling=True
    colors[key]=m

for name,rgb in dict(Mulberry="665269",Vanilla="ffd4a0",Salmon="ff8890",Coral="fa6a69",
        Ink="422a43",Grape="341c32",Ivory="fff0dc",Tongue="e75168",Basket="f94a10",
        Handle="313656",Hinge="69485c",Lid="372135").items():
    paint(name,rgb)

class Part:
    def __init__(self,name,parent):
        self.name=name
        self.parent=parent
        self.vertices=[]
        self.faces=[]
        self.slots=[]
        self.ids=[]

    def face(self,f,color):
        if color not in self.slots: self.slots.append(color)
        self.faces.append(f)
        self.ids.append(self.slots.index(color))

    def rings(self,rows,color,closed=False):
        # Successive corresponding rings, including recessed lips and their returns.
        n=len(rows[0])
        start=len(self.vertices)
        for row in rows:
            assert len(row)==n
            self.vertices.extend(unit(v) for v in row)
        for k in range(len(rows) if closed else len(rows)-1):
            a=start+k*n
            b=start+((k+1)%len(rows))*n
            for j in range(n):
                u=(j+1)%n
                self.face([a+j,a+u,b+u,b+j],color(k,j) if callable(color) else color)
        if not closed:
            self.face(list(range(start,start+n)),color(-1,0) if callable(color) else color)
            end=start+len(rows)*n
            self.face(list(range(end-n,end)),color(len(rows)-1,0) if callable(color) else color)
        return self

    def finish(self,bevel=0):
        me=bpy.data.meshes.new(self.name)
        me.from_pydata(self.vertices,[],self.faces)
        for m in self.slots: me.materials.append(colors[m])
        for f,i in zip(me.polygons,self.ids): f.material_index=i
        assert not me.validate(),self.name
        bm=bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges),self.name
        assert bm.calc_volume(signed=True)>0,self.name
        assert min(f.calc_area() for f in bm.faces)>1e-10,self.name
        bm.to_mesh(me)
        bm.free()
        me.update()
        obj=bpy.data.objects.new(self.name,me)
        scene.collection.objects.link(obj)
        obj.parent=self.parent
        if bevel:
            mod=obj.modifiers.new("Edge cut","BEVEL")
            mod.width=bevel*K
            mod.segments=1
            mod.limit_method="ANGLE"
            mod.angle_limit=.54
        return obj

def octagon(w,h,r):
    return [(-w+r,h),(w-r,h),(w,h-r),(w,-h+r),(w-r,-h),(-w+r,-h),(-w,-h+r),(-w,h-r)]

def oval(w,h,n=12):
    return [(w*sin(tau*i/n),h*cos(tau*i/n)) for i in range(n)]

def front(path,depth,x=0,z=0,k=1):
    return [(x+k*u,depth,z+k*v) for u,v in path]

def layer(z,x,y,w,d,n=12):
    return [(x+a,y+b,z) for a,b in oval(w,d,n)]

def panel(p,path,back,face,c):
    p.rings([front(path,back),front(path,face)],c)

root=pivot("KingRat_DirectionB")
base=pivot("Mass",root)
trunk=pivot("Belly",base)
# The cream underbelly belongs to the same continuous pear as the back.
rows=[]
for z,rx,ry,y,arc in [
    (-241,111,99,-10,29),(-232,188,161,-10,37),(-197,253,217,-12,43),
    (-129,302,247,-15,44),(-48,319,258,-12,43),(38,298,247,-6,40),
    (123,254,219,1,31),(202,199,171,-9,26),(251,136,116,-18,23),(270,71,66,-29,18)]:
    theta=[0,arc*.52,arc,arc+(90-arc)*.5,90,112.5,135,157.5,180]
    theta+= [360-a for a in reversed(theta[1:-1])]
    # Shape a nape below the rear of the basket in the low four-foot pose.
    section=[]
    for a in theta:
        y0=y-ry*cos(radians(a))
        cut=max(0,z-85)*.66*motion.ease((y0+248)/94)*(1-.72*motion.ease((y0-26)/136))
        tuck=motion.ease(-y0/136)*motion.ease((z-80)/152)
        section.append((rx*sin(radians(a)),y0-22*tuck,z-cut+13*tuck))
    rows.append(section)
Part("Pear and bib",trunk).rings(rows,lambda i,j:"Vanilla" if i>=0 and i<len(rows)-1 and j in (0,1,14,15) else "Mulberry").finish()

# A recessed throat fills the bend from the cheek line into the breast.
neck=pivot("Throat",root)
Part("Throat bridge",neck).rings([layer(z,0,y,w,d,12) for z,y,w,d in [
    (-99,-8,68,85),(-75,-4,130,126),(-10,0,159,170),(45,-4,152,154),
    (87,15,122,105),(112,60,87,55),(139,81,46,34)]],"Mulberry").finish()
head=pivot("Head",root)
Part("Cranium",head).rings([layer(z,0,y,w,d,16) for z,y,w,d in [
    (-130,3,95,95),(-91,1,162,143),(-25,0,188,163),(40,1,180,163),
    (94,3,152,151),(159,-3,133,127),(204,0,119,115),(241,0,100,93)]],"Mulberry").finish()
# The muzzle turns inward at the smile, forming a real well with a back and side walls.
muzzle=pivot("Muzzle",head)
lip=[(-71,-28),(-57,-36),(-34,-39),(-9,-40),(11,-40),(34,-38),(54,-31),(70,-17),
     (63,-43),(54,-63),(42,-82),(26,-94),(7,-100),(-12,-100),(-32,-94),(-49,-79),(-60,-57)]
outer=[(-112,-7),(-91,11),(-63,16),(-24,13),(22,14),(63,19),(93,13),(111,2),
       (111,-42),(109,-82),(91,-111),(69,-128),(35,-136),(-16,-137),(-54,-132),(-87,-118),(-104,-79)]
def smile(k,y):
    return [(x*k,y+abs(x)*.19,-58+(z+58)*k) for x,z in lip]
part=Part("Sculpted smile",muzzle)
part.rings([front(outer,-97,k=.86),front(outer,-174),smile(1.17,-208),smile(1,-216),
            smile(.93,-196),smile(.83,-175)],lambda i,j:"Grape" if i>=3 else "Vanilla").finish()
jaw=pivot("Jaw",muzzle)
tongue=[(-12,-96),(-6,-83),(10,-70),(31,-60),(46,-60),(51,-64),(39,-82),(25,-92),(12,-96)]
panelled=Part("Tongue",jaw)
panelled.rings([front(tongue,-181),[(x,-204+abs(x)*.15,z) for x,z in tongue]],"Tongue").finish(1.7)
p=Part("Pair of incisors",muzzle)
for s in [-1,1]:
    p.rings([front(octagon(16,20,3),y,17*s,-55) for y in [-189,-212]],"Ivory")
p.finish(2.4)
nose=pivot("Nose",muzzle,(0,-207,6))
nose_outline=[(-32,32),(22,31),(45,20),(49,-5),(29,-30),(-8,-37),(-38,-23),(-51,-2),(-47,20)]
Part("Coral nose",nose).rings([front(nose_outline,16,k=.76),front(nose_outline,-12),
    front(nose_outline,-42,0,3,.76),front(nose_outline,-50,-3,8,.42)],"Coral").finish()
for s,side in [(-1,"L"),(1,"R")]:
    ear=pivot("Ear"+side,head,(s*232,44,122))
    p=Part("Shell"+side,ear)
    p.rings([[(x*(.64 if x*s<0 else .97),y,z) for x,z in oval(w,h,10)] for w,h,y in [(56,57,28),(81,81,8),(78,78,-17),(55,56,-21),(50,51,-12)]],
            lambda i,j:"Salmon" if i>=3 else "Mulberry").finish(1.5)
    # The ear folds back from a short root below the rear rim.
    Part("Ear base"+side,head).rings([layer(z,x*s,y,w,d,10) for z,x,y,w,d in
        [(16,135,32,26,25),(38,169,49,51,27),(70,198,58,42,19),(92,234,57,22,9)]],"Mulberry").finish()
    cheek=pivot("Cheek"+side,head,(s*128,-143,-57))
    # A tapered wedge wrapping around the side, with the inward corner buried
    # in the snout. Use the actual facets for the two raised whisker strokes.
    outline=[(-96,48),(-54,68),(8,94),(49,93),(87,71),(109,34),(114,-9),(103,-50),
             (77,-78),(34,-89),(-19,-88),(-70,-71),(-96,-40),(-105,7)]
    rows=[]
    for y,k,dx,dz in [(117,.57,0,-4),(53,.93,-4,0),(-7,1,0,0),(-54,.86,6,0),(-77,.61,10,0),(-85,.36,6,3)]:
        rows.append([(s*(x*k+dx),y+max(0,x)*.09+max(0,-x-48)*.51,z*k+dz) for x,z in outline])
    cheek_mesh=Part("Full cheek"+side,cheek).rings(rows,"Vanilla").finish()
    bpy.context.view_layer.update()
    p=Part("Whiskers"+side,cheek)
    for start,end,z0,z1 in [(-6,66,37,50),(-6,64,14,4)]:
        rows=[]
        for i in range(10):
            t=i/9
            x=s*(start+(end-start)*t)
            z=z0+(z1-z0)*t
            row=[]
            for h,d in [(-5,-1.2),(5,-1.2),(5,4),(-5,4)]:
                ok,pt,no,idx=cheek_mesh.ray_cast(unit((x,-145,z+h)),(0,1,0))
                assert ok and no.y<0
                row.append((x,pt.y/K-d,z+h))
            rows.append(row)
        p.rings(rows,"Ink")
    p.finish(.8)
    eyes=pivot("Eye"+side,head,(s*79,-145,52))
    p=Part("Ivory eye"+side,eyes)
    p.rings([front(octagon(45,43,25),d,k=k) for d,k in [(18,.87),(-11,1),(-17,.95)]],"Ivory").finish()
    pupil=pivot("Pupil"+side,eyes,(-s*1,-17,0))
    p=Part("Pupil inlay"+side,pupil)
    panel(p,octagon(22,22,13),1,-3,"Ink")
    p.rings([front(octagon(6,6,3),d,-13,13) for d in (-2,-4)],"Ivory").finish()
    brow=pivot("Brow"+side,head,(s*77,-158,95))
    p=Part("Bold brow"+side,brow)
    panel(p,octagon(37,9,2),7,-9,"Ink")
    p.finish(1.4)

    for kind in ("Fore","Hind"):
        leg=pivot(kind+"Leg"+side,root)
        Part(kind+" haunch"+side,pivot(kind+"Length"+side,leg)).rings([layer(z,0,0,w,d,10) for z,w,d in
            [(-4,28,28),(18,48,44),(73,62,61),(110,52,47),(126,33,31)]],"Mulberry").finish()
        paw=pivot(kind+"Paw"+side,root)
        p=Part(kind+" toes"+side,paw)
        p.rings([layer(z,0,7,w,d,10) for z,w,d in [(1,58,37),(25,65,55),(53,51,44),(60,34,31)]],"Salmon")
        for i in [-1,0,1]:
            x=i*39
            y=-34+9*abs(i)
            for_row=[[(x+u,y+v+t,z) for u,v in octagon(w,d,8)] for z,w,d,t in
                     [(0,18,36,0),(21,20,35,1),(39,19,30,5),(54,16,17,19),(57,11,11,26)]]
            p.rings(for_row,"Salmon")
        p.finish(1.4)

basket=pivot("Basket",head,(0,-9,132))
def rim(z,w,d,r,inset=0):
    return [(u,v,z) for u,v in octagon(w-inset,d-inset,r)]
p=Part("Inverted crate",basket)
p.rings([rim(0,177,165,25),rim(29,175,161,24),rim(29,164,150,20),rim(0,165,153,20)],"Basket",True)
p.rings([rim(126,135,123,17),rim(149,131,119,15),rim(155,125,113,13)],"Basket")
# Four true openings in the front and rear. Taper the posts toward the bottom
# of the inverted basket, including the bevel on the short edges of the openings.
for axis in range(2):
    for s in [-1,1]:
        count=4-axis
        for index in range(count+1):
            rr=[]
            for z,gap in [(9,0),(43,0),(46,12),(49,16),(109,14),(113,12),(116,0),(132,0)]:
                t=(z-29)/97
                half=(144-23*t if not axis else 132-23*t)
                d=(154-31*t if not axis else 166-31*t)
                u=(index/count*2-1)*half
                a=max(-half,u-half/count+gap)
                b=min(half,u+half/count-gap)
                rr.append([((q,s*v,z) if not axis else (s*v,q,z)) for q,v in
                    [(a,d),(b,d),(b,d-11),(a,d-11)]])
            # Adjacent posts share their edges below and above the open slits.
            p.rings(rr,"Basket")
        a=-1 if not axis else 1
        p.rings([[(s*(x-31*t),a*(y-31*t),z) for x,y in [(144+8*t,154),(166,132+8*t),(155,121+8*t),(133+8*t,143)]]
                 for z,t in [(12,-.17),(130,1.04)]],"Basket")
p.finish(1.4)
handle=pivot("Handle",basket,(0,-139,50))
p=Part("Swing handle",handle)
for s in [-1,1]:
    for x,y,z,r,c in [(155,0,0,18,"Handle"),(171,0,0,9,"Hinge")]:
        p.rings([[(s*(x+k),y+u,z+v) for u,v in oval(r,r,10)] for k in (-12,7)],c)
    p.rings([[(s*(x+u),y,z+v) for u,v in octagon(8,12,4)] for x,y,z in
        [(159,-5,0),(181,30,-18),(185,95,-50),(154,148,-62),(151,264,-35),(142,302,-35)]],"Handle")
p.rings([[(x,300+u,-35+v) for u,v in octagon(8,11,3)] for x in (-155,155)],"Handle")
p.finish(1.5)

tail=pivot("Tail",root,(125,141,122))
def tube(control):
    points=[Vector(a) for a in control]
    rings=[]
    for j in range(25):
        t=j/24
        f=t*(len(points)-1)
        i=min(len(points)-2,int(f))
        u=f-i
        a,b,c,d=points[max(0,i-1)],points[i],points[i+1],points[min(len(points)-1,i+2)]
        q=2*a-5*b+4*c-d
        r=-a+3*b-3*c+d
        loc=b+((c-a)*u+q*u*u+r*u**3)*.5
        tangent=((c-a)+q*2*u+3*r*u*u).normalized()
        across=tangent.cross(Vector((0,0,1))).normalized()
        up=across.cross(tangent)
        radius=49-43*t**1.52
        rings.append([loc+across*x+up*z for x,z in oval(radius,radius,10)])
    return rings
curves=[
 [(0,0,0),(152,46,-9),(245,17,-35),(279,-115,-65),(267,-277,-80),(218,-439,-91),(176,-645,-112)],
 [(0,0,0),(118,185,23),(221,183,37),(272,107,-16),(284,-79,-78),(241,-294,-89),(188,-654,-112)],
 [(0,0,0),(-18,190,18),(-40,347,2),(-89,485,-14),(-128,595,-11),(-129,725,14),(-103,833,25)]]
skin=Part("Tapered tail",tail).rings(tube(curves[0]),"Salmon").finish()
skin.shape_key_add(name="Basis")
for name,curve in zip(["Tense","Stream"],curves[1:]):
    key=skin.shape_key_add(name=name,from_mix=False)
    key.value=0
    for v,pt in zip(key.data,[q for row in tube(curve) for q in row]):
        v.co=unit(pt)

scene.render.fps=30
def pose(clip,t):
    motion.sample(rig,clip,t)
    bpy.context.view_layer.update()

pose("Idle",0)
def studio(contact=False):
    scene.world=bpy.data.worlds.new("Softbox")
    scene.world.color=(.44,.45,.50)
    scene.render.engine="CYCLES"
    scene.cycles.samples=3 if draft else 9
    scene.cycles.use_denoising=True
    scene.render.film_transparent=True
    scene.view_settings.view_transform="Khronos PBR Neutral"
    for loc,power,size,c in [((-3,-4,4),425,4,(1,.90,.85)),((3,-3,2),180,3,(.98,.94,1)),((-1,3,4),600,3,(1,.81,.82))]:
        bpy.ops.object.light_add(type='AREA',location=loc)
        lamp=bpy.context.object
        lamp.rotation_euler=(Vector((0,0,.8))-lamp.location).to_track_quat('-Z','Y').to_euler()
        lamp.data.energy=power
        lamp.data.shape="DISK"
        lamp.data.size=size
        lamp.data.color=c
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.type='ORTHO'
    if contact: return
    def render(name,clip,t,angle,elev,extent,center):
        pose(clip,t)
        angle,elev=radians(angle),radians(elev)
        skin.data.shape_keys.key_blocks["Tense"].value=float(clip=="Telegraph")
        skin.data.shape_keys.key_blocks["Stream"].value=float(clip=="Charge")
        v=Vector((sin(angle)*cos(elev),-cos(angle)*cos(elev),sin(elev)))
        cam.location=unit(center)+v*6
        cam.rotation_euler=(-v).to_track_quat('-Z','Y').to_euler()
        cam.data.ortho_scale=extent*K
        scene.render.resolution_x=scene.render.resolution_y=560 if draft else 1000
        scene.render.filepath=str(dest/(name+".png"))
        bpy.ops.render.render(write_still=True)
    render("idle_ref","Idle",0,12,6,918,(45,-20,370))
    render("telegraph_ref","Telegraph",1,25,6,1084,(34,-30,264))
    render("idle_side","Idle",0,90,3,1120,(0,-93,370))
    render("walk","Walk",.19,65,6,1230,(0,-52,320))
    if not draft:
        for name,a in [("front",0),("quarter",45),("rear",180)]:
            render("idle_"+name,"Idle",0,a,5,970,(0,0,371))
        render("face","Idle",0,10,5,580,(0,-121,496))
        render("basket","Idle",0,30,14,552,(0,-36,640))
        for name,a in [("front",0),("quarter",45),("side",90)]:
            render("telegraph_"+name,"Telegraph",1,a,6,1140,(0,-60,260))
        render("charge","Charge",.20,56,7,1780,(0,183,262))

def validate_clearance():
    from mathutils.bvhtree import BVHTree
    def world(name):
        ob=bpy.data.objects[name]
        return BVHTree.FromPolygons([ob.matrix_world @ v.co for v in ob.data.vertices],
                                   [list(p.vertices) for p in ob.data.polygons])
    issues={}
    for clip in motion.FRAMES:
        for i in range(11):
            pose(clip,i/10)
            for piece in ("Inverted crate","Swing handle","WhiskersL","WhiskersR"):
                a=world(piece)
                other=["ShellL","ShellR","Ear baseL","Ear baseR","Pear and bib","Throat bridge","Bold browL","Bold browR"] if not piece.startswith("Whiskers") else ["Sculpted smile","Full cheek"+("L" if piece.endswith("R") else "R")]
                for part in other:
                    if a.overlap(world(part)):
                        issues.setdefault((piece,part),set()).add(clip)
    print("CLEARANCE",issues)
    if issues and "draft" not in sys.argv and "audit" not in sys.argv: raise AssertionError(issues)
    pose("Idle",0)

validate_clearance()
if "audit" in sys.argv: sys.exit(0)
if "contact" in sys.argv:
    # Reconstruct the actual imported controls from prompt14_13_contact in
    # the studio, including the physical wall plane. Not a second game capture.
    import json
    from mathutils import Matrix
    convert=Matrix.Rotation(pi/2,4,"X")
    def wall_pose(frame,vals):
        distance,alert,stream,refs=vals
        for node,m in refs.items():
            local=Matrix([m[0:4],m[4:8],m[8:12],[0,0,0,1]])
            rig[node].matrix_basis=convert@local@convert.inverted()
        skin.data.shape_keys.key_blocks["Tense"].value=alert
        skin.data.shape_keys.key_blocks["Stream"].value=stream
        plane.location.y=-distance-.035
        bpy.context.view_layer.update()
        cam=scene.camera
        v=Vector((1,.35,.19)).normalized()
        cam.location=Vector((0,.22,.84))+v*7
        cam.rotation_euler=(-v).to_track_quat('-Z','Y').to_euler()
        cam.data.ortho_scale=3.05
        scene.render.resolution_x=704
        scene.render.resolution_y=510
        scene.cycles.samples=4
        scene.render.filepath=str(dest/("contact_"+frame+".png"))
        bpy.ops.render.render(write_still=True)
    studio(contact=True)
    bpy.ops.mesh.primitive_cube_add(size=1)
    plane=bpy.context.object
    plane.dimensions=(3,.07,5)
    plane.data.materials.append(colors["Handle"])
    bpy.ops.mesh.primitive_plane_add(size=15)
    bpy.context.object.data.materials.append(colors["Mulberry"])
    for label in ["before","after"]:
        for frame,vals in json.loads((OUT/"qa"/("contact_"+label+".json")).read_text()).items():
            if frame in ["76","82","88","96"]:
                wall_pose(label+frame,vals)
    sys.exit(0)

if "export_only" not in sys.argv:
    studio()
    for obj in list(scene.objects):
        if obj.type in ("CAMERA","LIGHT"):
            bpy.data.objects.remove(obj,do_unlink=True)
    for key in skin.data.shape_keys.key_blocks: key.value=0
    pose("Idle",0)
if not draft and "render_only" not in sys.argv:
    motion.bake(rig)
    pose("Idle",0)
    bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"king_rat.blend"))
    bpy.ops.export_scene.gltf(filepath=str(HERE/"king_rat.glb"),export_format="GLB",
        export_animations=True,export_animation_mode="NLA_TRACKS",export_morph=True,
        export_optimize_animation_keep_anim_object=True,export_yup=True,export_materials="EXPORT",
        export_cameras=False,export_lights=False)
    if "export_only" in sys.argv: sys.exit(0)
