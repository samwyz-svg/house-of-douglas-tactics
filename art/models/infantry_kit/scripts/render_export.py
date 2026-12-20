import math
# lights, camera, world
sc = bpy.context.scene
sc.view_settings.view_transform = 'Standard'
sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 24
sc.cycles.use_denoising = False
sc.render.resolution_x = 520; sc.render.resolution_y = 760
w = bpy.data.worlds.new("W"); w.use_nodes = True; sc.world = w
w.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.55, 0.55, 1)
w.node_tree.nodes["Background"].inputs[1].default_value = 0.55
sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", 'SUN')); sun.data.energy = 3.0
sun.rotation_euler = (math.radians(50), 0, math.radians(-35)); sc.collection.objects.link(sun)
cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); sc.collection.objects.link(cam)
cam.data.type = 'ORTHO'; cam.data.ortho_scale = 2.05; sc.camera = cam
def shot(name, az):
    r = 5.0; a = math.radians(az)
    cam.location = (r*math.sin(a), -r*math.cos(a), 0.92)
    cam.rotation_euler = (math.radians(90), 0, a)
    sc.render.filepath = os.path.join(OUT, name); bpy.ops.render.render(write_still=True)
for n, az in (("front.png", 0), ("side.png", 90), ("back.png", 180)): shot(n, az)
# close-ups of the face, hat hidden
for o in (bpy.data.objects.get("Hat"), bpy.data.objects.get("HatBand")): o.hide_render = True
cam.data.ortho_scale = 0.46; sc.render.resolution_x = 520; sc.render.resolution_y = 520
for n, az in (("face_front.png", 180), ("face_side.png", 90), ("face_34.png", 145)):
    r_ = 5.0; a_ = math.radians(az)
    cam.location = (r_*math.sin(a_), -r_*math.cos(a_), 1.65); cam.rotation_euler = (math.radians(90), 0, a_)
    sc.render.filepath = os.path.join(OUT, n); bpy.ops.render.render(write_still=True)
for o in (bpy.data.objects.get("Hat"), bpy.data.objects.get("HatBand")): o.hide_render = False
cam.data.ortho_scale = 2.05; sc.render.resolution_x = 520; sc.render.resolution_y = 760
sc.camera = None
for o in (sun, cam): bpy.data.objects.remove(o, do_unlink=True)
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "House_Douglas_Infantryman_Kit.glb"),
    export_format='GLB', export_yup=True, export_skins=True, export_apply=False, export_materials='EXPORT')
