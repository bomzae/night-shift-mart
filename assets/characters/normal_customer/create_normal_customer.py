"""Direction B model sheet builder. Run in Blender background from any working directory.

Default builds the editable blend, animated game GLB and review renders.
-- --asset-only rebuilds just the assets. -- --draft renders a temporary proof.
All design coordinates below use the original 1448 x 1086 reference plate.
"""

from pathlib import Path
import math
import sys
import bpy
import bmesh
from mathutils import Matrix, Vector

ASSET = Path(__file__).resolve().parent
PROJECT = ASSET.parents[2]
REFERENCE = PROJECT / "artifacts/prompt14_5/reference/direction_b_character.png"
RENDER_DIR = PROJECT / "artifacts/prompt14_7/blender"
sys.dont_write_bytecode = True
sys.path.insert(0, str(ASSET))
from customer_outfit import build_outfit
from customer_motion import build_motion

# Original image coordinates on the front elevation; depth in metres, +Y to the back.
UNIT = 1.65 / 851


def vert(x, row, depth):
    return ((x - 720) * UNIT, depth, (998 - row) * UNIT)


def linear(channel):
    return channel / 12.92 if channel <= 0.04045 else ((channel + 0.055) / 1.055) ** 2.4


def paint(hexcode):
    return tuple(linear(int(hexcode[i : i + 2], 16) / 255) for i in (0, 2, 4)) + (1,)


COLORS = {
    name: paint(h)
    for name, h in {
        "skin": "F2AD80",
        "skin_light": "F8BA8C",
        "hair": "592E3B",
        "hair_light": "723F4A",
        "shirt": "27758A",
        "shirt_light": "337F94",
        "cream": "FFE3BA",
        "pants": "333A59",
        "pants_light": "555E80",
        "shoe": "533842",
        "sole": "E7C8A8",
        "orange": "FA8630",
        "leaf": "79AA3D",
        "eye": "FFF3DF",
        "pupil": "342530",
        "mouth": "2B1D24",
        "bag": "E7C49F",
        "strap": "F9AF32",
        "floor": "80909F",
        "studio": "8893A8",
    }.items()
}


def mat(name, color, roughness=0.85):
    material = bpy.data.materials.new(name)
    material.diffuse_color = color
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    return material


M = {name: mat("NSM | " + name.title(), c) for name, c in COLORS.items()}


def solid(root, name, rings, material):
    """Closed sections, with a local origin at the middle of the first section."""
    n = len(rings[0])
    assert all(len(r) == n for r in rings)
    origin = sum((Vector(p) for p in rings[0]), Vector()) / n
    vertices = [Vector(p) - origin for r in rings for p in r]
    faces = [tuple(reversed(range(n)))]
    for level in range(len(rings) - 1):
        for i in range(n):
            a, b = level * n + i, level * n + (i + 1) % n
            faces.append((a, b, b + n, a + n))
    faces.append(tuple(range(len(vertices) - n, len(vertices))))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    assert all(e.is_manifold for e in bm.edges), name
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = root
    obj.location = origin
    return obj


def plate(root, name, outline, front, back, bevel, material):
    """Frontal silhouette with broad central face and cut front and rear edges."""
    cx = sum(p[0] for p in outline) / len(outline)
    cz = sum(p[1] for p in outline) / len(outline)
    bx, bz, by = bevel
    wx = max(abs(x - cx) for x, z in outline)
    wz = max(abs(z - cz) for x, z in outline)

    def section(depth, inset):
        return [
            vert(cx + (x - cx) * (1 - inset * bx / wx), cz + (z - cz) * (1 - inset * bz / wz), depth)
            for x, z in outline
        ]

    return solid(
        root,
        name,
        [section(front, 1), section(front + by, 0), section(back - by, 0), section(back, 1)],
        M[material],
    )


def octagon(cx, cy, w, h):
    a, b = w / 2, h / 2
    return [
        (cx + a * x, cy + b * y)
        for x, y in [
            (-0.42, -1),
            (0.42, -1),
            (1, -0.42),
            (1, 0.42),
            (0.42, 1),
            (-0.42, 1),
            (-1, 0.42),
            (-1, -0.42),
        ]
    ]


