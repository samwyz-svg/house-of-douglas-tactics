"""Builds a shareable Windows zip of the game on a Windows PC, from a clean checkout.

    python tools\\package_windows.py OUT_DIR GODOT_DIR

Downloads Godot 4.6.3 and its Windows export template into GODOT_DIR the first time,
exports the game, builds the uniform designer page, and zips everything with a
read-me into OUT_DIR. Run it from the root of a checkout. Safe to rerun.
"""
import os, shutil, subprocess, sys, urllib.request, zipfile, datetime

VERSION = "4.6.3"
BASE = f"https://github.com/godotengine/godot-builds/releases/download/{VERSION}-stable/"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT, GODOT_DIR = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True); os.makedirs(GODOT_DIR, exist_ok=True)


def fetch(url, path):
    if os.path.exists(path):
        return
    print("downloading", url, flush=True)
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "hod-build/1.0"}), timeout=600) as r, open(path + ".part", "wb") as f:
        shutil.copyfileobj(r, f, 1 << 20)
    os.replace(path + ".part", path)


# 1. Godot itself (the console build prints to the log).
godot = os.path.join(GODOT_DIR, f"Godot_v{VERSION}-stable_win64_console.exe")
if not os.path.exists(godot):
    z = os.path.join(GODOT_DIR, "godot.zip")
    fetch(BASE + f"Godot_v{VERSION}-stable_win64.exe.zip", z)
    zipfile.ZipFile(z).extractall(GODOT_DIR)
    os.remove(z)

# 2. The Windows release template, where Godot looks for it.
tdir = os.path.join(os.environ["APPDATA"], "Godot", "export_templates", f"{VERSION}.stable")
if not os.path.exists(os.path.join(tdir, "windows_release_x86_64.exe")):
    os.makedirs(tdir, exist_ok=True)
    tpz = os.path.join(GODOT_DIR, "templates.tpz")
    fetch(BASE + f"Godot_v{VERSION}-stable_export_templates.tpz", tpz)
    with zipfile.ZipFile(tpz) as z:
        for name in ("templates/windows_release_x86_64.exe", "templates/version.txt"):
            with z.open(name) as src, open(os.path.join(tdir, os.path.basename(name)), "wb") as dst:
                shutil.copyfileobj(src, dst)
    os.remove(tpz)

# 3. Import and export.
stage = os.path.join(OUT, "House of Douglas")
shutil.rmtree(stage, ignore_errors=True); os.makedirs(stage)
print("importing", flush=True)
subprocess.run([godot, "--headless", "--path", ROOT, "--import"], check=False)
print("exporting", flush=True)
subprocess.run([godot, "--headless", "--path", ROOT, "--export-release", "Windows Desktop",
                os.path.join(stage, "HouseOfDouglas.exe")], check=True)

# 4. The extras: how to play, the uniform designer, credits, a read-me.
shutil.copy(os.path.join(ROOT, "docs", "HOW_TO_PLAY.md"), os.path.join(stage, "How to play.txt"))
shutil.copy(os.path.join(ROOT, "art", "CREDITS.md"), os.path.join(stage, "Credits.txt"))
subprocess.run([sys.executable, os.path.join(ROOT, "tools", "uniform_designer", "build.py"),
                os.path.join(stage, "Uniform designer.html")], check=True)
commit = subprocess.run(["git", "-C", ROOT, "log", "-1", "--format=%h %cd", "--date=short"],
                        capture_output=True, text=True).stdout.strip()
with open(os.path.join(stage, "Read me first.txt"), "w", encoding="utf-8") as f:
    f.write(f"""House of Douglas: test build ({commit})

An early test build. Expect rough edges, and please say what you think.

To play: double-click HouseOfDouglas.exe. Windows may say it "protected your PC",
because the game isn't signed. Click "More info", then "Run anyway".

The game opens on a setup screen: pick a points battle on a random map, or the
Tofrek 1885 scenario. "How to play.txt" explains the controls and the rules.

"Uniform designer.html" opens in a web browser: a separate tool for designing
uniforms, which isn't in the game yet.

Needs Windows 10 or 11 (64-bit) and a graphics card from the last ten years or so.
""")

# 5. Zip it.
stamp = datetime.date.today().isoformat()
zpath = os.path.join(OUT, f"House_of_Douglas_test_{stamp}.zip")
with zipfile.ZipFile(zpath, "w", zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(stage)):
        z.write(os.path.join(stage, name), os.path.join("House of Douglas", name))
print(f"BUILD DONE {zpath} {os.path.getsize(zpath) / 1e6:.0f} MB", flush=True)
