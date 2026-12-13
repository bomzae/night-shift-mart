"""Build interchangeable Direction B parts in metres. Run with Blender --background --python.

Head fittings are measured on the approved head in its forward (Blender -Y) view.
Each exported mesh is already in the receiving motion pivot's local coordinates.
The editable .blend lays the same objects out on a shelf for individual selection.
"""

from math import cos, pi, radians, sin
from pathlib import Path
import sys

import bpy
import bmesh
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
ASSET = Path(__file__).resolve().parent
sys.path.insert(0, str(ASSET))
from create_normal_customer import mat, octagon, paint, vert


HEAD = Vector((0, 0, 1.052))
BODY = Vector((0, 0, 0.53))
TURN = Matrix.Rotation(radians(-12), 3, "Z")
# Around the head, from the left front corner towards the right temple and nape.
SKULL = [
    (-0.80, -1),
    (-0.45, -1),
    (0, -1),
    (0.46, -1),
    (0.80, -1),
    (1, -0.71),
    (1, 0),
    (1, 0.70),
    (0.79, 1),
    (0, 1),
    (-0.79, 1),
    (-1, 0.70),
    (-1, 0),
    (-1, -0.71),
]


class Part:
    """Several closed shells, packed into one reusable mesh with named material slots."""

    def __init__(self, name, pivot=HEAD):
        self.name, self.pivot = name, pivot
        self.vertices, self.faces, self.face_materials, self.materials = [], [], [], []

    def shell(self, vertices, faces, material):
        if material not in self.materials:
            self.materials.append(material)
        offset = len(self.vertices)
        self.vertices.extend(Vector(v) for v in vertices)
        self.faces.extend(tuple(offset + i for i in face) for face in faces)
        self.face_materials.extend([self.materials.index(material)] * len(faces))

    def loft(self, rings, material):
        size = len(rings[0])
        assert size >= 3 and all(len(ring) == size for ring in rings)
        faces = [tuple(reversed(range(size)))]
        for level in range(len(rings) - 1):
            bottom = level * size
            for index in range(size):
                a, b = bottom + index, bottom + (index + 1) % size
                faces.append((a, b, b + size, a + size))
        faces.append(tuple(range((len(rings) - 1) * size, len(rings) * size)))
        self.shell([v for ring in rings for v in ring], faces, material)

    def save(self):
        mesh = bpy.data.meshes.new(self.name)
        points = [(TURN @ v if self.pivot == BODY else v) - self.pivot for v in self.vertices]
        mesh.from_pydata(points, [], self.faces)
        for material in self.materials:
            mesh.materials.append(M[material])
        for poly, slot in zip(mesh.polygons, self.face_materials):
            poly.material_index = slot
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        assert all(e.is_manifold for e in bm.edges), self.name
        assert all(f.calc_area() > 1e-11 for f in bm.faces), self.name
        bm.to_mesh(mesh)
        bm.free()
        mesh.update()
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        obj["socket"] = "BodyMotion" if self.pivot == BODY else "HeadMotion"
        obj.asset_mark()
        return obj


def scalp(part, hairline, crown, width, depth, lean=0.0, color="HairBase", folds=False):
    """An irregular hairline, widest cut edge, bevelled temples and a broad top plane."""
    assert len(hairline) == len(SKULL)
    rings = [[] for _ in range(4)]
    for (x, y), lower in zip(SKULL, hairline):
        top = crown + lean * x + 0.012 * y
        z = lower + (top - lower) * 0.68
        rings[0].append((width * 0.87 * x, depth * 0.86 * y, lower + 0.022))
        rings[1].append((width * x, depth * y, lower))
        rings[2].append((width * 1.012 * x, depth * 1.015 * y, z))
        rings[3].append((width * 0.79 * x, depth * 0.73 * y, top))
    if folds:
        # The broad rear curtain splits into two combed planes, with the
        # fold ends worked directly into the nape's lower silhouette.
        for level, ring in enumerate(rings):
            for left in [9, 8]:
                a, b = Vector(ring[left]), Vector(ring[left + 1])
                join = a.lerp(b, 0.68 - level * 0.10)
                join.y += [0.009, 0.014, 0.013, 0.004][level]
                join.z += [0.032, 0.034, 0.009, 0][level]
                ring.insert(left + 1, join)
    if color == "CapCanvas":
        rings.append(
            [
                (0.026 + 0.55 * width * x, 0.46 * depth * y + 0.01, crown + 0.028 + lean * x + 0.01 * y)
                for x, y in SKULL
            ]
        )
    part.loft(rings, color)


