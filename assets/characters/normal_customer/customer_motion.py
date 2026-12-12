"""Rigid animation controls for the Direction B cut-paper shopper (Blender, metres)."""

from math import asin, cos, pi, radians, sin, sqrt, tau

import bpy
from mathutils import Vector


FPS = 30
STRIDE = 0.84
HIP_Z = 0.53
ANKLE_Z = 0.11
LEG_LENGTH = HIP_Z - ANKLE_Z


def build_motion(root):
    """Reparent the original render meshes without baking, skinning or changing them."""
    parts = list(root.children)
    bpy.context.view_layer.update()
    controls = {}

    def pivot(name, world, parent):
        obj = bpy.data.objects.new(name, None)
        bpy.context.collection.objects.link(obj)
        obj.parent = parent
        obj.empty_display_type = "PLAIN_AXES"
        obj.empty_display_size = 0.040
        obj.location = parent.matrix_world.inverted() @ Vector(world)
        bpy.context.view_layer.update()
        controls[name] = obj
        return obj

    pelvis = pivot("GaitPelvis", (0, 0, HIP_Z), root)
    body = pivot("BodyMotion", (0, 0, HIP_Z), pelvis)
    head = pivot("HeadMotion", (0, 0, 1.052), body)
    # Existing eye plates flatten at their own centre. The white and catchlight
    # retract a few millimetres behind the face while the pupil becomes a lid line.
    eye_center = (0, -0.18, 1.298)
    eyes = pivot("BlinkOpen", eye_center, head)
    pupils = pivot("BlinkLine", eye_center, head)
    face = pivot("FaceMood", (0, -0.17, 1.18), head)
    bag = pivot("BagSwing", (0.21, -0.05, 1.053), body)
    bag_drag = pivot("BagDrag", (0.21, -0.05, 1.053), bag)
    for side, sign in (("L", -1), ("R", 1)):
        hip = pivot("Hip" + side, (sign * 0.154, 0, HIP_Z), pelvis)
        pivot("Ankle" + side, (sign * 0.154, 0, ANKLE_Z), hip)
        shoulder = pivot("Shoulder" + side, (sign * 0.226, -sign * 0.046, 1.007), body)
        pivot("Wrist" + side, (sign * 0.335, -0.034 - sign * 0.068, 0.707), shoulder)

    for part in parts:
        name = part.name
        if " Eye | " in name:
            parent = pupils if name.endswith("Pupil") else eyes
        elif name.startswith("Mouth |"):
            parent = face
        elif name.startswith(("Head |", "Hair |", "Nose |")) or name.endswith(" Ear"):
            parent = head
        elif name.startswith(("Torso |", "Collar |")):
            parent = body
        elif name.startswith("Accessory |"):
            parent = bag_drag
        elif "Shoe |" in name or name.endswith(" Sole"):
            parent = controls["Ankle" + name[0]]
        elif name.endswith(("Trouser", "trouser hem", "Sock")):
            parent = controls["Hip" + name[0]]
        elif name.endswith(" Hand"):
            parent = controls["Wrist" + name[0]]
        elif name.endswith(("Sleeve", "sleeve")):
            parent = controls["Shoulder" + name[0]]
        else:
            raise ValueError("No motion attachment for " + name)
        world = part.matrix_world.copy()
        part.parent = parent
        part.matrix_world = world
    bpy.context.view_layer.update()

    neutral = {name: node.location.copy() for name, node in controls.items()}
    locomotion = [name for name in controls if name not in {"BlinkLine", "BlinkOpen", "FaceMood"}]
    bake_clip("Walk", FPS, locomotion, controls, neutral, walk_pose)
    bake_clip("Idle", 2 * FPS, locomotion, controls, neutral, idle_pose)
    bake_clip("Blink", 5, ["BlinkLine", "BlinkOpen"], controls, neutral, blink_pose)
    scene = bpy.context.scene
    scene.render.fps = FPS
    scene.frame_start = 0
    scene.frame_end = 2 * FPS
    # Open in the neutral first frame. Playing the Blender timeline previews Idle.
    for key in locomotion:
        controls[key].animation_data.nla_tracks["Idle"].mute = False
    scene.frame_set(0)
    root["walk_stride_m"] = STRIDE
    root["walk_cycle_seconds"] = 1.0


