"""Cuts single gunshots out of The Free Firearm Sound Library (CC0) and fits
them to the game's guns. Writes OGG files to audio/sfx/.

Usage: python3 tools/assets/cut_gun_sounds.py "<library folder>" [output folder]
Needs numpy and ffmpeg. Library: https://opengameart.org/content/the-free-firearm-sound-library
"""
import subprocess
import sys
from pathlib import Path

import numpy as np

SR = 44100
LEAD = 0.004                       # seconds kept before the crack

# sound: seconds kept, pitch (below 1 is deeper), low-pass Hz, drive, peak, [(file, second the shot starts)]
# Near-distance takes only: the mid-distance ones echo so hard they sound like two shots.
GUNS = {
    "rifle": (1.2, 1.0, 16000, 5.0, 0.9, [("Marlin 336/I_22P", 0.74), ("Marlin 336/I_22P", 7.00),
                                           ("SKS/U_14P", 3.58), ("SKS/U_14P", 6.75)]),
    "rifle_quiet": (0.5, 1.0, 1700, 2.5, 0.7, [("Savage 10 .300 Blackout/T_27P", 0.95), ("Savage 10 .300 Blackout/T_27P", 4.96)]),
    "lmg": (0.6, 1.0, 16000, 5.0, 0.85, [("AK-47/C_28P", 0.61), ("AK-47/C_28P", 3.25), ("AK-47/C_28P", 6.02), ("AK-47/C_28P", 9.15)]),
    "spats": (1.9, 0.78, 14000, 7.0, 0.95, [("Mossberg/N_30P", 1.70), ("Mossberg/N_30P", 4.96), ("CD/H_21P", 0.46)]),
    "black_powder": (1.6, 0.78, 2800, 5.0, 0.9, [("Mosin Nagant/M_21P", 1.03), ("Mosin Nagant/M_21P", 5.02),
                                                  ("Mosin Nagant/M_21P", 9.15), ("Mosin Nagant/M_21P", 14.13)]),
}


def read(path):
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", str(path), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32).astype(float)


def cut(x, start, seconds, pitch, cutoff, drive, peak):
    # Start from the first loud sample near the given time, so every shot is on the beat.
    near = x[int((start - 0.03) * SR):int((start + 0.05) * SR)]
    first = int((start - 0.03) * SR) + int(np.argmax(np.abs(near) > 0.35 * np.abs(near).max()))
    first = max(0, first - int(LEAD * SR))
    n = int(seconds * SR)
    at = first + np.arange(n) * pitch
    x = np.interp(at, np.arange(len(x)), x, right=0.0)
    f = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(np.fft.rfft(x) / (1 + (f / cutoff) ** 4), n)
    x = np.tanh(x / np.abs(x).max() * drive)
    lead, tail = int(LEAD * SR / 2), int(n * 0.4)
    x[:lead] *= np.linspace(0, 1, lead)
    x[-tail:] *= np.linspace(1, 0, tail) ** 2
    return x / np.abs(x).max() * peak


def main():
    library = Path(sys.argv[1])
    out = Path(sys.argv[2] if len(sys.argv) > 2 else Path(__file__).parents[2] / "audio/sfx")
    for name, (seconds, pitch, cutoff, drive, peak, shots) in GUNS.items():
        for i, (source, start) in enumerate(shots):
            x = cut(read(library / f"{source}.wav"), start, seconds, pitch, cutoff, drive, peak)
            subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
                            "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", "-bitexact", str(out / f"{name}_{i + 1}.ogg")],
                           input=x.astype(np.float32).tobytes(), check=True)
        print(name, len(shots))


if __name__ == "__main__":
    main()
