# ---------------- kit items: built from measurements of the cloth shells
def verts_world(ob): return [ob.matrix_world @ v.co for v in ob.data.vertices]
VEST = verts_world(parts["Vest"]); TRS = verts_world(parts["Trousers"]); SKN = verts_world(head_ob)
def fit(pts, z, band=0.03):
    sel = [p for p in pts if abs(p.z - z) < band and abs(p.x) < 0.3]
    xs = [p.x for p in sel]; ys = [p.y for p in sel]
    cx = (min(xs) + max(xs)) / 2; cy = (min(ys) + max(ys)) / 2
    return cx, cy, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
BODY = VEST + TRS
for z in (1.00, 1.14, 1.25, 1.35, 1.45):
    print("fit z", z, [round(v, 3) for v in fit(BODY, z)])
head = [p for p in SKN if p.z > 1.56]
print("head bbox x", round(min(p.x for p in head), 3), round(max(p.x for p in head), 3), "y", round(min(p.y for p in head), 3), round(max(p.y for p in head), 3), "z", round(min(p.z for p in head), 3), round(max(p.z for p in head), 3))
neck = [p for p in SKN if 1.49 < p.z < 1.53 and abs(p.x) < 0.1]
print("neck fit", [round(v, 3) for v in fit(SKN, 1.51, 0.02)])

def make(name, bm, matname, bone, **kw):
    m = bpy.data.meshes.new(name); bm.to_mesh(m); bm.free()
    ob = bpy.data.objects.new(name, m); bpy.context.scene.collection.objects.link(ob)
    ob.parent = arm; ob.matrix_parent_inverse = arm.matrix_world.inverted()
    ob.vertex_groups.new(name=bone).add(list(range(len(m.vertices))), 1.0, 'REPLACE')
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    bpy.context.view_layer.objects.active = ob
    for p in m.polygons: p.use_smooth = kw.get("smooth", True)
    set_mat(ob, matname, **{k: v for k, v in kw.items() if k in ("rough", "metal")})
    parts[name] = ob; return ob

def lathe(profile, cx, cy, segs=20, sx=1.0, sy=1.0):
    """Revolve a (radius, z) profile around a vertical axis; sx/sy squash into an ellipse."""
    bm = bmesh.new(); vs = [bm.verts.new((r, 0, z)) for r, z in profile]
    es = [bm.edges.new((vs[i], vs[i+1])) for i in range(len(vs)-1)]
    es.append(bm.edges.new((vs[-1], vs[0])))
    bmesh.ops.spin(bm, geom=vs + es, cent=(0, 0, 0), axis=(0, 0, 1), angle=math.tau, steps=segs)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    for v in bm.verts: v.co.x = v.co.x * sx + cx; v.co.y = v.co.y * sy + cy
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

# --- hat: soft slouch hat, dented crown, drooping brim
hx = (min(p.x for p in head) + max(p.x for p in head)) / 2; hy = (min(p.y for p in head) + max(p.y for p in head)) / 2
ztop = max(p.z for p in head)
zb = ztop - 0.085   # brim height: just above the brow
prof = [(0.00, zb+0.125), (0.045, zb+0.130), (0.078, zb+0.108), (0.098, zb+0.040), (0.100, zb+0.012),
        (0.190, zb+0.004), (0.235, zb-0.030), (0.232, zb-0.036), (0.186, zb-0.006), (0.096, zb-0.012), (0.00, zb-0.010)]
# open the underside: drop the last point so the head fills the hole
bm = lathe(prof[:-1], hx, hy, segs=20)
make("Hat", bm, "Hat", "spine.005", rough=0.95)
band = [(0.099, zb+0.010), (0.106, zb+0.012), (0.106, zb+0.040), (0.099, zb+0.040)]
make("HatBand", lathe(band, hx, hy, segs=20), "HatBand", "spine.005", rough=0.9)

