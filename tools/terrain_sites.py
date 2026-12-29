# For each battle site: elevation (AWS Terrarium tiles, ~30 m SRTM-based) and a Sentinel-2 true-colour
# crop (10 m), rendered side by side with contours, plus terrain statistics.
#   venv/bin/python sites.py OUT_DIR
import io, json, math, os, sys, urllib.request
import numpy as np
from PIL import Image
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.colors import LightSource
import mgrs, rasterio
from rasterio.windows import from_bounds
from pyproj import Transformer

OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
UA = {"User-Agent": "hod-terrain-research/1.0"}
# name, lat, lon, half-size km, months to search (year, month) for a clear scene. Coordinates approximate.
SITES = [
 ("abu_klea", "Abu Klea wells, Bayuda Desert (17 Jan 1885)", 16.95, 33.10, 4, [(2024, 1), (2024, 2), (2023, 1), (2023, 2)]),
 ("tofrek", "Tofrek, near Suakin (22 Mar 1885)", 19.04, 37.26, 4, [(2024, 1), (2024, 2), (2024, 3), (2023, 2)]),
 ("el_teb", "El Teb, inland of Trinkitat (29 Feb 1884)", 18.62, 37.64, 4, [(2024, 1), (2024, 2), (2023, 2)]),
 ("atbara", "Nakheila on the Atbara River (8 Apr 1898)", 17.55, 34.23, 4, [(2024, 3), (2024, 4), (2023, 3), (2023, 4)]),
 ("omdurman", "Kerreri and Jebel Surgham, Omdurman (2 Sep 1898)", 15.75, 32.47, 6, [(2024, 1), (2024, 2), (2023, 1)]),
 ("magersfontein", "Magersfontein (11 Dec 1899)", -28.97, 24.70, 5, [(2023, 12), (2024, 1), (2024, 2), (2023, 1)]),
 ("spion_kop", "Spion Kop (24 Jan 1900)", -28.648, 29.516, 4, [(2024, 1), (2024, 2), (2023, 12), (2023, 1)]),
 ("colenso", "Colenso and the Tugela (15 Dec 1899)", -28.735, 29.82, 5, [(2023, 12), (2024, 1), (2024, 2), (2023, 1)]),
 ("paardeberg", "Paardeberg Drift, Modder River (18-27 Feb 1900)", -29.00, 25.10, 5, [(2024, 2), (2024, 3), (2023, 2), (2023, 3)]),
]

def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=UA), timeout=90) as r:
        return r.read()

def dem(lat, lon, half_km, z=13):
    dlat = half_km / 111.0; dlon = half_km / (111.0 * math.cos(math.radians(lat)))
    n = 2 ** z
    def tx(lo): return (lo + 180) / 360 * n
    def ty(la):
        r = math.radians(la); return (1 - math.asinh(math.tan(r)) / math.pi) / 2 * n
    x0, x1 = tx(lon - dlon), tx(lon + dlon); y0, y1 = ty(lat + dlat), ty(lat - dlat)
    tiles = {}
    for x in range(int(x0), int(x1) + 1):
        for y in range(int(y0), int(y1) + 1):
            im = np.asarray(Image.open(io.BytesIO(get(f"https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"))).convert("RGB")).astype(np.float64)
            tiles[(x, y)] = im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
    xs = range(int(x0), int(x1) + 1); ys = range(int(y0), int(y1) + 1)
    mos = np.vstack([np.hstack([tiles[(x, y)] for x in xs]) for y in ys])
    px = lambda v, v0: int((v - v0) * 256)
    e = mos[px(y0, int(y0)):px(y1, int(y0)), px(x0, int(x0)):px(x1, int(x0))]
    res_m = 2 * half_km * 1000 / e.shape[1]
    return e, res_m

