"""Build the night-shift regular from the approved rigid-part customer rig in Blender."""
from pathlib import Path
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "normal_customer"
OUTPUT = HERE.parents[2] / "artifacts/prompt14_9/blender"
sys.dont_write_bytecode = True
sys.path.insert(0, str(COMMON))
bpy.ops.wm.open_mainfile(filepath=str(COMMON / "normal_customer.blend"))
import create_normal_customer as shape
import customer_motion as motion

scene = bpy.context.scene
scene.frame_set(0)
root = bpy.data.objects["NormalCustomer_DirectionB"]
root["asset_role"] = "drunk_customer_visual_only"
head = bpy.data.objects["HeadMotion"]


def color_material(name, hex_color):
    return shape.mat(name, shape.paint(hex_color))


def head_plate(name, outline, front, back, bevel, slot):
    obj = shape.plate(root, name, outline, front, back, bevel, slot)
    bpy.context.view_layer.update()
    world = obj.matrix_world.copy()
    obj.parent = head
    obj.matrix_world = world
    return obj


def bowling_print():
    # The front panel uses the left 2/3 of the shared carton UV layout.
    size = 384
    yy, xx = np.indices((size, 576))
    x, z = xx / size, yy / size
    pixels = np.empty((size, 576, 4), dtype=np.float32)
    pixels[:] = shape.paint("843C56")
    diagonal = z - .34*x
    pixels[np.abs(diagonal-.21)<.052] = shape.paint("A94C61")
    pixels[np.abs(diagonal-.12)<.009] = shape.paint("ECAE53")
    # Three rising soda bubbles, printed in the centre of the open front.
    for cx, cz, radius in ((.51,.56,.079),(.43,.69,.045),(.54,.76,.031)):
        dist = (x-cx)**2 + (z-cz)**2
        pixels[dist<radius**2] = shape.paint("F7D193")
        pixels[dist<(radius*.64)**2] = shape.paint("843C56")
    # Write sRGB bytes explicitly so Blender and the GLB importer see identical ink.
    import struct
    import zlib
    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag+data))
    rgb = pixels[::-1, :, :3]
    srgb = np.where(rgb <= .0031308, rgb*12.92, 1.055*rgb**(1/2.4)-.055)
    rows = np.rint(255*srgb).astype(np.uint8)
    texture = HERE / "fizz_shirt.png"
    texture.write_bytes(bytes.fromhex("89504e470d0a1a0a") +
                        chunk(b"IHDR", struct.pack(">2I5B", 576, size, 8, 2, 0, 0, 0)) +
                        chunk(b"IDAT", zlib.compress(b"".join(bytes([0])+r.tobytes() for r in rows), 9)) +
                        chunk(b"IEND", b""))
    image = bpy.data.images.load(str(texture))
    image.name = "Fizz shirt print"
    image.pack()
    material = color_material("Fizz bowling shirt", "FFFFFF")
    tex = material.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    material.node_tree.links.new(tex.outputs["Color"], material.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
    return material


def tailor():
    plum = color_material("Mulberry wool", "843C56")
    light = color_material("Raspberry fold", "B45C69")
    saffron = color_material("Golden lining", "ECAE53")
    print_material = bowling_print()
    for obj in list(root.children_recursive):
        name = obj.name
        if name.startswith("Accessory |"):
            bpy.data.objects.remove(obj, do_unlink=True)
            continue
        if obj.type != "MESH":
            continue
        if name.startswith(("Torso |", "Collar |")):
            obj.scale.x *= 1.13
            obj.scale.y *= 1.09
            obj.location.x *= 1.13
        if "folded lapel" in name:
            obj.rotation_euler.y += math.radians(15 if "Left" in name else -7)
            obj.location.z -= 0.016 if "Left" in name else 0
        if "Trouser" in name or "trouser hem" in name:
            obj.scale.x *= 1.08
        if name.startswith("Mouth |"):
            obj.rotation_euler.y += math.radians(-10)
            obj.scale.x *= 1.17
        if name == "Hair | Side flick":
            obj.rotation_euler.y -= math.radians(22)
            obj.scale.z *= 1.25
        for slot in obj.material_slots:
            material = slot.material.name
            if material == "NSM | Printed shirt and shopper":
                slot.material = print_material
            elif material == "NSM | Shirt":
                slot.material = plum
            elif material == "NSM | Shirt_Light":
                slot.material = light
            elif "Turned sleeve" in name or name.startswith("Collar |"):
                slot.material = saffron
    shape.M["blush"] = color_material("Warm cheek ink", "E4776E")
    shape.M["lock"] = color_material("Auburn cowlick", "6C3543")
    for x in (622, 810):
        head_plate("Cheek flush", shape.octagon(x, 379, 42, 18), -.1758, -.1734, (1, 1, .0004), "blush")
    head_plate("Kicked up crown", [(552,155),(606,161),(641,171),(624,142),(682,165),
                                  (711,196),(673,209),(604,210),(581,193)],
               -.063, .084, (6,4,.016), "lock")
    head_plate("Windblown temple", [(543,233),(592,200),(642,209),(613,245),(586,271),(593,288),(551,273),(561,259),(526,263)],
               -.165, -.07, (5,4,.012), "lock")
    head_plate("Split forelock", [(664,218),(724,209),(752,221),(728,266),(704,295),(701,267),(679,279)],
               -.217, -.146, (5,4,.011), "lock")


def pose_at(p, walking):
    pose = motion.walk_pose(p) if walking else motion.idle_pose(p)
    t = math.tau * p
    sway = math.sin(t) + .22 * math.sin(2*t)
    def accent(key, offset, angles):
        old_offset, old_angles, scale = pose.get(key, (None, None, None))
        pose[key] = (Vector(old_offset or (0,0,0)) + Vector(offset),
                     Vector(old_angles or (0,0,0)) + Vector(angles), scale)
    amount = 1 if walking else .46
    accent("BodyMotion", (.028*sway*amount,0,0), (2*math.sin(2*t),10*sway*amount,3*math.sin(t)*amount))
    accent("HeadMotion", (0,0,0), (-2*math.sin(t),-5*math.sin(t-.25)*amount,2*math.sin(2*t)))
    for side, sign in (("L",-1),("R",1)):
        accent("Shoulder"+side,(0,0,0),(5*math.sin(2*t + sign)*amount,
                -sign*(8+6*math.sin(t+sign)*amount), sign*2*math.sin(t)))
    return pose


def flinch(p):
    # Quick recoil, arms open to recover balance, then yield to the walking cycle.
    kick = math.sin(math.pi * min(p/.54, 1)) if p < .54 else -.20*math.sin(math.pi*(p-.54)/.46)
    spread = math.sin(math.pi * p)**.8
    return {"BodyMotion": ((-.026*kick,0,0),(-12*kick,-10*kick,3*kick),None),
            "HeadMotion": (None,(7*kick,6*kick,0),None),
            "ShoulderL": (None,(-16*kick,35*spread,0),None),
            "ShoulderR": (None,(-11*kick,-42*spread,0),None)}


def animate():
    controls = {o.name:o for o in root.children_recursive if o.animation_data and o.name not in ("BlinkOpen","BlinkLine")}
    neutral = {k:o.location.copy() for k,o in controls.items()}
    for obj in controls.values():
        obj.animation_data_clear()
    for name, frames, sample in (("Walk",motion.FPS,lambda p:pose_at(p,True)),
                                 ("Idle",3*motion.FPS,lambda p:pose_at(p,False)),
                                 ("ShelfBump",10,flinch)):
        motion.bake_clip(name,frames,controls,controls,neutral,sample)
    for obj in controls.values():
        obj.animation_data.nla_tracks["Idle"].mute = False
    scene.frame_set(0)


tailor()
animate()
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.object.select_all(action="DESELECT")
for obj in [root,*root.children_recursive]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.wm.save_as_mainfile(filepath=str(HERE/"drunk_customer.blend"))
bpy.ops.export_scene.gltf(filepath=str(HERE/"drunk_customer.glb"),use_selection=True,
    export_apply=True,export_animations=True,export_animation_mode="NLA_TRACKS",
    export_optimize_animation_keep_anim_object=True,export_extras=True,export_cameras=False,export_lights=False)
OUTPUT.mkdir(parents=True,exist_ok=True)
scene.render.resolution_percentage = 75
scene.cycles.samples = 8
scene.camera.data.type = "ORTHO"
scene.camera.data.ortho_scale = 1.95
for name, pos in {"front":(0,-5,1.13),"side":(5,0,1.17),"rear":(0,5,1.17),"three_quarter":(3.5,-3.5,1.48)}.items():
    scene.camera.location = pos
    shape.aim(scene.camera,(0,0,.83))
    scene.render.filepath = str(OUTPUT/(name+".png"))
    bpy.ops.render.render(write_still=True)
