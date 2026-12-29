"""Bakes the Suakin campaign map from real ground: the picture on the terrain, its heights,
and the travel grid the rules use. Run fetch_heights.py and watercourses.py first, in a
scratch folder; then from there:
    python bake_suakin.py <repo folder>
Writes art/map/suakin_ground.jpg, art/map/suakin_heights.png (metres, high byte in red,
low byte in green), art/map/suakin_cover.png (sea in red, thorn scrub in green, palms and
gardens in blue) and data/map/suakin.json."""
import collections, heapq, json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates, zoom
from matplotlib.colors import LightSource, LinearSegmentedColormap

REPO = sys.argv[1]
W, E, S, N = 36.0, 38.15, 18.1, 19.75        # what fetch_heights.py fetched
TOP, BOTTOM = 19.50, 18.26                   # what the game shows
CELL = 0.5                                   # miles
PIC = 3072                                   # pixels across
A = np.maximum(np.load('dem.npy'), 0)
H = np.load('hydro.npz')
h, w = A.shape
m = lambda la: math.asinh(math.tan(math.radians(la)))
P = lambda lon, lat: ((lon - W) / (E - W) * w, (m(N) - m(lat)) / (m(N) - m(S)) * h)
KM = w / ((E - W) * 111.32 * math.cos(math.radians(18.95)))
MI = KM * 1.609                              # pixels per mile
ytop, ybot = P(W, TOP)[1], P(W, BOTTOM)[1]
hh, ww = H['acc'].shape
ocean = zoom(H['ocean'].astype(float), (h / hh, w / ww), order=1)
so = ocean > .5

# --- roads and tracks, along the easiest ground
zz = gaussian_filter(A, 1.5)[::3, ::3]
ssx = so[::3, ::3]
gh, gw = zz.shape


def path(a, b):
    a = (int(a[1] / 3), int(a[0] / 3)); b = (int(b[1] / 3), int(b[0] / 3))
    D = {a: 0}; pr = {}; q = [(0, a)]
    while q:
        d, u = heapq.heappop(q)
        if u == b: break
        if d > D[u]: continue
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                v = (u[0] + dy, u[1] + dx)
                if (dx or dy) and 0 <= v[0] < gh and 0 <= v[1] < gw and not ssx[v]:
                    L = math.hypot(dx, dy) * 3 / KM * 1000
                    c = d + L * (1 + (abs(zz[v] - zz[u]) / L / .02) ** 2)
                    if c < D.get(v, 1e18): D[v] = c; pr[v] = u; heapq.heappush(q, (c, v))
    o = [b]
    while o[-1] != a: o.append(pr[o[-1]])
    o = np.array(o[::-1]) * 3. + 1.5
    X, Y = o[:, 1], o[:, 0]
    if len(X) > 9:
        k = 7; pd = lambda v: np.convolve(np.r_[[v[0]] * 3, v, [v[-1]] * 3], np.ones(k) / k, 'valid')
        X, Y = pd(X), pd(Y)
    return X, Y


off = lambda p, mi, deg: (p[0] + mi * MI * math.sin(math.radians(deg)), p[1] - mi * MI * math.cos(math.radians(deg)))
sua = P(37.332, 19.107); sin = P(36.8351, 18.8405); tok = P(37.729, 18.4254); tri = P(37.7469, 18.676); erk = P(37.1007, 18.77)
han = off(sua, 9.5, 318); has = off(sua, 7, 275); tam = off(sua, 12, 228); teb = off(tri, 5, 225)
gate = (sua[0] - 6, sua[1])
r1 = path(gate, han); r2 = path(han, P(36.03, 18.93))
X = np.r_[r1[0], r2[0]]; Y = np.r_[r1[1], r2[1]]
cum = np.r_[0, np.cumsum(np.hypot(np.diff(X), np.diff(Y)))] / MI
at = lambda mi: (float(np.interp(mi, cum, X)), float(np.interp(mi, cum, Y)))
ota, tmb, adt, dis = at(19), at(24), at(33), at(43)
tracks = [path(adt, sin), path(tam, sin), path(gate, tam), path(gate, has), path(teb, (tri[0] - 12, tri[1])), path(teb, tok), path(gate, teb), path(sin, erk)]