def relief(part, outline, planes, material):
    """Cut-paper relief. The rings need not be parallel (fringe folds sweep into the crown)."""
    cx = sum(x for x, z in outline) / len(outline)
    cz = sum(z for x, z in outline) / len(outline)
    rings = [
        [((x - cx) * sx + cx + dx, depth, (z - cz) * sz + cz + dz) for x, z in outline]
        for depth, sx, sz, dx, dz in planes
    ]
    part.loft(rings, material)


def crop():
    part = Part("HairShort")
    scalp(
        part,
        [1.376, 1.408, 1.424, 1.410, 1.390, 1.347, 1.337, 1.315, 1.300, 1.281, 1.294, 1.319, 1.341, 1.360],
        1.529,
        0.285,
        0.179,
        0.009,
    )
    # A lifted cowlick gives this cropped cut a second, off-centre contour.
    relief(
        part,
        [
            (-0.20, 1.460),
            (-0.150, 1.520),
            (-0.062, 1.548),
            (0.056, 1.539),
            (0.112, 1.503),
            (0.038, 1.508),
            (-0.025, 1.480),
            (-0.118, 1.458),
        ],
        [(-0.185, 0.93, 0.80, 0, -0.008), (-0.093, 1, 1, 0, 0), (0.045, 0.86, 0.81, 0.010, -0.015)],
        "HairBase",
    )
    return part.save()


def parted():
    part = Part("HairParted")
    scalp(
        part,
        [1.374, 1.410, 1.419, 1.407, 1.372, 1.333, 1.319, 1.297, 1.277, 1.258, 1.280, 1.304, 1.329, 1.352],
        1.520,
        0.291,
        0.184,
        0.007,
    )
    # Unequal left/right sweeps rise behind the part and tuck into the same nape.
    relief(
        part,
        [
            (-0.313, 1.394),
            (-0.279, 1.483),
            (-0.189, 1.537),
            (-0.069, 1.565),
            (0.017, 1.577),
            (0.073, 1.548),
            (0.046, 1.501),
            (-0.074, 1.461),
            (-0.206, 1.419),
            (-0.289, 1.367),
        ],
        [(-0.196, 0.94, 0.80, 0, -0.020), (-0.091, 1, 1, 0, 0), (0.09, 0.86, 0.88, 0.024, -0.010)],
        "HairBase",
    )
    relief(
        part,
        [
            (0.068, 1.520),
            (0.084, 1.542),
            (0.164, 1.533),
            (0.248, 1.496),
            (0.294, 1.444),
            (0.306, 1.378),
            (0.26, 1.400),
            (0.180, 1.446),
            (0.106, 1.463),
        ],
        [(-0.193, 0.91, 0.87, 0, -0.020), (-0.083, 1, 1, 0, 0), (0.09, 0.83, 0.83, -0.012, -0.010)],
        "HairBase",
    )
    return part.save()


