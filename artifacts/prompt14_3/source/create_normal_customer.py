"""Build the Direction B normal customer asset with Blender 5.3 bpy.

Run from the repository root:
  blender --background --python assets/characters/normal_customer/create_normal_customer.py
The generated mesh is intentionally visual-only; the existing Godot capsule remains authoritative.
"""
import bpy
import math
import os
from mathutils import Vector

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
ASSET_DIR = os.path.dirname(os.path.abspath(__file__))
RENDER_DIR = os.path.join(ROOT, "artifacts", "prompt14_3", "blender")
os.makedirs(RENDER_DIR, exist_ok=True)
os.makedirs(os.path.join(ASSET_DIR, "textures"), exist_ok=True)

# Palette sampled from the supplied Direction B concept, then simplified for the game.
COLORS = {
    "skin": (0.82, 0.40, 0.22, 1), "skin_light": (0.98, 0.58, 0.37, 1),
    "hair": (0.055, 0.014, 0.012, 1), "hair_light": (0.10, 0.032, 0.028, 1),
    "shirt": (0.045, 0.24, 0.30, 1), "shirt_light": (0.09, 0.34, 0.40, 1),
    "cream": (0.88, 0.76, 0.56, 1), "pants": (0.045, 0.07, 0.15, 1),
    "pants_light": (0.12, 0.17, 0.29, 1), "shoe": (0.11, 0.035, 0.04, 1),
    "sole": (0.83, 0.70, 0.49, 1), "orange": (0.86, 0.19, 0.012, 1),
    "leaf": (0.20, 0.43, 0.20, 1), "eye": (0.98, 0.94, 0.84, 1),
    "pupil": (0.025, 0.015, 0.024, 1), "mouth": (0.075, 0.018, 0.025, 1),
    "bag": (0.89, 0.76, 0.56, 1), "strap": (1.0, 0.57, 0.10, 1),
    "floor": (0.37, 0.40, 0.46, 1), "studio": (0.12, 0.15, 0.20, 1),
}

def mat(name, color, roughness=0.82):
    m = bpy.data.materials.new(name)
    m.diffuse_color = color
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = color
    bsdf.inputs["Roughness"].default_value = roughness
    return m

M = {name: mat("NSM | " + name.replace("_", " ").title(), color)
     for name, color in COLORS.items()}

def bevelled_box(name, location, dimensions, material, bevel=0.04, parent=None, segments=1):
    bpy.ops.mesh.primitive_cube_add(size=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel:
        mod = obj.modifiers.new("Broad cut corners", "BEVEL")
        mod.width = bevel
        mod.segments = segments
        mod.profile = 0.5
        mod.affect = 'EDGES'
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        weighted = obj.modifiers.new("Face weighted normals", "WEIGHTED_NORMAL")
        weighted.keep_sharp = True
        weighted.weight = 35
        bpy.ops.object.modifier_apply(modifier=weighted.name)
    obj.data.materials.append(material)
    for face in obj.data.polygons:
        face.use_smooth = False
    if parent:
        obj.parent = parent
    return obj

def ico(name, location, scale, material, subdivisions=1, parent=None):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdivisions, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    for face in obj.data.polygons: face.use_smooth = False
    if parent: obj.parent = parent
    return obj

def uv_sphere(name, location, scale, material, segments=12, rings=8, parent=None):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=1, location=location)
    obj = bpy.context.object
    obj.name = name
    obj.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    for face in obj.data.polygons: face.use_smooth = False
    if parent: obj.parent = parent
    return obj

