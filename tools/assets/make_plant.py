"""Turns a downloaded plant of a million faces or more into one light enough to draw thousands
of times. The plants come from Meshy, from its community (CC0) or made by Samuel; see art/CREDITS.md.

Plain simplifying fails here: under about 50,000 faces twigs and blades break up into loose
triangles. Instead the plant is cut into pieces, each piece is flattened onto one textured card,
and whatever is below the ground line (a patch of dirt, dangling roots) is thrown away.
Two ways to cut:
  bands    by compass direction and steepness; each card leans the way its branches grow.
           For whatever grows outward from one root: bushes and grass tufts.
  crossed  upright cards that cross in the middle, each with the blades in a slab around it.
           For a stand of single stalks or broad leaves.
  clumps   on top of the crossed cards, cards that face outward all round, each with the
           leaves on that side. For a round leafy bush.

Usage: make_plant.py kind source.glb art/plants   (needs numpy, scipy and pillow)
Writes kind_a.glb (thornbush also _b lopsided and _c low) and the picture they share, kind.png.
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

SS = 2                   # drawn at this many times the final size, then shrunk
KINDS = {
    # ground: the source's height that becomes the ground. dull: how far the colours go towards grey.
    # dark: light left in the middle of the plant. cell: pixels per card in the final picture.
    # depth: how much darker the blades at the back of a card are, so that single blades show.
    # slab: a crossed card takes the blades this near to it.
    "thornbush": {"ground": -0.505, "cell": 320, "cols": 6, "dull": 0.0, "dark": 0.5,
                  "bands": [(0, 22, 9), (22, 42, 8), (42, 62, 6), (62, 90, 3)]},   # steepness from, to, cards
    "sedge": {"ground": -0.54, "cell": 384, "cols": 5, "dull": 0.0, "dark": 0.75, "crossed": 5, "slab": 0.16, "depth": 0.45},
    "prairie_grass": {"ground": -0.92, "cell": 256, "cols": 5, "dull": 0.25, "dark": 0.6, "depth": 0.5,
        "bands": [(0, 35, 6), (35, 62, 5), (62, 90, 4)]},
    "dried_grass": {"ground": -0.86, "cell": 256, "cols": 5, "dull": 0.25, "dark": 0.6, "depth": 0.5,
        "bands": [(0, 35, 6), (35, 62, 5), (62, 90, 4)]},
    "tussock": {"ground": -0.86, "cell": 256, "cols": 5, "dull": 0.25, "dark": 0.6, "depth": 0.5,
        "bands": [(0, 35, 6), (35, 62, 5), (62, 90, 4)]},
    "camelthorn": {"ground": -0.93, "cell": 320, "cols": 5, "dull": 0.1, "dark": 0.6, "depth": 0.5, "crossed": 3, "slab": 0.3, "clumps": 22},
    # The model is as flat as a hedge; crossed with itself it becomes a round bush.
    "acacia": {"ground": -0.87, "cell": 320, "cols": 5, "dull": 0.0, "dark": 0.55, "depth": 0.4, "twice": True, "crossed": 4, "slab": 0.3, "clumps": 12},
    "straw_tussock": {"ground": -0.93, "cell": 384, "cols": 5, "dull": 0.25, "dark": 0.75, "crossed": 5, "slab": 0.13, "depth": 0.5},
    "bunchgrass": {"ground": -0.93, "cell": 384, "cols": 5, "dull": 0.25, "dark": 0.75, "crossed": 5, "slab": 0.11, "depth": 0.5},
    "reed": {"ground": -0.93, "cell": 384, "cols": 5, "dull": 0.25, "dark": 0.75, "crossed": 5, "slab": 0.12, "depth": 0.5},
    # One flat row of stems, crossed with itself.
    "flowers": {"ground": -0.88, "cell": 512, "cols": 2, "dull": 0.12, "dark": 0.9, "twice": True, "crossed": 2, "slab": 0.1, "depth": 0.3},
    "wheat": {"ground": -0.94, "cell": 384, "cols": 3, "dull": 0.25, "dark": 0.9, "crossed": 3, "slab": 0.2, "depth": 0.45},
}


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = raw[28 + n:]

    def view(i):
        v = j["bufferViews"][i]
        o = v.get("byteOffset", 0)
        return blob[o:o + v["byteLength"]]

    def acc(i, width):
        a = j["accessors"][i]
        kind = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]]
        return np.frombuffer(view(a["bufferView"]), kind, a["count"] * width, a.get("byteOffset", 0)).reshape(-1, width)

    p = j["meshes"][0]["primitives"][0]
    tex = j["materials"][p["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    img = Image.open(io.BytesIO(view(j["images"][j["textures"][tex]["source"]]["bufferView"]))).convert("RGB")
    at = p["attributes"]
    return acc(at["POSITION"], 3), acc(at["TEXCOORD_0"], 2), acc(p["indices"], 1).reshape(-1, 3), np.asarray(img)


def sample(P, U, F, img):
    """Points spread over every triangle, with their colours."""
    rng = np.random.default_rng(7)
    a, b, c = P[F[:, 0]], P[F[:, 1]], P[F[:, 2]]
    area = np.linalg.norm(np.cross(b - a, c - a), axis=1) / 2
    n = np.ceil(area / (0.0016 ** 2)).astype(int).clip(1, 200 if len(F) < 3e6 else 3)
    t = np.repeat(np.arange(len(F)), n)
    r1, r2 = np.sqrt(rng.random(len(t))), rng.random(len(t))
    w = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    pos = sum(w[:, k:k + 1] * P[F[t, k]] for k in range(3))
    uv = sum(w[:, k:k + 1] * U[F[t, k]] for k in range(3))
    h, wd = img.shape[:2]
    col = img[(uv[:, 1] * h).astype(int) % h, (uv[:, 0] * wd).astype(int) % wd]
    return pos, col.astype("f4") / 255


def glb(path, pos, nrm, uv, idx):
    parts, views, accs = [], [], []
    for arr, kind, comp, target in [(pos, "VEC3", 5126, 34962), (nrm, "VEC3", 5126, 34962), (uv, "VEC2", 5126, 34962), (idx, "SCALAR", 5123, 34963)]:
        b = arr.astype("<u2" if comp == 5123 else "<f4").tobytes()
        views.append({"buffer": 0, "byteOffset": sum(map(len, parts)), "byteLength": len(b), "target": target})
        a = {"bufferView": len(views) - 1, "componentType": comp, "count": len(arr), "type": kind}
        if not accs:
            a["min"], a["max"] = arr.min(0).tolist(), arr.max(0).tolist()
        accs.append(a)
        parts.append(b + b"\0" * (-len(b) % 4))
    blob = b"".join(parts)
    j = {"asset": {"version": "2.0", "generator": "make_plant.py"}, "scene": 0, "scenes": [{"nodes": [0]}],
         "nodes": [{"mesh": 0, "name": "plant"}], "buffers": [{"byteLength": len(blob)}], "bufferViews": views, "accessors": accs,
         "meshes": [{"primitives": [{"attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2}, "indices": 3}]}]}
    t = json.dumps(j).encode()
    t += b" " * (-len(t) % 4)
    open(path, "wb").write(struct.pack("<III", 0x46546C67, 2, 28 + len(t) + len(blob)) + struct.pack("<II", len(t), 0x4E4F534A) + t
                           + struct.pack("<II", len(blob), 0x004E4942) + blob)


def pieces(k, pos):
    """The cuts: (band, which points, sideways, along and outward directions of the card)."""
    flat = np.hypot(pos[:, 0], pos[:, 2])
    turn = np.degrees(np.arctan2(pos[:, 2], pos[:, 0])) % 360
    if "crossed" in k:
        n = k["crossed"]
        for c in range(n):
            a = np.pi * c / n
            face = np.array([-np.sin(a), 0, np.cos(a)])
            yield 0, np.abs(pos @ face) < k["slab"], np.array([np.cos(a), 0, np.sin(a)]), np.array([0, 1.0, 0]), face
        n = k.get("clumps", 0)
        if n:
            mid = np.array([0, pos[:, 1].max() * 0.52, 0])
            off = pos - mid
            far = np.linalg.norm(off, axis=1)
            way = off / np.maximum(far, 1e-6)[:, None]
            for c in range(n):                              # directions spread evenly over a ball, less the very bottom
                y = 0.95 - 1.5 * (c + 0.5) / n
                turn = c * 2.39996
                face = np.array([np.cos(turn) * np.sqrt(1 - y * y), y, np.sin(turn) * np.sqrt(1 - y * y)])
                pick = way @ face > np.cos(2.5 / np.sqrt(n))
                if pick.sum() < 200:
                    continue
                pick &= far > 0.6 * np.percentile(far[pick], 95)
                side = np.cross([0, 1.0, 0], face)
                side /= np.linalg.norm(side)
                yield 1, pick, side, np.cross(face, side), face
        return
    steep = np.degrees(np.arctan2(pos[:, 1], flat))
    for bi, (lo, hi, n) in enumerate(k["bands"]):
        for c in range(n):
            mid = (c + 0.5 * (bi % 2)) * 360 / n
            off = (turn - mid + 180) % 360 - 180
            az, el = np.radians(mid), np.radians(min((lo + hi) / 2, 78))
            along = np.array([np.cos(az) * np.cos(el), np.sin(el), np.sin(az) * np.cos(el)])
            side = np.array([-np.sin(az), 0, np.cos(az)])
            face = np.cross(side, along)
            yield bi, (steep >= lo) & (steep < hi + (hi == 90)) & (np.abs(off) <= 180 / n), side, along, face if face[1] > 0 else -face


def main(kind, src, out):
    k = KINDS[kind]
    P, U, F, img = read(src)
    F = F[P[F][:, :, 1].min(1) > k["ground"]]
    pos, col = sample(P, U, F, img)
    pos[:, 1] -= k["ground"]
    low = pos[pos[:, 1] < 0.08]
    pos[:, [0, 2]] -= np.median(low[:, [0, 2]], 0)
    if k.get("twice"):
        pos = np.vstack([pos, pos[:, [2, 1, 0]] * [0.95, 0.93, -0.95]])
        col = np.vstack([col, col])
    # Branches deep inside get less light.
    out_from = np.linalg.norm(pos * [1, 1.5 if "bands" in k else 0.8, 1], axis=1)
    col = col * np.clip(k["dark"] + 0.55 * out_from, k["dark"], 1.1)[:, None]
    col += (col.mean(1, keepdims=True) - col) * k["dull"]

    cards = []
    cell, cols = k["cell"], k["cols"]
    count = k["crossed"] + k.get("clumps", 0) if "crossed" in k else sum(b[2] for b in k["bands"])
    rows = -(-count // cols)
    size = cell * SS
    atlas = np.zeros((rows * cell, cols * cell, 4), "f4")
    for bi, pick, side, along, face in pieces(k, pos):
        q, c = pos[pick], col[pick]
        s, a, d = q @ side, q @ along, q @ face
        s0, s1, a0, a1 = s.min(), s.max(), a.min(), a.max()
        px = ((s - s0) / (s1 - s0) * (size - 9) + 4).astype(int)
        py = ((a1 - a) / (a1 - a0) * (size - 9) + 4).astype(int)
        far = (d - np.percentile(d, 2)) / max(np.ptp(np.percentile(d, [2, 98])), 1e-6)
        c = c * (1 - k.get("depth", 0) * (1 - far.clip(0, 1)))[:, None]
        order = np.argsort(d)                               # nearest the outside drawn last
        tile = np.zeros((size, size, 4), "f4")
        for dx, dy in [(1, 1), (1, 0), (0, 1), (0, 0)]:     # 2 x 2 dots, so thick branches have no holes
            tile[py[order] + dy, px[order] + dx, :3] = c[order]
            tile[py[order] + dy, px[order] + dx, 3] = 1
        # Shrink, weighting colour by coverage; thicken a little so twigs survive at a distance.
        t = tile.reshape(cell, SS, cell, SS, 4)
        cover = t[..., 3].mean((1, 3))
        rgb = (t[..., :3] * t[..., 3:]).sum((1, 3)) / np.maximum(t[..., 3:].sum((1, 3)), 1)
        near = ndimage.distance_transform_edt(cover == 0, return_indices=True)[1]
        rgb = rgb[near[0], near[1]]                         # no dark halo round the twigs
        i = len(cards)
        r0, c0 = i // cols * cell, i % cols * cell
        atlas[r0:r0 + cell, c0:c0 + cell] = np.dstack([rgb, np.clip(cover * 1.2, 0, 1)])
        m = d.mean()                                        # the card sits at the piece's average depth
        corners = [side * x + along * y + face * m for x, y in [(s0, a0), (s1, a0), (s1, a1), (s0, a1)]]
        e = 3 / cell
        uv = [((i % cols + u) / cols, (i // cols + v) / rows) for u, v in [(e, 1 - e), (1 - e, 1 - e), (1 - e, e), (e, e)]]
        cards.append((bi, corners, uv))
    Image.fromarray((atlas.clip(0, 1) * 255 + 0.5).astype("u1")).save(f"{out}/{kind}.png", optimize=True)

    shapes = [("a", lambda i, b: True)]
    if kind == "thornbush":
        drop = set(np.random.default_rng(3).choice(len(cards), 8, replace=False).tolist())
        shapes += [("b", lambda i, b: i not in drop), ("c", lambda i, b: b < 3)]
    for name, keep in shapes:
        ps, ns, us, ix = [], [], [], []
        for i, (b, corners, uv) in enumerate(cards):
            if not keep(i, b):
                continue
            at = len(ps)
            for co, u in zip(corners, uv):
                ps.append(np.maximum(co, [-9, -0.05, -9]))
                v = co / max(np.linalg.norm(co), 1e-6) * 0.7 + [0, 0.7, 0]
                ns.append(v / np.linalg.norm(v))
                us.append(u)
            ix += [at, at + 1, at + 2, at, at + 2, at + 3]
        glb(f"{out}/{kind}_{name}.glb", np.array(ps), np.array(ns), np.array(us), np.array(ix))
        print(kind, name, len(ix) // 3, "triangles", np.min(ps, 0).round(2), np.max(ps, 0).round(2))


main(*sys.argv[1:4])