def curls():
    part = Part("HairCurly")
    scalp(
        part,
        [1.382, 1.387, 1.389, 1.380, 1.370, 1.334, 1.306, 1.285, 1.257, 1.247, 1.263, 1.285, 1.306, 1.330],
        1.528,
        0.298,
        0.187,
    )
    # Six broad facets around each paper curl. The overlapping roots sit inside the main crown.
    for cx, cz, size, angle, depth in [
        (-0.243, 1.442, 0.081, 0.35, -0.103),
        (-0.163, 1.502, 0.102, -0.2, -0.132),
        (-0.038, 1.532, 0.107, 0.28, -0.126),
        (0.100, 1.508, 0.106, -0.1, -0.135),
        (0.228, 1.463, 0.091, 0.31, -0.107),
        (0.276, 1.393, 0.061, -0.21, -0.062),
        (-0.106, 1.524, 0.089, 0.39, 0.076),
        (0.092, 1.539, 0.090, 0, 0.080),
    ]:
        outline = [
            (cx + size * cos(angle + i * pi / 3), cz + 0.85 * size * sin(angle + i * pi / 3))
            for i in range(6)
        ]
        relief(
            part,
            outline,
            [
                (depth - 0.076, 0.54, 0.57, -0.009, -0.009),
                (depth - 0.041, 1, 1, 0, 0),
                (depth + 0.041, 0.86, 0.90, 0.006, 0.008),
                (depth + 0.074, 0.5, 0.45, 0, 0),
            ],
            "HairBase",
        )
    return part.save()


def bob():
    part = Part("HairLong")
    scalp(
        part,
        [1.364, 1.388, 1.434, 1.389, 1.349, 1.153, 1.104, 1.096, 1.105, 1.082, 1.107, 1.082, 1.078, 1.145],
        1.566,
        0.303,
        0.187,
        -0.012,
        folds=True,
    )
    # The graduated front locks frame the cheeks and stop above the shirt roof.
    for sign, end in [(-1, 1.077), (1, 1.119)]:
        outline = [
            (sign * x, z)
            for x, z in [
                (0.156, 1.492),
                (0.263, 1.470),
                (0.299, 1.365),
                (0.303, 1.215),
                (0.292, end + 0.021),
                (0.251, end),
                (0.245, 1.184),
                (0.255, 1.313),
                (0.235, 1.385),
            ]
        ]
        relief(
            part,
            outline,
            [(-0.177, 0.87, 0.94, 0, 0), (-0.144, 1, 1, 0, 0), (-0.042, 0.93, 0.91, 0, 0)],
            "HairBase",
        )
    relief(
        part,
        [
            (-0.290, 1.403),
            (-0.238, 1.508),
            (-0.122, 1.568),
            (0.012, 1.561),
            (0.128, 1.493),
            (0.058, 1.472),
            (-0.084, 1.452),
            (-0.170, 1.412),
            (-0.249, 1.372),
        ],
        [(-0.198, 0.94, 0.82, 0, -0.017), (-0.110, 1, 1, 0, 0), (0.042, 0.91, 0.76, 0.008, -0.01)],
        "HairBase",
    )
    return part.save()


def tied():
    part = Part("HairTied")
    scalp(
        part,
        [1.386, 1.440, 1.454, 1.437, 1.392, 1.345, 1.327, 1.293, 1.282, 1.268, 1.28, 1.309, 1.337, 1.347],
        1.525,
        0.288,
        0.181,
        0.014,
    )
    # A wrapped, side-set knot reads in profile and in front without occupying the collar.
    cx, cy, cz = 0.222, 0.107, 1.49
    rings = []
    for dz, rx, ry, offset in [
        (-0.078, 0.061, 0.052, -0.015),
        (-0.053, 0.098, 0.083, -0.006),
        (0.006, 0.116, 0.099, 0.011),
        (0.069, 0.088, 0.073, 0.023),
        (0.097, 0.039, 0.037, 0.019),
    ]:
        rings.append(
            [
                (cx + offset + rx * cos(0.20 + i * pi / 4), cy + ry * sin(0.20 + i * pi / 4), cz + dz)
                for i in range(8)
            ]
        )
    part.loft(rings, "HairBase")
    return part.save()


def face_plate(part, outline, front, back, color):
    part.loft([[vert(x, y, depth) for x, y in outline] for depth in (front, back)], color)


