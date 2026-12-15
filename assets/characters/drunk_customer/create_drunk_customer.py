"""Build the night-shift regular from the approved rigid-part customer rig in Blender."""
from pathlib import Path
import math
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = Path(__file__).resolve().parent
COMMON = HERE.parent / "normal_customer"
OUTPUT = HERE.parents[2] / "artifacts/prompt14_9_1/blender"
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
    shape.M["lock"] = color_material("Auburn cowlick", "6C3543")
    head_plate("Kicked up crown", [(552,155),(606,161),(641,171),(624,142),(682,165),
                                  (711,196),(673,209),(604,210),(581,193)],
               -.063, .084, (6,4,.016), "lock")
    head_plate("Windblown temple", [(543,233),(592,200),(642,209),(613,245),(586,271),(593,288),(551,273),(561,259),(526,263)],
               -.165, -.07, (5,4,.012), "lock")
    head_plate("Split forelock", [(664,218),(724,209),(752,221),(728,266),(704,295),(701,267),(679,279)],
               -.217, -.146, (5,4,.011), "lock")


def expression():
    # All landmarks use the original carton character's front-elevation coordinates.
    # Keep the eye rig independent of the gait and the flick of the head.
    aperture = bpy.data.objects["BlinkOpen"]
    lids = bpy.data.objects["BlinkLine"]
    for obj in list(head.children_recursive):
        if " Eye | " in obj.name or obj.name.startswith("Mouth |"):
            bpy.data.objects.remove(obj, do_unlink=True)
    for control in (aperture, lids):
        control.animation_data_clear()
        control.location.z = shape.vert(720, 360, 0)[2] - head.matrix_world.translation.z
    gaze = bpy.data.objects.new("TipsyGaze", None)
    bpy.context.collection.objects.link(gaze)
    gaze.parent = aperture
    gaze.empty_display_size = .02
    bpy.context.view_layer.update()

    def ink(parent, name, points, depth, color):
        obj = head_plate(name, points, depth, depth+.002, (.6,.5,.00035), color)
        world = obj.matrix_world.copy()
        obj.parent = parent
        obj.matrix_world = world

    shape.M["shade"] = color_material("Apricot eye shadow", "D99076")
    shape.M["lid"] = color_material("Peach lid", "E99C77")
    shape.M["lash"] = color_material("Chestnut lash", "6A3832")
    shape.M["lip"] = color_material("Rose tongue", "C85F5B")
    shape.M["blush"] = color_material("Warm cheek ink", "EA6462")
    bpy.data.objects["Nose | Tangerine"].data.materials[0] = color_material("Cherry nose", "F16440")
    for side, x, drop in (("L", 650, 2), ("R", 782, 7)):
        def outline(points):
            return [(x+dx, y) for dx, y in points]

        ink(head, side+" Under eye", outline([(-37,341),(-18,350),(35,339),
            (32,356),(14,369),(-14,370),(-33,359)]), -.1756, "shade")
        ink(aperture, side+" Eye | Ivory", outline([(-37,320+drop),(37,320+drop),
            (37,342),(19,361),(-14,362),(-36,346)]), -.179, "eye")
        pupil = x + (4 if side == "L" else -2)
        ink(gaze, side+" Eye | Pupil", shape.octagon(pupil,332+drop,35,37), -.182, "pupil")
        ink(gaze, side+" Eye | Glint", shape.octagon(pupil-7,330+drop,7,6), -.1845, "eye")
        # A shallow warm lid masks the upper iris. The visible edge lowers as the
        # white folds closed towards the bottom rim, leaving the lash visible.
        ink(lids, side+" Upper lid", outline([(-38,318+drop),(-20,302+drop),
            (19,301+drop),(38,315+drop),(38,324+drop),(-38,324+drop)]), -.187, "lid")
        ink(lids, side+" Lid edge", outline([(-39,317+drop),(37,320+drop),
            (39,325+drop),(-38,323+drop)]), -.19, "lash")
        cheek_x = x + (-26 if side == "L" else 26)
        ink(head, side+" Cheek flush",shape.octagon(cheek_x,381,51,20),-.176,"blush")
    mouth = bpy.data.objects["FaceMood"]
    ink(mouth, "Mouth | Crooked grin", [(691,393),(698,386),(711,384),(730,388),(740,386),
        (742,396),(734,403),(719,407),(698,404)], -.177, "mouth")
    ink(mouth, "Mouth | Tongue", [(701,403),(707,399),(718,398),(728,403),(719,406),(709,405)], -.180, "lip")


def slow_blink(p):
    close = (0, .11, .38, .73, .96, 1, 1, .93, .76, .50, .24, .07, 0)[round(12*p)]
    return {
        "BlinkOpen": ((0,.016*close**8,0), None, (1,1,1-.965*close)),
        "BlinkLine": ((0,0,-.071*close),None,None),
    }


