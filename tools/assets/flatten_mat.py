"""Takes the picture of the woven mat (a Meshy model, see art/CREDITS.md) straight from the
front, with its weave as a normal map, so that a mat costs two triangles.
Usage: flatten_mat.py mat.glb art/props   (needs numpy, scipy and pillow)"""
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

src = open(__file__.replace("flatten_mat.py", "make_plant.py")).read().replace("\nmain(*sys.argv[1:4])", "")
exec(src)                                          # read() from there

W, H = 1024, 544
P, U, F, img = read(sys.argv[1])
v, uv = P[F], U[F]
n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
front = n[:, 2] > 0
v, uv, area = v[front], uv[front], np.linalg.norm(n[front], axis=1) / 2
rng = np.random.default_rng(1)
pick = rng.choice(len(v), 6_000_000, p=area / area.sum())
a, b = rng.random((2, len(pick)))
flip = a + b > 1
a[flip], b[flip] = 1 - a[flip], 1 - b[flip]
w = np.stack([1 - a - b, a, b], 1)[:, :, None]
p, t = (v[pick] * w).sum(1), (uv[pick] * w).sum(1)
col = img[(t[:, 1] * img.shape[0]).astype(int) % img.shape[0], (t[:, 0] * img.shape[1]).astype(int) % img.shape[1]]
col = col[:, :3] / (255.0 if col.max() > 1.5 else 1.0)
lo, hi = P.min(0), P.max(0)
px = ((p[:, 0] - lo[0]) / (hi[0] - lo[0]) * (W - 1)).astype(int)
py = ((hi[1] - p[:, 1]) / (hi[1] - lo[1]) * (H - 1)).astype(int)
at = py * W + px
count = np.bincount(at, minlength=W * H)
rgb = np.stack([np.bincount(at, col[:, i], W * H) for i in range(3)], 1) / np.maximum(count, 1)[:, None]
rgb, solid = rgb.reshape(H, W, 3), ndimage.binary_closing(count.reshape(H, W) > 0, iterations=2)
near = ndimage.distance_transform_edt(count.reshape(H, W) == 0, return_indices=True)[1]
rgb = rgb[near[0], near[1]]
rgb = rgb + (rgb.mean(2, keepdims=True) - rgb) * 0.2                                      # sun-bleached
Image.fromarray((np.dstack([rgb, solid]).clip(0, 1) * 255).astype("u1")).save(sys.argv[2] + "/woven_mat.png", optimize=True)
grey = ndimage.gaussian_filter(rgb.mean(2), 0.8)                                          # light strands stand up
dx, dy = ndimage.sobel(grey, 1) * 1.2, ndimage.sobel(grey, 0) * 1.2
nor = np.dstack([-dx, dy, np.ones_like(grey)])
nor /= np.linalg.norm(nor, axis=2, keepdims=True)
Image.fromarray(((nor * 0.5 + 0.5) * 255).astype("u1")).save(sys.argv[2] + "/woven_mat_n.png", optimize=True)
