"""Direction B carton shirt and folded paper shopper, in Blender metres."""

from pathlib import Path
import struct
import zlib

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector


def _rgb(value):
    return tuple(bytes.fromhex(value))


def _print_sheet(texture_dir):
    """The left panel is the carton front and the right panel is the bag front."""
    h, w, split = 768, 1152, 768
    raster = np.empty((h, w, 3), dtype=np.uint8)
    shirt = raster[:, :split]
    bag = raster[:, split:]
    shirt[:] = _rgb("27758A")
    bag[:] = _rgb("E7C49F")

    def canvas(panel):
        yy, xx = np.indices(panel.shape[:2])
        return (xx + 0.5) / panel.shape[1], 1 - (yy + 0.5) / panel.shape[0]

    def fill_polygon(panel, grid, points, color):
        x, y = grid
        inside = np.zeros(x.shape, dtype=bool)
        for (ax, ay), (bx, by) in zip(points, points[1:] + points[:1]):
            if ay != by:
                inside ^= ((ay > y) != (by > y)) & (x < (bx - ax) * (y - ay) / (by - ay) + ax)
        panel[inside] = _rgb(color)

    x, y = canvas(shirt)
    # A wide diagonal that continues through the two front-facing bevels.
    shirt[np.abs(y - (0.234 + 0.471 * x)) < 0.030] = _rgb("FFE3BA")
    # A single citrus leaf with a short stalk and a small folding plane.
    # UV panel covers .564m by .580m, so these radii stay circular in metres.
    shirt[((x - 0.284) / 0.145) ** 2 + ((y - 0.557) / 0.143) ** 2 < 1] = _rgb("FF941D")
    fill_polygon(
        shirt, (x, y), [(0.273, 0.681), (0.279, 0.753), (0.298, 0.745), (0.305, 0.696)], "588A3C"
    )
    fill_polygon(
        shirt,
        (x, y),
        [
            (0.286, 0.669),
            (0.313, 0.743),
            (0.364, 0.776),
            (0.447, 0.774),
            (0.416, 0.711),
            (0.364, 0.682),
        ],
        "85B737",
    )
    fill_polygon(
        shirt,
        (x, y),
        [(0.286, 0.669), (0.361, 0.705), (0.437, 0.769), (0.415, 0.711), (0.364, 0.682)],
        "70A539",
    )
    cream = "F4D7AC"
    fill_polygon(shirt, (x, y), [(0.337, 0.102), (0.687, 0.102), (0.687, 0.385), (0.337, 0.251)], cream)
    # Printed bars and two tiny handling marks on the lower margin.
    for left, width in [
        (0.374, 0.012),
        (0.397, 0.026),
        (0.440, 0.009),
        (0.462, 0.035),
        (0.513, 0.014),
        (0.546, 0.027),
        (0.588, 0.011),
        (0.613, 0.025),
    ]:
        shirt[(x > left) & (x < left + width) & (y > 0.144) & (y < 0.259)] = _rgb("433441")
    for left, width in [(0.071, 0.009), (0.088, 0.006), (0.103, 0.016), (0.130, 0.009)]:
        shirt[(x > left) & (x < left + width) & (y > 0.108) & (y < 0.147)] = _rgb("246679")
    shirt[(x > 0.067) & (x < 0.148) & (y > 0.084) & (y < 0.095)] = _rgb("246679")

    # A cart handle, a basket with six cutouts and two wheels. The ink is flush.
    grid = canvas(bag)
    bx, by = grid
    ink = "41333D"
    fill_polygon(
        bag,
        grid,
        [
            (0.16, 0.735),
            (0.29, 0.735),
            (0.322, 0.664),
            (0.798, 0.664),
            (0.744, 0.393),
            (0.365, 0.393),
            (0.249, 0.681),
            (0.16, 0.681),
        ],
        ink,
    )
    for y0 in [0.464, 0.556]:
        for x0 in [0.370, 0.484, 0.598]:
            fill_polygon(
                bag,
                grid,
                [(x0, y0), (x0 + 0.077, y0), (x0 + 0.084, y0 + 0.051), (x0 - 0.008, y0 + 0.051)],
                "E7C49F",
            )
    for center in [0.423, 0.699]:
        bag[((bx - center) / 0.043) ** 2 + ((by - 0.312) / 0.043) ** 2 < 1] = _rgb(ink)

    def chunk(tag, data):
        return (
            struct.pack(">I", len(data))
            + tag
            + data
            + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)
        )

    path = Path(texture_dir) / "shirt_package_print.png"
    path.parent.mkdir(parents=True, exist_ok=True)
    rows = b"".join(b"\x00" + row.tobytes() for row in raster)
    path.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">2I5B", w, h, 8, 2, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(rows, 9))
        + chunk(b"IEND", b"")
    )
    image = bpy.data.images.load(str(path), check_existing=False)
    # Blender's Godot importer may write this name verbatim to a Windows cache file.
    image.name = "NSM _ Shirt package print"
    image.pack()
    material = bpy.data.materials.new("NSM | Printed shirt and shopper")
    nodes = material.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.91
    tex = nodes.new("ShaderNodeTexImage")
    tex.image = image
    tex.extension = "EXTEND"
    material.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return material


