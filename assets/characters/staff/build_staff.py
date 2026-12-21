"""Build a detachable staff kit on the approved rigid customer rig (Blender 5.3)."""
from pathlib import Path
import sys, json
from math import radians
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
BASE = HERE.parent / "normal_customer"
OUT = HERE.parents[2] / "artifacts/prompt14_12_1"
sys.path.insert(0, str(BASE))
sys.dont_write_bytecode = True
import create_customer_parts as kit
from create_customer_parts import Part, face_plate, relief, mat, paint, BODY, TURN
from create_normal_customer import setup_studio, aim

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"
palette = {"Apron":"193356","Binding":"0D213A","Pocket":"305179","Accent":"FF8426",
           "Shell":"FFEABA","StaffSkin":"F2AD80","Ink":"352437","Rose":"E76852",
           "Brass":"FFCC61","Cocoa":"914644","HairBase":"572B39","Mark":"FFFFFF"}
kit.M = {k: mat(k,paint(v)) for k,v in palette.items()}
ink = kit.M["Mark"]
nodes = ink.node_tree.nodes
tex = nodes.new("ShaderNodeTexImage")
tex.image = bpy.data.images.load(str(HERE/"insignia.png"))
tex.image.pack()
ink.node_tree.links.new(tex.outputs["Color"],nodes["Principled BSDF"].inputs["Base Color"])

def corners(x,z,w,h,b):
    return [(x+u,z+v) for u,v in [
        (-w+b,-h),(w-b,-h),(w,-h+b),(w,h-b),(w-b,h),(-w+b,h),(-w,h-b),(-w,-h+b)]]

def patch(part,x,z,w,h,front,back,color,b=.004):
    relief(part,corners(x,z,w,h,b),[(back,1,1,0,0),(front+(.002 if front<back else -.002),1,1,0,0),
                                    (front,.975,.95,0,0)],color)

def apron():
    p = Part("Uniform",BODY)
    # Wrap the shoulders and yoke with two continuous folded suspenders.
    for s in (-1,1):
        path=[(.158,-.161,.83),(.167,-.159,.95),(.165,-.137,1.016),
              (.14,-.07,1.06),(.14,.065,1.061),(.16,.134,1.017),
              (.157,.159,.953),(.087,.164,.717),(.08,.162,.628)]
        p.loft([[(s*x+dx,y+dy,h+dz) for dx,dy,dz in
                 [(-.029,-.006,.006),(.029,-.006,.006),(.029,.006,-.006),(-.029,.006,-.006)]]
                for x,y,h in path],"Apron")
    # Waist sash and belt ends, visible in profile and from the rear.
    def loop(w,d,z):
        return [(x,y,z) for x,y in corners(0,0,w,d,.032)]
    p.loft([loop(.278,.156,.622),loop(.281,.161,.629),loop(.281,.161,.677),
            loop(.278,.156,.686)],"Apron")
    relief(p,[(-.202,.895),(.202,.895),(.222,.689),(.259,.652),(.269,.515),(.243,.464),
              (.117,.452),(-.228,.464),(-.269,.497),(-.263,.651),(-.223,.681)],
           [(-.151,1,1,0,0),(-.17,1,1,0,0),(-.175,.986,.986,0,0)],"Apron")
    patch(p,0,.696,.156,.156,-.179,-.17,"Mark")
    obj=p.save()
    mesh=obj.data
    uv=mesh.uv_layers.new(name="Patches")
    for face in mesh.polygons:
        if mesh.materials[face.material_index]!=ink: continue
        for n in face.loop_indices:
            x,y,z=TURN.inverted() @ (mesh.vertices[mesh.loops[n].vertex_index].co+BODY)
            uv.data[n].uv=(.5+.49*x/.156,.5+.49*(z-.696)/.156)
    return obj

