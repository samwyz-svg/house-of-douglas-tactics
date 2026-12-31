"""Makes the pistol shots from the rifle shots already in audio/sfx/ (The Free Firearm
Sound Library, CC0): shorter, and lighter or duller. Needs ffmpeg.

Usage: python3 tools/assets/make_pistol_sounds.py
"""
import subprocess
from pathlib import Path

SFX = Path(__file__).parents[2] / "audio/sfx"
# sound: (pitch, seconds kept, low-pass Hz)
PISTOLS = {"pistol": (1.4, 0.42, 9000), "pistol_50": (0.9, 0.75, 5500)}

for name, (pitch, seconds, cutoff) in PISTOLS.items():
    for i, source in enumerate(["rifle_3", "rifle_4"], 1):
        chain = (f"asetrate=44100*{pitch},aresample=44100,lowpass=f={cutoff},atrim=0:{seconds},"
                 f"afade=t=out:st={seconds * 0.35}:d={seconds * 0.65}:curve=qua")
        subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(SFX / f"{source}.ogg"), "-af", chain, "-c:a", "libvorbis",
                        "-q:a", "6", "-map_metadata", "-1", "-bitexact", str(SFX / f"{name}_{i}.ogg")], check=True)
