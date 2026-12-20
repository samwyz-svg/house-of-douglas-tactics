import bpy, math, sys
from mathutils import Vector
G=sys.argv[sys.argv.index("--")+1]; OUTP=sys.argv[sys.argv.index("--")+2]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=G)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=64; sc.cycles.use_denoising=True
sc.render.resolution_x=1280; sc.render.resolution_y=720
w=bpy.data.worlds.new("w"); w.use_nodes=True; sc.world=w
bg=w.node_tree.nodes["Background"]; bg.inputs[0].default_value=(0.62,0.70,0.82,1); bg.inputs[1].default_value=1.0
bpy.ops.mesh.primitive_plane_add(size=80); g=bpy.context.object
gm=bpy.data.materials.new("g"); gm.use_nodes=True; gm.node_tree.nodes["Principled BSDF"].inputs[0].default_value=(0.36,0.27,0.15,1); g.data.materials.append(gm)
sun=bpy.data.objects.new("s",bpy.data.lights.new("s",'SUN')); sc.collection.objects.link(sun); sun.data.energy=4.0; sun.data.angle=math.radians(6)
sun.rotation_euler=(math.radians(50),0,math.radians(-40))
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam; cam.data.lens=50
arm=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
acts={a.name:a for a in bpy.data.actions}
arm.animation_data_create(); arm.animation_data.action=acts["Walk_Loop"]; sc.frame_set(12)
for tag,(loc,tgt,lens) in {"game":((0,-9.5,9.0),(0,0,0.8),50),"mid":((0,-4.5,3.2),(0,0,0.95),60)}.items():
    cam.data.lens=lens; cam.location=loc; cam.rotation_euler=(Vector(tgt)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=f"{OUTP}_{tag}.png"; bpy.ops.render.render(write_still=True)