def smile():
    part=Part("Welcome")
    face_plate(part,[(682,383),(716,387),(749,381),(742,399),(728,409),(709,410),(691,403)],-.178,-.17,"Ink")
    face_plate(part,[(688,386),(714,389),(743,385),(738,393),(695,394)],-.179,-.176,"Shell")
    face_plate(part,[(704,405),(710,401),(723,401),(729,405),(721,407),(710,407)],-.18,-.177,"Rose")
    return part.save()

def limb(name):
    # The +Z longitudinal axis becomes +Y in Godot. Sleeve and grip each
    # have their own socket so only the textile changes length.
    part=Part(name, Vector((0,0,0)))
    def section(rows, color):
        part.loft([[(x,y,z) for x,y in corners(cx,cy,w,d,b)] for z,cx,cy,w,d,b in rows],color)
    def tube(z,end,w,w2,c):
        section([(z,0,0,w,w*.9,w*.38),(end,0,0,w2,w2*.9,w2*.38)],c)
    if name=="Sleeve":
        tube(0,.73,.135,.095,"Accent")
        tube(.718,.84,.107,.105,"Shell")
        tube(.827,1,.088,.077,"Binding")
    else:
        section([(-.05,0,0,.072,.063,.026),(.063,0,0,.098,.085,.035),
                 (.135,0,0,.088,.079,.034),(.162,0,0,.064,.052,.019)],"Accent")
        # Inside thumb and three curled fingers on a single faceted palm.
        section([(.007,-.064,.027,.033,.041,.016),(.079,-.079,.041,.043,.045,.016),
                 (.111,-.068,.045,.03,.027,.009)],"Accent")
        for x in [-.049,.004,.057]:
            section([(.081,x,-.048,.027,.037,.009),(.153,x,-.046,.026,.036,.011),
                     (.177,x,-.028,.021,.025,.009)],"Accent")
    o=part.save()
    o["socket"]="Camera"
    return o

def hair(idx, name, fitted):
    # A low crown and the same fringe/nape below the hat seat.
    p = Part(name + ("Fit" if fitted else ""))
    fringe = [[1.376,1.44,1.389,1.422,1.404],[1.378,1.4,1.426,1.4,1.378],
              [1.39,1.432,1.386,1.432,1.39],[1.37,1.395,1.397,1.399,1.37],
              [1.38,1.416,1.44,1.411,1.388],[1.4,1.39,1.432,1.405,1.374]][idx]
    hem = [1.34,1.31,1.274,1.245,1.222,1.24,1.284,1.32,1.34]
    if idx == 3: hem[2:7] = [1.175,1.112,1.136,1.117,1.161]
    kit.scalp(p, fringe+hem, 1.497 if fitted else 1.548, .293,.194,0 if fitted else .018,folds=idx==3)
    def tuft(x,y,z,w,d,h,lean):
        p.loft([[(a+lean*t,b,z+h*t) for a,b in corners(x,y,w*k,d*k,min(w,d)*k*.62)]
                for t,k in [(-1,.53),(-.46,.94),(.4,1),(1,.59)]],"HairBase")
    if idx == 1:
        for s in (-1,1): tuft(.298*s,.117,1.371 if fitted else 1.504,.102,.108,.104,.025*s)
    if idx == 5: tuft(.152,.211,1.242,.106,.098,.178,-.036)
    if idx==2:
        for s in [-1,1]: tuft(s*.269,-.093,1.365,.058,.068,.062,s*.01)
    if not fitted:
        if idx==4:
            for i in [-1,0,1]: tuft(i*.146,-.031,1.52,.09,.118,.115-.03*abs(i),.045)
        if idx==2:
            for i in range(4): tuft(.142*(i-1.5),-.118,1.488,.096,.102,.10+(.02 if i%2 else 0),.025)
        if idx in (0,5):
            sign = 1 if idx==0 else -1
            relief(p,[(sign*x,z) for x,z in [(-.304,1.398),(-.26,1.493),(-.036,1.602),(.184,1.57),(.306,1.445),(.282,1.389),(.062,1.448),(-.153,1.405)]],
                [(-.203,.94,.83,0,0),(-.142,1,1,0,0),(.09,.94,.9,.01,0)],"HairBase")
    return p.save()

