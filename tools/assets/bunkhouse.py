"""Makes the "Rustic Forest Bunkhouse" (Meshy community, CC0; see art/CREDITS.md) fit the House's
camp: the snow comes off the roof, the roof turns to weathered wooden shingles, the plastic bottles
to stoneware, and the open front is closed with a board wall, two shuttered windows and a door.

Usage: bunkhouse.py source.glb out.glb   (needs numpy, scipy and pillow)
Then: node slim_model.mjs out.glb art/props/bunkhouse.glb 18000 2048
"""
import io
import json
import struct
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter

FRONT, BACK = 0.405, 0.37        # the two faces of the new wall
FLOOR, TOP, SIDE = -0.535, 0.40, 0.875
BEHIND = -0.585                  # only the outside of the back wall lies past this
DOOR = (-0.17, 0.17, 0.21)       # left, right, top
WINDOWS = [(-0.71, -0.45), (0.45, 0.71)]
SILL, HEAD = -0.12, 0.16
STUD = (504, 512)                # columns of the back wall picture that are a stud
CLEAN = [(40, 480, 375), (480, 640, 812), (509, 594, 812), (725, 985, 522)]   # rows, first column


def read(path):
    raw = open(path, "rb").read()
    n = struct.unpack("<I", raw[12:16])[0]
    j = json.loads(raw[20:20 + n])
    blob = raw[28 + n:]

    def acc(i, width):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        kind = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(blob, kind, a["count"] * width, start).reshape(-1, width)

    p = j["meshes"][0]["primitives"][0]
    mat = j["materials"][p["material"]]["pbrMetallicRoughness"]
    v = j["bufferViews"][j["images"][j["textures"][mat["baseColorTexture"]["index"]]["source"]]["bufferView"]]
    img = Image.open(io.BytesIO(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])).convert("RGB")
    at = p["attributes"]
    return acc(at["POSITION"], 3), acc(at["TEXCOORD_0"], 2), acc(p["indices"], 1).reshape(-1, 3), np.array(img)


def plan(img, size):
    """A flat picture from scattered samples, holes filled from the nearest sample."""
    near = distance_transform_edt(img.sum(-1) == 0, return_distances=False, return_indices=True)
    return img[near[0], near[1]]


