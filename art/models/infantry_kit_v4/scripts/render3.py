import bpy, math
from mathutils import Vector
def render_views(outdir, prefix, views=("front","back","side","face","face34"), res=(600,800)):
    scn = bpy.context.scene
    scn.render.engine = 'BLENDER_WORKBENCH'
    scn.display.shading.light = 'STUDIO'; scn.display.shading.color_type = 'TEXTURE'
    scn.display.shading.show_object_outline = False; scn.display.shading.show_specular_highlight = False
    cam = bpy.data.objects.get('RCAM') or bpy.data.objects.new('RCAM', bpy.data.cameras.new('RCAM'))
    if cam.name not in scn.collection.objects: scn.collection.objects.link(cam)
    scn.camera = cam; cam.data.type = 'ORTHO'
    R = math.radians
    V = {"front": ((0, 4, 0.9), (R(90), 0, R(180)), 2.1), "back": ((0, -4, 0.9), (R(90), 0, 0), 2.1),
         "side": ((-4, 0, 0.9), (R(90), 0, R(-90)), 2.1),
         "face": ((0, 4, 1.62), (R(90), 0, R(180)), 0.5), "face34": ((-2.3, 3.3, 1.62), (R(90), 0, R(-145)), 0.5)}
    scn.render.resolution_x, scn.render.resolution_y = res
    for v in views:
        loc, rot, sc = V[v]; cam.location = loc; cam.rotation_euler = rot; cam.data.ortho_scale = sc
        scn.render.filepath = f"{outdir}/{prefix}_{v}.png"; bpy.ops.render.render(write_still=True)