def build_head(root):
    outline = [
        (597, 243),
        (825, 241),
        (858, 269),
        (862, 401),
        (839, 437),
        (819, 454),
        (622, 454),
        (596, 440),
        (578, 411),
        (578, 303),
    ]
    plate(root, "Head | Cut cheeks", outline, -0.173, 0.166, (17, 18, 0.038), "skin")
    for label, cx in [("L", 565), ("R", 879)]:
        plate(root, label + " Ear", octagon(cx, 367, 72, 90), -0.077, 0.091, (9, 10, 0.025), "skin")
    for label, cx in [("L", 650), ("R", 782)]:
        plate(root, label + " Eye | Ivory", octagon(cx, 329, 77, 77), -0.183, -0.170, (2, 2, 0.003), "eye")
        plate(
            root,
            label + " Eye | Pupil",
            octagon(cx + 1, 327, 40, 40),
            -0.1855,
            -0.182,
            (0.5, 0.5, 0.0007),
            "pupil",
        )
        plate(
            root,
            label + " Eye | Glint",
            octagon(cx - 10, 317, 9, 8),
            -0.187,
            -0.185,
            (0.4, 0.4, 0.0005),
            "eye",
        )
    nose = octagon(716, 352, 48, 42)
    solid(
        root,
        "Nose | Tangerine",
        [
            [vert(x, y, d) for x, y in pts]
            for pts, d in [
                (nose, -0.170),
                (octagon(715, 353, 44, 36), -0.195),
                (octagon(714, 355, 21, 16), -0.219),
            ]
        ],
        M["orange"],
    )
    lip = [(689, 390), (694, 382), (706, 380), (731, 380), (739, 384), (742, 391), (738, 398), (694, 398)]
    plate(root, "Mouth | Open", lip, -0.178, -0.171, (1, 1, 0.001), "mouth")


def build_hair(root):
    # Each section runs across the parting, fringe lip, temple and slipped-back nape.
    # The forward lip is deepest near the swept left part; the side panels fall behind the ears.
    stations = [
        # x, top row, front fold, fringe edge, side/rear hairline
        (537, 246, 262, 270, 278),
        (555, 213, 249, 291, 303),
        (595, 199, 240, 279, 350),
        (677, 169, 221, 256, 372),
        (769, 174, 236, 263, 378),
        (847, 205, 250, 274, 351),
        (867, 214, 252, 278, 318),
        (894, 243, 261, 299, 300),
        (911, 262, 266, 271, 276),
    ]
    rings = []
    for i, (x, top, fold, edge, nape) in enumerate(stations):
        end = i in (0, len(stations) - 1)
        spread = 0.30 if end else 1.0
        back_ridge = top + min(22, (nape - top) * 0.42)
        nape_x = 720 + (x - 720) * 0.86
        rings.append(
            [
                vert(x, top, 0.004 * spread),
                vert(x, fold, -0.211 * spread),
                vert(x, edge, -0.196 * spread),
                vert(x, edge + 4, -0.137 * spread),
                vert(nape_x, nape, 0.139 * spread),
                vert(nape_x, nape - 5, 0.185 * spread),
                vert(x, back_ridge, 0.165 * spread),
                vert(x, top + 4, 0.105 * spread),
            ]
        )
    solid(root, "Hair | Swept awning", rings, M["hair"])
    # Flush, irregular dark tips under the front edge. The back curtain narrows toward the neck.
    plate(
        root,
        "Hair | Hairline",
        [
            (578, 245),
            (849, 243),
            (856, 302),
            (840, 284),
            (826, 280),
            (831, 289),
            (796, 277),
            (749, 281),
            (739, 270),
            (715, 290),
            (680, 276),
            (652, 268),
            (622, 276),
            (602, 277),
            (581, 302),
        ],
        -0.176,
        -0.143,
        (2, 1, 0.003),
        "hair",
    )
    tuft = [(744, 188), (755, 147), (806, 151), (827, 157), (869, 190), (855, 216), (799, 205)]
    plate(root, "Hair | Side flick", tuft, -0.015, 0.104, (9, 5, 0.024), "hair_light")


def mirror_outline(points, side):
    return [(720 + side * (x - 720), y) for x, y in points]


def build_arms(root):
    # Sleeves, folded cuffs and the exposed hand share the same outward slope.
    for side, label in [(-1, "L"), (1, "R")]:

        def piece(name, p, front, back, bev, material):
            return plate(root, label + " " + name, mirror_outline(p, side), front, back, bev, material)

        piece(
            "Sleeve",
            [(808, 458), (852, 466), (881, 485), (941, 592), (928, 614), (861, 630), (822, 584), (789, 510)],
            -0.095,
            0.118,
            (11, 9, 0.024),
            "shirt_light",
        )
        piece(
            "Turned sleeve",
            [(865, 588), (927, 573), (940, 578), (956, 616), (946, 631), (866, 656), (846, 639), (831, 607)],
            -0.112,
            0.119,
            (7, 6, 0.014),
            "cream",
        )
        piece(
            "Hand",
            [(860, 640), (930, 617), (945, 639), (965, 696), (948, 730), (903, 746), (864, 726), (847, 671)],
            -0.207 if side == 1 else -0.145,
            0.052,
            (17, 17, 0.041),
            "skin",
        )