def faces():
    brows = Part("FaceBrows")
    for side in (-1, 1):
        # Inner tips lift slightly for an alert, friendly expression.
        face_plate(
            brows,
            [
                (716 + side * x, y)
                for x, y in [(34, 282), (44, 277), (76, 278), (93, 287), (91, 291), (70, 287), (42, 287)]
            ],
            -0.178,
            -0.169,
            "HairBase",
        )
    freckles = Part("FaceFreckles")
    for sign in (-1, 1):
        for x, row, width in [(70, 380, 5.8), (82, 372, 6.8), (94, 376, 4.8), (88, 383, 4.6)]:
            face_plate(
                freckles, octagon(716 + sign * x, row, width, width * 0.84), -0.175, -0.170, "FreckleInk"
            )
    moustache = Part("FaceMoustache")
    for side in (-1, 1):
        face_plate(
            moustache,
            [
                (716 + side * x, y)
                for x, y in [
                    (0, 374),
                    (6, 369),
                    (17, 367),
                    (30, 368),
                    (44, 362),
                    (40, 371),
                    (27, 380),
                    (15, 381),
                    (3, 377),
                ]
            ],
            -0.181,
            -0.170,
            "HairBase",
        )
    return [brows.save(), freckles.save(), moustache.save()]


def glasses():
    part = Part("Glasses")
    for cx in [650, 782]:
        outer, inner = octagon(cx, 330, 108, 99), octagon(cx, 330, 89, 81)
        rings = [
            [vert(x, y, d) for x, y in outline]
            for outline, d in [(outer, -0.197), (outer, -0.205), (inner, -0.205), (inner, -0.197)]
        ]
        faces = []
        for layer in range(4):
            for i in range(8):
                j = (i + 1) % 8
                a, b = layer * 8, (layer + 1) % 4 * 8
                faces.append((a + i, a + j, b + j, b + i))
        part.shell([p for ring in rings for p in ring], faces, "SpectacleInk")
    face_plate(
        part,
        [(697, 320), (706, 316), (727, 316), (736, 321), (733, 327), (724, 324), (709, 324), (699, 328)],
        -0.205,
        -0.196,
        "SpectacleInk",
    )
    for sign in [-1, 1]:
        rings = []
        for x, d, row in [(116, -0.201, 328), (140, -0.160, 328), (148, -0.093, 330), (147, 0.003, 336)]:
            rings.append(
                [vert(716 + sign * (x + u), row + v, d) for u, v in [(-2, -3), (2, -3), (2, 3), (-2, 3)]]
            )
        part.loft(rings, "SpectacleInk")
    return part.save()


def hat():
    part = Part("Hat")
    scalp(
        part,
        [1.364, 1.374, 1.378, 1.373, 1.363, 1.344, 1.331, 1.323, 1.316, 1.307, 1.313, 1.322, 1.333, 1.341],
        1.548,
        0.300,
        0.188,
        -0.012,
        "CapCanvas",
    )
    # Brow bill, with a shallow downward slope along its wide cut front edge.
    points = [
        (-0.248, -0.075),
        (-0.239, -0.172),
        (-0.196, -0.248),
        (-0.129, -0.277),
        (0.114, -0.276),
        (0.195, -0.248),
        (0.242, -0.180),
        (0.249, -0.073),
    ]
    rings = [[(x, y, 1.427 + 0.15 * y + dz) for x, y in points] for dz in [-0.014, 0]]
    part.loft(rings, "PeakInk")
    relief(
        part,
        [(-0.042, 1.454), (-0.030, 1.485), (0.030, 1.488), (0.043, 1.457), (0.023, 1.451)],
        [(-0.195, 1, 1, 0, 0), (-0.182, 1, 1, 0, 0)],
        "CapBadge",
    )
    return part.save()


