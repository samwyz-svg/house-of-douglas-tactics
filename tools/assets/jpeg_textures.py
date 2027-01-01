"""Packs a GLB's pictures as JPEG: jpeg_textures.py in.glb out.glb [quality [r g b]]   (needs pillow)
r g b: multiply the colour picture, such as 1.06 0.98 0.86 for a warmer plaster."""
import io, json, struct, sys
from PIL import Image

raw = open(sys.argv[1], "rb").read()
q = int(sys.argv[3]) if len(sys.argv) > 3 else 78
n = struct.unpack("<I", raw[12:16])[0]
j = json.loads(raw[20:20 + n])
blob = raw[28 + n:]
tint = [float(x) for x in sys.argv[4:7]]
pics = {im["bufferView"]: im for im in j["images"]}
out = b""
for i, v in enumerate(j["bufferViews"]):
    part = blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]
    if i in pics:
        f = io.BytesIO()
        pic = Image.open(io.BytesIO(part)).convert("RGB")
        if tint and "color" in pics[i].get("name", ""):
            pic = Image.merge("RGB", [c.point(lambda v, k=k: min(255, int(v * k))) for c, k in zip(pic.split(), tint)])
        pic.save(f, "JPEG", quality=q)
        part = f.getvalue()
        pics[i]["mimeType"] = "image/jpeg"
    out += b"\0" * (-len(out) % 4)
    v["byteOffset"], v["byteLength"] = len(out), len(part)
    out += part
out += b"\0" * (-len(out) % 4)
j["buffers"][0]["byteLength"] = len(out)
head = json.dumps(j, separators=(",", ":")).encode()
head += b" " * (-len(head) % 4)
open(sys.argv[2], "wb").write(struct.pack("<4sII", b"glTF", 2, 28 + len(head) + len(out)) + struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(out), b"BIN\0") + out)
print(sys.argv[2], (28 + len(head) + len(out)) // 1024, "KB")
