"""Cuts the battle's recorded sounds (everything but guns, buttons, drums and
horns) out of Creative Commons 0 recordings on freesound.org. Writes OGG files
to audio/sfx/. Who recorded what is listed in art/CREDITS.md.

Usage: python3 tools/assets/cut_battle_sounds.py <download folder> [output folder]
Needs numpy and ffmpeg. Fetches any recording missing from the download folder
(the site's high quality preview, which needs no account).
"""
import subprocess
import sys
import urllib.request
from pathlib import Path

import numpy as np

SR = 44100
CDN = "https://cdn.freesound.org/previews/%s-hq.mp3"

# freesound.org sound number: where its preview is
SOURCES = {
    249810: "249/249810_3756348",
    251401: "251/251401_1661766",
    256603: "256/256603_2276808",
    319214: "319/319214_3443504",
    319229: "319/319229_3443504",
    326868: "326/326868_4077311",
    334169: "334/334169_5859881",
    346694: "346/346694_2104797",
    370345: "370/370345_2558531",
    384919: "384/384919_984733",
    395331: "395/395331_1675920",
    413186: "413/413186_8090574",
    423301: "423/423301_8202639",
    452633: "452/452633_612689",
    464486: "464/464486_4814007",
    470122: "470/470122_3248005",
    474651: "474/474651_9250976",
    491405: "491/491405_9616576",
    504626: "504/504626_4437257",
    506314: "506/506314_8708205",
    507466: "507/507466_2977885",
    508747: "508/508747_1934171",
    511194: "511/511194_5701403",
    518992: "518/518992_4436626",
    547209: "547/547209_129727",
    563011: "563/563011_6253486",
    609587: "609/609587_1038806",
    614064: "614/614064_11537497",
    645305: "645/645305_3139426",
    675422: "675/675422_2524442",
    719005: "719/719005_8154783",
    752211: "752/752211_15867640",
    770124: "770/770124_9616576",
    834338: "834/834338_9616576",
    874593: "874/874593_13888274",
}


def part(source, start, seconds, pitch=1.0, gain=1.0, at=0.0, low_pass=0):
    """A piece of a recording. Pitch below 1 is deeper and longer; `seconds` is measured in the recording."""
    return dict(source=source, start=start, seconds=seconds, pitch=pitch, gain=gain, at=at, low_pass=low_pass)


def strike(swing_pitch, *hits):
    """A blade: the swing through the air, then the blow."""
    return [part(507466, 0.0, 0.5, swing_pitch, 0.35)] + list(hits)


