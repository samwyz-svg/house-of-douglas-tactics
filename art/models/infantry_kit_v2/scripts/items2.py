# ---------------- kit items, measured from the cloth shells
def verts_world(ob): return [ob.matrix_world @ v.co for v in ob.data.vertices]
VEST = verts_world(parts["Vest"]); TRS = verts_world(parts["Trousers"]); SKN = verts_world(head_ob)
def fit(pts, z, band=0.03):
    sel = [p for p in pts if abs(p.z - z) < band and abs(p.x) < 0.3]
    xs = [p.x for p in sel]; ys = [p.y for p in sel]
    cx = (min(xs) + max(xs)) / 2; cy = (min(ys) + max(ys)) / 2
    return cx, cy, (max(xs) - min(xs)) / 2, (max(ys) - min(ys)) / 2
BODY = VEST + TRS
DB = Z_BELT - 1.14          # shift of belt-level items against the first kit
DC = Z_COLLAR - 1.485       # shift of collar-level items
for z in (1.00, Z_BELT, 1.25, 1.35, 1.44):
    print("fit z", round(z,3), [round(v, 3) for v in fit(BODY, z)])
head = [p for p in SKN if p.z > 1.58]
print("head bbox x", round(min(p.x for p in head), 3), round(max(p.x for p in head), 3), "y", round(min(p.y for p in head), 3), round(max(p.y for p in head), 3), "z", round(min(p.z for p in head), 3), round(max(p.z for p in head), 3))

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
    bm = bmesh.new(); vs = [bm.verts.new((r, 0, z)) for r, z in profile]
    es = [bm.edges.new((vs[i], vs[i+1])) for i in range(len(vs)-1)]
    es.append(bm.edges.new((vs[-1], vs[0])))
    bmesh.ops.spin(bm, geom=vs + es, cent=(0, 0, 0), axis=(0, 0, 1), angle=math.tau, steps=segs)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    for v in bm.verts: v.co.x = v.co.x * sx + cx; v.co.y = v.co.y * sy + cy
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm

# --- hat: soft slouch hat, dented crown, drooping brim, sized to this head
hx = (min(p.x for p in head) + max(p.x for p in head)) / 2; hy = (min(p.y for p in head) + max(p.y for p in head)) / 2
hw = (max(p.x for p in head) - min(p.x for p in head)) / 2
HS = hw / 0.085                       # the first kit's head was about 0.085 half-width
ztop = max(p.z for p in head)
ez = sum((eyes_ob.matrix_world @ v.co).z for v in eyes_ob.data.vertices) / len(eyes_ob.data.vertices)
print('eyes z', round(ez,3), 'ztop', round(ztop,3))
zb = ez + 0.050
def hp(r, z): return (r * HS, z)
prof = [hp(0.00, zb+0.125), hp(0.045, zb+0.130), hp(0.078, zb+0.108), hp(0.098, zb+0.040), hp(0.100, zb+0.012),
        hp(0.190, zb+0.004), hp(0.235, zb-0.030), hp(0.232, zb-0.036), hp(0.186, zb-0.006), hp(0.096, zb-0.012)]
make("Hat", lathe(prof, hx, hy, segs=20), "Hat", "Head", rough=0.95)
band = [hp(0.099, zb+0.010), hp(0.106, zb+0.012), hp(0.106, zb+0.040), hp(0.099, zb+0.040)]
make("HatBand", lathe(band, hx, hy, segs=20), "HatBand", "Head", rough=0.9)