def _solid(name, vertices, faces, material, parent):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def _loft(name, rings, material, root):
    width = len(rings[0])
    faces = [tuple(reversed(range(width)))]
    for layer in range(len(rings) - 1):
        lower, upper = layer * width, (layer + 1) * width
        for i in range(width):
            j = (i + 1) % width
            faces.append((lower + i, lower + j, upper + j, upper + i))
    faces.append(tuple(range((len(rings) - 1) * width, len(rings) * width)))
    return _solid(name, [v for ring in rings for v in ring], faces, material, root)


def _ink(obj, material, faces, map_uv):
    mesh = obj.data
    mesh.materials.append(material)
    uvs = mesh.uv_layers.new(name="Print")
    for face in faces:
        face.material_index = 1
        for index in face.loop_indices:
            vertex = mesh.vertices[mesh.loops[index].vertex_index]
            uvs.data[index].uv = map_uv(vertex.co)


def _pivot(obj, local_point):
    """Keep the garment in place and give the editable part a useful hinge."""
    point = Vector(local_point)
    obj.data.transform(Matrix.Translation(-point))
    obj.location += obj.rotation_euler.to_matrix() @ point


def _shirt(root, m, print_mat):
    rings = []
    for z, rx, ry, cut in [
        (0.488, 0.259, 0.135, 0.030),
        (0.502, 0.273, 0.150, 0.029),
        (0.955, 0.269, 0.152, 0.032),
        (1.014, 0.241, 0.131, 0.033),
        (1.056, 0.147, 0.069, 0.033),
    ]:
        rings.append(
            [
                (-rx + cut, -ry, z),
                (rx - cut, -ry, z),
                (rx, -ry + cut, z),
                (rx, ry - cut, z),
                (rx - cut, ry, z),
                (-rx + cut, ry, z),
                (-rx, ry - cut, z),
                (-rx, -ry + cut, z),
            ]
        )
    body = _loft("Torso | Folded citrus carton", rings, m["shirt"], root)
    front = [f for f in body.data.polygons if f.normal.y < -0.25]
    _ink(body, print_mat, front, lambda v: (((v.x + 0.282) / 0.564) * (2 / 3), (v.z - 0.485) / 0.580))
    _pivot(body, (0, 0, 0.49))

    # Crease each lapel at the same heights as the shoulder bevel. A single
    # flat tab joining the throat to the chest would cut through this roof.
    for center, label in [(-0.133, "Left"), (0.126, "Right")]:
        rings = []
        for shift, width, y, z in [
            (0, 0.090, -0.064, 1.070),
            (-0.010, 0.102, -0.113, 1.041),
            (-0.019, 0.110, -0.143, 1.014),
            (-0.034, 0.115, -0.165, 0.965),
        ]:
            x0, x1 = center + shift - width / 2, center + shift + width / 2
            rings.append(
                [(x0, y, z), (x1, y, z + 0.003), (x1, y + 0.003, z - 0.007), (x0, y + 0.003, z - 0.010)]
            )
        collar = _loft("Collar | " + label + " folded lapel", rings, m["cream"], root)
        _pivot(collar, (center, -0.064, 1.070))

    outline = [
        (-0.135, -0.155, 0.994),
        (0.110, -0.155, 0.994),
        (0.094, -0.161, 0.971),
        (0.014, -0.161, 0.971),
        (-0.023, -0.164, 0.936),
        (-0.051, -0.161, 0.965),
        (-0.135, -0.161, 0.965),
    ]
    placket = _loft(
        "Collar | Inner shirt placket",
        [[(x, y + 0.004, z) for x, y, z in outline], outline],
        m["cream"],
        root,
    )
    _pivot(placket, (0, -0.155, 0.994))


