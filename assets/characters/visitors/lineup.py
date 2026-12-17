"""Render the six fits from the same shared Blender meshes as Main."""
import bpy, sys
from pathlib import Path
from math import radians
from mathutils import Vector

HERE = Path(__file__).resolve().parent
BASE = HERE.parent / "normal_customer"
sys.dont_write_bytecode = True
sys.path.insert(0,str(BASE))
from create_normal_customer import paint, setup_studio, aim

bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene=bpy.context.scene
setup_studio()
camera=bpy.data.objects.new("Visitors",bpy.data.cameras.new("Visitors"))
scene.collection.objects.link(camera)
scene.camera=camera
camera.data.type="ORTHO"
camera.data.ortho_scale=6.65
camera.location=(0,-10,1.39)
aim(camera,(0,0,.84))
scene.render.resolution_x=2460
scene.render.resolution_y=840
scene.cycles.samples=7
atlas=bpy.data.images.load(str(HERE/"resort_prints.png"))
looks=[
    ("ca875c","392a32","089a96","193f5a","a95e41",1,1,["HairShort","FaceBrows","Backpack"],["Bucket"]),
    ("e7a275","512f40","ec485f","512751","67444c",.84,.93,["HairTied"],["Shades","Hibiscus"]),
    ("995e46","3c2630","f79833","126450","43333b",1.12,1.08,["HairCurly","FaceFreckles"],["Snap"]),
    ("edbb92","bd8a54","3866c2","213969","485160",1,1,["HairParted","Backpack"],["Visor"]),
    ("edbb92","aa6549","733da1","452857","76475a",.84,.93,["HairLong","FaceFreckles"],["Hibiscus","Snap"]),
    ("8d563f","3c3030","166659","523542","735743",1,1,["FaceMoustache"],["Bucket","Shades"]),
]
def load(path, names=None):
    with bpy.data.libraries.load(str(path)) as (src,dst):
        dst.objects=names or [n for n in src.objects if not n.startswith(("STUDIO","Studio |")) and not n.startswith("REFERENCE")]
    for obj in dst.objects:
        scene.collection.objects.link(obj)
    return dst.objects

roots=[]
for i,(skin,hair,cloth,pants,shoes,w,d,basic,resort) in enumerate(looks):
    objs=load(BASE/"normal_customer.blend")
    def find(name):
        return next(o for o in objs if o.name.split(".")[0]==name)
    root=find("NormalCustomer_DirectionB")
    roots.append(root)
    root.location.x=(i-2.5)*1.085
    for obj in objs:
        name=obj.name.split(".")[0]
        if obj.type!="MESH" or obj not in root.children_recursive:
            if obj.type=="MESH": obj.hide_render=True
            continue
        if name.startswith(("Hair |","Mouth |")) or (i!=5 and name.startswith("Accessory |")):
            obj.hide_render=True
        if name.startswith(("Torso |","Collar |")):
            obj.scale*=Vector((w,d,1))
            obj.location*=Vector((w,d,1))
        if name.endswith(("Trouser","trouser hem")):
            obj.scale*=Vector((1+.65*(w-1),1+.65*(d-1),1))
        if name.startswith("Torso |"):
            for uv in obj.data.uv_layers.active.data:
                uv.uv=(uv.uv.x*.5+i%3/3,uv.uv.y*.5+(.5 if i<3 else 0))
            for slot in obj.material_slots:
                if slot.material.name.startswith("NSM | Printed"):
                    slot.material=slot.material.copy()
                    for node in slot.material.node_tree.nodes:
                        if node.type=='TEX_IMAGE': node.image=atlas
    for path,names in [(BASE/"customer_parts.blend",basic),(HERE/"resort.blend",resort+["Grin"])]:
        for piece in load(path,names):
            name=piece.name.split(".")[0]
            piece.parent=find("BodyMotion" if name in ["Snap","Backpack"] else "HeadMotion")
            piece.location=(0,0,0)
            if name=="Snap": piece.scale.x=w; piece.scale.y=d
            objs.append(piece)
    colors={"NSM | Skin":skin,"HairBase":hair,"NSM | Shirt":cloth,"NSM | Shirt_Light":cloth,
            "NSM | Pants":pants,"NSM | Pants_Light":cloth,"NSM | Shoe":shoes,"PackCanvas":pants,
            "PackWebbing":"ffcb57","Straw":"ffd575" if i==0 else "ffeac0","Ribbon":cloth}
    for obj in objs:
        if obj.type!='MESH': continue
        for m in obj.data.materials:
            label=m.name.split(".")[0]
            if label in colors:
                m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=paint(colors[label])
scene.frame_set(0)
for angle,name in [(0,"front"),(-45,"quarter")]:
    for rig in roots: rig.rotation_euler.z=radians(angle)
    scene.render.filepath=str(HERE.parents[2]/"artifacts/prompt14_11"/(name+".png"))
    bpy.ops.render.render(write_still=True)

