"""Restocks the "Rustic Harvest Stall" (Meshy community, CC0; see art/CREDITS.md) for a Sudanese
village: the white radishes, the lettuce and their greens are cut out of their baskets, and
onions, dates and sorghum (whole heads, and loose grain) made here in code go in.

Usage: market_stall.py source.glb out.glb   (needs numpy, scipy and pillow)
Then: node slim_model.mjs out.glb art/props/market_stall.glb 16000 1024
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

# Basket -> middle x, z; radius inside the rim; height of the rim; how far leaves hang out; goods.
BASKETS = [
    (0.553, 0.091, 0.140, -0.217, 0.175, "heads"),
    (0.289, 0.144, 0.118, -0.231, 0.165, "onions"),
    (0.044, 0.194, 0.124, -0.250, 0.130, "dates"),
    (0.033, -0.083, 0.128, -0.250, 0.135, "grain"),
]
rng = np.random.default_rng(1885)


def read_parts(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = raw[28 + n:]

    def view(i):
        v = j["bufferViews"][i]
        return blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]

    def acc(i, width):
        a = j["accessors"][i]
        kind = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]]
        return np.frombuffer(view(a["bufferView"]), kind, a["count"] * width, a.get("byteOffset", 0)).reshape(-1, width)

    p = j["meshes"][0]["primitives"][0]
    at = p["attributes"]
    tex = j["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    pic = view(j["images"][j["textures"][tex]["source"]]["bufferView"])
    return acc(at["POSITION"], 3), acc(at["NORMAL"], 3), acc(at["TEXCOORD_0"], 2), acc(p["indices"], 1).reshape(-1, 3), pic


# --- the goods: every piece is a turned shape (a profile spun round its own axis) ----------------

class Goods:
    def __init__(self):
        self.p, self.n, self.u, self.c, self.i = [], [], [], [], []

    def turned(self, profile, sides, middle, axis, tile, tint, bumps=0.0, repeat=1.0):
        """profile: [(radius, height)] from the bottom up. tile: which quarter of the picture."""
        prof = np.array(profile, float)
        axis = np.array(axis, float) / np.linalg.norm(axis)
        a = np.cross(axis, [0, 0, 1] if abs(axis[2]) < 0.9 else [1, 0, 0])
        a /= np.linalg.norm(a)
        b = np.cross(axis, a)
        ang = np.linspace(0, 2 * np.pi, sides + 1)
        start = sum(map(len, self.p))
        slope = np.gradient(prof, axis=0)
        wob = 1 + bumps * rng.uniform(-1, 1, (len(prof), sides + 1))
        wob[:, -1] = wob[:, 0]
        for k, (r, h) in enumerate(prof):
            out = np.outer(np.cos(ang), a) + np.outer(np.sin(ang), b)
            self.p.append(np.array(middle) + axis * h + out * (r * wob[k])[:, None])
            nn = out * slope[k, 1] - axis * slope[k, 0]
            self.n.append(nn / np.maximum(np.linalg.norm(nn, axis=1), 1e-6)[:, None])
            v = k / (len(prof) - 1)
            self.u.append(np.stack([(tile % 2 + 0.02 + 0.96 * (np.abs((ang / (2 * np.pi) * repeat) % 2 - 1))) / 2,
                                    np.full(sides + 1, (tile // 2 + 0.02 + 0.96 * v) / 2)], 1))
            self.c.append(np.tile(np.array(tint, float), (sides + 1, 1)))
        w = sides + 1
        for k in range(len(prof) - 1):
            for s in range(sides):
                q = start + k * w + s
                self.i += [[q, q + 1, q + w], [q + 1, q + w + 1, q + w]]

    def arrays(self):
        return [np.concatenate(x) for x in (self.p, self.n, self.u, self.c)] + [np.array(self.i)]


def heap(x, z, r, rim, high):
    """Height of a heap of goods in a basket, at a distance d from the middle."""
    return lambda d: rim - 0.012 + high * (1 - (d / r) ** 2)


def bed(g, x, z, r, rim, high, tile, tint, bumps=0.0, repeat=1.0):
    f = heap(x, z, r, rim, high)
    ds = np.linspace(r * 1.02, 0.0005, 8)
    g.turned([(d, f(d)) for d in ds], 20, (x, 0, z), (0, 1, 0), tile, tint, bumps, repeat)


def stock(g, x, z, r, rim, goods):
    if goods == "grain":
        bed(g, x, z, r, rim, 0.055, 2, (1, 0.96, 0.9), 0.0, 4)
        return
    if goods == "dates":
        bed(g, x, z, r, rim, 0.04, 1, (0.45, 0.45, 0.45))
        f = heap(x, z, r, rim, 0.05)
        prof = [(0.0005, -0.0155), (0.0062, -0.0125), (0.0088, -0.005), (0.0088, 0.004), (0.006, 0.012), (0.0005, 0.0145)]
        for k in range(150):
            d, a = r * 0.96 * np.sqrt((k + 0.5) / 150), k * 2.39996
            t = rng.uniform(0, 2 * np.pi)
            g.turned(prof, 6, (x + d * np.cos(a), f(d) + rng.uniform(0, 0.006), z + d * np.sin(a)),
                     (np.cos(t), rng.uniform(-0.3, 0.3), np.sin(t)), 1, np.full(3, rng.uniform(0.75, 1.25)))
        return
    if goods == "onions":
        bed(g, x, z, r, rim, 0.02, 0, (0.4, 0.35, 0.35))
        base = np.array([(0.001, -0.026), (0.016, -0.024), (0.028, -0.012), (0.031, 0.0), (0.027, 0.012), (0.014, 0.022), (0.005, 0.029), (0.004, 0.040), (0.0005, 0.042)])
        spots = [(0.085, k * 60, 0.012) for k in range(6)] + [(0.045, 30 + k * 120, 0.042) for k in range(3)] + [(0.0, 0, 0.062)]
        spots += [(0.095, 30 + k * 60, 0.004) for k in range(6)]
        for d, a, up in spots:
            a = np.radians(a + rng.uniform(-9, 9))
            s = rng.uniform(0.88, 1.12)
            g.turned(base * s, 12, (x + d * np.cos(a), rim + up, z + d * np.sin(a)),
                     (rng.uniform(-0.8, 0.8), 1, rng.uniform(-0.3, 0.9)), 0, np.array([1, 0.95, 0.95]) * rng.uniform(0.85, 1.2))
        return
    # Sorghum heads, stalks inward, laid across the basket and hanging a little over its rim.
    bed(g, x, z, r, rim, 0.015, 2, (0.6, 0.5, 0.42), 0.0, 4)
    head = np.array([(0.004, -0.062), (0.016, -0.052), (0.026, -0.032), (0.030, -0.008), (0.028, 0.018), (0.020, 0.042), (0.010, 0.058), (0.0005, 0.066)])
    for ring, (count, d, up) in enumerate([(9, 0.105, 0.012), (6, 0.062, 0.045), (3, 0.025, 0.075)]):
        for k in range(count):
            a = 2 * np.pi * (k + 0.5 * (ring % 2)) / count + rng.uniform(-0.12, 0.12)
            way = np.array([np.cos(a), rng.uniform(0.05, 0.4), np.sin(a)])
            mid = np.array([x + d * np.cos(a), rim + up, z + d * np.sin(a)])
            s = rng.uniform(0.9, 1.15)
            tint = [np.array([1.0, 0.95, 0.85]), np.array([0.95, 0.72, 0.55]), np.array([1.1, 1.05, 0.95])][rng.integers(3)] * rng.uniform(0.9, 1.1)
            g.turned(head * s, 10, mid, way, 2, tint, 0.13, 2)
            way = way / np.linalg.norm(way)
            g.turned([(0.0035, -0.11 * s), (0.0035, -0.055 * s)], 5, mid, way, 3, (1, 1, 1))


def picture():
    """Four 256 px tiles: onion skin, date skin, sorghum grain, dry stalk."""
    n = 256
    out = Image.new("RGB", (2 * n, 2 * n))
    streak = np.repeat(rng.normal(0, 1, (1, n)), n, 0) * 0.7 + rng.normal(0, 0.25, (n, n))
    v = np.linspace(0, 1, n)[:, None]
    base = np.array([128, 44, 62]) * (1 - v[..., None] ** 3) + np.array([176, 124, 78]) * v[..., None] ** 3
    out.paste(Image.fromarray((base + streak[..., None] * 13).clip(0, 255).astype("u1")).filter(ImageFilter.GaussianBlur(0.8)), (0, 0))
    wr = np.asarray(Image.fromarray((rng.random((n, n)) * 255).astype("u1")).filter(ImageFilter.GaussianBlur(5)), float)
    wr = (wr - wr.mean()) / wr.std()
    out.paste(Image.fromarray((np.array([98, 52, 28]) + wr[..., None] * np.array([17, 11, 7])).clip(0, 255).astype("u1")), (n, 0))
    grain = Image.new("RGB", (n, n), (138, 98, 62))
    d = ImageDraw.Draw(grain)
    for k in range(4200):
        x, y, r = rng.uniform(0, n), rng.uniform(0, n), rng.uniform(2.6, 3.8)
        c = (np.array([206, 164, 112]) * rng.uniform(0.72, 1.12) + rng.normal(0, 6, 3)).clip(0, 255).astype(int)
        d.ellipse([x - r, y - r, x + r, y + r], fill=tuple(c * 7 // 10))
        d.ellipse([x - r + 0.8, y - r + 0.5, x + r - 0.8, y + r - 1.1], fill=tuple(c))
    out.paste(grain, (0, n))
    out.paste(Image.new("RGB", (n, n), (168, 146, 92)), (n, n))
    b = io.BytesIO()
    out.save(b, "PNG")
    return b.getvalue()


def write(path, parts):
    """parts: [(positions, normals, uvs, colours or None, triangles, picture bytes, its type)]"""
    blob, views, accs, prims, mats, imgs = b"", [], [], [], [], []

    def put(b, target=None):
        nonlocal blob
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": len(b), **({"target": target} if target else {})})
        blob += b + b"\0" * (-len(b) % 4)
        return len(views) - 1

    def acc(arr, kind, comp, target):
        a = {"bufferView": put(arr.astype("<u4" if comp == 5125 else "<f4").tobytes(), target), "componentType": comp, "count": len(arr), "type": kind}
        if kind == "VEC3":
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        accs.append(a)
        return len(accs) - 1

    for k, (p, n, u, c, i, pic, mime) in enumerate(parts):
        at = {"POSITION": acc(p.astype("f4"), "VEC3", 5126, 34962), "NORMAL": acc(n, "VEC3", 5126, 34962), "TEXCOORD_0": acc(u, "VEC2", 5126, 34962)}
        if c is not None:
            at["COLOR_0"] = acc(c.astype("f4"), "VEC3", 5126, 34962)
        prims.append({"attributes": at, "indices": acc(i.reshape(-1), "SCALAR", 5125, 34963), "material": k})
        imgs.append({"bufferView": put(pic), "mimeType": mime})
        mats.append({"name": ["stall", "goods"][k], "pbrMetallicRoughness": {"baseColorTexture": {"index": k}, "metallicFactor": 0, "roughnessFactor": 1}})
    j = {"asset": {"version": "2.0", "generator": "market_stall.py"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "market_stall"}],
         "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accs, "meshes": [{"primitives": prims}],
         "materials": mats, "images": imgs, "textures": [{"source": k} for k in range(len(parts))]}
    t = json.dumps(j).encode()
    t += b" " * (-len(t) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t + struct.pack("<II", len(blob), 0x004E4942) + blob)


def main(src, out):
    P, N, U, F, pic = read_parts(src)
    mid = P[F].mean(1)
    cut = np.zeros(len(F), bool)
    g = Goods()
    at = U[F].mean(1)
    img = np.asarray(Image.open(io.BytesIO(pic)).convert("RGB"), "f4")
    col = img[(at[:, 1] * img.shape[0]).astype(int) % img.shape[0], (at[:, 0] * img.shape[1]).astype(int) % img.shape[1]]
    # Leaves and white roots that poke out past the cut: told by colour from the basket.
    odd = (col[:, 1] > col[:, 0] * 1.04) | (col.min(1) > 165) | (col[:, 2] > col[:, 1] * 1.1)
    for x, z, r, rim, hang, goods in BASKETS:
        d = np.hypot(mid[:, 0] - x, mid[:, 2] - z)
        cut |= (d < r) & (mid[:, 1] > rim - 0.06) & (mid[:, 1] < 0.1)
        cut |= (d < hang) & (mid[:, 1] > rim + 0.008) & (mid[:, 1] < 0.1)
        cut |= odd & (d < hang) & (mid[:, 1] > rim - 0.14) & (mid[:, 1] < 0.1)
        stock(g, x, z, r, rim, goods)
    F = F[~cut]
    p, n, u, c, i = g.arrays()
    write(out, [(P, N, U, None, F, pic, "image/jpeg" if pic[:2] == b"\xff\xd8" else "image/png"), (p, n, u, c, i, picture(), "image/png")])
    print(cut.sum(), "faces of the old goods cut,", len(i), "triangles of new goods")


main(*sys.argv[1:3])
