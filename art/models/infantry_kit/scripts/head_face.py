# Planar front UVs for the head plus a painted face texture.
from PIL import Image, ImageDraw, ImageFilter
import random
U0, U1, Z0, Z1 = -0.08, 0.08, 1.55, 1.76
me_h = head_ob.data
uv = me_h.uv_layers[0] if len(me_h.uv_layers) else me_h.uv_layers.new(name="UVMap")
while len(me_h.uv_layers) > 1: me_h.uv_layers.remove(me_h.uv_layers[1])
me_h.uv_layers.active = uv
for poly in me_h.polygons:
    for li in poly.loop_indices:
        p = me_h.vertices[me_h.loops[li].vertex_index].co
        uv.data[li].uv = ((p.x - U0) / (U1 - U0), (p.z - Z0) / (Z1 - Z0))
us=[uv.data[li].uv for li in range(len(uv.data))]
print("UV range u", round(min(u[0] for u in us),3), round(max(u[0] for u in us),3), "v", round(min(u[1] for u in us),3), round(max(u[1] for u in us),3))
print("head local bbox", [ (round(min(v.co[i] for v in me_h.vertices),3), round(max(v.co[i] for v in me_h.vertices),3)) for i in range(3)])
print("head matrix", [round(x,3) for x in head_ob.matrix_world.translation], head_ob.rotation_euler[:], head_ob.scale[:])
N = 1024
def px(x, z): return ((x - U0) / (U1 - U0) * N, (1 - (z - Z0) / (Z1 - Z0)) * N)
random.seed(7)
img = Image.new("RGB", (N, N), (206, 152, 120))
d = ImageDraw.Draw(img, "RGBA")
# weathered shading: darker at the sides and under the brow, a little redder on cheeks and nose
d.rectangle([0, 0, N, px(0, 1.725)[1]], fill=(70, 52, 38, 255))                # hair under the hat
for s in (-1, 1):
    x, z = px(s*.050, 1.640); d.ellipse([x-45, z-30, x+45, z+30], fill=(190, 110, 88, 70))   # cheek
    x, z = px(s*.074, 1.660); d.rectangle([x-s*20-15, z-90, x+s*20+15, z+10], fill=(70, 52, 38, 255)) if False else None
x, z = px(0, 1.640); d.ellipse([x-26, z-52, x+26, z+30], fill=(196, 112, 90, 80))               # nose
# sideburns
for s in (-1, 1):
    x0, z0 = px(s*.066, 1.700); x1, z1 = px(s*.060, 1.640)
    d.polygon([(x0-14, z0), (x0+14, z0), (x1+10, z1), (x1-10, z1)], fill=(70, 52, 38, 235))
# eyes
for s in (-1, 1):
    x, z = px(s*.030, 1.667)
    d.ellipse([x-44, z-19, x+44, z+19], fill=(236, 228, 216, 255))
    d.ellipse([x-17, z-17, x+17, z+17], fill=(86, 58, 32, 255))
    d.ellipse([x-8, z-8, x+8, z+8], fill=(12, 8, 6, 255))
    d.arc([x-50, z-30, x+50, z+22], 200, 340, fill=(52, 34, 24, 255), width=9)             # upper lid
    d.arc([x-44, z-10, x+44, z+30], 20, 160, fill=(120, 84, 66, 200), width=4)              # lower lid
    bx0, bz0 = px(s*.012, 1.686); bx1, bz1 = px(s*.050, 1.690)
    d.line([(bx0, bz0), ((bx0+bx1)/2, bz0-9), (bx1, bz1+3)], fill=(52, 34, 22, 255), width=20)  # brow
# moustache (big, drooping at the ends) and mouth
mx, mz = px(0, 1.616)
d.polygon([(mx-125, mz+75), (mx-70, mz-16), (mx, mz+6), (mx+70, mz-16), (mx+125, mz+75),
           (mx+66, mz+38), (mx, mz+42), (mx-66, mz+38)], fill=(46, 30, 20, 255))
x, z = px(0, 1.598); d.line([(x-44, z), (x+44, z)], fill=(96, 50, 44, 255), width=8)
x, z = px(0, 1.590); d.ellipse([x-22, z-6, x+22, z+8], fill=(170, 96, 84, 120))
# stubble and skin grain
img = img.filter(ImageFilter.GaussianBlur(1.2))
d = ImageDraw.Draw(img, "RGBA")
for _ in range(9000):
    x = random.uniform(px(-.045, 0)[0], px(.045, 0)[0]); z = random.uniform(px(0, 1.62)[1], px(0, 1.575)[1])
    if z > px(0, 1.608)[1] or abs(x - N/2) > 30: d.point((x, z), fill=(60, 44, 34, 90))
if os.environ.get("DEBUG_UV"):
    img = Image.new("RGB", (N, N))
    img.putdata([(int(i % N / N * 255), int(255 - i // N / N * 255), 0) for i in range(N * N)])
img.save(os.path.join(OUT, "face_texture.png"))
tex = bpy.data.images.load(os.path.join(OUT, "face_texture.png")); tex.pack()
fm = bpy.data.materials.new("Face"); fm.use_nodes = True
nt = fm.node_tree; b = nt.nodes["Principled BSDF"]
it = nt.nodes.new("ShaderNodeTexImage"); it.image = tex
nt.links.new(it.outputs["Color"], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = 0.75
head_ob.data.materials.clear(); head_ob.data.materials.append(fm)