# --- neckerchief: collar ring plus a hanging triangle on the chest
neck = [p for p in SKN if 1.50 < p.z < 1.525 and abs(p.x) < 0.075]
ncx = (min(p.x for p in neck) + max(p.x for p in neck)) / 2; ncy = (min(p.y for p in neck) + max(p.y for p in neck)) / 2
nrx = (max(p.x for p in neck) - min(p.x for p in neck)) / 2; nry = (max(p.y for p in neck) - min(p.y for p in neck)) / 2
print("neck", round(ncx,3), round(ncy,3), round(nrx,3), round(nry,3))
bm = lathe([(1.0, Z_COLLAR+0.0), (1.0, Z_COLLAR+0.055), (1.012, Z_COLLAR+0.055), (1.012, Z_COLLAR+0.0)], ncx, ncy, 16, sx=nrx+0.012, sy=nry+0.012)
fx, fy, frx, fry = fit(VEST, Z_COLLAR-0.04, 0.03)
yf = fy + fry + 0.004
tv = [bm.verts.new(p) for p in ((ncx-0.055, yf, Z_COLLAR+0.01), (ncx+0.055, yf, Z_COLLAR+0.01), (ncx, yf+0.006, Z_COLLAR-0.10))]
bm.faces.new(tv)
make("Neckerchief", bm, "Neckerchief", "spine_03", rough=0.9)

# --- belt + buckle
bx, by, brx, bry = fit(BODY, Z_BELT, 0.025)
belt = lathe([(1.0, Z_BELT-0.055), (1.0, Z_BELT+0.03), (1.0+0.014, Z_BELT+0.03), (1.0+0.014, Z_BELT-0.055)], bx, by, 24, sx=brx+0.014, sy=bry+0.016)
make("Belt", belt, "Leather", "spine_01")
yb = by + bry + 0.022
bk = bmesh.new(); bmesh.ops.create_cube(bk, size=1.0)
for v in bk.verts: v.co = (bx + v.co.x*0.045, yb + v.co.y*0.010, Z_BELT - 0.005 + v.co.z*0.050)
make("Buckle", bk, "Brass", "spine_01", rough=0.35, metal=1.0, smooth=False)

def surf_y(x, z):
    cx, cy, rx, ry = fit(BODY, z, 0.03)
    return cy + ry * math.sqrt(max(0.0, 1 - ((x - cx) / rx) ** 2))
pb = bmesh.new()
for px in (-0.125, -0.062, 0.062, 0.125):
    y = surf_y(px, Z_BELT - 0.02) + 0.020
    c = bmesh.new(); bmesh.ops.create_cube(c, size=1.0)
    for v in c.verts: v.co = (px + v.co.x*0.052, y + v.co.y*0.034, Z_BELT - 0.07 + v.co.z*0.075)
    bmesh.ops.bevel(c, geom=c.verts[:]+c.edges[:], offset=0.006, segments=1, affect='EDGES')
    m_ = bpy.data.meshes.new("t"); c.to_mesh(m_); c.free(); pb.from_mesh(m_); bpy.data.meshes.remove(m_)
make("Pouches", pb, "Leather", "spine_01", smooth=False)

def strap(p0x, p1x, name):
    ztop_s, zbot_s = Z_COLLAR - 0.03, Z_BELT + 0.02
    pts = []
    for i in range(9):
        t = i / 8
        x = p0x + (p1x - p0x) * t
        z = ztop_s - (ztop_s - zbot_s) * t
        pts.append(Vector((x, surf_y(x, z) + 0.012, z)))
    bm = bmesh.new(); prev = None
    for i, p in enumerate(pts):
        tdir = (pts[min(i+1, 8)] - pts[max(i-1, 0)]).normalized()
        w = tdir.cross(Vector((0, 1, 0))).normalized() * 0.022
        row = [bm.verts.new(p + w), bm.verts.new(p - w)]
        if prev: bm.faces.new((prev[0], prev[1], row[1], row[0]))
        prev = row
    make(name, bm, "Leather", "spine_03", smooth=False)
strap(0.085, -0.075, "BraceA"); strap(-0.085, 0.075, "BraceB")

# --- attachment empties for the hands
for side, bn in (("L", "hand_l"), ("R", "hand_r")):
    h, t = bone_world(arm, bn)
    e = bpy.data.objects.new("Grip" + side, None); e.empty_display_size = 0.03
    bpy.context.scene.collection.objects.link(e)
    e.location = (h + t) / 2
    e.parent = arm; e.parent_type = 'BONE'; e.parent_bone = bn