# sound: (loudest tenth of a second in dB, fade in, fade out, [versions, each a list of parts laid over each other])
# The loudness is what the stand-ins had, so data/sounds.json still fits.
SOUNDS = {
    "hit_body": (-12, 0.004, 0.05, [
        [part(423301, 0.13, 0.13)], [part(423301, 0.43, 0.19)], [part(423301, 0.80, 0.18)],
        [part(423301, 1.17, 0.16)], [part(423301, 1.52, 0.16)], [part(423301, 2.21, 0.24)]]),
    "hit_ground": (-22, 0.002, 0.10, [
        [part(319214, t - 0.02, 0.35, p), part(319229, 0.31, 0.45, p, 1.5)]
        for t, p in [(0.28, 0.9), (2.07, 0.8), (3.77, 1.0), (5.48, 0.85), (10.28, 0.95), (12.09, 0.75)]]),
    "blade": (-14, 0.01, 0.10, [
        strike(1.0, part(470122, 1.50, 0.40, 0.8, 1.0, 0.16), part(511194, 0.05, 0.40, 0.8, 0.4, 0.16)),
        strike(1.1, part(470122, 3.00, 0.35, 0.8, 1.0, 0.15), part(511194, 0.05, 0.30, 0.7, 0.4, 0.15)),
        strike(0.9, part(506314, 0.01, 0.55, 0.9, 0.5, 0.18)),
        strike(1.05, part(470122, 4.00, 0.30, 0.75, 1.0, 0.16), part(506314, 0.01, 0.50, 1.1, 0.25, 0.16)),
        strike(0.95, part(470122, 6.01, 0.35, 0.75, 1.0, 0.17), part(511194, 0.05, 0.40, 0.9, 0.4, 0.17))]),
    "parry": (-15, 0.002, 0.25, [
        [part(326868, 0.0, 0.45, 0.9)], [part(518992, 0.0, 1.0)], [part(334169, 0.0, 0.5, 0.8)]]),
    "body_fall": (-11, 0.01, 0.15, [
        [part(504626, 0.34, 0.85)], [part(395331, 0.05, 0.70, 0.9)], [part(346694, 0.45, 0.45, 0.9)], [part(614064, 0.0, 0.70, 0.9)]]),
    "step": (-17, 0.01, 0.08, [
        [part(452633, t - 0.05, 0.28, low_pass=5000)] for t in (5.22, 20.56, 32.67, 36.42, 38.08, 38.41, 55.57)]),
    "hoof": (-13.5, 0.005, 0.06, [
        [part(675422, t - 0.02, 0.20, 0.9)] for t in (8.71, 10.30, 12.96, 13.86, 14.15, 15.02)]),
    "cry": (-12.5, 0.01, 0.08, [
        [part(256603, 0.28, 0.65)], [part(256603, 3.62, 0.60, 0.95)], [part(256603, 6.98, 0.65, 1.04)],
        [part(874593, 0.15, 0.55)], [part(770124, 3.05, 0.38, 1.1)], [part(770124, 5.05, 0.33, 1.15)],
        [part(464486, 0.07, 0.43)], [part(547209, 0.0, 0.29, 0.95)], [part(413186, 0.0, 0.25, 0.9)]]),
    "shout": (-12, 0.02, 0.10, [
        [part(474651, 1.28, 0.50)], [part(474651, 3.49, 0.72)], [part(474651, 4.65, 0.56)]]),
    # Crowds of men shouting without words, so no one's language or faith is put in their mouths.
    "charge": (-12, 0.15, 0.9, [
        [part(563011, 0.9, 3.0)], [part(563011, 11.4, 3.0)], [part(563011, 15.0, 2.9)],
        [part(834338, 1.1, 3.0, 0.95), part(563011, 5.0, 3.0, 0.95, 0.4)]]),
    "rout": (-13.5, 0.10, 0.9, [
        [part(491405, 1.0, 2.2, 0.85)], [part(491405, 14.0, 2.2, 0.85)], [part(491405, 25.0, 2.2, 0.85)]]),
    "reload": (-20, 0.005, 0.05, [
        [part(508747, 3.00, 0.65), part(508747, 20.05, 0.60, 1.0, 1.0, 0.65)], [part(370345, 1.78, 1.27)], [part(370345, 5.74, 1.18)]]),
    "bandage": (-20, 0.02, 0.10, [
        [part(719005, 10.05, 0.70), part(719005, 11.10, 0.45, 1.0, 0.5, 0.75)], [part(719005, 14.42, 0.50), part(719005, 12.95, 0.40, 1.0, 0.5, 0.60)]]),
    "blast": (-2.5, 0.002, 1.2, [
        [part(251401, 0.0, 3.4), part(609587, 0.0, 1.8, 0.9, 0.5)], [part(609587, 0.0, 2.2, 0.8), part(251401, 0.4, 2.8, 0.9, 0.5)]]),
    "cannon": (-3, 0.002, 1.0, [
        [part(609587, 0.0, 1.8, 0.68, 1.0, 0.0, 1800), part(251401, 0.0, 2.4, 0.9, 0.5, 0.0, 700)],
        [part(609587, 0.0, 1.8, 0.62, 1.0, 0.0, 1500), part(251401, 0.4, 2.4, 0.9, 0.5, 0.0, 600)]]),
    "crossbow": (-14, 0.002, 0.08, [
        [part(384919, 0.0, 0.42)], [part(752211, 0.03, 0.36, 0.85)], [part(249810, 0.58, 0.18, 0.9), part(384919, 0.0, 0.42, 1.1, 0.5)]]),
}
WIND = (645305, 16.0, 24.0, 3.0, -16.0)     # source, start, seconds, crossfade that hides the loop, loudness