# --- neckerchief: collar ring plus a hanging triangle on the chest
ncx, ncy, nrx, nry = fit(SKN, 1.51, 0.02)
ring = [(0.0, 1.455), (0.0, 1.455)]
bm = lathe([(1.0, 1.49), (1.0, 1.545), (1.0+0.012, 1.545), (1.0+0.012, 1.49)], ncx, ncy, 16, sx=nrx+0.012, sy=nry+0.012)
# lathe radii scaled by sx/sy: profile radius 1.0 => ellipse radii (sx, sy)
bm.verts.ensure_lookup_table()
# triangle knot on the chest front
fx, fy, frx, fry = fit(VEST, 1.45, 0.03)
yf = fy + fry + 0.004
tv = [bm.verts.new(p) for p in ((ncx-0.055, yf, 1.50), (ncx+0.055, yf, 1.50), (ncx, yf+0.006, 1.385))]
bm.faces.new(tv)
make("Neckerchief", bm, "Neckerchief", "spine.003", rough=0.9)

# --- belt + buckle
bx, by, brx, bry = fit(BODY, 1.14, 0.025)
belt = lathe([(1.0, 1.10), (1.0, 1.17), (1.0+0.014, 1.17), (1.0+0.014, 1.10)], bx, by, 24, sx=brx+0.004, sy=bry+0.004)
make("Belt", belt, "Leather", "spine.001")
yb = by + bry + 0.022
bk = bmesh.new(); bmesh.ops.create_cube(bk, size=1.0)
for v in bk.verts: v.co = (bx + v.co.x*0.045, yb + v.co.y*0.010, 1.135 + v.co.z*0.050)
make("Buckle", bk, "Brass", "spine.001", rough=0.35, metal=1.0, smooth=False)

# --- pouches: four ammunition pouches across the belt front
def surf_y(x, z):
    cx, cy, rx, ry = fit(BODY, z, 0.03)
    return cy + ry * math.sqrt(max(0.0, 1 - ((x - cx) / rx) ** 2))
pb = bmesh.new()
for px in (-0.125, -0.062, 0.062, 0.125):
    y = surf_y(px, 1.12) + 0.020
    c = bmesh.new(); bmesh.ops.create_cube(c, size=1.0)
    for v in c.verts: v.co = (px + v.co.x*0.052, y + v.co.y*0.034, 1.070 + v.co.z*0.075)
    bmesh.ops.bevel(c, geom=c.verts[:]+c.edges[:], offset=0.006, segments=1, affect='EDGES')
    m_ = bpy.data.meshes.new("t"); c.to_mesh(m_); c.free(); pb.from_mesh(m_); bpy.data.meshes.remove(m_)
make("Pouches", pb, "Leather", "spine.001", smooth=False)

# --- braces: two straps crossing over the chest from shoulder to the opposite side of the belt
def strap(p0x, p1x, name):
    pts = []
    for i in range(9):
        t = i / 8
        x = p0x + (p1x - p0x) * t
        z = 1.465 - 0.33 * t
        pts.append(Vector((x, surf_y(x, max(z, 1.16)) + 0.012 if t > 0.1 else 0.02, z)))
    pts[0] = Vector((p0x, 0.0, 1.485))
    bm = bmesh.new(); prev = None
    for i, p in enumerate(pts):
        tdir = (pts[min(i+1, 8)] - pts[max(i-1, 0)]).normalized()
        nrm = Vector((0, 1, 0)) if i else Vector((0, 0, 1))
        w = tdir.cross(nrm).normalized() * 0.022
        row = [bm.verts.new(p + w), bm.verts.new(p - w)]
        if prev: bm.faces.new((prev[0], prev[1], row[1], row[0]))
        prev = row
    make(name, bm, "Leather", "spine.003", smooth=False)
strap(0.085, -0.075, "BraceA"); strap(-0.085, 0.075, "BraceB")

# --- attachment empties for the hands (weapons attach here)
for side, bn in (("L", "hand.L"), ("R", "hand.R")):
    h, t = bone_world(arm, bn)
    e = bpy.data.objects.new("Grip" + side, None); e.empty_display_size = 0.03
    bpy.context.scene.collection.objects.link(e)
    e.location = (h + t) / 2
    e.parent = arm; e.parent_type = 'BONE'; e.parent_bone = bn
    e.matrix_parent_inverse = (arm.matrix_world @ Matrix.Translation(arm.data.bones[bn].tail_local)).inverted() if False else e.matrix_parent_inverse
