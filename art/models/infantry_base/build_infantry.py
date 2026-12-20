"""Build the House of Douglas neutral infantryman base: one continuous mesh,
19-bone armature, automatic weights, 4 influences max. Run: python3 -I build_infantry.py OUTDIR
Blender axes: Z up, character faces +Y. glTF export converts to Y up, faces -Z."""
import bpy, bmesh, math, sys, os
from mathutils import Vector

out = sys.argv[1] if len(sys.argv) > 1 else "."
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------------------------------------------------------------- body mesh
# (name, position, (radius_x, radius_y)); edges connect parents
V = {}
def v(n, p, r): V[n] = (Vector(p), r)
v("pelvis",(0,0,0.95),(0.15,0.10)); v("waist",(0,0,1.10),(0.14,0.09)); v("belly",(0,0,1.20),(0.15,0.10))
v("chest",(0,0,1.32),(0.17,0.11)); v("upchest",(0,0,1.42),(0.17,0.10))
v("neckb",(0,0,1.49),(0.05,0.05)); v("neckt",(0,0,1.56),(0.05,0.05))
v("head",(0,0,1.65),(0.085,0.10)); v("crown",(0,0,1.735),(0.045,0.05))
E = [("pelvis","waist"),("waist","belly"),("belly","chest"),("chest","upchest"),("upchest","neckb"),
     ("neckb","neckt"),("neckt","head"),("head","crown")]
for s, sx in (("R",1),("L",-1)):
    v(f"sh{s}",(sx*0.17,0,1.43),(0.055,0.055))
    v(f"ua1{s}",(sx*0.2,0,1.405),(0.048,0.048))
    v(f"ua2{s}",(sx*0.34,0,1.31),(0.043,0.043))
    v(f"el{s}",(sx*0.416,0,1.258),(0.040,0.040))
    v(f"fa1{s}",(sx*0.45,0,1.234),(0.038,0.038))
    v(f"fa2{s}",(sx*0.58,0,1.14),(0.033,0.033))
    v(f"wr{s}",(sx*0.629,0,1.109),(0.028,0.028))
    v(f"hd{s}",(sx*0.70,0,1.058),(0.040,0.018))
    v(f"hdt{s}",(sx*0.776,0,1.006),(0.030,0.014))
    v(f"hip{s}",(sx*0.09,0,0.90),(0.085,0.085))
    v(f"th1{s}",(sx*0.09,0,0.78),(0.082,0.082))
    v(f"th2{s}",(sx*0.09,0,0.60),(0.065,0.065))
    v(f"kn{s}",(sx*0.09,0,0.50),(0.058,0.058))
    v(f"sh1{s}",(sx*0.09,0,0.42),(0.056,0.056))
    v(f"sh2{s}",(sx*0.09,0,0.18),(0.045,0.045))
    v(f"an{s}",(sx*0.09,0,0.09),(0.043,0.043))
    v(f"ft{s}",(sx*0.09,0.10,0.045),(0.045,0.040))
    v(f"toe{s}",(sx*0.09,0.20,0.03),(0.040,0.025))
    E += [("upchest",f"sh{s}"),(f"sh{s}",f"ua1{s}"),(f"ua1{s}",f"ua2{s}"),(f"ua2{s}",f"el{s}"),
          (f"el{s}",f"fa1{s}"),(f"fa1{s}",f"fa2{s}"),(f"fa2{s}",f"wr{s}"),(f"wr{s}",f"hd{s}"),(f"hd{s}",f"hdt{s}"),
          ("pelvis",f"hip{s}"),(f"hip{s}",f"th1{s}"),(f"th1{s}",f"th2{s}"),(f"th2{s}",f"kn{s}"),
          (f"kn{s}",f"sh1{s}"),(f"sh1{s}",f"sh2{s}"),(f"sh2{s}",f"an{s}"),(f"an{s}",f"ft{s}"),(f"ft{s}",f"toe{s}")]
