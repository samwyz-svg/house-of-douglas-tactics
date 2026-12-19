import bpy, bmesh, math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common import *
from mathutils import Vector

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
me, arm = load_base()

# ---- bone segments (rest pose, world)
def seg(n): return bone_world(arm, n)
FA = seg("forearm.L"); FAR = seg("forearm.R")
SH = {"L": seg("shin.L"), "R": seg("shin.R")}
def tpar(p, a, b):
    ab = b - a; return (p - a).dot(ab) / ab.length_squared
def at(a, b, t): return a + (b - a) * t
T_GATHER, T_BOOT = 0.42, 0.74
Z_BELT, Z_COLLAR, X_SEAM, T_SLEEVE = 1.14, 1.485, 0.17, 0.30

# ---- cut the stock mesh along clean planes so garment edges are straight
bm = bmesh.new(); bm.from_mesh(me.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.002)
def cut(co, no):
    g = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=g, dist=1e-5, plane_co=co, plane_no=no)
cut(Vector((0,0,Z_BELT)), Vector((0,0,1))); cut(Vector((0,0,Z_COLLAR)), Vector((0,0,1)))
for sx in (1, -1): cut(Vector((sx*X_SEAM,0,0)), Vector((1,0,0)))
for fa in (FA, FAR): cut(at(*fa, T_SLEEVE), fa[1]-fa[0])
for side in "LR":
    a, b = SH[side]
    for t in (T_GATHER, T_BOOT): cut(at(a, b, t), b - a)
bm.to_mesh(me.data); bm.free()
mw = me.matrix_world

def region(p):
    ax = abs(p.x)
    if p.z > Z_COLLAR: return "skin"
    if ax > X_SEAM and (p.z > 0.9 or ax > 0.25):
        fa = FA if p.x < 0 else FAR
        return "sleeves" if tpar(p, *fa) < T_SLEEVE else "skin"
    if p.z >= Z_BELT: return "vest"
    a, b = SH["L" if p.x < 0 else "R"]
    t = tpar(p, a, b)
    if t < T_GATHER: return "trousers"
    if t < T_BOOT: return "puttees"
    return "boots"
def face_region(f): return region(mw @ f.calc_center_median())

OFFSET = {"vest": 0.016, "sleeves": 0.012, "trousers": 0.030, "puttees": 0.012, "boots": 0.016}
def shell(name, reg):
    """Duplicate the body faces in `reg`, push them out along vertex normals."""
    bm = bmesh.new(); bm.from_mesh(me.data)
    bm.faces.ensure_lookup_table()
    drop = [f for f in bm.faces if face_region(f) != reg]
    bmesh.ops.delete(bm, geom=drop, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.verts.ensure_lookup_table()
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.002)
    bm.verts.ensure_lookup_table(); bm.normal_update()
    d = OFFSET[reg]
    for v in bm.verts:
        k = d
        if reg == "trousers":   # baggy through the thigh, gathered towards the knee
            p = mw @ v.co; a, b = SH["L" if p.x < 0 else "R"]
            t = max(0.0, min(T_GATHER, tpar(p, a, b)))
            k = d * (1.15 - 0.65 * t / T_GATHER)
        v.co += v.normal * k
    m2 = bpy.data.meshes.new(name); bm.to_mesh(m2); bm.free()
    ob = bpy.data.objects.new(name, m2); bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
    ob.modifiers.new("Smooth", "SUBSURF").levels = 1
    bpy.ops.object.modifier_apply(modifier="Smooth")
    return ob

# copy vertex groups + armature modifier by transferring weights from the body
def skin_like_body(ob):
    ob.parent = arm; ob.matrix_parent_inverse = arm.matrix_world.inverted()
    for vg in me.vertex_groups: ob.vertex_groups.new(name=vg.name)
    dt = ob.modifiers.new("DT", "DATA_TRANSFER")
    dt.object = me; dt.use_vert_data = True; dt.data_types_verts = {'VGROUP_WEIGHTS'}
    dt.vert_mapping = 'POLYINTERP_NEAREST'
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
    bpy.ops.object.modifier_apply(modifier="DT")
    bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
    bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    bpy.ops.object.shade_smooth()

