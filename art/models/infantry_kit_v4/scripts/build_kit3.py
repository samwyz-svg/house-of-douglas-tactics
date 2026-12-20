import bpy, bmesh, math, sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from common2 import *
from mathutils import Vector

OUT = sys.argv[1] if len(sys.argv) > 1 else "out"
os.makedirs(OUT, exist_ok=True)
me, arm, eyes_ob, brows_ob = load_base2()
skin_mat = me.data.materials[0]

def seg(n): return bone_world(arm, n)
FA = seg("lowerarm_l"); FAR = seg("lowerarm_r")
SH = {"L": seg("calf_l"), "R": seg("calf_r")}
def tpar(p, a, b):
    ab = b - a; return (p - a).dot(ab) / ab.length_squared
def at(a, b, t): return a + (b - a) * t
T_GATHER, T_BOOT = 0.42, 0.74
Z_HEM = 0.90
Z_BELT, Z_COLLAR, X_SEAM, T_SLEEVE, ARM_Z, X_NECK = 1.11, 1.47, 0.20, 0.88, 1.408, 0.12

# ---- cut the body along clean planes so garment edges are straight
bm = bmesh.new(); bm.from_mesh(me.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.001)
def cut(co, no):
    g = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=g, dist=1e-5, plane_co=co, plane_no=no)
cut(Vector((0,0,Z_BELT)), Vector((0,0,1))); cut(Vector((0,0,Z_HEM)), Vector((0,0,1))); cut(Vector((0,0,Z_COLLAR)), Vector((0,0,1)))
for sx in (1, -1): cut(Vector((sx*X_SEAM,0,0)), Vector((1,0,0)))
for fa in (FA, FAR): cut(at(*fa, T_SLEEVE), fa[1]-fa[0])
for side in "LR":
    a, b = SH[side]
    for t in (T_GATHER, T_BOOT): cut(at(a, b, t), b - a)
bm.to_mesh(me.data); bm.free()
mw = me.matrix_world

def regions(p):
    ax = abs(p.x)
    if p.z > Z_COLLAR and ax < X_NECK: return ["skin"]
    if ax > X_SEAM and abs(p.z - ARM_Z) < 0.17:
        fa = FA if p.x < 0 else FAR
        return ["sleeves"] if tpar(p, *fa) < T_SLEEVE else ["skin"]
    out = []
    if p.z >= Z_HEM: out.append("vest")
    if p.z < Z_BELT:
        a, b = SH["L" if p.x < 0 else "R"]
        t = tpar(p, a, b)
        out.append("trousers" if t < T_GATHER else ("puttees" if t < T_BOOT else "boots"))
    return out
def region(p): return regions(p)[0]
def face_region(f): return region(mw @ f.calc_center_median())
def sm01(x):
    x = max(0.0, min(1.0, x)); return x * x * (3 - 2 * x)

SMOOTH = {"vest": 12, "sleeves": 6, "trousers": 10, "puttees": 4, "boots": 18}
OFFSET = {"vest": 0.024, "sleeves": 0.020, "trousers": 0.035, "puttees": 0.014, "boots": 0.016}
def shell(name, reg):
    bm = bmesh.new(); bm.from_mesh(me.data)
    bm.faces.ensure_lookup_table()
    drop = [f for f in bm.faces if reg not in regions(mw @ f.calc_center_median())]
    bmesh.ops.delete(bm, geom=drop, context='FACES')
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
    bm.verts.ensure_lookup_table()
    bmesh.ops.remove_doubles(bm, verts=bm.verts[:], dist=0.002)
    bm.verts.ensure_lookup_table()
    # relax the muscle and toe relief of the body underneath; pin the cut edges so garment borders stay straight
    pinned = {v for v in bm.verts if any(e.is_boundary for e in v.link_edges)}
    for _ in range(SMOOTH[reg]):
        newp = {}
        for v in bm.verts:
            if v in pinned or not v.link_edges: continue
            avg = sum((e.other_vert(v).co for e in v.link_edges), Vector()) / len(v.link_edges)
            newp[v] = v.co.lerp(avg, 0.5)
        for v, p in newp.items(): v.co = p
    bm.normal_update()
    d = OFFSET[reg]
    for v in bm.verts:
        p = mw @ v.co; k = d
        sgn = 1 if p.x > 0 else -1
        if reg == "vest":
            k = 0.024
            if p.z < Z_BELT: k += 0.040 * sm01((Z_BELT - p.z) / (Z_BELT - Z_HEM))
        elif reg == "sleeves":
            fa = FA if p.x < 0 else FAR
            k = 0.024 - 0.011 * sm01(tpar(p, *fa) / T_SLEEVE)
        elif reg == "trousers":
            a, b = SH["L" if p.x < 0 else "R"]; t = tpar(p, a, b)
            k = 0.025 + 0.042 * sm01((t + 1.0) / 0.5)
            g = sm01((t - 0.12) / 0.30); k = k * (1 - g) + 0.012 * g
        if reg in ("vest", "trousers") and p.z < Z_BELT:
            inw = sm01((-v.normal.x * sgn - 0.2) / 0.6); k *= (1 - 0.6 * inw)
        v.co += v.normal * k
    m2 = bpy.data.meshes.new(name); bm.to_mesh(m2); bm.free()
    for uvn in list(m2.uv_layers.keys()): m2.uv_layers.remove(m2.uv_layers[uvn])
    ob = bpy.data.objects.new(name, m2); bpy.context.scene.collection.objects.link(ob)
    return ob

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