def sentinel(lat, lon, half_km, months):
    m = mgrs.MGRS().toMGRS(lat, lon, MGRSPrecision=0)
    zone, band, sq = m[:2], m[2], m[3:5]
    cands = []
    for y, mo in months:
        pre = f"sentinel-s2-l2a-cogs/{int(zone)}/{band}/{sq}/{y}/{mo}/"
        xml = get(f"https://sentinel-cogs.s3.us-west-2.amazonaws.com/?list-type=2&prefix={pre}&delimiter=/").decode()
        for d in [p.split("<Prefix>")[1].split("</Prefix>")[0] for p in xml.split("<CommonPrefixes>")[1:]]:
            name = d.rstrip("/").split("/")[-1]
            try:
                it = json.loads(get(f"https://sentinel-cogs.s3.us-west-2.amazonaws.com/{d}{name}.json"))
                cands.append((it["properties"].get("eo:cloud_cover", 100), d, name))
            except Exception:
                pass
    for cc, d, name in sorted(cands)[:12]:
        url = f"https://sentinel-cogs.s3.us-west-2.amazonaws.com/{d}TCI.tif"
        with rasterio.open(url) as src:
            t = Transformer.from_crs("EPSG:4326", src.crs, always_xy=True)
            cx, cy = t.transform(lon, lat); h = half_km * 1000
            img = src.read(window=from_bounds(cx - h, cy - h, cx + h, cy + h, src.transform), boundless=True)
        valid = (img.max(axis=0) > 0).mean()
        if valid > 0.97:
            return np.moveaxis(img, 0, -1), f"{name} (cloud {cc:.1f}%)"
    return None, "no scene covers the whole site"

summary = {}
for key, title, lat, lon, hk, months in SITES:
    e, res = dem(lat, lon, hk)
    gy, gx = np.gradient(e, res)
    slope = np.degrees(np.arctan(np.hypot(gx, gy)))
    st = dict(title=title, lat=lat, lon=lon, area_km=2 * hk, min_m=float(e.min()), max_m=float(e.max()),
              relief_m=float(e.max() - e.min()), p5_m=float(np.percentile(e, 5)), p95_m=float(np.percentile(e, 95)),
              flat_pct=float((slope < 2).mean() * 100), gentle_pct=float(((slope >= 2) & (slope < 8)).mean() * 100),
              steep_pct=float((slope >= 15).mean() * 100), dem_res_m=round(res, 1))
    try:
        sat, scene = sentinel(lat, lon, hk, months)
    except Exception as ex:
        sat, scene = None, f"satellite failed: {ex}"
    st["scene"] = scene; summary[key] = st
    fig, ax = plt.subplots(1, 2, figsize=(16, 8.4))
    ext = [-hk, hk, -hk, hk]
    if sat is not None:
        ax[0].imshow(sat, extent=ext); ax[0].set_title(f"Sentinel-2 true colour: {scene}", fontsize=9)
    else:
        ax[0].text(0.5, 0.5, scene or "no clear scene", ha="center"); ax[0].set_title("Sentinel-2")
    ls = LightSource(azdeg=315, altdeg=40)
    ax[1].imshow(ls.shade(e, cmap=plt.cm.gist_earth_r if False else matplotlib.colors.LinearSegmentedColormap.from_list('earth',['#e9dcb8','#c9a66b','#8c6a3f','#5a4128','#f2efe8']), vert_exag=3, dx=res, dy=res, blend_mode="soft",
                          vmin=e.min(), vmax=e.max()), extent=ext)
    step = 5 if st["relief_m"] < 60 else (10 if st["relief_m"] < 200 else 25)
    yy = np.linspace(hk, -hk, e.shape[0]); xx = np.linspace(-hk, hk, e.shape[1])
    cs = ax[1].contour(xx, yy, e, levels=np.arange(math.floor(e.min() / step) * step, e.max() + step, step), colors="k", linewidths=0.4)
    ax[1].clabel(cs, cs.levels[::4], fontsize=6, fmt="%d m")
    ax[1].set_title(f"Elevation {st['min_m']:.0f}-{st['max_m']:.0f} m, contours every {step} m; "
                    f"flat {st['flat_pct']:.0f}%, steep (>15 deg) {st['steep_pct']:.0f}%", fontsize=9)
    for a in ax: a.set_xlabel("km"); a.set_ylabel("km")
    fig.suptitle(f"{title}  ({lat:.3f}, {lon:.3f}), {2*hk} x {2*hk} km. Site coordinates approximate.", fontsize=11)
    fig.tight_layout(); fig.savefig(os.path.join(OUT, f"{key}.jpg"), dpi=90); plt.close(fig)
    print("SITE", key, json.dumps({k: (round(v, 1) if isinstance(v, float) else v) for k, v in st.items() if k != "title"}), flush=True)
json.dump(summary, open(os.path.join(OUT, "sites.json"), "w"), indent=1)