names = list(V)
idx = {n: i for i, n in enumerate(names)}
me = bpy.data.meshes.new("InfantryBody")
me.from_pydata([V[n][0] for n in names], [(idx[a], idx[b]) for a, b in E], [])
ob = bpy.data.objects.new("InfantryBody", me)
bpy.context.scene.collection.objects.link(ob)
bpy.context.view_layer.objects.active = ob
ob.select_set(True)
ob.modifiers.new("Skin", "SKIN")
sk = me.skin_vertices[0].data
for n in names:
    sk[idx[n]].radius = V[n][1]
sk[idx["pelvis"]].use_root = True
sm = ob.modifiers.new("Smooth", "SUBSURF"); sm.levels = 2; sm.render_levels = 2
for m in list(ob.modifiers):
    bpy.ops.object.modifier_apply(modifier=m.name)
bpy.ops.object.mode_set(mode="EDIT")
bm = bmesh.from_edit_mesh(me)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
bmesh.update_edit_mesh(me)
bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.object.shade_smooth()
# ground the soles at z=0
zmin = min(v.co.z for v in me.vertices)
for v_ in me.vertices: v_.co.z -= zmin
height = max(v_.co.z for v_ in me.vertices)
tris = len(me.polygons)
print("height", round(height, 4), "tris", tris)
# scale to exactly 1.75 m
s = 1.75 / height
for v_ in me.vertices: v_.co *= s
for n in V: V[n] = (V[n][0] * s - Vector((0, 0, zmin * s)), V[n][1])

# ---------------------------------------------------------------- armature
def P(n): return V[n][0]
arm_d = bpy.data.armatures.new("Armature")
arm = bpy.data.objects.new("Armature", arm_d)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode="EDIT")
def bone(name, head, tail, parent=None):
    b = arm_d.edit_bones.new(name); b.head = head; b.tail = tail
    if parent: b.parent = arm_d.edit_bones[parent]; b.use_connect = False
    return b
bone("Hips", P("pelvis"), P("waist"))
bone("Spine", P("waist"), P("chest"), "Hips")
bone("Chest", P("chest"), P("neckb"), "Spine")
bone("Neck", P("neckb"), P("head"), "Chest")
bone("Head", P("head"), P("crown"), "Neck")
for s_, sx in (("R",1),("L",-1)):
    bone(f"Clavicle.{s_}", P("upchest"), P(f"sh{s_}"), "Chest")
    bone(f"UpperArm.{s_}", P(f"sh{s_}"), P(f"el{s_}"), f"Clavicle.{s_}")
    bone(f"Forearm.{s_}", P(f"el{s_}"), P(f"wr{s_}"), f"UpperArm.{s_}")
    bone(f"Hand.{s_}", P(f"wr{s_}"), P(f"hdt{s_}"), f"Forearm.{s_}")
    bone(f"Thigh.{s_}", P(f"hip{s_}"), P(f"kn{s_}"), "Hips")
    bone(f"Shin.{s_}", P(f"kn{s_}"), P(f"an{s_}"), f"Thigh.{s_}")
    bone(f"Foot.{s_}", P(f"an{s_}"), P(f"toe{s_}"), f"Shin.{s_}")
bpy.ops.object.mode_set(mode="OBJECT")
print("bones", len(arm_d.bones))

# ---------------------------------------------------------------- weights
bpy.ops.object.select_all(action="DESELECT")
ob.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
bpy.context.view_layer.objects.active = ob
bpy.ops.object.mode_set(mode="WEIGHT_PAINT") if False else None
bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
unweighted = sum(1 for v_ in me.vertices if not v_.groups)
print("unweighted verts", unweighted)

# ---------------------------------------------------------------- bend tests
import numpy as np
def volume(obj):
    dg = bpy.context.evaluated_depsgraph_get()
    e = obj.evaluated_get(dg); m = e.to_mesh()
    b = bmesh.new(); b.from_mesh(m)
    vol = b.calc_volume(signed=True); b.free(); e.to_mesh_clear()
    return vol
def setrot(bn, axis, deg):
    pb = arm.pose.bones[bn]; pb.rotation_mode = "XYZ"
    e = [0, 0, 0]; e["xyz".index(axis)] = math.radians(deg); pb.rotation_euler = e