COLORS = {"Tunic": (0.130,0.128,0.124), "Trousers": (0.105,0.103,0.098), "Puttees": (0.162,0.150,0.080), "Boots": (0.120,0.058,0.026),
          "Hat": (0.156,0.127,0.091), "HatBand": (0.045,0.034,0.021), "Scarf": (0.515,0.456,0.328),
          "Leather": (0.114,0.053,0.021), "Brass": (0.305,0.188,0.032), "Webbing": (0.205,0.171,0.070), "Canvas": (0.141,0.127,0.070)}
def mat(name, rough=0.85, metal=0.0):
    m = bpy.data.materials.get(name)
    if m: return m
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = COLORS[name] + (1,)
    b.inputs["Roughness"].default_value = rough; b.inputs["Metallic"].default_value = metal
    m.diffuse_color = COLORS[name] + (1,)
    m.use_backface_culling = False
    return m
def set_mat(ob, name, **kw):
    ob.data.materials.clear(); ob.data.materials.append(mat(name, **kw))

parts = {}
for key, nm in (("vest","Tunic"),("sleeves","Sleeves"),("trousers","Trousers"),("puttees","Puttees"),("boots","Boots")):
    ob = shell(nm, key); skin_like_body(ob); set_mat(ob, "Tunic" if nm == "Sleeves" else nm); parts[nm] = ob
    print(nm, "tris", sum(len(p.vertices)-2 for p in ob.data.polygons))

# ---- keep only the skin that shows: head, neck, hands, bare forearms
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f in bm.faces if face_region(f) != "skin"], context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me.data); bm.free()
bpy.context.view_layer.objects.active = me; bpy.ops.object.select_all(action="DESELECT"); me.select_set(True)
bpy.ops.object.shade_smooth()
print("Skin tris", sum(len(p.vertices)-2 for p in me.data.polygons))

def is_head(f):
    c = mw @ f.calc_center_median(); return c.z >= Z_COLLAR - 0.02 and abs(c.x) < X_NECK
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f in bm.faces if not is_head(f)], context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
hm = bpy.data.meshes.new("Head"); bm.to_mesh(hm); bm.free()
bm = bmesh.new(); bm.from_mesh(me.data); bm.faces.ensure_lookup_table()
bmesh.ops.delete(bm, geom=[f for f in bm.faces if is_head(f)], context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me.data); bm.free()
me.name = "Hands"; me.data.name = "Hands"
head_ob = bpy.data.objects.new("Head", hm); bpy.context.scene.collection.objects.link(head_ob)
head_ob.parent = arm; head_ob.matrix_parent_inverse = arm.matrix_world.inverted()
for vg in me.vertex_groups: head_ob.vertex_groups.new(name=vg.name)
head_ob.modifiers.new("Armature", "ARMATURE").object = arm   # weights came across with the faces
hm.materials.append(skin_mat)
for p_ in hm.polygons: p_.use_smooth = True
parts["Hands"] = me; parts["Head"] = head_ob

# ---- decimate to budget
RATIO = {"Hands": 0.40, "Head": 1.0, "Sleeves": 0.55, "Trousers": 0.55, "Boots": 0.45, "Tunic": 0.6, "Puttees": 0.6}
for nm, r in RATIO.items():
    ob = parts[nm]
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True)
    if r >= 1.0: continue
    md = ob.modifiers.new("Dec", "DECIMATE"); md.ratio = r
    while ob.modifiers[0].type != "DECIMATE": bpy.ops.object.modifier_move_up(modifier="Dec")
    bpy.ops.object.modifier_apply(modifier="Dec")
    print(nm, "after decimate", sum(len(p.vertices)-2 for p in ob.data.polygons))
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "items3.py")).read())