def shoe_ring(side, width, front, heel, row_front, row_heel):
    # Ball and toe are wider and slightly farther out than the heel.
    profile = [
        (-0.80, 0),
        (0.66, 0),
        (1, 0.16),
        (0.91, 0.72),
        (0.67, 1),
        (-0.68, 1),
        (-0.91, 0.79),
        (-1, 0.18),
    ]
    ring = []
    for across, along in profile:
        cx = 720 + side * (106 - 13 * along)
        ring.append(
            vert(
                cx + side * across * 0.97 * width / 2,
                row_front + (row_heel - row_front) * along,
                front + (heel - front) * along,
            )
        )
    return ring


def build_legs(root):
    for side, label in [(-1, "L"), (1, "R")]:

        def cut(name, p, front, back, bev, material):
            return plate(root, label + " " + name, mirror_outline(p, side), front, back, bev, material)

        cut(
            "Trouser",
            [(723, 730), (824, 730), (858, 850), (843, 877), (740, 890), (720, 772)],
            -0.098,
            0.133,
            (12, 9, 0.028),
            "pants",
        )
        cut(
            "Folded trouser hem",
            [(728, 847), (852, 827), (866, 870), (852, 882), (735, 892)],
            -0.110,
            0.137,
            (4, 4, 0.012),
            "pants_light",
        )
        cut("Sock", [(746, 866), (846, 857), (846, 910), (745, 917)], -0.04, 0.089, (5, 4, 0.01), "pupil")

        def ring(width, front, heel, row_front, row_heel):
            return shoe_ring(side, width, front, heel, row_front, row_heel)

        solid(
            root,
            label + " Sole",
            [
                ring(173, -0.200, 0.13, 997, 993),
                ring(180, -0.21, 0.138, 992, 989),
                ring(177, -0.21, 0.136, 958, 957),
            ],
            M["sole"],
        )
        solid(
            root,
            label + " Shoe | Sloping upper",
            [
                ring(175, -0.206, 0.133, 959, 958),
                ring(166, -0.190, 0.13, 922, 906),
                ring(130, -0.061, 0.114, 897, 888),
            ],
            M["shoe"],
        )
        # The light inlay follows the slope of the vamp instead of floating above the toe.
        badge = [(766, 0), (824, 0), (831, 1), (773, 1)]
        outline = [(720 + side * (x - 720), 908 + (1 - t) * 8, -0.156 + t * 0.045) for x, t in badge]
        solid(
            root,
            label + " Shoe | Vamp inlay",
            [[vert(x, row + off, d) for x, row, d in outline] for off in [0, -2]],
            M["cream"],
        )


def create_character():
    bpy.ops.object.empty_add(type="PLAIN_AXES")
    root = bpy.context.object
    root.name = "NormalCustomer_DirectionB"
    root["asset_role"] = "normal_customer_visual_only"
    root["gameplay_height_m"] = 1.65
    build_outfit(root, M, ASSET / "textures")
    build_legs(root)
    build_arms(root)
    # The reference face looks at the viewer, but the carton shows its right return.
    # Turn the body about the feet rather than yawing the camera away from the eyes.
    bpy.context.view_layer.update()
    for obj in root.children:
        yaw = -12
        if "Shoe |" in obj.name or obj.name.endswith(" Sole"):
            side = 1 if obj.name.startswith("R ") else -1
            ankle = Vector((side * 0.192, 0.016, 0))
            splay = Matrix.Rotation(math.radians(side * 8), 4, "Z")
            obj.matrix_world = (
                Matrix.Rotation(math.radians(-5), 4, "Z")
                @ Matrix.Translation(ankle)
                @ splay
                @ Matrix.Translation(-ankle)
                @ obj.matrix_world
            )
        else:
            if "Trouser" in obj.name or "trouser" in obj.name or "Sock" in obj.name:
                yaw = -5
            tuck = 0.019 if obj.name in {"L Sleeve", "L Turned sleeve", "L Hand"} else 0
            obj.matrix_world = (
                Matrix.Rotation(math.radians(yaw), 4, "Z")
                @ Matrix.Translation((tuck, 0, 0))
                @ obj.matrix_world
            )
    build_head(root)
    build_hair(root)
    return root


def aim(obj, point):
    obj.rotation_euler = (Vector(point) - obj.location).to_track_quat("-Z", "Y").to_euler()