def reset():
    for pb in arm.pose.bones: pb.rotation_euler = (0, 0, 0)
    bpy.context.view_layer.update()
def best(bn, deg, key):
    """Pick the bending axis and sign whose result maximises key(pose bone)."""
    top = None
    for ax in "xz":
        for sg in (1, -1):
            reset(); setrot(bn, ax, sg * deg); bpy.context.view_layer.update()
            k = key(arm.pose.bones[bn])
            if top is None or k > top[0]: top = (k, ax, sg * deg)
    reset(); return top[1], top[2]
REL = {"knee": ("Shin.R", 90, lambda p: -(p.tail.y - p.head.y)),
       "elbow": ("Forearm.R", 90, lambda p: (p.tail.y - p.head.y)),
       "shoulder raise": ("UpperArm.R", 60, lambda p: p.tail.z),
       "hip flex": ("Thigh.R", 60, lambda p: (p.tail.y - p.head.y))}
ACT = {k: (v_[0],) + best(v_[0], v_[1], v_[2]) for k, v_ in REL.items()}
print("chosen bends", ACT)
bpy.context.view_layer.update()
v0 = volume(ob)
results = {}
for label, (bn, ax, dg_) in ACT.items():
    reset(); setrot(bn, ax, dg_); bpy.context.view_layer.update()
    results[f"{label} {abs(dg_)}"] = round((volume(ob) - v0) / v0 * 100, 2)
reset()
print("volume change % at pose:", results)
with open(os.path.join(out, "bend_test.txt"), "w") as f:
    f.write(f"height_m 1.75\ntriangles {tris}\nbones {len(arm_d.bones)}\nunweighted_vertices {unweighted}\n")
    for k, val in results.items(): f.write(f"volume_change_pct {k} deg: {val}\n")

# material
mat = bpy.data.materials.new("Body_Neutral"); mat.use_nodes = True
mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.55, 0.48, 0.38, 1)
mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.8
me.materials.append(mat)
ob.name = "InfantryBody"; arm.name = "Skeleton"
bpy.ops.object.select_all(action="SELECT")
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "House_Douglas_Infantryman_Base_Skinned.glb"),
    export_format="GLB", export_yup=True, export_skins=True, export_apply=False, use_selection=True)

# renders (rest + bent) with Cycles CPU
def render(name, ops, loc, rot):
    reset()
    for bn, ax, dg_ in ops: setrot(bn, ax, dg_)
    bpy.context.view_layer.update()
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.samples = 16; sc.cycles.device = "CPU"
    sc.render.resolution_x = 500; sc.render.resolution_y = 700
    if "Cam" not in bpy.data.objects:
        cd = bpy.data.cameras.new("Cam"); co = bpy.data.objects.new("Cam", cd); sc.collection.objects.link(co)
        cd.type = "ORTHO"; cd.ortho_scale = 2.0
        ld = bpy.data.lights.new("Sun", "SUN"); ld.energy = 3; lo = bpy.data.objects.new("Sun", ld); sc.collection.objects.link(lo)
        lo.rotation_euler = (math.radians(50), 0, math.radians(30))
        sc.world = bpy.data.worlds.new("W"); sc.world.color = (0.8, 0.8, 0.8)
    co = bpy.data.objects["Cam"]; sc.camera = co
    co.location = loc; co.rotation_euler = rot
    sc.render.filepath = os.path.join(out, name); bpy.ops.render.render(write_still=True)
front = ((0, -4, 0.9), (math.radians(90), 0, 0))
side = ((4, 0, 0.9), (math.radians(90), 0, math.radians(90)))
def mirror(t):
    bn, ax, dg_ = t; return (bn[:-1] + "L", ax, -dg_ if ax == "z" else dg_)
knee, elbow, hip, sho = ACT["knee"], ACT["elbow"], ACT["hip flex"], ACT["shoulder raise"]
render("rest_front.png", [], *front)
render("rest_side.png", [], *side)
render("bent_side.png", [knee, elbow, hip], *side)
render("bent_front.png", [elbow, sho, mirror(elbow), mirror(sho)], *front)
