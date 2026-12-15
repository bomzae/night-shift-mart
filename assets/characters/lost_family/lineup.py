"""Blender studio proof of the same sockets and UV columns as FamilyMotion."""
import bpy
from pathlib import Path
import sys
from math import radians
from mathutils import Vector
sys.dont_write_bytecode = True
here = Path(__file__).resolve().parent
sys.path.insert(0,str(here.parent / "normal_customer"))
from create_normal_customer import paint, setup_studio, aim
out = here.parents[2] / "artifacts/prompt14_10"
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
scene = bpy.context.scene
setup_studio()
camera = bpy.data.objects.new("Proof",bpy.data.cameras.new("Proof"))
scene.collection.objects.link(camera)
scene.camera = camera
camera.data.type = 'ORTHO'
camera.data.ortho_scale = 5.95
camera.location = (0,-10,1.52)
aim(camera, (0,0,.82))
scene.render.resolution_x = 2220
scene.render.resolution_y = 800
scene.cycles.samples = 6
styles = [
    ("HairTied","HairShort","f4b186","803942","eb6787","993954"),
    ("HairParted","","c98354","482b31","127987","12475d"),
    ("HairCurly","HairCurly","94553b","382033","7555ae","392659"),
]
def load(path, names=None):
    with bpy.data.libraries.load(str(path)) as (src,dst):
        dst.objects = names or list(src.objects)
    for obj in dst.objects:
        scene.collection.objects.link(obj)
    return dst.objects
roots=[]
for idx,(parent,child,skin,hair,fabric,ink) in enumerate(styles):
    for little,label in enumerate([parent,child]):
        objects=load(here/("child.blend" if little else "parent.blend"))
        def find(name):
            return next(o for o in objects if o.name.split(".")[0]==name)
        rig=find("NormalCustomer_DirectionB")
        roots.append(rig)
        rig.location.x=(idx-1)*1.98+(.48 if little else -.37)
        for obj in find("Relieved").children:
            obj.hide_render=True
        if label:
            for obj in objects:
                if obj.name.startswith("Hair |"):
                    obj.hide_render=True
        for name in ([label] if label else []) + (["Backpack"] if little else []):
            piece=load(here.parent/"normal_customer/customer_parts.blend",[name])[0]
            piece.location=(0,0,.036 if name=="HairCurly" else 0)
            piece.parent=find("BodyMotion" if name=="Backpack" else "FamilyHead")
            objects.append(piece)
        cloth=("ffca46" if idx else "ffba86") if little else fabric
        tints={"NSM | Skin":skin,"HairBase":hair,"NSM | Hair":hair,"NSM | Hair_Light":hair,
               "NSM | Shirt":cloth,"NSM | Shirt_Light":cloth,"NSM | Pants":ink,
               "NSM | Pants_Light":fabric,"PackCanvas":fabric,"PackWebbing":ink}
        for obj in objects:
            if obj.type!='MESH': continue
            if obj.name.startswith("Torso |"):
                for uv in obj.data.uv_layers.active.data:
                    uv.uv.x+=idx/3
            for m in obj.data.materials:
                name=m.name.split(".")[0]
                if name in tints:
                    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value=paint(tints[name])
scene.frame_set(0)
for angle,name in [(0,"front"),(-45,"quarter")]:
    for rig in roots: rig.rotation_euler.z=radians(angle)
    scene.render.filepath=str(out/(name+".png"))
    bpy.ops.render.render(write_still=True)
