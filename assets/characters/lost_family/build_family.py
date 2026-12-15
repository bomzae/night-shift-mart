"""Run Blender in background twice, with -- child and -- parent. Metres, -Y forward."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent / "normal_customer"))
import create_normal_customer as base
from create_normal_customer import M, mat, paint, plate, octagon
from customer_motion import build_motion

role = sys.argv[-1]
assert role in ("child", "parent")
kid = role == "child"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.select_all(action="SELECT")
bpy.ops.object.delete(use_global=False)
root = base.create_character()
# Keep Print UVs. Bind the first family in Blender, supply the other tiles at spawn.
material = bpy.data.materials["NSM | Printed shirt and shopper"]
atlas = bpy.data.images.load(str(HERE / "prints.png"))
atlas.pack()
for node in material.node_tree.nodes:
    if node.type == 'TEX_IMAGE':
        node.image = atlas
for obj in root.children:
    if obj.name.startswith("Torso |"):
        for v in obj.data.uv_layers.active.data:
            v.uv = (v.uv.x * .5, v.uv.y * .5 + (0 if kid else .5))
root["asset_role"] = "lost_" + role
factor = .534 if kid else 1
root["gameplay_height_m"] = 1 if kid else 1.65
for obj in list(root.children):
    name = obj.name
    if name.startswith(("Accessory |", "Mouth |")) or (kid and name.startswith("Head |")):
        bpy.data.objects.remove(obj, do_unlink=True)
    elif kid:
        if name.endswith(" Hand"):
            obj.scale *= 1.08
        if "Shoe |" in name or name.endswith(" Sole"):
            obj.scale.x *= .94
        if name.endswith("Pupil"):
            obj.scale *= 1.15
        if name.startswith("Nose |"):
            obj.scale *= .78
if kid:
    plate(root, "Head | Apple cheeks",
          [(594,244),(839,244),(860,284),(870,378),(861,417),(828,445),
           (791,454),(640,454),(605,444),(576,416),(568,376),(577,286)],
          -.173,.166,(21,21,.038),"skin")
build_motion(root)
head = bpy.data.objects["HeadMotion"]
# A separate unkeyed socket makes hair, eyelids and the cheek cuts scale as a unit.
socket = bpy.data.objects.new("FamilyHead", None)
bpy.context.collection.objects.link(socket)
socket.parent = head
for obj in list(head.children):
    if obj != socket:
        obj.parent = socket
for key, rgb in dict(ink="492736", blush="FA8678", water="6ECAEF", shine="FFFAE4", tongue="EF7981").items():
    M[key] = mat("Family " + key, paint(rgb))

def expression(name):
    node = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(node)
    node.parent = socket
    node.location.z = -1.052
    return node

lost = expression("Searching")
joy = expression("Relieved")
both = expression("Rosy")
def cut(group, name, points, shade, depth=-.179):
    plate(group, name, points, depth, depth+.008, (.6,.6,.0005), shade)

for sign in (-1, 1):
    def mirror(points):
        return [(716 + sign*x,y) for x,y in points]
    cut(lost,"Raised brow",mirror([(28,283),(32,273),(46,274),(90,287),(86,294),(47,284)]),"ink",-.193)
    cut(joy,"Soft brow",mirror([(37,284),(50,276),(76,275),(92,282),(90,287),(73,282),(53,283),(40,289)]),"ink",-.193)
    cut(both,"Cheek",octagon(716+sign*87,382,49 if kid else 28,20 if kid else 10),"blush")
    if kid:
        cut(lost,"Tear",mirror([(90,353),(98,361),(101,371),(96,377),(86,377),(82,370),(85,361)]),"water",-.191)
        cut(lost,"Dew",octagon(716+sign*93,368,6,6),"shine",-.193)
        # This second eye sparkle folds with BlinkOpen.
        glint = plate(bpy.data.objects["BlinkOpen"],"Little sparkle",
                      octagon(716+sign*66+10,338,8,8),-.19,-.185,(.5,.5,.0005),"eye")
        glint.location -= Vector((0,-.18,1.298))
if kid:
    cut(lost,"Wobbly pout",[(681,407),(688,394),(701,387),(716,390),(730,386),
        (745,394),(751,406),(745,412),(729,406),(716,409),(702,406),(688,412)],"ink")
    cut(lost,"Pout tint",[(698,405),(706,400),(721,399),(734,406),(716,408)],"tongue",-.181)
else:
    cut(lost,"Concern",[(687,397),(697,386),(712,381),(731,382),(746,396),(740,402),
                         (727,396),(710,394),(693,402)],"ink")
cut(joy,"Smile",[(680,383),(713,388),(752,382),(747,399),(730,410),(707,410),(689,402)],"ink")
cut(joy,"Smile tint",[(698,405),(704,399),(724,397),(737,404),(729,409),(707,409)],"tongue",-.181)
socket.scale = (1.35,1.24,1.34) if kid else (1,1,1)
root.scale = (factor,)*3
root["walk_stride_m"] *= factor
bpy.context.view_layer.update()
bpy.ops.object.select_all(action="DESELECT")
for obj in [root, *root.children_recursive]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
# Toggling the two expression groups is done by the presentation script.
for obj in [joy, *joy.children]:
    obj.hide_viewport = obj.hide_render = True
bpy.ops.wm.save_as_mainfile(filepath=str(HERE / (role+".blend")),compress=True)
for obj in [joy, *joy.children]:
    obj.hide_viewport = obj.hide_render = False
bpy.context.view_layer.update()
for obj in [root, *root.children_recursive]:
    obj.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(HERE / (role+".glb")), export_format="GLB",
    use_selection=True,export_apply=True,export_animation_mode="NLA_TRACKS",
    export_optimize_animation_keep_anim_object=True,export_extras=True)

