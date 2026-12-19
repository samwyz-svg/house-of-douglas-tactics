import bpy, math, os
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath="out/House_Douglas_Infantryman_Kit.glb")
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
print([b.name for b in arm.pose.bones][:6])
def rot(n,ax,deg):
    pb=arm.pose.bones[n]; pb.rotation_mode='XYZ'; e=[0,0,0]; e["xyz".index(ax)]=math.radians(deg); pb.rotation_euler=e
rot("thigh.L","x",-60); rot("shin.L","x",70); rot("upper_arm.R","y",-50); rot("forearm.R","x",-70)
bpy.context.view_layer.update()
sc=bpy.context.scene; sc.view_settings.view_transform='Standard'
sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=16
sc.render.resolution_x=520; sc.render.resolution_y=760
w=bpy.data.worlds.new("W"); w.use_nodes=True; sc.world=w
w.node_tree.nodes["Background"].inputs[0].default_value=(0.55,0.55,0.55,1); w.node_tree.nodes["Background"].inputs[1].default_value=0.55
sun=bpy.data.objects.new("S",bpy.data.lights.new("S",'SUN')); sun.data.energy=3; sun.rotation_euler=(math.radians(50),0,math.radians(-35)); sc.collection.objects.link(sun)
cam=bpy.data.objects.new("C",bpy.data.cameras.new("C")); sc.collection.objects.link(cam); cam.data.type='ORTHO'; cam.data.ortho_scale=2.05; sc.camera=cam
# glTF import is Blender-Z-up facing +Y; view the front from +Y side at 35 degrees
a=math.radians(145); cam.location=(5*math.sin(a),-5*math.cos(a),0.92); cam.rotation_euler=(math.radians(90),0,a)
sc.render.filepath="out/posed.png"; bpy.ops.render.render(write_still=True)