# --- the travel grid
cols = int(w / MI / CELL); rows = int((ybot - ytop) / MI / CELL)
cx = (np.arange(cols) + .5) * CELL * MI; cy = ytop + (np.arange(rows) + .5) * CELL * MI
gy, gx = np.meshgrid(cy, cx, indexing='ij')
smooth = gaussian_filter(A, CELL * MI / 2)
hc = map_coordinates(smooth, [gy, gx], order=1, mode='nearest')
fy, fx = np.gradient(hc, CELL * 1609)
slope = np.hypot(fx, fy)
grid = np.where(slope < .03, '.', np.where(slope < .09, 'h', 'm'))
grid[map_coordinates(ocean, [gy, gx], order=1) > .5] = 's'
cell = lambda p: (min(cols - 1, max(0, int(p[0] / MI / CELL))), min(rows - 1, max(0, int((p[1] - ytop) / MI / CELL))))


def mark(X, Y, ch):
    n = int(np.hypot(np.diff(X), np.diff(Y)).sum() / 1.0) + 2
    t = np.linspace(0, len(X) - 1, n)
    for x, y in zip(np.interp(t, range(len(X)), X), np.interp(t, range(len(Y)), Y)):
        c = cell((x, y))
        if grid[c[1], c[0]] != 'r': grid[c[1], c[0]] = ch


for t in tracks: mark(*t, 't')
mark(X, Y, 'r')
places = [('suakin', sua, 'town'), ('handub', han, 'well'), ('otao', ota, 'well'), ('tambuk', tmb, 'well'), ('dissibil', dis, 'well'),
          ('hashin', has, 'well'), ('tamai', tam, 'well'), ('el_teb', teb, 'well'), ('sinkat', sin, 'town'), ('tokar', tok, 'town'),
          ('trinkitat', tri, 'landing'), ('erkowit', erk, 'village')]
at_cell = {}
for key, p, kind in places:
    c = cell(p)
    if grid[c[1], c[0]] == 's': grid[c[1], c[0]] = '.'
    at_cell[key] = list(c)
json.dump({'_about': 'Made by tools/map/bake_suakin.py; do not edit by hand. rows: the ground, one letter for each half-mile square: . plain, h hills, m mountains, s sea, r caravan road, t track. places: the square each one stands on.',
           'key': 'suakin', 'cell_miles': CELL, 'cols': cols, 'rows_n': rows, 'places': at_cell, 'rows': [''.join(r) for r in grid]},
          open(os.path.join(REPO, 'data/map/suakin.json'), 'w'), indent=1)
print(cols, rows, dict(collections.Counter(grid.ravel())), at_cell)

# --- heights: one sample at each corner of quarter-mile squares
gw2, gh2 = cols * 2 + 1, rows * 2 + 1
yy, xx = np.meshgrid(ytop + np.arange(gh2) * CELL / 2 * MI, np.arange(gw2) * CELL / 2 * MI, indexing='ij')
z = map_coordinates(np.where(so, 0, gaussian_filter(A, 1.2)), [yy, xx], order=1, mode='nearest').round().astype(int)
Image.fromarray(np.dstack([z >> 8, z & 255, z * 0]).astype('uint8')).save(os.path.join(REPO, 'art/map/suakin_heights.png'))

# --- the picture
PH = round(PIC * rows / cols); k = cols * CELL * MI / PIC
yy, xx = np.meshgrid(ytop + (np.arange(PH) + .5) * k, (np.arange(PIC) + .5) * k, indexing='ij')
zp = map_coordinates(gaussian_filter(A, .7), [yy, xx], order=3, mode='nearest'); oc = map_coordinates(ocean, [yy, xx], order=1)
land = LinearSegmentedColormap.from_list('l', [(0, '#d9c79c'), (.12, '#d0b987'), (.35, '#b99a68'), (.6, '#9a7a52'), (.85, '#7f6446'), (1, '#a08a70')])
rgb = land(np.clip(zp / 1500, 0, 1) ** .7)[..., :3]
rgb = rgb * (.66 + .46 * LightSource(315, 50).hillshade(zp, vert_exag=2.6, dx=k * 1000 / KM, dy=k * 1000 / KM)[..., None])
sx_, sy_ = w / ww, h / hh
g = np.random.default_rng(3)
for size, much in ((.8, .05), (6, .16), (40, .5)):
    rgb = rgb * (1 + gaussian_filter(g.normal(size=(PH, PIC)), size)[..., None] * much)
