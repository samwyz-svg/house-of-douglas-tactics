# woven cloth / leather textures, triplanar-ish UVs, and soft drape noise for the cloth shells
import numpy as np, os
from PIL import Image
import mathutils
from mathutils import noise as mnoise
TEX = os.path.join(OUT, "tex4"); os.makedirs(TEX, exist_ok=True)
PH = "/home/claude/work/ph/"
def load_tint(name, target, size=512, contrast=1.0):
    im = Image.open(PH + name + "_diff.jpg").convert("RGB").resize((size, size), Image.LANCZOS)
    a = np.asarray(im, float) / 255.0
    g = a @ np.array([0.299, 0.587, 0.114]); lum = g / g.mean()
    lum = np.clip(1 + (lum - 1) * contrast, 0.35, 1.9)
    col = np.clip(lum[..., None] * (np.array(target, float) / 255.0)[None, None, :], 0, 1)
    p = os.path.join(TEX, name + "_" + "_".join(map(str, target)) + "_d.jpg"); Image.fromarray((col * 255).astype(np.uint8)).save(p, quality=90); return p
def load_nor(name, size=512):
    im = Image.open(PH + name + "_nor.jpg").convert("RGB").resize((size, size), Image.LANCZOS)
    p = os.path.join(TEX, name + "_n.jpg"); im.save(p, quality=92); return p
SPEC = {  # material: (scan, tint sRGB, uv tiles per metre, normal strength, roughness)
 "Tunic":    ("poly_wool_herringbone", (92, 91, 86), 5.0, 1.0, 0.95),
 "Trousers": ("denim_fabric_05",       (82, 81, 77), 5.0, 1.0, 0.95),
 "Puttees":  ("poly_wool_herringbone", (116, 112, 80), 8.0, 1.0, 0.95),
 "Webbing":  ("hessian_380",           (126, 116, 78), 6.0, 0.9, 0.95),
 "Canvas":   ("rough_linen",           (110, 104, 78), 5.0, 0.9, 0.95),
 "Scarf":    ("cotton_jersey",         (198, 188, 160), 8.0, 0.7, 0.95),
 "Hat":      ("terlenka",              (112, 102, 88), 4.0, 0.8, 0.95),
 "Leather":  ("brown_leather",         (100, 66, 42), 3.0, 0.9, 0.6),
 "Boots":    ("brown_leather",         (92, 58, 36), 3.0, 0.9, 0.6),
 "HatBand":  ("brown_leather",         (70, 48, 32), 5.0, 0.9, 0.6),
}
UVSCALE = {k: v[2] for k, v in SPEC.items()}
for mname, (scan, tint, uvs, ns, rough) in SPEC.items():
    m = bpy.data.materials.get(mname)
    if not m: continue
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (1, 1, 1, 1)
    b.inputs["Roughness"].default_value = rough
    for sock in ("Specular IOR Level", "Specular"):
        if sock in b.inputs: b.inputs[sock].default_value = 0.15
    td = nt.nodes.new("ShaderNodeTexImage"); td.image = bpy.data.images.load(load_tint(scan, tint)); td.image.colorspace_settings.name = "sRGB"
    nt.links.new(td.outputs["Color"], b.inputs["Base Color"])
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(load_nor(scan)); tn.image.colorspace_settings.name = "Non-Color"
    nm = nt.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = ns
    nt.links.new(tn.outputs["Color"], nm.inputs["Color"]); nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    m.diffuse_color = (1, 1, 1, 1)

CLOTH_AMP = {"Tunic": 0.005, "Trousers": 0.008, "Sleeves": 0.004, "Puttees": 0.003}
UVS = 4.0
for nm, ob in list(parts.items()):
    if ob.type != 'MESH' or nm in ("Head", "Hands") or not ob.data.materials: continue
    mname = ob.data.materials[0].name
    if mname == "Brass": continue
    me_ = ob.data; UVS = UVSCALE.get(mname, 4.0)
    while len(me_.color_attributes): me_.color_attributes.remove(me_.color_attributes[0])
    if nm == "Tunic":
        bh = bmesh.new(); bh.from_mesh(me_)
        for v in bh.verts:
            if v.is_boundary and v.co.z < Z_HEM + 0.04: v.co.z = Z_HEM - 0.004
        bh.to_mesh(me_); bh.free(); me_.update()
    if nm in CLOTH_AMP:
        a = CLOTH_AMP[nm]
        for v in me_.vertices:
            p = v.co
            d = mnoise.noise(Vector((p.x*9, p.y*9, p.z*4))) + 0.5*mnoise.noise(Vector((p.x*22, p.y*22, p.z*9)))
            v.co = v.co + v.normal * (a * d)
        me_.update()
    bm_ = bmesh.new(); bm_.from_mesh(me_); bm_.faces.ensure_lookup_table()
    uvl = bm_.loops.layers.uv.verify()
    for f in bm_.faces:
        n = f.normal; ax = max(range(3), key=lambda i: abs(n[i]))
        for lp in f.loops:
            c = lp.vert.co
            u, w = ((c.y, c.z), (c.x, c.z), (c.x, c.y))[ax]
            lp[uvl].uv = (u * UVS, w * UVS)
    bm_.to_mesh(me_); bm_.free()
print("TEXTURED", [n for n in parts if n not in ("Head","Hands")])