def hat(label):
    p=Part(label)
    def layers(rows,color):
        p.loft([[(x,y,z+x*slope) for x,y in corners(dx,dy,w,d,b)] for z,w,d,b,dx,dy,slope in rows],color)
    if label=="Cap":
        layers([(1.445,.316,.217,.081,0,0,0),(1.548,.311,.222,.09,0,0,0),(1.627,.234,.175,.083,0,.015,-.04),(1.643,.136,.11,.06,0,.014,-.04)],"Accent")
        p.loft([[(x,y,h+(y+.2)*.25) for x,y in corners(0,-.229,.302,.14,.074)] for h in (1.458,1.498)],"Apron")
    elif label=="Beanie":
        layers([(1.458,.298,.204,.09,0,0,0),(1.591,.31,.226,.112,0,0,0),(1.69,.177,.141,.084,-.07,0,-.09),(1.715,.082,.07,.033,-.09,.01,0)],"Accent")
        layers([(1.438,.322,.23,.09,0,0,0),(1.531,.328,.232,.093,0,0,0)],"Apron")
    elif label=="Kerchief":
        layers([(1.441,.311,.214,.071,0,0,.028),(1.524,.318,.217,.088,0,0,.051),(1.613,.244,.195,.09,0,.018,.04),(1.63,.152,.116,.057,0,.022,.035)],"Accent")
        for x,z in [(.14,1.212),(-.076,1.283)]:
            layers([(z,.051,.027,.011,x,.295,-.34),(1.45,.049,.038,.014,.025,.194,0)],"Accent")
    else:
        layers([(1.445,.308,.218,.072,0,0,0),(1.55,.317,.223,.071,0,0,0)],"Accent")
        layers([(1.512,.309,.212,.062,0,0,0),(1.655,.325,.175,.047,0,0,-.035),(1.638,.267,.039,.021,0,0,-.035)],"Shell")
        relief(p,[(-.232,1.53),(.229,1.54),(.237,1.697)],[(-.202,1,1,0,0),(-.113,1,1,0,0)],"Shell")
    return p.save()

def expression(name):
    if name=="Welcome": return smile()
    p=Part(name)
    if name=="Grin":
        face_plate(p,[(680,384),(729,389),(747,380),(740,397),(722,405),(698,401)],-.18,-.17,"Ink")
        face_plate(p,[(687,388),(729,392),(741,387),(732,397),(702,398)],-.181,-.177,"Shell")
        for s in [-1,1]: face_plate(p,kit.octagon(716+88*s,381,26,13),-.176,-.169,"Rose")
    if name=="Sunny":
        face_plate(p,kit.octagon(716,397,61,39),-.179,-.17,"Ink")
        face_plate(p,kit.octagon(716,406,42,17),-.18,-.176,"Rose")
        for s in [-1,1]:
            for x,y in [(60,376),(74,370),(82,381)]: face_plate(p,kit.octagon(716+s*x,y,7,7),-.177,-.17,"Cocoa")
    if name=="Chirp":
        face_plate(p,[(688,384),(712,396),(726,396),(744,383),(740,396),(726,405),(709,406),(694,398)],-.178,-.17,"Ink")
        for s in [-1,1]: face_plate(p,[(716+s*x,y) for x,y in [(46,277),(73,270),(92,276),(92,282),(72,278),(46,285)]],-.18,-.17,"HairBase")
    return p.save()

