import bpy, bmesh, math, os
from mathutils import Vector, Matrix

PACK = "/home/claude/anim_dl/ubc/Universal Base Characters[Standard]/Base Characters/"

def sm(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3 - 2 * t)

def slim_body(me, torso=0.12, depth=0.08, arm=0.20, leg=0.07):
    """Take the bodybuilder look off the Quaternius Superhero body (T-pose, original units).
    Torso narrows, arms and legs thin out radially about their own axes. Head is untouched."""
    for v in me.data.vertices:
        x, y, z = v.co
        ax = abs(x)
        band = 1.0 - sm(0.12, 0.25, abs(z - 1.456))        # 1 near the arm line
        wa = sm(0.14, 0.24, ax) * band                      # arm weight
        tz = sm(0.95, 1.2, z) * (1.0 - sm(1.5, 1.6, z))     # torso height weight
        tw = tz * (1.0 - wa)
        x *= 1.0 - torso * tw
        y = 0.04 + (y - 0.04) * (1.0 - depth * tw)
        k = 1.0 - arm * wa * sm(0.17, 0.30, ax)
        z = 1.456 + (z - 1.456) * k
        y = 0.068 + (y - 0.068) * k
        if z < 0.97:
            for sgn in (1, -1):
                if x * sgn > 0:
                    cx = 0.114 * sgn * (0.85 + 0.15 * sm(0.1, 0.9, z))
                    kk = 1.0 - leg * sm(0.3, 0.95, z)
                    x = cx + (x - cx) * kk
        v.co = (x, y, z)
    me.data.update()

def load_base2(height=1.75, slim=True):
    """Import the Superhero male, slim it, scale to `height`, turn to face +Y, feet on z=0, apply transforms."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=PACK + "Godot - UE/Superhero_Male_FullBody.gltf")
    bpy.data.objects.remove(bpy.data.objects['Icosphere'], do_unlink=True)
    me = bpy.data.objects['SuperHero_Male']; arm = bpy.data.objects['Armature']
    eyes = bpy.data.objects['Eyes']; brows = bpy.data.objects['Eyebrows']
    if slim: slim_body(me)
    zs = [v.co.z for v in me.data.vertices]
    s = height / (max(zs) - min(zs)); zmin = min(zs)
    objs = (me, eyes, brows, arm)
    for o in (me, eyes, brows):
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
    M = Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Scale(s, 4) @ Matrix.Translation((0, 0, -zmin))
    for o in objs: o.matrix_world = M @ o.matrix_world
    bpy.context.view_layer.update()
    for o in objs:
        bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    for o in (me, eyes, brows):
        o.parent = arm; o.parent_type = 'OBJECT'
        o.matrix_parent_inverse = arm.matrix_world.inverted()
    return me, arm, eyes, brows

def bone_world(arm, name):
    b = arm.data.bones[name]
    return arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local