def fetch(folder, source):
    path = folder / f"{source}.mp3"
    if not path.exists():
        print("fetching", source)
        with urllib.request.urlopen(CDN % SOURCES[source], timeout=60) as reply:
            path.write_bytes(reply.read())
    return path


def read(path, cache={}):
    if path not in cache:
        raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                             capture_output=True, check=True).stdout
        cache[path] = np.frombuffer(raw, np.float32).astype(float)
    return cache[path]


def cut(x, p):
    """One part: cut, repitched, brought to full height, then its own gain."""
    n = int(p["seconds"] / p["pitch"] * SR)
    y = np.interp(p["start"] * SR + np.arange(n) * p["pitch"], np.arange(len(x)), x, right=0.0)
    if p["low_pass"]:
        f = np.fft.rfftfreq(n, 1 / SR)
        y = np.fft.irfft(np.fft.rfft(y) / (1 + (f / p["low_pass"]) ** 4), n)
    y = fade(y, 0.001, 0.03)
    return y / np.abs(y).max() * p["gain"]


def fade(x, into, out):
    x = x.copy()
    a, b = min(len(x), int(into * SR)), min(len(x), int(out * SR))
    x[:a] *= np.linspace(0, 1, a)
    x[-b:] *= np.linspace(1, 0, b) ** 2
    return x


def loudness(x):
    """The loudest tenth of a second, in dB."""
    power = np.concatenate([[0.0], np.cumsum(np.concatenate([x, np.zeros(SR // 10)]) ** 2)])
    return 10 * np.log10((power[SR // 10:] - power[:-(SR // 10)]).max() / (SR // 10))


def level(x, db):
    """To the wanted loudness, with the sharpest peaks rounded off instead of clipped."""
    for _ in range(12):
        x = x * 10 ** ((db - loudness(x)) / 20)
        knee = 0.7
        over = np.abs(x) > knee
        x[over] = np.sign(x[over]) * (knee + (0.95 - knee) * np.tanh((np.abs(x[over]) - knee) / (0.95 - knee)))
    return x


def high_pass(x, hz=45):
    f = np.fft.rfftfreq(len(x), 1 / SR)
    return np.fft.irfft(np.fft.rfft(x) * (f / hz) ** 4 / (1 + (f / hz) ** 4), len(x))


def write(path, x):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", "-bitexact", str(path)],
                   input=x.astype(np.float32).tobytes(), check=True)


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    out = Path(sys.argv[2] if len(sys.argv) > 2 else Path(__file__).parents[2] / "audio/sfx")
    for name, (db, into, end, versions) in SOUNDS.items():
        for i, parts in enumerate(versions):
            pieces = [(int(p["at"] * SR), cut(read(fetch(folder, p["source"])), p)) for p in parts]
            x = np.zeros(max(at + len(y) for at, y in pieces))
            for at, y in pieces:
                x[at:at + len(y)] += y
            if name not in ("blast", "cannon"):
                x = high_pass(x)
            write(out / f"{name}_{i + 1}.ogg", level(fade(x, into, end), db))
        print(name, len(versions))
    source, start, seconds, cross, db = WIND
    n, c = int(seconds * SR), int(cross * SR)
    x = read(fetch(folder, source))[int(start * SR):][:n + c].copy()
    x[:c] = x[:c] * np.sqrt(np.linspace(0, 1, c)) + x[n:n + c] * np.sqrt(np.linspace(1, 0, c))
    write(out / "wind.ogg", level(high_pass(x[:n], 110), db))
    print("wind 1")


if __name__ == "__main__":
    main()
