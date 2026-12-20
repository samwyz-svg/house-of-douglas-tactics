# resize textures for game use, fix two broken paths, export GLB
import os
from PIL import Image
TEXDIR = os.path.join(OUT, "tex"); os.makedirs(TEXDIR, exist_ok=True)
LIMIT = {"Superhero": 1024, "Hair": 512, "Eye": 256}
REPL = {}
for img in list(bpy.data.images):
    fp = bpy.path.abspath(img.filepath)
    if not os.path.exists(fp):
        alt = fp.replace("_png.png", ".png")
        if os.path.exists(alt): fp = alt
        else: continue
    base = os.path.basename(fp)
    lim = 1024
    for k, v in LIMIT.items():
        if k in base: lim = v
    if "Roughness" in base: lim = 512
    im = Image.open(fp)
    if max(im.size) > lim: im = im.resize((lim, lim), Image.LANCZOS)
    if base.startswith(("T_Superhero", "T_Hair")) and im.mode in ("RGB", "L") and "Normal" not in base:
        dst = os.path.join(TEXDIR, os.path.splitext(base)[0] + ".jpg"); im.convert("RGB").save(dst, quality=88)
    else:
        dst = os.path.join(TEXDIR, base); im.save(dst)
    new = bpy.data.images.load(dst)
    new.colorspace_settings.name = img.colorspace_settings.name
    new.alpha_mode = img.alpha_mode
    REPL[img] = new
    print("IMG", base, "->", os.path.basename(dst), tuple(new.size))
for m in bpy.data.materials:
    if m.use_nodes:
        for n in m.node_tree.nodes:
            if n.type == 'TEX_IMAGE' and n.image in REPL: n.image = REPL[n.image]
for old in REPL: bpy.data.images.remove(old)
eyes_ob.name = eyes_ob.data.name = 'Eyes'; brows_ob.name = brows_ob.data.name = 'Eyebrows'
bpy.ops.object.select_all(action='DESELECT')
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "kit2.glb"), export_format='GLB', export_yup=True,
                          export_animations=False, export_skins=True, export_image_format='AUTO')
print("EXPORTED")