sea = oc > .5
ds = distance_transform_edt(sea)
deep = LinearSegmentedColormap.from_list('s', ['#a5b79f', '#6f938d', '#4c7476'])(np.clip(ds / 150, 0, 1))[..., :3]
rgb = np.where(sea[..., None], deep, rgb)

# --- what grows: scrub along the watercourses, thinning to bare ground, and gardens where there is sweet water
wet = np.where((H['acc'] > 700) & ~H['ocean'], np.minimum(1, np.log10(np.maximum(H['acc'], 1)) / 3.6 - .45), 0)
wet = gaussian_filter(np.maximum(wet, 0), 1.3) * 3 + gaussian_filter(np.maximum(wet, 0), 5) * 6
scrub = map_coordinates(wet, [yy / sy_, xx / sx_], order=1, mode='nearest')
patchy = lambda size: gaussian_filter(g.normal(size=(PH, PIC)), size) * size * 3.5      # about -1 to 1
scrub = np.clip(scrub * (1 + .8 * patchy(9)) + .03 + .07 * patchy(26), 0, 1)
garden = np.zeros((PH, PIC))
for p, miles, much in ((tok, 3.2, 1.), (sin, 1.5, .8), (han, 1., .7), (ota, .9, .7), (tmb, .9, .7), (dis, .8, .6), (tam, 1., .7), (erk, 1.6, .5), (sua, 1.1, .25)):
    far = np.hypot(xx - p[0], yy - p[1]) / MI / miles
    garden = np.maximum(garden, much * np.exp(-far ** 2 * 1.3) * np.clip(.75 + .8 * patchy(7), 0, 1.2))
steep = np.clip(1.5 - np.hypot(*np.gradient(zp, k * 1000 / KM)) / .12, 0, 1)
dryland = np.clip(1 - oc * 2.5, 0, 1)
scrub, garden = scrub * dryland * steep, np.clip(garden * dryland * steep, 0, 1)
rgb = rgb * (1 - .45 * scrub[..., None]) + np.array([.42, .43, .25]) * .45 * scrub[..., None]
rgb = rgb * (1 - .6 * garden[..., None]) + np.array([.30, .38, .17]) * .6 * garden[..., None]
small = lambda a: np.asarray(Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8')).resize((PIC // 2, PH // 2), Image.BOX))
Image.fromarray(np.dstack([small(oc), small(scrub), small(garden)])).save(os.path.join(REPO, 'art/map/suakin_cover.png'))
im = Image.fromarray((np.clip(rgb, 0, 1) * 255).astype('uint8'))
big = Image.new('RGBA', (im.width * 2, im.height * 2), (0, 0, 0, 0)); d = ImageDraw.Draw(big)
xy = lambda X, Y: [(2 * x / k, 2 * (y - ytop) / k) for x, y in zip(X, Y)]
acc = H['acc'].ravel(); par = H['par']; ocr = H['ocean'].ravel(); sx, sy = w / ww, h / hh
idx = np.where((acc > 700) & ~ocr)[0]; ids = set(idx); kids = collections.Counter(par[i] for i in idx if par[i] in ids)
for i in idx:                                 # watercourses, dry most of the year: paler sand between darker scrub
    if kids[i] != 1:
        c = [i]; j = par[i]
        while j >= 0:
            c.append(j)
            if j not in ids or kids[j] > 1: break
            j = par[j]
        c = np.array(c)
        if len(c) < 6: continue
        pad = lambda a: np.convolve(np.r_[[a[0]] * 2, a, [a[-1]] * 2], np.ones(5) / 5, 'valid')
        line = xy(pad((c % ww + .5) * sx), pad((c // ww + .5) * sy)); wide = min(9, 2.5 + acc[c[0]] ** .5 / 18)
        d.line(line, fill=(92, 98, 62, 120), width=round(wide * 2 + 8), joint='curve'); d.line(line, fill=(228, 212, 170, 210), width=round(wide * 2), joint='curve')
for t in tracks: d.line(xy(*t), fill=(112, 62, 34, 170), width=9, joint='curve')
d.line(xy(X, Y), fill=(244, 228, 186, 200), width=26, joint='curve'); d.line(xy(X, Y), fill=(120, 58, 28, 235), width=14, joint='curve')
big = big.resize(im.size, Image.LANCZOS)               # drawn at twice the size, for smooth edges
im.paste(big, (0, 0), big)
im.save(os.path.join(REPO, 'art/map/suakin_ground.jpg'), quality=90)
print(im.size, gw2, gh2)
