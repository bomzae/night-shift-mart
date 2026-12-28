import bpy, json
from mathutils import Vector
from pathlib import Path
from math import radians, tan
src = Path.cwd()
out = src/'artifacts/prompt14_17/blender'
data=json.loads((src/'.godot/appliance_contacts.json').read_text())
bpy.ops.wm.open_mainfile(filepath=str(src/'assets/products/appliances.blend'))
scene=bpy.context.scene
for ob in scene.objects: ob.hide_render=True
scene.world=bpy.data.worlds.new("Fill")
scene.world.node_tree.nodes.get("Background").inputs["Color"].default_value=(.28,.335,.475,1)
scene.render.engine='CYCLES'
scene.cycles.samples=4
scene.cycles.use_denoising=True
scene.cycles.max_bounces=2
scene.view_settings.view_transform='Khronos PBR Neutral'
scene.render.resolution_percentage=100
def light(loc,power,size):
    bpy.ops.object.light_add(type='AREA',location=loc)
    ob=bpy.context.object
    ob.data.energy=power
    ob.data.size=size
    ob.rotation_euler=(-ob.location).to_track_quat('-Z','Y').to_euler()
light((-1.5,-2,2.6),89,2)
light((2,-1,1),49,2)
light((0,2,3),118,3)
bpy.ops.object.camera_add()
cam=bpy.context.object
scene.camera=cam
for k,(meshes,pos,back,fov) in data.items():
    item=scene.objects[k]
    item.location=(0,0,0)
    item.hide_render=False
    from mathutils.bvhtree import BVHTree
    tree=BVHTree.FromPolygons([v.co for v in item.data.vertices], [p.vertices[:] for p in item.data.polygons])
    for first in [False, True]:
        # First-person gloves are scaled about the camera for projection only.
        if not first:
            values=[]
            for layer,_,points,_ in meshes:
                if layer: continue
                for point in points:
                    loc,n,idx,d=tree.find_nearest(Vector(point))
                    values.append(d if (Vector(point)-loc).dot(n)>0 else -d)
            print("CONTACT",k,"external nearest_signed_mm",round(min(values)*1000,3))
        objects=[]
        for layer,col,verts,idx in meshes:
            if first!=layer: continue
            geom=bpy.data.meshes.new('Glove')
            geom.from_pydata(verts, [], [idx[i:i+3][::-1] for i in range(0,len(idx),3)])
            mat=bpy.data.materials.new('Uniform')
            mat.diffuse_color=tuple((int(col[t:t+2],16)/255)**2.2 for t in (0,2,4))+(1,)
            mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=tuple((int(col[t:t+2],16)/255)**2.2 for t in (0,2,4))+(1,)
            geom.materials.append(mat)
            ob=bpy.data.objects.new('Hand',geom)
            scene.collection.objects.link(ob)
            objects.append(ob)
        cam.data.shift_y=0
        if first:
            cam.location=Vector(pos)
            cam.rotation_euler=(-Vector(back)).to_track_quat('-Z','Y').to_euler()
            cam.data.type='PERSP'
            cam.data.sensor_fit='VERTICAL'
            cam.data.lens=cam.data.sensor_height/(2*tan(radians(fov/2)))
            cam.data.shift_y=-.31
            scene.render.resolution_x=720
            scene.render.resolution_y=540
        else:
            cam.data.type='ORTHO'
            cam.location=(1.28,-2.41,.82)
            cam.rotation_euler=(-cam.location).to_track_quat('-Z','Y').to_euler()
            cam.data.ortho_scale=max(1.32,item.dimensions.x+.36)
            scene.render.resolution_x=720
            scene.render.resolution_y=540
        scene.render.filepath=str(out/(k+('_local' if first else '_contact')+'.png'))
        bpy.ops.render.render(write_still=True)
        for ob in objects: ob.hide_render=True
    item.hide_render=True