def setup_studio():
    # Keep all preview-only objects in a separate collection excluded from GLB export.
    studio = bpy.data.collections.new("STUDIO_ONLY | preview lighting and cameras")
    bpy.context.scene.collection.children.link(studio)

    def move_to_studio(obj):
        for c in list(obj.users_collection):
            c.objects.unlink(obj)
        studio.objects.link(obj)

    floor_mat = mat("Studio | soft slate", COLORS["floor"])
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0.0015))
    floor = bpy.context.object
    floor.name = "STUDIO ONLY | floor"
    floor.data.materials.append(floor_mat)
    move_to_studio(floor)
    world = bpy.data.worlds.new("Studio | neutral charcoal") if not bpy.data.worlds else bpy.data.worlds[0]
    bpy.context.scene.world = world
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (*COLORS["studio"][:3], 1)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55

    def area(name, loc, power, size, color, point):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = power
        data.shape = "DISK"
        data.size = size
        data.color = color[:3]
        obj = bpy.data.objects.new(name, data)
        studio.objects.link(obj)
        obj.location = loc
        aim(obj, point)

    area("Studio | key softbox", (-3.2, -4.0, 4.2), 450, 3.0, (1.0, 0.84, 0.70), (0, 0, 0.9))
    area("Studio | fill", (3.0, -2.8, 2.6), 260, 2.6, (0.68, 0.82, 1.0), (0, 0, 0.9))
    area("Studio | hair rim", (0, 2.5, 3.4), 380, 2.2, (1.0, 0.73, 0.48), (0, 0, 1.0))
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 12
    scene.cycles.use_denoising = True
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 1000
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Khronos PBR Neutral"
    scene.render.film_transparent = False
    return studio


def add_reference(studio):
    image = bpy.data.images.load(str(REFERENCE))
    image.pack()
    guide = bpy.data.objects.new("REFERENCE | Direction B | front orthographic", None)
    studio.objects.link(guide)
    guide.empty_display_type = "IMAGE"
    guide.data = image
    guide.empty_display_size = image.size[1] * UNIT
    guide.location = vert((484 + 966) / 2, (147 + 998) / 2, 0.42)
    guide.rotation_euler.x = math.pi / 2
    guide.empty_image_depth = "BACK"
    guide.show_empty_image_perspective = False
    guide.hide_render = True


def render_views(studio, draft, save_images):
    scene = bpy.context.scene
    cam = bpy.data.objects.new("STUDIO ONLY | camera", bpy.data.cameras.new("Product portrait"))
    studio.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    views = {
        "front": ((0, -5, 1.13), (0, 0, 0.83), 1.91),
        "side": ((5, 0, 1.17), (0, 0, 0.83), 1.91),
        "rear": ((0, 5, 1.17), (0, 0, 0.83), 1.91),
        "three_quarter": ((3.5, -3.5, 1.48), (0, 0, 0.83), 1.94),
        "face_detail": ((0.56, -5, 1.56), (0, 0, 1.344), 0.93),
        "full_body": ((1.35, -5, 1.38), (0, 0, 0.83), 1.94),
        "reference": ((0.19, -6.6, 1.37), (0, 0, 0.83), 1.91),
    }
    if draft:
        views = {key: views[key] for key in ("reference", "three_quarter")}
        scene.render.resolution_percentage = 65
        scene.cycles.samples = 5
    directory = PROJECT / ".godot/p147_draft" if draft else RENDER_DIR
    if save_images:
        directory.mkdir(parents=True, exist_ok=True)
    else:
        views = {"reference": views["reference"]}
    for label, (loc, target, scale) in views.items():
        cam.location = loc
        aim(cam, target)
        cam.data.ortho_scale = scale
        cam.data.type = "PERSP" if label == "reference" else "ORTHO"
        cam.data.lens = 124
        scene.render.film_transparent = label == "reference"
        bpy.data.objects["STUDIO ONLY | floor"].hide_render = scene.render.film_transparent
        scene.render.filepath = str(directory / ("customer_" + label + ".png"))
        if save_images:
            bpy.ops.render.render(write_still=True)
    # Store the file with the reference camera active in a neutral working studio.
    scene.render.film_transparent = False
    bpy.data.objects["STUDIO ONLY | floor"].hide_render = False
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            area.spaces.active.region_3d.view_perspective = "CAMERA"
            area.spaces.active.shading.color_type = "MATERIAL"


def main():
    draft = "--draft" in sys.argv
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    root = create_character()
    build_motion(root)
    character = bpy.data.collections.new("CHARACTER | Normal Customer Direction B")
    scene.collection.children.link(character)
    parts = [root] + list(root.children_recursive)
    for obj in parts:
        for coll in list(obj.users_collection):
            coll.objects.unlink(obj)
        character.objects.link(obj)
    studio = setup_studio()
    add_reference(studio)
    render_views(studio, draft, "--asset-only" not in sys.argv)
    if draft:
        return
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = root
    bpy.ops.wm.save_as_mainfile(filepath=str(ASSET / "normal_customer.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(ASSET / "normal_customer.glb"),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_optimize_animation_size=True,
        export_optimize_animation_keep_anim_object=True,
        export_yup=True,
        export_materials="EXPORT",
        export_extras=True,
        export_cameras=False,
        export_lights=False,
    )


if __name__ == "__main__":
    main()