COLORS = {"Skin": (0.45,0.30,0.22), "Vest": (0.19,0.21,0.24), "Sleeves": (0.60,0.53,0.40),
          "Trousers": (0.27,0.26,0.27), "Puttees": (0.42,0.38,0.27), "Boots": (0.15,0.085,0.05),
          "Hat": (0.28,0.25,0.17), "HatBand": (0.12,0.10,0.07), "Neckerchief": (0.42,0.07,0.05),
          "Leather": (0.38,0.24,0.11), "Brass": (0.55,0.42,0.16)}
def mat(name, rough=0.85, metal=0.0):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = COLORS[name] + (1,)
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    m.use_backface_culling = False
    return m
def set_mat(ob, name, **kw):
    ob.data.materials.clear(); ob.data.materials.append(mat(name, **kw))

parts = {}
for key, nm, mt in (("vest","Vest","Vest"),("sleeves","Sleeves","Sleeves"),("trousers","Trousers","Trousers"),
                    ("puttees","Puttees","Puttees"),("boots","Boots","Boots")):
    ob = shell(nm, key); skin_like_body(ob); set_mat(ob, mt); parts[nm] = ob
    print(nm, "tris", sum(len(p.vertices)-2 for p in ob.data.polygons))

# ---- keep only the skin that shows: head, neck, hands, lower forearms
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f in bm.faces if face_region(f) != "skin"], context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me.data); bm.free()
me.name = "Skin"; me.data.name = "Skin"; set_mat(me, "Skin", rough=0.7)
bpy.context.view_layer.objects.active = me; bpy.ops.object.select_all(action="DESELECT"); me.select_set(True)
me.modifiers.new("S", "SUBSURF").levels = 1
while me.modifiers[0].type != "SUBSURF": bpy.ops.object.modifier_move_up(modifier=me.modifiers[-1].name)
bpy.ops.object.modifier_apply(modifier="S")
bpy.ops.object.shade_smooth()
print("Skin tris", sum(len(p.vertices)-2 for p in me.data.polygons))

# split skin into Head (head + neck) and Hands (hands + bare forearms) so each gets its own detail level
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
hands_faces = [f for f in bm.faces if (mw @ f.calc_center_median()).z < Z_COLLAR - 0.02]
bmesh.ops.delete(bm, geom=hands_faces, context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
hm = bpy.data.meshes.new("Head"); bm.to_mesh(hm); bm.free()
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
keep_f = [f for f in bm.faces if (mw @ f.calc_center_median()).z >= Z_COLLAR - 0.02]
bmesh.ops.delete(bm, geom=keep_f, context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me.data); bm.free()
me.name = "Hands"; me.data.name = "Hands"
head_ob = bpy.data.objects.new("Head", hm); bpy.context.scene.collection.objects.link(head_ob)
head_ob.parent = arm; head_ob.matrix_parent_inverse = arm.matrix_world.inverted()
# vertex groups: copy from hands object via data transfer
for vg in me.vertex_groups: head_ob.vertex_groups.new(name=vg.name)
head_ob.modifiers.new("Armature", "ARMATURE").object = arm
set_mat(head_ob, "Skin", rough=0.7)
for o in (head_ob,):
    for p_ in o.data.polygons: p_.use_smooth = True
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head_sculpt.py")).read())
RATIO = {"Hands": 0.22, "Head": 0.9, "Sleeves": 0.6, "Trousers": 0.6, "Boots": 0.6, "Vest": 0.8, "Puttees": 0.8}
for nm, r in RATIO.items():
    ob = bpy.data.objects[nm]
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
    md = ob.modifiers.new("Dec", "DECIMATE"); md.ratio = r
    # decimate must run before the armature modifier
    while ob.modifiers[0].type != "DECIMATE": bpy.ops.object.modifier_move_up(modifier="Dec")
    bpy.ops.object.modifier_apply(modifier="Dec")
    print(nm, "after decimate", sum(len(p.vertices)-2 for p in ob.data.polygons))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "kit_items.py")).read())

exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "head_face.py")).read())
# ---- stats, render, export
tris = 0
for o in bpy.data.objects:
    if o.type == 'MESH':
        t = sum(len(p.vertices)-2 for p in o.data.polygons); tris += t
print("TOTAL tris", tris)
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "render_export.py")).read())