def cylinder_between(name, start, end, radius_start, radius_end, material, vertices=9, bevel=0.008, parent=None):
    a, b = Vector(start), Vector(end)
    direction = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=vertices, radius1=radius_start, radius2=radius_end,
                                    depth=direction.length, location=(a+b)*0.5)
    obj = bpy.context.object
    obj.name = name
    obj.rotation_mode = 'QUATERNION'
    obj.rotation_quaternion = direction.to_track_quat('Z', 'Y')
    obj.data.materials.append(material)
    for face in obj.data.polygons: face.use_smooth = False
    if bevel:
        mod = obj.modifiers.new("Soft toy edges", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
        norm = obj.modifiers.new("Weighted normals", "WEIGHTED_NORMAL")
        bpy.ops.object.modifier_apply(modifier=norm.name)
    if parent: obj.parent = parent
    return obj

def flat_prism(name, points_xz, y_front, y_back, material, parent=None):
    """Extrude a designed planar polygon between two front/back Y planes."""
    count = len(points_xz)
    verts = [(x, y_front, z) for x, z in points_xz] + [(x, y_back, z) for x, z in points_xz]
    faces = [tuple(range(count)), tuple(range(count, count*2))]
    for i in range(count): faces.append((i, (i+1)%count, (i+1)%count+count, i+count))
    mesh = bpy.data.meshes.new(name + " Mesh")
    mesh.from_pydata(verts, [], faces)
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if parent: obj.parent = parent
    return obj

def polygon_face(name, points_xz, y, material, parent=None):
    mesh = bpy.data.meshes.new(name + " Surface")
    mesh.from_pydata([(x,y,z) for x,z in points_xz], [], [tuple(range(len(points_xz)))])
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    if parent: obj.parent = parent
    return obj

def create_shirt_art():
    """Create a small packed print texture, not raised graphic geometry."""
    size = 512
    teal = COLORS["shirt"]
    px = [0.0] * (size * size * 4)
    def put(x, y, color):
        i = (y * size + x) * 4
        px[i:i+4] = color
    def polygon(points, color):
        minx=max(0,int(min(p[0] for p in points))); maxx=min(size-1,int(max(p[0] for p in points)))
        miny=max(0,int(min(p[1] for p in points))); maxy=min(size-1,int(max(p[1] for p in points)))
        for y in range(miny,maxy+1):
            for x in range(minx,maxx+1):
                inside=False
                for i in range(len(points)):
                    x1,y1=points[i]; x2,y2=points[(i+1)%len(points)]
                    if (y1>y)!=(y2>y) and x < (x2-x1)*(y-y1)/(y2-y1+1e-9)+x1: inside=not inside
                if inside: put(x,y,color)
    def rect(x1,y1,x2,y2,color):
        for y in range(max(0,y1),min(size,y2)):
            for x in range(max(0,x1),min(size,x2)): put(x,y,color)
    for y in range(size):
        for x in range(size): put(x,y,teal)
    # Cream diagonal package stripe, rising toward the wearer’s right.
    for x in range(size):
        center = 118 + int(x * 0.52)
        for y in range(max(0,center-17),min(size,center+17)): put(x,y,COLORS["cream"])
    # Orange fruit mark with two simple green leaves.
    for y in range(280,426):
        for x in range(66,212):
            if ((x-139)/72)**2 + ((y-349)/72)**2 <= 1: put(x,y,COLORS["orange"])
    polygon([(139,406),(154,459),(198,447),(187,413),(160,399)], COLORS["leaf"])
    polygon([(150,424),(127,461),(101,452),(119,420)], (0.32,0.57,0.24,1))
    # Printed stock label and barcode graphic.
    rect(44,52,203,148,COLORS["cream"])
    for x,w in [(57,5),(68,9),(83,4),(95,11),(113,5),(125,8),(141,4),(152,10),(170,5),(183,8)]:
        rect(x,69,x+w,132,COLORS["pupil"])
    image=bpy.data.images.new("NSM | Shirt package print", width=size, height=size, alpha=True)
    image.pixels.foreach_set(px)
    image.filepath_raw=os.path.join(ASSET_DIR,"textures","shirt_package_print.png")
    image.file_format='PNG'
    image.save()
    image.pack()
    material=bpy.data.materials.new("NSM | Printed shirt panel")
    material.diffuse_color=COLORS["shirt"]
    nodes=material.node_tree.nodes; nodes.clear()
    out=nodes.new("ShaderNodeOutputMaterial")
    bsdf=nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Roughness"].default_value=.9
    tex=nodes.new("ShaderNodeTexImage"); tex.image=image
    uv=nodes.new("ShaderNodeTexCoord")
    material.node_tree.links.new(uv.outputs["UV"],tex.inputs["Vector"])
    material.node_tree.links.new(tex.outputs["Color"],bsdf.inputs["Base Color"])
    material.node_tree.links.new(bsdf.outputs["BSDF"],out.inputs["Surface"])
    return material

def create_character():
    bpy.ops.object.empty_add(type='PLAIN_AXES', location=(0,0,0))
    root=bpy.context.object; root.name="NormalCustomer_DirectionB"
    root.scale=(.78,.95,.95)
    root["asset_role"]="normal_customer_visual_only"
    root["gameplay_height_m"] = 1.65
    root["front_axis"]="-Y in Blender; verify Godot GLB orientation"

    shirt_print=create_shirt_art()
    # Lower body and oversized shoes. Legs are continuous low-poly tapered forms.
    for side,label in [(-1,"L"),(1,"R")]:
        x=side*.145
        bevelled_box(label+" Sole",(x,-.035,.055),(.30,.39,.11),M["sole"],.045,root,2)
        bevelled_box(label+" Shoe",(x,-.055,.175),(.29,.38,.22),M["shoe"],.065,root,2)
        # small surface patch on the shoe vamp
        cylinder_between(label+" Leg",(x,.015,.28),(x*1.08,.005,.62),.102,.125,M["pants"],10,.018,root)
        # Wide cuffs read as trouser hems, not segmented knee armor.
        cylinder_between(label+" Trouser Hem",(x,.008,.30),(x,.008,.37),.115,.124,M["pants_light"],10,.012,root)

    # Solid package torso with a narrow flat UV printed front surface.
    torso=bevelled_box("Torso | Teal package",(0,0,.83),(.51,.34,.56),M["shirt"],.075,root,2)
    # Panel fits within the bevelled front face. It is a zero-thickness UV surface.
    verts=[(-.178,-.171,.57),(.178,-.171,.57),(.178,-.171,1.09),(-.178,-.171,1.09)]
    mesh=bpy.data.meshes.new("Printed front panel Mesh")
    mesh.from_pydata(verts,[],[(0,1,2,3)])
    uv_layer=mesh.uv_layers.new(name="UVMap")
    uv_by_vertex={0:(0,0),1:(1,0),2:(1,1),3:(0,1)}
    for poly in mesh.polygons:
        for loop_idx in poly.loop_indices: uv_layer.data[loop_idx].uv=uv_by_vertex[mesh.loops[loop_idx].vertex_index]
    mesh.materials.append(shirt_print); mesh.update()
    panel=bpy.data.objects.new("Torso | Printed package artwork",mesh); bpy.context.collection.objects.link(panel); panel.parent=root

    # Folded cream collar, as low flat fabric panels at the neckline.
    polygon_face("Collar | Left folded lapel",[(-.17,1.105),(-.015,1.075),(-.075,.985),(-.20,1.035)],-.178,M["cream"],root)
    polygon_face("Collar | Right folded lapel",[(.17,1.105),(.015,1.075),(.075,.985),(.20,1.035)],-.178,M["cream"],root)
    bevelled_box("Neck",(0,0,1.095),(.18,.18,.12),M["skin"],.035,root,1)

    # Short sleeves blend into chunky forearms and simple faceted hands.
    for side,label in [(-1,"L"),(1,"R")]:
        cylinder_between(label+" Sleeve",(side*.205,.0,1.00),(side*.29,-.015,.755),.125,.105,M["shirt_light"],10,.022,root)
        cylinder_between(label+" Cuff",(side*.29,-.015,.755),(side*.30,-.02,.705),.108,.105,M["cream"],10,.01,root)
        cylinder_between(label+" Forearm",(side*.30,-.02,.705),(side*.315,-.045,.565),.093,.088,M["skin"],9,.012,root)
        ico(label+" Hand",(side*.315,-.06,.535),(.092,.095,.09),M["skin_light"],1,root)

    # Broad chamfered head with tapered lower jaw built as a low-poly ring mesh.
    levels=[(1.105,.205,.185),(1.16,.255,.215),(1.48,.275,.225),(1.565,.235,.195)]
    ring=[]
    for z,rx,ry in levels:
        ring.append([(-rx+rx*.24,-ry,z),(rx-rx*.24,-ry,z),(rx,-ry+ry*.24,z),(rx,ry-ry*.24,z),
                     (rx-rx*.24,ry,z),(-rx+rx*.24,ry,z),(-rx,ry-ry*.24,z),(-rx,-ry+ry*.24,z)])
    verts=[v for r in ring for v in r]; faces=[]
    faces.append(tuple(reversed(range(8))))
    for k in range(len(levels)-1):
        for i in range(8): faces.append((k*8+i,k*8+(i+1)%8,(k+1)*8+(i+1)%8,(k+1)*8+i))
    faces.append(tuple(range((len(levels)-1)*8,len(levels)*8)))
    head_mesh=bpy.data.meshes.new("Head | Faceted silhouette Mesh"); head_mesh.from_pydata(verts,[],faces); head_mesh.materials.append(M["skin"]); head_mesh.update()
    head=bpy.data.objects.new("Head | Faceted cheeks and jaw",head_mesh); bpy.context.collection.objects.link(head); head.parent=root
    for p in head_mesh.polygons: p.use_smooth=False
    # Ears are squat, softly cut forms tucked into the head silhouette.
    for side,label in [(-1,"L"),(1,"R")]:
        ico(label+" Ear",(side*.274,0,1.345),(.105,.12,.14),M["skin"],1,root)

    # Full crown cap with rounded-poly mass, side locks and a swept asymmetrical fringe.
    ico("Hair | Crown mass",(0,.008,1.535),(.322,.255,.19),M["hair"],2,root)
    ico("Hair | Back volume",(0,.115,1.445),(.292,.205,.205),M["hair"],1,root)
    ico("Hair | Left side volume",(-.238,.012,1.405),(.115,.205,.205),M["hair"],1,root)
    ico("Hair | Right side volume",(.238,.012,1.415),(.12,.205,.21),M["hair"],1,root)
    # Deep, swept front silhouette (one irregular polygon, not a hair band).
    fringe=[(-.29,1.48),(-.26,1.555),(-.12,1.60),(.075,1.59),(.255,1.545),(.305,1.48),
            (.22,1.455),(.13,1.47),(.045,1.435),(-.055,1.465),(-.17,1.425),(-.235,1.415)]
    flat_prism("Hair | Swept fringe",fringe,-.235,-.065,M["hair"],root)
    # Angular sideburns merge into side volumes while keeping ears readable.
    flat_prism("Hair | Left sideburn",[(-.286,1.47),(-.235,1.49),(-.235,1.29),(-.29,1.315)],-.172,-.06,M["hair_light"],root)
    flat_prism("Hair | Right sideburn",[(.235,1.49),(.286,1.47),(.29,1.315),(.235,1.29)],-.172,-.06,M["hair"],root)

    # Eyes are shallow, faceted octagonal insets. Their front faces sit close to skin.
    def eye_disc(name,cx,z,w,h,y_front,y_back,material):
        bevel=0.22
        pts=[(cx-w*(.5-bevel),z-h*.5),(cx+w*(.5-bevel),z-h*.5),(cx+w*.5,z-h*(.5-bevel)),
             (cx+w*.5,z+h*(.5-bevel)),(cx+w*(.5-bevel),z+h*.5),(cx-w*(.5-bevel),z+h*.5),
             (cx-w*.5,z+h*(.5-bevel)),(cx-w*.5,z-h*(.5-bevel))]
        obj=flat_prism(name,pts,y_front,y_back,material,root)
        mod=obj.modifiers.new("Tiny softened eye rim","BEVEL"); mod.width=.006; mod.segments=1
        bpy.context.view_layer.objects.active=obj; bpy.ops.object.modifier_apply(modifier=mod.name)
        return obj
    for side,label in [(-1,"L"),(1,"R")]:
        cx=side*.112
        eye_disc(label+" Eye | warm ivory octagon",cx,1.375,.175,.19,-.251,-.225,M["eye"])
        eye_disc(label+" Eye | dark inset",cx,1.374,.095,.112,-.260,-.248,M["pupil"])
        ico(label+" Eye | glint",(cx-.018,-.266,1.408),(.014,.008,.018),M["eye"],1,root)
    # Small faceted nose, close to the face; a simple open smile below.
    ico("Nose | small faceted",(0,-.253,1.315),(.057,.052,.046),M["orange"],1,root)
    mouth_pts=[(-.065,1.245),(-.045,1.225),(0,1.217),(.045,1.225),(.065,1.245),(.047,1.254),(-.047,1.254)]
    polygon_face("Mouth | friendly open smile",mouth_pts,-.232,M["mouth"],root)
    # Lower lip color panel nested inside mouth for a warm expression.
    polygon_face("Mouth | warm lower lip",[(-.038,1.232),(0,1.225),(.038,1.232),(.025,1.238),(-.025,1.238)],-.233,M["skin_light"],root)

    # Optional package-cart shopping bag and shoulder strap are replaceable accessories.
    bag=bevelled_box("Accessory | paper shopping bag",(.205,-.235,.735),(.225,.115,.255),M["bag"],.022,root,1)
    bag["replaceable_accessory"]=True
    # Curved orange strap on the front, deliberately slim and surface-like.
    curve=bpy.data.curves.new("Accessory | shoulder strap curve","CURVE"); curve.dimensions='3D'; curve.bevel_depth=.014; curve.bevel_resolution=2
    spline=curve.splines.new('BEZIER'); spline.bezier_points.add(2)
    for p,co in zip(spline.bezier_points,[(.13,-.184,1.10),(.19,-.208,.98),(.20,-.275,.86)]):
        p.co=co; p.handle_left_type='AUTO'; p.handle_right_type='AUTO'
    strap=bpy.data.objects.new("Accessory | shoulder strap",curve); bpy.context.collection.objects.link(strap); strap.parent=root; curve.materials.append(M["strap"]); strap["replaceable_accessory"]=True
    # Bag front uses a tiny low-relief shopping basket mark, not text.
    polygon_face("Bag | basket rim",[(.151,.786),(.254,.786),(.251,.777),(.154,.777)],-.296,M["pupil"],root)
    for bx in [.158,.181,.204,.227,.250]:
        polygon_face("Bag | basket weave",[(bx,.773),(bx+.007,.773),(bx+.021,.728),(bx+.014,.728)],-.296,M["pupil"],root)
    polygon_face("Bag | basket base",[(.171,.724),(.238,.724),(.235,.715),(.174,.715)],-.296,M["pupil"],root)
    for bx in [.18,.228]: ico("Bag | basket wheel",(bx,-.299,.703),(.012,.006,.012),M["pupil"],1,root)
    # Two shoe lace marks are simple inset-color surfaces.
    for side in [-1,1]:
        polygon_face("Shoe | lace accent",[(side*.15-.045,.205),(side*.15+.045,.205),(side*.15+.055,.22),(side*.15-.035,.22)],-.257,M["sole"],root)

    # Place all visual parts under a clean root origin and assign asset metadata.
    for obj in list(bpy.context.scene.objects):
        if obj != root and obj.parent == root:
            obj["visual_only"] = True
            if obj.type == 'MESH': obj["no_gameplay_collider"] = True
    return root

def aim(obj, point):
    obj.rotation_euler=(Vector(point)-obj.location).to_track_quat('-Z','Y').to_euler()

def setup_studio():
    # Keep all preview-only objects in a separate collection excluded from GLB export.
    studio=bpy.data.collections.new("STUDIO_ONLY | preview lighting and cameras")
    bpy.context.scene.collection.children.link(studio)
    def move_to_studio(obj):
        for c in list(obj.users_collection): c.objects.unlink(obj)
        studio.objects.link(obj)
    floor_mat=mat("Studio | soft slate",COLORS["floor"])
    bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.012)); floor=bpy.context.object; floor.name="STUDIO ONLY | floor"; floor.data.materials.append(floor_mat); move_to_studio(floor)
    world=bpy.data.worlds.new("Studio | neutral charcoal") if not bpy.data.worlds else bpy.data.worlds[0]
    bpy.context.scene.world=world; world.node_tree.nodes["Background"].inputs["Color"].default_value=(*COLORS["studio"][:3],1); world.node_tree.nodes["Background"].inputs["Strength"].default_value=.55
    def area(name,loc,power,size,color,point):
        data=bpy.data.lights.new(name,'AREA'); data.energy=power; data.shape='DISK'; data.size=size; data.color=color[:3]
        obj=bpy.data.objects.new(name,data); studio.objects.link(obj); obj.location=loc; aim(obj,point)
    area("Studio | key softbox",(-3.2,-4.0,4.2),450,3.0,(1.0,.84,.70),(0,0,.9))
    area("Studio | fill",(3.0,-2.8,2.6),260,2.6,(.68,.82,1.0),(0,0,.9))
    area("Studio | hair rim",(0,2.5,3.4),380,2.2,(1.0,.73,.48),(0,0,1.0))
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=16
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1000; scene.render.resolution_y=1000; scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'; scene.render.image_settings.color_mode='RGBA'
    scene.view_settings.view_transform='AgX'
    scene.render.film_transparent=False
    return studio

