"""Blender 5.3 background build. Motion-local parts only, no copies of the shopper."""
from pathlib import Path
from math import sin, cos, tau, pi
import sys
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "normal_customer"))
import create_customer_parts as kit
from create_customer_parts import Part, face_plate, relief, octagon, mat, paint, BODY

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
kit.M = {k: mat(k, paint(v)) for k, v in {
    "Straw":"FFD575", "Ribbon":"EE5542", "Milk":"FFF0CD", "Ink":"37273A",
    "Lake":"175268", "Glass":"243053", "Aqua":"67E7DE", "Teeth":"FFF4D8",
    "Mango":"FF9D27", "Coral":"FD6974", "Leaf":"28B278", "Mint":"7BF0B5"
}.items()}

def crown(part, levels, material):
    part.loft([[(x*w, y*d, h) for x,y in kit.SKULL] for h,w,d in levels], material)

def bucket():
    part = Part("Bucket")
    crown(part, [(1.447,.312,.207),(1.604,.304,.201),(1.642,.267,.162)],"Straw")
    crown(part, [(1.468,.317,.211),(1.522,.314,.209)],"Ribbon")
    crown(part, [(1.396,.383,.295),(1.412,.385,.297),(1.484,.314,.21),(1.488,.296,.19)],"Straw")
    crown(part, [(1.395,.382,.294),(1.405,.387,.299),(1.418,.384,.295)],"Milk")
    relief(part, [(-.035,1.498),(0,1.528),(.035,1.498),(0,1.471)],
           [(-.215,1,1,0,0),(-.207,1,1,0,0)],"Milk")
    return part.save()

def visor():
    part = Part("Visor")
    crown(part, [(1.419,.323,.224),(1.482,.333,.232),(1.494,.328,.227)],"Lake")
    crown(part, [(1.438,.332,.234),(1.458,.336,.238)],"Aqua")
    points = [(-.286,-.126),(-.223,-.292),(-.152,-.339),(.152,-.339),(.223,-.292),(.286,-.126)]
    part.loft([[(x,y,1.47+.18*y+dz) for x,y in points] for dz in [-.016,0]],"Milk")
    return part.save()

def bloom():
    part = Part("Hibiscus")
    for i in range(5):
        a = tau*i/5
        pts = [(844+u*cos(a)-v*sin(a),243+v*cos(a)+u*sin(a))
               for u,v in [(0,-6),(24,-15),(36,-7),(35,8),(25,16),(0,6)]]
        face_plate(part,pts,-.224,-.146,"Coral" if i%2 else "Ribbon")
    face_plate(part,octagon(844,243,25,25),-.235,-.22,"Straw")
    return part.save()

def shades():
    part = Part("Shades")
    for x in [650,782]:
        face_plate(part,octagon(x,329,115,93),-.211,-.196,"Milk")
        face_plate(part,octagon(x,329,98,77),-.214,-.209,"Glass")
        face_plate(part,[(x-40,312),(x-30,302),(x+10,302),(x-32,345),(x-40,344)],-.216,-.213,"Lake")
        face_plate(part,[(x-30,321),(x-18,306),(x-11,306),(x-24,321)],-.218,-.215,"Aqua")
    face_plate(part,[(700,313),(732,313),(732,324),(700,324)],-.208,-.197,"Milk")
    for s in [-1,1]:
        part.loft([[(s*(x+dx),d,z+dz) for dx,dz in [(-.006,0),(.006,0),(.006,.016),(-.006,.016)]]
                   for x,d,z in [(.233,-.205,1.30),(.285,-.166,1.30),(.293,.02,1.26)]],"Milk")
    return part.save()

def camera():
    # Off-centre instant camera, two straps on the folded shoulder planes.
    part = Part("Snap",BODY)
    for side in [-1,1]:
        path = [(.147*side,.065,1.043),(.146*side,-.06,1.067),(.164*side,-.167,.975),
                (.173*side,-.172,.77),(.085*side+.101,-.194,.666)]
        part.loft([[(x+dx,d+dd,h) for dx,dd in [(-.012,0),(.012,0),(.012,.009),(-.012,.009)]]
                   for x,d,h in path],"Ink")
    def bevel(x,z,w,h,front,back,color):
        relief(part,octagon(x,z,w,h),[(front,.91,.88,0,0),(front+.006,1,1,0,0),(back,1,1,0,0)],color)
    bevel(.101,.62,.234,.151,-.233,-.148,"Milk")
    bevel(.101,.609,.233,.089,-.245,-.23,"Lake")
    bevel(.101,.61,.119,.119,-.271,-.244,"Ink")
    bevel(.101,.61,.079,.079,-.283,-.27,"Aqua")
    bevel(.101,.61,.051,.051,-.287,-.28,"Glass")
    bevel(.171,.675,.046,.019,-.242,-.231,"Ink")
    bevel(.016,.656,.024,.024,-.25,-.232,"Ribbon")
    return part.save()

def expression(panic):
    part = Part("Alarm" if panic else "Grin")
    def patch(points,depth,color):
        face_plate(part,points,depth,-.17,color)
    if panic:
        patch(octagon(716,402,54,46),-.179,"Ink")
        patch(octagon(716,415,30,12),-.181,"Coral")
        for s in [-1,1]:
            patch([(716+s*x,y) for x,y in [(29,279),(35,267),(54,267),(89,282),(85,289),(52,277)]],-.19,"Ink")
        patch([(810,345),(823,366),(822,377),(811,383),(800,377),(797,367)],-.203,"Aqua")
        patch(octagon(814,367,7,9),-.205,"Milk")
    else:
        patch([(681,381),(717,385),(753,380),(747,399),(730,410),(707,410),(689,402)],-.179,"Ink")
        patch([(686,383),(717,386),(747,382),(741,392),(693,393)],-.181,"Teeth")
        patch([(699,405),(711,399),(727,399),(734,405),(727,409),(707,409)],-.181,"Coral")
    return part.save()

objects = [bucket(), visor(), bloom(), shades(), camera(), expression(False), expression(True)]
for i,obj in enumerate(objects):
    obj.location = ((i%4-1.5)*.92,0,-(i//4)*.82)
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"resort.blend"),compress=True)
for obj in objects:
    obj.location = (0,0,0)
bpy.context.view_layer.update()
bpy.ops.export_scene.gltf(filepath=str(HERE/"resort.glb"),export_format="GLB",
                           export_animations=False,export_extras=True)