def detail(name):
    from math import sin,cos,tau
    p=Part(name)
    if name=="Patch":
        face_plate(p,[(782,387),(821,367),(831,382),(791,402)],-.18,-.17,"Shell")
        face_plate(p,[(798,381),(810,375),(817,387),(805,393)],-.182,-.178,"Brass")
    else:
        for cx in (650,782):
            def rim(k,d):
                if name=="Round":
                    points=[(cx+54*k*cos(i*tau/16),330+52*k*sin(i*tau/16)) for i in range(16)]
                else: points=corners(cx,330,56*k,48*k,10*k)
                return [kit.vert(x,y,d) for x,y in points]
            rings=[rim(k,d) for k,d in [(1,-.196),(1,-.208),(.846,-.208),(.846,-.196)]]
            n=len(rings[0])
            p.shell(sum(rings,[]),[(k*n+j,k*n+(j+1)%n,((k+1)%4)*n+(j+1)%n,((k+1)%4)*n+j)
                for k in range(4) for j in range(n)],"Binding")
        face_plate(p,corners(716,326,19,4,2),-.206,-.197,"Binding")
        for s in [-1,1]:
            p.loft([[kit.vert(716+s*(x+u),330+v,y) for u,v in [(-3,-4),(3,-4),(3,4),(-3,4)]]
                 for x,y in [(118,-.202),(143,-.166),(148,-.091),(147,.003)]],"Binding")
    return p.save()

def boots_and_mitts(label,sign):
    p=Part("Mitt"+label,Vector((0,0,0)))
    def stack(part,rows,c):
        part.loft([[(a,b,z) for a,b in corners(x,y,w,d,r)] for z,x,y,w,d,r in rows],c)
    stack(p,[(-.193,sign*.035,-.02,.076,.08,.032),(-.153,sign*.028,-.018,.108,.103,.038),
             (-.043,sign*.009,0,.101,.091,.028),(.023,0,0,.087,.082,.026)],"Accent")
    p.loft([[(x,y,z+.29*x*sign) for x,y in corners(sign*.004,-.008,.116,.123,.038)]
            for z in (-.05,.051)],"Binding")
    stack(p,[(-.144,-sign*.056,-.087,.041,.04,.021),(-.113,-sign*.06,-.093,.049,.044,.019),
             (-.06,-sign*.039,-.072,.043,.034,.015)],"Accent")
    p.save()["socket"]="Wrist"+label
    b=Part("Toe"+label,Vector((0,0,0)))
    stack(b,[(-.035,sign*.044,-.119,.157,.111,.046),(.025,sign*.044,-.117,.148,.099,.042),
             (.054,sign*.041,-.097,.127,.081,.035)],"Binding")
    b.save()["socket"]="Ankle"+label

wardrobe=json.loads((HERE/"wardrobe.json").read_text())
apron()
for i,n in enumerate(wardrobe["hair"]):
    for fitted in (True,False): hair(i,n,fitted)
for n in wardrobe["hat"][1:]: hat(n)
for n in wardrobe["face"]: expression(n)
for n in wardrobe["detail"][1:]: detail(n)
for side,sign in [("L",-1),("R",1)]: boots_and_mitts(side,sign)
limb("Grip")
limb("Sleeve")
library={o.name:o for o in scene.objects}
bpy.ops.export_scene.gltf(filepath=str(HERE/"staff.glb"),export_format="GLB",
                           export_animations=False,export_extras=True)
# Assemble the four editable variants on the actual linked pivots. Runtime
# uses one GLB for these four add-ons and the existing customer's clips.
def load(path,names=None):
    with bpy.data.libraries.load(str(path)) as (src,dst):
        dst.objects=names or [n for n in src.objects if not n.startswith(("STUDIO","Studio |","REFERENCE"))]
    for obj in dst.objects:
        scene.collection.objects.link(obj)
    return dst.objects

