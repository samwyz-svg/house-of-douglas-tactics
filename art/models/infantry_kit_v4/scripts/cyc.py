import bpy, math, sys, time
from mathutils import Vector
G=sys.argv[sys.argv.index("--")+1]; OUTP=sys.argv[sys.argv.index("--")+2]
views=sys.argv[sys.argv.index("--")+3].split(",")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=G)
sc=bpy.context.scene; sc.render.engine='CYCLES'; sc.cycles.device='CPU'; sc.cycles.samples=48; sc.cycles.use_denoising=True
sc.render.resolution_x=480; sc.render.resolution_y=640
w=bpy.data.worlds.new("w"); w.use_nodes=True; sc.world=w
bg=w.node_tree.nodes["Background"]; bg.inputs[0].default_value=(0.55,0.62,0.72,1); bg.inputs[1].default_value=0.9
bpy.ops.mesh.primitive_plane_add(size=40); g=bpy.context.object
gm=bpy.data.materials.new("g"); gm.diffuse_color=(0.45,0.36,0.24,1); gm.use_nodes=True; gm.node_tree.nodes["Principled BSDF"].inputs[0].default_value=(0.30,0.22,0.13,1); g.data.materials.append(gm)
sun=bpy.data.objects.new("s",bpy.data.lights.new("s",'SUN')); sc.collection.objects.link(sun); sun.data.energy=3.5; sun.data.angle=math.radians(8)
sun.rotation_euler=(math.radians(52),0,math.radians(-35))
cam=bpy.data.objects.new("c",bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera=cam
cam.data.lens=85
P={"torso":(0.0,1.5,1.2),"thigh":(0.0,1.5,0.8),"front":(0,5.0,1.0),"side":(-5.0,0,1.0),"back":(0,-5.0,1.0),"face":(1.0,1.6,1.62)}
for v in views:
    if v=="face": loc=Vector((0.55,1.5,1.62)); tgt=Vector((0,0,1.62)); cam.data.lens=85
    elif v in ("torso","thigh"): loc=Vector(P[v]); tgt=Vector((0,0,P[v][2])); cam.data.lens=85
    else: loc=Vector(P[v]); tgt=Vector((0,0,0.95)); cam.data.lens=85
    cam.location=loc; cam.rotation_euler=(tgt-loc).to_track_quat('-Z','Y').to_euler()
    sc.render.filepath=f"{OUTP}_{v}.png"; t=time.time(); bpy.ops.render.render(write_still=True); print("RENDER",v,round(time.time()-t,1),"s")
