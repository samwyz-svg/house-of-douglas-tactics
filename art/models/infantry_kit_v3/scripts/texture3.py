# woven cloth / leather textures, triplanar-ish UVs, and soft drape noise for the cloth shells
import numpy as np, os
from PIL import Image
import mathutils
from mathutils import noise as mnoise
TEX = os.path.join(OUT, "tex3"); os.makedirs(TEX, exist_ok=True)
rng = np.random.default_rng(7)
N = 512
yy, xx = np.mgrid[0:N, 0:N]; X = xx / N; Y = yy / N
def pnoise(cut):
    f = np.fft.fft2(rng.standard_normal((N, N)))
    fx = np.fft.fftfreq(N)[:, None]; fy = np.fft.fftfreq(N)[None, :]
    r = np.sqrt(fx**2 + fy**2) * N
    f *= 1.0 / (1.0 + (r / cut) ** 2)
    a = np.fft.ifft2(f).real; return (a - a.mean()) / a.std()
def save(name, lum, base):
    col = np.clip(lum[..., None] * (np.array(base, float) / 255.0)[None, None, :], 0, 1)
    p = os.path.join(TEX, name + ".jpg"); Image.fromarray((col * 255).astype(np.uint8)).save(p, quality=90); return p
def twill(f): return np.sin(2*np.pi*f*(X+Y)) * 0.5
def plain(f): return np.sin(2*np.pi*f*X) * np.sin(2*np.pi*f*Y) * 0.5
def rib(f): return np.sin(2*np.pi*f*Y) * 0.5
fine = lambda: rng.standard_normal((N, N))
T = {}
T["Tunic"]    = save("tunic",    1 + 0.045*pnoise(3) + 0.025*pnoise(40) + 0.06*twill(96) + 0.04*fine(), (92,91,86))
T["Trousers"] = save("trousers", 1 + 0.05*pnoise(3) + 0.025*pnoise(40) + 0.06*twill(80) + 0.04*fine(), (82,81,77))
T["Puttees"]  = save("puttees",  1 + 0.04*pnoise(4) + 0.10*rib(48) + 0.05*plain(64) + 0.04*fine(), (118,113,82))
T["Webbing"]  = save("webbing",  1 + 0.04*pnoise(4) + 0.12*rib(40) + 0.05*plain(80) + 0.04*fine(), (128,118,78))
T["Canvas"]   = save("canvas",   1 + 0.04*pnoise(4) + 0.10*plain(56) + 0.02*pnoise(40) + 0.04*fine(), (110,104,78))
T["Scarf"]    = save("scarf",    1 + 0.08*pnoise(8) + 0.06*plain(96) + 0.03*fine(), (198,188,160))
T["Hat"]      = save("felt",     1 + 0.05*pnoise(5) + 0.04*pnoise(50) + 0.08*fine(), (112,102,88))
T["Leather"]  = save("leather",  1 + 0.08*pnoise(5) + 0.05*pnoise(40) + 0.06*fine(), (100,66,42))
T["Boots"] = T["HatBand"] = T["Leather"]
ROUGH = {"Boots": 0.6, "Leather": 0.6, "HatBand": 0.6}
for mname, path in T.items():
    m = bpy.data.materials.get(mname)
    if not m: continue
    nt = m.node_tree; b = nt.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (1, 1, 1, 1)
    b.inputs["Roughness"].default_value = ROUGH.get(mname, 0.95)
    for sock in ("Specular IOR Level", "Specular"):
        if sock in b.inputs: b.inputs[sock].default_value = 0.15
    tn = nt.nodes.new("ShaderNodeTexImage"); tn.image = bpy.data.images.load(path); tn.image.colorspace_settings.name = "sRGB"
    nt.links.new(tn.outputs["Color"], b.inputs["Base Color"])
    m.diffuse_color = (1, 1, 1, 1)

CLOTH_AMP = {"Tunic": 0.005, "Trousers": 0.008, "Sleeves": 0.004, "Puttees": 0.003}
UVS = 4.0   # 25 cm per texture tile
for nm, ob in list(parts.items()):
    if ob.type != 'MESH' or nm in ("Head", "Hands") or not ob.data.materials: continue
    mname = ob.data.materials[0].name
    if mname == "Brass": continue
    me_ = ob.data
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