def bake_clip(name, last_frame, names, controls, neutral, sample):
    """Equal NLA track names merge the independent control actions into one GLB clip."""
    for frame in range(last_frame + 1):
        pose = sample(frame / last_frame)
        for key in names:
            obj = controls[key]
            offset, angles, scale = pose.get(key, (None, None, None))
            obj.location = neutral[key] + Vector(offset or (0, 0, 0))
            obj.rotation_euler = tuple(radians(degrees) for degrees in (angles or (0, 0, 0)))
            obj.scale = scale or (1, 1, 1)
            for channel in ("location", "rotation_euler", "scale"):
                obj.keyframe_insert(channel, frame=frame, group=key)
    for key in names:
        obj = controls[key]
        anim = obj.animation_data
        action, slot = anim.action, anim.action_slot
        action.name = name + " | " + key
        track = anim.nla_tracks.new()
        track.name = name
        strip = track.strips.new(name, 0, action)
        strip.action_slot = slot
        strip.extrapolation = "NOTHING"
        track.mute = True
        anim.action = None
        obj.location = neutral[key]
        obj.rotation_euler = (0, 0, 0)
        obj.scale = (1, 1, 1)


def walk_pose(p):
    # During each support half-cycle the shoe sweeps back exactly the distance
    # the caller moves the customer forward. The pelvis follows the rigid leg's arc.
    half_step = STRIDE / 4
    support_y = half_step * (4 * (p % 0.5) - 1)
    support_height = sqrt(LEG_LENGTH**2 - support_y**2)
    drop = support_height - LEG_LENGTH
    theta = tau * p
    shift = sin(theta)
    pose = {
        "GaitPelvis": ((0, 0, drop), None, None),
        "BodyMotion": ((0.009 * shift, 0, -0.56 * drop), (0, 1.4 * shift, 2.7 * cos(theta)), None),
        "HeadMotion": (None, (1.4 * cos(2 * theta - 0.4), -0.9 * shift, -1.7 * cos(theta - 0.2)), None),
        "BagSwing": (None, (2.4 * cos(theta - 0.6), 0, 0), None),
        "BagDrag": (None, (0, 0.8 * sin(theta - 0.45), 0), None),
    }
    for side, phase in (("L", p % 1), ("R", (p + 0.5) % 1)):
        swing = phase >= 0.5
        u = 2 * (phase % 0.5)
        ease = u * u * (3 - 2 * u)
        if swing:
            y = half_step * (1 + 2 * u - 4 * ease)
            clearance = sin(pi * u) ** 2
            raise_hip = 0.058 * clearance + sqrt(LEG_LENGTH**2 - y**2) - support_height
            shoe_pitch = 7 * clearance * sin(tau * u)
        else:
            y = support_y
            raise_hip = shoe_pitch = 0
        hip_pitch = asin(y / LEG_LENGTH) * 180 / pi
        pose["Hip" + side] = ((0, 0, raise_hip), (hip_pitch, 0, 0), None)
        pose["Ankle" + side] = (None, (shoe_pitch - hip_pitch, 0, 0), None)
        arm_swing = 13 if side == "L" else 9  # Less swing on the bag side.
        pose["Shoulder" + side] = (None, (arm_swing * cos(tau * phase), 0, 0), None)
        pose["Wrist" + side] = (None, (2.1 * sin(tau * phase - 0.20), 0, 0), None)
    return pose


def idle_pose(p):
    breath = (1 - cos(tau * p)) / 2
    sway = sin(tau * p)
    return {
        "BodyMotion": ((0.004 * sway, 0, 0.005 * breath), (0, 0.65 * sway, 0), None),
        "HeadMotion": (None, (0.65 * breath, -0.4 * sway, 1.5 * sway), None),
        "ShoulderL": (None, (1.1 * breath, 0, 0), None),
        "ShoulderR": (None, (-0.8 * breath, 0, 0), None),
        "BagSwing": (None, (0.65 * breath, 0, 0), None),
    }


def blink_pose(p):
    closure = (0, 0.52, 1, 1, 0.40, 0)[round(5 * p)]
    return {
        "BlinkOpen": ((0, 0.022 * closure, 0), None, (1, 1, 1 - 0.965 * closure)),
        "BlinkLine": (None, None, (1, 1, 1 - 0.85 * closure)),
    }