def _bag(root, m, print_mat):
    # Cross section includes recessed side gussets. A skew in x at the base lets
    # the lower corner clear the thigh when viewed from the aisle.
    w, h, d = 0.250, 0.265, 0.047
    cross = [(-0.5, -0.5), (0.5, -0.5), (0.455, 0.0), (0.5, 0.5), (-0.5, 0.5), (-0.455, 0.0)]
    rings = []
    for z, shift, scale in [(0.0, 0.030, 0.94), (0.016, 0.029, 1.0), (h, 0.0, 1.0)]:
        rings.append([(x * w * scale + shift, y * d, z) for x, y in cross])
    obj = _loft("Accessory | Folded paper shopper", rings, m["bag"], root)
    front = [f for f in obj.data.polygons if f.normal.y < -0.95]

    def uv(v):
        # Allow a print bleed at the very edges of the paper.
        return (
            (2 + min(0.999, max(0.001, (v.x - 0.030 * (1 - v.z / h)) / w + 0.5))) / 3,
            min(0.999, max(0.001, v.z / h)),
        )

    _ink(obj, print_mat, front, uv)
    obj.location = (0.191, -0.197, 0.449)
    obj.rotation_euler[2] = 0.135
    _pivot(obj, (0, 0, h))
    obj["replaceable_accessory"] = True

    # The strap folds over the shoulder and runs down the back, changing its
    # cross section orientation around the top. Both ends meet the shopper.
    path = [
        (0.111, -0.215, 0.702),
        (0.174, -0.160, 0.939),
        (0.194, -0.150, 1.006),
        (0.208, -0.113, 1.037),
        (0.218, -0.065, 1.052),
        (0.218, 0.027, 1.057),
        (0.213, 0.091, 1.053),
        (0.211, 0.140, 1.022),
        (0.216, 0.161, 0.982),
        (0.232, 0.163, 0.902),
        (0.271, 0.163, 0.792),
        (0.293, 0.137, 0.741),
        (0.296, 0.090, 0.718),
        (0.296, 0.015, 0.704),
        (0.292, -0.165, 0.695),
    ]
    path = [Vector(v) for v in path]
    rings = []
    for i, p in enumerate(path):
        tangent = (path[min(i + 1, len(path) - 1)] - path[max(0, i - 1)]).normalized()
        cross = Vector((1.0, 0.0, 0.0))
        cross = (cross - tangent * cross.dot(tangent)).normalized()
        normal = cross.cross(tangent).normalized()
        rings.append(
            [
                p + cross * u + normal * v
                for u, v in [(-0.022, -0.003), (0.022, -0.003), (0.022, 0.003), (-0.022, 0.003)]
            ]
        )
    strap = _loft("Accessory | Mustard shoulder webbing", rings, m["strap"], root)
    _pivot(strap, path[4])
    strap["replaceable_accessory"] = True


def build_outfit(root, materials, texture_dir):
    print_mat = _print_sheet(texture_dir)
    _shirt(root, materials, print_mat)
    _bag(root, materials, print_mat)
