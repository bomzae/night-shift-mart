"""Build a detachable staff kit on the approved rigid customer rig (Blender 5.3)."""
from pathlib import Path
import sys
from math import radians
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
BASE = HERE.parent / "normal_customer"
OUT = HERE.parents[2] / "artifacts/prompt14_12"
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
           "Brass":"FFCC61","Pencil":"39CAC2","Mark":"FFFFFF"}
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
        patch(p,s*.161,.919,.03,.014,-.174,-.157,"Accent")
        patch(p,s*.16,.878,.012,.011,-.184,-.167,"Brass",.006)
    # Waist sash and belt ends, visible in profile and from the rear.
    def loop(w,d,z):
        return [(x,y,z) for x,y in corners(0,0,w,d,.032)]
    p.loft([loop(.278,.156,.622),loop(.281,.161,.629),loop(.281,.161,.677),
            loop(.278,.156,.686)],"Apron")
    p.loft([loop(.282,.163,.631),loop(.282,.163,.642)],"Accent")
    for s in [-1,1]:
        relief(p,[(0,.671),(s*.105,.696),(s*.116,.64),(s*.027,.644),
                  (s*.077,.533),(s*.028,.522)],[(.159,1,1,0,0),(.183,1,1,0,0)],"Pocket")
    patch(p,0,.658,.034,.032,.194,.169,"Accent")
    relief(p,[(-.202,.895),(.202,.895),(.222,.689),(.259,.652),(.269,.515),(.243,.464),
              (.117,.452),(-.228,.464),(-.269,.497),(-.263,.651),(-.223,.681)],
           [(-.151,1,1,0,0),(-.17,1,1,0,0),(-.175,.986,.986,0,0)],"Apron")
    patch(p,-.077,.777,.102,.101,-.177,-.17,"Mark")
    patch(p,.109,.789,.089,.048,-.184,-.17,"Mark",.009)
    patch(p,.109,.839,.025,.011,-.189,-.171,"Brass")
    for x,c in [(.113,"Pencil"),(.159,"Brass")]:
        patch(p,x,.641,.016,.069 if c=="Pencil" else .055,-.189,-.174,c)
        patch(p,x,.675,.017,.006,-.192,-.186,"Binding")
    # Cargo pocket with rim, box pleat, two rivets and diagonal seam.
    relief(p,[(-.202,.622),(.202,.622),(.197,.516),(.162,.489),(-.165,.489),(-.196,.516)],
           [(-.175,1,1,0,0),(-.201,1,1,0,0),(-.204,.975,.94,0,0)],"Pocket")
    patch(p,0,.622,.205,.014,-.208,-.179,"Accent")
    patch(p,.063,.548,.005,.058,-.206,-.197,"Binding")
    for s in [-1,1]:
        patch(p,s*.17,.577,.009,.009,-.209,-.2,"Brass",.005)
    relief(p,[(-.11,.594),(-.045,.594),(-.077,.548),(-.14,.548)],
           [(-.199,1,1,0,0),(-.206,1,1,0,0)],"Shell")
    obj=p.save()
    mesh=obj.data
    uv=mesh.uv_layers.new(name="Patches")
    for face in mesh.polygons:
        if mesh.materials[face.material_index]!=ink: continue
        badge = (TURN.inverted() @ (face.center+BODY)).x > .026
        for n in face.loop_indices:
            x,y,z=TURN.inverted() @ (mesh.vertices[mesh.loops[n].vertex_index].co+BODY)
            if badge: uv.data[n].uv=(.75+.248*(x-.109)/.089,.5+.49*(z-.789)/.048)
            else: uv.data[n].uv=(.25+.242*(x+.077)/.102,.5+.488*(z-.777)/.101)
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
        tube(0,.69,.139,.105,"Apron")
        tube(.66,.715,.109,.11,"Accent")
        tube(.715,.822,.112,.104,"Shell")
        tube(.812,1,.079,.072,"StaffSkin")
        tube(.831,.873,.087,.085,"Binding")
        tube(.872,.9,.085,.083,"Accent")
    else:
        section([(-.05,0,0,.072,.063,.026),(.063,0,0,.098,.085,.035),
                 (.135,0,0,.088,.079,.034),(.162,0,0,.064,.052,.019)],"StaffSkin")
        # Inside thumb and three curled fingers on a single faceted palm.
        section([(.007,-.064,.027,.033,.041,.016),(.079,-.079,.041,.043,.045,.016),
                 (.111,-.068,.045,.03,.027,.009)],"StaffSkin")
        for x in [-.049,.004,.057]:
            section([(.081,x,-.048,.027,.037,.009),(.153,x,-.046,.026,.036,.011),
                     (.177,x,-.028,.021,.025,.009)],"StaffSkin")
    o=part.save()
    o["socket"]="Camera"
    return o

uniform,face,sleeve,hand=apron(),smile(),limb("Sleeve"),limb("Grip")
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

looks=[
 ("F2AD80","592E3B","FF8426",1,1,[]),
 ("E7A275","512F40","F65356",.84,.93,["HairTied","Glasses"]),
 ("995E46","3C2630","FFBE34",1.12,1.08,["HairCurly","FaceFreckles"]),
 ("CA875C","392A32","29C4BF",1,1,["HairShort","FaceBrows"])
]
def actor(index):
    parts=load(BASE/"normal_customer.blend")
    find={o.name.split(".")[0]:o for o in parts}.__getitem__
    root=find("NormalCustomer_DirectionB")
    if index is None: return root
    skin,hair,accent,w,d,style=looks[index]
    colors={"NSM | Shirt":"FFEACB","NSM | Shirt_Light":"243D62","NSM | Pants":"213047",
            "NSM | Pants_Light":"435776","NSM | Shoe":"172339","NSM | Sole":"DF9651",
            "NSM | Skin":skin,"HairBase":hair,"Accent":accent}
    for obj in list(root.children_recursive):
        if obj.type!="MESH": continue
        n=obj.name.split(".")[0]
        if n.startswith(("Mouth |","Accessory |")) or (index and n.startswith("Hair |")):
            bpy.data.objects.remove(obj,do_unlink=True)
            continue
        if n.startswith(("Torso |","Collar |")):
            obj.scale*=Vector((w,d,1))
            obj.location*=Vector((w,d,1))
        if n.endswith(("Trouser","trouser hem")):
            obj.scale*=Vector((1+.65*(w-1),1+.65*(d-1),1))
        for slot in obj.material_slots:
            if slot.material.name.startswith("NSM | Printed"):
                slot.material=kit.M["Shell"]
            if n.endswith("Turned sleeve") or n.endswith("Vamp inlay"):
                slot.material=kit.M["Accent"]
    pieces=[]
    for src,node in [(uniform,"BodyMotion"),(face,"HeadMotion")]:
        obj=src.copy()
        scene.collection.objects.link(obj)
        obj.parent=find(node)
        if src==uniform: obj.scale=(w,d,1)
        pieces.append(obj)
    if style:
        for obj in load(BASE/"customer_parts.blend",style):
            obj.parent=find("HeadMotion")
            obj.location=(0,0,0)
            pieces.append(obj)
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

for obj in (uniform,face,sleeve,hand):
    obj.hide_render=True
for piece in (uniform,face):
    piece.hide_set(True)
sleeve.location=(3,0,0)
hand.location=(3,0,1)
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