def render_views(root, studio):
    scene=bpy.context.scene
    camera_data=bpy.data.cameras.new("Studio | orthographic camera")
    camera=bpy.data.objects.new("STUDIO ONLY | camera",camera_data); studio.objects.link(camera)
    camera.data.type='ORTHO'; camera.data.ortho_scale=2.05; camera.data.lens=55; scene.camera=camera
    views={
        "front":((0,-4.4,1.02),(0,0,.84),2.0),
        "three_quarter":((3.2,-4.2,2.2),(0,0,.86),2.0),
        "side":((4.4,0,.98),(0,0,.84),2.0),
        "rear":((0,4.4,1.02),(0,0,.84),2.0),
        "face_detail":((0,-2.35,1.45),(0,0,1.35),.78),
        "full_body":((2.8,-4.8,2.3),(0,0,.84),2.05),
    }
    for label,(loc,target,scale) in views.items():
        camera.location=loc; aim(camera,target); camera.data.ortho_scale=scale
        scene.render.filepath=os.path.join(RENDER_DIR,"customer_"+label+".png")
        bpy.ops.render.render(write_still=True)

def save_and_export(root, studio):
    scene=bpy.context.scene
    # Save a readily editable source with cameras, lights and render setup.
    blend_path=os.path.join(ASSET_DIR,"normal_customer.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)
    # Export the character collection only. Studio objects and floor are excluded.
    bpy.ops.object.select_all(action='DESELECT')
    export_objects=[root]+[o for o in bpy.context.scene.objects if o.parent==root]
    for obj in export_objects: obj.select_set(True)
    bpy.context.view_layer.objects.active=root
    glb_path=os.path.join(ASSET_DIR,"normal_customer.glb")
    bpy.ops.export_scene.gltf(filepath=glb_path, export_format='GLB', use_selection=True,
                              export_apply=True, export_animations=False, export_yup=True,
                              export_materials='EXPORT', export_image_format='AUTO',
                              export_extras=True, export_cameras=False, export_lights=False)
    print("ASSET_OUTPUT",blend_path,glb_path,sep=" | ")

def main():
    bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
    for datablocks in (bpy.data.meshes,bpy.data.curves,bpy.data.cameras,bpy.data.lights):
        for block in list(datablocks):
            if block.users==0: datablocks.remove(block)
    scene=bpy.context.scene
    scene.unit_settings.system='METRIC'; scene.unit_settings.scale_length=1.0
    # Character root and every character part live in a dedicated collection.
    character_collection=bpy.data.collections.new("CHARACTER | Normal Customer Direction B")
    scene.collection.children.link(character_collection)
    root=create_character()
    for obj in list(scene.objects):
        if obj==root or obj.parent==root:
            for coll in list(obj.users_collection): coll.objects.unlink(obj)
            character_collection.objects.link(obj)
    studio=setup_studio()
    render_views(root,studio)
    save_and_export(root,studio)

if __name__ == "__main__": main()