def actor(index):
    parts=load(BASE/"normal_customer.blend")
    find={o.name.split(".")[0]:o for o in parts}.__getitem__
    root=find("NormalCustomer_DirectionB")
    if index is None: return root
    cut,tone,skin,mood,hat,accessory,color = wardrobe["presets"][index]
    accent=wardrobe["accent"][color]
    w,d=[(1,1),(.84,.93),(1.12,1.08),(1,1)][index]
    colors={"NSM | Shirt":accent,"NSM | Shirt_Light":accent,"NSM | Pants":"213047",
            "NSM | Pants_Light":"435776","NSM | Shoe":"263950","NSM | Sole":"E9AE66",
            "NSM | Skin":wardrobe["skin"][skin],"HairBase":wardrobe["hair_color"][tone],"Accent":accent}
    for obj in list(root.children_recursive):
        if obj.type!="MESH": continue
        n=obj.name.split(".")[0]
        if n.startswith(("Mouth |","Accessory |","Hair |")) or n.endswith((" Hand","Vamp inlay")):
            bpy.data.objects.remove(obj,do_unlink=True)
            continue
        if n.startswith(("Torso |","Collar |")):
            obj.scale*=Vector((w,d,1))
            obj.location*=Vector((w,d,1))
        if n.endswith(("Trouser","trouser hem")):
            obj.scale*=Vector((1+.65*(w-1),1+.65*(d-1),1))
        for slot in obj.material_slots:
            if slot.material.name.startswith("NSM | Printed"):
                slot.material=kit.M["Accent"]
            if n.endswith("Turned sleeve"): slot.material=kit.M["Shell"]
    outfit=["Uniform",wardrobe["hair"][cut]+("Fit" if hat else ""),wardrobe["face"][mood],
            wardrobe["hat"][hat],wardrobe["detail"][accessory],"MittL","MittR","ToeL","ToeR"]
    for label in outfit:
        if label=="None": continue
        obj=library[label].copy()
        scene.collection.objects.link(obj)
        obj.parent=find(obj["socket"])
        if label=="Uniform": obj.scale=(w,d,1)
    variants={}
    for obj in root.children_recursive:
        if obj.type!='MESH': continue
        for slot in obj.material_slots:
            label=slot.material.name.split(".")[0]
            if label not in colors: continue
            if label not in variants: variants[label]=mat(label+" staff "+str(index),paint(colors[label]))
            slot.link='OBJECT'
            slot.material=variants[label]
    root.name="Staff_"+str(index+1)
    return root

for obj in library.values():
    obj.hide_render=True
for piece in library.values():
    piece.hide_set(True)
roots=[actor(i) for i in range(4)]
for root in roots:
    for obj in root.children_recursive: obj.hide_render=False
for i,root in enumerate(roots): root.location.x=(i-1.5)*1.12
setup_studio()
cam=bpy.data.objects.new("Studio Camera",bpy.data.cameras.new("Lineup"))
scene.collection.objects.link(cam)
scene.camera=cam
cam.location=(0,-10,1.32)
aim(cam,(0,0,.86))
cam.data.type="ORTHO"
cam.data.ortho_scale=4.7
scene.render.resolution_x=2000
scene.render.resolution_y=870
scene.cycles.samples=8
scene.render.threads_mode="FIXED"
scene.render.threads=6
scene.frame_set(0)
bpy.context.view_layer.update()
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"staff.blend"),compress=True)
OUT.mkdir(parents=True,exist_ok=True)
for angle,name in [(0,"front"),(-45,"quarter"),(-90,"side"),(180,"rear")]:
    for root in roots: root.rotation_euler.z=radians(angle)
    scene.render.filepath=str(OUT/(name+".png"))
    bpy.ops.render.render(write_still=True)
for root in roots[1:]:
    for piece in root.children_recursive: piece.hide_render=True
roots[0].rotation_euler.z=0
roots[0].location.x=.57
customer=actor(None)
customer.location.x=-.57
cam.data.ortho_scale=2.43
scene.render.resolution_x=1350
scene.render.resolution_y=1080
scene.render.filepath=str(OUT/"comparison.png")
bpy.ops.render.render(write_still=True)