# Three slightly different landings per side. The opposite leg repeats the
# same distances half a clip later. The clip time axis is distance travelled.
LANDINGS = (.229, .250, .218) * 2
TRAVEL = 2 * sum(LANDINGS)


def walk(p):
    distance = p * TRAVEL
    for step, start in enumerate(LANDINGS):
        end = LANDINGS[(step+1) % len(LANDINGS)]
        length = start + end
        if distance <= length or step == len(LANDINGS)-1:
            break
        distance -= length
    u = min(1, distance/length)
    phase = (step + u) * .5
    t = math.tau * phase
    pose = motion.walk_pose(phase % 1)
    support = distance - start
    support_z = math.sqrt(motion.LEG_LENGTH**2 - support**2)
    drop = support_z - motion.LEG_LENGTH
    pose["GaitPelvis"] = ((0,0,drop), None, None)
    # Both feet travel backwards at ground speed during stance. Turn the
    # free foot around with matching velocities on departure and arrival.
    for index, side in enumerate(("L", "R")):
        swing = index != step % 2
        y = support
        lift = pitch = 0
        if swing:
            # Ease acceleration while the sole is only a few millimetres off
            # the floor. Save the faster part of the sweep for mid-swing.
            ease = u**3 * (10 + u * (6*u - 15))
            y = start + distance - 2*length*ease
            arc = math.sin(math.pi*u)**2
            lift = .056*arc + math.sqrt(motion.LEG_LENGTH**2-y*y) - support_z
            pitch = 6*arc*math.sin(math.tau*u)
        hip = math.degrees(math.asin(y/motion.LEG_LENGTH))
        pose["Hip"+side] = ((0,0,lift), (hip,0,0), None)
        pose["Ankle"+side] = (None, (pitch-hip,0,0), None)
        # Brief balance catch on alternating arms, separated by quiet steps.
        sign = 1 if index == 0 else -1
        catch = max(0, math.cos(math.tau*(p-(.19 if index == 0 else .77))))**9
        pose["Shoulder"+side] = (None,(sign*12*math.cos(t)+4*catch,
                                       sign*(5+17*catch),0),None)
    pose["BodyMotion"] = ((-.009*math.sin(t),0,-.71*drop),
                          (1.5*math.sin(t*2),-1.6*math.sin(t),2.3*math.cos(t)),None)
    pose["HeadMotion"] = (None,(1.5*math.sin(t-.6), .8*math.sin(t), 2*math.sin(math.tau*p)),None)
    return pose


def idle(p):
    t = math.tau*p
    pose = motion.idle_pose(p)
    lean = math.sin(t) + .28*math.sin(2*t-.1) + .15*math.sin(3*t)
    pose["BodyMotion"] = ((.02*lean,0,.005*math.sin(2*t)),(2*math.sin(2*t),5*lean,1.4*math.sin(t)),None)
    pose["HeadMotion"] = (None,(2*math.sin(t),-2*math.sin(t-.35),3*math.sin(2*t)),None)
    for side, sign in (("L",1), ("R",-1)):
        catch = max(0, -sign*lean)**4
        pose["Shoulder"+side] = (None,(3*math.sin(t+sign),sign*(4+8*catch),0),None)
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
    root["walk_stride_m"] = TRAVEL
    root["walk_cycle_seconds"] = 3.0
    for name, frames, sample in (("Walk",3*motion.FPS,walk),
                                 ("Idle",4*motion.FPS,idle),
                                 ("ShelfBump",10,flinch)):
        motion.bake_clip(name,frames,controls,controls,neutral,sample)
    eyes = {name:bpy.data.objects[name] for name in ("BlinkOpen", "BlinkLine")}
    motion.bake_clip("Blink",12,eyes,eyes,{k:o.location.copy() for k,o in eyes.items()},slow_blink)
    scene.frame_end = 4*motion.FPS
    for obj in controls.values():
        obj.animation_data.nla_tracks["Idle"].mute = False
    scene.frame_set(0)


tailor()
expression()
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
# The glTF NLA exporter evaluates several actions. Reload the authored
# preview pose so render dependency graphs start with the neutral eye tracks.
bpy.ops.wm.open_mainfile(filepath=str(HERE/"drunk_customer.blend"))
scene = bpy.context.scene
OUTPUT.mkdir(parents=True,exist_ok=True)
scene.render.resolution_percentage = 75
scene.cycles.samples = 8
scene.camera.data.type = "ORTHO"
scene.camera.data.ortho_scale = 1.95
for name, pos in {"front":(0,-5,1.13),"three_quarter":(3.5,-3.5,1.48),"face":(0,-5,1.41)}.items():
    scene.camera.location = pos
    if name == "face": scene.camera.data.ortho_scale = .91
    shape.aim(scene.camera,(0,0,1.31 if name == "face" else .83))
    scene.render.filepath = str(OUTPUT/(name+".png"))
    bpy.ops.render.render(write_still=True)