def main(src, dst):
    P, U, F, img = read(src)
    size = img.shape[0]
    out = img.astype("f4").copy()
    pts, tex = [], []
    for w in [(1 / 3, 1 / 3, 1 / 3), (.7, .15, .15), (.15, .7, .15), (.15, .15, .7)]:
        w = np.array(w, "f4")
        pts.append(np.einsum("j,ijk->ik", w, P[F]))
        tex.append(np.einsum("j,ijk->ik", w, U[F]))
    pts, tex = np.concatenate(pts), np.concatenate(tex)
    n = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
    up = np.tile(n[:, 1] / np.maximum(np.linalg.norm(n, axis=1), 1e-12), 4)
    tx, ty = (tex[:, 0] * size).astype(int) % size, (tex[:, 1] * size).astype(int) % size
    col = img[ty, tx].astype("f4")
    lum = col.mean(1)
    x, y, z = pts.T

    def paint(mask, colour):
        """Writes colours on the texels of these samples and the unsampled texels next to them."""
        hit = np.zeros((size, size), bool)
        hit[ty[mask], tx[mask]] = True
        out[ty[mask], tx[mask]] = colour
        far, near = distance_transform_edt(~hit, return_indices=True)
        edge = (far > 0) & (far < 3)
        known = np.zeros((size, size), bool)
        known[ty, tx] = True
        edge &= ~known
        out[edge] = out[near[0][edge], near[1][edge]]

    # Roof: take the broad light and dark patches (the snow) out, keep the shingles' own lines.
    zone = ((z + 1) * 100).astype(int)
    crest = np.full(200, -1.0)
    np.maximum.at(crest, zone[up > 0.3], y[up > 0.3])
    roof = (y > crest[zone] - 0.03) & (y > 0.3) & (up > -0.5)
    ridge = z[roof][np.argmax(y[roof])]
    px, pz = ((x[roof] + 1) * 500).astype(int), ((z[roof] + 1) * 500).astype(int)
    flat = np.zeros((1000, 1000, 1), "f4")
    flat[pz, px, 0] = lum[roof]
    flat = plan(flat, 1000)[..., 0]
    fine = np.clip(flat - gaussian_filter(flat, 5), -30, 14)
    shade = np.random.default_rng(1885).normal(0, 1, (1000, 1000))
    shade = gaussian_filter(shade, (3, 9)) * 60 + gaussian_filter(shade, 60) * 700
    tone = (1 + fine / 75 + np.clip(shade, -12, 12) / 90)[pz, px]
    print("roof samples", roof.sum(), "ridge at z", round(float(ridge), 2))
    paint(roof, np.clip(np.array([134, 117, 97]) * tone[:, None], 0, 255))

    # Plastic bottles to stoneware, printed bedding to grey wool.
    shelf = (abs(x + 0.02) < 0.27) & (y > -0.34) & (y < 0.3) & (z < 0.1)
    sat = col.max(1) - col.min(1)
    blue = (col[:, 2] > col[:, 0] + 25) & (sat > 40)
    jars = shelf & (blue | ((lum > 135) & (sat < 45)))
    paint(jars, np.array([0.62, 0.45, 0.30]) * (70 + lum[jars, None] * 0.6))
    heap = (x > 0.4) & (x < 0.84) & (y > 0.17) & (y < 0.44) & (z < 0.36) & ((sat < 30) | (col[:, 0] > col[:, 2] + 95) | blue) & ~roof
    paint(heap, np.array([1.0, 0.95, 0.86]) * (70 + lum[heap, None] * 0.28))

    # Boards for the new wall: the outside of the back wall, between two of its studs.
    wall = (np.tile(n[:, 2], 4) < 0) & (z < BEHIND) & (y < 0.40) & (y > -0.53)
    boards = np.zeros((1000, 1000, 3), "f4")
    boards[((0.45 - y[wall]) * 1000).astype(int).clip(0, 999), ((x[wall] + 1) * 500).astype(int)] = col[wall]
    boards = plan(boards, 1000)[:985]
    # Clean boards from several places (the bunks and shelves show through elsewhere), mirrored,
    # so that they can run the length of the wall.
    strip = np.concatenate([boards[a:b, c:c + 100] for a, b, c in CLEAN])
    strip = np.concatenate([strip, strip[:, ::-1]], 1)
    stud = np.array(boards[300:800, STUD[0]:STUD[1]].reshape(-1, 3).mean(0), "f4")
    strip = np.concatenate([strip, np.tile(stud + np.random.default_rng(3).normal(0, 7, (945, 1, 1)), (1, 40, 1)),
                            np.tile(stud * 0.35, (945, 20, 1))], 1).clip(0, 255).astype("u1")
    W = strip.shape[1]
    V, T, I = [], [], []

    def quad(a, b, c, d, ta, tb, tc, td):
        i = len(V)
        V.extend([a, b, c, d])
        T.extend([ta, tb, tc, td])
        I.extend([(i, i + 1, i + 2), (i, i + 2, i + 3)])

    def box(lo, hi, at=None, trim=True):
        """A box; `at` = (place, turn) to hang it on. Boards on both faces, or stud wood all over."""
        x0, y0, z0 = lo
        x1, y1, z1 = hi
        place = at if at else (lambda p: p)
        def uv(px, py):
            if trim:
                return ((W - 40) / W, (px if y1 - y0 > x1 - x0 else py) % 1)
            return ((px + 2) * 500 % (W - 60) / W, (0.41 - py) / 0.945)
        for face in [[(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)],
                     [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)], [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)],
                     [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)], [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)]]:
            quad(*[place(p) for p in face], *[uv(p[0] + p[2], p[1]) for p in face])

    def panel(x0, x1, y0, y1, place=None):
        step = (W - 60) / 500 / 2        # cut where the picture turns round, so no board is smeared
        cut = [x0] + [k * step for k in range(-20, 20) if x0 < k * step < x1] + [x1]
        for a, b in zip(cut, cut[1:]):
            i = len(T)
            box((a, y0, BACK), (b, y1, FRONT), place, trim=False)
            for q in range(i, i + 24):   # keep both ends of a cut on the same copy of the picture
                v = V[q][0]
                u = (v - step * np.floor((a + b) / 2 / step)) * 500
                u = u if int(np.floor((a + b) / 2 / step)) % 2 == 0 else (W - 60) / 2 - u
                T[q] = (np.clip(u + 2, 2, (W - 60) / 2 - 2) / W, T[q][1])

    edges = [-SIDE, WINDOWS[0][0], WINDOWS[0][1], DOOR[0], DOOR[1], WINDOWS[1][0], WINDOWS[1][1], SIDE]
    for k in (0, 2, 4, 6):
        panel(edges[k], edges[k + 1], FLOOR, TOP)
    panel(DOOR[0], DOOR[1], DOOR[2], TOP)
    t, out_z, in_z = 0.022, FRONT + 0.012, BACK - 0.012
    for a, b in WINDOWS:
        panel(a, b, FLOOR, SILL)
        panel(a, b, HEAD, TOP)
        box((a - t, SILL - t, in_z), (b + t, SILL, out_z + 0.012))
        box((a - t, HEAD, in_z), (b + t, HEAD + t, out_z))
        for s in (a - t, b):
            box((s, SILL, in_z), (s + t, HEAD, out_z))
        mid = (a + b) / 2
        box((mid - 0.006, SILL, BACK), (mid + 0.006, HEAD, BACK + 0.012))
        box((a, 0.014, BACK), (b, 0.026, BACK + 0.012))
        for s0 in (a - t - 0.125, b + t + 0.005):   # shutters, folded back flat on the wall
            for q in range(3):
                box((s0 + q * 0.04 + 0.001, SILL - 0.01, FRONT + 0.002), (s0 + q * 0.04 + 0.039, HEAD + 0.01, FRONT + 0.012))
            for h in (SILL + 0.03, HEAD - 0.05):
                box((s0, h, FRONT + 0.012), (s0 + 0.12, h + 0.022, FRONT + 0.018))
    for s in (DOOR[0] - t, DOOR[1]):
        box((s, FLOOR, in_z), (s + t, DOOR[2], out_z))
    box((DOOR[0] - t, DOOR[2], in_z), (DOOR[1] + t, DOOR[2] + t, out_z))
    turn = np.radians(112)                          # the door stands open

    def hang(p):
        r, d = p[0] - DOOR[0], p[2] - FRONT
        return (DOOR[0] + r * np.cos(turn) - d * np.sin(turn), p[1], FRONT + 0.014 + r * np.sin(turn) + d * np.cos(turn))

    wide = DOOR[1] - DOOR[0] - 0.01
    for q in range(6):
        box((DOOR[0] + q * wide / 6 + 0.001, FLOOR + 0.01, FRONT - 0.012), (DOOR[0] + (q + 1) * wide / 6 - 0.001, DOOR[2] - 0.005, FRONT), hang)
    for h in (FLOOR + 0.1, DOOR[2] - 0.14):
        box((DOOR[0], h, FRONT - 0.02), (DOOR[0] + wide, h + 0.035, FRONT - 0.012), hang)

    def jpg(a):
        f = io.BytesIO()
        Image.fromarray(a).save(f, "JPEG", quality=92)
        return f.getvalue()

    chunks, views, accs = b"", [], []

    def store(data):
        nonlocal chunks
        views.append({"buffer": 0, "byteOffset": len(chunks), "byteLength": len(data)})
        chunks += data + b"\0" * (-len(data) % 4)
        return len(views) - 1

    def add(a, kind, comp, **more):
        accs.append({"bufferView": store(a.tobytes()), "componentType": comp, "count": len(a), "type": kind, **more})
        return len(accs) - 1

    prims = []
    for m, (p, u, f) in enumerate([(P, U, F), (np.array(V, "f4"), np.array(T, "f4"), np.array(I, "u4"))]):
        prims.append({"attributes": {"POSITION": add(p.astype("f4"), "VEC3", 5126, min=p.min(0).tolist(), max=p.max(0).tolist()),
                                     "TEXCOORD_0": add(u.astype("f4"), "VEC2", 5126)},
                      "indices": add(f.astype("u4").reshape(-1), "SCALAR", 5125), "material": m})
    pics = [store(jpg(out.clip(0, 255).astype("u1"))), store(jpg(strip))]
    head = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"mesh": 0, "name": "bunkhouse"}],
            "meshes": [{"primitives": prims}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(chunks)}],
            "images": [{"bufferView": v, "mimeType": "image/jpeg"} for v in pics], "textures": [{"source": 0}, {"source": 1}],
            "materials": [{"pbrMetallicRoughness": {"baseColorTexture": {"index": i}, "metallicFactor": 0}} for i in (0, 1)]}
    text = json.dumps(head).encode()
    text += b" " * (-len(text) % 4)
    with open(dst, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(chunks)))
        f.write(struct.pack("<I4s", len(text), b"JSON") + text + struct.pack("<I4s", len(chunks), b"BIN\0") + chunks)


if __name__ == "__main__":
    main(*sys.argv[1:3])