def backpack():
    part = Part("Backpack", BODY)
    # This pack follows the -12° carton facing. Its shoulder loops are fitted to the
    # width/depth of the shirt and join the bag at both ends.
    for side in [-1, 1]:
        path = [
            (side * 0.160, 0.165, 0.753),
            (side * 0.239, 0.156, 0.872),
            (side * 0.268, 0.116, 0.880),
            (side * 0.268, -0.117, 0.880),
            (side * 0.241, -0.156, 0.883),
            (side * 0.215, -0.160, 0.899),
            (side * 0.191, -0.158, 0.966),
            (side * 0.176, -0.140, 1.011),
            (side * 0.162, -0.089, 1.049),
            (side * 0.159, -0.026, 1.063),
            (side * 0.159, 0.066, 1.057),
            (side * 0.161, 0.107, 1.035),
            (side * 0.163, 0.145, 1.007),
            (side * 0.161, 0.161, 0.956),
        ]
        rings = []
        for i, v in enumerate(path):
            tangent = (Vector(path[min(i + 1, len(path) - 1)]) - Vector(path[max(i - 1, 0)])).normalized()
            cross = Vector((1, 0, 0))
            cross = (cross - cross.dot(tangent) * tangent).normalized()
            normal = cross.cross(tangent)
            rings.append(
                [
                    Vector(v) + cross * w + normal * t
                    for w, t in [(-0.016, -0.003), (0.016, -0.003), (0.016, 0.003), (-0.016, 0.003)]
                ]
            )
        part.loft(rings, "PackWebbing")
    outline = [
        (-0.178, 0.634),
        (-0.154, 0.601),
        (0.144, 0.601),
        (0.173, 0.626),
        (0.176, 0.882),
        (0.152, 0.958),
        (0.108, 0.981),
        (-0.114, 0.981),
        (-0.161, 0.950),
        (-0.181, 0.885),
    ]
    relief(
        part,
        outline,
        [(0.142, 0.94, 0.92, 0, 0), (0.161, 1, 1, 0, 0), (0.239, 1, 0.97, 0, 0), (0.260, 0.84, 0.88, 0, 0)],
        "PackCanvas",
    )
    pocket = [
        (-0.134, 0.643),
        (0.107, 0.643),
        (0.128, 0.659),
        (0.124, 0.759),
        (0.104, 0.780),
        (-0.115, 0.780),
        (-0.133, 0.760),
    ]
    relief(
        part,
        pocket,
        [(0.240, 0.97, 0.96, 0, 0), (0.267, 1, 1, 0, 0), (0.277, 0.88, 0.83, 0, 0)],
        "PackWebbing",
    )
    relief(
        part,
        [(-0.087, 0.803), (-0.070, 0.839), (0.069, 0.839), (0.084, 0.803), (0.066, 0.789), (-0.068, 0.789)],
        [(0.254, 1, 1, 0, 0), (0.264, 0.92, 0.85, 0, 0)],
        "CapBadge",
    )
    return part.save()


def main():
    global M
    bpy.ops.wm.read_factory_settings(use_empty=True)
    M = {
        name: mat(name, paint(rgb))
        for name, rgb in {
            "HairBase": "623341",
            "FreckleInk": "A55B44",
            "SpectacleInk": "264452",
            "CapCanvas": "D46C48",
            "PeakInk": "5A3948",
            "CapBadge": "FFE1A3",
            "PackCanvas": "C8553D",
            "PackWebbing": "6D3940",
        }.items()
    }
    objects = [crop(), parted(), curls(), bob(), tied(), *faces(), glasses(), hat(), backpack()]
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.object.select_all(action="DESELECT")
    for index, obj in enumerate(objects):
        obj.select_set(True)
        # Editable tray: the GLB places all individual part origins at their motion socket.
        obj.location = ((index % 5 - 2) * 0.84, 0, -(index // 5) * 0.92)
    for area in bpy.context.screen.areas:
        if area.type == "VIEW_3D":
            from mathutils import Euler

            space = area.spaces.active
            space.region_3d.view_rotation = Euler((radians(84), 0, radians(-8))).to_quaternion()
            space.region_3d.view_distance = 4.8
            space.region_3d.view_location = (0, 0, -0.28)
            space.shading.color_type = "MATERIAL"
    bpy.ops.wm.save_as_mainfile(filepath=str(ASSET / "customer_parts.blend"), compress=True)
    for obj in objects:
        obj.location = (0, 0, 0)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(
        filepath=str(ASSET / "customer_parts.glb"),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_extras=True,
        export_animations=False,
        export_cameras=False,
        export_lights=False,
    )


if __name__ == "__main__":
    main()
