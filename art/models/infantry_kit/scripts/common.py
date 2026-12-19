import bpy, bmesh, math
from mathutils import Vector, Matrix

def load_base(path="source/male_base_mesh.glb", height=1.75):
    """Import stock mesh, stand it up facing +Y (Blender), scale to `height`, feet on z=0, apply transforms."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=path)
    bpy.data.objects.remove(bpy.data.objects['Icosphere'], do_unlink=True)
    me = bpy.data.objects['mesh']; arm = bpy.data.objects['metarig']
    ws = [me.matrix_world @ v.co for v in me.data.vertices]
    h = max(w.z for w in ws) - min(w.z for w in ws)
    s = height / h
    # unparent, orient, scale, ground, apply
    bpy.ops.object.select_all(action='DESELECT')
    me.select_set(True); bpy.context.view_layer.objects.active = me
    bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    for o in (me, arm):
        o.matrix_world = Matrix.Rotation(math.pi/2, 4, 'Z') @ Matrix.Scale(s, 4) @ o.matrix_world
    bpy.context.view_layer.update()
    zmin = min((me.matrix_world @ v.co).z for v in me.data.vertices)
    for o in (me, arm):
        o.matrix_world = Matrix.Translation((0, 0, -zmin)) @ o.matrix_world
    bpy.context.view_layer.update()
    for o in (me, arm):
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    me.parent = arm; me.parent_type = 'OBJECT'
    me.matrix_parent_inverse = arm.matrix_world.inverted()
    return me, arm

def bone_world(arm, name):
    b = arm.data.bones[name]
    return arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local
